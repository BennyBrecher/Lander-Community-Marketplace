// What the student who reported a rating is told about it (ratings/ratings_service.dart): that staff kept it or
// removed it, and, when staff change their mind, only the last of the two.
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/notifications/notifications_service.dart';
import 'package:lcm_server/src/notifications/push_job_queue.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given students who report ratings to staff',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent staff;
      late TestStudent owner;
      late TestStudent writer;
      late Service shop;
      late Category category;
      late RecordingPushQueue queue;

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
        queue = RecordingPushQueue();
        NotificationsService.pushQueue = queue;
        owner = await makeStudent(sessionBuilder);
        writer = await makeStudent(sessionBuilder);
        shop = await Service.db.insertRow(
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
      });
      tearDownAll(() => NotificationsService.pushQueue = PushNotConfigured());

      /// A rating of the service, or of [person] for a settled post, written by [by].
      Future<int> rating({TestStudent? by, TestStudent? person}) async =>
          (await Rating.db.insertRow(
            session,
            Rating(
              collegeId: owner.row.collegeId,
              raterId: (by ?? writer).id,
              serviceId: person == null ? shop.id : null,
              ratedStudentId: person?.id,
              stars: 1,
              body: 'Rude words',
              basedOnKind: person == null
                  ? RatingBasisKind.service_chat
                  : RatingBasisKind.looking_for,
              basedOnId: 77,
            ),
          )).id!;

      Future<int> reported({TestStudent? by}) async {
        final id = await rating(by: by);
        final result = await endpoints.ratings.reportRating(owner.calls, id);
        expect(result.outcome.code, OutcomeCode.success);
        return id;
      }

      Future<void> remove(int id) async => expect(
        (await endpoints.admin.removeRating(
          staff.calls,
          id,
          'Abusive words',
        )).outcome.code,
        OutcomeCode.success,
      );
      Future<void> restore(int id) async => expect(
        (await endpoints.admin.restoreRating(staff.calls, id)).outcome.code,
        OutcomeCode.success,
      );
      Future<void> keep(int id) async => expect(
        (await endpoints.admin.keepRating(staff.calls, id)).outcome.code,
        OutcomeCode.success,
      );

      Future<List<Notification>> told(TestStudent who) => Notification.db.find(
        session,
        where: (t) =>
            t.recipientId.equals(who.id) & t.kind.inSet({kept, removed}),
        orderBy: (t) => t.id,
      );

      test('FN20: when staff keep a reported rating '
          'then its reporter is told, and nobody else', () async {
        await keep(await reported());
        final notice = (await told(owner)).single;
        expect(notice.kind, kept);
        expect(notice.actorId, isNull);
        expect(notice.subjectKind, NotificationSubjectKind.service);
        expect(notice.subjectId, shop.id);
        expect(await told(writer), isEmpty);
        expect(queue.jobs.map((j) => j.notificationId), [notice.id]);
      });

      test('FN21: when staff remove a reported rating '
          'then its reporter and its writer are each told their own '
          'half, and only the writer reads why', () async {
        final id = await reported();
        await remove(id);
        final toReporter = (await told(owner)).single;
        expect(toReporter.kind, removed);
        expect(toReporter.actorId, isNull);
        expect(toReporter.subjectId, shop.id);
        expect(await told(writer), isEmpty);
        final toWriter = (await Notification.db.findFirstRow(
          session,
          where: (t) =>
              t.recipientId.equals(writer.id) &
              t.kind.equals(NotificationKind.rating_removed),
        ))!;
        expect(toWriter.staffReason, 'Abusive words');
        expect(toReporter.staffReason, isNull);
        expect(queue.jobs.map((j) => j.notificationId).toSet(), {
          toReporter.id,
          toWriter.id,
        });

        final view = (await endpoints.notifications.listMyNotifications(
          owner.calls,
          pageSize: 30,
          level: 1,
        )).items.firstWhere((n) => n.kind == removed);
        expect(view.subjectTitle, shop.name);
        expect(view.actorUsername, isNull);
        expect(view.staffReason, isNull);
        Future<List<NotificationView>> writersBell() async =>
            (await endpoints.notifications.listMyNotifications(
              writer.calls,
              pageSize: 30,
              level: 1,
            )).items;
        expect((await writersBell()).single.staffReason, 'Abusive words');

        // Put back: neither of them is told a reason any more.
        await restore(id);
        expect(await writersBell(), isEmpty);
        expect((await told(owner)).single.staffReason, isNull);
      });

      test('FN22: when the rating was never reported '
          'then its removal and its return tell no reporter', () async {
        final id = await rating();
        await remove(id);
        await restore(id);
        expect(await told(owner), isEmpty);
        expect(await told(staff), isEmpty);
      });

      test('FN23: when staff put a removed rating back '
          'then its reporter\'s bell says kept, the report is closed, and '
          'the notice about another rating stays', () async {
        final other = await makeStudent(sessionBuilder);
        final first = await reported();
        final second = await reported(by: other);
        await remove(first);
        await remove(second);
        final (one, two) = switch (await told(owner)) {
          [final a, final b] => (a, b),
          final all => throw StateError('${all.length} notices'),
        };

        await restore(second);
        expect((await told(owner)).map((n) => (n.id == one.id, n.kind)), [
          (true, removed),
          (false, kept),
        ]);
        expect(await Notification.db.findById(session, two.id!), isNull);
        final row = (await Rating.db.findById(session, second))!;
        expect(row.removedAt, isNull);
        expect(row.reportedAt, isNull);
        expect(row.reportedBy, isNull);

        await restore(first);
        expect((await told(owner)).map((n) => n.kind), [kept, kept]);

        // The report is closed, so it cannot be decided a second time.
        final again = await endpoints.admin.keepRating(staff.calls, first);
        expect(again.outcome.code, OutcomeCode.forbidden);
      });

      test('FN23: when the older of two removed ratings is put back first '
          'then the notice about the newer one stays', () async {
        final other = await makeStudent(sessionBuilder);
        final first = await reported();
        final second = await reported(by: other);
        await remove(first);
        await remove(second);
        final newer = (await told(owner)).last;
        await restore(first);
        expect((await told(owner)).map((n) => (n.id == newer.id, n.kind)), [
          (true, removed),
          (false, kept),
        ]);
      });

      test('FN24: when the rating is about a person '
          'then the notice points where that rating\'s other notices '
          'do', () async {
        final id = await rating(person: owner);
        await endpoints.ratings.reportRating(owner.calls, id);
        await keep(id);
        final notice = (await told(owner)).single;
        expect(notice.subjectKind, NotificationSubjectKind.looking_for);
        expect(notice.subjectId, 77);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
