// Bidding, the end of an auction: how one is closed and who is told, what each reader sees afterwards, closing on
// a read, the sweep and its timer, the pushes, and the live stream. Only C5 makes two calls meet (two reads of one
// due auction); auction_races_test.dart holds the races.
import 'dart:convert';

import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/listings/auction_closer.dart';
import 'package:lcm_server/src/listings/auction_service.dart';
import 'package:lcm_server/src/listings/auction_words.dart';
import 'package:lcm_server/src/notifications/notifications_service.dart';
import 'package:lcm_server/src/notifications/push_job_queue.dart';
import 'package:lcm_server/src/shared/rule_failure.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

/// A recording queue that also notes, for each job, whether its notification could already be read on another
/// connection when the job was queued. A push queued before the commit would find no row there.
class _PushQueueAfterCommit extends RecordingPushQueue {
  final List<bool> rowWasSaved = [];

  @override
  Future<void> enqueue(Session session, PushJob job) async {
    rowWasSaved.add(
      await Notification.db.findById(session, job.notificationId) != null,
    );
    await super.enqueue(session, job);
  }
}

/// A queue that is down: every job it is handed fails.
class _BrokenPushQueue implements PushJobQueue {
  int asked = 0;

  @override
  Future<void> enqueue(Session session, PushJob job) async {
    asked++;
    throw StateError('The push queue is down.');
  }
}

