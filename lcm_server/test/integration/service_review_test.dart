// The service review queue: what the reviewer sees, the reason a turned-down service must carry, and the
// owner's notification.
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/notifications/notifications_service.dart';
import 'package:lcm_server/src/notifications/push_job_queue.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

/// Keeps every push job instead of sending it.
class _RecordingQueue implements PushJobQueue {
  final List<PushJob> jobs = [];

  @override
  Future<void> enqueue(Session session, PushJob job) async => jobs.add(job);
}

void main() {
  withServerpod(
    'Given a service waiting for review',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent staff;
      late TestStudent owner;
      late Service waiting;
      late _RecordingQueue queue;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        staff = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.college_staff,
        );
        owner = await makeStudent(sessionBuilder);
        await NotificationSetting.db.insertRow(
          session,
          NotificationSetting(
            studentId: owner.id,
            kind: NotificationKind.service_reviewed,
            pushEnabled: true,
          ),
        );
      });
      setUp(() async {
        resetRateLimits();
        queue = _RecordingQueue();
        NotificationsService.pushQueue = queue;
        final category = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('barber-grooming'),
        ))!;
        waiting = await Service.db.insertRow(
          session,
          Service(
            collegeId: owner.row.collegeId,
            ownerId: owner.id,
            categoryId: category.id!,
            name: 'Dorm cuts ${requestId().substring(0, 6)}',
            description: 'Fades and trims in the dorm.',
            contactNote: 'Message me on LCM.',
            priceNote: '15 dollars a cut',
            hours: 'Sunday to Thursday evenings',
            area: 'Third floor lounge',
          ),
        );
      });
      tearDownAll(() => NotificationsService.pushQueue = PushNotConfigured());

      test('when staff open the queue then each row shows price, hours, area '
          'and contact', () async {
        final result = await endpoints.admin.listReviewQueue(staff.calls);
        final row = result.services.singleWhere((s) => s.id == waiting.id);
        expect(row.priceNote, '15 dollars a cut');
        expect(row.hours, 'Sunday to Thursday evenings');
        expect(row.area, 'Third floor lounge');
        expect(row.contactNote, 'Message me on LCM.');
      });

      test('when staff turn it down without a reason, or with one too short '
          'or too long, then it is refused and stays waiting', () async {
        for (final reason in [null, '', '  no ', 'x' * 301]) {
          final result = await endpoints.admin.decideService(
            staff.calls,
            waiting.id!,
            false,
            reason: reason,
          );
          expect(result.outcome.code, OutcomeCode.invalid_input);
          expect(result.outcome.field, 'reason');
        }
        final row = (await Service.db.findById(session, waiting.id!))!;
        expect(row.status, ServiceStatus.pending_review);
        expect(row.reviewNote, isNull);
        expect(
          await Notification.db.count(
            session,
            where: (t) =>
                t.subjectKind.equals(NotificationSubjectKind.service) &
                t.subjectId.equals(waiting.id!),
          ),
          0,
        );
      });

      test('when staff turn it down with a reason then the reason is saved and '
          'logged, and the owner is notified and pushed', () async {
        final result = await endpoints.admin.decideService(
          staff.calls,
          waiting.id!,
          false,
          reason: '  Please add your prices and hours.  ',
        );
        expect(result.outcome.code, OutcomeCode.success);
        final row = (await Service.db.findById(session, waiting.id!))!;
        expect(row.status, ServiceStatus.rejected);
        expect(row.reviewNote, 'Please add your prices and hours.');

        final line = (await AdminAudit.db.findFirstRow(
          session,
          where: (t) =>
              t.action.equals('service.reject') & t.targetId.equals(waiting.id),
        ))!;
        expect(line.detail, contains('Please add your prices and hours.'));

        final notice = (await Notification.db.findFirstRow(
          session,
          where: (t) =>
              t.subjectKind.equals(NotificationSubjectKind.service) &
              t.subjectId.equals(waiting.id!),
        ))!;
        expect(notice.recipientId, owner.id);
        expect(notice.actorId, staff.id);
        expect(notice.kind, NotificationKind.service_reviewed);
        expect(notice.staffReason, 'Please add your prices and hours.');
        expect(queue.jobs.map((j) => j.notificationId), [notice.id]);
      });

      test('when staff approve it then no reason is needed, an old note is '
          'cleared, and the owner is notified', () async {
        await Service.db.updateRow(
          session,
          waiting.copyWith(reviewNote: 'An old note.'),
        );
        final result = await endpoints.admin.decideService(
          staff.calls,
          waiting.id!,
          true,
        );
        expect(result.outcome.code, OutcomeCode.success);
        final row = (await Service.db.findById(session, waiting.id!))!;
        expect(row.status, ServiceStatus.available);
        expect(row.reviewNote, isNull);
        final notices = await Notification.db.find(
          session,
          where: (t) =>
              t.recipientId.equals(owner.id) &
              t.subjectId.equals(waiting.id!) &
              t.kind.equals(NotificationKind.service_reviewed),
        );
        expect(notices.single.staffReason, isNull);
        expect(queue.jobs, hasLength(1));
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
