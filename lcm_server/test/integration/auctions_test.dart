// Bidding, one call at a time: what a bid is answered and what it saves, who may bid, the request ID, the college
// wall, the order of refusals, the rate limit, what getAuction shows each viewer, and the checks the database
// itself keeps. No two calls are made to meet here; auction_races_test.dart does that.
import 'dart:convert';

import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/listings/auction_rules.dart';
import 'package:lcm_server/src/listings/auction_service.dart';
import 'package:lcm_server/src/listings/auction_words.dart';
import 'package:lcm_server/src/matching/request_matcher.dart';
import 'package:lcm_server/src/settings/settings_registry.dart';
import 'package:lcm_server/src/settings/settings_service.dart';
import 'package:lcm_server/src/shared/rate_limiter.dart';
import 'package:lcm_server/src/shared/rule_failure.dart';
import 'package:lcm_server/src/shared/schema_extras.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given students who bid on auctions',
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
      tearDownAll(() {
        resetRateLimits();
        restoreMarketClock();
      });

      Future<TestStudent> student() => makeStudent(sessionBuilder);

      /// The auction's row as it is stored now.
      Future<Auction> rowOf(int auctionId) async =>
          (await Auction.db.findById(session, auctionId))!;

      /// The auction's accepted bids, in the order they were accepted.
      Future<List<Bid>> bidsOf(int auctionId) => Bid.db.find(
        session,
        where: (t) => t.auctionId.equals(auctionId),
        orderBy: (t) => t.seq,
      );

      /// Every bid row of one student, on any auction.
      Future<List<Bid>> bidsBy(TestStudent who) =>
          Bid.db.find(session, where: (t) => t.bidderId.equals(who.id));

      /// The student's notices about one auction, oldest first, of one kind when [kind] is given.
      Future<List<Notification>> noticesOf(
        TestStudent who,
        int auctionId, {
        NotificationKind? kind,
      }) async => [
        for (final row in await Notification.db.find(
          session,
          where: (t) =>
              t.recipientId.equals(who.id) &
              t.subjectKind.equals(NotificationSubjectKind.auction) &
              t.subjectId.equals(auctionId),
          orderBy: (t) => t.id,
        ))
          if (kind == null || row.kind == kind) row,
      ];

      /// The answers kept for the student's bids, for one request ID when [request] is given.
      Future<List<IdempotencyRecord>> storedOf(
        TestStudent who, [
        String? request,
      ]) async => [
        for (final row in await IdempotencyRecord.db.find(
          session,
          where: (t) =>
              t.studentId.equals(who.id) & t.operation.equals('placeBid'),
        ))
          if (request == null || row.requestId == request) row,
      ];

      /// The student's follow rows of one auction.
      Future<List<AuctionFollow>> followsOf(TestStudent who, int auctionId) =>
          AuctionFollow.db.find(
            session,
            where: (t) =>
                t.auctionId.equals(auctionId) & t.studentId.equals(who.id),
          );

      /// The student's interest rows, in every category.
      Future<List<UserCategoryInterest>> pointsOf(TestStudent who) =>
          UserCategoryInterest.db.find(
            session,
            where: (t) => t.studentId.equals(who.id),
          );

      /// The points an accepted bid earns now.
      Future<double> bidPointsNow() =>
          const SettingsService().decimal(session, SettingKeys.bidPoints);

      test('A1: when the first bid is the starting price '
          'then it is accepted and everything it causes is saved', () async {
        final s = await student();
        final b1 = await student();
        final posted = await postAuction(endpoints, session, s);
        final listing = (await Listing.db.findById(session, posted.listingId))!;

        final answer = await bid(endpoints, b1, posted.auctionId, 1000);

        expect(answer.outcome.code, OutcomeCode.success);
        expect(answer.bidId, isNotNull);
        final view = answer.auction!;
        expect(view.currentBidCents, 1000);
        expect(view.minimumNextBidCents, 1100);
        expect(view.bidCount, 1);
        expect(view.iAmLeading, isTrue);
        expect(view.iBid, isTrue);
        expect(view.isMine, isFalse);
        expect(view.status, AuctionStatus.open);
        expect(view.closedAt, isNull);
        expect(view.listingId, posted.listingId);

        final bids = await bidsOf(posted.auctionId);
        expect(bids, hasLength(1));
        expect(bids.single.id, answer.bidId);
        expect(bids.single.seq, 1);
        expect(bids.single.amountCents, 1000);
        expect(bids.single.bidderId, b1.id);

        final row = await rowOf(posted.auctionId);
        expect(row.leaderId, b1.id);
        expect(row.lastBidSeq, 1);

        final follows = await AuctionFollow.db.find(
          session,
          where: (t) => t.auctionId.equals(posted.auctionId),
        );
        expect(follows, hasLength(1));
        expect(follows.single.studentId, b1.id);
        expect(follows.single.source, AuctionFollowSource.bid);
        expect(follows.single.notify, isTrue);

        // The seller is not told of each bid, and the bidder is told nothing either.
        expect(await noticesOf(s, posted.auctionId), isEmpty);
        expect(await noticesOf(b1, posted.auctionId), isEmpty);

        final points = await pointsOf(b1);
        expect(points, hasLength(1));
        expect(points.single.categoryId, listing.categoryId);
        expect(points.single.score, await bidPointsNow());
      });

      test('A2: when a bid is below the minimum '
          'then it is refused with the numbers and saves nothing', () async {
        final s = await student();
        final b1 = await student();
        final b2 = await student();
        final posted = await postAuction(endpoints, session, s);

        final low = await bid(endpoints, b1, posted.auctionId, 900);
        expect(low.outcome.code, OutcomeCode.price_changed);
        expect(low.outcome.reason, bidTooLow);
        expect(low.auction!.currentBidCents, isNull);
        expect(low.auction!.minimumNextBidCents, 1000);
        expect(await bidsOf(posted.auctionId), isEmpty);
        expect(await followsOf(b1, posted.auctionId), isEmpty);
        expect(await pointsOf(b1), isEmpty);

        final first = await bid(endpoints, b1, posted.auctionId, 1000);
        expect(first.outcome.code, OutcomeCode.success);
        final equal = await bid(endpoints, b2, posted.auctionId, 1000);
        expect(equal.outcome.code, OutcomeCode.price_changed);
        expect(equal.auction!.currentBidCents, 1000);
        expect(equal.auction!.minimumNextBidCents, 1100);
      });

      test('A3: when a student is outbid then they alone are told, '
          'and bidding again answers that notice', () async {
        final s = await student();
        final b1 = await student();
        final b2 = await student();
        final posted = await postAuction(endpoints, session, s);
        await bid(endpoints, b1, posted.auctionId, 1000);
        await bid(endpoints, b2, posted.auctionId, 1100);

        final told = await noticesOf(
          b1,
          posted.auctionId,
          kind: NotificationKind.outbid,
        );
        expect(told, hasLength(1));
        expect(told.single.actorId, isNull);
        expect(told.single.subjectKind, NotificationSubjectKind.auction);
        expect(told.single.subjectId, posted.auctionId);
        expect(told.single.readAt, isNull);
        expect(await noticesOf(s, posted.auctionId), isEmpty);

        final seen = await endpoints.auction.getAuction(
          b1.calls,
          posted.auctionId,
        );
        expect(seen.outcome.code, OutcomeCode.success);
        expect(seen.auction!.iAmLeading, isFalse);
        expect(seen.auction!.iBid, isTrue);

        final again = await bid(endpoints, b1, posted.auctionId, 1200);
        expect(again.outcome.code, OutcomeCode.success);
        final answered = await noticesOf(
          b1,
          posted.auctionId,
          kind: NotificationKind.outbid,
        );
        expect(answered, hasLength(1));
        expect(answered.single.id, told.single.id);
        expect(answered.single.readAt, isNotNull);
        final b2Told = await noticesOf(
          b2,
          posted.auctionId,
          kind: NotificationKind.outbid,
        );
        expect(b2Told, hasLength(1));
        expect(b2Told.single.readAt, isNull);
      });

      test('A4: when the leader bids over their own top bid '
          'then it is refused and that refusal is not kept', () async {
        final s = await student();
        final b1 = await student();
        final b2 = await student();
        final posted = await postAuction(endpoints, session, s);
        await bid(endpoints, b1, posted.auctionId, 1000);
        final r = requestId();

        final over = await bid(
          endpoints,
          b1,
          posted.auctionId,
          1200,
          request: r,
        );
        expect(over.outcome.code, OutcomeCode.forbidden);
        expect(over.outcome.reason, alreadyLeading);
        expect(over.auction, isNotNull);
        expect(over.auction!.iAmLeading, isTrue);
        expect(over.auction!.currentBidCents, 1000);
        expect(await bidsOf(posted.auctionId), hasLength(1));
        expect(await storedOf(b1, r), isEmpty);

        // Once someone else leads, the very same request is a fresh bid.
        final other = await bid(endpoints, b2, posted.auctionId, 1100);
        expect(other.outcome.code, OutcomeCode.success);
        final retry = await bid(
          endpoints,
          b1,
          posted.auctionId,
          1200,
          request: r,
        );
        expect(retry.outcome.code, OutcomeCode.success);
        expect(
          [for (final row in await bidsOf(posted.auctionId)) row.seq],
          [
            1,
            2,
            3,
          ],
        );
      });

      test('A5: when the seller bids, alone or beside a real bidder, '
          'then the seller is refused', () async {
        final s = await student();
        final b1 = await student();
        final posted = await postAuction(endpoints, session, s);
        final r = requestId();

        final own = await bid(endpoints, s, posted.auctionId, 1000, request: r);
        expect(own.outcome.code, OutcomeCode.forbidden);
        expect(own.outcome.reason, ownAuction);
        expect(own.auction, isNotNull);
        expect(own.auction!.isMine, isTrue);
        expect(await bidsOf(posted.auctionId), isEmpty);

        final again = await bid(
          endpoints,
          s,
          posted.auctionId,
          1000,
          request: r,
        );
        expect(again.outcome.code, own.outcome.code);
        expect(again.outcome.reason, own.outcome.reason);
        expect(await storedOf(s, r), hasLength(1));

        final both = await Future.wait([
          bid(endpoints, s, posted.auctionId, 1000),
          bid(endpoints, b1, posted.auctionId, 1000),
        ]);
        expect(both[0].outcome.code, OutcomeCode.forbidden);
        expect(both[0].outcome.reason, ownAuction);
        expect(both[1].outcome.code, OutcomeCode.success);
        final bids = await bidsOf(posted.auctionId);
        expect(bids, hasLength(1));
        expect(bids.single.bidderId, b1.id);
      });

      test('A6: when college staff bid then they are refused, '
          'and a developer bids as a student does', () async {
        final s = await student();
        final staff = await promote(
          sessionBuilder,
          await student(),
          StudentRole.college_staff,
        );
        final developer = await promote(
          sessionBuilder,
          await student(),
          StudentRole.developer,
        );
        final posted = await postAuction(endpoints, session, s);
        final r = requestId();

        final refused = await bid(
          endpoints,
          staff,
          posted.auctionId,
          1000,
          request: r,
        );
        expect(refused.outcome.code, OutcomeCode.forbidden);
        expect(refused.outcome.reason, biddingForStudents);
        expect(refused.auction, isNull);
        expect(await storedOf(staff), isEmpty);
        expect(await bidsOf(posted.auctionId), isEmpty);
        expect(await followsOf(staff, posted.auctionId), isEmpty);

        final accepted = await bid(
          endpoints,
          developer,
          posted.auctionId,
          1000,
        );
        expect(accepted.outcome.code, OutcomeCode.success);
        expect((await bidsOf(posted.auctionId)).single.bidderId, developer.id);
      });

      test('A7: when the bidder has not finished the wizard, or their account '
          'is closed, then the bid is refused', () async {
        final s = await student();
        final unfinished = await makeStudent(sessionBuilder, onboarded: false);
        final closed = await student();
        await Student.db.updateById(
          session,
          closed.id,
          columnValues: (t) => [t.deletedAt(DateTime.now().toUtc())],
        );
        final posted = await postAuction(endpoints, session, s);

        final first = await bid(endpoints, unfinished, posted.auctionId, 1000);
        expect(first.outcome.code, OutcomeCode.forbidden);
        expect(first.outcome.reason, Reasons.onboardingNeeded);
        expect(first.auction, isNull);

        final second = await bid(endpoints, closed, posted.auctionId, 1000);
        expect(second.outcome.code, OutcomeCode.forbidden);
        expect(second.outcome.reason, 'This account is closed.');
        expect(second.auction, isNull);

        expect(await bidsOf(posted.auctionId), isEmpty);
        for (final who in [unfinished, closed]) {
          expect(await storedOf(who), isEmpty);
          expect(await followsOf(who, posted.auctionId), isEmpty);
          expect(await pointsOf(who), isEmpty);
        }
      });

      test(
        'A8: when the amount is not above zero, not a whole dollar or above '
        'the ceiling, or the request ID is empty, then nothing is kept',
        () async {
          final s = await student();
          final b1 = await student();
          final posted = await postAuction(endpoints, session, s);

          Future<void> refused(
            int amountCents, {
            required String field,
            String? reason,
            String? request,
          }) async {
            final answer = await bid(
              endpoints,
              b1,
              posted.auctionId,
              amountCents,
              request: request,
            );
            expect(answer.outcome.code, OutcomeCode.invalid_input);
            expect(answer.outcome.field, field);
            if (reason != null) expect(answer.outcome.reason, reason);
            expect(answer.auction, isNull);
            expect(await bidsBy(b1), isEmpty);
            expect(await storedOf(b1), isEmpty);
          }

          await refused(0, field: 'amountCents', reason: bidAboveZero);
          await refused(-100, field: 'amountCents', reason: bidAboveZero);
          await refused(1050, field: 'amountCents', reason: bidWholeDollars);
          await refused(
            maxBidCents + 100,
            field: 'amountCents',
            reason: bidTooLarge,
          );
          await refused(1000, field: 'requestId', request: '');
        },
      );

      test('A9: when a bid is the largest LCM takes '
          'then nobody can bid over it', () async {
        final s = await student();
        final b1 = await student();
        final b2 = await student();
        final posted = await postAuction(endpoints, session, s);

        final top = await bid(endpoints, b1, posted.auctionId, maxBidCents);
        expect(top.outcome.code, OutcomeCode.success);
        expect(top.auction!.minimumNextBidCents, greaterThan(maxBidCents));

        final same = await bid(endpoints, b2, posted.auctionId, maxBidCents);
        expect(same.outcome.code, OutcomeCode.price_changed);
      });

      test(
        'A10: when a request ID is repeated '
        'then the first decision comes back and nothing is saved twice',
        () async {
          final s = await student();
          final b1 = await student();
          final b2 = await student();
          final b3 = await student();
          final posted = await postAuction(endpoints, session, s);
          final second = await postAuction(endpoints, session, s);
          final r1 = requestId();
          final r3 = requestId();

          final first = await bid(
            endpoints,
            b1,
            posted.auctionId,
            1000,
            request: r1,
          );
          expect(first.outcome.code, OutcomeCode.success);
          expect(
            (await bid(endpoints, b2, posted.auctionId, 1100)).outcome.code,
            OutcomeCode.success,
          );
          final pointsBefore = (await pointsOf(b1)).single.score;

          final replay = await bid(
            endpoints,
            b1,
            posted.auctionId,
            1000,
            request: r1,
          );
          expect(replay.outcome.code, OutcomeCode.success);
          expect(replay.bidId, isNotNull);
          expect(replay.bidId, first.bidId);
          // The decision is the first one; the auction is as it stands now.
          expect(replay.auction!.iAmLeading, isFalse);
          expect(replay.auction!.currentBidCents, 1100);
          expect(await bidsOf(posted.auctionId), hasLength(2));
          expect((await pointsOf(b1)).single.score, pointsBefore);
          expect(
            await noticesOf(
              b2,
              posted.auctionId,
              kind: NotificationKind.outbid,
            ),
            isEmpty,
          );

          final low = await bid(
            endpoints,
            b3,
            posted.auctionId,
            1000,
            request: r3,
          );
          expect(low.outcome.code, OutcomeCode.price_changed);
          final lowAgain = await bid(
            endpoints,
            b3,
            posted.auctionId,
            1000,
            request: r3,
          );
          expect(lowAgain.outcome.code, OutcomeCode.price_changed);
          expect(lowAgain.outcome.reason, bidTooLow);
          expect(lowAgain.auction!.currentBidCents, 1100);
          expect(lowAgain.auction!.minimumNextBidCents, 1200);
          expect(await bidsOf(posted.auctionId), hasLength(2));
          expect(await storedOf(b3, r3), hasLength(1));
          expect(await storedOf(b3), hasLength(1));
          expect(await followsOf(b3, posted.auctionId), isEmpty);
          expect(await pointsOf(b3), isEmpty);

          final otherAmount = await bid(
            endpoints,
            b1,
            posted.auctionId,
            1500,
            request: r1,
          );
          expect(otherAmount.outcome.code, OutcomeCode.invalid_input);
          expect(otherAmount.outcome.field, 'requestId');
          expect(otherAmount.outcome.reason, requestIdUsed);

          final otherAuction = await bid(
            endpoints,
            b1,
            second.auctionId,
            1000,
            request: r1,
          );
          expect(otherAuction.outcome.code, OutcomeCode.invalid_input);
          expect(otherAuction.outcome.field, 'requestId');
          expect(otherAuction.outcome.reason, requestIdUsed);
          expect(await bidsOf(second.auctionId), isEmpty);
          expect(await bidsOf(posted.auctionId), hasLength(2));
          expect(await storedOf(b1), hasLength(1));

          // The price moves on: a kept refusal comes back with the numbers of now, not those it was refused with.
          expect(
            (await bid(endpoints, b1, posted.auctionId, 1200)).outcome.code,
            OutcomeCode.success,
          );
          final lowLater = await bid(
            endpoints,
            b3,
            posted.auctionId,
            1000,
            request: r3,
          );
          expect(lowLater.outcome.code, OutcomeCode.price_changed);
          expect(lowLater.auction!.currentBidCents, 1200);
          expect(lowLater.auction!.minimumNextBidCents, 1300);
          expect(await bidsOf(posted.auctionId), hasLength(3));
          expect(await storedOf(b3), hasLength(1));
        },
      );

      test('A11: when a student of another college bids on or reads an auction '
          'then it does not exist for them, whatever its state', () async {
        final other = await otherCollege(session);
        final o = await makeStudent(sessionBuilder, collegeId: other.id);
        final otherSeller = await makeStudent(
          sessionBuilder,
          collegeId: other.id,
        );
        final browsing = await promote(
          sessionBuilder,
          await student(),
          StudentRole.developer,
        );
        await Student.db.updateById(
          session,
          browsing.id,
          columnValues: (t) => [t.viewingCollegeId(other.id)],
        );
        final s = await student();
        final b1 = await student();
        final posted = await postAuction(endpoints, session, s);
        const missingId = 2000000000;
        expect(await Auction.db.findById(session, missingId), isNull);

        final walled = await bid(endpoints, o, posted.auctionId, 1000);
        expect(walled.outcome.code, OutcomeCode.forbidden);
        expect(walled.outcome.reason, Reasons.notAllowedHere);
        expect(walled.auction, isNull);
        final wall = walled.outcome.toJson();
        final walledRead = await endpoints.auction.getAuction(
          o.calls,
          posted.auctionId,
        );
        expect(walledRead.outcome.toJson(), wall);
        expect(walledRead.auction, isNull);

        // An auction that does not exist reads exactly the same.
        final missing = await bid(endpoints, o, missingId, 1000);
        expect(missing.outcome.toJson(), wall);
        expect(missing.auction, isNull);
        final missingRead = await endpoints.auction.getAuction(
          o.calls,
          missingId,
        );
        expect(missingRead.outcome.toJson(), wall);
        expect(missingRead.auction, isNull);

        // A developer who is browsing another college only looks.
        final looking = await bid(endpoints, browsing, posted.auctionId, 1000);
        expect(looking.outcome.code, OutcomeCode.forbidden);
        expect(looking.auction, isNull);

        // The college is checked before the replay: a request ID O really used, sent to the Lander auction,
        // is answered by the wall and not by "this request ID was already used".
        final own = await postAuction(endpoints, session, otherSeller);
        final ro = requestId();
        final atHome = await bid(
          endpoints,
          o,
          own.auctionId,
          1000,
          request: ro,
        );
        expect(atHome.outcome.code, OutcomeCode.success);
        expect(await storedOf(o, ro), hasLength(1));
        final carried = await bid(
          endpoints,
          o,
          posted.auctionId,
          1000,
          request: ro,
        );
        expect(carried.outcome.toJson(), wall);
        expect(carried.auction, isNull);
        expect(await bidsOf(posted.auctionId), isEmpty);

        // The college is checked before the auction's state: a closed auction with a top bid still tells a
        // student of another college nothing, not even that it has closed or at what price.
        final ended = await postAuction(endpoints, session, s);
        expect(
          (await bid(endpoints, b1, ended.auctionId, 1000)).outcome.code,
          OutcomeCode.success,
        );
        await makeDue(session, ended.auctionId);
        expect(
          await const AuctionService().closeIfDue(session, ended.auctionId),
          isTrue,
        );
        final afterEnd = await bid(endpoints, o, ended.auctionId, 1100);
        expect(afterEnd.outcome.toJson(), wall);
        expect(afterEnd.auction, isNull);
        final lateRead = await endpoints.auction.getAuction(
          o.calls,
          ended.auctionId,
        );
        expect(lateRead.outcome.toJson(), wall);
        expect(lateRead.auction, isNull);
      });

      test('A12: when several refusals fit '
          'then the one given is the first in the fixed order', () async {
        final s = await student();
        final b1 = await student();
        final closed = await postAuction(endpoints, session, s);
        await makeDue(session, closed.auctionId);
        expect(
          await const AuctionService().closeIfDue(session, closed.auctionId),
          isTrue,
        );
        final open = await postAuction(endpoints, session, s);

        // Closed, the seller's own, and too low: "closed" comes first.
        final onClosed = await bid(endpoints, s, closed.auctionId, 100);
        expect(onClosed.outcome.code, OutcomeCode.auction_closed);
        expect(onClosed.outcome.reason, biddingClosed);

        // The seller's own, and too low: "your own listing" comes first.
        final onOwn = await bid(endpoints, s, open.auctionId, 100);
        expect(onOwn.outcome.code, OutcomeCode.forbidden);
        expect(onOwn.outcome.reason, ownAuction);

        // Already leading, and too low: "you already lead" comes first.
        expect(
          (await bid(endpoints, b1, open.auctionId, 1000)).outcome.code,
          OutcomeCode.success,
        );
        final asLeader = await bid(endpoints, b1, open.auctionId, 100);
        expect(asLeader.outcome.code, OutcomeCode.forbidden);
        expect(asLeader.outcome.reason, alreadyLeading);
      });

      test(
        'A13: when a student makes more than ten attempts in a minute '
        'then the next is turned away, and a retry counts as an attempt',
        () async {
          var t = DateTime.now();
          RateLimiter.instance = RateLimiter(clock: () => t);
          final s = await student();
          final b1 = await student();
          final b2 = await student();
          final posted = await postAuction(endpoints, session, s);
          final r = requestId();

          for (var attempt = 0; attempt < 10; attempt++) {
            final low = await bid(endpoints, b1, posted.auctionId, 900);
            expect(low.outcome.code, OutcomeCode.price_changed);
          }
          final eleventh = await bid(
            endpoints,
            b1,
            posted.auctionId,
            1000,
            request: r,
          );
          expect(eleventh.outcome.code, OutcomeCode.temporary_failure);
          expect(eleventh.outcome.reason, Reasons.tooManyRequests);
          expect(eleventh.auction, isNull);
          expect(await storedOf(b1, r), isEmpty);
          expect(await bidsOf(posted.auctionId), isEmpty);

          t = t.add(const Duration(seconds: 61));
          final later = await bid(
            endpoints,
            b1,
            posted.auctionId,
            1000,
            request: r,
          );
          expect(later.outcome.code, OutcomeCode.success);

          // A retry counts as an attempt, even though its answer is already kept.
          final second = await postAuction(endpoints, session, s);
          final a = requestId();
          final first = await bid(
            endpoints,
            b2,
            second.auctionId,
            1000,
            request: a,
          );
          expect(first.outcome.code, OutcomeCode.success);
          for (var attempt = 0; attempt < 9; attempt++) {
            await bid(endpoints, b2, second.auctionId, 900);
          }
          final retry = await bid(
            endpoints,
            b2,
            second.auctionId,
            1000,
            request: a,
          );
          expect(retry.outcome.code, OutcomeCode.temporary_failure);
          expect(retry.outcome.reason, Reasons.tooManyRequests);
          expect(await bidsOf(second.auctionId), hasLength(1));

          t = t.add(const Duration(seconds: 61));
          final replay = await bid(
            endpoints,
            b2,
            second.auctionId,
            1000,
            request: a,
          );
          expect(replay.outcome.code, OutcomeCode.success);
          expect(replay.bidId, isNotNull);
          expect(replay.bidId, first.bidId);
          expect(await bidsOf(second.auctionId), hasLength(1));
        },
      );

      test('A14: when an auction is posted '
          'then its prices are whole dollars within the limits and it runs '
          'one hour to one week', () async {
        final s = await student();
        Future<CreateListingResult> post(
          ListingDraft draft, {
          String? request,
        }) => endpoints.listings.createListing(
          s.calls,
          draft,
          request ?? requestId(),
        );
        Future<void> refused(
          ListingDraft draft,
          String field,
          String reason,
        ) async {
          final answer = await post(draft);
          expect(answer.outcome.code, OutcomeCode.invalid_input);
          expect(answer.outcome.field, field);
          expect(answer.outcome.reason, reason);
          expect(answer.listingId, isNull);
        }

        DateTime from(Duration ahead) => AuctionClock.now().add(ahead);

        for (final starting in [1050, 10000100]) {
          await refused(
            auctionDraft(startingPriceCents: starting),
            'startingPriceCents',
            startingPriceRule,
          );
        }
        for (final step in [150, 100100]) {
          await refused(
            auctionDraft(minIncrementCents: step),
            'minIncrementCents',
            incrementRule,
          );
        }
        for (final ahead in const [Duration(minutes: 30), Duration(days: 8)]) {
          await refused(
            auctionDraft(endsAt: from(ahead)),
            'auctionEndsAt',
            endTimeRule,
          );
        }
        // Nothing refused was saved.
        expect(
          await Listing.db.count(
            session,
            where: (t) => t.sellerId.equals(s.id),
          ),
          0,
        );

        // Within the five minutes either side that a phone's clock may be off.
        final shortDraft = auctionDraft(
          endsAt: from(const Duration(minutes: 56)),
        );
        final request = requestId();
        final short = await post(shortDraft, request: request);
        expect(short.outcome.code, OutcomeCode.success);
        final long = await post(
          auctionDraft(endsAt: from(const Duration(days: 7, minutes: 4))),
        );
        expect(long.outcome.code, OutcomeCode.success);

        for (final id in [short.listingId!, long.listingId!]) {
          final stored = (await Auction.db.findFirstRow(
            session,
            where: (t) => t.listingId.equals(id),
          ))!;
          expect(stored.endsAt.millisecond, 0);
          expect(stored.endsAt.microsecond, 0);
        }

        // The draft's end is by now in the past; the retry still gets the first answer.
        useMarketClock(
          DateTime.now().toUtc().add(const Duration(hours: 2)),
        );
        final again = await post(shortDraft, request: request);
        expect(again.outcome.code, OutcomeCode.success);
        expect(again.listingId, short.listingId);
      });

      test('A15: when a seller edits an auction '
          'then a new deadline is judged, an unchanged one is not, and the '
          'rules are fixed after the first bid', () async {
        final s = await student();
        final b1 = await student();
        Future<ListingResult> edit(int listingId, ListingDraft draft) =>
            endpoints.listings.updateMyListing(s.calls, listingId, draft);

        // Without bids: a new deadline must be inside the window.
        final posted = await postAuction(endpoints, session, s);
        final t = (await rowOf(posted.auctionId)).endsAt;
        final tooSoon = await edit(
          posted.listingId,
          auctionDraft(
            endsAt: AuctionClock.now().add(const Duration(minutes: 30)),
          ),
        );
        expect(tooSoon.outcome.code, OutcomeCode.invalid_input);
        expect(tooSoon.outcome.field, 'auctionEndsAt');
        expect(tooSoon.outcome.reason, endTimeRule);
        expect((await rowOf(posted.auctionId)).endsAt, t);

        // Half an hour before the end, a title change that keeps the deadline.
        useMarketClock(t.subtract(const Duration(minutes: 30)));
        final retitled = await edit(
          posted.listingId,
          auctionDraft(title: 'Brass desk lamp', endsAt: t),
        );
        expect(retitled.outcome.code, OutcomeCode.success);
        expect(retitled.listing!.title, 'Brass desk lamp');
        expect(retitled.now, isNotNull);
        expect((await rowOf(posted.auctionId)).endsAt, t);
        restoreMarketClock();

        // With one bid.
        final bidOn = await postAuction(endpoints, session, s);
        final ends = (await rowOf(bidOn.auctionId)).endsAt;
        final first = await bid(endpoints, b1, bidOn.auctionId, 1000);
        expect(first.outcome.code, OutcomeCode.success);

        final described = await edit(
          bidOn.listingId,
          auctionDraft(
            endsAt: ends.add(const Duration(milliseconds: 400)),
          ).copyWith(description: 'Works fine. The bulb is new.'),
        );
        expect(described.outcome.code, OutcomeCode.success);
        expect(described.listing!.description, 'Works fine. The bulb is new.');

        for (final draft in [
          auctionDraft(endsAt: ends.add(const Duration(seconds: 1))),
          auctionDraft(endsAt: ends, minIncrementCents: 200),
        ]) {
          final answer = await edit(bidOn.listingId, draft);
          expect(answer.outcome.code, OutcomeCode.forbidden);
        }
        final row = await rowOf(bidOn.auctionId);
        expect(row.endsAt, ends);
        expect(row.minIncrementCents, 100);

        // A listing whose sale was already recorded is not turned into an auction.
        final fixed = (await endpoints.listings.createListing(
          s.calls,
          fixedDraft(),
          requestId(),
        )).listingId!;
        await Listing.db.updateWhere(
          session,
          columnValues: (t) => [t.saleOutcome(ListingSaleOutcome.did_not_sell)],
          where: (t) => t.id.equals(fixed),
        );
        final turned = await edit(fixed, auctionDraft());
        expect(turned.outcome.code, OutcomeCode.forbidden);
        expect(turned.outcome.reason, saleAlreadyRecorded);
        expect(
          (await Listing.db.findById(session, fixed))!.saleFormat,
          SaleFormat.fixed,
        );
        expect(
          await Auction.db.count(
            session,
            where: (t) => t.listingId.equals(fixed),
          ),
          0,
        );
      });

      test('A16: when an auction has ended '
          'then its seller can no longer change the listing', () async {
        final s = await student();
        final b1 = await student();
        for (final withBid in [true, false]) {
          final posted = await postAuction(endpoints, session, s);
          if (withBid) {
            final answer = await bid(endpoints, b1, posted.auctionId, 1000);
            expect(answer.outcome.code, OutcomeCode.success);
          }
          await makeDue(session, posted.auctionId);
          expect(
            await const AuctionService().closeIfDue(session, posted.auctionId),
            isTrue,
          );
          final auction = await rowOf(posted.auctionId);
          final listing = (await Listing.db.findById(
            session,
            posted.listingId,
          ))!;

          final answer = await endpoints.listings.updateMyListing(
            s.calls,
            posted.listingId,
            auctionDraft(
              endsAt: auction.endsAt,
            ).copyWith(description: 'The shade is cracked.'),
          );

          expect(answer.outcome.code, OutcomeCode.forbidden);
          expect(answer.outcome.reason, auctionEndedNoEdit);
          expect(
            (await rowOf(posted.auctionId)).toJson(),
            auction.toJson(),
          );
          expect(
            (await Listing.db.findById(session, posted.listingId))!.toJson(),
            listing.toJson(),
          );
        }
      });

      test('A17: when the seller, a bidder and a stranger read an auction '
          'then each gets their own view of it', () async {
        final s = await student();
        final b1 = await student();
        final stranger = await student();
        final posted = await postAuction(endpoints, session, s);

        final mine = await endpoints.auction.getAuction(
          s.calls,
          posted.auctionId,
        );
        expect(mine.outcome.code, OutcomeCode.success);
        expect(mine.auction!.isMine, isTrue);
        expect(mine.auction!.iBid, isFalse);
        expect(mine.auction!.winnerUsername, isNull);
        expect(mine.auction!.conversationId, isNull);
        expect(
          mine.now.difference(AuctionClock.now()).abs(),
          lessThan(const Duration(seconds: 2)),
        );

        expect(
          (await bid(endpoints, b1, posted.auctionId, 1000)).outcome.code,
          OutcomeCode.success,
        );
        final bidder = await endpoints.auction.getAuction(
          b1.calls,
          posted.auctionId,
        );
        expect(bidder.outcome.code, OutcomeCode.success);
        expect(bidder.auction!.iBid, isTrue);

        final never = await endpoints.auction.getAuction(
          stranger.calls,
          posted.auctionId,
        );
        expect(never.outcome.code, OutcomeCode.success);
        expect(never.auction!.iBid, isFalse);
        expect(never.auction!.iAmLeading, isFalse);
        expect(
          never.now.difference(AuctionClock.now()).abs(),
          lessThan(const Duration(seconds: 2)),
        );

        // An auction its seller took down is the seller's alone to read.
        final gone = await postAuction(endpoints, session, s);
        final unlisted = await endpoints.listings.delistMyListing(
          s.calls,
          gone.listingId,
        );
        expect(unlisted.outcome.code, OutcomeCode.success);
        final hidden = await endpoints.auction.getAuction(
          stranger.calls,
          gone.auctionId,
        );
        expect(hidden.outcome.code, OutcomeCode.forbidden);
        expect(hidden.outcome.reason, Reasons.notAllowedHere);
        expect(hidden.auction, isNull);
        final sellers = await endpoints.auction.getAuction(
          s.calls,
          gone.auctionId,
        );
        expect(sellers.outcome.code, OutcomeCode.success);
        expect(sellers.auction!.status, AuctionStatus.canceled);
      });

      test('A18: when auctions have ended or were canceled '
          'then search leaves them out, and the seller and a bookmark still '
          'show them as they stand', () async {
        final s = await student();
        final b1 = await student();
        // A word no other title of this file has: a search without one would return every live listing of it.
        const word = 'Zyxwvut';
        final live = await postAuction(
          endpoints,
          session,
          s,
          title: '$word lamp',
        );
        final due = await postAuction(
          endpoints,
          session,
          s,
          title: '$word chair',
        );
        final canceled = await postAuction(
          endpoints,
          session,
          s,
          title: '$word desk',
        );
        final first = await bid(endpoints, b1, live.auctionId, 1000);
        expect(first.outcome.code, OutcomeCode.success);
        final kept = await endpoints.bookmarks.setBookmark(
          b1.calls,
          BookmarkTargetKind.listing,
          due.listingId,
          true,
        );
        expect(kept.outcome.code, OutcomeCode.success);
        await makeDue(session, due.auctionId);
        final unlisted = await endpoints.listings.delistMyListing(
          s.calls,
          canceled.listingId,
        );
        expect(unlisted.outcome.code, OutcomeCode.success);

        final found = await endpoints.listings.searchListings(
          b1.calls,
          query: word,
          sort: ListingSort.newest,
          pageSize: 20,
        );
        expect(found.outcome.code, OutcomeCode.success);
        expect([for (final card in found.items) card.id], [live.listingId]);
        expect(found.items.single.bidCount, 1);
        expect(found.items.single.auctionStatus, AuctionStatus.open);
        expect(found.now, isNotNull);

        final posts = await endpoints.account.listMyPosts(s.calls);
        final mine = {for (final card in posts.listings) card.id: card};
        expect(
          mine.keys.toSet(),
          {live.listingId, due.listingId, canceled.listingId},
        );
        expect(mine[live.listingId]!.auctionStatus, AuctionStatus.open);
        expect(mine[due.listingId]!.auctionStatus, AuctionStatus.closed);
        expect(mine[canceled.listingId]!.auctionStatus, AuctionStatus.canceled);

        final bookmarks = await endpoints.bookmarks.listMyBookmarks(
          b1.calls,
          BookmarkTargetKind.listing,
          pageSize: 20,
        );
        expect(
          [for (final entry in bookmarks.items) entry.targetId],
          [due.listingId],
        );
        expect(
          bookmarks.items.single.listing!.auctionStatus,
          AuctionStatus.closed,
        );
        // All of that went by the deadline: nothing has closed the due auction yet.
        expect((await rowOf(due.auctionId)).status, AuctionStatus.open);
      });

      test('A19: when an auction has ended '
          'then matching no longer counts it as available', () async {
        final s = await student();
        final live = await postAuction(endpoints, session, s);
        final due = await postAuction(endpoints, session, s);
        await makeDue(session, due.auctionId);

        Future<bool> available(int listingId) async =>
            (await const RequestMatcher().thing(
              session,
              AnswerTargetKind.listing,
              listingId,
            ))!.available;

        expect(await available(live.listingId), isTrue);
        expect(await available(due.listingId), isFalse);
      });

      test('A20: when two students bid on an auction and it closes '
          'then nothing either is sent names the other, and only the seller '
          'learns the winner\'s name', () async {
        final s = await student();
        final b1 = await student();
        final b2 = await student();
        final stranger = await student();
        final posted = await postAuction(endpoints, session, s);

        // A stranger listens from before the first bid, and holds the first event before anything changes.
        final events = <AuctionEvent>[];
        final watching = endpoints.auction
            .watchAuction(stranger.calls, posted.auctionId)
            .listen(events.add);
        addTearDown(watching.cancel);
        await waitUntil(() => events.isNotEmpty);

        final first = await bid(endpoints, b1, posted.auctionId, 1000);
        expect(first.outcome.code, OutcomeCode.success);
        await waitUntil(() => events.length == 2);
        final second = await bid(endpoints, b2, posted.auctionId, 1100);
        expect(second.outcome.code, OutcomeCode.success);
        await waitUntil(() => events.length == 3);

        // Before the close the seller is told no name either.
        final before = await endpoints.auction.getAuction(
          s.calls,
          posted.auctionId,
        );
        expect(before.outcome.code, OutcomeCode.success);
        expect(before.auction!.winnerUsername, isNull);
        expect(jsonEncode(before.toJson()), isNot(contains(b2.row.username)));

        await makeDue(session, posted.auctionId);
        expect(
          await const AuctionService().closeIfDue(session, posted.auctionId),
          isTrue,
        );
        await waitUntil(() => events.length == 4);
        expect(events.last.status, AuctionStatus.closed);

        final after = await endpoints.auction.getAuction(
          s.calls,
          posted.auctionId,
        );
        expect(after.auction!.winnerUsername, b2.row.username);

        /// Everything one bidder is sent about the auction, as the text that goes over the wire: the answer
        /// to their accepted bid, the answer to a bid after the close, the listing's page, the auction, the
        /// bell.
        Future<List<String>> sentTo(TestStudent who, BidOutcome lastBid) async {
          final late = await bid(endpoints, who, posted.auctionId, 5000);
          expect(late.outcome.code, OutcomeCode.auction_closed);
          expect(late.auction, isNotNull);
          final page = await endpoints.listings.getListing(
            who.calls,
            posted.listingId,
          );
          expect(page.outcome.code, OutcomeCode.success);
          expect(page.listing!.auction, isNotNull);
          final read = await endpoints.auction.getAuction(
            who.calls,
            posted.auctionId,
          );
          expect(read.outcome.code, OutcomeCode.success);
          final bell = await endpoints.notifications.listMyNotifications(
            who.calls,
            pageSize: 30,
          );
          expect(bell.outcome.code, OutcomeCode.success);
          expect(
            bell.items.where((item) => item.auction?.id == posted.auctionId),
            isNotEmpty,
          );
          return [
            jsonEncode(lastBid.toJson()),
            jsonEncode(late.toJson()),
            jsonEncode(page.toJson()),
            jsonEncode(read.toJson()),
            jsonEncode(bell.toJson()),
          ];
        }

        final toB1 = await sentTo(b1, first);
        final toB2 = await sentTo(b2, second);
        final toStranger = [
          for (final event in events) jsonEncode(event.toJson()),
        ];
        expect(toStranger, hasLength(4));

        for (final text in [...toB1, ...toStranger]) {
          expect(text, isNot(contains(b2.row.username)));
        }
        for (final text in [...toB2, ...toStranger]) {
          expect(text, isNot(contains(b1.row.username)));
        }
        for (final text in [...toB1, ...toB2, ...toStranger]) {
          expect(text, isNot(contains('"leaderId"')));
          expect(text, isNot(contains('"winnerId"')));
          expect(text, isNot(contains('"bidderId"')));
        }
      });

      test('A21: when a row breaks a rule of bidding '
          'then the database itself refuses it', () async {
        // The checks are added the first time something needs them, and this test must pass when run alone.
        await SchemaExtras.ensure(session);
        final s = await student();
        final b1 = await student();
        final posted = await postAuction(endpoints, session, s);

        /// Refused by the check whose name starts with [check], and by nothing else.
        Matcher refusedBy(String check) => throwsA(
          isA<DatabaseQueryException>().having(
            (error) => error.constraintName,
            'the constraint that refused',
            startsWith(check),
          ),
        );

        await expectLater(
          Bid.db.insertRow(
            session,
            Bid(
              auctionId: posted.auctionId,
              bidderId: b1.id,
              amountCents: 1000,
              seq: 0,
            ),
          ),
          refusedBy('lcm_ck_bid_seq_positive__'),
        );
        await expectLater(
          Bid.db.insertRow(
            session,
            Bid(
              auctionId: posted.auctionId,
              bidderId: b1.id,
              amountCents: 1050,
              seq: 1,
            ),
          ),
          refusedBy('lcm_ck_bid_amount_whole_dollars__'),
        );
        await expectLater(
          Notification.db.insertRow(
            session,
            Notification(
              recipientId: b1.id,
              actorId: s.id,
              kind: NotificationKind.outbid,
              subjectKind: NotificationSubjectKind.auction,
              subjectId: posted.auctionId,
            ),
          ),
          refusedBy('lcm_ck_notification_auction_kinds_no_actor__'),
        );
        expect(await bidsOf(posted.auctionId), isEmpty);
        expect(await noticesOf(b1, posted.auctionId), isEmpty);
      });

      test('A22: when a bid arrives a millisecond before the stored deadline '
          'then it counts, and at the deadline it does not', () async {
        final s = await student();
        final b1 = await student();
        final b2 = await student();
        final posted = await postAuction(endpoints, session, s);
        // T is the STORED deadline, never one this test worked out itself.
        final t = (await rowOf(posted.auctionId)).endsAt;

        useMarketClock(t.subtract(const Duration(milliseconds: 1)));
        final early = await bid(endpoints, b1, posted.auctionId, 1000);
        expect(early.outcome.code, OutcomeCode.success);

        useMarketClock(t);
        final atDeadline = await bid(endpoints, b2, posted.auctionId, 1100);
        expect(atDeadline.outcome.code, OutcomeCode.auction_closed);
        expect(atDeadline.outcome.reason, biddingClosed);
        final bids = await bidsOf(posted.auctionId);
        expect(bids, hasLength(1));
        expect(bids.single.bidderId, b1.id);
        expect(await bidsBy(b2), isEmpty);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