void main() {
  withServerpod(
    'Given auctions whose deadline has come',
    (sessionBuilder, endpoints) {
      const auctions = AuctionService();
      final usualPushQueue = NotificationsService.pushQueue;
      late Session session;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
      });
      setUp(() {
        resetRateLimits();
        restoreMarketClock();
      });
      tearDown(() => NotificationsService.pushQueue = usualPushQueue);
      tearDownAll(() {
        restoreMarketClock();
        NotificationsService.pushQueue = usualPushQueue;
      });

      Future<TestStudent> student() => makeStudent(sessionBuilder);

      /// The auction's row as it is stored now.
      Future<Auction> rowOf(int auctionId) async =>
          (await Auction.db.findById(session, auctionId))!;

      /// Every notice of one kind about one auction, whoever it went to, oldest first.
      Future<List<Notification>> noticesAbout(
        int auctionId,
        NotificationKind kind,
      ) => Notification.db.find(
        session,
        where: (t) =>
            t.subjectKind.equals(NotificationSubjectKind.auction) &
            t.subjectId.equals(auctionId) &
            t.kind.equals(kind),
        orderBy: (t) => t.id,
      );

      /// How many notices there are about one auction, of every kind.
      Future<int> noticeCount(int auctionId) => Notification.db.count(
        session,
        where: (t) =>
            t.subjectKind.equals(NotificationSubjectKind.auction) &
            t.subjectId.equals(auctionId),
      );

      /// Every notice of one kind the student has, about anything.
      Future<List<Notification>> noticesTo(
        TestStudent who,
        NotificationKind kind,
      ) => Notification.db.find(
        session,
        where: (t) => t.recipientId.equals(who.id) & t.kind.equals(kind),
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

      /// A bid that must be accepted.
      Future<void> accepted(
        TestStudent bidder,
        int auctionId,
        int amountCents,
      ) async {
        final answer = await bid(endpoints, bidder, auctionId, amountCents);
        expect(answer.outcome.code, OutcomeCode.success);
      }

      /// Switches one kind of notice off, and with it every kind of its switch.
      Future<void> switchesPushOff(TestStudent who, NotificationKind kind) =>
          NotificationSetting.db.insertRow(
            session,
            NotificationSetting(
              studentId: who.id,
              kind: kind,
              pushEnabled: false,
            ),
          );

      /// C1's setup: S's auction with B1 at $10, B2 at $11 and B3 at $12, and the clock 90 seconds past its
      /// stored deadline T. Nothing has closed it yet.
      Future<
        ({
          TestStudent s,
          TestStudent b1,
          TestStudent b2,
          TestStudent b3,
          int listingId,
          int auctionId,
          DateTime t,
        })
      >
      threeBidsThenLate() async {
        final s = await student();
        final b1 = await student();
        final b2 = await student();
        final b3 = await student();
        final posted = await postAuction(endpoints, session, s);
        await accepted(b1, posted.auctionId, 1000);
        await accepted(b2, posted.auctionId, 1100);
        await accepted(b3, posted.auctionId, 1200);
        final t = (await rowOf(posted.auctionId)).endsAt;
        useMarketClock(t.add(const Duration(seconds: 90)));
        return (
          s: s,
          b1: b1,
          b2: b2,
          b3: b3,
          listingId: posted.listingId,
          auctionId: posted.auctionId,
          t: t,
        );
      }

      /// What a view says about its reader, for comparing two views of one auction.
      Object? flagsOf(AuctionView view) => (
        view.status,
        view.closedAt,
        view.isMine,
        view.iBid,
        view.iWon,
        view.iAmLeading,
        view.conversationId,
        view.winnerUsername,
      );

      test('C1: when an auction with three bidders is closed 90 seconds late '
          'then the last bidder wins, each one is told once, the chat gets '
          'the "won" line, and the deadline is kept as its end', () async {
        final a = await threeBidsThenLate();

        expect(await auctions.closeIfDue(session, a.auctionId), isTrue);

        final row = await rowOf(a.auctionId);
        expect(row.status, AuctionStatus.closed);
        expect(row.winnerId, a.b3.id);
        // The deadline itself, though the close ran 90 seconds late.
        expect(row.closedAt, a.t);

        // Read by recipient, so a row about another subject would show. None names another student.
        Future<void> toldOnce(TestStudent who, NotificationKind kind) async {
          final rows = await noticesTo(who, kind);
          expect(rows, hasLength(1));
          expect(rows.single.actorId, isNull);
          expect(rows.single.subjectKind, NotificationSubjectKind.auction);
          expect(rows.single.subjectId, a.auctionId);
        }

        await toldOnce(a.b3, NotificationKind.auction_won);
        await toldOnce(a.s, NotificationKind.auction_closed);
        await toldOnce(a.b1, NotificationKind.auction_closed);
        await toldOnce(a.b2, NotificationKind.auction_closed);
        // And nobody else was told: one "won" row and three "ended" rows about this auction.
        expect(
          await noticesAbout(a.auctionId, NotificationKind.auction_won),
          hasLength(1),
        );
        expect(
          await noticesAbout(a.auctionId, NotificationKind.auction_closed),
          hasLength(3),
        );
        expect(await noticesTo(a.b3, NotificationKind.auction_closed), isEmpty);
        expect(await noticesTo(a.s, NotificationKind.auction_won), isEmpty);

        final chats = await chatsAbout(a.listingId);
        expect(chats, hasLength(1));
        expect(await participantsOf(chats.single.id!), {a.s.id, a.b3.id});
        final messages = await messagesIn(chats.single.id!);
        expect(messages, hasLength(1));
        expect(messages.single.kind, MessageKind.status);
        expect(messages.single.senderId, a.b3.id);
        expect(
          messages.single.body,
          wonLine(winner: a.b3.row.username, amountCents: 1200),
        );

        // A second close finds it closed and adds nothing.
        final notices = await noticeCount(a.auctionId);
        expect(await auctions.closeIfDue(session, a.auctionId), isFalse);
        expect(await noticeCount(a.auctionId), notices);
        expect(await chatsAbout(a.listingId), hasLength(1));
        expect(await messagesIn(chats.single.id!), hasLength(1));
        expect((await rowOf(a.auctionId)).toJson(), row.toJson());
      });

      test(
        'C2: when an auction with no bids reaches its deadline '
        'then it closes with no winner and only the seller is told',
        () async {
          final s = await student();
          final posted = await postAuction(endpoints, session, s);
          final t = (await rowOf(posted.auctionId)).endsAt;

          // A millisecond before the deadline nothing is closed.
          useMarketClock(t.subtract(const Duration(milliseconds: 1)));
          expect(await auctions.closeIfDue(session, posted.auctionId), isFalse);
          expect((await rowOf(posted.auctionId)).status, AuctionStatus.open);

          useMarketClock(t);
          expect(await auctions.closeIfDue(session, posted.auctionId), isTrue);

          final row = await rowOf(posted.auctionId);
          expect(row.status, AuctionStatus.closed);
          expect(row.winnerId, isNull);
          expect(row.closedAt, isNotNull);
          expect(row.closedAt, t);

          final ended = await noticesAbout(
            posted.auctionId,
            NotificationKind.auction_closed,
          );
          expect(ended, hasLength(1));
          expect(ended.single.recipientId, s.id);
          expect(ended.single.actorId, isNull);
          expect(await noticeCount(posted.auctionId), 1);
          expect(await chatsAbout(posted.listingId), isEmpty);
        },
      );

      test('C3: when an auction has closed with a winner '
          'then the winner, the seller, a loser and a stranger each see '
          'their own side of it, on its page and in the bell', () async {
        final a = await threeBidsThenLate();
        final stranger = await student();
        expect(await auctions.closeIfDue(session, a.auctionId), isTrue);
        final chat = (await chatsAbout(a.listingId)).single.id!;

        Future<AuctionView> read(TestStudent who) async {
          final answer = await endpoints.auction.getAuction(
            who.calls,
            a.auctionId,
          );
          expect(answer.outcome.code, OutcomeCode.success);
          return answer.auction!;
        }

        /// The reader's bell rows about this auction.
        Future<List<NotificationView>> bellOf(TestStudent who) async {
          final answer = await endpoints.notifications.listMyNotifications(
            who.calls,
            pageSize: 30,
          );
          expect(answer.outcome.code, OutcomeCode.success);
          return [
            for (final item in answer.items)
              if (item.subjectKind == NotificationSubjectKind.auction &&
                  item.subjectId == a.auctionId)
                item,
          ];
        }

        /// Every bell row about the auction carries the view its reader gets from getAuction.
        Future<void> bellMatches(
          TestStudent who,
          AuctionView view,
          Set<NotificationKind> kinds,
        ) async {
          final rows = await bellOf(who);
          expect({for (final row in rows) row.kind}, kinds);
          for (final row in rows) {
            expect(row.auction, isNotNull);
            expect(row.auction!.id, a.auctionId);
            expect(flagsOf(row.auction!), flagsOf(view));
            expect(row.actorId, isNull);
            expect(row.actorUsername, isNull);
          }
        }

        final winners = await read(a.b3);
        expect(winners.status, AuctionStatus.closed);
        expect(winners.closedAt, a.t);
        expect(winners.iWon, isTrue);
        expect(winners.iBid, isTrue);
        expect(winners.isMine, isFalse);
        expect(winners.conversationId, chat);
        expect(winners.winnerUsername, isNull);
        await bellMatches(a.b3, winners, {NotificationKind.auction_won});

        final sellers = await read(a.s);
        expect(sellers.isMine, isTrue);
        expect(sellers.iWon, isFalse);
        expect(sellers.iBid, isFalse);
        expect(sellers.winnerUsername, a.b3.row.username);
        expect(sellers.conversationId, chat);
        await bellMatches(a.s, sellers, {NotificationKind.auction_closed});

        final losers = await read(a.b1);
        expect(losers.iBid, isTrue);
        expect(losers.iWon, isFalse);
        expect(losers.isMine, isFalse);
        expect(losers.conversationId, isNull);
        expect(losers.winnerUsername, isNull);
        await bellMatches(a.b1, losers, {
          NotificationKind.outbid,
          NotificationKind.auction_closed,
        });

        final strangers = await read(stranger);
        expect(strangers.iBid, isFalse);
        expect(strangers.iWon, isFalse);
        expect(strangers.isMine, isFalse);
        expect(strangers.conversationId, isNull);
        expect(strangers.winnerUsername, isNull);
        expect(await bellOf(stranger), isEmpty);
      });

      test(
        'C4: when the winner already wrote to the seller about the listing '
        'then the "won" line goes into that chat and no second one is made',
        () async {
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
          await accepted(w, posted.auctionId, 1000);
          await makeDue(session, posted.auctionId);

          expect(await auctions.closeIfDue(session, posted.auctionId), isTrue);

          final chats = await chatsAbout(posted.listingId);
          expect(chats, hasLength(1));
          expect(chats.single.id, started.conversationId);
          final messages = await messagesIn(chats.single.id!);
          expect(
            [for (final message in messages) message.kind],
            [
              MessageKind.text,
              MessageKind.status,
            ],
          );
          // The status line is the newest message, by its id and by its time.
          final line = messages.last;
          expect(line.body, wonLine(winner: w.row.username, amountCents: 1000));
          expect(line.senderId, w.id);
          expect(line.createdAt.isBefore(messages.first.createdAt), isFalse);
          expect(chats.single.lastMessageAt, line.createdAt);
        },
      );

      test('C5: when a due auction that nothing has closed is read '
          'then the read closes it: two pages at once, the bell, and '
          '"Did it sell?"', () async {
        final s = await student();
        final w = await student();
        final reader = await student();

        Future<({int listingId, int auctionId})> dueWithLeader() async {
          final posted = await postAuction(endpoints, session, s);
          await accepted(w, posted.auctionId, 1000);
          await makeDue(session, posted.auctionId);
          return posted;
        }

        // Two students open the listing's page at the same moment. No sweep has run.
        final first = await dueWithLeader();
        final pages = await Future.wait([
          endpoints.listings.getListing(w.calls, first.listingId),
          endpoints.listings.getListing(reader.calls, first.listingId),
        ]);
        for (final page in pages) {
          expect(page.outcome.code, OutcomeCode.success);
          expect(page.now, isNotNull);
          expect(page.listing!.auction!.status, AuctionStatus.closed);
          expect(page.listing!.auction!.closedAt, isNotNull);
        }
        expect((await rowOf(first.auctionId)).status, AuctionStatus.closed);
        final won = await noticesAbout(
          first.auctionId,
          NotificationKind.auction_won,
        );
        expect(won, hasLength(1));
        expect(won.single.recipientId, w.id);

        // The winner opens the bell: the auction is closed first, so its notice is in this same answer.
        final second = await dueWithLeader();
        final bell = await endpoints.notifications.listMyNotifications(
          w.calls,
          pageSize: 30,
        );
        expect(bell.outcome.code, OutcomeCode.success);
        final wonRows = [
          for (final item in bell.items)
            if (item.kind == NotificationKind.auction_won &&
                item.subjectId == second.auctionId)
              item,
        ];
        expect(wonRows, hasLength(1));
        expect(wonRows.single.auction!.iWon, isTrue);
        expect((await rowOf(second.auctionId)).status, AuctionStatus.closed);

        // The seller opens "Did it sell?": the auction is closed first, so its winner can be named.
        final third = await dueWithLeader();
        final candidates = await endpoints.listings.getMySaleCandidates(
          s.calls,
          third.listingId,
        );
        expect(candidates.outcome.code, OutcomeCode.success);
        expect([for (final c in candidates.candidates) c.studentId], [w.id]);
        expect((await rowOf(third.auctionId)).winnerId, w.id);
      });

      test('C6: when several auctions are due '
          'then the sweep closes the oldest deadlines first, leaves a live '
          'one open, and goes on past one that fails', () async {
        // Whatever an earlier test of this file left due is closed first. The clock is never moved here: a
        // clock moved forward would make every open auction of the file due.
        await auctions.sweep(session, limit: 1000);
        final s = await student();

        Future<List<int>> threeDue() async {
          final ids = [
            for (var made = 0; made < 3; made++)
              (await postAuction(endpoints, session, s)).auctionId,
          ];
          await makeDue(session, ids[0], ago: const Duration(seconds: 3));
          await makeDue(session, ids[1], ago: const Duration(seconds: 2));
          await makeDue(session, ids[2], ago: const Duration(seconds: 1));
          return ids;
        }

        final due = await threeDue();
        final live = (await postAuction(endpoints, session, s)).auctionId;

        expect(await auctions.sweep(session, limit: 2), [due[0], due[1]]);
        expect((await rowOf(due[2])).status, AuctionStatus.open);
        expect(await auctions.sweep(session), [due[2]]);
        for (final id in due) {
          expect((await rowOf(id)).status, AuctionStatus.closed);
        }
        expect((await rowOf(live)).status, AuctionStatus.open);

        // One close that throws does not stop the sweep, and does not reach its caller.
        final more = await threeDue();
        final swept = await auctions.sweep(
          session,
          closeOne: (session, id) async {
            if (id == more[1]) throw StateError('This close fails.');
            return auctions.closeIfDue(session, id);
          },
        );
        expect(swept, [more[0], more[2]]);
        expect((await rowOf(more[0])).status, AuctionStatus.closed);
        expect((await rowOf(more[1])).status, AuctionStatus.open);
        expect((await rowOf(more[2])).status, AuctionStatus.closed);
        // The one that failed is still due, so the next sweep closes it.
        expect(await auctions.sweep(session), [more[1]]);
      });

      test('C7: when an auction closes '
          'then a push is queued once for each student who did not switch it '
          'off, after the commit', () async {
        final queue = _PushQueueAfterCommit();
        NotificationsService.pushQueue = queue;
        final s = await student();
        final quietLoser = await student();
        final loser = await student();
        final w = await student();
        final posted = await postAuction(endpoints, session, s);
        // Export F: a switch nobody touched counts as on, for push too, so it is the quiet loser who has to say so.
        await switchesPushOff(quietLoser, NotificationKind.auction_closed);
        await accepted(quietLoser, posted.auctionId, 1000);
        await accepted(loser, posted.auctionId, 1100);
        await accepted(w, posted.auctionId, 1200);
        // One switch covers all four auction kinds: of the two students who were outbid, only the loser is pushed.
        expect(queue.jobs.map((job) => job.recipientId), [loser.id]);
        queue.jobs.clear();
        queue.rowWasSaved.clear();
        await makeDue(session, posted.auctionId);

        expect(await auctions.closeIfDue(session, posted.auctionId), isTrue);

        final won = (await noticesTo(w, NotificationKind.auction_won)).single;
        final toSeller = (await noticesTo(
          s,
          NotificationKind.auction_closed,
        )).single;
        final toLoser = (await noticesTo(
          loser,
          NotificationKind.auction_closed,
        )).single;
        expect(queue.jobs, hasLength(3));
        expect(
          {for (final job in queue.jobs) (job.notificationId, job.recipientId)},
          {(won.id, w.id), (toSeller.id, s.id), (toLoser.id, loser.id)},
        );
        // Each notification was saved for everyone to read before its push was queued.
        expect(queue.rowWasSaved, [true, true, true]);
        // The loser who switched it off has the notice in the bell all the same.
        expect(
          await noticesTo(quietLoser, NotificationKind.auction_closed),
          hasLength(1),
        );
      });

      test('C8: when the seller and a bidder watch an auction '
          'then each gets the auction as it stands, then one event for '
          'each saved change and none for a refusal or a replay', () async {
        final s = await student();
        final b1 = await student();
        final b2 = await student();
        final posted = await postAuction(endpoints, session, s);
        await accepted(b1, posted.auctionId, 1000);
        final t = (await rowOf(posted.auctionId)).endsAt;

        final sellerSees = <AuctionEvent>[];
        final bidderSees = <AuctionEvent>[];
        final sellerStream = endpoints.auction
            .watchAuction(s.calls, posted.auctionId)
            .listen(sellerSees.add);
        final bidderStream = endpoints.auction
            .watchAuction(b1.calls, posted.auctionId)
            .listen(bidderSees.add);
        addTearDown(sellerStream.cancel);
        addTearDown(bidderStream.cancel);
        // Both hold their first event before anything changes: a bid saved before a listener's first read
        // would already be in that first event, and the next one would repeat it.
        await waitUntil(() => sellerSees.isNotEmpty && bidderSees.isNotEmpty);

        for (final sees in [sellerSees, bidderSees]) {
          expect(sees, hasLength(1));
          final first = sees.single;
          expect(first.auctionId, posted.auctionId);
          expect(first.listingId, posted.listingId);
          expect(first.status, AuctionStatus.open);
          expect(first.startingPriceCents, 1000);
          expect(first.minIncrementCents, 100);
          expect(first.currentBidCents, 1000);
          expect(first.minimumNextBidCents, 1100);
          expect(first.bidCount, 1);
          expect(first.endsAt, t);
          expect(first.closedAt, isNull);
        }

        // An accepted bid: one more event for each listener, with the new numbers.
        final request = requestId();
        final raised = await bid(
          endpoints,
          b2,
          posted.auctionId,
          1100,
          request: request,
        );
        expect(raised.outcome.code, OutcomeCode.success);
        await waitUntil(
          () => sellerSees.length == 2 && bidderSees.length == 2,
        );
        for (final sees in [sellerSees, bidderSees]) {
          expect(sees.last.status, AuctionStatus.open);
          expect(sees.last.currentBidCents, 1100);
          expect(sees.last.minimumNextBidCents, 1200);
          expect(sees.last.bidCount, 2);
          expect(sees.last.closedAt, isNull);
        }

        // A refused bid and a replay publish nothing.
        final tooLow = await bid(endpoints, b1, posted.auctionId, 1100);
        expect(tooLow.outcome.code, OutcomeCode.price_changed);
        final replay = await bid(
          endpoints,
          b2,
          posted.auctionId,
          1100,
          request: request,
        );
        expect(replay.outcome.code, OutcomeCode.success);
        expect(replay.bidId, raised.bidId);
        await flushEventQueue();
        expect(sellerSees, hasLength(2));
        expect(bidderSees, hasLength(2));

        // The close: one event, closed, with the deadline as its end.
        useMarketClock(t.add(const Duration(seconds: 1)));
        expect(await auctions.closeIfDue(session, posted.auctionId), isTrue);
        await waitUntil(
          () => sellerSees.length == 3 && bidderSees.length == 3,
        );
        for (final sees in [sellerSees, bidderSees]) {
          expect(sees.last.status, AuctionStatus.closed);
          expect(sees.last.closedAt, isNotNull);
          expect(sees.last.closedAt, t);
          expect(sees.last.currentBidCents, 1100);
          expect(sees.last.bidCount, 2);
        }
        // A close that changed nothing publishes nothing.
        expect(await auctions.closeIfDue(session, posted.auctionId), isFalse);
        await flushEventQueue();
        expect(sellerSees, hasLength(3));
        expect(bidderSees, hasLength(3));

        // No event says who: it has the auction's public numbers and nothing else.
        const publicKeys = {
          '__className__',
          'auctionId',
          'listingId',
          'status',
          'startingPriceCents',
          'minIncrementCents',
          'currentBidCents',
          'minimumNextBidCents',
          'bidCount',
          'endsAt',
          'closedAt',
          'now',
        };
        for (final event in [...sellerSees, ...bidderSees]) {
          final json = event.toJson();
          expect(json.keys.toSet().difference(publicKeys), isEmpty);
          final text = jsonEncode(json);
          for (final who in [s, b1, b2]) {
            expect(text, isNot(contains(who.row.username)));
          }
        }
      });

      test("C9: when a student of another college, or anyone with an id "
          "that does not exist, listens then the stream ends as forbidden, "
          "in the same words", () async {
        final s = await student();
        final other = await makeStudent(
          sessionBuilder,
          collegeId: (await otherCollege(session)).id!,
        );
        final posted = await postAuction(endpoints, session, s);

        /// The failure a stream ends with. A stream that gives an event instead fails the test.
        Future<LcmFailure> endOf(Stream<AuctionEvent> stream) async {
          try {
            await stream.first;
          } on LcmFailure catch (failure) {
            return failure;
          }
          fail('The stream gave an event.');
        }

        final anotherCollege = await endOf(
          endpoints.auction.watchAuction(other.calls, posted.auctionId),
        );
        final noSuchAuction = await endOf(
          endpoints.auction.watchAuction(s.calls, posted.auctionId + 1000000),
        );
        expect(anotherCollege.code, OutcomeCode.forbidden);
        expect(noSuchAuction.code, OutcomeCode.forbidden);
        expect(anotherCollege.reason, Reasons.notAllowedHere);
        expect(noSuchAuction.reason, anotherCollege.reason);
      });

      test('C10: when the seller changes or ends an auction without bids '
          'then its watchers are told', () async {
        final s = await student();
        final b1 = await student();

        /// B1 watching the auction, already holding its first event.
        Future<List<AuctionEvent>> watched(int auctionId) async {
          final sees = <AuctionEvent>[];
          final stream = endpoints.auction
              .watchAuction(b1.calls, auctionId)
              .listen(sees.add);
          addTearDown(stream.cancel);
          await waitUntil(() => sees.isNotEmpty);
          expect(sees, hasLength(1));
          return sees;
        }

        final posted = await postAuction(endpoints, session, s);
        final t = (await rowOf(posted.auctionId)).endsAt;
        final sees = await watched(posted.auctionId);

        final repriced = await endpoints.listings.updateMyListing(
          s.calls,
          posted.listingId,
          auctionDraft(startingPriceCents: 2000, endsAt: t),
        );
        expect(repriced.outcome.code, OutcomeCode.success);
        await waitUntil(() => sees.length == 2);
        expect(sees.last.startingPriceCents, 2000);
        expect(sees.last.minimumNextBidCents, 2000);
        expect(sees.last.bidCount, 0);
        expect(sees.last.status, AuctionStatus.open);

        final fixed = await endpoints.listings.updateMyListing(
          s.calls,
          posted.listingId,
          fixedDraft(),
        );
        expect(fixed.outcome.code, OutcomeCode.success);
        await waitUntil(() => sees.length == 3);
        expect(sees.last.auctionId, posted.auctionId);
        expect(sees.last.listingId, posted.listingId);
        expect(sees.last.startingPriceCents, 2000);
        expect(sees.last.status, AuctionStatus.canceled);

        final second = await postAuction(endpoints, session, s);
        final seesSecond = await watched(second.auctionId);
        final unlisted = await endpoints.listings.delistMyListing(
          s.calls,
          second.listingId,
        );
        expect(unlisted.outcome.code, OutcomeCode.success);
        await waitUntil(() => seesSecond.length == 2);
        expect(seesSecond.last.status, AuctionStatus.canceled);
        expect(seesSecond.last.closedAt, isNotNull);
      });

      group('C11: when a write reaches a due auction that nothing has closed '
          'then the write settles it first:', () {
        /// S's auction, due and still stored open, with a bid by W when [withBid].
        Future<({TestStudent s, TestStudent w, int listingId, int auctionId})>
        dueAuction({
          bool withBid = true,
          Future<void> Function(TestStudent s, TestStudent w, int listingId)?
          beforeTheBid,
        }) async {
          final s = await student();
          final w = await student();
          final posted = await postAuction(endpoints, session, s);
          await beforeTheBid?.call(s, w, posted.listingId);
          if (withBid) await accepted(w, posted.auctionId, 1000);
          await makeDue(session, posted.auctionId);
          expect((await rowOf(posted.auctionId)).status, AuctionStatus.open);
          return (
            s: s,
            w: w,
            listingId: posted.listingId,
            auctionId: posted.auctionId,
          );
        }

        Future<void> closedWith(int auctionId, int? winnerId) async {
          final row = await rowOf(auctionId);
          expect(row.status, AuctionStatus.closed);
          expect(row.winnerId, winnerId);
        }

        test('(a) an edit is refused', () async {
          final a = await dueAuction();
          final answer = await endpoints.listings.updateMyListing(
            a.s.calls,
            a.listingId,
            auctionDraft(
              endsAt: (await rowOf(a.auctionId)).endsAt,
            ).copyWith(description: 'The shade is cracked.'),
          );
          expect(answer.outcome.code, OutcomeCode.forbidden);
          expect(answer.outcome.reason, auctionEndedNoEdit);
          await closedWith(a.auctionId, a.w.id);
        });

        test('(b) an unlist with a winner cancels nothing', () async {
          final a = await dueAuction();
          final answer = await endpoints.listings.delistMyListing(
            a.s.calls,
            a.listingId,
          );
          expect(answer.outcome.code, OutcomeCode.success);
          await closedWith(a.auctionId, a.w.id);
          expect(
            await noticesAbout(a.auctionId, NotificationKind.auction_won),
            hasLength(1),
          );
          expect(
            await noticesAbout(a.auctionId, NotificationKind.auction_canceled),
            isEmpty,
          );
        });

        test('(c) an unlist without a bid cancels nothing', () async {
          final a = await dueAuction(withBid: false);
          final answer = await endpoints.listings.delistMyListing(
            a.s.calls,
            a.listingId,
          );
          expect(answer.outcome.code, OutcomeCode.success);
          await closedWith(a.auctionId, null);
          final ended = await noticesAbout(
            a.auctionId,
            NotificationKind.auction_closed,
          );
          expect([for (final notice in ended) notice.recipientId], [a.s.id]);
          expect(
            await noticesAbout(a.auctionId, NotificationKind.auction_canceled),
            isEmpty,
          );
        });

        test('(d) an unlist may name the winner as the buyer', () async {
          final a = await dueAuction();
          final answer = await endpoints.listings.delistMyListing(
            a.s.calls,
            a.listingId,
            saleOutcome: ListingSaleOutcome.sold_to_student,
            buyerId: a.w.id,
          );
          expect(answer.outcome.code, OutcomeCode.success);
          final listing = (await Listing.db.findById(session, a.listingId))!;
          expect(listing.saleOutcome, ListingSaleOutcome.sold_to_student);
        });

        test('(e) the winner may rate the seller', () async {
          final a = await dueAuction(
            beforeTheBid: (s, w, listingId) async {
              final started = await endpoints.chat.startConversation(
                w.calls,
                ConversationContextKind.listing,
                listingId,
                'Does the lamp come with a bulb?',
                requestId(),
              );
              expect(started.outcome.code, OutcomeCode.success);
              final reply = await endpoints.chat.sendMessage(
                s.calls,
                started.conversationId!,
                'It does.',
                requestId(),
              );
              expect(reply.outcome.code, OutcomeCode.success);
            },
          );
          final answer = await endpoints.ratings.rateListingSeller(
            a.w.calls,
            a.listingId,
            5,
          );
          expect(answer.refusal, isNull);
          expect(answer.outcome.code, OutcomeCode.success);
          expect(answer.rating!.stars, 5);
          // Saved, and not only answered.
          final saved = await Rating.db.find(
            session,
            where: (t) =>
                t.raterId.equals(a.w.id) & t.ratedStudentId.equals(a.s.id),
          );
          expect([for (final row in saved) row.stars], [5]);
        });
      });

      test('C12: when the push queue fails '
          'then an accepted bid is still a success and a close still '
          'closes', () async {
        final queue = _BrokenPushQueue();
        NotificationsService.pushQueue = queue;
        final s = await student();
        final b1 = await student();
        final b2 = await student();
        final posted = await postAuction(endpoints, session, s);
        await accepted(b1, posted.auctionId, 1000);

        final answer = await bid(endpoints, b2, posted.auctionId, 1100);

        expect(answer.outcome.code, OutcomeCode.success);
        // The push was tried, and its failure changed nothing that was saved.
        expect(queue.asked, 1);
        final bids = await Bid.db.find(
          session,
          where: (t) => t.auctionId.equals(posted.auctionId),
          orderBy: (t) => t.seq,
        );
        expect([for (final row in bids) row.bidderId], [b1.id, b2.id]);
        expect(bids.last.id, answer.bidId);
        expect(await noticesTo(b1, NotificationKind.outbid), hasLength(1));

        // The same for a close.
        await makeDue(session, posted.auctionId);
        expect(await auctions.closeIfDue(session, posted.auctionId), isTrue);
        // The winner's push, and the one to the seller and the loser: with no saved row push is on (export F), so
        // nobody had to ask for them.
        expect(queue.asked, 3);
        final row = await rowOf(posted.auctionId);
        expect(row.status, AuctionStatus.closed);
        expect(row.winnerId, b2.id);
        expect(await noticesTo(b2, NotificationKind.auction_won), hasLength(1));
      });

      test('C13: when a student follows an auction and never bids '
          'then they are told it was canceled, never how it ended', () async {
        final d = await promote(
          sessionBuilder,
          await student(),
          StudentRole.developer,
        );
        final s = await student();
        final f = await student();
        final b1 = await student();
        final canceled = await postAuction(endpoints, session, s);
        final ended = await postAuction(endpoints, session, s);
        for (final posted in [canceled, ended]) {
          await AuctionFollow.db.insertRow(
            session,
            AuctionFollow(
              auctionId: posted.auctionId,
              studentId: f.id,
              source: AuctionFollowSource.chosen,
              notify: true,
            ),
          );
          await accepted(b1, posted.auctionId, 1000);
        }

        final answer = await endpoints.admin.cancelAuction(
          d.calls,
          canceled.listingId,
          'The seller asked for it.',
        );
        expect(answer.outcome.code, OutcomeCode.success);
        final told = await noticesTo(f, NotificationKind.auction_canceled);
        expect(
          [for (final notice in told) notice.subjectId],
          [canceled.auctionId],
        );

        await makeDue(session, ended.auctionId);
        expect(await auctions.closeIfDue(session, ended.auctionId), isTrue);
        // The cancel's notice is still the only one they have, about anything.
        final all = await Notification.db.find(
          session,
          where: (t) => t.recipientId.equals(f.id),
        );
        expect([for (final notice in all) notice.id], [told.single.id]);
      });

      test(
        'C14: when the timer runs then it closes a due auction that '
        'nothing read or wrote, again at a later tick, and no more once it '
        'is stopped',
        () async {
          // Whatever an earlier test of this file left due is closed first, as in C6.
          await auctions.sweep(session, limit: 1000);
          addTearDown(AuctionCloser.stop);
          final s = await student();
          final w = await student();

          Future<int> dueWithLeader() async {
            final posted = await postAuction(endpoints, session, s);
            await accepted(w, posted.auctionId, 1000);
            await makeDue(session, posted.auctionId);
            return posted.auctionId;
          }

          Future<bool> closedWithWinner(int auctionId) async {
            final row = await rowOf(auctionId);
            return row.status == AuctionStatus.closed && row.winnerId == w.id;
          }

          void start() => AuctionCloser.start(
            session.serverpod,
            first: const Duration(milliseconds: 50),
            every: const Duration(milliseconds: 100),
          );

          final first = await dueWithLeader();
          start();
          await waitFor(() => closedWithWinner(first));

          // A second start changes nothing: there is still one timer.
          start();

          // A later tick closes the next one: the "one run at a time" flag was cleared and the timer repeats.
          final second = await dueWithLeader();
          await waitFor(() => closedWithWinner(second));
          for (final id in [first, second]) {
            expect(
              await noticesAbout(id, NotificationKind.auction_won),
              hasLength(1),
            );
          }

          AuctionCloser.stop();
          final third = await dueWithLeader();
          await Future<void>.delayed(const Duration(milliseconds: 500));
          expect((await rowOf(third)).status, AuctionStatus.open);
        },
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
