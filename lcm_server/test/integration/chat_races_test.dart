// Chat writes that land at the same moment (export F, spec 4.1). A chat's row belongs to two students, and a
// participant's row holds three things that change apart from each other: the read position, the pin and the
// hidden mark. Each test holds the one row that decides who goes first, lets the calls queue at it, and lets go.
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart'
    hide Message, Notification;
import 'package:lcm_server/src/generated/protocol.dart' as rows;
import 'package:lcm_server/src/messaging/messaging_service.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given a chat between a buyer and a seller',
    (sessionBuilder, endpoints) {
      const messaging = MessagingService();
      const limit = Timeout(Duration(seconds: 60));
      late Session session;
      late TestStudent seller;
      late TestStudent buyer;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        seller = await makeStudent(sessionBuilder);
        buyer = await makeStudent(sessionBuilder);
      });
      setUp(() {
        resetRateLimits();
        // Every sign-in is a fresh one.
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

      /// A new listing and the buyer's first message about it.
      Future<({int listingId, int chatId, MessageView first})> newChat() async {
        final listingId = (await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(),
          requestId(),
        )).listingId!;
        final started = await endpoints.chat.startConversation(
          buyer.calls,
          ConversationContextKind.listing,
          listingId,
          'Is it still available?',
          requestId(),
        );
        expect(started.outcome.code, OutcomeCode.success);
        return (
          listingId: listingId,
          chatId: started.conversationId!,
          first: started.message!,
        );
      }

      Future<SendMessageResult> say(TestStudent who, int chatId, String text) =>
          endpoints.chat.sendMessage(who.calls, chatId, text, requestId());

      Future<rows.Conversation> chatRow(int chatId) async =>
          (await rows.Conversation.db.findById(session, chatId))!;

      Future<ConversationParticipant> membership(int chatId, TestStudent who) =>
          messaging.participant(session, who.id, chatId);

      /// The one notice [who] has about the chat.
      Future<rows.Notification> alertOf(int chatId, TestStudent who) async =>
          (await rows.Notification.db.find(
            session,
            where: (t) =>
                t.recipientId.equals(who.id) &
                t.subjectKind.equals(NotificationSubjectKind.conversation) &
                t.subjectId.equals(chatId),
          )).single;

      for (final pinFirst in [true, false]) {
        test(
          'FS1: when a pin and a read mark meet and the '
          '${pinFirst ? 'pin' : 'read mark'} goes first then both hold',
          () async {
            final chat = await newChat();
            final mine = await membership(chat.chatId, seller);
            Future<ActionResult> pin() => endpoints.chat.pinConversation(
              seller.calls,
              chat.chatId,
              true,
            );
            Future<ActionResult> read() => endpoints.chat.markConversationRead(
              seller.calls,
              chat.chatId,
              chat.first.id,
            );

            final held = await holdRow(
              session,
              'conversation_participant',
              mine.id!,
            );
            addTearDown(held.release);
            final first = pinFirst ? pin() : read();
            await waitForLockWaiters(session, 1);
            final second = pinFirst ? read() : pin();
            await waitForLockWaiters(session, 2);
            await held.release();
            expect((await first).outcome.code, OutcomeCode.success);
            expect((await second).outcome.code, OutcomeCode.success);

            final after = await membership(chat.chatId, seller);
            expect(after.pinnedAt, isNotNull);
            expect(after.lastReadMessageId, chat.first.id);
          },
          timeout: limit,
        );
      }

      test(
        'FS2: when a pin waits behind a delete-for-me '
        'then the old messages stay hidden and the pin holds',
        () async {
          final chat = await newChat();
          final mine = await membership(chat.chatId, seller);
          final held = await holdRow(
            session,
            'conversation_participant',
            mine.id!,
          );
          addTearDown(held.release);
          final deleting = endpoints.chat.deleteMyConversation(
            seller.calls,
            chat.chatId,
          );
          await waitForLockWaiters(session, 1);
          final pinning = endpoints.chat.pinConversation(
            seller.calls,
            chat.chatId,
            true,
          );
          await waitForLockWaiters(session, 2);
          await held.release();
          expect((await deleting).outcome.code, OutcomeCode.success);
          expect((await pinning).outcome.code, OutcomeCode.success);

          final after = await membership(chat.chatId, seller);
          expect(after.hiddenBeforeMessageId, chat.first.id + 1);
          expect(after.lastReadMessageId, chat.first.id);
          expect(after.pinnedAt, isNotNull);
        },
        timeout: limit,
      );

      test(
        'FS3: when an older read mark waits behind a newer one '
        'then the read position does not move back',
        () async {
          final chat = await newChat();
          final second = (await say(buyer, chat.chatId, 'Hello?')).message!;
          final mine = await membership(chat.chatId, seller);
          final held = await holdRow(
            session,
            'conversation_participant',
            mine.id!,
          );
          addTearDown(held.release);
          final newer = endpoints.chat.markConversationRead(
            seller.calls,
            chat.chatId,
            second.id,
          );
          await waitForLockWaiters(session, 1);
          final older = endpoints.chat.markConversationRead(
            seller.calls,
            chat.chatId,
            chat.first.id,
          );
          await waitForLockWaiters(session, 2);
          await held.release();
          expect((await newer).outcome.code, OutcomeCode.success);
          expect((await older).outcome.code, OutcomeCode.success);

          final after = await membership(chat.chatId, seller);
          expect(after.lastReadMessageId, second.id);
        },
        timeout: limit,
      );

      for (final deletes in [false, true]) {
        test(
          'FS4: when a ${deletes ? 'delete-for-me' : 'read mark'} still waits '
          'for the alert then nothing of it shows, and then all of it does',
          () async {
            final chat = await newChat();
            final alert = await alertOf(chat.chatId, seller);
            final held = await holdRow(session, 'notification', alert.id!);
            addTearDown(held.release);
            final writing = deletes
                ? endpoints.chat.deleteMyConversation(seller.calls, chat.chatId)
                : endpoints.chat.markConversationRead(
                    seller.calls,
                    chat.chatId,
                    chat.first.id,
                  );
            await waitForLockWaiters(session, 1);
            // The chat's half is written by now. It is one transaction with the alert's half, so nobody sees it.
            final between = await membership(chat.chatId, seller);
            expect(between.lastReadMessageId, isNull);
            expect(between.hiddenBeforeMessageId, isNull);

            await held.release();
            expect((await writing).outcome.code, OutcomeCode.success);
            final after = await membership(chat.chatId, seller);
            expect(after.lastReadMessageId, chat.first.id);
            expect(
              after.hiddenBeforeMessageId,
              deletes ? chat.first.id + 1 : isNull,
            );
            expect((await alertOf(chat.chatId, seller)).readAt, isNotNull);
          },
          timeout: limit,
        );
      }

      test(
        'FS5: when two messages land in one chat together '
        'then the chat keeps the time of the later one',
        () async {
          final chat = await newChat();
          // The buyer's message is built and then waits for the buyer's own row, which its foreign key reads. The
          // seller's message, sent after it, used to overtake it there and leave the earlier time on the chat.
          final held = await holdRow(session, 'student', buyer.id);
          addTearDown(held.release);
          final fromBuyer = say(buyer, chat.chatId, 'I can come at six.');
          await waitForLockWaiters(session, 1);
          final fromSeller = say(seller, chat.chatId, 'Six works.');
          await waitForLockWaiters(session, 2);
          await held.release();
          expect((await fromBuyer).outcome.code, OutcomeCode.success);
          expect((await fromSeller).outcome.code, OutcomeCode.success);

          final saved = await rows.Message.db.find(
            session,
            where: (t) => t.conversationId.equals(chat.chatId),
            orderBy: (t) => t.id,
          );
          expect(
            [for (final message in saved) message.body],
            ['Is it still available?', 'I can come at six.', 'Six works.'],
          );
          expect(saved[1].createdAt.isAfter(saved[0].createdAt), isTrue);
          expect(saved[2].createdAt.isAfter(saved[1].createdAt), isTrue);
          expect(
            (await chatRow(chat.chatId)).lastMessageAt,
            saved.last.createdAt,
          );
        },
        timeout: limit,
      );

      for (final again in [false, true]) {
        test(
          'FS6: when a message sent by '
          '${again ? 'startConversation' : 'sendMessage'} waits for the chat '
          'then its time is from after the wait',
          () async {
            final chat = await newChat();
            final held = await holdRow(session, 'conversation', chat.chatId);
            addTearDown(held.release);
            final Future<MessageView?> sending = again
                ? endpoints.chat
                      .startConversation(
                        buyer.calls,
                        ConversationContextKind.listing,
                        chat.listingId,
                        'Still there?',
                        requestId(),
                      )
                      .then((answer) => answer.message)
                : say(
                    buyer,
                    chat.chatId,
                    'Still there?',
                  ).then((answer) => answer.message);
            await waitForLockWaiters(session, 1);
            final letGo = DateTime.now().toUtc();
            await held.release();
            final message = (await sending)!;
            expect(message.createdAt.isBefore(letGo), isFalse);
            expect(
              (await chatRow(chat.chatId)).lastMessageAt,
              message.createdAt,
            );
          },
          timeout: limit,
        );
      }

      test(
        'FS7: when a line LCM writes carries a clock read before a message '
        'then the chat keeps the message\'s time',
        () async {
          final chat = await newChat();
          Future<StatusLine> line(DateTime at) => session.db.transaction((
            tx,
          ) async {
            // As every caller does: the thing's row first.
            await MessagingService
                .contextSources[ConversationContextKind.listing]!
                .lock(session, tx, chat.listingId);
            return messaging.statusLineLocked(
              session,
              tx,
              contextKind: ConversationContextKind.listing,
              contextId: chat.listingId,
              collegeId: seller.row.collegeId,
              ownerId: seller.id,
              otherId: buyer.id,
              causedById: seller.id,
              body: 'LCM noted that something happened here.',
              at: at,
            );
          });

          final readEarly = DateTime.now().toUtc();
          final held = await holdRow(session, 'student', buyer.id);
          addTearDown(held.release);
          final sending = say(buyer, chat.chatId, 'I can come at six.');
          await waitForLockWaiters(session, 1);
          final writing = line(readEarly);
          await waitForLockWaiters(session, 2);
          await held.release();
          final message = (await sending).message!;
          final early = await writing;
          expect(early.conversationId, chat.chatId);
          expect(early.message.createdAt, readEarly);
          expect(message.createdAt.isAfter(readEarly), isTrue);
          expect(
            (await chatRow(chat.chatId)).lastMessageAt,
            message.createdAt,
          );

          // A line with a later clock moves the chat, as before.
          final later = await line(DateTime.now().toUtc());
          expect(
            (await chatRow(chat.chatId)).lastMessageAt,
            later.message.createdAt,
          );
        },
        timeout: limit,
      );

      test(
        'FS8: when a read mark meets the delete of the chat '
        'then the delete goes through and the reader is refused in words',
        () async {
          final developer = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder),
            StudentRole.developer,
          );
          final chat = await newChat();
          await say(seller, chat.chatId, 'Yes, it is.');
          // The delete stops halfway through the chat's notices: past the seller's, at the buyer's.
          final alert = await alertOf(chat.chatId, buyer);
          final held = await holdRow(session, 'notification', alert.id!);
          addTearDown(held.release);
          final deleting = endpoints.admin.deleteListing(
            developer.calls,
            chat.listingId,
            'Calculus textbook',
            reason: 'Not allowed here.',
          );
          await waitForLockWaiters(session, 1);
          final reading = endpoints.chat.markConversationRead(
            seller.calls,
            chat.chatId,
            chat.first.id,
          );
          await waitForLockWaiters(session, 2);
          await held.release();

          final deleted = await deleting;
          expect(
            deleted.outcome.code,
            OutcomeCode.success,
            reason: deleted.outcome.reason,
          );
          expect((await reading).outcome.code, OutcomeCode.forbidden);
          expect(
            await rows.Conversation.db.findById(session, chat.chatId),
            isNull,
          );
        },
        timeout: limit,
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
