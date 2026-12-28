// The PRACTICE copy's side of the Looking For parts both builds share: [LookingForWrites] filled in by the practice
// copy (each call handed to BountyWrites, the claim with its first message, settling's answer with and without a
// rating, no renewal), the draft's category rule (the server build's, off by default here), the new parts of a post
// (a claim count from a card, a claim known from the server, renewal), and the order the post form offers categories.
// The server build's side is test_server/bounties_test.dart.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_category.dart';
import 'package:lcm/features/bounties/data/bounty_draft.dart';
import 'package:lcm/features/bounties/data/bounty_writes.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/accounts.dart';
import '../../support/practice_sales.dart';
import '../../support/test_container.dart' show testNow;

final StoredAccount sara = testAccount();

const BountyDraft fridge = BountyDraft(
  title: 'Mini fridge for my dorm room',
  kind: BountyKind.item, categoryId: 'other',
  details: 'Anything that fits under a desk, working and clean.',
  budget: '50',
);

void testWrites(String description, Future<void> Function(WidgetTester tester, ProviderContainer c) body) {
  testWidgets(description, (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      sessionKey: sara.account.id,
      ...storedAccounts(<StoredAccount>[sara]),
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final ProviderContainer c = ProviderContainer(
      overrides: [
        withoutPracticeSaleChats,
        sharedPreferencesProvider.overrideWithValue(prefs),
        listingsLaunchTimeProvider.overrideWithValue(testNow),
        wallClockProvider.overrideWithValue(() => testNow),
      ],
    );
    try {
      await body(tester, c);
    } finally {
      c.dispose();
    }
  });
}

void _signIn(ProviderContainer c, String id) {
  c.read(sessionProvider.notifier).signOut();
  expect(c.read(sessionProvider.notifier).signInAs(id), isTrue);
}

Bounty _bounty(ProviderContainer c, String id) => c.read(allBountiesProvider).singleWhere((Bounty b) => b.id == id);

