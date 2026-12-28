// The edges of what staff's decision on a rating tells its reporter and its writer (ratings/ratings_service.dart),
// beside rating_report_notices_test.dart: a rating whose removal told its reporter nothing, a developer who decides
// their own report, the writer's bell after a rating is put back, a report that meets a removal, and a rating the
// clean-up deletes while staff decide on it. Found by the review of the server half
// (reports/export-F/review-server-B.md, B1, B2 and B7, and the end of review-server-A.md).
import 'dart:async';

import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/notifications/notifications_service.dart';
import 'package:lcm_server/src/notifications/push_job_queue.dart';
import 'package:lcm_server/src/ratings/ratings_service.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given ratings that staff decide on',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent staff;
      late TestStudent owner;
      late TestStudent writer;
      late Service shop;
      late Category category;
      late RecordingPushQueue queue;
      var now = DateTime.now().toUtc();

      const limit = Timeout(Duration(seconds: 60));
      const kept = NotificationKind.rating_report_kept;
      const removed = NotificationKind.rating_report_removed;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        staff = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.college_staff,
        );
        category = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('barber-grooming'),
        ))!;
      });
      setUp(() async {
        resetRateLimits();
        now = DateTime.now().toUtc();
        // A developer needs the dashboard's gate open, as staff_notices_test.dart opens it.
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        queue = RecordingPushQueue();
        NotificationsService.pushQueue = queue;
        owner = await makeStudent(sessionBuilder);
        writer = await makeStudent(sessionBuilder);
        shop = await _shop(session, owner, category);
      });
      tearDownAll(() {
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
        NotificationsService.pushQueue = PushNotConfigured();
      });

      /// A rating of [of] by [by]; with [removedAt], one staff removed then, reported an hour before by
      /// [reportedBy].
      Future<int> rating({
        required TestStudent by,
        required Service of,
        DateTime? removedAt,
        int? reportedBy,
      }) async => (await Rating.db.insertRow(
        session,
        Rating(
          collegeId: of.collegeId,
          raterId: by.id,
          serviceId: of.id,
          stars: 1,
          body: 'Rude words',
          basedOnKind: RatingBasisKind.service_chat,
          basedOnId: 77,
          removedAt: removedAt,
          removedBy: removedAt == null ? null : staff.id,
          removedReason: removedAt == null ? null : 'Abusive words',
          reportedAt: reportedBy == null
              ? null
              : (removedAt ?? now).subtract(const Duration(hours: 1)),
          reportedBy: reportedBy,
        ),
      )).id!;

      void ok(Outcome outcome) => expect(outcome.code, OutcomeCode.success);

      Future<void> report(TestStudent by, int id) async =>
          ok((await endpoints.ratings.reportRating(by.calls, id)).outcome);
      Future<void> remove(TestStudent by, int id) async => ok(
        (await endpoints.admin.removeRating(
          by.calls,
          id,
          'Abusive words',
        )).outcome,
      );
      Future<void> restore(int id) async =>
          ok((await endpoints.admin.restoreRating(staff.calls, id)).outcome);

      Future<List<Notification>> told(TestStudent who) => Notification.db.find(
        session,
        where: (t) =>
            t.recipientId.equals(who.id) & t.kind.inSet({kept, removed}),
        orderBy: (t) => t.id,
      );

      Future<List<Notification>> toldRemoved(TestStudent rater) =>
          Notification.db.find(
            session,
            where: (t) =>
                t.recipientId.equals(rater.id) &
                t.kind.equals(NotificationKind.rating_removed),
            orderBy: (t) => t.id,
          );

      Future<TestStudent> aDeveloper() async => promote(
        sessionBuilder,
        await makeStudent(sessionBuilder),
        StudentRole.developer,
      );

      test('FN25: when a rating whose removal told its reporter nothing is '
          'put back '
          'then the notice about another removed rating of the same service '
          'stays', () async {
        // Removed three weeks ago, by a server that did not tell reporters yet: no notice to the owner.
        final old = await rating(
          by: writer,
          of: shop,
          removedAt: now.subtract(const Duration(days: 21)),
          reportedBy: owner.id,
        );
        // A second rating of the same service, reported and removed today: the owner is told.
        final fresh = await rating(
          by: await makeStudent(sessionBuilder),
          of: shop,
        );
        await report(owner, fresh);
        await remove(staff, fresh);
        final aboutFresh = (await told(owner)).single;
        expect(aboutFresh.kind, removed);

        await restore(old);

        // The fresh rating is still removed, so its notice must still be there; the old one is told as kept.
        expect(
          await Notification.db.findById(session, aboutFresh.id!),
          isNotNull,
          reason:
              'restoring one rating took away the notice about another, '
              'which is still removed',
        );
        expect((await told(owner)).map((n) => n.kind), [removed, kept]);
      });

      test('FN26: when a developer decides the report they made themselves '
          'then they are not told what they just did, and get no '
          'push', () async {
        final developer = await aDeveloper();
        final own = await _shop(session, developer, category);
        final first = await rating(by: writer, of: own);
        await report(developer, first);
        ok((await endpoints.admin.keepRating(developer.calls, first)).outcome);
        expect(await told(developer), isEmpty);
        expect(queue.jobs, isEmpty);

        // The same for a removal: the writer is told, the developer who reported and removed it is not.
        final other = await makeStudent(sessionBuilder);
        final second = await rating(by: other, of: own);
        await report(developer, second);
        await remove(developer, second);
        expect(await told(developer), isEmpty);
        expect(queue.jobs.map((j) => j.notificationId), [
          (await toldRemoved(other)).single.id,
        ]);
      });

      test('FN26: when a rating its own reporter removed is put back '
          'then their notice about a rating other staff removed right after '
          'it stays', () async {
        final developer = await aDeveloper();
        final own = await _shop(session, developer, category);
        final first = await rating(by: writer, of: own);
        final second = await rating(
          by: await makeStudent(sessionBuilder),
          of: own,
        );
        await report(developer, first);
        await report(developer, second);
        await remove(developer, first);
        await remove(staff, second);
        final aboutSecond = (await told(developer)).single;

        await restore(first);
        expect(
          (await told(developer)).map((n) => (n.id == aboutSecond.id, n.kind)),
          [(true, removed), (false, kept)],
        );
      });

      test('FN27: when staff put a removed rating back '
          'then its writer\'s bell no longer says it was removed, and still '
          'says so about a rating that stays removed', () async {
        final id = await rating(by: writer, of: shop);
        final elsewhere = await rating(
          by: writer,
          of: await _shop(session, owner, category),
        );
        await remove(staff, id);
        await remove(staff, elsewhere);
        final [aboutThis, aboutOther] = await toldRemoved(writer);
        expect(aboutThis.subjectId, shop.id);

        await restore(id);
        expect(
          (await toldRemoved(writer)).map((n) => n.id),
          [aboutOther.id],
          reason: 'the rating is shown and counted again',
        );
      });

      test('FN28: when a rating is reported in the moment staff remove it '
          'then the report is not written on the removed rating', () async {
        final id = await rating(by: writer, of: shop);
        final held = await holdRow(session, 'rating', id);
        final removing = remove(staff, id);
        final Future<ActionResult> reporting;
        try {
          await waitForLockWaiters(session, 1);
          // The report has read the rating as not removed; its write waits behind the removal.
          reporting = endpoints.ratings.reportRating(owner.calls, id);
          await waitForLockWaiters(session, 2);
        } finally {
          await held.release();
        }
        await removing;
        await reporting;

        final row = (await Rating.db.findById(session, id))!;
        expect(row.removedAt, isNotNull);
        expect(row.reportedAt, isNull);
        expect(row.reportedBy, isNull);
        expect(await told(owner), isEmpty);
      }, timeout: limit);

      test('FN29: when the rating and its service are deleted while staff '
          'decide on it '
          'then the answer is the one for a rating that never '
          'existed', () async {
        final id = await rating(by: writer, of: shop);
        final deleted = Completer<void>();
        final letGo = Completer<void>();
        // What the clean-up does to a service that is due, held open until the decision waits for the service.
        final cleanUp = session.db.transaction<void>((tx) async {
          await Rating.db.deleteWhere(
            session,
            where: (t) => t.id.equals(id),
            transaction: tx,
          );
          await Service.db.deleteWhere(
            session,
            where: (t) => t.id.equals(shop.id!),
            transaction: tx,
          );
          deleted.complete();
          await letGo.future;
        });
        await deleted.future;
        final deciding = endpoints.admin.removeRating(
          staff.calls,
          id,
          'Abusive words',
        );
        try {
          await waitForLockWaiters(session, 1);
        } finally {
          letGo.complete();
          await cleanUp;
        }
        final late = (await deciding).outcome;
        final never = (await endpoints.admin.removeRating(
          staff.calls,
          id,
          'Abusive words',
        )).outcome;
        expect(late.code, OutcomeCode.forbidden);
        expect(late.reason, RatingsService.noSuchRating);
        expect((late.code, late.reason), (never.code, never.reason));
      }, timeout: limit);
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}

Future<Service> _shop(Session session, TestStudent owner, Category category) =>
    Service.db.insertRow(
      session,
      Service(
        collegeId: owner.row.collegeId,
        ownerId: owner.id,
        categoryId: category.id!,
        name: 'Dorm cuts ${requestId().substring(0, 6)}',
        description: 'Fades and trims.',
        status: ServiceStatus.available,
      ),
    );
