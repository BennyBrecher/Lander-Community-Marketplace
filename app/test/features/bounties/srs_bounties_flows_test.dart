// Widget tests for SRS slice 5 through the app: the Bounty Board (SRS 2.2: notes on a corkboard), posting with the
// suggestions step (SRS 2.2, 3.7), claiming (SRS 3.7: a BOUNTY-tagged message, the requester notified), settling
// with a rating (SRS 3.7: off the board, the new rating shown), the Account requests section (SRS 4.1.4) and the
// ratings where people are shown.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/account/presentation/account_screen.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/simulated_claims.dart';
import 'package:lcm/features/bounties/presentation/bounty_detail.dart';
import 'package:lcm/features/bounties/presentation/post_bounty_screen.dart';
import 'package:lcm/features/bounties/presentation/settle_bounty_screen.dart';
import 'package:lcm/features/businesses/presentation/business_flyer.dart';
import 'package:lcm/features/listings/presentation/listing_detail_screen.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/messages/presentation/conversation_screen.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';

import '../../support/pump_app.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import '../../support/practice_sales.dart';

ProviderContainer _c(WidgetTester tester) => containerOf(tester);

/// Scrolls [target] to the middle of its page (not to the top edge, where the glass header would take the tap).
Future<void> _show(WidgetTester tester, Finder target) async {
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  await _show(tester, find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// Opens [address] over whatever is showing, the way a tap would.
Future<void> _open(WidgetTester tester, String address) async {
  _c(tester).read(appRouterProvider).push(address);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String key, String text) async {
  await _show(tester, find.byKey(Key(key)));
  await tester.enterText(find.descendant(of: find.byKey(Key(key)), matching: find.byType(EditableText)), text);
  await tester.pumpAndSettle();
}

/// Fills the Looking For form with a request for [title], [details] and [budget], filed under [category].
Future<void> _fill(
  WidgetTester tester, {
  required String title,
  required String details,
  String budget = '40',
  String category = 'other',
}) async {
  await _type(tester, 'bounty-title', title);
  await _tapKey(tester, category == 'barber-grooming' ? 'bounty-kind-service' : 'bounty-kind-item');
  await pickBountyCategory(tester, category);
  await _type(tester, 'bounty-details', details);
  await _type(tester, 'bounty-budget', budget);
}

/// The Bounty Board tab, scrolled to its top.
Future<void> _openBoard(WidgetTester tester) async {
  await tester.tap(tab('Looking For'));
  await tester.pumpAndSettle();
}

void main() {
  testOnPhone('the board: a masthead, the post card, one sticky note per open request of the college, each with its '
      'summary and status; the chips narrow it to items or services', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    await _openBoard(tester);
    expect(find.text('THE BOUNTY BOARD'), findsOneWidget);
    expect(find.byKey(const Key('bounty-post')), findsOneWidget);
    final List<Bounty> open = _c(tester).read(openBountiesProvider);
    // lf-7: Avi Lerner's white bookshelf, which the demo student answered (the practice sales, 2026-12-20).
    expect(open.map((Bounty b) => b.id), <String>['lf-1', 'lf-2', 'lf-3', 'lf-4', 'lf-5', 'lf-6', 'lf-7']);
    // A note reads as one sentence with its status (SRS 4.1.3).
    expect(find.bySemanticsLabel(RegExp(r'^Looking for: Hem two pairs of pants\. Service\..*Open, No claims yet\.$')),
        findsOneWidget);
    expect(find.text('Open · No claims yet'), findsWidgets);
    // Sample College's requests are not on Lander's board.
    expect(find.byKey(const Key('bounty-note-lf-x1')), findsNothing);
    // Items only.
    await _tapKey(tester, 'bounty-chip-items');
    expect(find.byKey(const Key('bounty-note-lf-2')), findsOneWidget);
    expect(find.byKey(const Key('bounty-note-lf-1')), findsNothing);
    await _tapKey(tester, 'bounty-chip-services');
    expect(find.byKey(const Key('bounty-note-lf-1')), findsOneWidget);
    expect(find.byKey(const Key('bounty-note-lf-2')), findsNothing);
  });

  testOnPhone('posting: Confirm with nothing filled names each field; filled in, LCM first shows up to five things '
      'already listed; Post anyway puts the note on the board, newest first', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    _c(tester).read(simulatedStudentsProvider.notifier).set(on: false);
    await _openBoard(tester);
    await _tapKey(tester, 'bounty-post');
    expect(find.byType(PostBountyScreen), findsOneWidget);
    expect(find.textContaining('Required', findRichText: true), findsNWidgets(5));

    await _tapKey(tester, 'bounty-submit');
    for (final String field in <String>['title', 'kind', 'details', 'budget']) {
      expect(find.byKey(Key('bounty-error-$field')), findsOneWidget, reason: field);
    }
    expect(find.text('Fix the 4 fields marked in red. Everything else you typed is kept.'), findsOneWidget);

    // (Until 2026-12-17 this asked for a "Calculus textbook" and was offered Calc Clinic too, on the one shared word.
    // Under the strict rule a thing's title must hold most of the request title's words: here the title's one
    // meaningful word, "calculus", is in both.)
    await _fill(tester, title: 'Help with calculus', details: 'For MAT 201 this semester, any edition is fine.',
        category: 'textbooks');
    await _tapKey(tester, 'bounty-submit');
    // The suggestions step: never more than five. By the word rule only what is in the request's category is read, as on
    // the server: the calculus textbook, and not Calc Clinic.
    expect(find.byKey(const Key('bounty-suggestions')), findsOneWidget);
    expect(find.text('Is it already on LCM?'), findsOneWidget);
    final int shown = find.byWidgetPredicate((Widget w) => w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith('suggestion-')).evaluate().length;
    expect(shown, inInclusiveRange(1, 5));
    expect(find.byKey(const Key('suggestion-service-b20')), findsNothing);
    expect(find.textContaining('Calculus: Early Transcendentals'), findsOneWidget);
    await _tapKey(tester, 'bounty-post-anyway');

    expect(find.text(bountyPostedWords), findsOneWidget);
    expect(find.byType(PostBountyScreen), findsNothing);
    final Bounty mine = _c(tester).read(openBountiesProvider).first;
    expect(mine.title, 'Help with calculus');
    expect(find.byKey(Key('bounty-note-${mine.id}')), findsOneWidget);
    expect(find.text('Your request · No claims yet'), findsOneWidget);
  });

  testOnPhone('a request nothing matches is posted at once; a suggestion opens its page and the form keeps the words', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    _c(tester).read(simulatedStudentsProvider.notifier).set(on: false);
    await _openBoard(tester);
    await _tapKey(tester, 'bounty-post');
    await _fill(tester, title: 'Shofar for Elul', details: "A ram's horn that is kosher.", budget: '0');
    await _tapKey(tester, 'bounty-submit');
    expect(find.byKey(const Key('bounty-suggestions')), findsNothing);
    expect(find.text(bountyPostedWords), findsOneWidget);
    expect(_c(tester).read(openBountiesProvider).first.budgetWords, 'Hoping for free');

    // (Until 2026-12-17 this asked for a "Haircut before Shabbos" and was offered The Thursday Chair because its
    // DESCRIPTION says "Shabbos". The strict rule reads a service's name and kind only: "The Thursday Chair", Barbers.)
    await _tapKey(tester, 'bounty-post');
    await _fill(tester, title: 'A barber for Thursday', details: 'A fade, at night if possible.',
        category: 'barber-grooming');
    await _tapKey(tester, 'bounty-submit');
    expect(find.byKey(const Key('bounty-suggestions')), findsOneWidget);
    await _tapKey(tester, 'suggestion-service-b02');
    expect(find.byType(BusinessFlyer), findsOneWidget);
    await _tapKey(tester, 'flyer-close');
    // Back on the form, with everything typed.
    expect(find.byType(PostBountyScreen), findsOneWidget);
    expect(find.text('A barber for Thursday'), findsOneWidget);
  });

  testOnPhone('claiming: Claim Bounty opens the message sheet; the message is tagged Bounty in the chat, about the '
      'request; the note then counts the claim', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    _c(tester).read(simulatedStudentsProvider.notifier).set(on: false);
    await _open(tester, RoutePaths.bounty('lf-3'));
    expect(find.byType(BountyDetail), findsOneWidget);
    expect(find.byKey(const Key('bounty-settle')), findsNothing);
    await _tapKey(tester, 'bounty-claim');
    expect(find.text('Claim Bounty'), findsWidgets);
    expect(find.text('Looking For · Hem two pairs of pants'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('message-box')), 'I can hem them Thursday.');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('message-send')));
    await tester.pump(messageSendLatency);
    await tester.pumpAndSettle();
    expect(find.text('Claim sent'), findsOneWidget);
    await _tapKey(tester, 'sheet-open-chat');
    expect(find.byType(ConversationScreen), findsOneWidget);
    expect(find.text('Bounty'), findsOneWidget);
    expect(find.text('Looking For · Hem two pairs of pants'), findsOneWidget);
    expect(_c(tester).read(openBountiesProvider).singleWhere((Bounty b) => b.id == 'lf-3').claimWords, '1 claim');
    // The request now says you claimed it, with the way back to the chat.
    await _tapKey(tester, 'chat-subject');
    expect(find.byKey(const Key('bounty-detail-claimed')), findsOneWidget);
    expect(find.byKey(const Key('bounty-open-chat')), findsOneWidget);
    expect(find.byKey(const Key('bounty-claim')), findsNothing);
  });

  testOnPhone('your own request: a simulated student claims it 8 seconds later and you are told; Settle Bounty picks '
      'them and rates them; the note leaves the board, Account says Settled, and their new rating shows in the chat', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    await _openBoard(tester);
    await _tapKey(tester, 'bounty-post');
    await _fill(tester, title: 'Shofar for Elul', details: "A ram's horn that is kosher.");
    await _tapKey(tester, 'bounty-submit');
    final Bounty mine = _c(tester).read(openBountiesProvider).first;
    final String helperId = SimulatedClaims.helperFor(mine)!.id;
    final String helperName = SimulatedClaims.helperFor(mine)!.displayName;
    final RatingSummary? before = _c(tester).read(ratingSummaryProvider(helperId));

    await tester.pump(simulatedClaimDelay);
    await tester.pumpAndSettle();
    expect(find.text('$helperName claimed your Looking For\u00A0post'), findsOneWidget); // the banner
    expect(_c(tester).read(openBountiesProvider).first.claims.single.claimantId, helperId);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    // Your own request offers Settle Bounty, never Claim Bounty.
    await _open(tester, RoutePaths.bounty(mine.id));
    expect(find.byKey(const Key('bounty-claim')), findsNothing);
    expect(find.text('Claimed by $helperName.'), findsOneWidget);
    await _tapKey(tester, 'bounty-settle');
    expect(find.byType(SettleBountyScreen), findsOneWidget);
    // Settle with nothing chosen: each question says what is missing.
    await _tapKey(tester, 'settle-submit');
    expect(find.byKey(const Key('settle-error-claimant')), findsOneWidget);
    expect(find.byKey(const Key('settle-error-stars')), findsOneWidget);
    await _tapKey(tester, 'settle-claimant-$helperId');
    expect(find.text('How did $helperName do?'.toUpperCase()), findsOneWidget);
    await _tapKey(tester, 'settle-star-4');
    expect(find.text('4 stars, Very good'), findsOneWidget);
    // The page says the chosen student sees the rating and knows it is from the requester.
    expect(find.text('$helperName will see this rating and know it is from you. Be fair: other students go by ratings '
        'when they\u00A0choose.'), findsOneWidget);
    await _tapKey(tester, 'settle-submit');

    final RatingSummary after = _c(tester).read(ratingSummaryProvider(helperId))!;
    expect(after.count, (before?.count ?? 0) + 1);
    expect(find.textContaining('Settled with $helperName. Their rating is now ${after.words}.'), findsOneWidget);
    // Off the board; the request itself says it is settled.
    expect(_c(tester).read(openBountiesProvider).any((Bounty b) => b.id == mine.id), isFalse);
    expect(find.byKey(const Key('bounty-detail-closed')), findsOneWidget);
    await _tapKey(tester, 'bounty-close');
    expect(find.byKey(Key('bounty-note-${mine.id}')), findsNothing);

    // Account: the request with its status.
    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(Key('account-request-status-${mine.id}')),
      300,
      scrollable: find.descendant(of: find.byType(AccountScreen), matching: find.byType(Scrollable)).first,
    );
    expect(find.descendant(of: find.byKey(Key('account-request-${mine.id}')), matching: find.text('Settled')),
        findsOneWidget);
    expect(find.text('Settled with $helperName. You gave 4 stars, Very good.'), findsOneWidget);
    await _tapKey(tester, 'page-back');

    // The chat with them shows their new rating at the top.
    final String chatId = _c(tester).read(chatArchiveProvider).all.single.id;
    await _open(tester, RoutePaths.chat(chatId));
    expect(find.byKey(const Key('chat-peer-rating')), findsOneWidget);
    expect(find.text('$helperName · ${after.words}'), findsOneWidget);
  });

  testOnPhone('Account lists your requests; Take down asks again, then the note leaves the board', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    _c(tester).read(simulatedStudentsProvider.notifier).set(on: false);
    await _openBoard(tester);
    await _tapKey(tester, 'bounty-post');
    await _fill(tester, title: 'Shofar for Elul', details: "A ram's horn that is kosher.");
    await _tapKey(tester, 'bounty-submit');
    final String id = _c(tester).read(openBountiesProvider).first.id;
    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    final Finder scroll = find.descendant(of: find.byType(AccountScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.byKey(Key('account-request-take-down-$id')), 300, scrollable: scroll);
    await tester.pumpAndSettle();
    expect(find.byKey(Key('account-request-settle-$id')), findsNothing, reason: 'no claims yet: nothing to settle');
    expect(find.text('On the Bounty Board until 29 Oct 2026. No claims yet.'), findsOneWidget);
    await _tapKey(tester, 'account-request-take-down-$id');
    expect(find.text('Take down “Shofar for Elul”?'), findsOneWidget);
    await _tapKey(tester, 'bounty-take-down-confirm');
    expect(find.text('Taken down. It is off the Bounty Board.'), findsWidgets);
    expect(_c(tester).read(openBountiesProvider).any((Bounty b) => b.id == id), isFalse);
  });

  testOnPhone('ratings show where people are: the seller panel and the Account page', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    // Moshe Kaplowitz (s1) sells the desk lamp p2; his demo ratings are 5, 5, 4.
    await _open(tester, RoutePaths.listing('p2'));
    expect(find.byType(ListingDetailScreen), findsWidgets);
    await tester.scrollUntilVisible(find.byKey(const Key('detail-seller-rating')), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('4.7 from 3 students'), findsOneWidget);
    expect(find.bySemanticsLabel('Rated 4.7 out of 5 by 3 students'), findsOneWidget);
    await _tapKey(tester, 'page-back');
    // Yoni's own Account shows his.
    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('account-rating')), matching: find.text('4.7 from 3 students')),
        findsOneWidget);
  });

  testOnPhone('Settings has a switch for replies to Looking For posts', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    expect(NotificationKind.values, contains(NotificationKind.lookingFor));
    await tester.tap(find.byKey(const Key('shell-settings')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('settings-notify-lookingFor')), 200,
        scrollable: find.byType(Scrollable).first);
    // Export F (2026-12-27): the switch is named "Looking For" (it was "Replies to my Looking For posts"), because it
    // now also covers matches, a post about to end and meals given while a request for one is open.
    expect(
      find.descendant(of: find.byKey(const Key('settings-notify-lookingFor')), matching: find.text('Looking For')),
      findsOneWidget,
    );
    expect(find.text('Replies to my Looking For posts'), findsNothing);
  });
}
