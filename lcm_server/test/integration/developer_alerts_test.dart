// The email to every developer after a destructive dashboard action: who gets it, what it says, that a
// refused action sends nothing, that the action never waits for it, and that a failed send is logged.
import 'dart:async';
import 'dart:convert';

import 'package:aws_client/ses_v2_2019_09_27.dart' as ses;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lcm_server/src/admin/admin_endpoint.dart';
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/admin/developer_alerts.dart';
import 'package:lcm_server/src/admin/keycloak_admin.dart';
import 'package:lcm_server/src/demo/demo_service.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/operations/cloud/developer_mailer.dart';
import 'package:lcm_server/src/operations/ops_service.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'demo_test.dart' show smallSeed;
import 'fake_cloud.dart';
import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given two developers and a mailer that keeps what it is sent',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent first;
      late TestStudent second;
      late TestStudent student;
      late FakeMailer mailer;
      var now = DateTime.now().toUtc();

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        first = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        second = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        student = await makeStudent(sessionBuilder);
      });
      setUp(() {
        resetRateLimits();
        now = DateTime.now().toUtc();
        mailer = FakeMailer();
        DeveloperAlerts.mailer = mailer;
        DeveloperAlerts.clock = () => DateTime.utc(2026, 12, 13, 9, 5);
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        KeycloakAdmin.instance = null;
      });
      tearDownAll(() {
        DeveloperAlerts.mailer = const MailNotConfigured();
        DeveloperAlerts.clock = DateTime.now;
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
        OpsService.instance = OpsService.fromEnvironment();
        AdminEndpoint.demo = const DemoService();
        KeycloakAdmin.instance = null;
      });

      Future<int> listing(String title) async =>
          (await endpoints.listings.createListing(
            student.calls,
            fixedDraft(title: title),
            requestId(),
          )).listingId!;

      Future<List<SentEmail>> sentAfter(Future<void> action) async {
        await action;
        await DeveloperAlerts.settled();
        return mailer.sent;
      }

      test('when a developer deletes a listing then one email reaches every '
          'developer, saying what, who and when', () async {
        final id = await listing('Desk lamp to delete');
        final sent = await sentAfter(
          endpoints.admin.deleteListing(
            first.calls,
            id,
            'Desk lamp to delete',
            reason: 'Not allowed here.',
          ),
        );
        expect(sent, hasLength(1));
        final email = sent.single;
        expect(email.to, [first.row.email, second.row.email]);
        expect(
          email.subject,
          'LCM: ${first.row.username} deleted the listing Desk lamp to delete',
        );
        expect(email.body, contains('What: Deleted the listing'));
        expect(email.body, contains('Who: ${first.row.username}'));
        expect(email.body, contains('When: 2026-12-13 09:05 UTC'));
        expect(email.body, contains('change your password'));
        expect(email.body, contains('activity log'));
      });

      test('when a destructive action is refused then no email is '
          'sent', () async {
        final id = await listing('Kept lamp');
        await sentAfter(
          endpoints.admin.deleteListing(
            first.calls,
            id,
            'wrong title',
            reason: 'Not allowed here.',
          ),
        );
        await sentAfter(
          endpoints.admin.deleteListing(
            student.calls,
            id,
            'Kept lamp',
            reason: 'Not allowed here.',
          ),
        );
        await sentAfter(
          endpoints.admin.resetLifetimeActivity(first.calls, 'reset'),
        );
        expect(mailer.sent, isEmpty);
      });

      test('when roles change, an account is closed and reopened, and a '
          'student is deleted, then each sends its own email', () async {
        final target = await makeStudent(sessionBuilder);
        await sentAfter(
          endpoints.admin.setStudentRole(
            first.calls,
            target.id,
            StudentRole.developer,
          ),
        );
        // The same role again changes nothing and says nothing.
        await sentAfter(
          endpoints.admin.setStudentRole(
            first.calls,
            target.id,
            StudentRole.developer,
          ),
        );
        await sentAfter(
          endpoints.admin.setStudentClosed(first.calls, target.id, true),
        );
        await sentAfter(
          endpoints.admin.setStudentClosed(first.calls, target.id, false),
        );
        await sentAfter(
          endpoints.admin.deleteStudent(
            second.calls,
            target.id,
            target.row.username,
          ),
        );
        final subjects = mailer.sent.map((e) => e.subject).toList();
        expect(subjects, [
          'LCM: ${first.row.username} made ${target.row.username} '
              'developer',
          'LCM: ${first.row.username} closed the account of '
              '${target.row.username}',
          'LCM: ${first.row.username} reopened the account of '
              '${target.row.username}',
          'LCM: ${second.row.username} deleted the student '
              '${target.row.username}',
        ]);
      });

      test('when a service, a request and a sign-in are deleted then each '
          'sends an email', () async {
        final category = (await Category.db.findFirstRow(
          session,
          where: (t) => t.kind.equals(CategoryKind.service),
        ))!;
        final service = await Service.db.insertRow(
          session,
          Service(
            collegeId: student.row.collegeId,
            ownerId: student.id,
            categoryId: category.id!,
            name: 'Essay proofreading',
            description: 'Two pages a day.',
          ),
        );
        final post = await LookingForPost.db.insertRow(
          session,
          LookingForPost(
            collegeId: student.row.collegeId,
            requesterId: student.id,
            categoryId: category.id!,
            title: 'Need a mini fridge',
            details: 'For the dorm.',
            expiresAt: now.add(const Duration(days: 3)),
          ),
        );
        KeycloakAdmin.instance = KeycloakAdmin(
          const KeycloakAdminSettings(
            baseUrl: 'http://keycloak:8180/auth',
            realm: 'lcm',
            clientId: 'lcm-admin-api',
            clientSecret: 'not-a-real-secret',
          ),
          httpClient: MockClient((request) async {
            if (request.url.path.endsWith('/token')) {
              return http.Response(
                jsonEncode({'access_token': 't', 'expires_in': 60}),
                200,
              );
            }
            return http.Response('', 204);
          }),
        );
        await sentAfter(
          endpoints.admin.deleteService(
            first.calls,
            service.id!,
            'Essay proofreading',
            reason: 'Not allowed here.',
          ),
        );
        await sentAfter(
          endpoints.admin.deleteRequest(
            first.calls,
            post.id!,
            'Need a mini fridge',
            reason: 'Not allowed here.',
          ),
        );
        await sentAfter(endpoints.admin.deleteLogin(first.calls, newUserId()));
        expect(mailer.sent.map((e) => e.subject), [
          'LCM: ${first.row.username} deleted the service Essay proofreading',
          'LCM: ${first.row.username} deleted the request Need a mini fridge',
          'LCM: ${first.row.username} deleted a sign-in',
        ]);
      });

      test('when the database is stopped, the test data college is emptied '
          'and the lifetime chart is reset then each sends an email', () async {
        final settings = const OpsSettings(startPassphrase: 'four plain words');
        AdminGate.settings = settings;
        OpsService.instance = OpsService(
          cloudSettings: const CloudSettings(
            region: 'us-east-2',
            databaseInstanceId: 'lcm-test',
          ),
          settings: settings,
          gateway: FakeCloud(),
          wrongPassphrasePause: Duration.zero,
        );
        AdminEndpoint.demo = smallSeed;
        await endpoints.admin.populateDemo(first.calls);
        expect(mailer.sent, isEmpty, reason: 'Loading is not destructive.');

        final stopped = await endpoints.admin.stopDatabase(
          first.calls,
          'lcm-test',
        );
        expect(stopped.outcome.code, OutcomeCode.success);
        await DeveloperAlerts.settled();
        final cleared = await endpoints.admin.clearDemo(
          first.calls,
          'clear test data',
        );
        expect(cleared.outcome.code, OutcomeCode.success);
        await DeveloperAlerts.settled();
        final reset = await endpoints.admin.resetLifetimeActivity(
          first.calls,
          'reset activity',
        );
        expect(reset.outcome.code, OutcomeCode.success);
        await DeveloperAlerts.settled();
        expect(mailer.sent.map((e) => e.subject), [
          'LCM: ${first.row.username} stopped the database lcm-test',
          'LCM: ${first.row.username} emptied the test data college',
          'LCM: ${first.row.username} reset the lifetime activity chart',
        ]);
      });

      test('when SES is slow then the action answers before the email is '
          'sent', () async {
        mailer.hold = Completer<void>();
        final id = await listing('Slow lamp');
        final result = await endpoints.admin.deleteListing(
          first.calls,
          id,
          'Slow lamp',
          reason: 'Not allowed here.',
        );
        expect(result.outcome.code, OutcomeCode.success);
        expect(mailer.sent, isEmpty);
        mailer.hold!.complete();
        await DeveloperAlerts.settled();
        expect(mailer.sent, hasLength(1));
      });

      test('when SES refuses then the action still succeeds and the log gets '
          'an email.failed line with AWS\'s error word', () async {
        mailer.failure = ses.MessageRejected(
          message: 'Email address is not verified.',
        );
        final id = await listing('Refused lamp');
        final result = await endpoints.admin.deleteListing(
          first.calls,
          id,
          'Refused lamp',
          reason: 'Not allowed here.',
        );
        expect(result.outcome.code, OutcomeCode.success);
        expect(await Listing.db.findById(session, id), isNull);
        await DeveloperAlerts.settled();
        final line = (await AdminAudit.db.findFirstRow(
          session,
          where: (t) => t.action.equals('email.failed'),
          orderBy: (t) => t.id.desc(),
        ))!;
        expect(line.actorId, first.id);
        expect(line.detail, contains('MessageRejected'));
        expect(line.detail, contains('deleted the listing Refused lamp'));
        expect(line.detail, isNot(contains('@')));
      });

      test('when no sender address is set then nothing is sent and nothing '
          'fails', () async {
        DeveloperAlerts.mailer = const MailNotConfigured();
        final id = await listing('Quiet lamp');
        final result = await endpoints.admin.deleteListing(
          first.calls,
          id,
          'Quiet lamp',
          reason: 'Not allowed here.',
        );
        expect(result.outcome.code, OutcomeCode.success);
        await DeveloperAlerts.settled();
        expect(mailer.sent, isEmpty);
        expect(
          MailSettings.fromEnvironment(const {'LCM_AWS_REGION': 'us-east-2'}),
          isNull,
        );
        expect(
          MailSettings.fromEnvironment(const {
            'LCM_AWS_REGION': 'us-east-2',
            'LCM_MAIL_FROM': 'no-reply@example.test',
          })!.from,
          'no-reply@example.test',
        );
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
