// The hourly clean-up's step for chats (MessagingService.sweepDeletedByBoth, export F, spec 3.6): a chat both
// students deleted is deleted for good a day after its newest message, unless one of five holds covers it. A chat
// only one student deleted, a chat a new message brought back and a chat with a participant row that has no hidden
// mark are never deleted. A file of its own, because the step looks at every chat there is.
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/businesses/business_service.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/listings/listings_service.dart';
import 'package:lcm_server/src/meals/meals_service.dart';
import 'package:lcm_server/src/messaging/messaging_service.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'cleanup_support.dart';
import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given chats that both students deleted',
    (sessionBuilder, endpoints) {
      const messaging = MessagingService();
      const listings = ListingsService();
      const business = BusinessService();
      const meals = MealsService();
      const limit = Timeout(Duration(seconds: 60));
      final lines = HousekeeperLines();
      late Session session;
      late ChatTools chats;
      late TestStudent seller;
      late TestStudent buyer;
      late TestStudent third;
      late Category serviceCategory;
      late Category requestCategory;

      setUpAll(() async {
        session = sessionBuilder.build();
        chats = ChatTools(endpoints, session);
        await lander(session);
        seller = await makeStudent(sessionBuilder);
        buyer = await makeStudent(sessionBuilder);
        third = await makeStudent(sessionBuilder);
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
        restoreMarketClock();
        final now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        MealsService.clock = DateTime.now;
        // Whatever an earlier test of this file left ready to go is taken first, so each test counts its own.
        await messaging.sweepDeletedByBoth(session, limit: 1000);
        lines.listen();
      });
      tearDown(lines.stop);
      tearDownAll(() {
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
        MealsService.clock = DateTime.now;
      });

      String tag() => requestId().substring(0, 8);

      // -----------------------------------------------------------------------------------------------------
      // A chat about each kind of thing, and the thing's end
      // -----------------------------------------------------------------------------------------------------

      /// A listing of the seller's and a chat about it in which the buyer and the seller both wrote.
      Future<({int listingId, int chatId})> listingChat() async {
        final listingId = (await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(title: 'Desk ${tag()}'),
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
        await chats.say(seller, started.conversationId!, 'Yes.');
        return (listingId: listingId, chatId: started.conversationId!);
      }

      /// The 30-day delete takes the listing: taken down, its date moved into the past, swept. Its chats stay.
      Future<void> listingGone(int listingId) async {
        final down = await endpoints.listings.delistMyListing(
          seller.calls,
          listingId,
        );
        expect(down.outcome.code, OutcomeCode.success);
        await Listing.db.updateWhere(
          session,
          columnValues: (t) => [
            t.deleteAfter(
              DateTime.now().toUtc().subtract(const Duration(seconds: 1)),
            ),
          ],
          where: (t) => t.id.equals(listingId),
        );
        expect(await listings.sweepUnlisted(session), 1);
        expect(await Listing.db.findById(session, listingId), isNull);
      }

      /// A chat about a listing that is gone: nothing holds it.
      Future<int> orphanChat() async {
        final chat = await listingChat();
        await listingGone(chat.listingId);
        return chat.chatId;
      }

      /// An approved service of the seller's and a chat about it in which both wrote.
      Future<({int serviceId, int chatId})> serviceChat() async {
        final service = await Service.db.insertRow(
          session,
          Service(
            collegeId: seller.row.collegeId,
            ownerId: seller.id,
            categoryId: serviceCategory.id!,
            name: 'Laptop fixes ${tag()}',
            description: 'Screens and batteries.',
            status: ServiceStatus.available,
          ),
        );
        final started = await endpoints.chat.startConversation(
          buyer.calls,
          ConversationContextKind.service,
          service.id!,
          'Can you fix a cracked screen?',
          requestId(),
        );
        expect(started.outcome.code, OutcomeCode.success);
        await chats.say(seller, started.conversationId!, 'Bring it over.');
        return (serviceId: service.id!, chatId: started.conversationId!);
      }

      Future<void> serviceGone(int serviceId) async {
        final down = await endpoints.business.delistMyService(
          seller.calls,
          serviceId,
        );
        expect(down.outcome.code, OutcomeCode.success);
        await Service.db.updateWhere(
          session,
          columnValues: (t) => [
            t.deleteAfter(
              DateTime.now().toUtc().subtract(const Duration(seconds: 1)),
            ),
          ],
          where: (t) => t.id.equals(serviceId),
        );
        expect(await business.sweepUnlisted(session), 1);
      }

      /// An open Looking For post of the buyer's.
      Future<LookingForPost> request() => LookingForPost.db.insertRow(
        session,
        LookingForPost(
          collegeId: buyer.row.collegeId,
          requesterId: buyer.id,
          categoryId: requestCategory.id!,
          title: 'Ride home ${tag()}',
          details: 'Friday afternoon.',
          expiresAt: DateTime.now().toUtc().add(const Duration(days: 20)),
        ),
      );

      /// The seller claims the buyer's post, and the buyer answers: the chat the claim's message opened.
      Future<int> claimChat(int postId) async {
        final claimed = await endpoints.lookingFor.claimRequest(
          seller.calls,
          postId,
          'I am driving that way.',
          requestId(),
        );
        expect(claimed.outcome.code, OutcomeCode.success);
        await chats.say(buyer, claimed.conversationId!, 'Great.');
        return claimed.conversationId!;
      }

      Future<int> claimsOn(int postId) =>
          BountyClaim.db.count(session, where: (t) => t.postId.equals(postId));

      /// A meal the seller gave and the buyer claimed, with the chat LCM opened for it and one message each.
      Future<({int mealId, int chatId})> mealChat() async {
        final meal = await MealOffer.db.insertRow(
          session,
          MealOffer(
            collegeId: seller.row.collegeId,
            giverId: seller.id,
            mealType: MealType.lunch,
            day: '2026-11-20',
            releaseAt: DateTime.now().toUtc().subtract(
              const Duration(days: 31),
            ),
            status: MealOfferState.claimed,
            claimerId: buyer.id,
            claimedAt: DateTime.now().toUtc().subtract(
              const Duration(days: 32),
            ),
          ),
        );
        final chat = await Conversation.db.insertRow(
          session,
          Conversation(
            collegeId: meal.collegeId,
            contextKind: ConversationContextKind.meal,
            contextId: meal.id!,
          ),
        );
        await ConversationParticipant.db.insert(session, [
          ConversationParticipant(
            conversationId: chat.id!,
            studentId: buyer.id,
          ),
          ConversationParticipant(
            conversationId: chat.id!,
            studentId: seller.id,
          ),
        ]);
        await Message.db.insertRow(
          session,
          Message(
            conversationId: chat.id!,
            senderId: buyer.id,
            body: 'Claimed the lunch.',
            kind: MessageKind.status,
          ),
        );
        await MealOffer.db.updateRow(
          session,
          meal.copyWith(conversationId: chat.id),
          columns: (t) => [t.conversationId],
        );
        await chats.say(buyer, chat.id!, 'Thank you!');
        await chats.say(seller, chat.id!, 'Enjoy.');
        return (mealId: meal.id!, chatId: chat.id!);
      }

      /// The sweep, and whether [chatId] is still there after it.
      Future<({int deleted, bool kept})> sweepAnd(int chatId) async {
        final deleted = await messaging.sweepDeletedByBoth(session);
        return (deleted: deleted, kept: await chats.exists(chatId));
      }

      Future<List<ConversationParticipant>> participantsOf(int chatId) =>
          ConversationParticipant.db.find(
            session,
            where: (t) => t.conversationId.equals(chatId),
            orderBy: (t) => t.id,
          );

      // -----------------------------------------------------------------------------------------------------
      // The step by itself
      // -----------------------------------------------------------------------------------------------------

      test('FC30: when both students deleted a chat about a listing that is '
          'gone and its newest message is more than a day old then the sweep '
          'deletes it for good: messages, memberships and notices', () async {
        final chatId = await orphanChat();
        expect(await chats.noticeCount(chatId), greaterThan(0));
        await chats.goneForBoth(chatId, buyer, seller);
        // Nobody sees it, and it is all still there.
        for (final who in [buyer, seller]) {
          final list = await endpoints.chat.listMyConversations(
            who.calls,
            pageSize: 50,
          );
          expect([for (final c in list.items) c.id], isNot(contains(chatId)));
        }
        expect(await chats.messageCount(chatId), 2);

        expect(await messaging.sweepDeletedByBoth(session), 1);
        expect(await chats.exists(chatId), isFalse);
        expect(await chats.messageCount(chatId), 0);
        expect(await participantsOf(chatId), isEmpty);
        expect(await chats.noticeCount(chatId), 0);
        expect(lines.complained, isEmpty);
        // Nothing more to take.
        expect(await messaging.sweepDeletedByBoth(session), 0);
      });

      test('FC31: when both deleted a chat about each kind of thing and the '
          'thing is gone then the sweep takes every one of them', () async {
        // One bare chat for each kind there is, about a thing that does not exist.
        final ids = <int>[];
        for (final kind in ConversationContextKind.values) {
          final chat = await Conversation.db.insertRow(
            session,
            Conversation(
              collegeId: seller.row.collegeId,
              contextKind: kind,
              contextId: 987654321,
            ),
          );
          final message = await Message.db.insertRow(
            session,
            Message(
              conversationId: chat.id!,
              senderId: buyer.id,
              body: 'Hello.',
              createdAt: DateTime.now().toUtc().subtract(
                const Duration(hours: 25),
              ),
            ),
          );
          await ConversationParticipant.db.insert(session, [
            for (final who in [buyer, seller])
              ConversationParticipant(
                conversationId: chat.id!,
                studentId: who.id,
                hiddenBeforeMessageId: message.id! + 1,
              ),
          ]);
          ids.add(chat.id!);
        }
        expect(
          await messaging.sweepDeletedByBoth(session),
          ConversationContextKind.values.length,
        );
        for (final id in ids) {
          expect(await chats.exists(id), isFalse);
        }
      });

      test('FC32: when the newest message of a chat both deleted is less '
          'than a day old then the sweep leaves it, and takes it once the '
          'day has passed', () async {
        final chatId = await orphanChat();
        await chats.deleteFor(buyer, chatId);
        await chats.deleteFor(seller, chatId);
        await chats.age(chatId, const Duration(hours: 23));
        expect(await sweepAnd(chatId), (deleted: 0, kept: true));
        await chats.age(chatId, const Duration(hours: 25));
        expect(await sweepAnd(chatId), (deleted: 1, kept: false));
      });

      // -----------------------------------------------------------------------------------------------------
      // Never deleted
      // -----------------------------------------------------------------------------------------------------

      test('FC33: when only one student deleted a chat '
          'then the sweep never deletes it, and the other still has it '
          'whole', () async {
        final chatId = await orphanChat();
        await chats.deleteFor(buyer, chatId);
        await chats.age(chatId, const Duration(days: 90));
        expect(await sweepAnd(chatId), (deleted: 0, kept: true));
        final list = await endpoints.chat.listMyConversations(
          seller.calls,
          pageSize: 50,
        );
        expect([for (final c in list.items) c.id], contains(chatId));
        expect(await chats.messageCount(chatId), 2);
      });

      test('FC34: when a new message brought a chat back after both deleted '
          'it then the sweep never deletes it, however old that message '
          'grows, until both delete it again', () async {
        final chatId = await orphanChat();
        await chats.deleteFor(buyer, chatId);
        await chats.deleteFor(seller, chatId);
        final back = await chats.say(buyer, chatId, 'One more thing.');
        expect(back.outcome.code, OutcomeCode.success);
        await chats.age(chatId, const Duration(days: 90));
        expect(await sweepAnd(chatId), (deleted: 0, kept: true));
        // Deleted by one of the two again: still one short.
        await chats.deleteFor(seller, chatId);
        await chats.age(chatId, const Duration(days: 90));
        expect(await sweepAnd(chatId), (deleted: 0, kept: true));
        await chats.deleteFor(buyer, chatId);
        expect(await sweepAnd(chatId), (deleted: 1, kept: false));
      });

      test('FC35: when a participant row has no hidden mark, or a mark that '
          'is not past the newest message, then the sweep keeps the '
          'chat', () async {
        final noMark = await orphanChat();
        await chats.goneForBoth(noMark, buyer, seller);
        final first = (await participantsOf(noMark)).first;
        await ConversationParticipant.db.updateRow(
          session,
          first.copyWith(hiddenBeforeMessageId: null),
          columns: (t) => [t.hiddenBeforeMessageId],
        );

        final atNewest = await orphanChat();
        await chats.goneForBoth(atNewest, buyer, seller);
        final second = (await participantsOf(atNewest)).last;
        // One lower than delete-for-me writes: the newest message itself is still shown to this student.
        await ConversationParticipant.db.updateRow(
          session,
          second.copyWith(
            hiddenBeforeMessageId: second.hiddenBeforeMessageId! - 1,
          ),
          columns: (t) => [t.hiddenBeforeMessageId],
        );

        expect(await messaging.sweepDeletedByBoth(session), 0);
        expect(await chats.exists(noMark), isTrue);
        expect(await chats.exists(atNewest), isTrue);
      });

      test('FC36: when a chat does not have exactly two participant rows '
          'then the sweep keeps it', () async {
        final chatId = await orphanChat();
        await chats.goneForBoth(chatId, buyer, seller);
        final rows = await participantsOf(chatId);
        await ConversationParticipant.db.deleteRow(session, rows.last);
        expect(await sweepAnd(chatId), (deleted: 0, kept: true));
      });

      // -----------------------------------------------------------------------------------------------------
      // The five holds
      // -----------------------------------------------------------------------------------------------------

      test(
        'FC37 (hold 1): when the listing a chat is about still exists then '
        'the chat is held, on the board or taken down, and it goes on the '
        'next run after the 30-day delete took the listing',
        () async {
          final chat = await listingChat();
          await chats.goneForBoth(chat.chatId, buyer, seller);
          expect(await sweepAnd(chat.chatId), (deleted: 0, kept: true));
          // The seller can still name the buyer from it: the right the hold protects.
          final candidates = await endpoints.listings.getMySaleCandidates(
            seller.calls,
            chat.listingId,
          );
          expect(
            [
              for (final c in candidates.candidates) c.studentId,
            ],
            [buyer.id],
          );

          // Taken down: still there, so still held.
          final down = await endpoints.listings.delistMyListing(
            seller.calls,
            chat.listingId,
          );
          expect(down.outcome.code, OutcomeCode.success);
          expect(await sweepAnd(chat.chatId), (deleted: 0, kept: true));

          // The 30-day delete takes the listing and keeps the chat; the chats' step then finds nothing holding it.
          await Listing.db.updateWhere(
            session,
            columnValues: (t) => [
              t.deleteAfter(
                DateTime.now().toUtc().subtract(const Duration(seconds: 1)),
              ),
            ],
            where: (t) => t.id.equals(chat.listingId),
          );
          expect(await listings.sweepUnlisted(session), 1);
          expect(await chats.exists(chat.chatId), isTrue);
          expect(await sweepAnd(chat.chatId), (deleted: 1, kept: false));
        },
      );

      test('FC38 (hold 2): when the service a chat is about still exists '
          'then the chat is held, and it goes once the 30-day delete took '
          'the service', () async {
        final chat = await serviceChat();
        await chats.goneForBoth(chat.chatId, buyer, seller);
        expect(await sweepAnd(chat.chatId), (deleted: 0, kept: true));
        // The buyer can still rate the service through it.
        final rated = await endpoints.ratings.rateService(
          buyer.calls,
          chat.serviceId,
          5,
          body: null,
        );
        expect(rated.outcome.code, OutcomeCode.success);

        await serviceGone(chat.serviceId);
        expect(await chats.exists(chat.chatId), isTrue);
        expect(await sweepAnd(chat.chatId), (deleted: 1, kept: false));
      });

      test(
        'FC39 (hold 3): when a claim on a Looking For post that is not '
        'settled points at a message of the chat then the chat is held, '
        'open or run out, and it goes with its claim once the post is '
        'settled',
        () async {
          final post = await request();
          final chatId = await claimChat(post.id!);
          await chats.goneForBoth(chatId, buyer, seller);
          expect(await sweepAnd(chatId), (deleted: 0, kept: true));

          // Run out: it can be renewed, so the claim still counts.
          await LookingForPost.db.updateRow(
            session,
            post.copyWith(
              status: LookingForStatus.expired,
              expiresAt: DateTime.now().toUtc().subtract(
                const Duration(days: 2),
              ),
            ),
            columns: (t) => [t.status, t.expiresAt],
          );
          expect(await sweepAnd(chatId), (deleted: 0, kept: true));
          final renewed = await endpoints.lookingFor.renewMyRequest(
            buyer.calls,
            post.id!,
          );
          expect(renewed.outcome.code, OutcomeCode.success);
          expect(await sweepAnd(chatId), (deleted: 0, kept: true));

          // Settled with that student: nothing rests on the chat any more.
          final settled = await endpoints.lookingFor.settleMyRequest(
            buyer.calls,
            post.id!,
            seller.id,
            5,
            body: null,
          );
          expect(settled.outcome.code, OutcomeCode.success);
          expect(await claimsOn(post.id!), 1);
          expect(await sweepAnd(chatId), (deleted: 1, kept: false));
          expect(await claimsOn(post.id!), 0);
          final row = (await LookingForPost.db.findById(session, post.id!))!;
          expect(row.status, LookingForStatus.settled);
          expect(row.settledClaimantId, seller.id);
        },
      );

      test('FC40: when a chat about an open Looking For post holds no claim '
          'then nothing holds it, and a claim in another chat about the same '
          'post does not hold it either', () async {
        final post = await request();
        // The third student only asks a question: a chat about the post, and no claim.
        final asked = await endpoints.chat.startConversation(
          third.calls,
          ConversationContextKind.looking_for,
          post.id!,
          'Which day exactly?',
          requestId(),
        );
        expect(asked.outcome.code, OutcomeCode.success);
        final askChat = asked.conversationId!;
        await chats.say(buyer, askChat, 'Friday.');
        // The seller claims in a chat of their own, which is left alone.
        final claimed = await claimChat(post.id!);

        await chats.goneForBoth(askChat, third, buyer);
        expect(await sweepAnd(askChat), (deleted: 1, kept: false));
        expect(await chats.exists(claimed), isTrue);
        expect(await claimsOn(post.id!), 1);
      });

      test(
        'FC41 (hold 4): when a listing that still exists names the post as '
        'the way its buyer was met, and one of the chat\'s two students as '
        'that buyer, then the chat is held even though the post is settled',
        () async {
          final post = await request();
          final chatId = await claimChat(post.id!);
          final settled = await endpoints.lookingFor.settleMyRequest(
            buyer.calls,
            post.id!,
            seller.id,
            5,
            body: null,
          );
          expect(settled.outcome.code, OutcomeCode.success);
          // The seller's listing, sold to the buyer through that request.
          final listingId = (await endpoints.listings.createListing(
            seller.calls,
            fixedDraft(title: 'Bike ${tag()}'),
            requestId(),
          )).listingId!;
          Future<void> soldTo(int? buyerId, int? viaPostId) =>
              Listing.db.updateWhere(
                session,
                columnValues: (t) => [
                  t.saleOutcome(
                    buyerId == null ? null : ListingSaleOutcome.sold_to_student,
                  ),
                  t.soldToId(buyerId),
                  t.saleViaPostId(viaPostId),
                ],
                where: (t) => t.id.equals(listingId),
              );
          await soldTo(buyer.id, post.id);
          await chats.goneForBoth(chatId, buyer, seller);
          expect(await sweepAnd(chatId), (deleted: 0, kept: true));

          // Sold through that request to a student who is not in this chat: this chat is not the one it rests on.
          await soldTo(third.id, post.id);
          final before = await tableFingerprints(session);
          expect(
            await messaging.sweepDeletedByBoth(session, countOnly: true),
            1,
          );
          expect(await tableFingerprints(session), before);
          // Sold to the buyer, but not through this request: the same.
          await soldTo(buyer.id, post.id! + 100000);
          expect(
            await messaging.sweepDeletedByBoth(session, countOnly: true),
            1,
          );

          // Held again, until the listing itself is gone.
          await soldTo(buyer.id, post.id);
          expect(await sweepAnd(chatId), (deleted: 0, kept: true));
          await listingGone(listingId);
          expect(await sweepAnd(chatId), (deleted: 1, kept: false));
        },
      );

      test('FC42 (hold 5): when the meal a chat is about still has its row '
          'then the chat is held, and it goes once the meal is 30 days past '
          'and swept', () async {
        final chat = await mealChat();
        await chats.goneForBoth(chat.chatId, buyer, seller);
        expect(await sweepAnd(chat.chatId), (deleted: 0, kept: true));

        expect(await meals.sweepOld(session), 1);
        expect(await MealOffer.db.findById(session, chat.mealId), isNull);
        expect(await chats.exists(chat.chatId), isTrue);
        expect(await sweepAnd(chat.chatId), (deleted: 1, kept: false));
      });

      test('FC43: when a held chat comes before one that may go '
          'then the held one takes none of the run\'s places', () async {
        final held = await listingChat();
        await chats.goneForBoth(held.chatId, buyer, seller);
        final free = await orphanChat();
        await chats.goneForBoth(free, buyer, seller);
        expect(held.chatId, lessThan(free));
        expect(await messaging.sweepDeletedByBoth(session, limit: 1), 1);
        expect(await chats.exists(held.chatId), isTrue);
        expect(await chats.exists(free), isFalse);
      });

      // -----------------------------------------------------------------------------------------------------
      // Limits, failures, counting
      // -----------------------------------------------------------------------------------------------------

      test('FC44: when more chats may go than one run deletes '
          'then the oldest chats go first and the next run takes the '
          'rest', () async {
        final ids = <int>[];
        for (var i = 0; i < 3; i++) {
          final id = await orphanChat();
          await chats.goneForBoth(id, buyer, seller);
          ids.add(id);
        }
        expect(await messaging.sweepDeletedByBoth(session, limit: 2), 2);
        expect(await chats.exists(ids[0]), isFalse);
        expect(await chats.exists(ids[1]), isFalse);
        expect(await chats.exists(ids[2]), isTrue);
        expect(await messaging.sweepDeletedByBoth(session, limit: 2), 1);
      });

      test('FC45: when deleting one chat fails then the next one is still '
          'deleted, the failed one is whole, and the line names it by id and '
          'the kind of error only', () async {
        final bad = await orphanChat();
        await chats.goneForBoth(bad, buyer, seller);
        final good = await orphanChat();
        await chats.goneForBoth(good, buyer, seller);
        await session.db.unsafeSimpleExecute('''
CREATE FUNCTION refuse_delete_chat() RETURNS trigger AS \$\$
BEGIN
  IF OLD.id = $bad THEN RAISE EXCEPTION 'refused'; END IF;
  RETURN OLD;
END \$\$ LANGUAGE plpgsql;
CREATE TRIGGER refuse_delete_chat BEFORE DELETE ON conversation
  FOR EACH ROW EXECUTE FUNCTION refuse_delete_chat();
''');
        Future<void> allow() => session.db.unsafeSimpleExecute(
          'DROP TRIGGER IF EXISTS refuse_delete_chat ON conversation; '
          'DROP FUNCTION IF EXISTS refuse_delete_chat();',
        );
        addTearDown(allow);

        expect(await messaging.sweepDeletedByBoth(session), 1);
        expect(await chats.exists(good), isFalse);
        // Rolled back whole: its messages and memberships are there again.
        expect(await chats.exists(bad), isTrue);
        expect(await chats.messageCount(bad), 2);
        expect(await participantsOf(bad), hasLength(2));
        expect(
          lines.complained.single,
          matches(
            RegExp(
              '^LCM housekeeper: chat $bad was not deleted: '
              r'\w+\.$',
            ),
          ),
        );

        await allow();
        expect(await sweepAnd(bad), (deleted: 1, kept: false));
      });

      test('FC46: when the sweep only counts then it says how many chats it '
          'would delete and leaves every table as it was', () async {
        final one = await orphanChat();
        await chats.goneForBoth(one, buyer, seller);
        final two = await orphanChat();
        await chats.goneForBoth(two, buyer, seller);
        final held = await listingChat();
        await chats.goneForBoth(held.chatId, buyer, seller);
        final before = await tableFingerprints(session);
        expect(await messaging.sweepDeletedByBoth(session, countOnly: true), 2);
        expect(await tableFingerprints(session), before);
        // The count was right.
        expect(await messaging.sweepDeletedByBoth(session), 2);
      });

      // -----------------------------------------------------------------------------------------------------
      // A message arriving while the sweep looks, and the order of the locks
      // -----------------------------------------------------------------------------------------------------

      test(
        'FC47: when a message is being saved while the sweep looks at the '
        'chat then the sweep waits for it, finds the chat brought back and '
        'leaves it, and the message is saved',
        () async {
          final chatId = await orphanChat();
          await chats.goneForBoth(chatId, buyer, seller);
          final messages = await chats.messageCount(chatId);
          // The seller's row, held: the buyer's message takes the chat's lock, saves itself, and then waits here
          // to save the seller's notice. It is not committed, so the sweep's list still holds the chat.
          final held = await holdRow(session, 'student', seller.id);
          addTearDown(held.release);
          final sending = chats.say(buyer, chatId, 'Wait, one question.');
          await waitForLockWaiters(session, 1);
          final sweep = messaging.sweepDeletedByBoth(session);
          await waitForLockWaiters(session, 2);
          await held.release();

          expect((await sending).outcome.code, OutcomeCode.success);
          expect(await sweep, 0);
          expect(await chats.exists(chatId), isTrue);
          expect(await chats.messageCount(chatId), messages + 1);
          // Back in the seller's list, with the new message only.
          final list = await endpoints.chat.listMyConversations(
            seller.calls,
            pageSize: 50,
          );
          expect([for (final c in list.items) c.id], contains(chatId));
        },
        timeout: limit,
      );

      test(
        'FC48: when a message arrives after the sweep took the chat\'s locks '
        'then the chat is deleted and the sender is told so in words',
        () async {
          final chatId = await orphanChat();
          await chats.goneForBoth(chatId, buyer, seller);
          // A participant row, held: the sweep takes the chat's row and then waits here.
          final rows = await participantsOf(chatId);
          final held = await holdRow(
            session,
            'conversation_participant',
            rows.first.id!,
          );
          addTearDown(held.release);
          final sweep = messaging.sweepDeletedByBoth(session);
          await waitForLockWaiters(session, 1);
          // The message waits for the chat's row behind the sweep.
          final sending = chats.say(buyer, chatId, 'Wait, one question.');
          await waitForLockWaiters(session, 2);
          await held.release();

          expect(await sweep, 1);
          final answer = await sending;
          // A refusal, not "Didn't go through".
          expect(answer.outcome.code, OutcomeCode.forbidden);
          expect(answer.message, isNull);
          expect(await chats.exists(chatId), isFalse);
          expect(await chats.messageCount(chatId), 0);
        },
        timeout: limit,
      );

      test(
        'FC49: when the sweep takes its locks then the thing the chat is '
        'about comes first, the chat\'s row second and the participant rows '
        'last',
        () async {
          // Whether one row can be locked this moment, without waiting.
          Future<bool> free(String table, int id) async {
            try {
              await session.db.transaction<void>((tx) async {
                await session.db.unsafeQuery(
                  'SELECT 1 FROM "$table" WHERE id = $id FOR UPDATE NOWAIT',
                  transaction: tx,
                );
              });
              return true;
            } on DatabaseException {
              return false;
            }
          }

          // A chat about a Looking For post with no claim in it: nothing holds it, and its thing exists.
          final post = await request();
          final asked = await endpoints.chat.startConversation(
            third.calls,
            ConversationContextKind.looking_for,
            post.id!,
            'Which day exactly?',
            requestId(),
          );
          final chatId = asked.conversationId!;
          await chats.say(buyer, chatId, 'Friday.');
          await chats.goneForBoth(chatId, third, buyer);
          final rows = await participantsOf(chatId);

          // Stopped at the post: neither the chat nor a participant row is taken yet.
          final atPost = await holdRow(session, 'looking_for_post', post.id!);
          addTearDown(atPost.release);
          final first = messaging.sweepDeletedByBoth(session, countOnly: true);
          await waitForLockWaiters(session, 1);
          expect(await free('conversation', chatId), isTrue);
          expect(
            await free('conversation_participant', rows.first.id!),
            isTrue,
          );
          await atPost.release();
          expect(await first, 1);

          // Stopped at the chat: the post is taken, the participant rows are not.
          final atChat = await holdRow(session, 'conversation', chatId);
          addTearDown(atChat.release);
          final second = messaging.sweepDeletedByBoth(session, countOnly: true);
          await waitForLockWaiters(session, 1);
          expect(await free('looking_for_post', post.id!), isFalse);
          expect(
            await free('conversation_participant', rows.first.id!),
            isTrue,
          );
          await atChat.release();
          expect(await second, 1);

          // Stopped at the second participant row: the first one is taken.
          final atLast = await holdRow(
            session,
            'conversation_participant',
            rows.last.id!,
          );
          addTearDown(atLast.release);
          final last = messaging.sweepDeletedByBoth(session);
          await waitForLockWaiters(session, 1);
          expect(await free('conversation', chatId), isFalse);
          expect(
            await free('conversation_participant', rows.first.id!),
            isFalse,
          );
          await atLast.release();
          expect(await last, 1);
          expect(await chats.exists(chatId), isFalse);
        },
        timeout: limit,
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