void main() {
  group('the practice copy behind LookingForWrites', () {
    testWrites('it is the practice one; posting, editing and taking down are BountyWrites\' own',
        (WidgetTester tester, ProviderContainer c) async {
      final LookingForWrites writes = c.read(lookingForWritesProvider);
      expect(writes, isA<PracticeLookingForWrites>());
      final Outcome posted = await writes.post(fridge, answerCheckId: 'ignored here');
      final String id = (posted as Succeeded).id!;
      expect(c.read(openBountiesProvider).first.id, id);
      expect(await writes.saveEdit(id, fridge.copyWith(budget: '70')), isA<Succeeded>());
      expect(_bounty(c, id).budgetWords, r'Up to $70');
      expect(_bounty(c, id).expiresAt, testNow.add(const Duration(days: 30)));
      expect(await writes.takeDown(id), isA<Succeeded>());
      expect(_bounty(c, id).status, BountyStatus.takenDown);
      // Since export F a request written here ends after 30 days, as on the server, so it can be renewed.
      expect(_bounty(c, id).canRenew, isTrue);
      expect(await writes.renew(id), isA<Succeeded>());
      expect(_bounty(c, id).isOpen, isTrue);
      expect(_bounty(c, id).expiresAt, testNow.add(const Duration(days: 30)));
      // The made-up ones have no end, and only the owner renews.
      expect(c.read(allBountiesProvider).where((Bounty b) => b.id == 'lf-1').single.canRenew, isFalse);
      _signIn(c, demoStudentId);
      expect(((await c.read(lookingForWritesProvider).renew(id)) as NotAllowed).reason,
          'Only the student who posted this request can renew it.');
      // Nothing of the server build was built.
      expect(c.exists(lookingForApiProvider), isFalse);
    });

    testWrites('a claim records the claim and sends its first message, tagged as a bounty; Succeeded names the chat',
        (WidgetTester tester, ProviderContainer c) async {
      final String id = ((await c.read(lookingForWritesProvider).post(fridge)) as Succeeded).id!;
      _signIn(c, demoStudentId);
      final LookingForWrites writes = c.read(lookingForWritesProvider);
      expect(await writes.claim(id, text: '   '), isA<Invalid>());
      expect(_bounty(c, id).claims, isEmpty, reason: 'an empty message claims nothing');
      final Future<Outcome> sending = writes.claim(id, text: 'I have one.');
      await tester.pump(messageSendLatency);
      final Outcome claimed = await sending;
      final String chatId = (claimed as Succeeded).id!;
      expect(_bounty(c, id).claimedBy(demoStudentId), isTrue);
      // One copy per student: the claimer's.
      final Conversation chat = c
          .read(messagesStoreProvider)
          .singleWhere((Conversation x) => x.id == chatId && x.ownerId == demoStudentId);
      expect(chat.subject.kind, ChatSubjectKind.lookingFor);
      expect(chat.messages.last.text, 'I have one.');
      expect(chat.messages.last.bounty, isTrue);
      expect(chat.messages.last.status, isNot(MessageStatus.failed));
      // The owner cannot claim their own.
      _signIn(c, sara.account.id);
      expect(await c.read(lookingForWritesProvider).claim(id, text: 'Mine'), isA<NotAllowed>());
    });

    testWrites('settling answers whether a rating was written, and the sentence when staff removed the earlier one',
        (WidgetTester tester, ProviderContainer c) async {
      final LookingForWrites writes = c.read(lookingForWritesProvider);
      final String first = ((await writes.post(fridge)) as Succeeded).id!;
      final String second = ((await writes.post(fridge.copyWith(title: 'Desk lamp'))) as Succeeded).id!;
      _signIn(c, demoStudentId);
      for (final String id in <String>[first, second]) {
        final Future<Outcome> sending = c.read(lookingForWritesProvider).claim(id, text: 'I have one.');
        await tester.pump(messageSendLatency);
        expect(await sending, isA<Succeeded>());
      }
      _signIn(c, sara.account.id);
      final SettleAnswer missing = await writes.settle(first, claimantId: null, stars: null);
      expect((missing.outcome as Invalid).problems.keys, <String>[settleClaimantField, settleStarsField]);
      final SettleAnswer rated = await writes.settle(first, claimantId: demoStudentId, stars: 4);
      expect(rated.outcome, isA<Succeeded>());
      expect(rated.ratingWritten, isTrue);
      expect(rated.ratingNote, isNull);
      expect(_bounty(c, first).stars, 4);

      // Staff remove that rating; settling the second post with the same student goes through with none.
      c.read(ratingsStoreProvider.notifier).remove(
            personRatingId(sara.account.id, demoStudentId),
            reason: 'Rude words',
            by: 'lander.staff',
            at: testNow,
          );
      final SettleAnswer unrated = await writes.settle(second, claimantId: demoStudentId, stars: null);
      expect(unrated.outcome, isA<Succeeded>());
      expect(unrated.ratingWritten, isFalse);
      expect(unrated.ratingNote, settleRatingRemovedWords('Yoni Adler', 'Rude words'));
      expect(unrated.ratingNote, endsWith('Their reason: Rude words.'));
      expect(_bounty(c, second).stars, isNull);
    });
  });

  group('the shared model', () {
    test('the draft asks "an item or a service?" here; the server build\'s rule asks for a category instead', () {
      expect(const BountyDraft().problems().keys, BountyField.values);
      expect(fridge.problems(), isEmpty);
      final Map<BountyField, String> server =
          BountyDraft(title: fridge.title, kind: fridge.kind, details: fridge.details, budget: '40').problems();
      expect(server, <BountyField, String>{BountyField.kind: 'Choose what kind of thing you are looking for.'});
      expect(fridge.copyWith(categoryId: '14').problems(), isEmpty);
      expect(const BountyDraft(title: 'x', details: 'y', budget: '0', categoryId: '3').problems(),
          isEmpty, reason: 'no item-or-service answer is needed beside a category');
      expect(const BountyDraft().missingSentence(),
          "Still needed: what you need, a category, details and the most you'd pay.");
      expect(fridge.copyWith(categoryId: '14'), isNot(fridge));
    });

    test('a post\'s count, the claim the server told of, and renewal', () {
      final Bounty card = Bounty(
        id: '7',
        ownerId: '31',
        ownerName: 'student_31',
        tenantId: 'college-1',
        kind: BountyKind.item,
        title: 'Mini fridge',
        details: 'Small.',
        budget: 0,
        postedAt: testNow,
        claimTotal: 3,
        viewerClaimantId: '12',
        expiresAt: testNow.add(const Duration(days: 30)),
      );
      expect(card.claimWords, '3 claims');
      expect(card.claimedBy('12'), isTrue);
      expect(card.claimedBy('13'), isFalse);
      expect(card.canRenew, isTrue);
      expect(card.copyWith(status: BountyStatus.settled).canRenew, isFalse);
      expect(card.copyWith(title: 'Fridge').claimTotal, 3, reason: 'copyWith keeps the server\'s parts');
      expect(card.copyWith(title: 'Fridge').expiresAt, card.expiresAt);
      expect(card, isNot(card.copyWith(claimTotal: 4)));
      expect(BountyDraft.fromBounty(card.copyWith(categoryId: '14')).categoryId, '14');
    });

    test('the form offers the open categories by board, each top-level one followed by those under it', () {
      const List<BountyCategory> all = <BountyCategory>[
        BountyCategory(id: '40', slug: 'rides', label: 'Rides', board: BountyBoard.request, order: 2),
        BountyCategory(id: '21', slug: 'tutoring', label: 'Tutoring', board: BountyBoard.service, order: 1),
        BountyCategory(id: '3', slug: 'phones', label: 'Phones', board: BountyBoard.item, order: 1, parentId: '1'),
        BountyCategory(id: '2', slug: 'books', label: 'Books', board: BountyBoard.item, order: 2),
        BountyCategory(id: '1', slug: 'electronics', label: 'Electronics', board: BountyBoard.item, order: 1),
        BountyCategory(id: '4', slug: 'dorm', label: 'Dorm', board: BountyBoard.item, order: 0, retired: true),
      ];
      expect(<String>[for (final BountyCategory c in offeredBountyCategories(all)) c.label],
          <String>['Electronics', 'Phones', 'Books', 'Tutoring', 'Rides']);
      expect(BountyBoard.request.kind, BountyKind.service);
      expect(bountyCategoryById(all, '4')!.label, 'Dorm');
      expect(bountyCategoryById(all, null), isNull);
    });

    test('the practice copy offers no categories and names none', () {
      final ProviderContainer c = ProviderContainer();
      addTearDown(c.dispose);
      expect(c.read(bountyCategoriesProvider), isEmpty);
      expect(c.read(bountyCategoryLabelProvider('1')), isNull);
    });
  });
}
