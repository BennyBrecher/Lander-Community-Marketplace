// Operations: who may stop the database and how, how a stopped database is started without a sign-in, and the
// dashboard's readings of AWS (SDD 6.5; course constraint C2). AWS itself is a stand-in here (fake_cloud.dart);
// the rules around it are the real ones.
import 'dart:io';

import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/operations/cloud/rds_request.dart';
import 'package:lcm_server/src/operations/ops_service.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'fake_cloud.dart';
import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

const passphrase = 'four quiet maple lanterns';

// Made-up queue addresses: the fake answers for them; nothing here is a real account.
const notificationQueue =
    'https://sqs.us-east-2.amazonaws.com/000000000000/lcm-notifications';
const notificationDlq =
    'https://sqs.us-east-2.amazonaws.com/000000000000/lcm-notifications-dlq';
const imageQueue =
    'https://sqs.us-east-2.amazonaws.com/000000000000/lcm-images';
const imageDlq =
    'https://sqs.us-east-2.amazonaws.com/000000000000/lcm-images-dlq';

void main() {
  // No test can call run() itself (it would start a second server), so its text is read instead.
  test('Given the server\'s run() when it starts '
      'then the start time is taken before the server can answer', () {
    final source = File('lib/server.dart').readAsStringSync();
    final marked = source.indexOf(
      RegExp(
        r'^  OpsService\.startedAt = DateTime\.now\(\)\.toUtc\(\);',
        multiLine: true,
      ),
    );
    expect(marked, isNonNegative);
    expect(marked, lessThan(source.indexOf('await pod.start()')));
  });

  withServerpod(
    'Given a server with AWS settings and a start passphrase',
    (sessionBuilder, endpoints) {
      late FakeCloud cloud;
      late TestStudent developer;
      late TestStudent student;
      var now = DateTime.utc(2026, 12, 2, 12);

      void install({
        String? startPassphrase = passphrase,
        bool aws = true,
        bool queues = false,
      }) {
        cloud = FakeCloud();
        final settings = OpsSettings(startPassphrase: startPassphrase);
        AdminGate.settings = settings;
        OpsService.instance = OpsService(
          cloudSettings: aws
              ? CloudSettings(
                  region: 'us-east-2',
                  databaseInstanceId: 'lcm-test',
                  photoBucket: 'lcm-test-photos',
                  notificationQueueUrl: queues ? notificationQueue : null,
                  notificationDeadLetterUrl: queues ? notificationDlq : null,
                  imageQueueUrl: queues ? imageQueue : null,
                  imageDeadLetterUrl: queues ? imageDlq : null,
                )
              : null,
          settings: settings,
          gateway: aws ? cloud : null,
          wrongPassphrasePause: Duration.zero,
          clock: () => now,
        );
      }

      setUpAll(() async {
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        student = await makeStudent(sessionBuilder);
      });
      setUp(() {
        now = DateTime.utc(2026, 12, 2, 12);
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        install();
      });
      tearDownAll(() {
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
        OpsService.instance = OpsService.fromEnvironment();
      });

      Future<List<AdminAudit>> auditLines(String action) => AdminAudit.db.find(
        sessionBuilder.build(),
        where: (t) => t.action.equals(action),
        orderBy: (t) => t.id.desc(),
      );

      group('when a developer opens the AWS overview', () {
        test('then every part is there, read through a built describe '
            'request', () async {
          final result = await endpoints.admin.getCloudOverview(
            developer.calls,
            refresh: false,
          );
          expect(result.outcome.code, OutcomeCode.success);
          final overview = result.overview!;
          expect(overview.configured, isTrue);
          expect(overview.stopAllowed, isTrue);
          expect(overview.database!.status, 'available');
          expect(overview.database!.connections, 12);
          expect(overview.email!.productionAccess, isFalse);
          expect(overview.machine!.statusCheckFailed, isFalse);
          expect(overview.alarms, hasLength(1));
          expect(overview.storage!.bucket, 'lcm-test-photos');
          expect(cloud.sent.single.action, RdsAction.describe);
          expect(cloud.sent.single.instanceId, 'lcm-test');
        });

        test('then one part failing leaves the others standing, with a '
            'sentence where the failed part would be', () async {
          cloud.emailFailure = StateError(
            'AccessDeniedException: not authorized to perform ses:GetAccount',
          );
          final overview = (await endpoints.admin.getCloudOverview(
            developer.calls,
            refresh: false,
          )).overview!;
          expect(overview.email, isNull);
          expect(overview.emailError, contains('lacks a permission'));
          expect(overview.database, isNotNull);
          expect(overview.alarms, isNotNull);
        });

        test('then a second look within half a minute is answered from '
            'memory, and Refresh asks AWS again', () async {
          await endpoints.admin.getCloudOverview(
            developer.calls,
            refresh: false,
          );
          await endpoints.admin.getCloudOverview(
            developer.calls,
            refresh: false,
          );
          expect(cloud.emailReads, 1);
          await endpoints.admin.getCloudOverview(
            developer.calls,
            refresh: true,
          );
          expect(cloud.emailReads, 2);
        });

        test('then a server without AWS settings says so calmly', () async {
          install(aws: false);
          final result = await endpoints.admin.getCloudOverview(
            developer.calls,
            refresh: false,
          );
          expect(result.outcome.code, OutcomeCode.success);
          expect(result.overview!.configured, isFalse);
          expect(result.overview!.database, isNull);
        });

        void expectNotSetUp(List<QueueFigures> queues) {
          expect(queues.map((q) => q.key), ['notification', 'image']);
          for (final queue in queues) {
            expect(queue.configured, isFalse);
            expect(queue.deadLetterConfigured, isFalse);
            expect(queue.waiting, 0);
            expect(queue.oldestAgeSeconds, isNull);
            expect(queue.deadLetterWaiting, isNull);
            expect(queue.problem, isNull);
          }
        }

        test('then with no queue addresses set both queues say "not set '
            'up" and AWS is never asked about a queue', () async {
          install(aws: false);
          expectNotSetUp(
            (await endpoints.admin.getCloudOverview(
              developer.calls,
              refresh: true,
            )).overview!.queues,
          );
          install();
          final overview = (await endpoints.admin.getCloudOverview(
            developer.calls,
            refresh: true,
          )).overview!;
          expect(overview.database, isNotNull);
          expectNotSetUp(overview.queues);
          expect(cloud.queueReads, isEmpty);
        });

        test('then with the addresses set each queue shows its jobs, the '
            'oldest job\'s age and its dead-letter queue', () async {
          install(queues: true);
          cloud.queues[notificationQueue] = (
            waiting: 4,
            inFlight: 2,
            delayed: 1,
            oldestAgeSeconds: 37,
          );
          cloud.queues[imageDlq] = (
            waiting: 3,
            inFlight: 0,
            delayed: 0,
            oldestAgeSeconds: 900,
          );
          final queues = (await endpoints.admin.getCloudOverview(
            developer.calls,
            refresh: true,
          )).overview!.queues;
          expect(queues.map((q) => q.key), ['notification', 'image']);
          final notification = queues[0];
          expect(notification.configured, isTrue);
          expect(notification.waiting, 4);
          expect(notification.inFlight, 2);
          expect(notification.delayed, 1);
          expect(notification.oldestAgeSeconds, 37);
          expect(notification.deadLetterConfigured, isTrue);
          expect(notification.deadLetterWaiting, 0);
          expect(notification.problem, isNull);
          final image = queues[1];
          expect(image.configured, isTrue);
          expect(image.waiting, 0);
          expect(image.oldestAgeSeconds, isNull);
          expect(image.deadLetterWaiting, 3);
          expect(
            cloud.queueReads.toSet(),
            {notificationQueue, notificationDlq, imageQueue, imageDlq},
          );
        });

        test('then a queue AWS refuses gets a sentence, and the rest of the '
            'overview still answers', () async {
          install(queues: true);
          cloud.queueFailures[imageQueue] = StateError(
            'AccessDenied: not authorized to perform sqs:GetQueueAttributes',
          );
          cloud.queueFailures[notificationDlq] = StateError('Queue is gone');
          final result = await endpoints.admin.getCloudOverview(
            developer.calls,
            refresh: true,
          );
          expect(result.outcome.code, OutcomeCode.success);
          final overview = result.overview!;
          expect(overview.database, isNotNull);
          expect(overview.email, isNotNull);
          final image = overview.queues[1];
          expect(image.configured, isTrue);
          expect(image.problem, contains('lacks a permission'));
          expect(image.waiting, 0);
          expect(image.deadLetterWaiting, 0);
          final notification = overview.queues[0];
          expect(notification.problem, startsWith('Its dead-letter queue:'));
          expect(notification.deadLetterWaiting, isNull);
        });

        test('then staff who are not developers are refused and no queue is '
            'read', () async {
          install(queues: true);
          final staff = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder),
            StudentRole.college_staff,
          );
          final result = await endpoints.admin.getCloudOverview(
            staff.calls,
            refresh: true,
          );
          expect(result.outcome.code, OutcomeCode.forbidden);
          expect(result.overview, isNull);
          expect(cloud.queueReads, isEmpty);
        });
      });

      group('when someone asks to stop the database', () {
        test('then a student is refused and nothing is sent to AWS', () async {
          final result = await endpoints.admin.stopDatabase(
            student.calls,
            'lcm-test',
          );
          expect(result.outcome.code, OutcomeCode.forbidden);
          expect(cloud.sent, isEmpty);
        });

        test('then a developer whose password was typed long ago is asked '
            'to sign in again', () async {
          AdminGate.signInTimeForTests = (_) =>
              now.subtract(const Duration(hours: 2));
          final result = await endpoints.admin.stopDatabase(
            developer.calls,
            'lcm-test',
          );
          expect(result.outcome.code, OutcomeCode.forbidden);
          expect(result.outcome.field, AdminGate.freshSignInField);
          expect(cloud.sent, isEmpty);
        });

        test('then it is refused while no start passphrase is set, because '
            'LCM could not start it again', () async {
          install(startPassphrase: null);
          final result = await endpoints.admin.stopDatabase(
            developer.calls,
            'lcm-test',
          );
          expect(result.outcome.code, OutcomeCode.forbidden);
          expect(result.outcome.reason, contains('LCM_OPS_START_PASSPHRASE'));
          expect(cloud.sent, isEmpty);
          // And the overview says so up front, so the dashboard can explain before anyone types.
          final overview = (await endpoints.admin.getCloudOverview(
            developer.calls,
            refresh: true,
          )).overview!;
          expect(overview.stopAllowed, isFalse);
        });

        test('then the wrong name typed stops nothing', () async {
          final result = await endpoints.admin.stopDatabase(
            developer.calls,
            'lcm-prod',
          );
          expect(result.outcome.code, OutcomeCode.invalid_input);
          expect(result.outcome.field, 'confirm');
          expect(cloud.sent, isEmpty);
        });

        test('then a database that is not available is left alone', () async {
          cloud.status = 'backing-up';
          final result = await endpoints.admin.stopDatabase(
            developer.calls,
            'lcm-test',
          );
          expect(result.outcome.code, OutcomeCode.forbidden);
          expect(result.outcome.reason, contains('backing-up'));
          expect(cloud.sent.map((r) => r.action), [RdsAction.describe]);
        });

        test('then with both keys, a fresh sign-in and the right name it is '
            'stopped, and the log line is saved first', () async {
          final result = await endpoints.admin.stopDatabase(
            developer.calls,
            'lcm-test',
          );
          expect(result.outcome.code, OutcomeCode.success);
          expect(result.status, 'stopping');
          expect(cloud.sent.map((r) => r.action), [
            RdsAction.describe,
            RdsAction.stop,
          ]);
          expect(cloud.sent.last.awsActionName, 'StopDBInstance');
          final line = (await auditLines('database.stop')).first;
          expect(line.actorId, developer.id);
          expect(line.detail, contains('lcm-test'));
        });

        test('then an AWS refusal reaches the developer in words', () async {
          cloud.rdsFailure = StateError(
            'AccessDenied: not authorized to perform rds:StopDBInstance',
          );
          final result = await endpoints.admin.stopDatabase(
            developer.calls,
            'lcm-test',
          );
          expect(result.outcome.code, OutcomeCode.temporary_failure);
          expect(result.outcome.reason, contains('rds:StopDBInstance'));
        });
      });

      group('when the database is stopped and nobody can sign in', () {
        test('then the right passphrase starts it with no sign-in at '
            'all', () async {
          cloud.status = 'stopped';
          final result = await endpoints.operations.startDatabase(
            sessionBuilder,
            passphrase,
          );
          expect(result.outcome.code, OutcomeCode.success);
          expect(result.status, 'starting');
          expect(cloud.sent.last.action, RdsAction.start);
        });

        test('then a wrong passphrase starts nothing', () async {
          cloud.status = 'stopped';
          final result = await endpoints.operations.startDatabase(
            sessionBuilder,
            'four quiet maple lantern',
          );
          expect(result.outcome.code, OutcomeCode.forbidden);
          expect(cloud.sent, isEmpty);
        });

        test('then after eight wrong tries every try is refused for a '
            'quarter of an hour, the right one too', () async {
          cloud.status = 'stopped';
          for (var i = 0; i < 8; i++) {
            await endpoints.operations.startDatabase(
              sessionBuilder,
              'guess $i',
            );
          }
          final locked = await endpoints.operations.startDatabase(
            sessionBuilder,
            passphrase,
          );
          expect(locked.outcome.code, OutcomeCode.temporary_failure);
          expect(cloud.sent, isEmpty);

          now = now.add(const Duration(minutes: 16));
          final later = await endpoints.operations.startDatabase(
            sessionBuilder,
            passphrase,
          );
          expect(later.outcome.code, OutcomeCode.success);
        });

        test('then starting a database that is already running changes '
            'nothing and answers its status', () async {
          final result = await endpoints.operations.startDatabase(
            sessionBuilder,
            passphrase,
          );
          expect(result.outcome.code, OutcomeCode.success);
          expect(result.status, 'available');
          expect(cloud.sent.map((r) => r.action), [RdsAction.describe]);
        });

        test('then a server with no passphrase set offers no start', () async {
          install(startPassphrase: null);
          cloud.status = 'stopped';
          final result = await endpoints.operations.startDatabase(
            sessionBuilder,
            '',
          );
          expect(result.outcome.code, OutcomeCode.forbidden);
          expect(cloud.sent, isEmpty);
        });

        test('then the start is written to the log the next time a '
            'developer opens the dashboard', () async {
          cloud.status = 'stopped';
          await endpoints.operations.startDatabase(sessionBuilder, passphrase);
          final before = (await auditLines('database.start')).length;
          await endpoints.admin.getCloudOverview(
            developer.calls,
            refresh: false,
          );
          final after = await auditLines('database.start');
          expect(after.length, before + 1);
          expect(after.first.actorName, 'status page');
        });
      });

      group('when a developer uses the other AWS buttons', () {
        test('then a snapshot is named with the time and sent through the '
            'builder', () async {
          final result = await endpoints.admin.snapshotDatabase(
            developer.calls,
          );
          expect(result.outcome.code, OutcomeCode.success);
          final request = cloud.sent.last;
          expect(request.action, RdsAction.snapshot);
          expect(request.snapshotId, 'lcm-test-manual-20261202-120000');
        });

        test('then the month\'s cost is read once and kept for a day, '
            'because each reading costs a cent', () async {
          final first = await endpoints.admin.getMonthCost(
            developer.calls,
            refresh: false,
          );
          expect(first.monthToDateUsd, '3.41');
          await endpoints.admin.getMonthCost(developer.calls, refresh: false);
          expect(cloud.costReads, 1);

          await endpoints.admin.getMonthCost(developer.calls, refresh: true);
          expect(cloud.costReads, 2);

          now = now.add(const Duration(hours: 25));
          await endpoints.admin.getMonthCost(developer.calls, refresh: false);
          expect(cloud.costReads, 3);
        });

        test('then a tester address is passed to SES, and the log keeps '
            'only its domain', () async {
          final bad = await endpoints.admin.addTesterEmail(
            developer.calls,
            'not an address',
          );
          expect(bad.outcome.code, OutcomeCode.invalid_input);
          expect(cloud.addedAddresses, isEmpty);

          final good = await endpoints.admin.addTesterEmail(
            developer.calls,
            ' Tester.One@Example.edu ',
          );
          expect(good.outcome.code, OutcomeCode.success);
          expect(cloud.addedAddresses, ['tester.one@example.edu']);
          final line = (await auditLines('email.add_tester')).first;
          expect(line.detail, contains('example.edu'));
          expect(line.detail, isNot(contains('tester.one')));
        });

        test('then the health card reads the database it is talking '
            'to', () async {
          final result = await endpoints.admin.getHealth(developer.calls);
          expect(result.outcome.code, OutcomeCode.success);
          final health = result.health!;
          expect(health.databaseOk, isTrue);
          expect(health.databaseVersion, isNotNull);
          expect(health.databaseSizeBytes, greaterThan(0));
          expect(health.migrationVersion, isNotNull);
        });

        test('then the health card says when the server started, however '
            'late it is first asked', () async {
          final before = OpsService.startedAt;
          addTearDown(() => OpsService.startedAt = before);
          final started = DateTime.utc(2026, 12, 2, 11, 42);
          OpsService.startedAt = started;
          now = started.add(const Duration(minutes: 14));
          final result = await endpoints.admin.getHealth(developer.calls);
          expect(result.outcome.code, OutcomeCode.success);
          expect(result.health!.serverStartedAt, started);
        });

        test('then none of them answers a student', () async {
          expect(
            (await endpoints.admin.getCloudOverview(
              student.calls,
              refresh: false,
            )).outcome.code,
            OutcomeCode.forbidden,
          );
          expect(
            (await endpoints.admin.snapshotDatabase(
              student.calls,
            )).outcome.code,
            OutcomeCode.forbidden,
          );
          expect(
            (await endpoints.admin.getMonthCost(
              student.calls,
              refresh: false,
            )).outcome.code,
            OutcomeCode.forbidden,
          );
          expect(
            (await endpoints.admin.getHealth(student.calls)).outcome.code,
            OutcomeCode.forbidden,
          );
          expect(
            (await endpoints.admin.addTesterEmail(
              student.calls,
              'a@b.edu',
            )).outcome.code,
            OutcomeCode.forbidden,
          );
          expect(cloud.sent, isEmpty);
          expect(cloud.costReads, 0);
        });
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
