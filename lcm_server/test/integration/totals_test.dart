// Every capped list on the dashboards says how many rows match in all, so "50 shown" never hides "51 exist".
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lcm_server/src/admin/admin_service.dart';
import 'package:lcm_server/src/admin/keycloak_admin.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given more rows than one page holds',
    (sessionBuilder, endpoints) {
      const many = AdminService.pageSize + 1;
      late Session session;
      late TestStudent developer;
      late TestStudent staff;
      late List<Student> crowd;

      setUpAll(() async {
        session = sessionBuilder.build();
        final college = await lander(session);
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        staff = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.college_staff,
        );
        crowd = await Student.db.insert(session, [
          for (var i = 0; i < many; i++)
            Student(
              collegeId: college.id!,
              keycloakUserId: UuidValue.fromString(newUserId()),
              email: 'crowd$i@student.touro.edu',
              username: 'crowd-member-$i',
              onboardingCompletedAt: DateTime.now().toUtc(),
            ),
        ]);
        final item = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('textbooks'),
        ))!;
        final service = (await Category.db.findFirstRow(
          session,
          where: (t) => t.kind.equals(CategoryKind.service),
        ))!;
        await Listing.db.insert(session, [
          for (var i = 0; i < many; i++)
            Listing(
              collegeId: college.id!,
              sellerId: crowd[i].id!,
              categoryId: item.id!,
              title: 'Crowd textbook $i',
              description: 'One of many.',
              condition: ListingCondition.good,
              saleFormat: SaleFormat.fixed,
              priceCents: 500,
            ),
        ]);
        await Service.db.insert(session, [
          for (var i = 0; i < many; i++)
            Service(
              collegeId: college.id!,
              ownerId: crowd[i].id!,
              categoryId: service.id!,
              name: 'Crowd service $i',
              description: 'Waiting.',
            ),
        ]);
      });
      setUp(() {
        resetRateLimits();
        KeycloakAdmin.instance = null;
      });
      tearDownAll(() => KeycloakAdmin.instance = null);

      test('when a developer searches students then 50 come back and the '
          'total says 51', () async {
        final result = await endpoints.admin.findStudents(
          developer.calls,
          query: 'crowd-member',
        );
        expect(result.students, hasLength(AdminService.pageSize));
        expect(result.total, many);

        final one = await endpoints.admin.findStudents(
          developer.calls,
          query: 'crowd-member-7',
        );
        expect(one.total, one.students.length);
      });

      test('when a developer searches listings then the total counts past '
          'the page', () async {
        final result = await endpoints.admin.findListings(
          developer.calls,
          query: 'crowd textbook',
        );
        expect(result.listings, hasLength(AdminService.pageSize));
        expect(result.total, many);
      });

      test('when staff open the review queue then the total counts every '
          'waiting service', () async {
        final result = await endpoints.admin.listReviewQueue(staff.calls);
        expect(result.services, hasLength(AdminService.pageSize));
        expect(result.total, many);
      });

      test('when a developer searches services then the total counts past '
          'the page', () async {
        final result = await endpoints.admin.findServices(
          developer.calls,
          query: 'crowd service',
        );
        expect(result.services, hasLength(AdminService.pageSize));
        expect(result.total, many);
      });

      test('when Keycloak can count its sign-ins then the list carries that '
          'count, and without it the list still comes', () async {
        var countWorks = true;
        KeycloakAdmin.instance = KeycloakAdmin(
          const KeycloakAdminSettings(
            baseUrl: 'http://keycloak:8180/auth',
            realm: 'lcm',
            clientId: 'lcm-admin-api',
            clientSecret: 'not-a-real-secret',
          ),
          httpClient: MockClient((request) async {
            final path = request.url.path;
            if (path.endsWith('/token')) {
              return http.Response(
                jsonEncode({'access_token': 't', 'expires_in': 60}),
                200,
              );
            }
            if (path.endsWith('/users/count')) {
              return countWorks
                  ? http.Response('137', 200)
                  : http.Response('', 403);
            }
            return http.Response(
              jsonEncode([
                {'id': newUserId(), 'username': 'someone', 'email': null},
              ]),
              200,
            );
          }),
        );
        final counted = await endpoints.admin.listLogins(developer.calls);
        expect(counted.outcome.code, OutcomeCode.success);
        expect(counted.logins, hasLength(1));
        expect(counted.total, 137);

        countWorks = false;
        final uncounted = await endpoints.admin.listLogins(developer.calls);
        expect(uncounted.outcome.code, OutcomeCode.success);
        expect(uncounted.logins, hasLength(1));
        expect(uncounted.total, isNull);

        KeycloakAdmin.instance = null;
        final off = await endpoints.admin.listLogins(developer.calls);
        expect(off.configured, isFalse);
        expect(off.total, isNull);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
