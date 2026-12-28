// The warning before a Looking For post runs out (LookingForService.warnExpiring): once per life of the post, never
// to a closed account, and gone from the bell once the post no longer ends. A file of its own, because the step
// looks at every post there is: in a shared file it would warn about another test's.
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/businesses/looking_for_service.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/notifications/notifications_service.dart';
import 'package:lcm_server/src/notifications/push_job_queue.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given Looking For posts that are about to run out',
    (sessionBuilder, endpoints) {
      const posts = LookingForService();
      late Session session;
      late TestStudent owner;
      late Category category;
      late RecordingPushQueue queue;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        category = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('rides'),
        ))!;
      });
      setUp(() async {
        resetRateLimits();
        final now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        queue = RecordingPushQueue();
        NotificationsService.pushQueue = queue;
        owner = await makeStudent(sessionBuilder);
        // Every test starts with no post of an earlier one in reach.
        await Notification.db.deleteWhere(
          session,
          where: (t) => t.id.notEquals(null),
        );
        await BountyClaim.db.deleteWhere(
          session,
          where: (t) => t.id.notEquals(null),
        );
        await LookingForPost.db.deleteWhere(
          session,
          where: (t) => t.id.notEquals(null),
        );
      });
      tearDownAll(() {
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
        NotificationsService.pushQueue = PushNotConfigured();
      });

      /// A post that ends [left] from now.
      Future<int> endingIn(
        Duration left, {
        TestStudent? by,
        LookingForStatus status = LookingForStatus.open,
      }) async => (await LookingForPost.db.insertRow(
        session,
        LookingForPost(
          collegeId: owner.row.collegeId,
          requesterId: (by ?? owner).id,
          categoryId: category.id!,
          title: 'Ride home ${requestId().substring(0, 6)}',
          details: 'Friday afternoon.',
          status: status,
          expiresAt: DateTime.now().toUtc().add(left),
        ),
      )).id!;

      Future<List<Notification>> warnings(int postId) => Notification.db.find(
        session,
        where: (t) =>
            t.kind.equals(NotificationKind.request_expiring) &
            t.subjectKind.equals(NotificationSubjectKind.looking_for) &
            t.subjectId.equals(postId),
      );

      const twoDays = Duration(days: 2);

      test('FN30: when a post ends within the warning '
          'then its owner is told once, with when it ends', () async {
        final id = await endingIn(twoDays);
        final far = await endingIn(const Duration(days: 4));
        final over = await endingIn(const Duration(seconds: -1));
        final closed = await endingIn(
          twoDays,
          status: LookingForStatus.expired,
        );
        final settled = await endingIn(
          twoDays,
          status: LookingForStatus.settled,
        );

        expect(await posts.warnExpiring(session, days: 3), 1);
        final notice = (await warnings(id)).single;
        expect(notice.recipientId, owner.id);
        expect(notice.actorId, isNull);
        expect(queue.jobs.map((j) => j.notificationId), [notice.id]);
        for (final other in [far, over, closed, settled]) {
          expect(await warnings(other), isEmpty);
        }
        // The next hour's run says nothing new, and neither does a longer warning set on the Rules page.
        expect(await posts.warnExpiring(session, days: 3), 0);
        expect(await posts.warnExpiring(session, days: 3), 0);
        expect(await warnings(id), hasLength(1));
        expect(await posts.warnExpiring(session, days: 5), 1);
        expect(await warnings(id), hasLength(1));
        expect(await warnings(far), hasLength(1));

        final view = (await endpoints.notifications.listMyNotifications(
          owner.calls,
          pageSize: 30,
          level: 1,
        )).items.firstWhere((n) => n.subjectId == id);
        final post = (await LookingForPost.db.findById(session, id))!;
        expect(view.kind, NotificationKind.request_expiring);
        expect(view.subjectTitle, post.title);
        expect(view.subjectEndsAt!.isAtSameMomentAs(post.expiresAt), isTrue);
      });

      test('FN31: when a warned post is renewed '
          'then the notice goes, and it is warned about again near its new '
          'end', () async {
        final id = await endingIn(twoDays);
        await posts.warnExpiring(session, days: 3);
        expect(await warnings(id), hasLength(1));

        final renewed = await endpoints.lookingFor.renewMyRequest(
          owner.calls,
          id,
        );
        expect(renewed.outcome.code, OutcomeCode.success);
        expect(await warnings(id), isEmpty);
        expect(await posts.warnExpiring(session, days: 3), 0);

        // Twenty-eight days later.
        await LookingForPost.db.updateById(
          session,
          id,
          columnValues: (t) => [
            t.expiresAt(DateTime.now().toUtc().add(twoDays)),
          ],
        );
        expect(await posts.warnExpiring(session, days: 3), 1);
        expect(await warnings(id), hasLength(1));
      });

      test('FN31: when a notice of the life before is still there '
          'then it does not stand in the way of this life\'s', () async {
        final id = await endingIn(twoDays);
        await posts.warnExpiring(session, days: 3);
        // Made just before this life of the post began: its end minus 30 days.
        await Notification.db.updateWhere(
          session,
          columnValues: (t) => [
            t.createdAt(
              DateTime.now().toUtc().subtract(
                const Duration(days: 28, minutes: 1),
              ),
            ),
          ],
          where: (t) => t.subjectId.equals(id),
        );
        expect(await posts.warnExpiring(session, days: 3), 1);
        expect(await warnings(id), hasLength(2));
      });

      test('FN32: when the owner\'s account is closed '
          'then nobody is warned', () async {
        final gone = await makeStudent(sessionBuilder);
        final id = await endingIn(twoDays, by: gone);
        await Student.db.updateById(
          session,
          gone.id,
          columnValues: (t) => [t.deletedAt(DateTime.now().toUtc())],
        );
        expect(await posts.warnExpiring(session, days: 3), 0);
        expect(await warnings(id), isEmpty);
      });

      test('FN33: when a warned post is settled, closed or taken down '
          'then the warning goes with it', () async {
        final developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        final helper = await makeStudent(sessionBuilder);
        final settled = await endingIn(twoDays);
        final closed = await endingIn(twoDays);
        final byStaff = await endingIn(twoDays);
        await endpoints.lookingFor.claimRequest(
          helper.calls,
          settled,
          'I can drive you.',
          requestId(),
        );
        expect(await posts.warnExpiring(session, days: 3), 3);

        final outcomes = [
          (await endpoints.lookingFor.settleMyRequest(
            owner.calls,
            settled,
            helper.id,
            5,
          )).outcome,
          (await endpoints.lookingFor.closeMyRequest(
            owner.calls,
            closed,
          )).outcome,
          (await endpoints.admin.closeRequest(
            developer.calls,
            byStaff,
            reason: 'Not allowed here.',
          )).outcome,
        ];
        expect(outcomes.map((o) => o.code).toSet(), {OutcomeCode.success});
        for (final id in [settled, closed, byStaff]) {
          expect(await warnings(id), isEmpty);
        }
      });

      test('FN34: when it only counts '
          'then it says how many it would warn and changes nothing', () async {
        final id = await endingIn(twoDays);
        await endingIn(const Duration(days: 1));
        expect(await posts.warnExpiring(session, days: 3, countOnly: true), 2);
        expect(await warnings(id), isEmpty);
        expect(await Notification.db.count(session), 0);
        expect(queue.jobs, isEmpty);
        // The count was right.
        expect(await posts.warnExpiring(session, days: 3), 2);
        expect(await posts.warnExpiring(session, days: 3, countOnly: true), 0);
      });

      test('FN35: when more posts are due than one run may warn '
          'then the ones that end first go first', () async {
        final later = await endingIn(twoDays);
        final sooner = await endingIn(const Duration(hours: 5));
        expect(await posts.warnExpiring(session, days: 3, limit: 1), 1);
        expect(await warnings(sooner), hasLength(1));
        expect(await warnings(later), isEmpty);
        expect(await posts.warnExpiring(session, days: 3, limit: 1), 1);
        expect(await warnings(later), hasLength(1));
      });

      test('FN36: when the owner renews while the run looks at the post '
          'then no warning is sent', () async {
        final id = await endingIn(twoDays);
        final held = await holdRow(session, 'looking_for_post', id);
        addTearDown(held.release);
        // First in line for the row: the renewal. Second: the run, which read its list before the renewal landed.
        final renewal = endpoints.lookingFor.renewMyRequest(owner.calls, id);
        await waitForLockWaiters(session, 1);
        final run = posts.warnExpiring(session, days: 3);
        await waitForLockWaiters(session, 2);
        await held.release();
        expect((await renewal).outcome.code, OutcomeCode.success);
        expect(await run, 0);
        expect(await warnings(id), isEmpty);
      });

      test('FN37: when saving one warning fails '
          'then the others are still sent', () async {
        final bad = await endingIn(const Duration(hours: 5));
        final good = await endingIn(twoDays);
        await session.db.unsafeSimpleExecute('''
CREATE FUNCTION refuse_one() RETURNS trigger AS \$\$
BEGIN
  IF NEW.subject_id = $bad THEN RAISE EXCEPTION 'refused'; END IF;
  RETURN NEW;
END \$\$ LANGUAGE plpgsql;
CREATE TRIGGER refuse_one BEFORE INSERT ON notification
  FOR EACH ROW EXECUTE FUNCTION refuse_one();
''');
        addTearDown(
          () => session.db.unsafeSimpleExecute(
            'DROP TRIGGER refuse_one ON notification; '
            'DROP FUNCTION refuse_one();',
          ),
        );
        expect(await posts.warnExpiring(session, days: 3), 1);
        expect(await warnings(bad), isEmpty);
        expect(await warnings(good), hasLength(1));
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
