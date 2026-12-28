// Bidding, the staff side and what follows an auction: the staff cancel and its audit line, closing a seller's
// account, what may be deleted, the dashboard's figures, and "it did not sell" after a won auction. Every call here
// is awaited before the next; auction_races_test.dart holds the races of these paths.
import 'dart:convert';

import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/admin/keycloak_admin.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/listings/auction_service.dart';
import 'package:lcm_server/src/listings/auction_words.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

/// What the seller is told when an auction has nothing else to record than the hand-over to its winner.
const _soldToItsWinner =
    'An auction is sold to its winner: the only thing to say is that you '
    'handed it over to them.';

void main() {
  withServerpod(
    'Given auctions that staff and sellers bring to an end',
    (sessionBuilder, endpoints) {
      const auctions = AuctionService();
      late Session session;
      late TestStudent d;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        d = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
      });
      setUp(() {
        resetRateLimits();
        restoreMarketClock();
        // Every sign-in is a fresh one.
        final now = DateTime.now().toUtc();
        KeycloakAdmin.instance = null;
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
      });
      tearDownAll(() {
        restoreMarketClock();
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
      });

      Future<TestStudent> student() => makeStudent(sessionBuilder);

      /// The auction's row as it is stored now.
      Future<Auction> rowOf(int auctionId) async =>
          (await Auction.db.findById(session, auctionId))!;

      /// The listing's row as it is stored now.
      Future<Listing> listingOf(int listingId) async =>
          (await Listing.db.findById(session, listingId))!;

      /// Every notice of one kind about one auction, whoever it went to.
      Future<List<Notification>> noticesAbout(
        int auctionId,
        NotificationKind kind,
      ) => Notification.db.find(
        session,
        where: (t) =>
            t.subjectKind.equals(NotificationSubjectKind.auction) &
            t.subjectId.equals(auctionId) &
            t.kind.equals(kind),
      );

      /// The student's notices of one kind about one auction.
      Future<List<Notification>> noticesTo(
        TestStudent who,
        int auctionId,
        NotificationKind kind,
      ) async => [
        for (final notice in await noticesAbout(auctionId, kind))
          if (notice.recipientId == who.id) notice,
      ];

      /// The student's "rate the seller" asks about one listing.
      Future<List<Notification>> asksOf(TestStudent who, int listingId) =>
          Notification.db.find(
            session,
            where: (t) =>
                t.recipientId.equals(who.id) &
                t.kind.equals(NotificationKind.rating_ask) &
                t.subjectKind.equals(NotificationSubjectKind.listing) &
                t.subjectId.equals(listingId),
          );

      /// The audit lines of one action about one listing or student.
      Future<List<AdminAudit>> auditOf(String action, int targetId) =>
          AdminAudit.db.find(
            session,
            where: (t) => t.action.equals(action) & t.targetId.equals(targetId),
          );

      Future<NotificationListResult> bellOf(TestStudent who) =>
          endpoints.notifications.listMyNotifications(who.calls, pageSize: 50);

      Future<ActionResult> cancel(
        TestStudent who,
        int listingId, {
        String reason = 'The seller asked for it.',
        bool? sellerReadsReason,
      }) => endpoints.admin.cancelAuction(
        who.calls,
        listingId,
        reason,
        sellerReadsReason: sellerReadsReason,
      );

      /// A bid that must be accepted.
      Future<void> accepted(
        TestStudent bidder,
        int auctionId,
        int amountCents,
      ) async {
        final answer = await bid(endpoints, bidder, auctionId, amountCents);
        expect(answer.outcome.code, OutcomeCode.success);
      }

      /// Ends an auction now: its deadline passes and it is closed.
      Future<void> end(int auctionId) async {
        await makeDue(session, auctionId);
        expect(await auctions.closeIfDue(session, auctionId), isTrue);
      }

      Future<void> closedAgo(int auctionId, Duration ago) =>
          Auction.db.updateById(
            session,
            auctionId,
            columnValues: (t) => [
              t.closedAt(DateTime.now().toUtc().subtract(ago)),
            ],
          );

      Future<void> write(
        TestStudent who,
        int conversationId,
        String text,
      ) async {
        final sent = await endpoints.chat.sendMessage(
          who.calls,
          conversationId,
          text,
          requestId(),
        );
        expect(sent.outcome.code, OutcomeCode.success);
      }

      Future<void> takeDown(TestStudent s, int listingId) async {
        final down = await endpoints.listings.delistMyListing(
          s.calls,
          listingId,
        );
        expect(down.outcome.code, OutcomeCode.success);
      }

      Future<ListingSaleResult> mark(
        TestStudent s,
        int listingId,
        ListingSaleOutcome outcome, {
        int? buyerId,
      }) => endpoints.listings.setMyListingSale(
        s.calls,
        listingId,
        outcome,
        buyerId: buyerId,
      );

      /// S's auction, won by W. The two wrote to each other about it before it ended: the chat's messages are five
      /// days old. The listing is still up.
      Future<
        ({
          TestStudent s,
          TestStudent w,
          int listingId,
          int auctionId,
          int chatId,
        })
      >
      wonAuction() async {
        final s = await student();
        final w = await student();
        final posted = await postAuction(endpoints, session, s);
        final started = await endpoints.chat.startConversation(
          w.calls,
          ConversationContextKind.listing,
          posted.listingId,
          'Does the lamp come with a bulb?',
          requestId(),
        );
        expect(started.outcome.code, OutcomeCode.success);
        final chatId = started.conversationId!;
        await write(s, chatId, 'It does.');
        await accepted(w, posted.auctionId, 1000);
        await end(posted.auctionId);
        await Message.db.updateWhere(
          session,
          columnValues: (t) => [
            t.createdAt(
              DateTime.now().toUtc().subtract(const Duration(days: 5)),
            ),
          ],
          where: (t) => t.conversationId.equals(chatId),
        );
        return (
          s: s,
          w: w,
          listingId: posted.listingId,
          auctionId: posted.auctionId,
          chatId: chatId,
        );
      }

      test('ST1: when a developer cancels an auction with bids '
          'then its bidders, its followers and its seller are told, and only '
          'the seller reads the reason', () async {
        const reason = 'The seller asked: it broke.';
        final s = await student();
        final b1 = await student();
        final b2 = await student();
        final title = 'Lamp ${requestId().substring(0, 6)}';
        final posted = await postAuction(endpoints, session, s, title: title);
        await accepted(b1, posted.auctionId, 1000);
        await accepted(b2, posted.auctionId, 1100);
        await accepted(b1, posted.auctionId, 1200);
        final follower = await student();
        await AuctionFollow.db.insertRow(
          session,
          AuctionFollow(
            auctionId: posted.auctionId,
            studentId: follower.id,
            source: AuctionFollowSource.chosen,
          ),
        );

        final events = <AuctionEvent>[];
        final stream = endpoints.auction
            .watchAuction(b1.calls, posted.auctionId)
            .listen(events.add);
        addTearDown(stream.cancel);
        await waitUntil(() => events.isNotEmpty);

        final answer = await cancel(
          d,
          posted.listingId,
          reason: '  The seller asked: \n it broke. ',
          sellerReadsReason: true,
        );
        expect(answer.outcome.code, OutcomeCode.success);
        await waitUntil(() => events.length == 2);
        expect(events.last.status, AuctionStatus.canceled);

        final row = await rowOf(posted.auctionId);
        expect(row.status, AuctionStatus.canceled);
        expect(row.closedAt, isNotNull);
        expect(row.winnerId, isNull);
        final listing = await listingOf(posted.listingId);
        expect(listing.status, ListingStatus.unbrowsable);
        expect(listing.deleteAfter, isNotNull);

        final told = await noticesAbout(
          posted.auctionId,
          NotificationKind.auction_canceled,
        );
        expect(
          [for (final notice in told) notice.recipientId],
          unorderedEquals([b1.id, b2.id, follower.id, s.id]),
        );
        expect(
          {for (final notice in told) notice.recipientId: notice.staffReason},
          {b1.id: null, b2.id: null, follower.id: null, s.id: reason},
        );
        expect({for (final notice in told) notice.actorId}, {null});

        final line = (await auditOf(
          'auction.cancel',
          posted.listingId,
        )).single;
        expect(line.targetKind, 'listing');
        expect(line.collegeId, listing.collegeId);
        expect(line.actorId, d.id);
        expect(line.detail, contains(title));
        expect(line.detail, contains('3 bids'));
        expect(line.detail, contains(reason));

        expect((await bellOf(s)).items.single.staffReason, reason);
        // The reason reaches no other student, and no page or event of the auction holds it.
        for (final who in [b1, b2, follower]) {
          final bell = await bellOf(who);
          expect(bell.outcome.code, OutcomeCode.success);
          expect(bell.items, isNotEmpty);
          expect(jsonEncode(bell.toJson()), isNot(contains('it broke')));
        }
        for (final who in [b1, s]) {
          final page = await endpoints.listings.getListing(
            who.calls,
            posted.listingId,
          );
          expect(page.outcome.code, OutcomeCode.success);
          expect(jsonEncode(page.toJson()), isNot(contains('it broke')));
        }
        for (final event in events) {
          expect(jsonEncode(event.toJson()), isNot(contains('it broke')));
        }
      });

      test('ST1b: when the cancel comes from a dashboard that promised no '
          'student is shown the reason then the promise holds: it is in the '
          'audit log only', () async {
        for (final sign in [null, false]) {
          final s = await student();
          final b1 = await student();
          final posted = await postAuction(endpoints, session, s);
          await accepted(b1, posted.auctionId, 1000);
          final answer = await cancel(
            d,
            posted.listingId,
            reason: 'Dov reported it.',
            sellerReadsReason: sign,
          );
          expect(answer.outcome.code, OutcomeCode.success);
          final told = await noticesAbout(
            posted.auctionId,
            NotificationKind.auction_canceled,
          );
          expect(
            {for (final notice in told) notice.recipientId: notice.staffReason},
            {b1.id: null, s.id: null},
          );
          expect((await bellOf(s)).items.single.staffReason, isNull);
          expect(
            (await auditOf('auction.cancel', posted.listingId)).single.detail,
            contains('Reason: Dov reported it.'),
          );
        }
      });

      test('ST2: when someone cancels an auction '
          'then only a developer or that college\'s own staff may', () async {
        final s = await student();
        final posted = await postAuction(endpoints, session, s);

        final plain = await cancel(await student(), posted.listingId);
        expect(plain.outcome.code, OutcomeCode.forbidden);
        final noToken = await promote(
          sessionBuilder,
          await student(),
          StudentRole.developer,
          withToken: false,
        );
        final halfway = await cancel(noToken, posted.listingId);
        expect(halfway.outcome.code, OutcomeCode.forbidden);

        final elsewhere = await promote(
          sessionBuilder,
          await makeStudent(
            sessionBuilder,
            collegeId: (await otherCollege(session)).id,
          ),
          StudentRole.college_staff,
        );
        final foreign = await cancel(elsewhere, posted.listingId);
        expect(foreign.outcome.code, OutcomeCode.forbidden);
        final missing = await cancel(elsewhere, 999999999);
        // Nobody learns from the answer that the listing exists.
        expect(foreign.outcome.toJson(), missing.outcome.toJson());
        expect((await rowOf(posted.auctionId)).status, AuctionStatus.open);

        final staff = await promote(
          sessionBuilder,
          await student(),
          StudentRole.college_staff,
        );
        final own = await cancel(staff, posted.listingId);
        expect(own.outcome.code, OutcomeCode.success);
        expect((await rowOf(posted.auctionId)).status, AuctionStatus.canceled);
      });

      test('ST3: when the reason is too short or too long '
          'then nothing is canceled', () async {
        final s = await student();
        final posted = await postAuction(endpoints, session, s);
        for (final (sign, words) in [
          (
            true,
            'Say in 3 to 300 characters why the auction is canceled. Its '
                'seller will read it; bidders are not shown it.',
          ),
          (
            null,
            'Say in 3 to 300 characters why the auction is canceled. Students '
                'are not shown it.',
          ),
        ]) {
          for (final reason in ['no', 'x' * 301]) {
            final answer = await cancel(
              d,
              posted.listingId,
              reason: reason,
              sellerReadsReason: sign,
            );
            expect(answer.outcome.code, OutcomeCode.invalid_input);
            expect(answer.outcome.field, 'reason');
            expect(answer.outcome.reason, words);
          }
        }
        expect((await rowOf(posted.auctionId)).status, AuctionStatus.open);
        expect(
          (await listingOf(posted.listingId)).status,
          ListingStatus.available,
        );
        expect(await auditOf('auction.cancel', posted.listingId), isEmpty);
        expect(
          await noticesAbout(
            posted.auctionId,
            NotificationKind.auction_canceled,
          ),
          isEmpty,
        );
      });

      test('ST4: when there is no open auction to cancel '
          'then the answer says why', () async {
        final s = await student();
        final b1 = await student();

        final fixed = await endpoints.listings.createListing(
          s.calls,
          fixedDraft(),
          requestId(),
        );
        final notOne = await cancel(d, fixed.listingId!);
        expect(notOne.outcome.code, OutcomeCode.forbidden);
        expect(notOne.outcome.reason, notAnAuction);

        final closed = await postAuction(endpoints, session, s);
        await end(closed.auctionId);
        final canceled = await postAuction(endpoints, session, s);
        expect(
          (await cancel(d, canceled.listingId)).outcome.code,
          OutcomeCode.success,
        );
        final due = await postAuction(endpoints, session, s);
        await accepted(b1, due.auctionId, 1000);
        await makeDue(session, due.auctionId);
        for (final over in [closed, canceled, due]) {
          final answer = await cancel(d, over.listingId);
          expect(answer.outcome.code, OutcomeCode.forbidden);
          expect(answer.outcome.reason, auctionAlreadyEnded);
        }
        // The one that was due is ended, never canceled.
        final row = await rowOf(due.auctionId);
        expect(row.status, AuctionStatus.closed);
        expect(row.winnerId, b1.id);
      });

      test('ST5: when the developer who cancels has a stake in the auction '
          'then the audit line says so', () async {
        final sold = await postAuction(endpoints, session, d);
        final asSeller = await cancel(d, sold.listingId);
        expect(asSeller.outcome.code, OutcomeCode.success);
        expect(
          (await auditOf('auction.cancel', sold.listingId)).single.detail,
          endsWith('The canceller is its seller.'),
        );

        final s = await student();
        final wanted = await postAuction(endpoints, session, s);
        await accepted(d, wanted.auctionId, 1000);
        final asBidder = await cancel(d, wanted.listingId);
        expect(asBidder.outcome.code, OutcomeCode.success);
        expect(
          (await auditOf('auction.cancel', wanted.listingId)).single.detail,
          endsWith('The canceller had bid on it.'),
        );
      });

      test(
        'ST6: when an auction has bids '
        'then neither Unlist nor the seller\'s Delete takes it down',
        () async {
          final s = await student();
          final b1 = await student();
          final posted = await postAuction(endpoints, session, s);
          await accepted(b1, posted.auctionId, 1000);

          final byStaff = await endpoints.admin.setListingListed(
            d.calls,
            posted.listingId,
            false,
            reason: 'Not allowed here.',
          );
          expect(byStaff.outcome.code, OutcomeCode.forbidden);
          expect(byStaff.outcome.reason, auctionHasBidsDashboard);
          final bySeller = await endpoints.listings.delistMyListing(
            s.calls,
            posted.listingId,
          );
          expect(bySeller.outcome.code, OutcomeCode.forbidden);
          expect(bySeller.outcome.reason, auctionHasBidsSeller);
          expect((await rowOf(posted.auctionId)).status, AuctionStatus.open);

          final first = await postAuction(endpoints, session, s);
          final unlisted = await endpoints.admin.setListingListed(
            d.calls,
            first.listingId,
            false,
            reason: 'Not allowed here.',
          );
          expect(unlisted.outcome.code, OutcomeCode.success);
          expect((await rowOf(first.auctionId)).status, AuctionStatus.canceled);
          final second = await postAuction(endpoints, session, s);
          await takeDown(s, second.listingId);
          expect(
            (await rowOf(second.auctionId)).status,
            AuctionStatus.canceled,
          );
        },
      );

      test('ST7: when an account is closed '
          'then a seller\'s open auctions are canceled and a bidder\'s bids '
          'stand', () async {
        final s = await student();
        final b1 = await student();
        final withBid = await postAuction(endpoints, session, s);
        await accepted(b1, withBid.auctionId, 1000);
        final without = await postAuction(endpoints, session, s);
        final over = await postAuction(endpoints, session, s);
        await accepted(b1, over.auctionId, 1000);
        await end(over.auctionId);
        final overBefore = (await rowOf(over.auctionId)).toJson();
        final overListing = (await listingOf(over.listingId)).toJson();

        final closed = await endpoints.admin.setStudentClosed(
          d.calls,
          s.id,
          true,
        );
        expect(closed.outcome.code, OutcomeCode.success);
        for (final posted in [withBid, without]) {
          expect(
            (await rowOf(posted.auctionId)).status,
            AuctionStatus.canceled,
          );
          expect(
            (await listingOf(posted.listingId)).status,
            ListingStatus.unbrowsable,
          );
          final line = (await auditOf(
            'auction.cancel',
            posted.listingId,
          )).single;
          expect(line.detail, contains(sellerAccountClosedReason));
          // The seller's notice says that it was canceled, and gives no reason.
          final toSeller = await noticesTo(
            s,
            posted.auctionId,
            NotificationKind.auction_canceled,
          );
          expect(toSeller.single.staffReason, isNull);
        }
        expect(
          await noticesTo(
            b1,
            withBid.auctionId,
            NotificationKind.auction_canceled,
          ),
          hasLength(1),
        );
        expect(await auditOf('student.close', s.id), hasLength(1));
        expect(await auditOf('auction.cancel', over.listingId), isEmpty);
        expect((await rowOf(over.auctionId)).toJson(), overBefore);
        expect((await listingOf(over.listingId)).toJson(), overListing);

        // A closed bidder keeps the bid, and wins with it.
        final other = await student();
        final b2 = await student();
        final led = await postAuction(endpoints, session, other);
        await accepted(b2, led.auctionId, 1000);
        final gone = await endpoints.admin.setStudentClosed(
          d.calls,
          b2.id,
          true,
        );
        expect(gone.outcome.code, OutcomeCode.success);
        await end(led.auctionId);
        expect((await rowOf(led.auctionId)).winnerId, b2.id);
        expect(
          await noticesTo(b2, led.auctionId, NotificationKind.auction_won),
          hasLength(1),
        );
      });

      test('ST7b: when a closed seller\'s auction was already due '
          'then it ends with its winner and the closing succeeds', () async {
        final s = await student();
        final b1 = await student();
        final posted = await postAuction(endpoints, session, s);
        await accepted(b1, posted.auctionId, 1000);
        await makeDue(session, posted.auctionId);
        final closed = await endpoints.admin.setStudentClosed(
          d.calls,
          s.id,
          true,
        );
        expect(closed.outcome.code, OutcomeCode.success);
        final row = await rowOf(posted.auctionId);
        expect(row.status, AuctionStatus.closed);
        expect(row.winnerId, b1.id);
        expect(await auditOf('auction.cancel', posted.listingId), isEmpty);
      });

      test('ST8: when an open auction has bids '
          'then neither it nor its seller can be deleted', () async {
        final s = await student();
        final b1 = await student();
        final posted = await postAuction(endpoints, session, s);
        await accepted(b1, posted.auctionId, 1000);

        /// How many rows there are of the listing, its auction, its bids, its follows and its notices.
        Future<List<int>> counts() async => [
          await Listing.db.count(
            session,
            where: (t) => t.id.equals(posted.listingId),
          ),
          await Auction.db.count(
            session,
            where: (t) => t.id.equals(posted.auctionId),
          ),
          await Bid.db.count(
            session,
            where: (t) => t.auctionId.equals(posted.auctionId),
          ),
          await AuctionFollow.db.count(
            session,
            where: (t) => t.auctionId.equals(posted.auctionId),
          ),
          await Notification.db.count(
            session,
            where: (t) =>
                t.subjectKind.equals(NotificationSubjectKind.auction) &
                t.subjectId.equals(posted.auctionId),
          ),
        ];

        Future<PurgeReport> deleteListing() => endpoints.admin.deleteListing(
          d.calls,
          posted.listingId,
          'Desk lamp',
          reason: 'Not allowed here.',
        );
        for (final answer in [
          await endpoints.admin.previewDeleteListing(d.calls, posted.listingId),
          await deleteListing(),
        ]) {
          expect(answer.outcome.code, OutcomeCode.forbidden);
          expect(answer.outcome.reason, openAuctionHasBids);
        }
        for (final answer in [
          await endpoints.admin.previewDeleteStudent(d.calls, s.id),
          await endpoints.admin.deleteStudent(d.calls, s.id, s.row.username),
        ]) {
          expect(answer.outcome.code, OutcomeCode.forbidden);
          expect(answer.outcome.reason, studentHasOpenAuction);
        }
        expect(await counts(), [1, 1, 1, 1, 0]);
        expect(await Student.db.findById(session, s.id), isNotNull);

        expect(
          (await cancel(d, posted.listingId)).outcome.code,
          OutcomeCode.success,
        );
        // The bidder's and the seller's.
        expect(await counts(), [1, 1, 1, 1, 2]);
        expect((await deleteListing()).outcome.code, OutcomeCode.success);
        expect(await counts(), [0, 0, 0, 0, 0]);

        // An auction that has ended is in nobody's way.
        final done = await student();
        final ended = await postAuction(endpoints, session, done);
        await accepted(b1, ended.auctionId, 1000);
        await end(ended.auctionId);
        final deleted = await endpoints.admin.deleteStudent(
          d.calls,
          done.id,
          done.row.username,
        );
        expect(deleted.outcome.code, OutcomeCode.success);
        expect(await Student.db.findById(session, done.id), isNull);
        expect(await Auction.db.findById(session, ended.auctionId), isNull);
      });

      test('ST9: when the dashboard lists listings '
          'then an auction\'s row says how it stands, and one past its deadline '
          'no longer counts as open', () async {
        final tag = requestId().substring(0, 8);
        final s = await student();
        final b1 = await student();
        final posted = await postAuction(
          endpoints,
          session,
          s,
          title: 'Auction $tag',
        );
        await accepted(b1, posted.auctionId, 1000);
        final fixed = await endpoints.listings.createListing(
          s.calls,
          fixedDraft(title: 'Fixed $tag'),
          requestId(),
        );
        expect(fixed.outcome.code, OutcomeCode.success);

        Future<Map<int, AdminListingRow>> rows() async {
          final found = await endpoints.admin.findListings(d.calls, query: tag);
          expect(found.outcome.code, OutcomeCode.success);
          return {for (final row in found.listings) row.id: row};
        }

        Future<int> openCount() async =>
            (await endpoints.admin.getCollegeSummary(
              d.calls,
              collegeId: s.row.collegeId,
            )).summary!.auctionsOpen;

        final before = await rows();
        final auctionRow = before[posted.listingId]!;
        expect(auctionRow.auctionStatus, AuctionStatus.open);
        expect(auctionRow.bidCount, 1);
        expect(
          auctionRow.auctionEndsAt,
          (await rowOf(posted.auctionId)).endsAt,
        );
        final fixedRow = before[fixed.listingId]!;
        expect(fixedRow.auctionStatus, isNull);
        expect(fixedRow.bidCount, isNull);
        expect(fixedRow.auctionEndsAt, isNull);

        final open = await openCount();
        await makeDue(session, posted.auctionId);
        expect(await openCount(), open - 1);
        expect(
          (await rows())[posted.listingId]!.auctionStatus,
          AuctionStatus.closed,
        );
        // Only read, never closed: the stored word is still "open".
        expect((await rowOf(posted.auctionId)).status, AuctionStatus.open);
      });

      test('ST10: when the winner has not answered for three days '
          'then the seller may say it did not sell, and may change it '
          'back', () async {
        final a = await wonAuction();
        await takeDown(a.s, a.listingId);

        Future<SaleCandidatesResult> asked() =>
            endpoints.listings.getMySaleCandidates(a.s.calls, a.listingId);
        Future<List<Notification>> unsoldNotices() =>
            noticesTo(a.w, a.auctionId, NotificationKind.auction_closed);
        Future<SellerRatingStatus> rightOfW() async =>
            (await endpoints.ratings.getListingSellerRating(
              a.w.calls,
              a.listingId,
            )).status!;

        final early = await asked();
        expect(early.outcome.code, OutcomeCode.success);
        expect([for (final c in early.candidates) c.studentId], [a.w.id]);
        expect(early.unsoldAllowed, isFalse);
        expect(
          early.unsoldFrom,
          (await rowOf(a.auctionId)).closedAt!.add(const Duration(days: 3)),
        );
        final tooEarly = await mark(
          a.s,
          a.listingId,
          ListingSaleOutcome.did_not_sell,
        );
        expect(tooEarly.outcome.code, OutcomeCode.forbidden);
        expect(tooEarly.outcome.reason, unsoldTooEarly);

        await closedAgo(a.auctionId, const Duration(days: 4));
        expect((await asked()).unsoldAllowed, isTrue);
        final unsold = await mark(
          a.s,
          a.listingId,
          ListingSaleOutcome.did_not_sell,
        );
        expect(unsold.outcome.code, OutcomeCode.success);
        expect((await unsoldNotices()).single.actorId, isNull);
        final ended = await rightOfW();
        expect(ended.mayRate, isFalse);
        expect(ended.refusal, RatingRefusal.not_found);
        expect(ended.byAuction, isTrue);
        final rated = await endpoints.ratings.rateListingSeller(
          a.w.calls,
          a.listingId,
          1,
        );
        expect(rated.outcome.code, OutcomeCode.forbidden);
        expect(rated.refusal, RatingRefusal.not_found);

        // Saying it again tells nobody again.
        final again = await mark(
          a.s,
          a.listingId,
          ListingSaleOutcome.did_not_sell,
        );
        expect(again.outcome.code, OutcomeCode.success);
        expect(await unsoldNotices(), hasLength(1));

        // Changed back to "handed over": the right returns, the notice goes, the ask comes.
        final handedOver = await mark(
          a.s,
          a.listingId,
          ListingSaleOutcome.sold_to_student,
          buyerId: a.w.id,
        );
        expect(handedOver.outcome.code, OutcomeCode.success);
        expect((await rightOfW()).mayRate, isTrue);
        expect(await unsoldNotices(), isEmpty);
        expect(await asksOf(a.w, a.listingId), hasLength(1));

        final onceMore = await mark(
          a.s,
          a.listingId,
          ListingSaleOutcome.did_not_sell,
        );
        expect(onceMore.outcome.code, OutcomeCode.success);
        expect(await unsoldNotices(), hasLength(1));
        expect(await asksOf(a.w, a.listingId), isEmpty);
      });

      test('ST11: when the winner has written since the auction ended '
          'then the seller cannot say it did not sell', () async {
        final a = await wonAuction();
        await closedAgo(a.auctionId, const Duration(days: 4));
        await write(a.w, a.chatId, 'When can I pick it up?');
        await takeDown(a.s, a.listingId);

        final asked = await endpoints.listings.getMySaleCandidates(
          a.s.calls,
          a.listingId,
        );
        expect(asked.outcome.code, OutcomeCode.success);
        expect(asked.unsoldAllowed, isFalse);
        expect(asked.unsoldFrom, isNull);
        final refused = await mark(
          a.s,
          a.listingId,
          ListingSaleOutcome.did_not_sell,
        );
        expect(refused.outcome.code, OutcomeCode.forbidden);
        expect(refused.outcome.reason, unsoldWinnerAnswered);
        expect((await listingOf(a.listingId)).saleOutcome, isNull);
      });

      test('ST12: when the winner was already asked to rate the seller '
          'then marking it unsold takes the ask away for good', () async {
        final a = await wonAuction();
        await closedAgo(a.auctionId, const Duration(days: 4));
        await takeDown(a.s, a.listingId);
        await bellOf(a.w);
        expect(await asksOf(a.w, a.listingId), hasLength(1));

        final unsold = await mark(
          a.s,
          a.listingId,
          ListingSaleOutcome.did_not_sell,
        );
        expect(unsold.outcome.code, OutcomeCode.success);
        expect(await asksOf(a.w, a.listingId), isEmpty);
        await bellOf(a.w);
        expect(await asksOf(a.w, a.listingId), isEmpty);
      });

      test('ST13: when an auction ended '
          'then it is never sold to someone else, and one without bids has '
          'nothing to record', () async {
        final a = await wonAuction();
        await closedAgo(a.auctionId, const Duration(days: 4));
        await takeDown(a.s, a.listingId);
        final elsewhere = await mark(
          a.s,
          a.listingId,
          ListingSaleOutcome.sold_to_someone_else,
        );
        expect(elsewhere.outcome.code, OutcomeCode.forbidden);
        expect(elsewhere.outcome.reason, _soldToItsWinner);

        final s = await student();
        final posted = await postAuction(endpoints, session, s);
        await end(posted.auctionId);
        await closedAgo(posted.auctionId, const Duration(days: 4));
        await takeDown(s, posted.listingId);
        final nothing = await mark(
          s,
          posted.listingId,
          ListingSaleOutcome.did_not_sell,
        );
        expect(nothing.outcome.code, OutcomeCode.forbidden);
        expect(nothing.outcome.reason, _soldToItsWinner);
      });

      test(
        'ST14: when the winner rated the seller before the seller said anything '
        'then the seller can still say it was handed over to them, and '
        'nothing else',
        () async {
          final a = await wonAuction();
          await closedAgo(a.auctionId, const Duration(days: 4));
          final rated = await endpoints.ratings.rateListingSeller(
            a.w.calls,
            a.listingId,
            5,
          );
          expect(rated.outcome.code, OutcomeCode.success);
          await takeDown(a.s, a.listingId);

          final unsaid = await endpoints.listings.getMyListingSale(
            a.s.calls,
            a.listingId,
          );
          expect(unsaid.sale!.outcome, isNull);
          expect(unsaid.sale!.locked, isFalse);
          final unsold = await mark(
            a.s,
            a.listingId,
            ListingSaleOutcome.did_not_sell,
          );
          expect(unsold.outcome.code, OutcomeCode.forbidden);
          expect((await listingOf(a.listingId)).saleOutcome, isNull);

          final handedOver = await mark(
            a.s,
            a.listingId,
            ListingSaleOutcome.sold_to_student,
            buyerId: a.w.id,
          );
          expect(handedOver.outcome.code, OutcomeCode.success);
          expect(handedOver.sale!.locked, isTrue);
          final listing = await listingOf(a.listingId);
          expect(listing.saleOutcome, ListingSaleOutcome.sold_to_student);
          expect(listing.soldToId, a.w.id);
          // They have rated already, so they are not asked to.
          expect(await asksOf(a.w, a.listingId), isEmpty);
        },
      );

      test(
        'ST15: when the winner rated the seller while the listing was still up '
        'then the seller can take it down and say it was handed over in one '
        'call',
        () async {
          final a = await wonAuction();
          final rated = await endpoints.ratings.rateListingSeller(
            a.w.calls,
            a.listingId,
            5,
          );
          expect(rated.outcome.code, OutcomeCode.success);

          final down = await endpoints.listings.delistMyListing(
            a.s.calls,
            a.listingId,
            saleOutcome: ListingSaleOutcome.sold_to_student,
            buyerId: a.w.id,
          );
          expect(down.outcome.code, OutcomeCode.success);
          final listing = await listingOf(a.listingId);
          expect(listing.status, ListingStatus.unbrowsable);
          expect(listing.saleOutcome, ListingSaleOutcome.sold_to_student);
          expect(listing.soldToId, a.w.id);
        },
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
