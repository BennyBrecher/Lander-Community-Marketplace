// Widget tests for the Items tab of Bookmarks (Saved until the SRS renamed it; one of two tabs since slice 3): what
// it shows, in what order, and what happens when a listing is un-bookmarked.
//
// The pretend phone is 440 x 956 with the clock frozen at noon on 29 September 2026 (pump_app.dart). The demo
// ids used: e1 (an auction, live at noon), t3 (a textbook), o1 (a free item), e3 (a fixed-price item).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/bookmarked_listings.dart';
import 'package:lcm/features/listings/presentation/bookmarked_items_tab.dart';

import '../../support/pump_app.dart';

/// Opens the app signed in with [ids] already saved (oldest first) and goes to the Saved tab.
Future<void> openSaved(WidgetTester tester, List<String> ids, {bool stillness = true}) async {
  await pumpApp(
    tester,
    signedIn: true,
    stillness: stillness,
    stored: <String, Object>{savedListingIdsKeyFor(demoStudentId): ids},
  );
  await tester.tap(tab('Bookmarks'));
  if (stillness) {
    await tester.pumpAndSettle();
  } else {
    await pumpFor(tester, const Duration(seconds: 1));
  }
}

Finder savedScroll() => find.descendant(of: find.byType(BookmarkedItemsTab), matching: find.byType(Scrollable)).first;

