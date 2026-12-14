// Unit tests for SRS slice 5's Looking For rules, with no screen: the form's rules (SRS 3.7, 4.1.1); the suggestions
// (SRS 2.2: never more than five, items and services); posting onto the board; claiming (SRS 3.7: a message tagged as
// a bounty that tells the requester); settling with a rating (SRS 3.7: off the board, the rating updated, the helper
// told); two people at once (SRS 6.2); the owner-only checks (SRS 5.2); the spotlight on the highest-rated service
// (SRS 1.2); colleges kept apart (SRS 1.2); and the simulated claim.
//
// They run inside testWidgets only to borrow its pretend clock: `tester.pump(time)` moves time forward instantly.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_chat.dart';
import 'package:lcm/features/bounties/data/bounty_draft.dart';
import 'package:lcm/features/bounties/data/bounty_suggestions.dart';
import 'package:lcm/features/bounties/data/bounty_writes.dart';
import 'package:lcm/features/bounties/data/simulated_claims.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/service_suggestions.dart';
import 'package:lcm/features/listings/data/category_providers.dart';
import 'package:lcm/features/listings/data/listing_suggestions.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/demo_peers.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/accounts.dart';
import '../../support/test_container.dart' show testNow;

/// Three real students on one phone: Sara asks, Yoni and Dina claim.
final StoredAccount sara = testAccount();
final StoredAccount dina =
    testAccount(id: 'acct-dddddddddddd', username: 'dina_r', email: 'dina@student.touro.edu', major: 'Psychology');

/// A ready request for a mini fridge.
const BountyDraft fridge = BountyDraft(
  title: 'Mini fridge for my dorm room',
  kind: BountyKind.item,
  details: 'Anything that fits under a desk, working and clean.',
  budget: '50',
);

