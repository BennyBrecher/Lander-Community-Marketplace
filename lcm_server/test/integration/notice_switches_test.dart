// The six switches of the Settings page as the server keeps them: one switch covers several kinds of notice, no
// saved row means on, and off stops the bell's number and the push but never the notice. And the pushes themselves:
// a queue that is down never makes a saved action look failed.
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/notifications/notification_groups.dart';
import 'package:lcm_server/src/notifications/notifications_service.dart';
import 'package:lcm_server/src/notifications/push_job_queue.dart';
import 'package:lcm_server/src/ratings/ratings_service.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

/// A queue that is down: every job it is handed fails.
class _BrokenPushQueue implements PushJobQueue {
  int asked = 0;

  @override
  Future<void> enqueue(Session session, PushJob job) async {
    asked++;
    throw StateError('The push queue is down.');
  }
}

void main() {
  withServerpod(
    'Given students who switch notices off',
    (sessionBuilder, endpoints) {
      const notifications = NotificationsService();
      late Session session;
      late Category category;
      late RecordingPushQueue queue;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        category = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('tech-repair'),
        ))!;
      });
      setUp(() {
        resetRateLimits();
        queue = RecordingPushQueue();
        NotificationsService.pushQueue = queue;
      });
      tearDownAll(() {
        NotificationsService.pushQueue = PushNotConfigured();
        RatingsService.clock = DateTime.now;
      });

      Future<ActionResult> flip(
        TestStudent who,
        NotificationKind kind,
        bool on,
      ) => endpoints.notifications.setNotificationSetting(who.calls, kind, on);

      Future<Set<NotificationKind>> off(TestStudent who) async =>
          (await endpoints.notifications.myNotificationKindsOff(
            who.calls,
          )).toSet();

      Future<int> settingRows(TestStudent who) => NotificationSetting.db.count(
        session,
        where: (t) => t.studentId.equals(who.id),
      );

      Future<Notification> tell(TestStudent who, NotificationKind kind) =>
          session.db.transaction(
            (tx) => notifications.addInTransaction(
              session,
              tx,
              recipientId: who.id,
              actorId: null,
              kind: kind,
              subjectKind: NotificationSubjectKind.service,
              subjectId: 2000000000,
            ),
          );

      test('FN40: when one kind is switched off or on '
          'then every kind of its switch goes with it, for that student '
          'only', () async {
        final who = await makeStudent(sessionBuilder);
        final other = await makeStudent(sessionBuilder);
        expect(await off(who), isEmpty, reason: 'no saved row means on');

        for (final group in NotificationGroups.values) {
          for (final kind in group.kinds) {
            final result = await flip(who, kind, false);
            expect(result.outcome.code, OutcomeCode.success);
            expect(await off(who), group.kinds, reason: kind.name);
            // Any other kind of the switch turns the whole of it back on.
            await flip(who, group.kinds.last, true);
            expect(await off(who), isEmpty, reason: kind.name);
          }
        }
        expect(await off(other), isEmpty);
        expect(await settingRows(other), 0);
        // One row for each kind there is, however often it was flipped.
        expect(await settingRows(who), NotificationKind.values.length - 1);
      });

      test('FN41: when a kind joins a switch the student had off '
          'then it is off for them too', () async {
        final who = await makeStudent(sessionBuilder);
        // The row of a student who switched Looking For off before request_expiring existed.
        await NotificationSetting.db.insertRow(
          session,
          NotificationSetting(
            studentId: who.id,
            kind: NotificationKind.bounty_claim,
            pushEnabled: false,
          ),
        );
        expect(await off(who), NotificationGroups.lookingFor.kinds);
        final notice = await tell(who, NotificationKind.request_expiring);
        await notifications.queuePushIfWanted(session, notice);
        expect(queue.jobs, isEmpty);
      });

      test('FN42: when the kind is one the server does not know '
          'then it is refused in words and nothing is saved', () async {
        final who = await makeStudent(sessionBuilder);
        final result = await flip(who, NotificationKind.unknown, false);
        expect(result.outcome.code, OutcomeCode.invalid_input);
        expect(result.outcome.reason, NotificationsService.noSuchSwitch);
        expect(await settingRows(who), 0);
        expect(await off(who), isEmpty);
      });

      test('FN43: when a switch is off '
          'then the bell\'s number leaves its kinds out and the list still '
          'shows them', () async {
        final who = await makeStudent(sessionBuilder);
        await tell(who, NotificationKind.service_rated);
        await tell(who, NotificationKind.rating_report_kept);
        await tell(who, NotificationKind.bookmark);
        Future<(int, int)> bell(int? level) async {
          final result = await endpoints.notifications.listMyNotifications(
            who.calls,
            level: level,
            pageSize: 30,
          );
          return (result.items.length, result.unreadCount);
        }

        expect(await bell(1), (3, 3));
        await flip(who, NotificationKind.student_rated, false);
        expect(await bell(1), (3, 1));
        expect(await bell(null), (2, 1));
        await flip(who, NotificationKind.student_rated, true);
        expect(await bell(1), (3, 3));
      });

      test('FN44: when a notice goes to many students '
          'then only those who switched its kind off get no push', () async {
        final untouched = await makeStudent(sessionBuilder);
        final on = await makeStudent(sessionBuilder);
        final switchedOff = await makeStudent(sessionBuilder);
        final otherOff = await makeStudent(sessionBuilder);
        await flip(on, NotificationKind.outbid, true);
        await flip(switchedOff, NotificationKind.outbid, false);
        await flip(otherOff, NotificationKind.bookmark, false);
        final notices = await session.db.transaction(
          (tx) => notifications.addManyInTransaction(
            session,
            tx,
            recipientIds: [untouched.id, on.id, switchedOff.id, otherOff.id],
            actorId: null,
            kind: NotificationKind.auction_canceled,
            subjectKind: NotificationSubjectKind.auction,
            subjectId: 2000000000,
          ),
        );
        await notifications.queuePushesIfWanted(session, notices);
        expect(queue.jobs.map((j) => j.recipientId), [
          untouched.id,
          on.id,
          otherOff.id,
        ]);
      });

      test('FN45: when the caller\'s account is closed '
          'then asking which kinds are off fails in words, and never answers '
          '"none"', () async {
        final who = await makeStudent(sessionBuilder);
        await flip(who, NotificationKind.bookmark, false);
        await Student.db.updateById(
          session,
          who.id,
          columnValues: (t) => [t.deletedAt(DateTime.now().toUtc())],
        );
        await expectLater(
          endpoints.notifications.myNotificationKindsOff(who.calls),
          throwsA(
            isA<LcmFailure>().having(
              (f) => f.code,
              'code',
              isNot(OutcomeCode.temporary_failure),
            ),
          ),
        );
      });

      group('FN46: when the push queue is down', () {
        late _BrokenPushQueue broken;
        late TestStudent owner;
        late TestStudent other;
        late TestStudent staff;
        setUp(() async {
          owner = await makeStudent(sessionBuilder);
          other = await makeStudent(sessionBuilder);
          staff = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder),
            StudentRole.college_staff,
          );
          broken = _BrokenPushQueue();
          NotificationsService.pushQueue = broken;
        });

        /// The action was saved, its push was tried, and the student is told that it worked.
        void went(Outcome outcome, {int pushes = 1}) {
          expect(outcome.code, OutcomeCode.success);
          expect(broken.asked, pushes);
          broken.asked = 0;
        }

        Future<Service> shop({
          ServiceStatus status = ServiceStatus.available,
        }) => Service.db.insertRow(
          session,
          Service(
            collegeId: owner.row.collegeId,
            ownerId: owner.id,
            categoryId: category.id!,
            name: 'Haircuts ${requestId().substring(0, 6)}',
            description: 'Dorm haircuts.',
            status: status,
          ),
        );

        test('then a claim and a settle still succeed', () async {
          final postId = (await endpoints.lookingFor.createRequest(
            owner.calls,
            RequestDraft(
              title: 'Desk lamp',
              categoryId: category.id,
              details: 'Any color.',
              budgetCents: 0,
            ),
            requestId(),
          )).postId!;
          final claimed = await endpoints.lookingFor.claimRequest(
            other.calls,
            postId,
            'I have one.',
            requestId(),
          );
          // The claim's notice and the message's.
          went(claimed.outcome, pushes: 2);
          final settled = await endpoints.lookingFor.settleMyRequest(
            owner.calls,
            postId,
            other.id,
            5,
          );
          // The rating's notice and the settle's.
          went(settled.outcome, pushes: 2);
        });

        test('then a bookmark and a service review still succeed', () async {
          final service = await shop();
          final saved = await endpoints.bookmarks.setBookmark(
            other.calls,
            BookmarkTargetKind.service,
            service.id!,
            true,
          );
          went(saved.outcome);
          final waiting = await shop(status: ServiceStatus.pending_review);
          final reviewed = await endpoints.admin.decideService(
            staff.calls,
            waiting.id!,
            true,
          );
          went(reviewed.outcome);
        });

        test('then a rating\'s removal still succeeds, and each of its two '
            'notices is tried', () async {
          final service = await shop();
          final rating = await Rating.db.insertRow(
            session,
            Rating(
              collegeId: service.collegeId,
              raterId: other.id,
              serviceId: service.id,
              stars: 1,
              basedOnKind: RatingBasisKind.service_chat,
              basedOnId: 0,
              reportedAt: DateTime.now().toUtc(),
              reportedBy: owner.id,
            ),
          );
          final removed = await endpoints.admin.removeRating(
            staff.calls,
            rating.id!,
            'Off topic',
          );
          went(removed.outcome, pushes: 2);
        });

        test('then the bell still opens with the asks to rate it just '
            'made', () async {
          final service = await shop();
          final chat = (await endpoints.chat.startConversation(
            other.calls,
            ConversationContextKind.service,
            service.id!,
            'Free tonight?',
            requestId(),
          )).conversationId!;
          await endpoints.chat.sendMessage(
            owner.calls,
            chat,
            'Yes.',
            requestId(),
          );
          broken.asked = 0;
          RatingsService.clock = () =>
              DateTime.now().add(const Duration(days: 2));
          addTearDown(() => RatingsService.clock = DateTime.now);
          final bell = await endpoints.notifications.listMyNotifications(
            other.calls,
            pageSize: 30,
          );
          went(bell.outcome);
          expect(
            bell.items.map((n) => n.kind),
            contains(NotificationKind.rating_ask),
          );
        });
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
