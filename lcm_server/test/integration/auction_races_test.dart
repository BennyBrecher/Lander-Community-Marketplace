// Bidding, two things at once: calls made to meet at one lock, so the test decides who waits. Every test holds a row
// (or a student's asks lock), starts its calls, waits until PostgreSQL shows them waiting, and only then lets go.
// What it asserts is true whichever call PostgreSQL wakes first.
import 'dart:async';

import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/admin/keycloak_admin.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/listings/auction_rules.dart';
import 'package:lcm_server/src/listings/auction_service.dart';
import 'package:lcm_server/src/listings/auction_words.dart';
import 'package:lcm_server/src/settings/settings_registry.dart';
import 'package:lcm_server/src/settings/settings_service.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given calls that reach one auction at the same moment',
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

      Future<TestStudent> developer() async =>
          promote(sessionBuilder, await student(), StudentRole.developer);

      /// [count] new students, made one after another.
      Future<List<TestStudent>> students(int count) async => [
        for (var made = 0; made < count; made++) await student(),
      ];

      /// The auction's row as it is stored now.
      Future<Auction> rowOf(int auctionId) async =>
          (await Auction.db.findById(session, auctionId))!;

      /// The auction's accepted bids, in the order they were accepted.
      Future<List<Bid>> bidsOf(int auctionId) => Bid.db.find(
        session,
        where: (t) => t.auctionId.equals(auctionId),
        orderBy: (t) => t.seq,
      );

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

      /// The answers kept for the student's bids.
      Future<List<IdempotencyRecord>> storedOf(TestStudent who) =>
          IdempotencyRecord.db.find(
            session,
            where: (t) =>
                t.studentId.equals(who.id) & t.operation.equals('placeBid'),
          );

      /// The student's interest rows, in every category.
      Future<List<UserCategoryInterest>> pointsOf(TestStudent who) =>
          UserCategoryInterest.db.find(
            session,
            where: (t) => t.studentId.equals(who.id),
          );

      /// The chats about one listing.
      Future<List<Conversation>> chatsAbout(int listingId) =>
          Conversation.db.find(
            session,
            where: (t) =>
                t.contextKind.equals(ConversationContextKind.listing) &
                t.contextId.equals(listingId),
          );

      /// A chat's messages, in the order they were saved.
      Future<List<Message>> messagesIn(int conversationId) => Message.db.find(
        session,
        where: (t) => t.conversationId.equals(conversationId),
        orderBy: (t) => t.id,
      );

      /// The students in a chat.
      Future<Set<int>> participantsOf(int conversationId) async => {
        for (final row in await ConversationParticipant.db.find(
          session,
          where: (t) => t.conversationId.equals(conversationId),
        ))
          row.studentId,
      };

      /// A bid that must be accepted, made before the calls of a race are started.
      Future<void> accepted(
        TestStudent bidder,
        int auctionId,
        int amountCents,
      ) async {
        final answer = await bid(endpoints, bidder, auctionId, amountCents);
        expect(answer.outcome.code, OutcomeCode.success);
      }

      /// S's auction, won by W four days ago and taken down since. Both wrote in a chat about it, before it ended:
      /// the winner has not answered.
      Future<
        ({
          TestStudent s,
          TestStudent w,
          ({int listingId, int auctionId}) posted,
          int chatId,
        })
      >
      wonAndUnanswered() async {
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
        final chatId = started.conversationId!;
        final reply = await endpoints.chat.sendMessage(
          s.calls,
          chatId,
          'It does.',
          requestId(),
        );
        expect(reply.outcome.code, OutcomeCode.success);
        await accepted(w, posted.auctionId, 1000);
        await makeDue(session, posted.auctionId);
        expect(await auctions.closeIfDue(session, posted.auctionId), isTrue);
        // Four days on, with no word from the winner since.
        final now = DateTime.now().toUtc();
        await Auction.db.updateById(
          session,
          posted.auctionId,
          columnValues: (t) => [
            t.closedAt(now.subtract(const Duration(days: 4))),
          ],
        );
        await Message.db.updateWhere(
          session,
          columnValues: (t) => [
            t.createdAt(now.subtract(const Duration(days: 5))),
          ],
          where: (t) => t.conversationId.equals(chatId),
        );
        final down = await endpoints.listings.delistMyListing(
          s.calls,
          posted.listingId,
        );
        expect(down.outcome.code, OutcomeCode.success);
        return (s: s, w: w, posted: posted, chatId: chatId);
      }

      /// Holds the lock a student's "rate this" asks take (ratings_service.dart, _lockAsksOf) until the returned
      /// function is called. A second call does nothing.
      Future<Future<void> Function()> holdAsksOf(TestStudent who) async {
        final held = Completer<void>();
        final letGo = Completer<void>();
        final done = session.db.transaction<void>((tx) async {
          await session.db.unsafeExecute(
            'SELECT pg_advisory_xact_lock(4117202, '
            '(@student::bigint % 2147483647)::int)',
            parameters: QueryParameters.named({'student': who.id}),
            transaction: tx,
          );
          held.complete();
          await letGo.future;
        });
        unawaited(
          done.catchError((Object error, StackTrace stackTrace) {
            if (!held.isCompleted) held.completeError(error, stackTrace);
          }),
        );
        await held.future;
        return () async {
          if (!letGo.isCompleted) letGo.complete();
          await done;
        };
      }

      test(
        'RC1: when eight students bid the same amount at once '
        'then exactly one is accepted',
        () async {
          final s = await student();
          final bidders = await students(8);
          final posted = await postAuction(endpoints, session, s);

          final held = await holdRow(session, 'auction', posted.auctionId);
          addTearDown(held.release);
          final calls = [
            for (final bidder in bidders)
              bid(endpoints, bidder, posted.auctionId, 1000),
          ];
          await waitForLockWaiters(session, 8);
          await held.release();
          final answers = await Future.wait(calls);

          // Whichever bid PostgreSQL lets in first wins; the other seven then find the price changed.
          final codes = [for (final answer in answers) answer.outcome.code];
          expect(
            codes.where((code) => code == OutcomeCode.success),
            hasLength(1),
          );
          expect(
            codes.where((code) => code == OutcomeCode.price_changed),
            hasLength(7),
          );
          for (final answer in answers) {
            expect(answer.auction!.currentBidCents, 1000);
            expect(answer.auction!.minimumNextBidCents, 1100);
          }

          final bids = await bidsOf(posted.auctionId);
          expect(bids, hasLength(1));
          expect(bids.single.seq, 1);
          final winner = bidders[codes.indexOf(OutcomeCode.success)];
          expect(bids.single.bidderId, winner.id);
          final follows = await AuctionFollow.db.find(
            session,
            where: (t) => t.auctionId.equals(posted.auctionId),
          );
          expect(follows, hasLength(1));
          expect(follows.single.studentId, winner.id);
          expect(
            await noticesAbout(posted.auctionId, NotificationKind.outbid),
            isEmpty,
          );
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC2: when eight students bid rising amounts at once '
        'then the accepted bids are numbered without a gap and the highest leads',
        () async {
          final s = await student();
          final bidders = await students(8);
          final posted = await postAuction(endpoints, session, s);

          final held = await holdRow(session, 'auction', posted.auctionId);
          addTearDown(held.release);
          final calls = [
            for (final (index, bidder) in bidders.indexed)
              bid(endpoints, bidder, posted.auctionId, 1000 + 100 * index),
          ];
          await waitForLockWaiters(session, 8);
          await held.release();
          final answers = await Future.wait(calls);

          // In any order the 1700 bid is accepted: nothing below it can raise the minimum above 1700.
          expect(answers.last.outcome.code, OutcomeCode.success);
          final accepted = [
            for (final answer in answers)
              if (answer.outcome.code == OutcomeCode.success) answer,
          ];
          for (final answer in answers) {
            if (accepted.contains(answer)) continue;
            expect(answer.outcome.code, OutcomeCode.price_changed);
          }
          final k = accepted.length;

          final bids = await bidsOf(posted.auctionId);
          expect(bids, hasLength(k));
          expect(
            [for (final row in bids) row.seq],
            [
              for (var seq = 1; seq <= k; seq++) seq,
            ],
          );
          for (var index = 1; index < k; index++) {
            expect(
              bids[index].amountCents,
              greaterThan(bids[index - 1].amountCents),
            );
          }
          expect(
            {for (final row in bids) row.id},
            {
              for (final answer in accepted) answer.bidId,
            },
          );

          final row = await rowOf(posted.auctionId);
          expect(row.lastBidSeq, k);
          expect(row.leaderId, bidders.last.id);
          expect(row.currentBidCents, 1700);
          expect(
            await noticesAbout(posted.auctionId, NotificationKind.outbid),
            hasLength(k - 1),
          );
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC3: when a bid waits at the row until the deadline has passed '
        'then it is refused as closed and the auction is closed at once',
        () async {
          final s = await student();
          final b1 = await student();
          final posted = await postAuction(endpoints, session, s);
          final t = (await rowOf(posted.auctionId)).endsAt;
          useMarketClock(t.subtract(const Duration(minutes: 1)));

          final held = await holdRow(session, 'auction', posted.auctionId);
          addTearDown(held.release);
          final call = bid(endpoints, b1, posted.auctionId, 1000);
          await waitForLockWaiters(session, 1);
          // The deadline passes while the bid waits. The stored deadline decides, not the moment it was sent.
          useMarketClock(t.add(const Duration(seconds: 1)));
          await held.release();
          final answer = await call;

          expect(answer.outcome.code, OutcomeCode.auction_closed);
          expect(answer.outcome.reason, biddingClosed);
          expect(await bidsOf(posted.auctionId), isEmpty);
          final row = await rowOf(posted.auctionId);
          expect(row.status, AuctionStatus.closed);
          expect(row.winnerId, isNull);
          // The refusal settled the auction, and the answer carries it as it now stands.
          expect(answer.auction!.status, AuctionStatus.closed);
          expect(answer.auction!.closedAt, isNotNull);
          expect(answer.auction!.closedAt, t);
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC4: when a close and a last bid reach a due auction at once '
        'then the bid is refused and the leader of before wins',
        () async {
          final s = await student();
          final b1 = await student();
          final b2 = await student();
          final posted = await postAuction(endpoints, session, s);
          await accepted(b1, posted.auctionId, 1000);
          final t = (await rowOf(posted.auctionId)).endsAt;
          useMarketClock(t.add(const Duration(seconds: 1)));

          final held = await holdRow(session, 'auction', posted.auctionId);
          addTearDown(held.release);
          final closing = auctions.closeIfDue(session, posted.auctionId);
          final late = bid(endpoints, b2, posted.auctionId, 1100);
          await waitForLockWaiters(session, 2);
          await held.release();
          final answer = await late;
          await closing;

          // Whichever of the two PostgreSQL lets in first, the deadline has passed for the bid.
          expect(answer.outcome.code, OutcomeCode.auction_closed);
          expect(answer.outcome.reason, biddingClosed);
          final bids = await bidsOf(posted.auctionId);
          expect(bids, hasLength(1));
          expect(bids.single.bidderId, b1.id);
          final row = await rowOf(posted.auctionId);
          expect(row.status, AuctionStatus.closed);
          expect(row.winnerId, b1.id);
          expect(row.currentBidCents, 1000);
          final won = await noticesAbout(
            posted.auctionId,
            NotificationKind.auction_won,
          );
          expect([for (final notice in won) notice.recipientId], [b1.id]);
          // One "ended" row, the seller's: B2 never had a bid, so B2 is told nothing.
          final ended = await noticesAbout(
            posted.auctionId,
            NotificationKind.auction_closed,
          );
          expect([for (final notice in ended) notice.recipientId], [s.id]);
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC4b: when a bid is accepted while a closer already waits '
        'then the closer names the LAST bidder, not the leader it first read',
        () async {
          final s = await student();
          final b1 = await student();
          final b2 = await student();
          final posted = await postAuction(endpoints, session, s);
          await accepted(b1, posted.auctionId, 1000);
          final t = (await rowOf(posted.auctionId)).endsAt;
          useMarketClock(t.subtract(const Duration(minutes: 1)));

          // B2's own row is held: B2's bid takes the auction's row, reads the clock (before the deadline),
          // passes every check, and then waits at the insert of its bid row, whose foreign key needs B2's row.
          final held = await holdRow(session, 'student', b2.id);
          addTearDown(held.release);
          final lastBid = bid(endpoints, b2, posted.auctionId, 1100);
          await waitForLockWaiters(session, 1);
          // The deadline passes. The closer's plain read sees B1 leading and the auction due; it then waits
          // at the auction's row behind the bid.
          useMarketClock(t.add(const Duration(seconds: 1)));
          final closing = auctions.closeIfDue(session, posted.auctionId);
          await waitForLockWaiters(session, 2);
          await held.release();
          final answer = await lastBid;
          final closed = await closing;

          // The bid's clock was read before the deadline, so it counts.
          expect(answer.outcome.code, OutcomeCode.success);
          expect(closed, isTrue);
          final row = await rowOf(posted.auctionId);
          expect(row.status, AuctionStatus.closed);
          expect(row.winnerId, b2.id);
          expect(row.currentBidCents, 1100);
          final won = await noticesAbout(
            posted.auctionId,
            NotificationKind.auction_won,
          );
          expect([for (final notice in won) notice.recipientId], [b2.id]);
          final ended = await noticesAbout(
            posted.auctionId,
            NotificationKind.auction_closed,
          );
          expect(ended, hasLength(2));
          expect(
            {for (final notice in ended) notice.recipientId},
            {
              s.id,
              b1.id,
            },
          );
          final outbid = await noticesAbout(
            posted.auctionId,
            NotificationKind.outbid,
          );
          expect([for (final notice in outbid) notice.recipientId], [b1.id]);
          final chats = await chatsAbout(posted.listingId);
          expect(chats, hasLength(1));
          expect(await participantsOf(chats.single.id!), {s.id, b2.id});
          final messages = await messagesIn(chats.single.id!);
          expect(messages, hasLength(1));
          expect(messages.single.kind, MessageKind.status);
          expect(
            messages.single.body,
            wonLine(winner: b2.row.username, amountCents: 1100),
          );
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC5: when eight closes reach one due auction at once '
        'then exactly one closes it and everyone is told once',
        () async {
          final s = await student();
          final b1 = await student();
          final b2 = await student();
          final posted = await postAuction(endpoints, session, s);
          await accepted(b1, posted.auctionId, 1000);
          await accepted(b2, posted.auctionId, 1100);
          final t = (await rowOf(posted.auctionId)).endsAt;
          useMarketClock(t.add(const Duration(seconds: 1)));

          final held = await holdRow(session, 'auction', posted.auctionId);
          addTearDown(held.release);
          final calls = [
            for (var started = 0; started < 8; started++)
              auctions.closeIfDue(session, posted.auctionId),
          ];
          await waitForLockWaiters(session, 8);
          await held.release();
          final answers = await Future.wait(calls);

          // Whichever closer PostgreSQL lets in first closes it; the other seven find it closed.
          expect(answers.where((closed) => closed), hasLength(1));
          final row = await rowOf(posted.auctionId);
          expect(row.status, AuctionStatus.closed);
          expect(row.winnerId, b2.id);
          final won = await noticesAbout(
            posted.auctionId,
            NotificationKind.auction_won,
          );
          expect([for (final notice in won) notice.recipientId], [b2.id]);
          final ended = await noticesAbout(
            posted.auctionId,
            NotificationKind.auction_closed,
          );
          expect(ended, hasLength(2));
          expect(
            {for (final notice in ended) notice.recipientId},
            {
              s.id,
              b1.id,
            },
          );
          final chats = await chatsAbout(posted.listingId);
          expect(chats, hasLength(1));
          final messages = await messagesIn(chats.single.id!);
          expect(messages, hasLength(1));
          expect(messages.single.kind, MessageKind.status);
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC6: when a close and the winner\'s first message reach the '
        'listing at once then both land in one chat',
        () async {
          final s = await student();
          final w = await student();
          final posted = await postAuction(endpoints, session, s);
          await accepted(w, posted.auctionId, 1000);
          final t = (await rowOf(posted.auctionId)).endsAt;
          useMarketClock(t.add(const Duration(seconds: 1)));
          expect(await chatsAbout(posted.listingId), isEmpty);

          final held = await holdRow(session, 'listing', posted.listingId);
          addTearDown(held.release);
          final closing = auctions.closeIfDue(session, posted.auctionId);
          final writing = endpoints.chat.startConversation(
            w.calls,
            ConversationContextKind.listing,
            posted.listingId,
            'When can I pick it up?',
            requestId(),
          );
          await waitForLockWaiters(session, 2);
          await held.release();
          final closed = await closing;
          final started = await writing;

          // Whichever of the two takes the listing's row first makes the chat; the other finds it there.
          expect(closed, isTrue);
          expect(started.outcome.code, OutcomeCode.success);
          final chats = await chatsAbout(posted.listingId);
          expect(chats, hasLength(1));
          expect(started.conversationId, chats.single.id);
          final participants = await ConversationParticipant.db.find(
            session,
            where: (t) => t.conversationId.equals(chats.single.id!),
          );
          expect(participants, hasLength(2));
          expect(await participantsOf(chats.single.id!), {s.id, w.id});
          final messages = await messagesIn(chats.single.id!);
          expect(messages, hasLength(2));
          expect(
            {for (final message in messages) message.kind},
            {
              MessageKind.status,
              MessageKind.text,
            },
          );
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC7: when a staff cancel and a close of a due auction meet '
        'then it closes with its winner and is never canceled',
        () async {
          final d = await developer();
          final s = await student();
          final b1 = await student();
          final posted = await postAuction(endpoints, session, s);
          await accepted(b1, posted.auctionId, 1000);
          await makeDue(session, posted.auctionId);

          final held = await holdRow(session, 'auction', posted.auctionId);
          addTearDown(held.release);
          final canceling = endpoints.admin.cancelAuction(
            d.calls,
            posted.listingId,
            'The seller asked for it.',
          );
          final closing = auctions.closeIfDue(session, posted.auctionId);
          await waitForLockWaiters(session, 2);
          await held.release();
          final cancel = await canceling;
          await closing;

          expect(cancel.outcome.code, isNot(OutcomeCode.success));
          final row = await rowOf(posted.auctionId);
          expect(row.status, AuctionStatus.closed);
          expect(row.winnerId, b1.id);
          expect(
            await noticesAbout(
              posted.auctionId,
              NotificationKind.auction_canceled,
            ),
            isEmpty,
          );
          expect(
            await noticesAbout(posted.auctionId, NotificationKind.auction_won),
            hasLength(1),
          );
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC8: when a first bid and the seller\'s unlist meet '
        'then one of them holds and the other is refused',
        () async {
          final s = await student();
          final b1 = await student();
          final posted = await postAuction(endpoints, session, s);

          final held = await holdRow(session, 'auction', posted.auctionId);
          addTearDown(held.release);
          final unlisting = endpoints.listings.delistMyListing(
            s.calls,
            posted.listingId,
          );
          final bidding = bid(endpoints, b1, posted.auctionId, 1000);
          await waitForLockWaiters(session, 2);
          await held.release();
          final unlist = await unlisting;
          final answer = await bidding;

          final row = await rowOf(posted.auctionId);
          final listing = (await Listing.db.findById(
            session,
            posted.listingId,
          ))!;
          // Either may come first, and exactly one of the two holds.
          if (answer.outcome.code == OutcomeCode.success) {
            expect(unlist.outcome.code, OutcomeCode.forbidden);
            expect(unlist.outcome.reason, auctionHasBidsSeller);
            expect(listing.status, ListingStatus.available);
            expect(row.status, AuctionStatus.open);
            expect(await bidsOf(posted.auctionId), hasLength(1));
          } else {
            expect(unlist.outcome.code, OutcomeCode.success);
            expect(answer.outcome.code, OutcomeCode.auction_closed);
            expect(listing.status, ListingStatus.unbrowsable);
            expect(row.status, AuctionStatus.canceled);
            expect(await bidsOf(posted.auctionId), isEmpty);
          }
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC9: when a first bid and the seller\'s new starting price meet '
        'then the bid is judged by the price that holds',
        () async {
          final s = await student();
          final b1 = await student();
          final posted = await postAuction(endpoints, session, s);
          final t = (await rowOf(posted.auctionId)).endsAt;

          final held = await holdRow(session, 'auction', posted.auctionId);
          addTearDown(held.release);
          final editing = endpoints.listings.updateMyListing(
            s.calls,
            posted.listingId,
            auctionDraft(startingPriceCents: 2000, endsAt: t),
          );
          final bidding = bid(endpoints, b1, posted.auctionId, 1000);
          await waitForLockWaiters(session, 2);
          await held.release();
          final edit = await editing;
          final answer = await bidding;

          final row = await rowOf(posted.auctionId);
          // Either may come first, and exactly one of the two holds.
          if (answer.outcome.code == OutcomeCode.success) {
            expect(edit.outcome.code, OutcomeCode.forbidden);
            expect(row.startingPriceCents, 1000);
            expect(await bidsOf(posted.auctionId), hasLength(1));
          } else {
            expect(edit.outcome.code, OutcomeCode.success);
            expect(answer.outcome.code, OutcomeCode.price_changed);
            expect(answer.auction!.minimumNextBidCents, 2000);
            expect(row.startingPriceCents, 2000);
            expect(await bidsOf(posted.auctionId), isEmpty);
          }
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC10: when a bid and a staff cancel meet '
        'then every student with a bid is told, and no bid follows the cancel',
        () async {
          final d = await developer();
          final s = await student();
          final b1 = await student();
          final b2 = await student();
          final posted = await postAuction(endpoints, session, s);
          await accepted(b1, posted.auctionId, 1000);

          final held = await holdRow(session, 'auction', posted.auctionId);
          addTearDown(held.release);
          final canceling = endpoints.admin.cancelAuction(
            d.calls,
            posted.listingId,
            'The seller asked for it.',
          );
          final bidding = bid(endpoints, b2, posted.auctionId, 1100);
          await waitForLockWaiters(session, 2);
          await held.release();
          final cancel = await canceling;
          await bidding;

          // Either may come first: a bid saved before the cancel is one more bidder to tell.
          expect(cancel.outcome.code, OutcomeCode.success);
          final row = await rowOf(posted.auctionId);
          expect(row.status, AuctionStatus.canceled);
          final bids = await bidsOf(posted.auctionId);
          final told = await noticesAbout(
            posted.auctionId,
            NotificationKind.auction_canceled,
          );
          expect(
            [for (final notice in told) notice.recipientId],
            unorderedEquals({for (final row in bids) row.bidderId, s.id}),
          );
          for (final saved in bids) {
            expect(saved.createdAt.isAfter(row.closedAt!), isFalse);
          }
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC11: when one request is sent four times at once '
        'then one bid is saved and all four get it back',
        () async {
          final s = await student();
          final b1 = await student();
          final posted = await postAuction(endpoints, session, s);
          final r = requestId();

          final held = await holdRow(session, 'auction', posted.auctionId);
          addTearDown(held.release);
          final calls = [
            for (var copy = 0; copy < 4; copy++)
              bid(endpoints, b1, posted.auctionId, 1000, request: r),
          ];
          await waitForLockWaiters(session, 4);
          await held.release();
          final answers = await Future.wait(calls);

          // Whichever copy goes first saves the bid; the other three wait at the row and are answered by it.
          for (final answer in answers) {
            expect(answer.outcome.code, OutcomeCode.success);
            expect(answer.bidId, isNotNull);
          }
          expect({for (final answer in answers) answer.bidId}, hasLength(1));

          final bids = await bidsOf(posted.auctionId);
          expect(bids, hasLength(1));
          expect(bids.single.id, answers.first.bidId);
          final stored = await storedOf(b1);
          expect(stored, hasLength(1));
          expect(stored.single.requestId, r);
          // The points were added once.
          final points = await pointsOf(b1);
          expect(points, hasLength(1));
          expect(
            points.single.score,
            await const SettingsService().decimal(
              session,
              SettingKeys.bidPoints,
            ),
          );
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC12: when one request ID is sent to two auctions at once '
        'then one bid is saved and the other is refused',
        () async {
          final s = await student();
          final b1 = await student();
          final first = await postAuction(endpoints, session, s);
          final second = await postAuction(endpoints, session, s);
          final r = requestId();

          final heldFirst = await holdRow(session, 'auction', first.auctionId);
          addTearDown(heldFirst.release);
          final heldSecond = await holdRow(
            session,
            'auction',
            second.auctionId,
          );
          addTearDown(heldSecond.release);
          final calls = [
            bid(endpoints, b1, first.auctionId, 1000, request: r),
            bid(endpoints, b1, second.auctionId, 1000, request: r),
          ];
          await waitForLockWaiters(session, 2);
          await Future.wait([heldFirst.release(), heldSecond.release()]);
          final answers = await Future.wait(calls);

          // Either auction may get the bid. The request ID then belongs to that one, and the other is refused.
          final codes = [for (final answer in answers) answer.outcome.code];
          expect(
            codes,
            unorderedEquals([OutcomeCode.success, OutcomeCode.invalid_input]),
          );
          final refused = answers[codes.indexOf(OutcomeCode.invalid_input)];
          expect(refused.outcome.field, 'requestId');
          expect(refused.outcome.reason, requestIdUsed);

          final bids = [
            ...await bidsOf(first.auctionId),
            ...await bidsOf(second.auctionId),
          ];
          expect(bids, hasLength(1));
          expect(
            bids.single.id,
            answers[codes.indexOf(OutcomeCode.success)].bidId,
          );
          expect(await storedOf(b1), hasLength(1));
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC13: when the winner\'s rating and the seller\'s "not sold" meet '
        'then one of them holds and the other is refused',
        () async {
          final (:s, :w, :posted, chatId: _) = await wonAndUnanswered();

          final held = await holdRow(session, 'listing', posted.listingId);
          addTearDown(held.release);
          final rating = endpoints.ratings.rateListingSeller(
            w.calls,
            posted.listingId,
            4,
          );
          final marking = endpoints.listings.setMyListingSale(
            s.calls,
            posted.listingId,
            ListingSaleOutcome.did_not_sell,
          );
          await waitForLockWaiters(session, 2);
          await held.release();
          final rated = await rating;
          final marked = await marking;

          final listing = (await Listing.db.findById(
            session,
            posted.listingId,
          ))!;
          final seller = (await Student.db.findById(session, s.id))!;
          // Either may come first, and exactly one of the two holds.
          if (rated.outcome.code == OutcomeCode.success) {
            expect(seller.ratingCount, 1);
            expect(marked.outcome.code, OutcomeCode.forbidden);
            expect(listing.saleOutcome, isNull);
          } else {
            expect(marked.outcome.code, OutcomeCode.success);
            expect(listing.saleOutcome, ListingSaleOutcome.did_not_sell);
            expect(rated.refusal, RatingRefusal.not_found);
            expect(seller.ratingCount, 0);
            final told = [
              for (final notice in await noticesAbout(
                posted.auctionId,
                NotificationKind.auction_closed,
              ))
                if (notice.recipientId == w.id) notice,
            ];
            expect(told, hasLength(1));
          }
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC20: when the winner writes while the seller\'s "not sold" is being saved '
        'then their message waits until it is saved',
        () async {
          final (:s, :w, :posted, :chatId) = await wonAndUnanswered();

          final release = await holdAsksOf(w);
          addTearDown(release);
          final marking = endpoints.listings.setMyListingSale(
            s.calls,
            posted.listingId,
            ListingSaleOutcome.did_not_sell,
          );
          // The seller's call has found no answer and now waits to end the winner's right to rate.
          await waitForLockWaiters(session, 1);
          final writing = endpoints.chat.sendMessage(
            w.calls,
            chatId,
            'I can come for it tomorrow.',
            requestId(),
          );
          // Saved at once, the message would never wait, and this would run out of time.
          await waitForLockWaiters(session, 2);
          await release();

          expect((await marking).outcome.code, OutcomeCode.success);
          expect((await writing).outcome.code, OutcomeCode.success);
          final listing = await Listing.db.findById(session, posted.listingId);
          expect(listing!.saleOutcome, ListingSaleOutcome.did_not_sell);
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC21: when the seller says "not sold" while the winner\'s message is being '
        'saved then the message counts and the seller is refused',
        () async {
          final (:s, :w, :posted, :chatId) = await wonAndUnanswered();

          // The message's transaction ends with the notice to the seller, whose foreign key waits for this row.
          final held = await holdRow(session, 'student', s.id);
          addTearDown(held.release);
          final writing = endpoints.chat.sendMessage(
            w.calls,
            chatId,
            'I can come for it tomorrow.',
            requestId(),
          );
          await waitForLockWaiters(session, 1);
          final marking = endpoints.listings.setMyListingSale(
            s.calls,
            posted.listingId,
            ListingSaleOutcome.did_not_sell,
          );
          await waitForLockWaiters(session, 2);
          await held.release();

          expect((await writing).outcome.code, OutcomeCode.success);
          final marked = await marking;
          expect(marked.outcome.code, OutcomeCode.forbidden);
          expect(marked.outcome.reason, unsoldWinnerAnswered);
          final listing = await Listing.db.findById(session, posted.listingId);
          expect(listing!.saleOutcome, isNull);
          final told = [
            for (final notice in await noticesAbout(
              posted.auctionId,
              NotificationKind.auction_closed,
            ))
              if (notice.recipientId == w.id) notice,
          ];
          expect(told, isEmpty);
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC14: when a first bid and a delete of the listing meet '
        'then one of them holds and the other is refused',
        () async {
          final d = await developer();
          final s = await student();
          final b1 = await student();
          final posted = await postAuction(endpoints, session, s);

          final held = await holdRow(session, 'auction', posted.auctionId);
          addTearDown(held.release);
          final deleting = endpoints.admin.deleteListing(
            d.calls,
            posted.listingId,
            'Desk lamp',
            reason: 'Not allowed here.',
          );
          final bidding = bid(endpoints, b1, posted.auctionId, 1000);
          await waitForLockWaiters(session, 2);
          await held.release();
          final delete = await deleting;
          final answer = await bidding;

          final listing = await Listing.db.findById(session, posted.listingId);
          // Either may come first, and exactly one of the two holds.
          if (answer.outcome.code == OutcomeCode.success) {
            expect(delete.outcome.code, OutcomeCode.forbidden);
            expect(delete.outcome.reason, openAuctionHasBids);
            expect(listing, isNotNull);
            expect(await bidsOf(posted.auctionId), hasLength(1));
          } else {
            expect(delete.outcome.code, OutcomeCode.success);
            expect(answer.outcome.code, OutcomeCode.forbidden);
            expect(listing, isNull);
            expect(await bidsOf(posted.auctionId), isEmpty);
          }
          final orphans = await session.db.unsafeQuery(
            'SELECT count(*) FROM bid b WHERE NOT EXISTS '
            '(SELECT 1 FROM auction a WHERE a.id = b.auction_id)',
          );
          expect(orphans.first[0], 0);
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC15: when the bidder\'s account is closed while their bid waits '
        'then the bid is refused',
        () async {
          final d = await developer();
          final s = await student();
          final b1 = await student();
          final posted = await postAuction(endpoints, session, s);

          final held = await holdRow(session, 'auction', posted.auctionId);
          addTearDown(held.release);
          final bidding = bid(endpoints, b1, posted.auctionId, 1000);
          await waitForLockWaiters(session, 1);
          final closed = await endpoints.admin.setStudentClosed(
            d.calls,
            b1.id,
            true,
          );
          expect(closed.outcome.code, OutcomeCode.success);
          await held.release();
          final answer = await bidding;

          expect(answer.outcome.code, OutcomeCode.forbidden);
          expect(answer.outcome.reason, 'This account is closed.');
          expect(await bidsOf(posted.auctionId), isEmpty);
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC16: when a bid and the closing of the seller\'s account meet '
        'then the auction is canceled and every bidder is told once',
        () async {
          final d = await developer();
          final s = await student();
          final b1 = await student();
          final b2 = await student();
          final posted = await postAuction(endpoints, session, s);
          await accepted(b1, posted.auctionId, 1000);

          final held = await holdRow(session, 'auction', posted.auctionId);
          addTearDown(held.release);
          final bidding = bid(endpoints, b2, posted.auctionId, 1100);
          await waitForLockWaiters(session, 1);
          final closing = endpoints.admin.setStudentClosed(
            d.calls,
            s.id,
            true,
          );
          await waitForLockWaiters(session, 2);
          await held.release();
          await bidding;
          final closed = await closing;

          // Either the bid or the cancel may come first.
          expect(closed.outcome.code, OutcomeCode.success);
          expect(
            (await rowOf(posted.auctionId)).status,
            AuctionStatus.canceled,
          );
          final told = [
            for (final notice in await noticesAbout(
              posted.auctionId,
              NotificationKind.auction_canceled,
            ))
              notice.recipientId,
          ];
          final bidders = {
            for (final row in await bidsOf(posted.auctionId)) row.bidderId,
          };
          expect(bidders, contains(b1.id));
          for (final bidder in bidders) {
            expect(told.where((id) => id == bidder), hasLength(1));
          }
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC17: when a bid waits at one auction '
        'then a bid on another auction is not held up',
        () async {
          final s = await student();
          final b1 = await student();
          final a = await postAuction(endpoints, session, s);
          final b = await postAuction(endpoints, session, s);

          final held = await holdRow(session, 'auction', a.auctionId);
          addTearDown(held.release);
          var answeredA = false;
          final onA = bid(
            endpoints,
            b1,
            a.auctionId,
            1000,
          ).whenComplete(() => answeredA = true);
          await waitForLockWaiters(session, 1);

          // While A's row is still held: one lock over the whole table would keep this bid waiting too.
          final onB = await bid(
            endpoints,
            b1,
            b.auctionId,
            1000,
          ).timeout(const Duration(seconds: 5));
          expect(onB.outcome.code, OutcomeCode.success);
          expect(answeredA, isFalse);
          expect(await bidsOf(a.auctionId), isEmpty);

          await held.release();
          expect((await onA).outcome.code, OutcomeCode.success);
          expect(await bidsOf(a.auctionId), hasLength(1));
          expect(await bidsOf(b.auctionId), hasLength(1));
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC18: when an unlist waits at the auction until the deadline has '
        'passed then it is refused, and the auction closes, never canceled',
        () async {
          final s = await student();
          final posted = await postAuction(endpoints, session, s);
          final t = (await rowOf(posted.auctionId)).endsAt;
          useMarketClock(t.subtract(const Duration(minutes: 1)));

          final held = await holdRow(session, 'auction', posted.auctionId);
          addTearDown(held.release);
          final unlisting = endpoints.listings.delistMyListing(
            s.calls,
            posted.listingId,
          );
          await waitForLockWaiters(session, 1);
          useMarketClock(t.add(const Duration(seconds: 1)));
          await held.release();
          final unlist = await unlisting;

          expect(unlist.outcome.code, OutcomeCode.temporary_failure);
          expect(unlist.outcome.reason, auctionJustEnded);
          expect((await rowOf(posted.auctionId)).status, AuctionStatus.open);
          expect(
            (await Listing.db.findById(session, posted.listingId))!.status,
            ListingStatus.available,
          );

          expect(await auctions.closeIfDue(session, posted.auctionId), isTrue);
          expect((await rowOf(posted.auctionId)).status, AuctionStatus.closed);
          final ended = await noticesAbout(
            posted.auctionId,
            NotificationKind.auction_closed,
          );
          expect([for (final notice in ended) notice.recipientId], [s.id]);
          expect(
            await noticesAbout(
              posted.auctionId,
              NotificationKind.auction_canceled,
            ),
            isEmpty,
          );
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );

      test(
        'RC19: when a close and an edit that moves the deadline meet '
        'then the auction closes and keeps its deadline',
        () async {
          final s = await student();
          final posted = await postAuction(endpoints, session, s);
          await makeDue(session, posted.auctionId);
          final deadline = (await rowOf(posted.auctionId)).endsAt;

          final held = await holdRow(session, 'listing', posted.listingId);
          addTearDown(held.release);
          final closing = auctions.closeIfDue(session, posted.auctionId);
          final editing = endpoints.listings.updateMyListing(
            s.calls,
            posted.listingId,
            auctionDraft(
              endsAt: AuctionClock.now().add(const Duration(hours: 2)),
            ),
          );
          // The edit settles the due auction before its own transaction, so both wait here as closers.
          await waitForLockWaiters(session, 2);
          await held.release();
          final edit = await editing;
          await closing;

          // Whichever of the two closes it.
          final row = await rowOf(posted.auctionId);
          expect(row.status, AuctionStatus.closed);
          expect(edit.outcome.code, isNot(OutcomeCode.success));
          expect(row.endsAt, deadline);
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
