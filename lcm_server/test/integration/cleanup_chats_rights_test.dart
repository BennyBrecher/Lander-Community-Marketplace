// Two rights that rest on a Looking For chat both students deleted, and that the hourly clean-up's step for chats
// (MessagingService.sweepDeletedByBoth, export F, spec 3.6) must not take with it. Both were found by the review
// of the server half (reports/export-F/review-server-A.md, A1 and A6):
//   - the student a post was settled with keeps the post's page once the chat, and with it their claim, is gone;
//   - a seller naming the buyer they met through a request, and the clean-up deleting that request's chat, take
//     turns at the chat's row: the sale lands and holds the chat, or the chat goes and the sale is refused in words.
// A file of its own, because it calls the step for chats, which looks at every chat there is.
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/matching/embedder.dart';
import 'package:lcm_server/src/matching/embedding_store.dart';
import 'package:lcm_server/src/messaging/messaging_service.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'cleanup_support.dart';
import 'fake_embedder.dart';
import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

String tag() => requestId().substring(0, 8);

void main() {
  withServerpod(
    'Given a Looking For chat both students deleted',
    (sessionBuilder, endpoints) {
      const messaging = MessagingService();
      const limit = Timeout(Duration(seconds: 60));
      const pickAStudent =
          'Pick a student who wrote with you about this listing.';
      final lines = HousekeeperLines();
      late Session session;
      late ChatTools chats;
      late Category textbooks;

      setUpAll(() async {
        session = sessionBuilder.build();
        chats = ChatTools(endpoints, session);
        await lander(session);
        textbooks = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('textbooks'),
        ))!;
      });
      setUp(() async {
        resetRateLimits();
        final now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        // A listing answers a request when their words are close: decided here, with no network.
        Embedders.current = FakeEmbedder({
          'zqrequest': at(1.0),
          'zqnear': at(0.9),
        });
        // Whatever an earlier test of this file left ready to go is taken first, so each test counts its own.
        await messaging.sweepDeletedByBoth(session, limit: 1000);
        lines.listen();
      });
      tearDown(() async {
        lines.stop();
        await EmbeddingKeeper.settled();
      });
      tearDownAll(() {
        Embedders.current = TeiEmbedder.fromEnvironment();
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
      });

      /// A college of the test's own, so that no other test's request or listing can match.
      Future<College> newCollege() {
        final t = tag();
        return College.db.insertRow(
          session,
          College(
            name: 'Rights College $t',
            shortName: 'rights-$t',
            emailDomains: ['rights-$t.test'],
          ),
        );
      }

      /// [who] posts a Looking For request; its vector is made after the write.
      Future<int> request(TestStudent who, String title) async {
        final posted = await endpoints.lookingFor.createRequest(
          who.calls,
          RequestDraft(
            title: title,
            categoryId: textbooks.id,
            details: 'Any kind.',
            budgetCents: 1000,
          ),
          requestId(),
        );
        expect(posted.outcome.code, OutcomeCode.success);
        await EmbeddingKeeper.settled();
        return posted.postId!;
      }

      Future<int> listing(TestStudent seller, String title) async {
        final created = await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(title: title, description: 'Fine.'),
          requestId(),
        );
        expect(created.outcome.code, OutcomeCode.success);
        await EmbeddingKeeper.settled();
        return created.listingId!;
      }

      /// [helper] answers the request (a claim, as the app always does) and the requester writes back. The chat.
      Future<int> requestChat(
        TestStudent helper,
        int postId,
        TestStudent requester,
      ) async {
        final claimed = await endpoints.lookingFor.claimRequest(
          helper.calls,
          postId,
          'I have one for you.',
          requestId(),
        );
        expect(claimed.outcome.code, OutcomeCode.success);
        final reply = await endpoints.chat.sendMessage(
          requester.calls,
          claimed.conversationId!,
          'Great, I will take it.',
          requestId(),
        );
        expect(reply.outcome.code, OutcomeCode.success);
        return claimed.conversationId!;
      }

      Future<void> settle(
        TestStudent requester,
        int postId,
        int helperId,
      ) async {
        final settled = await endpoints.lookingFor.settleMyRequest(
          requester.calls,
          postId,
          helperId,
          5,
          body: null,
        );
        expect(settled.outcome.code, OutcomeCode.success);
      }

      /// The seller says the listing sold to [buyer]; the answer is awaited by the test, when it wants it.
      Future<ActionResult> nameBuyer(
        TestStudent seller,
        int listingId,
        TestStudent buyer,
      ) => endpoints.listings.delistMyListing(
        seller.calls,
        listingId,
        saleOutcome: ListingSaleOutcome.sold_to_student,
        buyerId: buyer.id,
      );

      test(
        'FC67: when the clean-up took the chat of a settled post, and with '
        'it the claim, then the student the post was settled with can still '
        'open the post, and a student it was not settled with cannot',
        () async {
          final college = await newCollege();
          final helper = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final asker = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final other = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final postId = await request(asker, 'Zqrequest ride home');
          final chatId = await requestChat(helper, postId, asker);
          await settle(asker, postId, helper.id);

          // Before the clean-up: the helper opens the post from the "settled with you" notice.
          final before = await endpoints.lookingFor.getRequest(
            helper.calls,
            postId,
          );
          expect(before.outcome.code, OutcomeCode.success);
          expect(before.request!.settledWithId, helper.id);

          await chats.goneForBoth(chatId, asker, helper);
          expect(await messaging.sweepDeletedByBoth(session), 1);
          expect(await chats.exists(chatId), isFalse);
          expect(
            await BountyClaim.db.count(
              session,
              where: (t) => t.postId.equals(postId),
            ),
            0,
          );

          // The post is still there and still names the helper: they are not told it is gone.
          final after = await endpoints.lookingFor.getRequest(
            helper.calls,
            postId,
          );
          expect(
            after.outcome.code,
            OutcomeCode.success,
            reason: after.outcome.reason,
          );
          expect(after.request!.settledWithId, helper.id);
          expect(after.request!.claimedByMe, isFalse);

          // A closed post stays closed to a student who neither claimed it nor was settled with.
          final stranger = await endpoints.lookingFor.getRequest(
            other.calls,
            postId,
          );
          expect(stranger.outcome.code, OutcomeCode.forbidden);
          expect(stranger.request, isNull);
        },
        timeout: limit,
      );

      test(
        'FC68: when the seller names a buyer they met through a request then '
        'the naming waits for whoever holds that chat\'s row, as the clean-up '
        'does while it deletes the chat, and the sale then holds the chat',
        () async {
          final college = await newCollege();
          final seller = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final buyer = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final postId = await request(buyer, 'Zqrequest calculator');
          final item = await listing(seller, 'Zqnear calculator');
          final chatId = await requestChat(seller, postId, buyer);
          // Settled, so the claim no longer holds the chat (hold 3): only a recorded sale can (hold 4).
          await settle(buyer, postId, seller.id);

          // The chat's row, held FOR UPDATE: where the clean-up stands between its check and its delete.
          final held = await holdRow(session, 'conversation', chatId);
          addTearDown(held.release);
          final naming = nameBuyer(seller, item, buyer);
          // Without the lock in the sale's path nobody waits here: the sale reads the chat and goes through.
          await waitForLockWaiters(session, 1);
          await held.release();

          final down = await naming;
          expect(
            down.outcome.code,
            OutcomeCode.success,
            reason: down.outcome.reason,
          );
          final row = (await Listing.db.findById(session, item))!;
          expect(row.soldToId, buyer.id);
          expect(row.saleViaPostId, postId);
          // And the clean-up now sees the sale: the chat is held even once both delete it.
          await chats.goneForBoth(chatId, buyer, seller);
          expect(await messaging.sweepDeletedByBoth(session), 0);
          expect(await chats.exists(chatId), isTrue);
        },
        timeout: limit,
      );

      test(
        'FC69: when the clean-up deletes the chat through a request while '
        'the seller is naming that buyer then the naming waits, is refused '
        'in words, and the listing stays up and names nobody',
        () async {
          final college = await newCollege();
          final seller = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final buyer = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final postId = await request(buyer, 'Zqrequest calculator');
          final item = await listing(seller, 'Zqnear calculator');
          final chatId = await requestChat(seller, postId, buyer);
          await settle(buyer, postId, seller.id);
          await chats.goneForBoth(chatId, buyer, seller);

          // The real step, stopped where it already holds the chat's row: it takes the post, the chat and then
          // the two participant rows, and one of those is held here.
          final participant = (await ConversationParticipant.db.findFirstRow(
            session,
            where: (t) => t.conversationId.equals(chatId),
          ))!;
          final held = await holdRow(
            session,
            'conversation_participant',
            participant.id!,
          );
          addTearDown(held.release);
          final sweeping = messaging.sweepDeletedByBoth(session);
          await waitForLockWaiters(session, 1);
          // The seller still sees the buyer on the list and names them; the naming waits at the chat's row.
          final naming = nameBuyer(seller, item, buyer);
          await waitForLockWaiters(session, 2);
          await held.release();

          // The step's check saw no sale, so the chat went; the naming then found no chat.
          expect(await sweeping, 1);
          expect(await chats.exists(chatId), isFalse);
          final down = await naming;
          expect(down.outcome.code, OutcomeCode.invalid_input);
          expect(down.outcome.reason, pickAStudent);
          final row = (await Listing.db.findById(session, item))!;
          expect(row.status, ListingStatus.available);
          expect(row.soldToId, isNull);
          expect(row.saleViaPostId, isNull);
          expect(lines.complained, isEmpty);
        },
        timeout: limit,
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
