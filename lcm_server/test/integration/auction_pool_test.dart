// Bidding and the connection pool: a transaction of bidding uses one connection from its first statement to its
// commit and never asks for a second. P1 walks every path with one connection left and the settings cache off; P2
// sends more bidders than there are connections, and they only take turns.
//
// Since export F (spec 4.1) P1 also walks the other actions that earn interest points: a bookmark, a posted request
// and a new chat, by a message and by a claim. They read the points and the half-life inside their transactions
// before, which is why P1 left them out until then. The search (spec 4.2) and the recommended row (4.3) read the
// half-life too, and P1 asks for both.
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/listings/auction_service.dart';
import 'package:lcm_server/src/listings/auction_words.dart';
import 'package:lcm_server/src/recommendations/recommendations_service.dart';
import 'package:lcm_server/src/settings/settings_service.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given one free connection and no settings kept in memory',
    (sessionBuilder, endpoints) {
      const auctions = AuctionService();
      late Session session;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
      });
      setUp(() {
        resetRateLimits();
        restoreMarketClock();
        final now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        SettingsService.cacheLife = Duration.zero;
      });
      tearDown(
        () => SettingsService.cacheLife = const Duration(seconds: 30),
      );
      tearDownAll(() {
        restoreMarketClock();
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
      });

      test(
        'P1: when every path of an auction, a bookmark, a request and a chat '
        'are walked '
        'then each answers as it should, so no transaction asks for a second '
        'connection',
        () async {
          final spareStudent = await makeStudent(sessionBuilder);
          final spare = await holdRow(session, 'student', spareStudent.id);
          addTearDown(spare.release);
          final watch = Stopwatch()..start();

          final s = await makeStudent(sessionBuilder);
          final w = await makeStudent(sessionBuilder);
          final other = await makeStudent(sessionBuilder);
          final d = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder),
            StudentRole.developer,
          );

          Future<Auction> rowOf(int auctionId) async =>
              (await Auction.db.findById(session, auctionId))!;
          void answered(Outcome outcome, OutcomeCode code, [String? reason]) {
            expect(outcome.code, code, reason: outcome.reason);
            if (reason != null) expect(outcome.reason, reason);
          }

          Future<({int listingId, int auctionId})> withBidOfW() async {
            final posted = await postAuction(endpoints, session, s);
            answered(
              (await bid(endpoints, w, posted.auctionId, 1000)).outcome,
              OutcomeCode.success,
            );
            return posted;
          }

          // 1. The bids and the reads.
          final first = await postAuction(endpoints, session, s);
          final request = requestId();
          final accepted = await bid(
            endpoints,
            w,
            first.auctionId,
            1000,
            request: request,
          );
          answered(accepted.outcome, OutcomeCode.success);
          answered(
            (await bid(endpoints, other, first.auctionId, 1000)).outcome,
            OutcomeCode.price_changed,
            bidTooLow,
          );
          final replay = await bid(
            endpoints,
            w,
            first.auctionId,
            1000,
            request: request,
          );
          answered(replay.outcome, OutcomeCode.success);
          expect(replay.bidId, accepted.bidId);
          answered(
            (await bid(endpoints, w, first.auctionId, 1200)).outcome,
            OutcomeCode.forbidden,
            alreadyLeading,
          );
          final read = await endpoints.auction.getAuction(
            w.calls,
            first.auctionId,
          );
          answered(read.outcome, OutcomeCode.success);
          expect(read.auction!.currentBidCents, 1000);
          final page = await endpoints.listings.getListing(
            w.calls,
            first.listingId,
          );
          answered(page.outcome, OutcomeCode.success);

          // 2. An edit to another category, a seller's unlist, a staff cancel.
          final edited = await postAuction(endpoints, session, s);
          final edit = await endpoints.listings.updateMyListing(
            s.calls,
            edited.listingId,
            auctionDraft(
              endsAt: (await rowOf(edited.auctionId)).endsAt,
            ).copyWith(categorySlug: 'laptops-desktops'),
          );
          answered(edit.outcome, OutcomeCode.success);
          expect(
            (await Listing.db.findById(session, edited.listingId))!.categoryId,
            (await Category.db.findFirstRow(
              session,
              where: (t) => t.slug.equals('laptops-desktops'),
            ))!.id,
          );
          answered(
            (await endpoints.listings.delistMyListing(
              s.calls,
              edited.listingId,
            )).outcome,
            OutcomeCode.success,
          );
          expect(
            (await rowOf(edited.auctionId)).status,
            AuctionStatus.canceled,
          );
          answered(
            (await endpoints.admin.cancelAuction(
              d.calls,
              first.listingId,
              'The seller asked: it broke.',
            )).outcome,
            OutcomeCode.success,
          );
          expect((await rowOf(first.auctionId)).status, AuctionStatus.canceled);

          // 3. A close with a winner, and the hand-over in the take-down.
          final sold = await withBidOfW();
          await makeDue(session, sold.auctionId);
          expect(await auctions.closeIfDue(session, sold.auctionId), isTrue);
          expect((await rowOf(sold.auctionId)).winnerId, w.id);
          answered(
            (await endpoints.listings.delistMyListing(
              s.calls,
              sold.listingId,
              saleOutcome: ListingSaleOutcome.sold_to_student,
              buyerId: w.id,
            )).outcome,
            OutcomeCode.success,
          );
          expect(
            (await Listing.db.findById(session, sold.listingId))!.saleOutcome,
            ListingSaleOutcome.sold_to_student,
          );

          // 4. Three writes on due auctions that nothing has closed.
          Future<({int listingId, int auctionId})> due() async {
            final posted = await withBidOfW();
            await makeDue(session, posted.auctionId);
            return posted;
          }

          Future<void> closedForW(int auctionId) async {
            final row = await rowOf(auctionId);
            expect(row.status, AuctionStatus.closed);
            expect(row.winnerId, w.id);
          }

          final dueEdit = await due();
          answered(
            (await endpoints.listings.updateMyListing(
              s.calls,
              dueEdit.listingId,
              auctionDraft(
                endsAt: (await rowOf(dueEdit.auctionId)).endsAt,
              ).copyWith(description: 'The shade is cracked.'),
            )).outcome,
            OutcomeCode.forbidden,
            auctionEndedNoEdit,
          );
          await closedForW(dueEdit.auctionId);
          final dueUnlist = await due();
          answered(
            (await endpoints.listings.delistMyListing(
              s.calls,
              dueUnlist.listingId,
            )).outcome,
            OutcomeCode.success,
          );
          await closedForW(dueUnlist.auctionId);
          final dueRating = await due();
          final rated = await endpoints.ratings.rateListingSeller(
            w.calls,
            dueRating.listingId,
            5,
          );
          // The two have not both written, so the rating waits for that and not for the close.
          answered(rated.outcome, OutcomeCode.forbidden);
          expect(rated.refusal, RatingRefusal.chat_first);
          await closedForW(dueRating.auctionId);

          // 5. The unsold path, there and back.
          final unsold = await withBidOfW();
          await makeDue(session, unsold.auctionId);
          expect(await auctions.closeIfDue(session, unsold.auctionId), isTrue);
          answered(
            (await endpoints.listings.delistMyListing(
              s.calls,
              unsold.listingId,
            )).outcome,
            OutcomeCode.success,
          );
          final candidates = await endpoints.listings.getMySaleCandidates(
            s.calls,
            unsold.listingId,
          );
          answered(candidates.outcome, OutcomeCode.success);
          expect([for (final c in candidates.candidates) c.studentId], [w.id]);
          expect(candidates.unsoldAllowed, isFalse);

          Future<void> mark(
            ListingSaleOutcome said,
            OutcomeCode code, {
            String? reason,
            int? buyerId,
          }) async => answered(
            (await endpoints.listings.setMyListingSale(
              s.calls,
              unsold.listingId,
              said,
              buyerId: buyerId,
            )).outcome,
            code,
            reason,
          );

          await mark(
            ListingSaleOutcome.did_not_sell,
            OutcomeCode.forbidden,
            reason: unsoldTooEarly,
          );
          await Auction.db.updateById(
            session,
            unsold.auctionId,
            columnValues: (t) => [
              t.closedAt(
                DateTime.now().toUtc().subtract(const Duration(days: 4)),
              ),
            ],
          );
          await mark(ListingSaleOutcome.did_not_sell, OutcomeCode.success);
          final right = await endpoints.ratings.getListingSellerRating(
            w.calls,
            unsold.listingId,
          );
          answered(right.outcome, OutcomeCode.success);
          expect(right.status!.mayRate, isFalse);
          expect(right.status!.refusal, RatingRefusal.not_found);
          await mark(
            ListingSaleOutcome.sold_to_student,
            OutcomeCode.success,
            buyerId: w.id,
          );
          await mark(ListingSaleOutcome.did_not_sell, OutcomeCode.success);

          // 6. The other actions that earn interest points: a bookmark, a posted request, and a new chat, once
          // by a message and once by a claim; then the writes a student makes in the chat.
          final reader = await makeStudent(sessionBuilder);
          final category = (await Category.db.findFirstRow(
            session,
            where: (t) => t.slug.equals('textbooks'),
          ))!;
          Future<double> interestOf(TestStudent who) async =>
              (await UserCategoryInterest.db.findFirstRow(
                session,
                where: (t) =>
                    t.studentId.equals(who.id) &
                    t.categoryId.equals(category.id!),
              ))?.score ??
              0;
          final sale = await endpoints.listings.createListing(
            s.calls,
            fixedDraft(),
            requestId(),
          );
          answered(sale.outcome, OutcomeCode.success);
          answered(
            (await endpoints.bookmarks.setBookmark(
              reader.calls,
              BookmarkTargetKind.listing,
              sale.listingId!,
              true,
            )).outcome,
            OutcomeCode.success,
          );
          expect(await interestOf(reader), closeTo(bookmarkPoints, 0.01));
          final chat = await endpoints.chat.startConversation(
            reader.calls,
            ConversationContextKind.listing,
            sale.listingId!,
            'Is it still available?',
            requestId(),
          );
          answered(chat.outcome, OutcomeCode.success);
          expect(
            await interestOf(reader),
            closeTo(bookmarkPoints + conversationPoints, 0.01),
          );
          final asked = await endpoints.lookingFor.createRequest(
            reader.calls,
            RequestDraft(
              title: 'Graphing calculator',
              categoryId: category.id,
              details: 'TI-84 for calculus this term.',
              budgetCents: 4000,
            ),
            requestId(),
          );
          answered(asked.outcome, OutcomeCode.success);
          expect(
            await interestOf(reader),
            closeTo(
              bookmarkPoints + conversationPoints + requestPostPoints,
              0.01,
            ),
          );
          final helper = await makeStudent(sessionBuilder);
          answered(
            (await endpoints.lookingFor.claimRequest(
              helper.calls,
              asked.postId!,
              'I have one you can have.',
              requestId(),
            )).outcome,
            OutcomeCode.success,
          );
          expect(await interestOf(helper), closeTo(conversationPoints, 0.01));
          final reply = await endpoints.chat.sendMessage(
            s.calls,
            chat.conversationId!,
            'Yes, it is.',
            requestId(),
          );
          answered(reply.outcome, OutcomeCode.success);
          for (final write in [
            () => endpoints.chat.markConversationRead(
              reader.calls,
              chat.conversationId!,
              reply.message!.id,
            ),
            () => endpoints.chat.pinConversation(
              reader.calls,
              chat.conversationId!,
              true,
            ),
            () => endpoints.chat.deleteMyConversation(
              reader.calls,
              chat.conversationId!,
            ),
          ]) {
            answered((await write()).outcome, OutcomeCode.success);
          }

          // 7. The two reads that fade a student's interests: a search by words and the recommended row (FS13).
          final found = await endpoints.listings.searchListings(
            helper.calls,
            query: 'calculus',
            sort: ListingSort.relevance,
            pageSize: 20,
          );
          answered(found.outcome, OutcomeCode.success);
          expect([for (final c in found.items) c.id], [sale.listingId]);
          final row = await endpoints.listings.recommendedListings(
            helper.calls,
          );
          expect(row.personal, isTrue);
          expect([for (final c in row.cards) c.id], contains(sale.listingId));

          // A read that waits in vain for a second connection takes 15 seconds, and the whole walk about one. So
          // even one such wait shows here, also where the code swallowed its failure and answered well.
          expect(watch.elapsed, lessThan(const Duration(seconds: 15)));
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabaseWithPool(2),
  );

  withServerpod(
    'Given more bidders than the pool has connections',
    (sessionBuilder, endpoints) {
      late Session session;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
      });
      setUp(() {
        resetRateLimits();
        restoreMarketClock();
      });
      tearDownAll(restoreMarketClock);

      test('P2: when 25 students bid at once on a pool of 10 '
          'then every bid is decided and none fails', () async {
        final s = await makeStudent(sessionBuilder);
        final bidders = [
          for (var made = 0; made < 25; made++)
            await makeStudent(sessionBuilder),
        ];
        final posted = await postAuction(endpoints, session, s);

        // No row is held: all 25 go at once, rising from $10 by $1.
        final answers = await Future.wait([
          for (final (index, bidder) in bidders.indexed)
            bid(endpoints, bidder, posted.auctionId, 1000 + 100 * index),
        ]);

        for (final answer in answers) {
          expect(
            answer.outcome.code,
            isNot(OutcomeCode.temporary_failure),
            reason: answer.outcome.reason,
          );
          expect(
            answer.outcome.code,
            anyOf(OutcomeCode.success, OutcomeCode.price_changed),
          );
        }
        final k = answers
            .where((answer) => answer.outcome.code == OutcomeCode.success)
            .length;
        final bids = await Bid.db.find(
          session,
          where: (t) => t.auctionId.equals(posted.auctionId),
          orderBy: (t) => t.seq,
        );
        expect(k, greaterThan(0));
        expect(
          [for (final row in bids) row.seq],
          [
            for (var seq = 1; seq <= k; seq++) seq,
          ],
        );
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
