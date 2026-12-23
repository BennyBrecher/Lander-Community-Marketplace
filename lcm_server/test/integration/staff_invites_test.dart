// Staff invitations: college staff join only by a developer's invitation. The developer's four calls (who may
// make them, each refusal, the email failing, sending again, withdrawing), the first sign-in of an invited
// person (a staff profile with no wizard), and the role door that is now shut. Keycloak is a fake that keeps
// its sign-ins in a map; the people are made up, at example addresses.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lcm_server/src/accounts/accounts_service.dart';
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/admin/keycloak_admin.dart';
import 'package:lcm_server/src/admin/staff_invite_service.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/settings/settings_registry.dart';
import 'package:lcm_server/src/settings/settings_service.dart';
import 'package:lcm_server/src/shared/auth/keycloak_auth.dart';
import 'package:lcm_server/src/shared/auth/keycloak_token_verifier.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:lcm_server/src/shared/rule_failure.dart';
import 'package:pointycastle/export.dart' as pc;
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

const issuer = 'https://lcm.example.test/auth/realms/lcm';

/// Keycloak's admin interface, kept in memory: sign-ins by ID, and every request asked.
class FakeKeycloak {
  final users = <String, Map<String, Object?>>{};
  final asked = <http.Request>[];
  bool failEmail = false;
  bool failCreate = false;

  /// When set, the email request answers this status with [emailBody] (Keycloak refusing it, not the mail).
  int? emailStatus;
  String emailBody = '';

  /// When set, making a sign-in answers this status (the admin client not let in).
  int? createStatus;

  KeycloakAdmin admin() => KeycloakAdmin(
    const KeycloakAdminSettings(
      baseUrl: 'http://keycloak:8180/auth',
      realm: 'lcm',
      clientId: 'lcm-admin-api',
      clientSecret: 'not-a-real-secret',
      appRedirectUrl: 'https://lcm.example.test/',
    ),
    httpClient: MockClient(_answer),
  );

  Iterable<http.Request> where(String method, String pathEnd) => asked.where(
    (r) => r.method == method && r.url.path.endsWith(pathEnd),
  );

  Future<http.Response> _answer(http.Request request) async {
    asked.add(request);
    final path = request.url.path;
    if (path.endsWith('/token')) {
      return http.Response(
        jsonEncode({'access_token': 't', 'expires_in': 60}),
        200,
      );
    }
    const base = '/auth/admin/realms/lcm/users';
    if (request.method == 'GET' && path == base) {
      final email = request.url.queryParameters['email'];
      return http.Response(
        jsonEncode([
          for (final entry in users.entries)
            if (entry.value['email'] == email)
              {'id': entry.key, ...entry.value},
        ]),
        200,
      );
    }
    if (request.method == 'POST' && path == base) {
      if (failCreate) return http.Response('', 500);
      if (createStatus != null) {
        return http.Response(
          '{"error":"HTTP 401 Unauthorized"}',
          createStatus!,
        );
      }
      final body = jsonDecode(request.body) as Map<String, Object?>;
      if (users.values.any((u) => u['email'] == body['email'])) {
        return http.Response('', 409);
      }
      final id = const Uuid().v4();
      users[id] = body;
      return http.Response(
        '',
        201,
        headers: {'location': 'http://keycloak:8180$base/$id'},
      );
    }
    if (request.method == 'PUT' && path.endsWith('/execute-actions-email')) {
      if (emailStatus != null) return http.Response(emailBody, emailStatus!);
      return http.Response(
        failEmail
            ? '{"errorMessage":"Failed to send execute actions email"}'
            : '',
        failEmail ? 500 : 204,
      );
    }
    if (request.method == 'DELETE' && path.startsWith('$base/')) {
      users.remove(path.substring(base.length + 1));
      return http.Response('', 204);
    }
    return http.Response('', 404);
  }
}

