// "Did it sell?" and the second way a buyer and a seller meet: the buyer posted a Looking For request, LCM showed
// the seller that their listing answers it, and the seller messaged the buyer from the request. That student is
// on the seller's list of buyers, once even when they also wrote about the listing itself; a request chat whose
// request this listing does not answer adds nobody; and the buyer named this way can rate the seller. A fake
// embedder (no network) decides what matches.
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/matching/embedder.dart';
import 'package:lcm_server/src/matching/embedding_store.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'fake_embedder.dart';
import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

String tag() => requestId().substring(0, 8);

void main() {
  withServerpod(
    'Given a seller who met a buyer through the buyer\'s request',
    (sessionBuilder, endpoints) {
      late Session session;
      late Category textbooks;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        textbooks = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('textbooks'),
        ))!;
      });
      setUp(() {
        resetRateLimits();
        final now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        Embedders.current = FakeEmbedder({
          'zqrequest': at(1.0),
          'zqnear': at(0.9),
          // At right angles to every request: no match.
          'zqother': [0, 0, 1],
        });
      });
      tearDown(() async {
        await EmbeddingKeeper.settled();
      });
      tearDownAll(() {
        Embedders.current = TeiEmbedder.fromEnvironment();
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
      });

      Future<College> newCollege() {
        final t = tag();
        return College.db.insertRow(
          session,
          College(
            name: 'Sale College $t',
            shortName: 'sale-$t',
            emailDomains: ['sale-$t.test'],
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

      /// [seller] messages the requester from the request [postId]; the requester answers.
      Future<void> requestChat(
        TestStudent seller,
        int postId,
        TestStudent requester, {
        bool answers = true,
      }) async {
        final claimed = await endpoints.lookingFor.claimRequest(
          seller.calls,
          postId,
          'I have one for you.',
          requestId(),
        );
        expect(claimed.outcome.code, OutcomeCode.success);
        if (!answers) return;
        final reply = await endpoints.chat.sendMessage(
          requester.calls,
          claimed.conversationId!,
          'Great, I will take it.',
          requestId(),
        );
        expect(reply.outcome.code, OutcomeCode.success);
      }

      Future<List<int>> candidates(TestStudent seller, int listingId) async {
        final list = await endpoints.listings.getMySaleCandidates(
          seller.calls,
          listingId,
        );
        expect(list.outcome.code, OutcomeCode.success);
        return [for (final c in list.candidates) c.studentId];
      }

      test('then the student met through a matching request is on the list, '
          'and once named can rate the seller', () async {
        final college = await newCollege();
        final seller = await makeStudent(sessionBuilder, collegeId: college.id);
        final buyer = await makeStudent(sessionBuilder, collegeId: college.id);
        final postId = await request(buyer, 'Zqrequest calculator');
        final item = await listing(seller, 'Zqnear calculator');
        await requestChat(seller, postId, buyer);
        // The buyer closes the request once they have it; the listing comes down. Neither stops the sale.
        await endpoints.lookingFor.closeMyRequest(buyer.calls, postId);

        expect(await candidates(seller, item), [buyer.id]);

        final down = await endpoints.listings.delistMyListing(
          seller.calls,
          item,
          saleOutcome: ListingSaleOutcome.sold_to_student,
          buyerId: buyer.id,
        );
        expect(
          down.outcome.code,
          OutcomeCode.success,
          reason: down.outcome.reason,
        );
        final row = (await Listing.db.findById(session, item))!;
        expect(row.soldToId, buyer.id);
        expect(row.saleViaPostId, postId);
        // The buyer is asked to rate the seller, may, and does.
        final asked = await Notification.db.find(
          session,
          where: (t) =>
              t.recipientId.equals(buyer.id) &
              t.kind.equals(NotificationKind.rating_ask) &
              t.subjectId.equals(item),
        );
        expect(asked, hasLength(1));
        final status = await endpoints.ratings.getListingSellerRating(
          buyer.calls,
          item,
        );
        expect(status.outcome.code, OutcomeCode.success);
        final rated = await endpoints.ratings.rateListingSeller(
          buyer.calls,
          item,
          5,
          body: 'Exactly what I asked for.',
        );
        expect(
          rated.outcome.code,
          OutcomeCode.success,
          reason: rated.outcome.reason,
        );
        final saved = await Rating.db.findFirstRow(
          session,
          where: (t) =>
              t.raterId.equals(buyer.id) & t.ratedStudentId.equals(seller.id),
        );
        expect(saved, isNotNull);
        expect(saved!.basedOnKind, RatingBasisKind.sale);
        expect(saved.basedOnId, item);
      });

      test('then the buyer\'s "rate the seller" notice opens the request chat, '
          'that chat offers the rating, the buyer rates through it, and a third '
          'student cannot', () async {
        final college = await newCollege();
        final seller = await makeStudent(sessionBuilder, collegeId: college.id);
        final buyer = await makeStudent(sessionBuilder, collegeId: college.id);
        final third = await makeStudent(sessionBuilder, collegeId: college.id);
        final postId = await request(buyer, 'Zqrequest calculator');
        final thirdPost = await request(third, 'Zqrequest calculator too');
        final item = await listing(seller, 'Zqnear calculator');
        await requestChat(seller, postId, buyer);
        await requestChat(seller, thirdPost, third);
        // The listing comes down and the seller names the buyer met through the request.
        final down = await endpoints.listings.delistMyListing(
          seller.calls,
          item,
          saleOutcome: ListingSaleOutcome.sold_to_student,
          buyerId: buyer.id,
        );
        expect(down.outcome.code, OutcomeCode.success);
        expect(
          (await Listing.db.findById(session, item))!.saleViaPostId,
          postId,
        );

        // The buyer's chat through the request, as their Chats list has it.
        Future<ConversationView> requestChatOf(
          TestStudent who,
          int post,
        ) async {
          final list = await endpoints.chat.listMyConversations(
            who.calls,
            pageSize: 30,
          );
          expect(list.outcome.code, OutcomeCode.success);
          return list.items.singleWhere(
            (c) =>
                c.contextKind == ConversationContextKind.looking_for &&
                c.contextId == post,
          );
        }

        final chat = await requestChatOf(buyer, postId);
        // The chat offers the rating: it names the listing sold through it.
        expect(chat.saleListingId, item);
        // The seller's copy of the same chat does not: nobody rates a buyer.
        expect((await requestChatOf(seller, postId)).saleListingId, isNull);

        // The notice "... was sold to you. How did it go?" opens that chat.
        final notices = await endpoints.notifications.listMyNotifications(
          buyer.calls,
          pageSize: 30,
        );
        expect(notices.outcome.code, OutcomeCode.success);
        final ask = notices.items.singleWhere(
          (n) => n.kind == NotificationKind.rating_ask && n.subjectId == item,
        );
        expect(ask.conversationId, chat.id);

        // What the chat reads to offer the rating says the buyer may.
        final status = await endpoints.ratings.getListingSellerRating(
          buyer.calls,
          item,
        );
        expect(status.outcome.code, OutcomeCode.success);
        expect(status.status!.mayRate, isTrue);
        final rated = await endpoints.ratings.rateListingSeller(
          buyer.calls,
          item,
          4,
          body: 'Met through my request. All good.',
        );
        expect(
          rated.outcome.code,
          OutcomeCode.success,
          reason: rated.outcome.reason,
        );
        // Rating takes the ask away.
        final after = await endpoints.notifications.listMyNotifications(
          buyer.calls,
          pageSize: 30,
        );
        expect(
          after.items.where(
            (n) => n.kind == NotificationKind.rating_ask && n.subjectId == item,
          ),
          isEmpty,
        );

        // A third student who chatted with the seller through a request of their own bought nothing: their chat
        // offers no rating, the status says no, and a rating is refused.
        expect((await requestChatOf(third, thirdPost)).saleListingId, isNull);
        final thirdStatus = await endpoints.ratings.getListingSellerRating(
          third.calls,
          item,
        );
        expect(thirdStatus.status!.mayRate, isFalse);
        final refused = await endpoints.ratings.rateListingSeller(
          third.calls,
          item,
          5,
        );
        expect(refused.outcome.code, isNot(OutcomeCode.success));
        expect(
          await Rating.db.count(
            session,
            where: (t) =>
                t.raterId.equals(third.id) & t.ratedStudentId.equals(seller.id),
          ),
          0,
        );
      });

      test(
        'then when two students chatted with the buyer through the same '
        'request, only the one who sold through it offers the rating',
        () async {
          final college = await newCollege();
          final seller = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final helper = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final buyer = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final postId = await request(buyer, 'Zqrequest calculator');
          final item = await listing(seller, 'Zqnear calculator');
          // The helper also answers the same request, and the buyer writes back to both.
          await requestChat(helper, postId, buyer);
          await requestChat(seller, postId, buyer);
          final down = await endpoints.listings.delistMyListing(
            seller.calls,
            item,
            saleOutcome: ListingSaleOutcome.sold_to_student,
            buyerId: buyer.id,
          );
          expect(down.outcome.code, OutcomeCode.success);

          final list = await endpoints.chat.listMyConversations(
            buyer.calls,
            pageSize: 30,
          );
          final chats = [
            for (final c in list.items)
              if (c.contextKind == ConversationContextKind.looking_for &&
                  c.contextId == postId)
                c,
          ];
          expect(chats, hasLength(2));
          final withSeller = chats.singleWhere(
            (c) => c.otherStudentId == seller.id,
          );
          final withHelper = chats.singleWhere(
            (c) => c.otherStudentId == helper.id,
          );
          expect(withSeller.saleListingId, item);
          expect(withHelper.saleListingId, isNull);
          // The notice opens the seller's chat, not the helper's.
          final notices = await endpoints.notifications.listMyNotifications(
            buyer.calls,
            pageSize: 30,
          );
          final ask = notices.items.singleWhere(
            (n) => n.kind == NotificationKind.rating_ask && n.subjectId == item,
          );
          expect(ask.conversationId, withSeller.id);
        },
      );

      test('then a student who came both ways is listed once', () async {
        final college = await newCollege();
        final seller = await makeStudent(sessionBuilder, collegeId: college.id);
        final buyer = await makeStudent(sessionBuilder, collegeId: college.id);
        final other = await makeStudent(sessionBuilder, collegeId: college.id);
        final postId = await request(buyer, 'Zqrequest calculator');
        final item = await listing(seller, 'Zqnear calculator');
        await requestChat(seller, postId, buyer);
        // The buyer also writes about the listing itself, and so does another student.
        for (final who in [buyer, other]) {
          final started = await endpoints.chat.startConversation(
            who.calls,
            ConversationContextKind.listing,
            item,
            'Is it still for sale?',
            requestId(),
          );
          expect(started.outcome.code, OutcomeCode.success);
          await endpoints.chat.sendMessage(
            seller.calls,
            started.conversationId!,
            'Yes.',
            requestId(),
          );
        }
        final list = await candidates(seller, item);
        expect(list, hasLength(2));
        expect(list.toSet(), {buyer.id, other.id});
        // Named through the listing's own chat, the sale keeps no request.
        final down = await endpoints.listings.delistMyListing(
          seller.calls,
          item,
          saleOutcome: ListingSaleOutcome.sold_to_student,
          buyerId: buyer.id,
        );
        expect(down.outcome.code, OutcomeCode.success);
        expect(
          (await Listing.db.findById(session, item))!.saleViaPostId,
          isNull,
        );
      });

      test('then a request chat whose request this listing does not answer adds '
          'nobody, and that student cannot be named', () async {
        final college = await newCollege();
        final seller = await makeStudent(sessionBuilder, collegeId: college.id);
        final stranger = await makeStudent(
          sessionBuilder,
          collegeId: college.id,
        );
        final quiet = await makeStudent(sessionBuilder, collegeId: college.id);
        final buyer = await makeStudent(sessionBuilder, collegeId: college.id);
        final lamp = await request(stranger, 'Zqother desk lamp');
        final wanted = await request(quiet, 'Zqrequest calculator');
        final item = await listing(seller, 'Zqnear calculator');
        await requestChat(seller, lamp, stranger);
        // A matching request where the requester never wrote back is not enough either.
        await requestChat(seller, wanted, quiet, answers: false);
        expect(await candidates(seller, item), isEmpty);

        // A buyer the seller met on a matching request is named; the stranger cannot be.
        final postId = await request(buyer, 'Zqrequest calculator please');
        await requestChat(seller, postId, buyer);
        expect(await candidates(seller, item), [buyer.id]);
        await endpoints.listings.delistMyListing(seller.calls, item);
        final refused = await endpoints.listings.setMyListingSale(
          seller.calls,
          item,
          ListingSaleOutcome.sold_to_student,
          buyerId: stranger.id,
        );
        expect(refused.outcome.code, OutcomeCode.invalid_input);
        expect(refused.outcome.field, 'buyerId');
        // And the stranger cannot rate the seller.
        final rated = await endpoints.ratings.rateListingSeller(
          stranger.calls,
          item,
          4,
        );
        expect(rated.outcome.code, isNot(OutcomeCode.success));
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
