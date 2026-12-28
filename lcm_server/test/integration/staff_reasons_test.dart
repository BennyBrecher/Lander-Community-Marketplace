// Why staff acted, told to the owner of the thing and to nobody else (admin/admin_service.dart, the reason of export
// F): the six take-downs and deletes ask for a reason, the owner's own notice holds it, and the staff log ends with it.
// The auction cancel's reason is in auction_staff_test.dart, a rating's in rating_report_notices_test.dart, and a
// turned-down service's in service_review_test.dart.
import 'dart:convert';

import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/listings/auction_words.dart';
import 'package:lcm_server/src/notifications/notifications_service.dart';
import 'package:lcm_server/src/notifications/push_job_queue.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

const _listing = NotificationSubjectKind.listing;
const _service = NotificationSubjectKind.service;
const _post = NotificationSubjectKind.looking_for;

const _reload =
    'LCM now asks for a reason here. Reload the dashboard and try again.';

/// The six calls: what each acts on, whether it deletes, its line in the staff log, and its sentence.
const _six = [
  (
    _listing,
    false,
    'listing.unlist',
    'Say in 3 to 300 characters why the listing is taken down. Its seller '
        'will read it.',
  ),
  (
    _listing,
    true,
    'listing.delete',
    'Say in 3 to 300 characters why the listing is deleted. Its seller will '
        'read it.',
  ),
  (
    _service,
    false,
    'service.unlist',
    'Say in 3 to 300 characters why the service is taken down. Its owner '
        'will read it.',
  ),
  (
    _service,
    true,
    'service.delete',
    'Say in 3 to 300 characters why the service is deleted. Its owner will '
        'read it.',
  ),
  (
    _post,
    false,
    'request.close',
    'Say in 3 to 300 characters why the post is closed. The student who '
        'posted it will read it.',
  ),
  (
    _post,
    true,
    'request.delete',
    'Say in 3 to 300 characters why the post is deleted. The student who '
        'posted it will read it.',
  ),
];

