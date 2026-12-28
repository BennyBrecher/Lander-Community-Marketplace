// What a student is told when LCM staff take down or remove one of their posts (admin/admin_service.dart): a listing,
// a service and a Looking For post, each told once, never to a developer about their own post, and taken back when
// the post is put back or renewed.
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/notifications/notifications_service.dart';
import 'package:lcm_server/src/notifications/push_job_queue.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

const _posts = [
  NotificationSubjectKind.listing,
  NotificationSubjectKind.service,
  NotificationSubjectKind.looking_for,
];

void main() {
  withServerpod(
    'Given a developer who takes posts down',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent developer;
      late TestStudent owner;
      late Category serviceCategory;
      late Category requestCategory;
      late RecordingPushQueue queue;
      var now = DateTime.now().toUtc();

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        serviceCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('tech-repair'),
        ))!;
        requestCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('rides'),
        ))!;
      });
      setUp(() async {
        resetRateLimits();
        now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        queue = RecordingPushQueue();
        NotificationsService.pushQueue = queue;
        owner = await makeStudent(sessionBuilder);
      });
      tearDownAll(() {
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
        NotificationsService.pushQueue = PushNotConfigured();
      });

      /// A post of [who]'s that is up, with its title.
      Future<(int, String)> post(
        NotificationSubjectKind kind, {
        TestStudent? who,
      }) async {
        final by = who ?? owner;
        final title = '${kind.name} ${requestId().substring(0, 6)}';
        switch (kind) {
          case NotificationSubjectKind.listing:
            final created = await endpoints.listings.createListing(
              by.calls,
              fixedDraft(title: title),
              requestId(),
            );
            return (created.listingId!, title);
          case NotificationSubjectKind.service:
            final row = await Service.db.insertRow(
              session,
              Service(
                collegeId: by.row.collegeId,
                ownerId: by.id,
                categoryId: serviceCategory.id!,
                name: title,
                description: 'Screens and batteries.',
                status: ServiceStatus.available,
              ),
            );
            return (row.id!, title);
          case _:
            final row = await LookingForPost.db.insertRow(
              session,
              LookingForPost(
                collegeId: by.row.collegeId,
                requesterId: by.id,
                categoryId: requestCategory.id!,
                title: title,
                details: 'Friday afternoon.',
                status: LookingForStatus.open,
                expiresAt: now.add(const Duration(days: 9)),
              ),
            );
            return (row.id!, title);
        }
      }

      Future<ActionResult> takeDown(
        NotificationSubjectKind kind,
        int id, {
        String reason = 'Not allowed here.',
      }) => switch (kind) {
        NotificationSubjectKind.listing => endpoints.admin.setListingListed(
          developer.calls,
          id,
          false,
          reason: reason,
        ),
        NotificationSubjectKind.service => endpoints.admin.setServiceListed(
          developer.calls,
          id,
          false,
          reason: reason,
        ),
        _ => endpoints.admin.closeRequest(
          developer.calls,
          id,
          reason: reason,
        ),
      };

      Future<PurgeReport> delete(
        NotificationSubjectKind kind,
        int id,
        String title, {
        String reason = 'Not allowed here.',
      }) => switch (kind) {
        NotificationSubjectKind.listing => endpoints.admin.deleteListing(
          developer.calls,
          id,
          title,
          reason: reason,
        ),
        NotificationSubjectKind.service => endpoints.admin.deleteService(
          developer.calls,
          id,
          title,
          reason: reason,
        ),
        _ => endpoints.admin.deleteRequest(
          developer.calls,
          id,
          title,
          reason: reason,
        ),
      };

      /// The student's own take-down.
      Future<ActionResult> ownTakeDown(
        NotificationSubjectKind kind,
        int id,
      ) async => switch (kind) {
        NotificationSubjectKind.listing =>
          await endpoints.listings.delistMyListing(owner.calls, id),
        NotificationSubjectKind.service =>
          await endpoints.business.delistMyService(owner.calls, id),
        _ => ActionResult(
          outcome: (await endpoints.lookingFor.closeMyRequest(
            owner.calls,
            id,
          )).outcome,
        ),
      };

      void ok(Outcome outcome) => expect(outcome.code, OutcomeCode.success);

      Future<List<Notification>> about(
        NotificationSubjectKind kind,
        int id,
      ) => Notification.db.find(
        session,
        where: (t) => t.subjectKind.equals(kind) & t.subjectId.equals(id),
        orderBy: (t) => t.id,
      );

      Future<List<NotificationView>> bell(TestStudent who) async =>
          (await endpoints.notifications.listMyNotifications(
            who.calls,
            pageSize: 30,
            level: 1,
          )).items;

      for (final kind in _posts) {
        test('FN10: when a developer takes a ${kind.name} down '
            'then its owner is told once, by title and with the reason, and '
            'not who did it', () async {
          final (id, title) = await post(kind);
          ok((await takeDown(kind, id)).outcome);
          // Again: the listing and the service are off already, and a closed post is refused.
          await takeDown(kind, id, reason: 'Another reason.');

          final row = (await about(kind, id)).single;
          expect(row.kind, NotificationKind.staff_took_down);
          expect(row.recipientId, owner.id);
          expect(row.actorId, isNull);
          expect(row.subjectTitle, title);
          expect(row.staffReason, 'Not allowed here.');
          expect(queue.jobs.map((j) => j.notificationId), [row.id]);
          final view = (await bell(owner)).single;
          expect(view.kind, NotificationKind.staff_took_down);
          expect(view.subjectTitle, title);
          expect(view.staffReason, 'Not allowed here.');
          expect(view.actorUsername, isNull);
        });

        test('FN11: when a developer deletes a ${kind.name} that is up '
            'then the notice outlives it, names it and says why', () async {
          final (id, title) = await post(kind);
          final done = await delete(kind, id, title);
          ok(done.outcome);

          final row = (await about(kind, id)).single;
          expect(row.kind, NotificationKind.staff_deleted);
          expect(row.recipientId, owner.id);
          expect(row.actorId, isNull);
          expect(queue.jobs.map((j) => j.notificationId), [row.id]);
          final view = (await bell(owner)).single;
          expect(view.kind, NotificationKind.staff_deleted);
          expect(view.subjectTitle, title);
          expect(view.staffReason, 'Not allowed here.');
        });

        test('FN12: when a developer deletes a ${kind.name} they had taken '
            'down then its owner is told it is gone, in place of the first '
            'notice, with the delete\'s own reason', () async {
          final (id, title) = await post(kind);
          await takeDown(kind, id, reason: 'The first reason.');
          ok(
            (await delete(kind, id, title, reason: 'The last reason.')).outcome,
          );
          expect((await about(kind, id)).map((n) => (n.kind, n.staffReason)), [
            (NotificationKind.staff_deleted, 'The last reason.'),
          ]);
        });

        test('FN13: when a developer deletes a ${kind.name} its owner had '
            'taken down then nobody is told', () async {
          final (id, title) = await post(kind);
          ok((await ownTakeDown(kind, id)).outcome);
          ok((await delete(kind, id, title)).outcome);
          expect(await about(kind, id), isEmpty);
        });

        test('FN14: when the ${kind.name} is the developer\'s own '
            'then neither its take-down nor its delete tells them', () async {
          final (id, title) = await post(kind, who: developer);
          ok((await takeDown(kind, id)).outcome);
          expect(await about(kind, id), isEmpty);
          ok((await delete(kind, id, title)).outcome);
          final (up, upTitle) = await post(kind, who: developer);
          ok((await delete(kind, up, upTitle)).outcome);
          expect(await about(kind, up), isEmpty);
        });
      }

      test('FN15: when a listing or a service is put back '
          'then the notice goes, and so does what its page said', () async {
        final viewer = await makeStudent(sessionBuilder);

        final (listingId, _) = await post(NotificationSubjectKind.listing);
        Future<bool?> listingSays(TestStudent who) async =>
            (await endpoints.listings.getListing(
              who.calls,
              listingId,
            )).listing?.takenDownByStaff;
        expect(await listingSays(owner), isFalse);
        expect(await listingSays(viewer), isNull);
        await takeDown(NotificationSubjectKind.listing, listingId);
        expect(await listingSays(owner), isTrue);
        expect(await listingSays(viewer), isNull);
        ok(
          (await endpoints.admin.setListingListed(
            developer.calls,
            listingId,
            true,
          )).outcome,
        );
        expect(
          await about(NotificationSubjectKind.listing, listingId),
          isEmpty,
        );
        expect(await listingSays(owner), isFalse);
        // Taken down by its seller now, not by staff.
        await ownTakeDown(NotificationSubjectKind.listing, listingId);
        expect(await listingSays(owner), isFalse);

        final (serviceId, _) = await post(NotificationSubjectKind.service);
        Future<bool?> serviceSays(TestStudent who) async =>
            (await endpoints.business.getService(
              who.calls,
              serviceId,
            )).service?.takenDownByStaff;
        Future<bool?> dashboardSays() async =>
            (await endpoints.business.getMyBusiness(
              owner.calls,
            )).business!.services.single.takenDownByStaff;
        expect(await serviceSays(viewer), isNull);
        await takeDown(NotificationSubjectKind.service, serviceId);
        expect(await serviceSays(owner), isTrue);
        expect(await dashboardSays(), isTrue);
        // Staff may open the page too, and are not told either: it is its owner's.
        final atStaff = await endpoints.business.getService(
          developer.calls,
          serviceId,
        );
        expect(atStaff.service, isNotNull);
        expect(atStaff.service!.takenDownByStaff, isNull);
        ok(
          (await endpoints.admin.setServiceListed(
            developer.calls,
            serviceId,
            true,
          )).outcome,
        );
        expect(
          await about(NotificationSubjectKind.service, serviceId),
          isEmpty,
        );
        expect(await serviceSays(owner), isFalse);
        expect(await dashboardSays(), isFalse);
      });

      test('FN16: when an auction is canceled '
          'then its seller gets that notice alone; an auction without bids '
          'that is unlisted is told as a take-down', () async {
        final canceled = await postAuction(endpoints, session, owner);
        ok(
          (await endpoints.admin.cancelAuction(
            developer.calls,
            canceled.listingId,
            'Not allowed here.',
          )).outcome,
        );
        expect((await bell(owner)).map((n) => n.kind), [
          NotificationKind.auction_canceled,
        ]);

        final seller = await makeStudent(sessionBuilder);
        final unlisted = await postAuction(endpoints, session, seller);
        ok(
          (await takeDown(
            NotificationSubjectKind.listing,
            unlisted.listingId,
          )).outcome,
        );
        expect((await bell(seller)).map((n) => n.kind), [
          NotificationKind.staff_took_down,
        ]);
      });

      test('FN17: when a post has already run out '
          'then closing it or deleting it tells nobody', () async {
        for (final close in [true, false]) {
          final (id, title) = await post(NotificationSubjectKind.looking_for);
          // Still stored as open: no read has marked it yet.
          await LookingForPost.db.updateById(
            session,
            id,
            columnValues: (t) => [
              t.expiresAt(now.subtract(const Duration(minutes: 1))),
            ],
          );
          ok(
            close
                ? (await takeDown(
                    NotificationSubjectKind.looking_for,
                    id,
                  )).outcome
                : (await delete(
                    NotificationSubjectKind.looking_for,
                    id,
                    title,
                  )).outcome,
          );
          expect(await about(NotificationSubjectKind.looking_for, id), isEmpty);
        }
      });

      test('FN18: when a developer deletes a service that waits for review '
          'then its owner is told; one that was turned down goes without a '
          'word', () async {
        for (final (status, told) in [
          (ServiceStatus.pending_review, 1),
          (ServiceStatus.rejected, 0),
        ]) {
          final (id, title) = await post(NotificationSubjectKind.service);
          await Service.db.updateById(
            session,
            id,
            columnValues: (t) => [t.status(status)],
          );
          ok(
            (await delete(NotificationSubjectKind.service, id, title)).outcome,
          );
          expect(
            await about(NotificationSubjectKind.service, id),
            hasLength(told),
            reason: status.name,
          );
        }
      });

      test('FN19: when its owner renews a post staff closed '
          'then the notice goes, and a later delete of the post they closed '
          'themselves says nothing', () async {
        const kind = NotificationSubjectKind.looking_for;
        final (id, title) = await post(kind);
        await takeDown(kind, id);
        expect(await about(kind, id), hasLength(1));
        ok(
          (await endpoints.lookingFor.renewMyRequest(owner.calls, id)).outcome,
        );
        expect(await about(kind, id), isEmpty);
        ok((await ownTakeDown(kind, id)).outcome);
        ok((await delete(kind, id, title)).outcome);
        expect(await about(kind, id), isEmpty);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