void main() {
  testOnPhone('with nothing saved: a drawn tile, one sentence, and one button that goes to Home', (
    WidgetTester tester,
  ) async {
    await openSaved(tester, const <String>[]);
    expect(find.byKey(const Key('saved-empty')), findsOneWidget);
    expect(find.text('No bookmarks yet'), findsOneWidget);
    expect(find.text('Tap the bookmark on any listing to keep it here.'), findsOneWidget);
    // The empty state is clear of the header and the tab bar.
    final Rect empty = tester.getRect(find.byKey(const Key('saved-empty')));
    expect(empty.top, greaterThan(phoneSafeTop + AppMetrics.headerHeight));
    expect(empty.bottom, lessThan(phoneSize.height - phoneSafeBottom - AppMetrics.contentBottomAllowance));
    // Review round 3: the group's middle is halfway between the soft edge under the top controls and the tab bar's
    // (956 - 100 = 856), not the middle of everything below the header. Since slice 3 the top controls end with the
    // Items | Services switch (the second row), so that edge is 184.
    const double headerEdge = phoneSafeTop +
        AppMetrics.headerHeight +
        AppMetrics.secondRowTopGap +
        AppMetrics.controlSize +
        AppMetrics.chromeFade;
    final double tabBarEdge = phoneSize.height - AppMetrics.contentBottomAllowance;
    expect(empty.center.dy, moreOrLessEquals((headerEdge + tabBarEdge) / 2, epsilon: 0.5));
    // And an empty page has nothing to scroll.
    expect(tester.state<ScrollableState>(savedScroll()).position.maxScrollExtent, 0);

    await tester.tap(find.text('Browse listings'));
    await tester.pumpAndSettle();
    expect(titlePill('Home'), findsOneWidget);
  });

  testOnPhone('the summary counts, the live auction is a ticket in its own section, the rest a grid', (
    WidgetTester tester,
  ) async {
    await openSaved(tester, const <String>['t3', 'e1', 'o1']);
    expect(find.text('3 bookmarked · 1 is an auction'), findsOneWidget);
    expect(find.byKey(const Key('saved-auctions')), findsOneWidget);
    expect(find.text('Auctions you are watching'), findsOneWidget);
    expect(find.text('Everything else'), findsOneWidget);
    // The auction is a ticket as wide as the page between its gutters.
    final Rect ticket = tester.getRect(find.byKey(const Key('card-saved-auctions-e1')));
    expect(ticket.width, AppCards.savedTicketWidth);
    expect(ticket.left, AppSpace.gutter);
    // The others are in the grid, newest saved first: o1 was saved last, so it comes first.
    final Rect o1 = tester.getRect(find.byKey(const Key('card-saved-o1')));
    final Rect t3 = tester.getRect(find.byKey(const Key('card-saved-t3')));
    expect(o1.left, lessThan(t3.left));
    // Every save disc here is ON (a filled bookmark).
    for (final String id in <String>['e1', 'o1', 't3']) {
      final String source = id == 'e1' ? 'saved-auctions' : 'saved';
      final Finder disc = find.byKey(Key('save-$source-$id'));
      expect(find.descendant(of: disc, matching: find.byIcon(AppIcons.savedOn)), findsOneWidget);
    }
    // Nothing from the businesses feature is on this page.
    expect(find.textContaining('Barber'), findsNothing);
    expect(find.byIcon(AppIcons.pinned), findsNothing);
  });

  testOnPhone('the sort control reorders the grid: Price puts the free item first', (WidgetTester tester) async {
    // e3 costs more than o1 (free); saved order is e3 then o1, so Recent shows o1 first already. Use t3 ($50)
    // and e3 to make the two orders differ: Recent = e3, t3; Price = t3 ($50) before e3 if e3 costs more.
    await openSaved(tester, const <String>['t3', 'e3']);
    final ProviderContainer c = containerOf(tester);
    final int t3Price = c.read(listingByIdProvider('t3'))!.currentPrice;
    final int e3Price = c.read(listingByIdProvider('e3'))!.currentPrice;
    expect(t3Price, isNot(e3Price), reason: 'the test needs two different prices');
    final String cheaper = t3Price < e3Price ? 't3' : 'e3';
    final String dearer = cheaper == 't3' ? 'e3' : 't3';

    // Recent: e3 (saved last) sits left of t3.
    expect(tester.getRect(find.byKey(const Key('card-saved-e3'))).left,
        lessThan(tester.getRect(find.byKey(const Key('card-saved-t3'))).left));

    await tester.tap(find.byKey(const Key('saved-sort-price')));
    await tester.pumpAndSettle();
    expect(c.read(savedSortProvider), SavedSort.price);
    expect(tester.getRect(find.byKey(Key('card-saved-$cheaper'))).left,
        lessThan(tester.getRect(find.byKey(Key('card-saved-$dearer'))).left));
  });

  testOnPhone('Ending soon puts the auction closing first at the top of its section', (WidgetTester tester) async {
    // e1 and p3 are both live auctions at noon; which ends first is read from the data, not assumed.
    await openSaved(tester, const <String>['e1', 'p3']);
    final ProviderContainer c = containerOf(tester);
    final Listing e1 = c.read(listingByIdProvider('e1'))!;
    final Listing p3 = c.read(listingByIdProvider('p3'))!;
    final String first = e1.auction!.endsAt.isBefore(p3.auction!.endsAt) ? 'e1' : 'p3';
    final String second = first == 'e1' ? 'p3' : 'e1';
    // Recent: p3 (saved last) sits above e1, whichever ends first.
    expect(tester.getRect(find.byKey(const Key('card-saved-auctions-p3'))).top,
        lessThan(tester.getRect(find.byKey(const Key('card-saved-auctions-e1'))).top));

    await tester.tap(find.byKey(const Key('saved-sort-endingSoon')));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(Key('card-saved-auctions-$first'))).top,
        lessThan(tester.getRect(find.byKey(Key('card-saved-auctions-$second'))).top));
  });

  testOnPhone('un-saving takes the card off the page, offers Undo in a toast, and Undo brings it back', (
    WidgetTester tester,
  ) async {
    await openSaved(tester, const <String>['t3', 'e1', 'o1']);
    await tester.tap(find.byKey(const Key('save-saved-o1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('card-saved-o1')), findsNothing);
    expect(find.text('2 bookmarked · 1 is an auction'), findsOneWidget);
    expect(find.byKey(const Key('toast')), findsOneWidget);
    expect(find.text('Removed from Bookmarks'), findsOneWidget);
    expect(containerOf(tester).read(savedListingIdsProvider), isNot(contains('o1')));

    await tester.tap(find.byKey(const Key('toast-action')));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(savedListingIdsProvider), contains('o1'));
    expect(find.byKey(const Key('card-saved-o1')), findsOneWidget);
    expect(find.text('3 bookmarked · 1 is an auction'), findsOneWidget);
    expect(find.byKey(const Key('toast')), findsNothing);
  });

  testOnPhone('with motion on, the card fades before it goes, and the toast stays four seconds', (
    WidgetTester tester,
  ) async {
    await openSaved(tester, const <String>['t3', 'o1'], stillness: false);
    await tester.tap(find.byKey(const Key('save-saved-o1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // Half-way through the fade the card is still there, going see-through.
    final Finder card = find.byKey(const Key('card-saved-o1'));
    expect(card, findsOneWidget);
    final AnimatedOpacity fading = tester.widget<AnimatedOpacity>(
      find.ancestor(of: card, matching: find.byType(AnimatedOpacity)).first,
    );
    expect(fading.opacity, 0);
    await pumpFor(tester, const Duration(milliseconds: 400));
    expect(card, findsNothing);
    expect(find.byKey(const Key('toast')), findsOneWidget);
    await pumpFor(tester, const Duration(seconds: 3));
    expect(find.byKey(const Key('toast')), findsOneWidget);
    await pumpFor(tester, const Duration(seconds: 2));
    expect(find.byKey(const Key('toast')), findsNothing);
  });

  testOnPhone('un-saving the last listing shows the empty state', (WidgetTester tester) async {
    await openSaved(tester, const <String>['t3']);
    await tester.tap(find.byKey(const Key('save-saved-t3')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('saved-empty')), findsOneWidget);
  });

  testOnPhone('at 200 % text nothing overflows and the last card clears the tab bar', (WidgetTester tester) async {
    await openSaved(tester, const <String>['t3', 'e1', 'o1', 'e3']);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.byKey(const Key('card-saved-t3')), 300, scrollable: savedScroll());
    await tester.drag(savedScroll(), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final Rect last = tester.getRect(find.byKey(const Key('card-saved-t3')));
    expect(last.bottom, lessThanOrEqualTo(phoneSize.height - phoneSafeBottom - AppMetrics.tabBarHeight - AppMetrics.tabBarBottomGap));
  });
}
