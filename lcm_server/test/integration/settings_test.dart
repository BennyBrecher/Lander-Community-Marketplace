// The Rules page: who may read and change the rules, what is refused, the audit line, and that a change is
// used by the very next request (the in-memory copy is cleared at once).
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/recommendations/recommendations_service.dart';
import 'package:lcm_server/src/settings/settings_registry.dart';
import 'package:lcm_server/src/settings/settings_service.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given a developer, a staff member and a student',
    (sessionBuilder, endpoints) {
      const settings = SettingsService();
      late Session session;
      late TestStudent developer;
      late TestStudent staff;
      late TestStudent student;

      setUpAll(() async {
        session = sessionBuilder.build();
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
      });
      setUp(() async {
        resetRateLimits();
        AdminGate.settings = const OpsSettings();
        await Setting.db.deleteWhere(
          session,
          where: (t) => t.key.inSet({for (final d in settingsRegistry) d.key}),
        );
        SettingsService.forgetCached();
      });
      tearDownAll(() async {
        await Setting.db.deleteWhere(
          session,
          where: (t) => t.key.inSet({for (final d in settingsRegistry) d.key}),
        );
        SettingsService.forgetCached();
        AdminGate.settings = OpsSettings.fromEnvironment();
      });

      Future<int> ruleRows() => Setting.db.count(
        session,
        where: (t) => t.key.inSet({for (final d in settingsRegistry) d.key}),
      );

      SettingRow rowOf(SettingsResult result, String key) =>
          result.settings.singleWhere((row) => row.key == key);

      test('when a student or staff asks then every Rules call is '
          'refused', () async {
        for (final who in [student, staff]) {
          final answers = [
            (await endpoints.admin.listSettings(who.calls)).outcome,
            (await endpoints.admin.setSetting(
              who.calls,
              SettingKeys.viewPoints,
              '2',
            )).outcome,
            (await endpoints.admin.resetSetting(
              who.calls,
              SettingKeys.viewPoints,
            )).outcome,
          ];
          expect(answers.map((o) => o.code).toSet(), {OutcomeCode.forbidden});
        }
        expect(await ruleRows(), 0);
      });

      test('when a developer lists the rules then each holds today\'s '
          'value as its default', () async {
        final result = await endpoints.admin.listSettings(developer.calls);
        expect(result.outcome.code, OutcomeCode.success);
        expect(
          result.settings.map((r) => r.key),
          [for (final d in settingsRegistry) d.key],
        );
        final view = rowOf(result, SettingKeys.viewPoints);
        expect(view.value, '1');
        expect(view.defaultValue, '1');
        expect(view.kind, SettingKind.decimal);
        expect(view.changed, isFalse);
        expect(view.updatedByUsername, isNull);
        expect(rowOf(result, SettingKeys.conversationPoints).value, '4');
        expect(rowOf(result, SettingKeys.interestHalfLifeDays).value, '30');
        final retention = rowOf(result, SettingKeys.unlistedRetentionDays);
        expect(retention.value, '30');
        expect(retention.kind, SettingKind.days);
        expect(retention.min, 1);
        expect(retention.max, 365);
        final warning = rowOf(result, SettingKeys.expiryWarningDays);
        expect(warning.key, 'looking_for.expiry_warning_days');
        expect((warning.value, warning.min, warning.max), ('3', 1, 14));
        final cleanup = rowOf(result, SettingKeys.cleanupDeletesOn);
        expect(cleanup.key, 'cleanup.deletes_on');
        expect((cleanup.value, cleanup.min, cleanup.max), ('1', 0, 1));
      });

      test('when a value is out of range, of the wrong kind, or the rule '
          'does not exist then it is refused naming the field', () async {
        final tooBig = await endpoints.admin.setSetting(
          developer.calls,
          SettingKeys.unlistedRetentionDays,
          '400',
        );
        expect(tooBig.outcome.code, OutcomeCode.invalid_input);
        expect(tooBig.outcome.field, SettingKeys.unlistedRetentionDays);
        expect(tooBig.outcome.reason, contains('1 to 365'));

        final halfDay = await endpoints.admin.setSetting(
          developer.calls,
          SettingKeys.unlistedRetentionDays,
          '2.5',
        );
        expect(halfDay.outcome.code, OutcomeCode.invalid_input);

        final words = await endpoints.admin.setSetting(
          developer.calls,
          SettingKeys.viewPoints,
          'lots',
        );
        expect(words.outcome.field, SettingKeys.viewPoints);

        final negative = await endpoints.admin.setSetting(
          developer.calls,
          SettingKeys.bidPoints,
          '-1',
        );
        expect(negative.outcome.code, OutcomeCode.invalid_input);

        final unknown = await endpoints.admin.setSetting(
          developer.calls,
          'interest.made_up',
          '3',
        );
        expect(unknown.outcome.code, OutcomeCode.invalid_input);
        expect(unknown.outcome.field, 'key');

        expect(await ruleRows(), 0);
      });

      test('when a developer changes a rule then the next request uses it, '
          'and the log keeps the old and new value', () async {
        // Read once so the old value sits in memory.
        expect(
          await settings.decimal(session, SettingKeys.viewPoints),
          viewPoints,
        );
        final result = await endpoints.admin.setSetting(
          developer.calls,
          SettingKeys.viewPoints,
          ' 2.50 ',
        );
        expect(result.outcome.code, OutcomeCode.success);
        final row = rowOf(result, SettingKeys.viewPoints);
        expect(row.value, '2.5');
        expect(row.changed, isTrue);
        expect(row.updatedByUsername, developer.row.username);
        expect(row.updatedAt, isNotNull);
        expect(await settings.decimal(session, SettingKeys.viewPoints), 2.5);

        final line = (await AdminAudit.db.findFirstRow(
          session,
          where: (t) => t.action.equals('setting.change'),
          orderBy: (t) => t.id.desc(),
        ))!;
        expect(line.actorId, developer.id);
        expect(line.detail, contains('from 1 to 2.5'));

        // Opening a listing now earns the new number of points.
        final seller = await makeStudent(sessionBuilder);
        final viewer = await makeStudent(sessionBuilder);
        final listingId = (await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(),
          requestId(),
        )).listingId!;
        await endpoints.listings.getListing(viewer.calls, listingId);
        final interest = await UserCategoryInterest.db.findFirstRow(
          session,
          where: (t) => t.studentId.equals(viewer.id),
        );
        expect(interest!.score, closeTo(2.5, 0.01));
      });

      test('when the retention rule changes then a listing unlisted '
          'afterwards is kept that long', () async {
        await endpoints.admin.setSetting(
          developer.calls,
          SettingKeys.unlistedRetentionDays,
          '7',
        );
        final seller = await makeStudent(sessionBuilder);
        final listingId = (await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(),
          requestId(),
        )).listingId!;
        await endpoints.listings.delistMyListing(seller.calls, listingId);
        final listing = (await Listing.db.findById(session, listingId))!;
        expect(
          listing.deleteAfter!.difference(listing.unlistedAt!),
          const Duration(days: 7),
        );
      });

      test('when a developer resets a rule then its default is back and '
          'the reset is logged', () async {
        await endpoints.admin.setSetting(
          developer.calls,
          SettingKeys.interestHalfLifeDays,
          '10',
        );
        expect(
          await settings.days(session, SettingKeys.interestHalfLifeDays),
          const Duration(days: 10),
        );
        final result = await endpoints.admin.resetSetting(
          developer.calls,
          SettingKeys.interestHalfLifeDays,
        );
        final row = rowOf(result, SettingKeys.interestHalfLifeDays);
        expect(row.value, '30');
        expect(row.changed, isFalse);
        expect(
          await settings.days(session, SettingKeys.interestHalfLifeDays),
          defaultInterestHalfLife,
        );
        final line = (await AdminAudit.db.findFirstRow(
          session,
          where: (t) => t.action.equals('setting.reset'),
          orderBy: (t) => t.id.desc(),
        ))!;
        expect(line.detail, contains('from 10'));
      });

      test('when the developer who changed a rule is deleted then the rule '
          'keeps its value and loses only the name', () async {
        final other = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        await endpoints.admin.setSetting(
          other.calls,
          SettingKeys.bidPoints,
          '6',
        );
        AdminGate.signInTimeForTests = (_) => DateTime.now().toUtc();
        try {
          final removed = await endpoints.admin.deleteStudent(
            developer.calls,
            other.id,
            other.row.username,
          );
          expect(removed.outcome.code, OutcomeCode.success);
        } finally {
          AdminGate.signInTimeForTests = null;
        }
        final result = await endpoints.admin.listSettings(developer.calls);
        final row = rowOf(result, SettingKeys.bidPoints);
        expect(row.value, '6');
        expect(row.updatedByUsername, isNull);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
