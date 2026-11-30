// Chat: tracer bullet TB1 and use case UC-1. One conversation per pair and listing, no duplicate on a retry,
// participants only, live delivery after the commit, history and catch-up, read position, pin, delete-for-me.
import 'dart:async';

import 'package:lcm_server/src/generated/protocol.dart'
    hide Message, Notification;
import 'package:lcm_server/src/generated/protocol.dart' as rows;
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given a seller with a listing and two buyers',
    (sessionBuilder, endpoints) {
      late TestStudent seller;
      late TestStudent buyer;
      late TestStudent stranger;
      late Session session;

      setUpAll(() async {
        session = sessionBuilder.build();
        seller = await makeStudent(sessionBuilder);
        buyer = await makeStudent(sessionBuilder);
        stranger = await makeStudent(sessionBuilder);
      });
      setUp(resetRateLimits);

      Future<int> newListing([String title = 'Calculus textbook']) async =>
          (await endpoints.listings.createListing(
            seller.calls,
            fixedDraft(title: title),
            requestId(),
          )).listingId!;

      Future<StartConversationResult> messageSeller(
        TestStudent who,
        int listingId, {
        String text = 'Is this still available?',
        String? id,
      }) => endpoints.chat.startConversation(
        who.calls,
        ConversationContextKind.listing,
        listingId,
        text,
        id ?? requestId(),
      );

      Future<int> conversationsAbout(int listingId) =>
          rows.Conversation.db.count(
            session,
            where: (t) =>
                t.contextKind.equals(ConversationContextKind.listing) &
                t.contextId.equals(listingId),
          );

      test('when a buyer taps Message Seller then one conversation with '
          'both participants, the message and the seller\'s notification '
          'are saved', () async {
        final listingId = await newListing();
        final started = await messageSeller(buyer, listingId);
        expect(started.outcome.code, OutcomeCode.success);
        final conversationId = started.conversationId!;
        expect(started.message!.body, 'Is this still available?');
        expect(started.message!.senderId, buyer.id);

        final participants = await ConversationParticipant.db.find(
          session,
          where: (t) => t.conversationId.equals(conversationId),
        );
        expect(participants.map((p) => p.studentId).toSet(), {
          buyer.id,
          seller.id,
        });

        final alerts = await rows.Notification.db.find(
          session,
          where: (t) =>
              t.subjectKind.equals(NotificationSubjectKind.conversation) &
              t.subjectId.equals(conversationId),
        );
        expect(alerts, hasLength(1));
        expect(alerts.single.recipientId, seller.id);
        expect(alerts.single.actorId, buyer.id);
        expect(alerts.single.kind, NotificationKind.message);

        // Starting a conversation about a listing adds interest in its category (SDD 4.7: +4).
        final interest = await UserCategoryInterest.db.findFirstRow(
          session,
          where: (t) => t.studentId.equals(buyer.id),
        );
        expect(interest!.score, closeTo(4, 0.01));
      });

      test('when the buyer taps Message Seller twice then both messages '
          'join one conversation', () async {
        final listingId = await newListing();
        final first = await messageSeller(buyer, listingId, text: 'First');
        final second = await messageSeller(buyer, listingId, text: 'Second');
        expect(second.conversationId, first.conversationId);
        expect(await conversationsAbout(listingId), 1);
        expect(
          await rows.Message.db.count(
            session,
            where: (t) => t.conversationId.equals(first.conversationId!),
          ),
          2,
        );
      });

      test('when two taps race at the same moment then the row lock still '
          'leaves one conversation holding both messages', () async {
        final listingId = await newListing();
        final answers = await Future.wait([
          messageSeller(buyer, listingId, text: 'Tap one'),
          messageSeller(buyer, listingId, text: 'Tap two'),
        ]);
        expect(
          answers.map((a) => a.outcome.code),
          everyElement(OutcomeCode.success),
        );
        expect(answers[0].conversationId, answers[1].conversationId);
        expect(await conversationsAbout(listingId), 1);
        expect(
          await ConversationParticipant.db.count(
            session,
            where: (t) => t.conversationId.equals(answers[0].conversationId!),
          ),
          2,
        );
      });

      test('when two different buyers message the seller then each gets '
          'their own conversation', () async {
        final listingId = await newListing();
        final a = await messageSeller(buyer, listingId);
        final b = await messageSeller(stranger, listingId);
        expect(a.conversationId, isNot(b.conversationId));
        expect(await conversationsAbout(listingId), 2);
      });

      test('when a request ID is repeated then nothing is saved twice and '
          'the first answer comes back', () async {
        final listingId = await newListing();
        final startId = requestId();
        final first = await messageSeller(buyer, listingId, id: startId);
        final retry = await messageSeller(buyer, listingId, id: startId);
        expect(retry.outcome.code, OutcomeCode.success);
        expect(retry.message!.id, first.message!.id);

        final sendId = requestId();
        final sent = await endpoints.chat.sendMessage(
          buyer.calls,
          first.conversationId!,
          'Can you do \$20?',
          sendId,
        );
        final resent = await endpoints.chat.sendMessage(
          buyer.calls,
          first.conversationId!,
          'Can you do \$20?',
          sendId,
        );
        expect(resent.message!.id, sent.message!.id);

        // Two copies of the same send racing each other.
        final raceId = requestId();
        final raced = await Future.wait([
          endpoints.chat.sendMessage(
            buyer.calls,
            first.conversationId!,
            'Racing',
            raceId,
          ),
          endpoints.chat.sendMessage(
            buyer.calls,
            first.conversationId!,
            'Racing',
            raceId,
          ),
        ]);
        expect(raced[0].message!.id, raced[1].message!.id);

        expect(
          await rows.Message.db.count(
            session,
            where: (t) => t.conversationId.equals(first.conversationId!),
          ),
          3,
        );
        expect(
          await rows.Notification.db.count(
            session,
            where: (t) =>
                t.subjectId.equals(first.conversationId!) &
                t.subjectKind.equals(NotificationSubjectKind.conversation),
          ),
          3,
        );
      });

      test('when the seller messages their own listing, or the listing is '
          'gone or another college\'s, then it is forbidden and nothing '
          'is saved', () async {
        final listingId = await newListing();
        final own = await messageSeller(seller, listingId);
        expect(own.outcome.code, OutcomeCode.forbidden);

        final missing = await messageSeller(buyer, 99999999);
        expect(missing.outcome.code, OutcomeCode.forbidden);

        final sample = await otherCollege(session);
        final outsider = await makeStudent(
          sessionBuilder,
          collegeId: sample.id,
        );
        final foreign = await messageSeller(outsider, listingId);
        expect(foreign.outcome.code, OutcomeCode.forbidden);

        final unlisted = await newListing('Soon unlisted');
        await endpoints.listings.delistMyListing(seller.calls, unlisted);
        final late = await messageSeller(buyer, unlisted);
        expect(late.outcome.code, OutcomeCode.forbidden);

        expect(await conversationsAbout(listingId), 0);
        expect(await conversationsAbout(unlisted), 0);
      });

      test('when a listing is unlisted after a chat began then the two '
          'can keep talking and the chat shows it as unavailable', () async {
        final listingId = await newListing('Sold shtender');
        final started = await messageSeller(buyer, listingId);
        await endpoints.listings.delistMyListing(seller.calls, listingId);

        final reply = await endpoints.chat.sendMessage(
          seller.calls,
          started.conversationId!,
          'Sold to you. Pick up at 5?',
          requestId(),
        );
        expect(reply.outcome.code, OutcomeCode.success);

        final list = await endpoints.chat.listMyConversations(
          buyer.calls,
          pageSize: 30,
        );
        final row = list.items.firstWhere(
          (c) => c.id == started.conversationId,
        );
        expect(row.contextAvailable, isFalse);
        expect(row.contextTitle, 'Sold shtender');
      });

      test('when the text is empty or over 2,000 characters then it is '
          'invalid input and nothing is saved', () async {
        final listingId = await newListing();
        final empty = await messageSeller(buyer, listingId, text: '   ');
        expect(empty.outcome.code, OutcomeCode.invalid_input);
        expect(empty.outcome.field, 'text');
        final long = await messageSeller(buyer, listingId, text: 'x' * 2001);
        expect(long.outcome.code, OutcomeCode.invalid_input);
        expect(await conversationsAbout(listingId), 0);

        final ok = await messageSeller(buyer, listingId, text: 'x' * 2000);
        expect(ok.outcome.code, OutcomeCode.success);
        final tooLong = await endpoints.chat.sendMessage(
          buyer.calls,
          ok.conversationId!,
          'y' * 2001,
          requestId(),
        );
        expect(tooLong.outcome.code, OutcomeCode.invalid_input);
      });

      test('when someone who is not a participant reads, sends, marks, '
          'pins, deletes or watches then every one is refused', () async {
        final listingId = await newListing();
        final started = await messageSeller(buyer, listingId);
        final id = started.conversationId!;

        expect(
          (await endpoints.chat.getMessages(
            stranger.calls,
            id,
            pageSize: 50,
          )).outcome.code,
          OutcomeCode.forbidden,
        );
        expect(
          (await endpoints.chat.sendMessage(
            stranger.calls,
            id,
            'Let me in',
            requestId(),
          )).outcome.code,
          OutcomeCode.forbidden,
        );
        expect(
          (await endpoints.chat.markConversationRead(
            stranger.calls,
            id,
            1,
          )).outcome.code,
          OutcomeCode.forbidden,
        );
        expect(
          (await endpoints.chat.pinConversation(
            stranger.calls,
            id,
            true,
          )).outcome.code,
          OutcomeCode.forbidden,
        );
        expect(
          (await endpoints.chat.deleteMyConversation(
            stranger.calls,
            id,
          )).outcome.code,
          OutcomeCode.forbidden,
        );
        await expectLater(
          endpoints.chat.watchConversation(stranger.calls, id).first,
          throwsA(
            isA<LcmFailure>().having(
              (f) => f.code,
              'code',
              OutcomeCode.forbidden,
            ),
          ),
        );
        expect(
          await rows.Message.db.count(
            session,
            where: (t) => t.conversationId.equals(id),
          ),
          1,
        );
        final strangers = await endpoints.chat.listMyConversations(
          stranger.calls,
          pageSize: 30,
        );
        expect(strangers.items.where((c) => c.id == id), isEmpty);
      });

      test('when both participants watch the conversation then each '
          'committed message reaches both streams, already saved', () async {
        final listingId = await newListing();
        final started = await messageSeller(buyer, listingId);
        final id = started.conversationId!;

        final sellerSees = <MessageView>[];
        final buyerSees = <MessageView>[];
        final sellerStream = endpoints.chat
            .watchConversation(seller.calls, id)
            .listen(sellerSees.add);
        final buyerStream = endpoints.chat
            .watchConversation(buyer.calls, id)
            .listen(buyerSees.add);
        await flushEventQueue();

        final sent = await endpoints.chat.sendMessage(
          buyer.calls,
          id,
          'Can I pick it up tonight?',
          requestId(),
        );
        final reply = await endpoints.chat.sendMessage(
          seller.calls,
          id,
          'Yes, after Maariv.',
          requestId(),
        );
        await flushEventQueue();

        expect(sellerSees.map((m) => m.id), [
          sent.message!.id,
          reply.message!.id,
        ]);
        expect(buyerSees.map((m) => m.id), [
          sent.message!.id,
          reply.message!.id,
        ]);
        expect(sellerSees.first.body, 'Can I pick it up tonight?');
        // An event always announces a saved row.
        expect(
          await rows.Message.db.findById(session, sellerSees.last.id),
          isNotNull,
        );
        await sellerStream.cancel();
        await buyerStream.cancel();
      });

      test('when a seller watches their Chats list then a brand-new '
          'conversation from a buyer arrives live', () async {
        final listingId = await newListing();
        final events = <ConversationEvent>[];
        final sub = endpoints.chat
            .watchMyConversations(seller.calls)
            .listen(events.add);
        final strangerEvents = <ConversationEvent>[];
        final strangerSub = endpoints.chat
            .watchMyConversations(stranger.calls)
            .listen(strangerEvents.add);
        await flushEventQueue();

        final started = await messageSeller(buyer, listingId, text: 'Hello!');
        await flushEventQueue();

        expect(events, hasLength(1));
        expect(events.single.conversationId, started.conversationId);
        expect(events.single.message.body, 'Hello!');
        // Someone who is not in the conversation hears nothing.
        expect(strangerEvents, isEmpty);
        await sub.cancel();
        await strangerSub.cancel();
      });

      test('when a retry replays a request then no second event is '
          'published', () async {
        final listingId = await newListing();
        final started = await messageSeller(buyer, listingId);
        final seen = <MessageView>[];
        final sub = endpoints.chat
            .watchConversation(seller.calls, started.conversationId!)
            .listen(seen.add);
        await flushEventQueue();

        final id = requestId();
        await endpoints.chat.sendMessage(
          buyer.calls,
          started.conversationId!,
          'Once',
          id,
        );
        await endpoints.chat.sendMessage(
          buyer.calls,
          started.conversationId!,
          'Once',
          id,
        );
        await flushEventQueue();
        expect(seen, hasLength(1));
        await sub.cancel();
      });

      test('when a conversation has many messages then history pages '
          'backward oldest-first, and a reconnect fetches only what is '
          'newer than the last ID held', () async {
        final listingId = await newListing();
        final started = await messageSeller(buyer, listingId, text: 'm1');
        final id = started.conversationId!;
        final sentIds = <int>[started.message!.id];
        for (var i = 2; i <= 7; i++) {
          final who = i.isEven ? seller : buyer;
          sentIds.add(
            (await endpoints.chat.sendMessage(
              who.calls,
              id,
              'm$i',
              requestId(),
            )).message!.id,
          );
        }

        final newest = await endpoints.chat.getMessages(
          buyer.calls,
          id,
          pageSize: 3,
        );
        expect(newest.messages.map((m) => m.body), ['m5', 'm6', 'm7']);
        final older = await endpoints.chat.getMessages(
          buyer.calls,
          id,
          cursor: newest.nextCursor,
          pageSize: 3,
        );
        expect(older.messages.map((m) => m.body), ['m2', 'm3', 'm4']);
        final oldest = await endpoints.chat.getMessages(
          buyer.calls,
          id,
          cursor: older.nextCursor,
          pageSize: 3,
        );
        expect(oldest.messages.map((m) => m.body), ['m1']);
        expect(oldest.nextCursor, isNull);

        // The app held everything up to m4, lost its connection, and asks for what it missed.
        final caughtUp = await endpoints.chat.getMessages(
          buyer.calls,
          id,
          afterMessageId: sentIds[3],
          pageSize: 2,
        );
        expect(caughtUp.messages.map((m) => m.body), ['m5', 'm6']);
        final rest = await endpoints.chat.getMessages(
          buyer.calls,
          id,
          cursor: caughtUp.nextCursor,
          pageSize: 2,
        );
        expect(rest.messages.map((m) => m.body), ['m7']);
        expect(rest.nextCursor, isNull);

        final nothingNew = await endpoints.chat.getMessages(
          buyer.calls,
          id,
          afterMessageId: sentIds.last,
          pageSize: 50,
        );
        expect(nothingNew.messages, isEmpty);
      });

      test('when messages arrive then the unread count rises, and marking '
          'the conversation read clears it and its alerts', () async {
        final listingId = await newListing();
        final started = await messageSeller(buyer, listingId, text: 'one');
        final id = started.conversationId!;
        final second = await endpoints.chat.sendMessage(
          buyer.calls,
          id,
          'two',
          requestId(),
        );

        Future<ConversationView> sellerRow() async =>
            (await endpoints.chat.listMyConversations(
              seller.calls,
              pageSize: 30,
            )).items.firstWhere((c) => c.id == id);

        var row = await sellerRow();
        expect(row.unreadCount, 2);
        expect(row.lastMessagePreview, 'two');
        expect(row.lastMessageSenderId, buyer.id);
        expect(row.otherUsername, buyer.row.username);
        expect(row.otherStudentId, buyer.id);
        // The sender's own messages never count as unread for the sender.
        final buyerRow = (await endpoints.chat.listMyConversations(
          buyer.calls,
          pageSize: 30,
        )).items.firstWhere((c) => c.id == id);
        expect(buyerRow.unreadCount, 0);

        final bell = await endpoints.notifications.listMyNotifications(
          seller.calls,
          pageSize: 30,
        );
        final mine = bell.items.where((n) => n.subjectId == id).toList();
        expect(mine, hasLength(2));
        expect(mine.first.actorUsername, buyer.row.username);
        expect(mine.every((n) => n.readAt == null), isTrue);

        final marked = await endpoints.chat.markConversationRead(
          seller.calls,
          id,
          second.message!.id,
        );
        expect(marked.outcome.code, OutcomeCode.success);
        row = await sellerRow();
        expect(row.unreadCount, 0);
        final after = await endpoints.notifications.listMyNotifications(
          seller.calls,
          pageSize: 30,
        );
        expect(
          after.items
              .where((n) => n.subjectId == id)
              .every((n) => n.readAt != null),
          isTrue,
        );

        // A read position never moves backward.
        await endpoints.chat.markConversationRead(
          seller.calls,
          id,
          started.message!.id,
        );
        expect((await sellerRow()).unreadCount, 0);
      });

      test('when a student pins a conversation then it leads their list '
          'only, and unpinning returns it to its place', () async {
        final older = await messageSeller(
          buyer,
          await newListing('Older chat'),
        );
        final newer = await messageSeller(
          buyer,
          await newListing('Newer chat'),
        );

        Future<List<int>> order(TestStudent who) async =>
            (await endpoints.chat.listMyConversations(who.calls, pageSize: 50))
                .items
                .map((c) => c.id)
                .where(
                  (id) =>
                      id == older.conversationId || id == newer.conversationId,
                )
                .toList();

        expect(await order(buyer), [
          newer.conversationId,
          older.conversationId,
        ]);
        await endpoints.chat.pinConversation(
          buyer.calls,
          older.conversationId!,
          true,
        );
        expect(await order(buyer), [
          older.conversationId,
          newer.conversationId,
        ]);
        // The seller's list is their own: unaffected by the buyer's pin.
        expect(await order(seller), [
          newer.conversationId,
          older.conversationId,
        ]);
        await endpoints.chat.pinConversation(
          buyer.calls,
          older.conversationId!,
          false,
        );
        expect(await order(buyer), [
          newer.conversationId,
          older.conversationId,
        ]);
      });

      test('when the Chats list spans several pages then the cursor walks '
          'every conversation once, pinned first', () async {
        final reader = await makeStudent(sessionBuilder);
        final made = <int>[];
        for (var i = 0; i < 5; i++) {
          made.add(
            (await messageSeller(
              reader,
              await newListing('Paged $i'),
            )).conversationId!,
          );
        }
        await endpoints.chat.pinConversation(reader.calls, made[1], true);

        final seen = <int>[];
        String? cursor;
        do {
          final page = await endpoints.chat.listMyConversations(
            reader.calls,
            cursor: cursor,
            pageSize: 2,
          );
          seen.addAll(page.items.map((c) => c.id));
          cursor = page.nextCursor;
        } while (cursor != null);
        expect(seen, [made[1], made[4], made[3], made[2], made[0]]);
      });

      test('when a participant deletes a conversation for themselves then '
          'only they lose it, and a new message brings it back without '
          'the old ones', () async {
        final listingId = await newListing();
        final started = await messageSeller(buyer, listingId, text: 'old one');
        final id = started.conversationId!;

        final deleted = await endpoints.chat.deleteMyConversation(
          buyer.calls,
          id,
        );
        expect(deleted.outcome.code, OutcomeCode.success);

        Future<bool> listed(TestStudent who) async =>
            (await endpoints.chat.listMyConversations(
              who.calls,
              pageSize: 50,
            )).items.any((c) => c.id == id);
        expect(await listed(buyer), isFalse);
        expect(await listed(seller), isTrue);
        final sellerHistory = await endpoints.chat.getMessages(
          seller.calls,
          id,
          pageSize: 50,
        );
        expect(sellerHistory.messages.map((m) => m.body), ['old one']);

        await endpoints.chat.sendMessage(
          seller.calls,
          id,
          'new one',
          requestId(),
        );
        expect(await listed(buyer), isTrue);
        final buyerHistory = await endpoints.chat.getMessages(
          buyer.calls,
          id,
          pageSize: 50,
        );
        expect(buyerHistory.messages.map((m) => m.body), ['new one']);
      });

      test('when a student sends more than 30 messages in a minute then '
          'the next is a temporary failure and is not saved', () async {
        final listingId = await newListing();
        final started = await messageSeller(buyer, listingId, text: '1');
        final id = started.conversationId!;
        for (var i = 2; i <= 30; i++) {
          final sent = await endpoints.chat.sendMessage(
            buyer.calls,
            id,
            '$i',
            requestId(),
          );
          expect(sent.outcome.code, OutcomeCode.success);
        }
        final over = await endpoints.chat.sendMessage(
          buyer.calls,
          id,
          '31',
          requestId(),
        );
        expect(over.outcome.code, OutcomeCode.temporary_failure);
        expect(
          over.outcome.reason,
          'Too many requests; try again in a minute.',
        );
        expect(
          await rows.Message.db.count(
            session,
            where: (t) => t.conversationId.equals(id),
          ),
          30,
        );
        // The seller's allowance is their own.
        final reply = await endpoints.chat.sendMessage(
          seller.calls,
          id,
          'slow down',
          requestId(),
        );
        expect(reply.outcome.code, OutcomeCode.success);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
