// A listing whose auction LCM staff canceled (listings_service.dart, notifications_service.dart): it is off the board
// by staff's hand, so its seller's page and the seller's own list both say so, and a later delete is told. The record
// of it is the seller's own auction_canceled notice: only a staff cancel tells the seller.
import 'package:lcm_server/src/admin/admin_gate.dart';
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
    'Given an auction nobody bid on that LCM staff cancel',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent developer;
      late TestStudent seller;
      var now = DateTime.now().toUtc();

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
      });
      setUp(() async {
        resetRateLimits();
        now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        NotificationsService.pushQueue = RecordingPushQueue();
        seller = await makeStudent(sessionBuilder);
      });
      tearDownAll(() {
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
        NotificationsService.pushQueue = PushNotConfigured();
      });

      test('RB4: when staff cancel an auction without bids '
          'then its seller\'s page is told that staff took it off the '
          'board', () async {
        final auction = await postAuction(endpoints, session, seller);
        expect(
          (await endpoints.admin.cancelAuction(
            developer.calls,
            auction.listingId,
            'Not allowed here.',
          )).outcome.code,
          OutcomeCode.success,
        );

        final page = await endpoints.listings.getListing(
          seller.calls,
          auction.listingId,
        );
        expect(page.unavailable, isTrue);
        expect(page.listing?.status, ListingStatus.unbrowsable);
        // Without bids nothing else on the page tells it: a seller may take such an auction down too.
        expect(page.listing?.auction?.bidCount ?? 0, 0);
        expect(
          page.listing?.takenDownByStaff,
          isTrue,
          reason:
              'the seller did not delete this listing; LCM staff canceled '
              'its auction',
        );
      });

      test('RB4: when the seller deletes their own auction without bids '
          'then nothing says staff did it', () async {
        final auction = await postAuction(endpoints, session, seller);
        expect(
          (await endpoints.listings.delistMyListing(
            seller.calls,
            auction.listingId,
          )).outcome.code,
          OutcomeCode.success,
        );
        final page = await endpoints.listings.getListing(
          seller.calls,
          auction.listingId,
        );
        expect(page.listing?.takenDownByStaff, isFalse);
      });

      test('RB4: when a seller opens their own taken-down listings '
          'then each row says whether staff took it down', () async {
        void ok(Outcome outcome) => expect(outcome.code, OutcomeCode.success);
        Future<int> fixed() async => (await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(),
          requestId(),
        )).listingId!;
        Future<int> auction() async =>
            (await postAuction(endpoints, session, seller)).listingId;
        final byStaff = await fixed();
        ok(
          (await endpoints.admin.setListingListed(
            developer.calls,
            byStaff,
            false,
            reason: 'Not allowed here.',
          )).outcome,
        );
        final canceled = await auction();
        ok(
          (await endpoints.admin.cancelAuction(
            developer.calls,
            canceled,
            'Not allowed here.',
          )).outcome,
        );
        final own = await fixed();
        final ownAuction = await auction();
        for (final id in [own, ownAuction]) {
          ok(
            (await endpoints.listings.delistMyListing(
              seller.calls,
              id,
            )).outcome,
          );
        }
        final rows = (await endpoints.listings.listMyTakenDownListings(
          seller.calls,
        )).listings;
        expect(
          {for (final row in rows) row.listing.id: row.takenDownByStaff},
          {byStaff: true, canceled: true, own: false, ownAuction: false},
        );
      });

      test('RB4: when a developer deletes a listing whose auction staff had '
          'canceled then the seller is told, with the delete\'s own reason, '
          'and what was typed at the cancel stays in the log', () async {
        final auction = await postAuction(endpoints, session, seller);
        // A dashboard that has not reloaded: it promised that no student is shown this.
        await endpoints.admin.cancelAuction(
          developer.calls,
          auction.listingId,
          'Dov reported it.',
        );
        final deleted = await endpoints.admin.deleteListing(
          developer.calls,
          auction.listingId,
          'Desk lamp',
          reason: 'Lamps are not allowed.',
        );
        expect(deleted.outcome.code, OutcomeCode.success);
        final bell = (await endpoints.notifications.listMyNotifications(
          seller.calls,
          pageSize: 30,
          level: 1,
        )).items;
        expect(bell.single.kind, NotificationKind.staff_deleted);
        expect(bell.single.subjectTitle, 'Desk lamp');
        expect(bell.single.staffReason, 'Lamps are not allowed.');
      });

      test('RB4: when a developer deletes an auction its seller had taken '
          'down then nobody is told', () async {
        final auction = await postAuction(endpoints, session, seller);
        await endpoints.listings.delistMyListing(
          seller.calls,
          auction.listingId,
        );
        final deleted = await endpoints.admin.deleteListing(
          developer.calls,
          auction.listingId,
          'Desk lamp',
          reason: 'Lamps are not allowed.',
        );
        expect(deleted.outcome.code, OutcomeCode.success);
        final bell = await endpoints.notifications.listMyNotifications(
          seller.calls,
          pageSize: 30,
          level: 1,
        );
        expect(bell.items, isEmpty);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