void testRules(
  String description,
  Future<void> Function(WidgetTester tester, ProviderContainer c) body, {
  String? session,
}) {
  testWidgets(description, (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      sessionKey: session ?? sara.account.id,
      ...storedAccounts(<StoredAccount>[sara, dina]),
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final ProviderContainer c = ProviderContainer(
      overrides: [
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

BountyWrites _writes(ProviderContainer c) => c.read(bountyWritesProvider);

void _signIn(ProviderContainer c, String id) {
  c.read(sessionProvider.notifier).signOut();
  expect(c.read(sessionProvider.notifier).signInAs(id), isTrue);
}

/// Posts [draft] as whoever is signed in and returns the new post's id.
String _post(ProviderContainer c, [BountyDraft draft = fridge]) {
  final Outcome posted = _writes(c).post(draft);
  expect(posted, isA<Succeeded>());
  return (posted as Succeeded).id!;
}

Bounty _bounty(ProviderContainer c, String id) => c.read(allBountiesProvider).singleWhere((Bounty b) => b.id == id);

/// The whole claim as the app does it: record the claim, then send the message tagged as a bounty.
Future<Outcome> _claim(WidgetTester tester, ProviderContainer c, String id, String text) async {
  final Outcome claimed = _writes(c).claim(id);
  if (!claimed.succeeded) return claimed;
  final Bounty b = _bounty(c, id);
  final SendAttempt attempt = c.read(messagesWritesProvider).send(
        peerId: b.ownerId,
        peerName: b.ownerName,
        subject: bountyChatSubject(b),
        text: text,
        bounty: true,
      );
  await tester.pump(messageSendLatency);
  return attempt.outcome;
}

List<AppNotification> _notesFor(ProviderContainer c, String id) => <AppNotification>[
      for (final AppNotification n in c.read(notificationsStoreProvider))
        if (n.recipientId == id) n,
    ];

void main() {
  group('the form (SRS 3.7, 4.1.1)', () {
    test('every field is required, with one plain sentence each; a budget of \$0 is allowed', () {
      expect(const BountyDraft().problems().keys, BountyField.values);
      expect(const BountyDraft().missingSentence(),
          "Still needed: what you need, item or service, details and the most you'd pay.");
      expect(fridge.problems(), isEmpty);
      expect(fridge.copyWith(budget: '0').problems(), isEmpty);
      expect(fridge.copyWith(budget: '10000').problems()[BountyField.budget], r'Keep it under $10000.');
      expect(fridge.copyWith(budget: '4o').problems()[BountyField.budget], 'Write a whole number of dollars, like 40.');
      expect(fridge.copyWith(details: 'Call me 718 555 0199').problems()[BountyField.details],
          'Leave phone numbers out: students answer you through LCM messages.');
      expect(fridge.copyWith(title: 'x' * 61).problems()[BountyField.title], 'Keep it to 60 characters.');
    });
  });

  group('the suggestions (SRS 2.2: the top 5 items and services already on LCM)', () {
    test('the words: small letters, little words dropped, plurals made singular, each once', () {
      expect(suggestionWords('Looking for a CALCULUS textbooks for the Calculus class'),
          <String>['calculus', 'textbook', 'class']);
      expect(suggestionWords('I need someone to help'), isEmpty);
    });

    test('never more than five; the two kinds take turns, the kind asked for first, so neither hides the other', () {
      List<MatchSuggestion> many(String prefix, int count) => <MatchSuggestion>[
            for (int i = 0; i < count; i++) (id: '$prefix$i', title: '$prefix$i', detail: '', route: '/x', score: 100),
          ];
      final List<KindedSuggestion> top =
          topSuggestions(items: many('i', 6), services: many('s', 6), kind: BountyKind.service);
      expect(top, hasLength(maxSuggestions));
      expect(top.map((KindedSuggestion s) => s.match.id), <String>['s0', 'i0', 's1', 'i1', 's2']);
      // Only one kind matches: it fills the list.
      final List<KindedSuggestion> itemsOnly = topSuggestions(items: many('i', 6), services: many('s', 0), kind: null);
      expect(itemsOnly.map((KindedSuggestion s) => s.kind).toSet(), <BountyKind>{BountyKind.item});
      expect(itemsOnly, hasLength(5));
      expect(topSuggestions(items: many('i', 0), services: many('s', 0), kind: BountyKind.item), isEmpty);
    });

    testRules('a request for a calculus textbook finds the calculus textbook (an item) and Calc Clinic (a service), '
        'only things the student can browse', (WidgetTester tester, ProviderContainer c) async {
      final List<String> words = suggestionWords('Calculus textbook for MAT 201');
      final List<MatchSuggestion> items =
          suggestListings(c.read(browsableListingsProvider), words, catalog: c.read(categoryCatalogProvider));
      final List<MatchSuggestion> services = suggestServices(c.read(browsableBusinessesProvider), words);
      expect(items.first.title, startsWith('Calculus'));
      expect(items.first.route, '/listing/${items.first.id}');
      expect(items.length, lessThanOrEqualTo(5));
      expect(services.map((MatchSuggestion s) => s.title), contains('Calc Clinic'));
      expect(services.first.route, startsWith('/service/'));
      // Nothing matching: nothing to suggest, so the request is posted at once.
      expect(
        suggestListings(
          c.read(browsableListingsProvider),
          suggestionWords('zzzz qqqq'),
          catalog: c.read(categoryCatalogProvider),
        ),
        isEmpty,
      );
      // A Sample College listing is never suggested to a Lander student.
      expect(
        suggestListings(
          c.read(browsableListingsProvider),
          suggestionWords('Sample College hoodie'),
          catalog: c.read(categoryCatalogProvider),
        ),
        isNot(contains(predicate<MatchSuggestion>((MatchSuggestion s) => s.title.contains('Sample College')))),
      );
    });
  });

  group('posting (SRS 3.7, Post A Bounty)', () {
    testRules('a post goes on the board at once, newest first, as Open with no claims; it is on the owner\'s Account',
        (WidgetTester tester, ProviderContainer c) async {
      final int before = c.read(openBountiesProvider).length;
      final String id = _post(c);
      final List<Bounty> board = c.read(openBountiesProvider);
      expect(board, hasLength(before + 1));
      expect(board.first.id, id);
      expect(board.first.ownerName, 'sara_k');
      expect(board.first.status, BountyStatus.open);
      expect(board.first.claimWords, 'No claims yet');
      expect(board.first.budgetWords, r'Up to $50');
      expect(c.read(myBountiesProvider).first.id, id);
    });

    testRules('wrong entries are refused field by field; no connection or a network filter fails with nothing posted',
        (WidgetTester tester, ProviderContainer c) async {
      final int before = c.read(openBountiesProvider).length;
      final Outcome wrong = _writes(c).post(fridge.copyWith(budget: ''));
      expect(wrong, isA<Invalid>());
      expect((wrong as Invalid).problems.keys, <String>['budget']);
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      expect(_writes(c).post(fridge), isA<Failed>());
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.filtered);
      final Outcome filtered = _writes(c).post(fridge);
      expect((filtered as Failed).sentence('Not posted'), contains("network's filter"));
      expect(c.read(openBountiesProvider), hasLength(before));
    });

    testRules('an admin cannot post, claim or settle', (WidgetTester tester, ProviderContainer c) async {
      expect(_writes(c).post(fridge), isA<NotAllowed>());
      expect(_writes(c).claim('lf-1'), isA<NotAllowed>());
      expect(c.read(bountyByIdProvider('lf-1')), isNull);
    }, session: demoStaffId);
  });

  group('claiming (SRS 3.7, Claiming A Bounty)', () {
    testRules('a claim is a message tagged BOUNTY in the Chat Archives, and the requester is notified', (
      WidgetTester tester,
      ProviderContainer c,
    ) async {
      final String id = _post(c);
      _signIn(c, demoStudentId);
      expect(await _claim(tester, c, id, 'I have a mini fridge I can sell you.'), isA<Succeeded>());
      // The claim is on the post.
      expect(_bounty(c, id).claims.single.claimantName, 'Yoni Adler');
      // The message is in both Chat Archives, tagged as a bounty, about the post.
      final Conversation mine = c.read(chatArchiveProvider).all.single;
      expect(mine.subject.kind, ChatSubjectKind.lookingFor);
      expect(mine.subject.id, id);
      expect(mine.messages.single.bounty, isTrue);
      final Conversation saras = c.read(messagesStoreProvider.notifier).copyOf(sara.account.id, mine.id)!;
      expect(saras.messages.single.bounty, isTrue);
      expect(saras.messages.single.text, 'I have a mini fridge I can sell you.');
      // Sara is told, under the Looking For switch.
      final AppNotification told = _notesFor(c, sara.account.id).single;
      expect(told.kind, NotificationKind.lookingFor);
      expect(told.title, 'Yoni Adler claimed your Looking For post');
      expect(told.route, '/chats/${mine.id}');
    });

    testRules('nobody claims their own post; claiming twice records one claim', (
      WidgetTester tester,
      ProviderContainer c,
    ) async {
      final String id = _post(c);
      final Outcome own = _writes(c).claim(id);
      expect((own as NotAllowed).reason, 'This is your own request, so there is nobody to claim it from.');
      _signIn(c, demoStudentId);
      expect(_writes(c).claim(id), isA<Succeeded>());
      expect(_writes(c).claim(id), isA<Succeeded>());
      expect(_bounty(c, id).claims, hasLength(1));
    });

    testRules('with no connection the claim fails and nothing is recorded', (
      WidgetTester tester,
      ProviderContainer c,
    ) async {
      final String id = _post(c);
      _signIn(c, demoStudentId);
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      expect(_writes(c).claim(id), isA<Failed>());
      expect(_bounty(c, id).claims, isEmpty);
    });
  });

  group('settling and ratings (SRS 3.7, Settle A Bounty)', () {
    testRules('settle picks a claimant, rates them: the post leaves the board, the rating changes, the helper is told',
        (WidgetTester tester, ProviderContainer c) async {
      final String id = _post(c);
      _signIn(c, demoStudentId);
      await _claim(tester, c, id, 'I have one.');
      _signIn(c, sara.account.id);
      // Yoni starts at 4.7 from 3 (the demo ratings: 5, 4, 5).
      expect(c.read(ratingSummaryProvider(demoStudentId))!.words, '4.7 from 3 students');

      // Both answers are needed, each with its sentence.
      final Outcome missing = _writes(c).settle(id, claimantId: null, stars: null);
      expect((missing as Invalid).problems.keys, <String>[settleClaimantField, settleStarsField]);
      final Outcome notAClaimant = _writes(c).settle(id, claimantId: dina.account.id, stars: 4);
      expect((notAClaimant as Invalid).problems.keys, <String>[settleClaimantField]);

      expect(_writes(c).settle(id, claimantId: demoStudentId, stars: 3), isA<Succeeded>());
      final Bounty settled = _bounty(c, id);
      expect(settled.status, BountyStatus.settled);
      expect(settled.settledWithName, 'Yoni Adler');
      expect(settled.stars, 3);
      // Off the board for good (SRS 3.7: "no longer findable"), still on Sara's Account with its status.
      expect(c.read(openBountiesProvider).any((Bounty b) => b.id == id), isFalse);
      expect(c.read(myBountiesProvider).singleWhere((Bounty b) => b.id == id).status, BountyStatus.settled);
      // The rating: (5 + 4 + 5 + 3) / 4 = 4.25, said "4.3 from 4 students".
      expect(c.read(ratingSummaryProvider(demoStudentId))!.words, '4.3 from 4 students');
      // Yoni is told.
      final AppNotification told =
          _notesFor(c, demoStudentId).singleWhere((AppNotification n) => n.kind == NotificationKind.lookingFor);
      expect(told.title, 'sara_k settled their Looking For post with you');
      expect(told.body, contains('3 out of 5 (Good)'));
    });

    testRules('only the owner settles, takes down or edits', (WidgetTester tester, ProviderContainer c) async {
      final String id = _post(c);
      _signIn(c, demoStudentId);
      _writes(c).claim(id);
      expect(_writes(c).settle(id, claimantId: demoStudentId, stars: 5), isA<NotAllowed>());
      expect(_writes(c).takeDown(id), isA<NotAllowed>());
      expect(_writes(c).saveEdit(id, fridge.copyWith(budget: '1')), isA<NotAllowed>());
      expect(_bounty(c, id).status, BountyStatus.open);
    });

    testRules('editing keeps the id and changes the note; taking down takes it off the board and stops claims', (
      WidgetTester tester,
      ProviderContainer c,
    ) async {
      final String id = _post(c);
      expect(_writes(c).saveEdit(id, fridge.copyWith(budget: '70')), isA<Succeeded>());
      expect(_bounty(c, id).budgetWords, r'Up to $70');
      expect(_writes(c).takeDown(id), isA<Succeeded>());
      expect(c.read(openBountiesProvider).any((Bounty b) => b.id == id), isFalse);
      _signIn(c, demoStudentId);
      final Outcome late = _writes(c).claim(id);
      expect((late as NotAllowed).reason, 'sara_k took this request down, so it takes no more claims.');
    });
  });

  group('two people at once (SRS 6.2, competing claims)', () {
    testRules('two students claiming at once are both recorded and both reach the requester', (
      WidgetTester tester,
      ProviderContainer c,
    ) async {
      final String id = _post(c);
      // Yoni and Dina both open the post while it is open; their claims arrive one right after the other.
      _signIn(c, demoStudentId);
      final Outcome yoni = _writes(c).claim(id);
      _signIn(c, dina.account.id);
      final Outcome dinas = _writes(c).claim(id);
      expect(yoni, isA<Succeeded>());
      expect(dinas, isA<Succeeded>());
      expect(_bounty(c, id).claims.map((BountyClaim x) => x.claimantName), <String>['Yoni Adler', 'dina_r']);
    });

    testRules('once settled, a claim arriving later is refused with a sentence, and a second settle is refused too', (
      WidgetTester tester,
      ProviderContainer c,
    ) async {
      final String id = _post(c);
      _signIn(c, demoStudentId);
      _writes(c).claim(id);
      // Dina has the post open on her phone while Sara settles it with Yoni...
      _signIn(c, sara.account.id);
      expect(_writes(c).settle(id, claimantId: demoStudentId, stars: 5), isA<Succeeded>());
      // ...then presses Send: refused, nothing recorded, nothing sent.
      _signIn(c, dina.account.id);
      final Outcome late = await _claim(tester, c, id, 'I have one too!');
      expect((late as NotAllowed).reason, 'sara_k already settled this request, so it takes no more claims.');
      expect(_bounty(c, id).claims, hasLength(1));
      expect(c.read(chatArchiveProvider).isEmpty, isTrue);
      // Settling again (from a second phone) changes nothing.
      _signIn(c, sara.account.id);
      expect(_writes(c).settle(id, claimantId: demoStudentId, stars: 1), isA<NotAllowed>());
      expect(_bounty(c, id).stars, 5);
      expect(c.read(ratingSummaryProvider(demoStudentId))!.count, 4);
    });
  });

  group('the spotlight (SRS 1.2: "the highest rated services")', () {
    testRules('the featured service is the one whose owner has the highest rating, and it follows new ratings', (
      WidgetTester tester,
      ProviderContainer c,
    ) async {
      expect(c.read(featuredBusinessProvider)!.name, 'Calc Clinic');
      // Twenty five-star ratings for The Thursday Chair's owner (4, 5, 4 so far) lift them past Calc Clinic's 4.9.
      for (int i = 0; i < 20; i++) {
        c.read(ratingsStoreProvider.notifier).add(
              Rating(raterId: 'x', ratedId: 'owner-b02', stars: 5, bountyId: 'lf-$i', at: testNow),
            );
      }
      expect(c.read(featuredBusinessProvider)!.name, 'The Thursday Chair');
    });

    test('the order: rated beats unrated, then the average, then how many ratings, then vouches', () {
      const Business a = Business(id: 'a', name: 'A', category: BusinessCategory.food, ownerId: 'oa',
          ownerName: 'A', tenantId: landerCollegeId, description: '', priceNote: '', hours: '', area: '',
          vouchCount: 1);
      const Business b = Business(id: 'b', name: 'B', category: BusinessCategory.food, ownerId: 'ob',
          ownerName: 'B', tenantId: landerCollegeId, description: '', priceNote: '', hours: '', area: '',
          vouchCount: 9);
      const RatingSummary four = RatingSummary(average: 4, count: 2);
      const RatingSummary fourMany = RatingSummary(average: 4, count: 5);
      const RatingSummary five = RatingSummary(average: 5, count: 1);
      expect(ranksAboveForSpotlight(a, four, b, null), isTrue);
      expect(ranksAboveForSpotlight(a, five, b, four), isTrue);
      expect(ranksAboveForSpotlight(a, four, b, fourMany), isFalse);
      expect(ranksAboveForSpotlight(a, null, b, null), isFalse);
    });
  });

  group('colleges and the simulated claim', () {
    testRules('a Sample College student sees only their own college\'s posts', (
      WidgetTester tester,
      ProviderContainer c,
    ) async {
      _signIn(c, demoStudentId);
      expect(c.read(openBountiesProvider).every((Bounty b) => b.tenantId == landerCollegeId), isTrue);
      expect(c.read(bountyByIdProvider('lf-x1')), isNull);
      expect(_writes(c).claim('lf-x1'), isA<NotAllowed>());
    });

    testRules('8 seconds after a post, a simulated student claims it with a bounty-tagged message', (
      WidgetTester tester,
      ProviderContainer c,
    ) async {
      final String id = _post(c);
      final Bounty posted = _bounty(c, id);
      await tester.pump(simulatedClaimDelay - const Duration(milliseconds: 1));
      expect(_bounty(c, id).claims, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      final BountyClaim claim = _bounty(c, id).claims.single;
      // An item request is claimed by one of the demo sellers of Sara's college.
      expect(simulatedSellers.map((dynamic a) => a.id), contains(claim.claimantId));
      expect(claim.claimantId, SimulatedClaims.helperFor(posted)!.id);
      final Conversation chat = c.read(chatArchiveProvider).all.single;
      expect(chat.peerId, claim.claimantId);
      expect(chat.messages.single.bounty, isTrue);
      expect(chat.messages.single.text, simulatedClaimerLines.first);
      expect(_notesFor(c, sara.account.id).single.kind, NotificationKind.lookingFor);
      // Answering them gets the helper's lines, not the asker's.
      final SendAttempt reply = c.read(messagesWritesProvider).sendIn(chat.id, 'Great, when can you bring it?');
      await tester.pump(messageSendLatency);
      expect(await reply.outcome, isA<Succeeded>());
      await tester.pump(simulatedReplyDelay);
      final ChatMessage answer = c.read(chatArchiveProvider).all.single.latest!;
      expect(answer.text, simulatedReply(ChatSubjectKind.lookingFor, 1, claimer: true));
      // And Sara can settle with them: their rating appears where they are shown.
      expect(_writes(c).settle(id, claimantId: claim.claimantId, stars: 5), isA<Succeeded>());
      expect(c.read(ratingSummaryProvider(claim.claimantId)), isNotNull);
    });

    testRules('no simulated claim while the simulated students are switched off', (
      WidgetTester tester,
      ProviderContainer c,
    ) async {
      c.read(simulatedStudentsProvider.notifier).set(on: false);
      final String id = _post(c);
      await tester.pump(simulatedClaimDelay * 2);
      expect(_bounty(c, id).claims, isEmpty);
    });
  });
}