void main() {
  // A throwaway realm key, so the sign-in tests send real signed tokens through the real sign-in hook.
  final generator = pc.RSAKeyGenerator()
    ..init(
      pc.ParametersWithRandom(
        pc.RSAKeyGeneratorParameters(BigInt.from(65537), 2048, 64),
        pc.FortunaRandom()..seed(
          pc.KeyParameter(
            Uint8List.fromList(
              List.generate(32, (_) => Random.secure().nextInt(256)),
            ),
          ),
        ),
      ),
    );
  final pair = generator.generateKeyPair();
  final privateKey = RSAPrivateKey.raw(pair.privateKey);
  final keySet = jsonEncode({
    'keys': [RSAPublicKey.raw(pair.publicKey).toJWK(keyID: 'k1')],
  });

  String tokenFor(String userId, String email, {String? username}) =>
      JWT(
        {
          'sub': userId,
          'aud': ['lcm-api', 'account'],
          'email': email,
          'email_verified': true,
          'preferred_username': username ?? email,
        },
        issuer: issuer,
        header: {'kid': 'k1'},
      ).sign(
        privateKey,
        algorithm: JWTAlgorithm.RS256,
        expiresIn: const Duration(minutes: 5),
      );

  withServerpod(
    'Given a developer, a staff member, a student and a fake Keycloak',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent developer;
      late TestStudent staff;
      late TestStudent student;
      late TestStudent halfDeveloper;
      late FakeKeycloak keycloak;
      late int landerId;
      var now = DateTime.now().toUtc();
      // The test database keeps its rows between files and runs, so every email here is this run's own.
      final run = const Uuid().v4().substring(0, 6);

      setUpAll(() {
        KeycloakAuth.verifier = KeycloakTokenVerifier(
          settings: KeycloakSettings(
            issuer: issuer,
            audience: 'lcm-api',
            jwksUrl: Uri.parse('$issuer/protocol/openid-connect/certs'),
          ),
          httpClient: MockClient((_) async => http.Response(keySet, 200)),
        );
      });
      setUp(() async {
        resetRateLimits();
        SettingsService.forgetCached();
        session = sessionBuilder.build();
        now = DateTime.now().toUtc();
        StaffInviteService.clock = () => now;
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        keycloak = FakeKeycloak();
        KeycloakAdmin.instance = keycloak.admin();
        landerId = (await lander(session)).id!;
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
        student = await makeStudent(sessionBuilder);
        halfDeveloper = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
          withToken: false,
        );
        await endpoints.admin.resetSetting(
          developer.calls,
          SettingKeys.staffInviteDays,
        );
      });
      tearDownAll(() {
        KeycloakAuth.verifier = null;
        KeycloakAdmin.instance = null;
        StaffInviteService.clock = DateTime.now;
        AdminGate.settings = OpsSettings.fromEnvironment();
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        SettingsService.forgetCached();
      });

      Future<AdminAudit?> lastLine(String action) => AdminAudit.db.findFirstRow(
        session,
        where: (t) => t.action.equals(action),
        orderBy: (t) => t.id.desc(),
      );

      Future<StaffInviteResult> invite(String email, {String? name}) =>
          endpoints.admin.inviteStaff(
            developer.calls,
            landerId,
            name ?? 'Dana Example',
            email,
          );

      /// The invited person's first call after setting a password: the real sign-in hook, then Accounts.
      Future<Student> firstSignIn(
        String keycloakId,
        String email, {
        String? username,
      }) async {
        final signed = signedInAs(sessionBuilder, keycloakId).build();
        await KeycloakAuth.handle(
          signed,
          tokenFor(keycloakId, email, username: username),
        );
        return const AccountsService().currentStudent(signed);
      }

      Future<StaffInvite> stored(int id) async =>
          (await StaffInvite.db.findById(session, id))!;

      group('when someone who is not a full developer calls', () {
        test('then all four calls are refused and nothing is made', () async {
          final made = await invite('dana-$run@college.example');
          final id = made.invite!.id;
          for (final who in [student, staff, halfDeveloper]) {
            final answers = [
              (await endpoints.admin.inviteStaff(
                who.calls,
                landerId,
                'Eli Example',
                'eli-$run@college.example',
              )).outcome,
              (await endpoints.admin.listStaffInvites(who.calls)).outcome,
              (await endpoints.admin.resendStaffInvite(who.calls, id)).outcome,
              (await endpoints.admin.withdrawStaffInvite(
                who.calls,
                id,
              )).outcome,
            ];
            expect(
              answers.map((o) => o.code).toSet(),
              {OutcomeCode.forbidden},
              reason: who.row.role.name,
            );
          }
          expect(
            await StaffInvite.db.count(
              session,
              where: (t) => t.email.equals('eli-$run@college.example'),
            ),
            0,
          );
          expect((await stored(id)).revokedAt, isNull);
          expect((await stored(id)).sendCount, 1);
        });
      });

      group('when a developer invites', () {
        test('then a sign-in is made with the email as its name, the link '
            'is emailed, and the invitation waits', () async {
          final result = await invite(
            '  Dana.Levi-$run@College.Example ',
            name: ' Dana   Levi ',
          );
          expect(result.outcome.code, OutcomeCode.success);
          expect(result.note, isNull);
          final row = result.invite!;
          expect(row.email, 'dana.levi-$run@college.example');
          expect(row.name, 'Dana Levi');
          expect(row.collegeId, landerId);
          expect(row.status, StaffInviteStatus.waiting);
          expect(row.invitedByName, developer.row.username);
          expect(row.sendCount, 1);
          expect(row.lastSentAt, isNotNull);
          expect(
            row.expiresAt.difference(now),
            const Duration(days: 7),
          );

          final made = keycloak.users.values.single;
          expect(made['username'], 'dana.levi-$run@college.example');
          expect(made['email'], 'dana.levi-$run@college.example');
          expect(made['emailVerified'], false);
          expect(made['firstName'], 'Dana');
          expect(made['lastName'], 'Levi');
          expect(made['requiredActions'], staffInviteActions);

          final email = keycloak.where('PUT', '/execute-actions-email').single;
          expect(jsonDecode(email.body), ['UPDATE_PASSWORD', 'VERIFY_EMAIL']);
          expect(email.url.queryParameters, {
            'lifespan': '${7 * 24 * 3600}',
            'client_id': 'lcm-app',
            'redirect_uri': 'https://lcm.example.test/',
          });

          final saved = await stored(row.id);
          expect(saved.keycloakUserId.uuid, keycloak.users.keys.single);
          final line = (await lastLine('staff.invite'))!;
          expect(line.targetId, row.id);
          expect(line.detail, isNot(contains('@')));

          final listed = await endpoints.admin.listStaffInvites(
            developer.calls,
          );
          expect(listed.invites.first.id, row.id);
        });

        test('then a malformed email, an email with an LCM account, a '
            'sign-in no invitation made, and a waiting invitation are each '
            'refused with a plain reason', () async {
          Future<Outcome> tried(String email) async =>
              (await invite(email)).outcome;

          final malformed = await tried('not-an-address');
          expect(malformed.code, OutcomeCode.invalid_input);
          expect(malformed.reason, 'That is not an email address.');

          final account = await tried(student.row.email);
          expect(account.reason, 'This email already has an LCM account.');

          keycloak.users['5b0c1a3e-0000-4000-8000-000000000001'] = {
            'username': 'walkin-$run@college.example',
            'email': 'walkin-$run@college.example',
          };
          final login = await tried('walkin-$run@college.example');
          expect(
            login.reason,
            'This email already has an LCM sign-in that no invitation made. '
            'Remove it under Sign-ins first.',
          );

          expect(
            (await invite('twice-$run@college.example')).outcome.code,
            OutcomeCode.success,
          );
          final twice = await tried('twice-$run@college.example');
          expect(twice.code, OutcomeCode.invalid_input);
          expect(
            twice.reason,
            'This email already has a waiting invitation. Send it again from '
            'the list instead.',
          );

          // None of the refusals made a sign-in or a row.
          expect(keycloak.where('POST', '/users').length, 1);
          expect(
            await StaffInvite.db.count(
              session,
              where: (t) => t.email.equals('twice-$run@college.example'),
            ),
            1,
          );
        });

        test('then the demo college and a missing name are refused', () async {
          final demo = await College.db.findFirstRow(
            session,
            where: (t) => t.isDemo.equals(true),
          );
          if (demo != null) {
            final toDemo = await endpoints.admin.inviteStaff(
              developer.calls,
              demo.id!,
              'Dana Example',
              'demo-$run@college.example',
            );
            expect(toDemo.outcome.code, OutcomeCode.invalid_input);
          }
          final noName = await invite('noname-$run@college.example', name: ' ');
          expect(noName.outcome.field, 'name');
          expect(keycloak.users, isEmpty);
        });

        test('then when the email cannot be sent the invitation is kept and '
            'the answer says so', () async {
          keycloak.failEmail = true;
          final result = await invite('quiet-$run@college.example');
          expect(result.outcome.code, OutcomeCode.success);
          expect(
            result.note,
            'The invitation is saved, but the email could not be sent.',
          );
          expect(result.invite!.sendCount, 0);
          expect(result.invite!.lastSentAt, isNull);
          expect(keycloak.users, hasLength(1));

          // Sending again works once mail does.
          keycloak.failEmail = false;
          final again = await endpoints.admin.resendStaffInvite(
            developer.calls,
            result.invite!.id,
          );
          expect(again.outcome.code, OutcomeCode.success);
          expect(again.invite!.sendCount, 1);
        });

        test('then a one-word name is refused up front, and a full name is '
            'split into the first word and the rest, apostrophes and hyphens '
            'kept', () async {
          final one = await invite(
            'oneword-$run@college.example',
            name: 'Dana',
          );
          expect(one.outcome.code, OutcomeCode.invalid_input);
          expect(one.outcome.field, 'name');
          expect(one.outcome.reason, "Give the person's first and last name.");
          expect(keycloak.users, isEmpty);

          final full = await invite(
            'obrien-$run@college.example',
            name: "Mary Ann O'Brien-Smith",
          );
          expect(full.outcome.code, OutcomeCode.success);
          final made = keycloak.users.values.single;
          expect(made['firstName'], 'Mary');
          expect(made['lastName'], "Ann O'Brien-Smith");
          expect(full.invite!.name, "Mary Ann O'Brien-Smith");
        });

        test(
          'then when Keycloak refuses to send the email for a reason that '
          'is not the mail server, its reason is kept and the words say so',
          () async {
            keycloak.emailStatus = 400;
            keycloak.emailBody = '{"errorMessage":"Invalid redirect uri."}';
            final result = await invite('redirect-$run@college.example');
            expect(result.outcome.code, OutcomeCode.success);
            expect(
              result.note,
              'The invitation is saved, but Keycloak refused to send the email: '
              'Invalid redirect uri. This is a setting in Keycloak, not the mail '
              'server.',
            );
            expect(result.note, isNot(contains('could not be sent')));
            expect(result.invite!.sendCount, 0);

            // Sending again says the same, as a refusal, not "try again in a minute".
            final again = await endpoints.admin.resendStaffInvite(
              developer.calls,
              result.invite!.id,
            );
            expect(again.outcome.code, OutcomeCode.forbidden);
            expect(again.outcome.reason, contains('Invalid redirect uri.'));
            expect(again.outcome.reason, contains('not the mail server'));

            // A reason that looks like a token never reaches the dashboard.
            keycloak.emailBody =
                '{"errorMessage":"bad eyJhbGciOi.payload.sig"}';
            final hidden = await endpoints.admin.resendStaffInvite(
              developer.calls,
              result.invite!.id,
            );
            expect(hidden.outcome.reason, isNot(contains('eyJ')));
            expect(
              hidden.outcome.reason,
              'Keycloak refused to send the email. This is a setting in '
              'Keycloak, not the mail server.',
            );
          },
        );

        test(
          'then when the admin client is not let in, the words name both '
          'causes: the two roles and the kc-admin-api client scope',
          () async {
            keycloak.createStatus = 401;
            final result = await invite('scope-$run@college.example');
            expect(result.outcome.code, OutcomeCode.temporary_failure);
            final reason = result.outcome.reason!;
            expect(reason, contains('(401)'));
            expect(reason, contains('lcm-admin-api'));
            expect(reason, contains('view-users and manage-users'));
            expect(reason, contains('kc-admin-api'));
            expect(reason, isNot(contains('not-a-real-secret')));
          },
        );

        test('then when Keycloak cannot make the sign-in nothing is '
            'saved', () async {
          keycloak.failCreate = true;
          final result = await invite('nologin-$run@college.example');
          expect(result.outcome.code, OutcomeCode.temporary_failure);
          expect(
            await StaffInvite.db.count(
              session,
              where: (t) => t.email.equals('nologin-$run@college.example'),
            ),
            0,
          );
        });

        test('then with no Keycloak admin login the developer is told '
            'so', () async {
          KeycloakAdmin.instance = null;
          final result = await invite('nokc-$run@college.example');
          expect(result.outcome.code, OutcomeCode.forbidden);
          expect(result.outcome.reason, contains('no Keycloak admin login'));
        });
      });

      group('when a developer sends again or withdraws', () {
        test('then sending again emails the link, counts it, and moves the '
            'expiry out by the rule', () async {
          final made = (await invite('again-$run@college.example')).invite!;
          await endpoints.admin.setSetting(
            developer.calls,
            SettingKeys.staffInviteDays,
            '3',
          );
          now = now.add(const Duration(days: 8));
          final listed = await endpoints.admin.listStaffInvites(
            developer.calls,
            collegeId: landerId,
          );
          expect(
            listed.invites.singleWhere((i) => i.id == made.id).status,
            StaffInviteStatus.expired,
          );

          final again = await endpoints.admin.resendStaffInvite(
            developer.calls,
            made.id,
          );
          expect(again.outcome.code, OutcomeCode.success);
          expect(again.invite!.status, StaffInviteStatus.waiting);
          expect(again.invite!.sendCount, 2);
          expect(again.invite!.expiresAt, now.add(const Duration(days: 3)));
          expect(
            keycloak
                .where('PUT', '/execute-actions-email')
                .last
                .url
                .queryParameters['lifespan'],
            '${3 * 24 * 3600}',
          );
          expect((await lastLine('staff.invite_resend'))!.targetId, made.id);
        });

        test('then an expired invitation is named when the same email is '
            'invited again', () async {
          await invite('lapsed-$run@college.example');
          now = now.add(const Duration(days: 8));
          final again = await invite('lapsed-$run@college.example');
          expect(
            again.outcome.reason,
            'This email has an expired invitation. Send it again from the '
            'list instead.',
          );
        });

        test('then withdrawing marks it withdrawn and removes the unused '
            'sign-in; it cannot be sent again', () async {
          final made = (await invite('withdraw-$run@college.example')).invite!;
          final loginId = keycloak.users.keys.single;
          final done = await endpoints.admin.withdrawStaffInvite(
            developer.calls,
            made.id,
          );
          expect(done.outcome.code, OutcomeCode.success);
          expect(done.note, isNull);
          expect(done.invite!.status, StaffInviteStatus.withdrawn);
          expect(keycloak.users, isEmpty);
          expect(
            keycloak.where('DELETE', '/users/$loginId'),
            hasLength(1),
          );
          expect((await lastLine('staff.invite_withdraw'))!.targetId, made.id);

          final resend = await endpoints.admin.resendStaffInvite(
            developer.calls,
            made.id,
          );
          expect(resend.outcome.code, OutcomeCode.forbidden);

          // The email is free again: a new invitation may be sent.
          expect(
            (await invite('withdraw-$run@college.example')).outcome.code,
            OutcomeCode.success,
          );
        });
      });

      group('when the invited person signs in for the first time', () {
        test('then they are college staff of the invitation\'s college, '
            'with no wizard, and the invitation is accepted', () async {
          final made = (await invite('accept-$run@college.example')).invite!;
          final loginId = keycloak.users.keys.single;

          final profile = await firstSignIn(
            loginId,
            'accept-$run@college.example',
          );
          expect(profile.role, StudentRole.college_staff);
          expect(profile.collegeId, landerId);
          expect(profile.email, 'accept-$run@college.example');
          // The username is never the email address.
          expect(profile.username, 'accept-$run');
          expect(profile.onboardingCompletedAt, isNotNull);
          expect(profile.usesMarketAsStudent, isFalse);

          final saved = await stored(made.id);
          expect(saved.acceptedAt, isNotNull);
          final line = (await lastLine('staff.invite_accept'))!;
          expect(line.actorId, profile.id);
          expect(line.targetId, made.id);

          // The app reads role from getMe; getAccess opens the staff dashboard.
          final signed = signedInAs(sessionBuilder, loginId);
          final me = await endpoints.account.getMe(signed);
          expect(me.account!.role, StudentRole.college_staff);
          final access = await endpoints.admin.getAccess(signed);
          expect(access.access!.staff, isTrue);
          expect(access.access!.developer, isFalse);

          // Accepted: it can be neither withdrawn nor sent again.
          final withdraw = await endpoints.admin.withdrawStaffInvite(
            developer.calls,
            made.id,
          );
          expect(withdraw.outcome.code, OutcomeCode.forbidden);
          expect(
            (await endpoints.admin.listStaffInvites(
              developer.calls,
            )).invites.singleWhere((i) => i.id == made.id).status,
            StaffInviteStatus.accepted,
          );
        });

        test('then a username already taken in the college gets a '
            'number', () async {
          await Student.db.updateRow(
            session,
            student.row.copyWith(username: 'taken-$run'),
            columns: (t) => [t.username],
          );
          await invite('taken-$run@college.example');
          final profile = await firstSignIn(
            keycloak.users.keys.single,
            'taken-$run@college.example',
          );
          expect(profile.username, 'taken-${run}2');
        });

        test('then an expired invitation is refused with its reason', () async {
          await invite('late-$run@college.example');
          now = now.add(const Duration(days: 8));
          await expectLater(
            firstSignIn(
              keycloak.users.keys.single,
              'late-$run@college.example',
            ),
            throwsA(
              isA<RuleFailure>().having(
                (f) => f.outcome.reason,
                'reason',
                Reasons.staffInviteExpired,
              ),
            ),
          );
          expect(
            await Student.db.count(
              session,
              where: (t) => t.email.equals('late-$run@college.example'),
            ),
            0,
          );
        });

        test('then a withdrawn invitation is refused with its reason', () async {
          final made = (await invite('gone-$run@college.example')).invite!;
          final loginId = keycloak.users.keys.single;
          // Keycloak could not remove the sign-in, so it is still there to sign in with.
          KeycloakAdmin.instance = KeycloakAdmin(
            keycloak.admin().settings,
            httpClient: MockClient((request) async {
              if (request.url.path.endsWith('/token')) {
                return http.Response(
                  jsonEncode({'access_token': 't', 'expires_in': 60}),
                  200,
                );
              }
              return http.Response('', 500);
            }),
          );
          final done = await endpoints.admin.withdrawStaffInvite(
            developer.calls,
            made.id,
          );
          expect(done.note, contains('could not be removed'));
          await expectLater(
            firstSignIn(loginId, 'gone-$run@college.example'),
            throwsA(
              isA<RuleFailure>().having(
                (f) => f.outcome.reason,
                'reason',
                Reasons.staffInviteWithdrawn,
              ),
            ),
          );
        });

        test('then an ordinary student sign-up is unaffected', () async {
          await invite('someone-$run@college.example');
          final userId = newUserId();
          final profile = await firstSignIn(
            userId,
            'new.student-$run@student.touro.edu',
            username: 'newstudent-$run',
          );
          expect(profile.role, StudentRole.student);
          expect(profile.onboardingCompletedAt, isNull);
          expect(profile.collegeId, landerId);
        });
      });

      group('when a developer changes roles', () {
        test('then nobody is made staff, and a staff account is not '
            'changed; student and developer changes still work', () async {
          final toStaff = await endpoints.admin.setStudentRole(
            developer.calls,
            student.id,
            StudentRole.college_staff,
          );
          expect(toStaff.outcome.code, OutcomeCode.forbidden);
          expect(toStaff.outcome.reason, 'College staff join by invitation.');

          final fromStaff = await endpoints.admin.setStudentRole(
            developer.calls,
            staff.id,
            StudentRole.student,
          );
          expect(fromStaff.outcome.code, OutcomeCode.forbidden);
          expect(
            fromStaff.outcome.reason,
            'A staff account is closed, not changed.',
          );
          expect(
            (await Student.db.findById(session, staff.id))!.role,
            StudentRole.college_staff,
          );

          final up = await endpoints.admin.setStudentRole(
            developer.calls,
            student.id,
            StudentRole.developer,
          );
          expect(up.outcome.code, OutcomeCode.success);
          final down = await endpoints.admin.setStudentRole(
            developer.calls,
            student.id,
            StudentRole.student,
          );
          expect(down.outcome.code, OutcomeCode.success);
        });
      });

      group('when a developer sets how long an invitation lasts', () {
        test('then 1 to 30 days are accepted and anything else is '
            'refused', () async {
          final definition = settingDefinition(SettingKeys.staffInviteDays)!;
          expect(definition.defaultValue, 7);
          for (final value in ['0', '31', '2.5']) {
            final refused = await endpoints.admin.setSetting(
              developer.calls,
              SettingKeys.staffInviteDays,
              value,
            );
            expect(
              refused.outcome.code,
              OutcomeCode.invalid_input,
              reason: value,
            );
          }
          for (final value in ['1', '30']) {
            final ok = await endpoints.admin.setSetting(
              developer.calls,
              SettingKeys.staffInviteDays,
              value,
            );
            expect(ok.outcome.code, OutcomeCode.success, reason: value);
          }
          // The test database is shared with the other files: leave the rule at its default.
          await endpoints.admin.resetSetting(
            developer.calls,
            SettingKeys.staffInviteDays,
          );
        });
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
