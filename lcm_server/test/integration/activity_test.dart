// Lifetime activity: finished days are written down once and survive later deletes, the test data college is
// never counted, settling twice at once writes nothing twice, and a reset empties the chart.
import 'package:lcm_server/src/admin/activity_service.dart';
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given activity spread over the last five days in two colleges',
    (sessionBuilder, endpoints) {
      const activity = ActivityService();
      late Session session;
      late College lcm;
      late College sample;
      late College testData;
      late TestStudent developer;
      late TestStudent staff;
      late DateTime today;
      late DateTime firstSignUp;
      late int oldListingId;
      var now = DateTime.now().toUtc();

      DateTime daysAgo(int days, {int hour = 12}) =>
          DateTime.utc(today.year, today.month, today.day - days, hour);

      Future<Student> studentAt(College college, DateTime at) =>
          Student.db.insertRow(
            session,
            Student(
              collegeId: college.id!,
              keycloakUserId: UuidValue.fromString(newUserId()),
              email: 'early${newUserId().substring(0, 8)}@student.touro.edu',
              username: 'early-${newUserId().substring(0, 8)}',
              createdAt: at,
            ),
          );

      setUpAll(() async {
        session = sessionBuilder.build();
        final clock = DateTime.now().toUtc();
        today = DateTime.utc(clock.year, clock.month, clock.day);
        lcm = await lander(session);
        sample = await otherCollege(session);
        testData = await College.db.insertRow(
          session,
          College(
            name: 'LCM Test Data College',
            shortName: 'test-data',
            emailDomains: const [],
            isDemo: true,
          ),
        );
        final category = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('textbooks'),
        ))!;

        // Lander: the first sign-up five days ago, with a listing that day; a chat of two messages three
        // days ago. Sample: one sign-up four days ago. The test data college: a seller and a listing dated
        // more than a year back, which must neither count nor move the start.
        firstSignUp = daysAgo(5, hour: 10);
        final early = await studentAt(lcm, firstSignUp);
        oldListingId = (await Listing.db.insertRow(
          session,
          Listing(
            collegeId: lcm.id!,
            sellerId: early.id!,
            categoryId: category.id!,
            title: 'Early lamp',
            description: 'From day one.',
            condition: ListingCondition.good,
            saleFormat: SaleFormat.free,
            createdAt: daysAgo(5, hour: 11),
            updatedAt: daysAgo(5, hour: 11),
          ),
        )).id!;
        final buyer = await studentAt(lcm, daysAgo(4, hour: 9));
        final chat = await Conversation.db.insertRow(
          session,
          Conversation(
            collegeId: lcm.id!,
            contextKind: ConversationContextKind.listing,
            contextId: oldListingId,
          ),
        );
        await Message.db.insert(session, [
          for (final sender in [buyer, early])
            Message(
              conversationId: chat.id!,
              senderId: sender.id!,
              body: 'Hello.',
              createdAt: daysAgo(3),
            ),
        ]);
        await studentAt(sample, daysAgo(4));
        final seller = await studentAt(testData, daysAgo(400));
        await Listing.db.insertRow(
          session,
          Listing(
            collegeId: testData.id!,
            sellerId: seller.id!,
            categoryId: category.id!,
            title: 'Old seed listing',
            description: 'Dated long ago.',
            condition: ListingCondition.good,
            saleFormat: SaleFormat.free,
            createdAt: daysAgo(400),
            updatedAt: daysAgo(400),
          ),
        );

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
      });
      setUp(() {
        resetRateLimits();
        now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
      });
      tearDownAll(() {
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
      });

      DailyCount dayOf(LifetimeActivity a, int ago) =>
          a.days.singleWhere((d) => d.day == daysAgo(ago, hour: 0));

      test('when a developer reads every college then counting starts at the '
          'first real row and each finished day holds its counts', () async {
        final result = await endpoints.admin.getLifetimeActivity(
          developer.calls,
        );
        expect(result.outcome.code, OutcomeCode.success);
        final a = result.activity!;
        expect(a.collegeId, isNull);
        expect(a.countingSince, firstSignUp);
        expect(a.days, hasLength(6));
        expect(a.days.first.day, daysAgo(5, hour: 0));
        expect(a.days.last.day, today);

        final five = dayOf(a, 5);
        expect([five.signUps, five.listings, five.messages], [1, 1, 0]);
        final four = dayOf(a, 4);
        expect(four.signUps, 2); // one in Lander, one in Sample
        expect(dayOf(a, 3).messages, 2);
        expect([dayOf(a, 2).signUps, dayOf(a, 1).signUps], [0, 0]);
        // Today is counted live: at least the developer and the staff member signed up today.
        expect(a.days.last.signUps, greaterThanOrEqualTo(2));
        expect(a.signUps, a.days.fold<int>(0, (n, d) => n + d.signUps));
        expect(a.listings, 1);
        expect(a.messages, 2);

        // The start was written down, so deleting the earliest row cannot move it.
        expect(
          await Setting.db.findFirstRow(
            session,
            where: (t) => t.key.equals(ActivityService.countingSinceKey),
          ),
          isNotNull,
        );
      });

      test('when a counted row is deleted later then the finished day keeps '
          'its count', () async {
        await Message.db.deleteWhere(
          session,
          where: (t) => t.createdAt < daysAgo(2, hour: 0),
        );
        await Conversation.db.deleteWhere(
          session,
          where: (t) => t.contextId.equals(oldListingId),
        );
        await Listing.db.deleteWhere(
          session,
          where: (t) => t.id.equals(oldListingId),
        );
        final a = (await endpoints.admin.getLifetimeActivity(
          developer.calls,
        )).activity!;
        expect(dayOf(a, 5).listings, 1);
        expect(dayOf(a, 3).messages, 2);
        expect(a.countingSince, firstSignUp);
      });

      test('when settling runs twice at once then each day is written once '
          'and the test data college never', () async {
        await Future.wait([activity.settle(session), activity.settle(session)]);
        await activity.settle(session);
        final rows = await ActivityDay.db.find(session);
        // Two real colleges, five finished days each.
        expect(rows, hasLength(10));
        expect(rows.where((r) => r.collegeId == testData.id), isEmpty);
        expect(
          {for (final r in rows) '${r.collegeId} ${r.day}'},
          hasLength(10),
        );
      });

      test('when staff ask for another college then they get their own, and '
          'a developer may name one', () async {
        final mine = (await endpoints.admin.getLifetimeActivity(
          staff.calls,
          collegeId: sample.id,
        )).activity!;
        expect(mine.collegeId, lcm.id);
        expect(dayOf(mine, 4).signUps, 1);

        final theirs = (await endpoints.admin.getLifetimeActivity(
          developer.calls,
          collegeId: sample.id,
        )).activity!;
        expect(theirs.collegeId, sample.id);
        expect(theirs.collegeName, sample.name);
        expect(dayOf(theirs, 4).signUps, 1);
        expect(dayOf(theirs, 5).signUps, 0);
      });

      test('when a student asks, or a developer names the test data '
          'college, then it is refused', () async {
        final student = await makeStudent(sessionBuilder);
        final refused = await endpoints.admin.getLifetimeActivity(
          student.calls,
        );
        expect(refused.outcome.code, OutcomeCode.forbidden);
        expect(refused.activity, isNull);

        final demo = await endpoints.admin.getLifetimeActivity(
          developer.calls,
          collegeId: testData.id,
        );
        expect(demo.outcome.code, OutcomeCode.forbidden);
      });

      test('when the reset is asked without the words, without a fresh '
          'sign-in, or by staff, then nothing changes', () async {
        final before = await ActivityDay.db.count(session);
        final words = await endpoints.admin.resetLifetimeActivity(
          developer.calls,
          'reset',
        );
        expect(words.outcome.code, OutcomeCode.invalid_input);
        expect(words.outcome.field, 'confirm');

        AdminGate.signInTimeForTests = (_) =>
            now.subtract(const Duration(hours: 2));
        final stale = await endpoints.admin.resetLifetimeActivity(
          developer.calls,
          'reset activity',
        );
        expect(stale.outcome.field, AdminGate.freshSignInField);
        AdminGate.signInTimeForTests = (_) => now;

        final byStaff = await endpoints.admin.resetLifetimeActivity(
          staff.calls,
          'reset activity',
        );
        expect(byStaff.outcome.code, OutcomeCode.forbidden);
        expect(await ActivityDay.db.count(session), before);
      });

      test('when a developer resets then the saved days are gone and only '
          'rows made afterwards count', () async {
        final result = await endpoints.admin.resetLifetimeActivity(
          developer.calls,
          '  Reset Activity ',
        );
        expect(result.outcome.code, OutcomeCode.success);
        expect(await ActivityDay.db.count(session), 0);
        final line = (await AdminAudit.db.findFirstRow(
          session,
          where: (t) => t.action.equals('activity.reset'),
        ))!;
        expect(line.actorId, developer.id);

        final after = (await endpoints.admin.getLifetimeActivity(
          developer.calls,
        )).activity!;
        expect(after.days, hasLength(1));
        expect(after.signUps, 0);
        expect(after.countingSince!.isAfter(firstSignUp), isTrue);

        await makeStudent(sessionBuilder);
        final later = (await endpoints.admin.getLifetimeActivity(
          developer.calls,
        )).activity!;
        expect(later.signUps, 1);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
