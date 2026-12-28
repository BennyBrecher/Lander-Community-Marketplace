// Sale ratings: the seller says who bought a listing, the buyer (or an auction's winner) rates the seller once the
// two have written to each other about it, the asks, the lock, a changed buyer, two students at once, and what a
// deleted student or listing does to it all.
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/ratings/ratings_service.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given students who buy and sell listings',
    (sessionBuilder, endpoints) {
      late Session session;
      late Category itemCategory;
      late TestStudent developer;
      late TestStudent staff;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        itemCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('textbooks'),
        ))!;
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        staff = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.college_staff,
        );
      });
      setUp(() {
        resetRateLimits();
        final now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
      });
      tearDownAll(() {
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
      });

      String tag() => requestId().substring(0, 6);

      /// A fixed-price listing of [seller]'s, posted through the app's call.
      Future<int> listing(
        TestStudent seller, {
        String title = 'Calculus',
      }) async {
        final created = await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(title: '$title ${tag()}'),
          requestId(),
        );
        expect(created.outcome.code, OutcomeCode.success);
        return created.listingId!;
      }

      /// An auction listing of [seller]'s, in [status], won by [winner] when one is given; closed [closedAgo].
      Future<Auction> auction(
        TestStudent seller, {
        TestStudent? winner,
        AuctionStatus status = AuctionStatus.closed,
        Duration closedAgo = Duration.zero,
      }) async {
        final row = await Listing.db.insertRow(
          session,
          Listing(
            collegeId: seller.row.collegeId,
            sellerId: seller.id,
            categoryId: itemCategory.id!,
            title: 'Desk lamp ${tag()}',
            description: 'Works fine.',
            condition: ListingCondition.good,
            saleFormat: SaleFormat.auction,
            status: ListingStatus.available,
          ),
        );
        final now = DateTime.now().toUtc();
        return Auction.db.insertRow(
          session,
          Auction(
            listingId: row.id!,
            startingPriceCents: 1000,
            minIncrementCents: 100,
            endsAt: now.add(const Duration(hours: 1)),
            status: status,
            winnerId: winner?.id,
            leaderId: winner?.id,
            closedAt: status == AuctionStatus.open
                ? null
                : now.subtract(closedAgo),
            createdAt: now.subtract(const Duration(days: 10)),
          ),
        );
      }

      /// [buyer] writes to [seller] about [listingId]; [seller] answers unless [sellerAnswers] is false.
      Future<int> chat(
        TestStudent buyer,
        int listingId,
        TestStudent seller, {
        bool sellerAnswers = true,
      }) async {
        final started = await endpoints.chat.startConversation(
          buyer.calls,
          ConversationContextKind.listing,
          listingId,
          'Is it still for sale?',
          requestId(),
        );
        expect(started.outcome.code, OutcomeCode.success);
        if (sellerAnswers) {
          final reply = await endpoints.chat.sendMessage(
            seller.calls,
            started.conversationId!,
            'Yes, come by.',
            requestId(),
          );
          expect(reply.outcome.code, OutcomeCode.success);
        }
        return started.conversationId!;
      }

      Future<ActionResult> takeDown(
        TestStudent seller,
        int listingId, {
        ListingSaleOutcome? outcome,
        TestStudent? buyer,
      }) => endpoints.listings.delistMyListing(
        seller.calls,
        listingId,
        saleOutcome: outcome,
        buyerId: buyer?.id,
      );

      Future<ListingSaleResult> setSale(
        TestStudent seller,
        int listingId,
        ListingSaleOutcome outcome, {
        TestStudent? buyer,
      }) => endpoints.listings.setMyListingSale(
        seller.calls,
        listingId,
        outcome,
        buyerId: buyer?.id,
      );

      Future<RateResult> rate(
        TestStudent who,
        int listingId,
        int stars, {
        String? body,
      }) => endpoints.ratings.rateListingSeller(
        who.calls,
        listingId,
        stars,
        body: body,
      );

      Future<SellerRatingStatus> may(TestStudent who, int listingId) async {
        final read = await endpoints.ratings.getListingSellerRating(
          who.calls,
          listingId,
        );
        expect(read.outcome.code, OutcomeCode.success);
        return read.status!;
      }

      Future<Student> reread(TestStudent s) async =>
          (await Student.db.findById(session, s.id))!;

      Future<List<Notification>> asks(TestStudent who, int listingId) =>
          Notification.db.find(
            session,
            where: (t) =>
                t.recipientId.equals(who.id) &
                t.kind.equals(NotificationKind.rating_ask) &
                t.subjectKind.equals(NotificationSubjectKind.listing) &
                t.subjectId.equals(listingId),
          );

      Future<void> readNotifications(TestStudent who) async {
        final read = await endpoints.notifications.listMyNotifications(
          who.calls,
          pageSize: 30,
        );
        expect(read.outcome.code, OutcomeCode.success);
      }

      // ---------------------------------------------------------------------------------------------------
      group('when a plain listing is sold to a student who chatted about it', () {
        late TestStudent seller;
        late TestStudent buyer;
        late TestStudent other;
        late int item;

        setUp(() async {
          seller = await makeStudent(sessionBuilder);
          buyer = await makeStudent(sessionBuilder);
          other = await makeStudent(sessionBuilder);
          item = await listing(seller);
        });

        test('then the seller may name only students where both wrote, the '
            'most recent chat first', () async {
          final quiet = await makeStudent(sessionBuilder);
          await chat(quiet, item, seller, sellerAnswers: false);
          await chat(other, item, seller);
          await chat(buyer, item, seller);
          final list = await endpoints.listings.getMySaleCandidates(
            seller.calls,
            item,
          );
          expect(list.outcome.code, OutcomeCode.success);
          expect(list.candidates.map((c) => c.studentId), [buyer.id, other.id]);
          expect(list.candidates.first.username, buyer.row.username);

          // Not the caller's listing, and a missing one, read the same.
          final notMine = await endpoints.listings.getMySaleCandidates(
            buyer.calls,
            item,
          );
          final missing = await endpoints.listings.getMySaleCandidates(
            seller.calls,
            999999999,
          );
          expect(notMine.outcome.code, OutcomeCode.forbidden);
          expect(missing.outcome.code, OutcomeCode.forbidden);
          expect(notMine.outcome.reason, missing.outcome.reason);
        });

        test(
          'then taking it down names the buyer, who is asked once and may '
          'rate the seller; the seller is told and sees what it was for',
          () async {
            await chat(buyer, item, seller);
            expect((await may(buyer, item)).refusal, RatingRefusal.not_found);

            final down = await takeDown(
              seller,
              item,
              outcome: ListingSaleOutcome.sold_to_student,
              buyer: buyer,
            );
            expect(down.outcome.code, OutcomeCode.success);
            final row = (await Listing.db.findById(session, item))!;
            expect(row.status, ListingStatus.unbrowsable);
            expect(row.soldToId, buyer.id);
            expect(row.saleOutcome, ListingSaleOutcome.sold_to_student);
            expect(row.saleMarkedAt, isNotNull);

            final ask = (await asks(buyer, item)).single;
            expect(ask.actorId, isNull);
            // Reading the notifications asks nothing more.
            await readNotifications(buyer);
            expect(await asks(buyer, item), hasLength(1));

            // The buyer sees it from the chat page and from the veiled listing alike.
            final status = await may(buyer, item);
            expect(status.mayRate, isTrue);
            expect(status.refusal, isNull);
            expect(status.sellerId, seller.id);
            expect(status.sellerUsername, seller.row.username);
            expect(status.mine, isNull);
            final page = await endpoints.listings.getListing(buyer.calls, item);
            expect(page.unavailable, isTrue);
            expect(page.listing, isNull);
            expect(page.sellerRating!.mayRate, isTrue);

            final saved = await rate(buyer, item, 4, body: '  As described. ');
            expect(saved.outcome.code, OutcomeCode.success);
            expect(saved.rating!.body, 'As described.');
            final rating = (await Rating.db.findById(
              session,
              saved.rating!.id,
            ))!;
            expect(rating.ratedStudentId, seller.id);
            expect(rating.raterId, buyer.id);
            expect(rating.basedOnKind, RatingBasisKind.sale);
            expect(rating.basedOnId, item);
            final s = await reread(seller);
            expect(s.ratingSum, 4);
            expect(s.ratingCount, 1);
            expect(await asks(buyer, item), isEmpty, reason: 'answered');

            final told = await Notification.db.find(
              session,
              where: (t) =>
                  t.recipientId.equals(seller.id) &
                  t.kind.equals(NotificationKind.student_rated),
            );
            expect(told.single.actorId, isNull);
            expect(told.single.subjectKind, NotificationSubjectKind.listing);
            expect(told.single.subjectId, item);

            final about = await endpoints.ratings.getRatingsAboutMe(
              seller.calls,
              pageSize: 20,
            );
            expect(about.items.single.basedOnKind, RatingBasisKind.sale);
            expect(about.items.single.basedOnId, item);
            expect(about.items.single.basedOnTitle, row.title);
            final all = await endpoints.admin.findRatings(staff.calls);
            expect(
              all.ratings.firstWhere((r) => r.id == rating.id).basedOnTitle,
              row.title,
            );

            final mine = await may(buyer, item);
            expect(mine.mayRate, isTrue, reason: 'rating again replaces');
            expect(mine.mine!.stars, 4);
            // Rating again replaces; the totals move by the difference.
            await rate(buyer, item, 2);
            final again = await reread(seller);
            expect(again.ratingSum, 2);
            expect(again.ratingCount, 1);
          },
        );

        test('then the buyer\'s ask carries the chat about the listing where '
            'both wrote, which the app opens with the rating sheet up; no other '
            'row carries one', () async {
          // Another student's chat about the same listing, newer than the buyer's, is never the one named.
          final theirs = await chat(buyer, item, seller);
          final notTheirs = await chat(other, item, seller);
          await takeDown(
            seller,
            item,
            outcome: ListingSaleOutcome.sold_to_student,
            buyer: buyer,
          );
          final read = await endpoints.notifications.listMyNotifications(
            buyer.calls,
            pageSize: 30,
          );
          expect(read.outcome.code, OutcomeCode.success);
          final ask = read.items.singleWhere(
            (v) => v.kind == NotificationKind.rating_ask,
          );
          expect(ask.subjectKind, NotificationSubjectKind.listing);
          expect(ask.subjectId, item);
          expect(ask.conversationId, theirs);
          expect(ask.conversationId, isNot(notTheirs));
          for (final v in read.items) {
            if (v.kind != NotificationKind.rating_ask) {
              expect(v.conversationId, isNull, reason: v.kind.name);
            }
          }
          // The seller's own list carries no chat on any row.
          final sellers = await endpoints.notifications.listMyNotifications(
            seller.calls,
            pageSize: 30,
          );
          expect(sellers.items.where((v) => v.conversationId != null), isEmpty);
        });

        test('then a second purchase from the same seller replaces the one '
            'rating, now based on the newer sale', () async {
          await chat(buyer, item, seller);
          await takeDown(
            seller,
            item,
            outcome: ListingSaleOutcome.sold_to_student,
            buyer: buyer,
          );
          final first = await rate(buyer, item, 5);
          final next = await listing(seller, title: 'Physics');
          await chat(buyer, next, seller);
          await takeDown(
            seller,
            next,
            outcome: ListingSaleOutcome.sold_to_student,
            buyer: buyer,
          );
          final second = await rate(buyer, next, 3);
          expect(second.rating!.id, first.rating!.id);
          final row = (await Rating.db.findById(session, first.rating!.id))!;
          expect(row.basedOnId, next);
          final s = await reread(seller);
          expect(s.ratingSum, 3);
          expect(s.ratingCount, 1);
        });

        test('then nobody else may rate: a bystander, someone named nowhere, '
            'a missing listing (in the same words), and the seller', () async {
          await chat(buyer, item, seller);
          await chat(other, item, seller);
          await takeDown(
            seller,
            item,
            outcome: ListingSaleOutcome.sold_to_student,
            buyer: buyer,
          );
          final bystander = await rate(other, item, 1);
          final missing = await rate(buyer, 999999999, 1);
          for (final a in [bystander, missing]) {
            expect(a.outcome.code, OutcomeCode.forbidden);
            expect(a.refusal, RatingRefusal.not_found);
            expect(a.outcome.reason, RatingsService.noSuchPurchase);
          }
          final self = await rate(seller, item, 5);
          expect(self.refusal, RatingRefusal.self);
          expect((await may(seller, item)).refusal, RatingRefusal.self);
          expect((await may(other, item)).refusal, RatingRefusal.not_found);

          // Sold to someone else, or not sold: nobody here may rate.
          final elsewhere = await listing(seller);
          await chat(buyer, elsewhere, seller);
          await takeDown(
            seller,
            elsewhere,
            outcome: ListingSaleOutcome.sold_to_someone_else,
          );
          expect(
            (await rate(buyer, elsewhere, 5)).refusal,
            RatingRefusal.not_found,
          );
          expect((await reread(seller)).ratingCount, 0);
          expect(await asks(buyer, elsewhere), isEmpty);

          // A student not onboarded is told so first.
          final fresh = await makeStudent(sessionBuilder, onboarded: false);
          expect((await may(fresh, item)).refusal, RatingRefusal.not_onboarded);
          expect(
            (await rate(fresh, item, 5)).refusal,
            RatingRefusal.not_onboarded,
          );

          // Another college's listing does not exist for the chat page's read.
          final college = await otherCollege(session);
          final stranger = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final far = await endpoints.ratings.getListingSellerRating(
            stranger.calls,
            item,
          );
          expect(far.outcome.code, OutcomeCode.forbidden);
          expect(far.status, isNull);
        });

        test('then a named buyer with no chat where both wrote is told to '
            'chat first', () async {
          // Named straight in the table: the call itself names only students from the list.
          await takeDown(seller, item);
          await Listing.db.updateById(
            session,
            item,
            columnValues: (t) => [
              t.soldToId(buyer.id),
              t.saleOutcome(ListingSaleOutcome.sold_to_student),
            ],
          );
          final refused = await rate(buyer, item, 5);
          expect(refused.refusal, RatingRefusal.chat_first);
          expect((await may(buyer, item)).refusal, RatingRefusal.chat_first);
        });

        test('then the sale is set only by its seller, on a listing taken '
            'down, from the list', () async {
          await chat(buyer, item, seller);
          final stillUp = await setSale(
            seller,
            item,
            ListingSaleOutcome.sold_to_student,
            buyer: buyer,
          );
          expect(stillUp.outcome.code, OutcomeCode.forbidden);
          await takeDown(seller, item);

          final notMine = await setSale(
            buyer,
            item,
            ListingSaleOutcome.did_not_sell,
          );
          final missing = await setSale(
            seller,
            999999999,
            ListingSaleOutcome.did_not_sell,
          );
          expect(notMine.outcome.code, OutcomeCode.forbidden);
          expect(notMine.outcome.reason, missing.outcome.reason);
          final read = await endpoints.listings.getMyListingSale(
            buyer.calls,
            item,
          );
          expect(read.outcome.code, OutcomeCode.forbidden);
          expect(read.outcome.reason, missing.outcome.reason);

          for (final (outcome, who) in [
            (ListingSaleOutcome.sold_to_student, other), // not on the list
            (ListingSaleOutcome.sold_to_student, seller), // the seller
            (ListingSaleOutcome.sold_to_student, null), // nobody named
            (ListingSaleOutcome.did_not_sell, buyer), // a buyer for no sale
          ]) {
            final wrong = await setSale(seller, item, outcome, buyer: who);
            expect(wrong.outcome.code, OutcomeCode.invalid_input);
            expect(wrong.outcome.field, 'buyerId');
          }
          // A refused sale with the take-down leaves the listing up.
          final other2 = await listing(seller);
          final refused = await takeDown(
            seller,
            other2,
            outcome: ListingSaleOutcome.sold_to_student,
            buyer: other,
          );
          expect(refused.outcome.code, OutcomeCode.invalid_input);
          expect(
            (await Listing.db.findById(session, other2))!.status,
            ListingStatus.available,
          );

          final unset = await endpoints.listings.getMyListingSale(
            seller.calls,
            item,
          );
          expect(unset.sale!.outcome, isNull);
          expect(unset.sale!.locked, isFalse);

          final named = await setSale(
            seller,
            item,
            ListingSaleOutcome.sold_to_student,
            buyer: buyer,
          );
          expect(named.outcome.code, OutcomeCode.success);
          expect(named.sale!.outcome, ListingSaleOutcome.sold_to_student);
          expect(named.sale!.buyerId, buyer.id);
          expect(named.sale!.buyerUsername, buyer.row.username);
          expect(named.sale!.markedAt, isNotNull);
          expect(named.sale!.locked, isFalse);
          expect(await asks(buyer, item), hasLength(1));
          // Saying the same again changes nothing and asks nothing more.
          await setSale(
            seller,
            item,
            ListingSaleOutcome.sold_to_student,
            buyer: buyer,
          );
          expect(await asks(buyer, item), hasLength(1));
        });

        test('then changing the buyer before any rating takes the right and '
            'the ask from the first one', () async {
          await chat(buyer, item, seller);
          await chat(other, item, seller);
          await takeDown(
            seller,
            item,
            outcome: ListingSaleOutcome.sold_to_student,
            buyer: buyer,
          );
          expect(await asks(buyer, item), hasLength(1));

          await setSale(
            seller,
            item,
            ListingSaleOutcome.sold_to_student,
            buyer: other,
          );
          expect(await asks(buyer, item), isEmpty);
          expect(await asks(other, item), hasLength(1));
          expect((await rate(buyer, item, 1)).refusal, RatingRefusal.not_found);
          expect((await may(other, item)).mayRate, isTrue);

          await setSale(seller, item, ListingSaleOutcome.did_not_sell);
          expect(await asks(other, item), isEmpty);
          expect((await rate(other, item, 1)).refusal, RatingRefusal.not_found);
          final row = (await Listing.db.findById(session, item))!;
          expect(row.soldToId, isNull);
          expect(row.saleOutcome, ListingSaleOutcome.did_not_sell);
          expect((await reread(seller)).ratingCount, 0);
        });

        test('then once the buyer rated, the sale is locked, removed or '
            'not', () async {
          await chat(buyer, item, seller);
          await chat(other, item, seller);
          await takeDown(
            seller,
            item,
            outcome: ListingSaleOutcome.sold_to_student,
            buyer: buyer,
          );
          final id = (await rate(buyer, item, 1)).rating!.id;
          final read = await endpoints.listings.getMyListingSale(
            seller.calls,
            item,
          );
          expect(read.sale!.locked, isTrue);
          for (final (outcome, who) in [
            (ListingSaleOutcome.sold_to_student, other),
            (ListingSaleOutcome.sold_to_someone_else, null),
            (ListingSaleOutcome.did_not_sell, null),
          ]) {
            final refused = await setSale(seller, item, outcome, buyer: who);
            expect(refused.outcome.code, OutcomeCode.forbidden);
          }
          final same = await setSale(
            seller,
            item,
            ListingSaleOutcome.sold_to_student,
            buyer: buyer,
          );
          expect(same.outcome.code, OutcomeCode.success);

          // The seller reports it, staff remove it; still locked, and the buyer cannot rate the seller again.
          expect(
            (await endpoints.ratings.reportRating(
              seller.calls,
              id,
            )).outcome.code,
            OutcomeCode.success,
          );
          await endpoints.admin.removeRating(staff.calls, id, 'Off topic');
          expect((await reread(seller)).ratingCount, 0);
          expect(
            (await setSale(
              seller,
              item,
              ListingSaleOutcome.did_not_sell,
            )).outcome.code,
            OutcomeCode.forbidden,
          );
          final status = await may(buyer, item);
          expect(status.refusal, RatingRefusal.removed);
          expect(status.mine, isNull);
          expect(status.mineRemovedReason, 'Off topic');
          expect((await rate(buyer, item, 5)).refusal, RatingRefusal.removed);
          // Staff restore it: counted again, and the buyer may change it.
          await endpoints.admin.restoreRating(staff.calls, id);
          expect((await reread(seller)).ratingSum, 1);
          expect(
            (await rate(buyer, item, 3)).outcome.code,
            OutcomeCode.success,
          );
        });

        test('then a buyer rating while the seller changes the buyer ends one '
            'way or the other, never both', () async {
          for (var round = 0; round < 4; round++) {
            final s = await makeStudent(sessionBuilder);
            final a = await makeStudent(sessionBuilder);
            final b = await makeStudent(sessionBuilder);
            final id = await listing(s);
            await chat(a, id, s);
            await chat(b, id, s);
            await takeDown(
              s,
              id,
              outcome: ListingSaleOutcome.sold_to_student,
              buyer: a,
            );
            final (rated, changed) = await (
              rate(a, id, 2),
              setSale(s, id, ListingSaleOutcome.sold_to_student, buyer: b),
            ).wait;
            final ratedOk = rated.outcome.code == OutcomeCode.success;
            final changedOk = changed.outcome.code == OutcomeCode.success;
            expect(ratedOk != changedOk, isTrue, reason: 'exactly one wins');
            final row = (await Listing.db.findById(session, id))!;
            final seller = await Student.db.findById(session, s.id);
            if (ratedOk) {
              expect(row.soldToId, a.id);
              expect(seller!.ratingCount, 1);
            } else {
              expect(rated.refusal, RatingRefusal.not_found);
              expect(row.soldToId, b.id);
              expect(seller!.ratingCount, 0);
            }
          }
        });

        test('then the database refuses a buyer for a listing that was not '
            'sold to a student, and the seller as its own buyer', () async {
          for (final values in <List<Object?>>[
            [buyer.id, ListingSaleOutcome.did_not_sell],
            [buyer.id, null],
            [seller.id, ListingSaleOutcome.sold_to_student],
          ]) {
            await expectLater(
              Listing.db.updateById(
                session,
                item,
                columnValues: (t) => [
                  t.soldToId(values[0] as int?),
                  t.saleOutcome(values[1] as ListingSaleOutcome?),
                ],
              ),
              throwsA(anything),
            );
          }
        });
      });

      // ---------------------------------------------------------------------------------------------------
      group('when an auction\'s winner rates its seller', () {
        late TestStudent seller;
        late TestStudent winner;
        late TestStudent bystander;

        setUp(() async {
          seller = await makeStudent(sessionBuilder);
          winner = await makeStudent(sessionBuilder);
          bystander = await makeStudent(sessionBuilder);
        });

        test('then the winner rates once both wrote about the listing, '
            'based on the auction', () async {
          final won = await auction(seller, winner: winner);
          final early = await rate(winner, won.listingId, 4);
          expect(early.refusal, RatingRefusal.chat_first);
          await chat(winner, won.listingId, seller);
          final saved = await rate(winner, won.listingId, 4);
          expect(saved.outcome.code, OutcomeCode.success);
          final row = (await Rating.db.findById(session, saved.rating!.id))!;
          expect(row.basedOnKind, RatingBasisKind.auction);
          expect(row.basedOnId, won.id);
          final told = await Notification.db.find(
            session,
            where: (t) =>
                t.recipientId.equals(seller.id) &
                t.kind.equals(NotificationKind.student_rated),
          );
          expect(told.single.subjectKind, NotificationSubjectKind.auction);
          expect(told.single.subjectId, won.id);
          final about = await endpoints.ratings.getRatingsAboutMe(
            seller.calls,
            pageSize: 20,
          );
          expect(about.items.single.basedOnTitle, startsWith('Desk lamp'));
          final page = await endpoints.listings.getListing(
            winner.calls,
            won.listingId,
          );
          expect(page.listing, isNotNull);
          expect(page.sellerRating!.mine!.stars, 4);
          expect(page.sellerRating!.mayRate, isTrue);
        });

        test('then an open auction is not closed, a canceled one rates '
            'nobody, and only the winner may rate', () async {
          final open = await auction(seller, status: AuctionStatus.open);
          await chat(winner, open.listingId, seller);
          expect(
            (await rate(winner, open.listingId, 5)).refusal,
            RatingRefusal.not_closed,
          );
          final canceled = await auction(
            seller,
            winner: winner,
            status: AuctionStatus.canceled,
          );
          await chat(winner, canceled.listingId, seller);
          expect(
            (await rate(winner, canceled.listingId, 5)).refusal,
            RatingRefusal.canceled,
          );
          expect(
            (await may(winner, canceled.listingId)).refusal,
            RatingRefusal.canceled,
          );
          final won = await auction(seller, winner: winner);
          await chat(bystander, won.listingId, seller);
          final refused = await rate(bystander, won.listingId, 5);
          expect(refused.refusal, RatingRefusal.not_found);
          expect(refused.outcome.reason, RatingsService.noSuchPurchase);
          expect((await reread(seller)).ratingCount, 0);
        });

        test('then the seller may name only the winner, only once it closed '
            'with one', () async {
          final open = await auction(seller, status: AuctionStatus.open);
          expect(
            (await endpoints.listings.getMySaleCandidates(
              seller.calls,
              open.listingId,
            )).candidates,
            isEmpty,
          );
          final won = await auction(seller, winner: winner);
          await chat(bystander, won.listingId, seller);
          final list = await endpoints.listings.getMySaleCandidates(
            seller.calls,
            won.listingId,
          );
          expect(list.candidates.map((c) => c.studentId), [winner.id]);
          await takeDown(seller, won.listingId);
          for (final (outcome, who) in [
            (ListingSaleOutcome.sold_to_student, bystander),
            (ListingSaleOutcome.sold_to_someone_else, null),
            (ListingSaleOutcome.did_not_sell, null),
          ]) {
            final refused = await setSale(
              seller,
              won.listingId,
              outcome,
              buyer: who,
            );
            expect(refused.outcome.code, OutcomeCode.forbidden);
          }
          // A seller's word does not make a bystander the buyer of an auction.
          expect(
            (await rate(bystander, won.listingId, 5)).refusal,
            RatingRefusal.not_found,
          );
        });

        test('then marking it handed over asks the winner once, when a chat '
            'where both wrote exists', () async {
          final won = await auction(seller, winner: winner);
          final talk = await chat(winner, won.listingId, seller);
          final marked = await takeDown(
            seller,
            won.listingId,
            outcome: ListingSaleOutcome.sold_to_student,
            buyer: winner,
          );
          expect(marked.outcome.code, OutcomeCode.success);
          expect(await asks(winner, won.listingId), hasLength(1));
          // The ask opens the chat about the auction's listing, with the rating sheet up.
          final list = await endpoints.notifications.listMyNotifications(
            winner.calls,
            pageSize: 30,
          );
          expect(
            list.items
                .singleWhere((v) => v.kind == NotificationKind.rating_ask)
                .conversationId,
            talk,
          );
          // Three days later, reading the notifications asks nothing more.
          await Auction.db.updateById(
            session,
            won.id!,
            columnValues: (t) => [
              t.closedAt(
                DateTime.now().toUtc().subtract(const Duration(days: 4)),
              ),
            ],
          );
          await readNotifications(winner);
          expect(await asks(winner, won.listingId), hasLength(1));
          await rate(winner, won.listingId, 5);
          expect(await asks(winner, won.listingId), isEmpty);
          await readNotifications(winner);
          expect(await asks(winner, won.listingId), isEmpty);

          // Without a chat, marking it asks nothing.
          final quiet = await auction(seller, winner: winner);
          await takeDown(
            seller,
            quiet.listingId,
            outcome: ListingSaleOutcome.sold_to_student,
            buyer: winner,
          );
          expect(await asks(winner, quiet.listingId), isEmpty);
        });

        test('then three days after it closed the winner is asked when they '
            'read their notifications, once, and only with a chat', () async {
          final won = await auction(
            seller,
            winner: winner,
            closedAgo: const Duration(days: 2),
          );
          await chat(winner, won.listingId, seller);
          await readNotifications(winner);
          expect(await asks(winner, won.listingId), isEmpty, reason: '2 days');

          final old = await auction(
            seller,
            winner: winner,
            closedAgo: const Duration(days: 4),
          );
          await chat(winner, old.listingId, seller, sellerAnswers: false);
          await readNotifications(winner);
          expect(await asks(winner, old.listingId), isEmpty, reason: 'no chat');
          await endpoints.chat.sendMessage(
            seller.calls,
            (await Conversation.db.findFirstRow(
              session,
              where: (t) =>
                  t.contextKind.equals(ConversationContextKind.listing) &
                  t.contextId.equals(old.listingId),
            ))!.id!,
            'Pick it up tomorrow.',
            requestId(),
          );
          await Future.wait([
            for (var i = 0; i < 3; i++) readNotifications(winner),
          ]);
          expect(await asks(winner, old.listingId), hasLength(1));
          expect(
            await asks(seller, old.listingId),
            isEmpty,
            reason: 'the seller is never asked',
          );
          await readNotifications(seller);
          expect(await asks(seller, old.listingId), isEmpty);

          // An auction already rated is not asked about.
          final rated = await auction(seller, winner: winner);
          await chat(winner, rated.listingId, seller);
          await rate(winner, rated.listingId, 3);
          await Auction.db.updateById(
            session,
            rated.id!,
            columnValues: (t) => [
              t.closedAt(
                DateTime.now().toUtc().subtract(const Duration(days: 5)),
              ),
            ],
          );
          await readNotifications(winner);
          expect(await asks(winner, rated.listingId), isEmpty);
        });
      });

      // ---------------------------------------------------------------------------------------------------
      group('when a seller reads their taken-down listings', () {
        test('then only their own taken-down ones that still exist come, the '
            'latest taken down first, each with its sale', () async {
          final seller = await makeStudent(sessionBuilder);
          final buyer = await makeStudent(sessionBuilder);
          final stranger = await makeStudent(sessionBuilder);
          final sold = await listing(seller, title: 'Sold');
          final unsaid = await listing(seller, title: 'Unsaid');
          final elsewhere = await listing(seller, title: 'Elsewhere');
          final stillUp = await listing(seller, title: 'Still up');
          final expired = await listing(seller, title: 'Expired');
          final theirs = await listing(stranger, title: 'Theirs');
          await chat(buyer, sold, seller);

          await takeDown(
            seller,
            sold,
            outcome: ListingSaleOutcome.sold_to_student,
            buyer: buyer,
          );
          await takeDown(seller, unsaid);
          await takeDown(
            seller,
            elsewhere,
            outcome: ListingSaleOutcome.sold_to_someone_else,
          );
          await takeDown(seller, expired);
          await takeDown(stranger, theirs);
          // Taken down at known times, so the order does not hang on the clock's resolution.
          final now = DateTime.now().toUtc();
          for (final (id, ago) in [
            (sold, const Duration(days: 3)),
            (unsaid, const Duration(days: 1)),
            (elsewhere, const Duration(days: 2)),
          ]) {
            final row = (await Listing.db.findById(session, id))!;
            await Listing.db.updateRow(
              session,
              row.copyWith(
                unlistedAt: now.subtract(ago),
                deleteAfter: now.subtract(ago).add(const Duration(days: 30)),
              ),
            );
          }
          // Past its 30 days: deleted for good, though the sweep has not reached it yet.
          final old = (await Listing.db.findById(session, expired))!;
          await Listing.db.updateRow(
            session,
            old.copyWith(
              unlistedAt: now.subtract(const Duration(days: 31)),
              deleteAfter: now.subtract(const Duration(days: 1)),
            ),
          );

          final read = await endpoints.listings.listMyTakenDownListings(
            seller.calls,
          );
          expect(read.outcome.code, OutcomeCode.success);
          expect(read.listings.map((t) => t.listing.id), [
            unsaid,
            elsewhere,
            sold,
          ]);
          final byId = {for (final t in read.listings) t.listing.id: t};
          expect(byId[unsaid]!.listing.title, startsWith('Unsaid'));
          expect(
            byId[unsaid]!.takenDownAt.difference(
              now.subtract(const Duration(days: 1)),
            ),
            lessThan(const Duration(seconds: 1)),
          );
          for (final t in read.listings) {
            expect(t.listing.status, ListingStatus.unbrowsable);
            expect(t.listing.sellerId, seller.id);
            expect(t.sale.listingId, t.listing.id);
            // The same sale getMyListingSale gives.
            final one = await endpoints.listings.getMyListingSale(
              seller.calls,
              t.listing.id,
            );
            expect(t.sale.toJson(), one.sale!.toJson());
          }
          expect(byId[sold]!.sale.outcome, ListingSaleOutcome.sold_to_student);
          expect(byId[sold]!.sale.buyerId, buyer.id);
          expect(byId[sold]!.sale.buyerUsername, buyer.row.username);
          expect(byId[sold]!.sale.locked, isFalse);
          expect(byId[unsaid]!.sale.outcome, isNull);
          expect(byId[unsaid]!.sale.buyerUsername, isNull);
          expect(
            byId[elsewhere]!.sale.outcome,
            ListingSaleOutcome.sold_to_someone_else,
          );
          expect(byId.containsKey(stillUp), isFalse);
          expect(byId.containsKey(expired), isFalse);
          expect(byId.containsKey(theirs), isFalse);

          // Once the buyer rated, the row says it is locked.
          await rate(buyer, sold, 5);
          final after = await endpoints.listings.listMyTakenDownListings(
            seller.calls,
          );
          final locked = after.listings.firstWhere(
            (t) => t.listing.id == sold,
          );
          expect(locked.sale.locked, isTrue);
          expect(
            after.listings
                .where((t) => t.listing.id != sold)
                .every((t) => !t.sale.locked),
            isTrue,
          );

          // The other student sees only their own.
          final strangers = await endpoints.listings.listMyTakenDownListings(
            stranger.calls,
          );
          expect(strangers.listings.map((t) => t.listing.id), [theirs]);
        });

        test('then a student with none gets an empty list', () async {
          final nobody = await makeStudent(sessionBuilder);
          await listing(nobody, title: 'Up');
          final read = await endpoints.listings.listMyTakenDownListings(
            nobody.calls,
          );
          expect(read.outcome.code, OutcomeCode.success);
          expect(read.listings, isEmpty);
        });
      });

      // ---------------------------------------------------------------------------------------------------
      group('when a student or listing of a sale is deleted', () {
        test('then deleting the buyer empties "sold to" and keeps the outcome '
            'and the stars', () async {
          final seller = await makeStudent(sessionBuilder);
          final buyer = await makeStudent(sessionBuilder);
          final item = await listing(seller);
          await chat(buyer, item, seller);
          await takeDown(
            seller,
            item,
            outcome: ListingSaleOutcome.sold_to_student,
            buyer: buyer,
          );
          final id = (await rate(buyer, item, 4)).rating!.id;
          final preview = await endpoints.admin.previewDeleteStudent(
            developer.calls,
            buyer.id,
          );
          expect(preview.outcome.code, OutcomeCode.success);
          final done = await endpoints.admin.deleteStudent(
            developer.calls,
            buyer.id,
            buyer.row.username,
          );
          expect(done.outcome.code, OutcomeCode.success);
          final row = (await Listing.db.findById(session, item))!;
          expect(row.soldToId, isNull);
          expect(row.saleOutcome, ListingSaleOutcome.sold_to_student);
          final rating = (await Rating.db.findById(session, id))!;
          expect(rating.raterId, isNull);
          expect((await reread(seller)).ratingCount, 1);
          final sale = await endpoints.listings.getMyListingSale(
            seller.calls,
            item,
          );
          expect(sale.sale!.buyerId, isNull);
          expect(sale.sale!.locked, isTrue);
        });

        test('then deleting the listing takes its asks and leaves the '
            'rating', () async {
          final seller = await makeStudent(sessionBuilder);
          final buyer = await makeStudent(sessionBuilder);
          final other = await makeStudent(sessionBuilder);
          final item = await listing(seller);
          await chat(buyer, item, seller);
          await chat(other, item, seller);
          await takeDown(
            seller,
            item,
            outcome: ListingSaleOutcome.sold_to_student,
            buyer: buyer,
          );
          final id = (await rate(buyer, item, 5)).rating!.id;
          final second = await listing(seller);
          await chat(other, second, seller);
          await takeDown(
            seller,
            second,
            outcome: ListingSaleOutcome.sold_to_student,
            buyer: other,
          );
          expect(await asks(other, second), hasLength(1));
          final title = (await Listing.db.findById(session, item))!.title;
          for (final (listingId, confirm) in [
            (item, title),
            (second, (await Listing.db.findById(session, second))!.title),
          ]) {
            final done = await endpoints.admin.deleteListing(
              developer.calls,
              listingId,
              confirm,
              reason: 'Not allowed here.',
            );
            expect(done.outcome.code, OutcomeCode.success);
          }
          expect(await asks(other, second), isEmpty);
          final rating = (await Rating.db.findById(session, id))!;
          expect(rating.removedAt, isNull);
          expect((await reread(seller)).ratingCount, 1);
          final about = await endpoints.ratings.getRatingsAboutMe(
            seller.calls,
            pageSize: 20,
          );
          expect(about.items.single.basedOnKind, RatingBasisKind.sale);
          expect(about.items.single.basedOnTitle, isNull);
          final gone = await endpoints.ratings.getListingSellerRating(
            buyer.calls,
            item,
          );
          expect(gone.outcome.code, OutcomeCode.forbidden);
          expect(gone.outcome.reason, RatingsService.noSuchListing);
        });
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