void main() {
  withServerpod(
    'Given a developer who says why',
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
        ServiceStatus serviceStatus = ServiceStatus.available,
      }) async {
        final by = who ?? owner;
        final title = '${kind.name} ${requestId().substring(0, 6)}';
        switch (kind) {
          case _listing:
            final created = await endpoints.listings.createListing(
              by.calls,
              fixedDraft(title: title),
              requestId(),
            );
            return (created.listingId!, title);
          case _service:
            final row = await Service.db.insertRow(
              session,
              Service(
                collegeId: by.row.collegeId,
                ownerId: by.id,
                categoryId: serviceCategory.id!,
                name: title,
                description: 'Screens and batteries.',
                status: serviceStatus,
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

      /// One of the six calls, with [reason] as the dashboard sent it.
      Future<Outcome> act(
        NotificationSubjectKind kind,
        bool delete,
        int id,
        String title,
        String? reason,
      ) async => switch ((kind, delete)) {
        (_listing, false) => (await endpoints.admin.setListingListed(
          developer.calls,
          id,
          false,
          reason: reason,
        )).outcome,
        (_listing, true) => (await endpoints.admin.deleteListing(
          developer.calls,
          id,
          title,
          reason: reason,
        )).outcome,
        (_service, false) => (await endpoints.admin.setServiceListed(
          developer.calls,
          id,
          false,
          reason: reason,
        )).outcome,
        (_service, true) => (await endpoints.admin.deleteService(
          developer.calls,
          id,
          title,
          reason: reason,
        )).outcome,
        (_, false) => (await endpoints.admin.closeRequest(
          developer.calls,
          id,
          reason: reason,
        )).outcome,
        (_, true) => (await endpoints.admin.deleteRequest(
          developer.calls,
          id,
          title,
          reason: reason,
        )).outcome,
      };

      /// The post's row as it is stored now, or null once it is deleted.
      Future<String?> stored(NotificationSubjectKind kind, int id) async {
        final TableRow? row = switch (kind) {
          _listing => await Listing.db.findById(session, id),
          _service => await Service.db.findById(session, id),
          _ => await LookingForPost.db.findById(session, id),
        };
        return row == null ? null : jsonEncode(row.toJson());
      }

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

      Future<List<AdminAudit>> logged(String action, int id) =>
          AdminAudit.db.find(
            session,
            where: (t) => t.action.equals(action) & t.targetId.equals(id),
          );

      for (final (kind, delete, action, sentence) in _six) {
        test('SR1: when $action comes without a reason, or with one too short '
            'or too long, then it is refused in words and nothing '
            'changes', () async {
          final (id, title) = await post(kind);
          final before = await stored(kind, id);
          for (final (reason, words) in [
            (null, _reload),
            ('', sentence),
            // Counted once the spaces around it are gone.
            (' no ', sentence),
            ('x' * 301, sentence),
          ]) {
            final answer = await act(kind, delete, id, title, reason);
            expect(answer.code, OutcomeCode.invalid_input);
            expect(answer.field, 'reason');
            expect(answer.reason, words);
          }
          expect(await stored(kind, id), before);
          expect(await about(kind, id), isEmpty);
          expect(await logged(action, id), isEmpty);
          expect(queue.jobs, isEmpty);
        });

        test('SR2: when $action comes with a reason '
            'then its owner\'s notice holds it tidied, and the staff log ends '
            'with it', () async {
          final (id, title) = await post(kind);
          ok(await act(kind, delete, id, title, '  It is not \n\n allowed.  '));
          final row = (await about(kind, id)).single;
          expect(row.recipientId, owner.id);
          expect(row.staffReason, 'It is not allowed.');
          final view = (await bell(owner)).single;
          expect(view.id, row.id);
          expect(view.staffReason, 'It is not allowed.');
          expect(
            (await logged(action, id)).single.detail,
            endsWith(' Reason: It is not allowed.'),
          );
        });

        test('SR3: when the reason of $action is exactly 3 or exactly 300 '
            'characters long then it is taken whole', () async {
          for (final reason in ['abc', 'x' * 300]) {
            final (id, title) = await post(kind);
            ok(await act(kind, delete, id, title, ' $reason '));
            expect((await about(kind, id)).single.staffReason, reason);
          }
        });

        test('SR4: when the post is the developer\'s own '
            'then $action asks for a reason too, and it goes to the staff log '
            'alone', () async {
          final (id, title) = await post(kind, who: developer);
          expect(
            (await act(kind, delete, id, title, null)).reason,
            _reload,
          );
          ok(await act(kind, delete, id, title, 'I sold it elsewhere.'));
          expect(await about(kind, id), isEmpty);
          expect(
            (await logged(action, id)).single.detail,
            endsWith(' Reason: I sold it elsewhere.'),
          );
        });
      }

      test('SR5: when a call is refused for another cause as well '
          'then that cause is named, not the missing reason', () async {
        for (final kind in [_listing, _service, _post]) {
          final (id, _) = await post(kind);
          final wrong = await act(kind, true, id, 'not the title', null);
          expect(wrong.field, 'confirm', reason: kind.name);
        }
        final (waiting, name) = await post(
          _service,
          serviceStatus: ServiceStatus.pending_review,
        );
        final notUp = await act(_service, false, waiting, name, null);
        expect(notUp.code, OutcomeCode.forbidden);
        final (closed, title) = await post(_post);
        ok(await act(_post, false, closed, title, 'Not allowed here.'));
        final again = await act(_post, false, closed, title, null);
        expect(again.reason, 'Only an open request can be closed.');

        final auction = await postAuction(endpoints, session, owner);
        final bidder = await makeStudent(sessionBuilder);
        expect(
          (await bid(
            endpoints,
            bidder,
            auction.auctionId,
            1000,
          )).outcome.code,
          OutcomeCode.success,
        );
        final withBids = await act(
          _listing,
          false,
          auction.listingId,
          '',
          null,
        );
        expect(withBids.reason, auctionHasBidsDashboard);
      });

      test('SR6: when an auction without bids is taken down without a reason '
          'then the auction stays open and its followers hear '
          'nothing', () async {
        final auction = await postAuction(endpoints, session, owner);
        final follower = await makeStudent(sessionBuilder);
        await AuctionFollow.db.insertRow(
          session,
          AuctionFollow(
            auctionId: auction.auctionId,
            studentId: follower.id,
            source: AuctionFollowSource.chosen,
          ),
        );
        final refused = await act(_listing, false, auction.listingId, '', null);
        expect(refused.reason, _reload);
        expect(
          (await Auction.db.findById(session, auction.auctionId))!.status,
          AuctionStatus.open,
        );
        expect(await bell(follower), isEmpty);

        // With one, the seller alone reads it.
        ok(
          await act(_listing, false, auction.listingId, '', 'Not for sale.'),
        );
        expect((await bell(owner)).single.staffReason, 'Not for sale.');
        final told = (await bell(follower)).single;
        expect(told.kind, NotificationKind.auction_canceled);
        expect(told.staffReason, isNull);
      });

      test('SR7: when a listing or a service is put back '
          'then a reason is neither asked for nor kept', () async {
        for (final kind in [_listing, _service]) {
          for (final reason in [null, 'x', 'A slip of the hand.']) {
            final (id, title) = await post(kind);
            ok(await act(kind, false, id, title, 'Not allowed here.'));
            final back = kind == _listing
                ? await endpoints.admin.setListingListed(
                    developer.calls,
                    id,
                    true,
                    reason: reason,
                  )
                : await endpoints.admin.setServiceListed(
                    developer.calls,
                    id,
                    true,
                    reason: reason,
                  );
            ok(back.outcome);
            expect(await about(kind, id), isEmpty);
            expect(
              (await logged('${kind.name}.restore', id)).single.detail,
              'Restored "$title".',
            );
          }
        }
      });

      test('SR8: when a notice was saved before reasons were kept '
          'then it reads as it did, without one', () async {
        final (id, title) = await post(_listing);
        await Notification.db.insertRow(
          session,
          Notification(
            recipientId: owner.id,
            kind: NotificationKind.staff_took_down,
            subjectKind: _listing,
            subjectId: id,
            subjectTitle: title,
          ),
        );
        final view = (await bell(owner)).single;
        expect(view.kind, NotificationKind.staff_took_down);
        expect(view.subjectTitle, title);
        expect(view.staffReason, isNull);
      });

      test('SR9: when a listing or a service that is already off the board is '
          'taken down again then the call says yes, and adds no line to the '
          'staff log and no notice', () async {
        for (final kind in [_listing, _service]) {
          final (id, title) = await post(kind);
          ok(await act(kind, false, id, title, 'Not allowed here.'));
          final before = await stored(kind, id);
          final pushed = queue.jobs.length;
          ok(await act(kind, false, id, title, 'Once more.'));
          expect(await stored(kind, id), before);
          expect(
            (await logged('${kind.name}.unlist', id)).single.detail,
            '${kind == _listing ? 'Unlisted' : 'Took down'} "$title". '
            'Reason: Not allowed here.',
          );
          expect(
            (await about(kind, id)).single.staffReason,
            'Not allowed here.',
          );
          expect(queue.jobs, hasLength(pushed));
        }

        // One its seller took down: nothing was unlisted by staff, so nothing says so.
        final (own, title) = await post(_listing);
        ok(
          (await endpoints.listings.delistMyListing(owner.calls, own)).outcome,
        );
        ok(await act(_listing, false, own, title, 'Not allowed here.'));
        expect(await logged('listing.unlist', own), isEmpty);
        expect(await about(_listing, own), isEmpty);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
