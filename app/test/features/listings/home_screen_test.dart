// Widget tests for the Home tab: the whiteboard's order, the cards, saving, live search, the filters sheet.
//
// The pretend phone is 440 x 956 with the clock frozen at noon on 29 September 2026 (see pump_app.dart), so a
// countdown such as "3h 6m" reads the same on every run.
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/section_header.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_filters.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/filters_sheet.dart';
import 'package:lcm/features/listings/presentation/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/pump_app.dart';

/// The vertical scroll view of the Home tab (the rails inside it scroll sideways and are found separately).
Finder homeScroll() => find.descendant(of: find.byType(HomeScreen), matching: find.byType(Scrollable)).first;

/// Scrolls Home until [target] is on the screen.
Future<void> scrollHomeTo(WidgetTester tester, Finder target) =>
    tester.scrollUntilVisible(target, 300, scrollable: homeScroll());

/// The text box inside the glass search field.
Finder searchBox() =>
    find.descendant(of: find.byKey(const Key('home-search-field')), matching: find.byType(EditableText));

/// Scrolls the filters sheet until [target] is on the screen (the sheet's chips are built as they come into view).
Future<void> scrollSheetTo(WidgetTester tester, Finder target) => tester.scrollUntilVisible(
      target,
      150,
      scrollable: find.descendant(of: find.byType(FiltersSheet), matching: find.byType(Scrollable)).first,
    );

Future<void> search(WidgetTester tester, String text) async {
  await tester.enterText(searchBox(), text);
  await tester.pumpAndSettle();
}

void main() {
  testOnPhone('Home is the whiteboard: filters, a search field, the magnifier outside it, then the rows in order', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    // The second row of controls, left to right.
    final Rect filters = tester.getRect(find.byKey(const Key('home-filters')));
    final Rect field = tester.getRect(find.byKey(const Key('home-search-field')));
    final Rect magnifier = tester.getRect(find.byKey(const Key('home-search-button')));
    expect(filters.left, AppSpace.chromeInset);
    expect(filters.right, lessThan(field.left));
    expect(field.right, lessThan(magnifier.left));
    expect(magnifier.right, phoneSize.width - AppSpace.chromeInset);
    expect(find.text('Search listings'), findsOneWidget);

    // The rows, numbered, in Benny's words. Rows are built as they scroll into view, so scroll to each.
    const List<(String, String)> expected = <(String, String)>[
      ('history', 'Recommended based on history'),
      ('major', 'Recommended based on major'),
      ('auctions', 'Bids ending soon'),
      ('textbooks', 'Textbooks & course materials'),
      ('electronics', 'Electronics'),
    ];
    for (int i = 0; i < expected.length; i++) {
      final (String id, String title) = expected[i];
      final Finder row = find.byKey(Key('home-row-$id'));
      await scrollHomeTo(tester, row);
      expect(find.descendant(of: row, matching: find.text(title)), findsOneWidget);
      final SectionHeader header = tester.widget(find.descendant(of: row, matching: find.byType(SectionHeader)));
      expect(header.kicker, startsWith('0${i + 1} · '));
      expect(header.kicker!.length, lessThanOrEqualTo(SectionHeader.kickerMaxLength));
    }
    expect(find.text('03 · 7 LIVE AUCTIONS'), findsOneWidget);
    expect(find.text('Live'), findsOneWidget);
  });

  testOnPhone('the shell\'s TEMPORARY content is gone from Home', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    expect(find.textContaining('TEMPORARY'), findsNothing);
    expect(find.textContaining('Placeholder'), findsNothing);
    expect(find.textContaining('demo data'), findsNothing);
  });

  testOnPhone('every card shows a bookmark, a price in ink, and the whole title or whole words of it', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    final Finder card = find.byKey(const Key('card-history-e7'));
    expect(find.descendant(of: card, matching: find.byIcon(AppIcons.savedOff)), findsOneWidget);
    expect(find.descendant(of: card, matching: find.byIcon(Icons.favorite)), findsNothing);
    final Text price = tester.widget(find.descendant(of: card, matching: find.text('\$15')));
    expect(price.style!.color, AppColors.ink);
    // A title that does not fit is cut between words, never inside one: what is shown is the start of the
    // title up to a space, then "…".
    const String title = 'USB-C hub with HDMI + SD reader';
    final Iterable<String> texts = find
        .descendant(of: card, matching: find.byType(Text))
        .evaluate()
        .map((Element e) => (e.widget as Text).data ?? '');
    final String shown = texts.firstWhere((String t) => t == title || (t.endsWith('…') && title.startsWith(t.substring(0, t.length - 1))));
    if (shown != title) {
      final String stem = shown.substring(0, shown.length - 1);
      expect(title[stem.length], ' ', reason: '"$shown" cuts a word in two');
    }
  });

  testOnPhone('an auction card carries its countdown and a live one its current bid', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await scrollHomeTo(tester, find.byKey(const Key('home-row-auctions')));
    // The standing fan closes 1.2 hours after launch: 1h 12m, in whole units.
    final Finder fan = find.byKey(const Key('card-auctions-p3'));
    expect(find.descendant(of: fan, matching: find.text('1h 12m')), findsOneWidget);
    expect(find.descendant(of: fan, matching: find.text('Top bid \$12 · 3 bids')), findsOneWidget);
    expect(find.descendant(of: fan, matching: find.text('ENDS IN')), findsOneWidget);
  });

  testOnPhone('one shared clock ticks the countdowns once a minute', (WidgetTester tester) async {
    DateTime now = appTestNow;
    await pumpApp(tester, signedIn: true, clock: () => now);
    await scrollHomeTo(tester, find.byKey(const Key('home-row-auctions')));
    expect(find.text('1h 12m'), findsOneWidget);
    // A minute passes.
    now = appTestNow.add(const Duration(minutes: 1));
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(find.text('1h 11m'), findsOneWidget);
    expect(find.text('1h 12m'), findsNothing);
  });

  testOnPhone('tapping the bookmark saves the listing on the phone; tapping again un-saves it', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    final Finder disc = find.byKey(const Key('save-history-e7'));
    expect(tester.getSize(disc).width, greaterThanOrEqualTo(AppMetrics.minTapTarget));
    expect(tester.getSize(disc).height, greaterThanOrEqualTo(AppMetrics.minTapTarget));

    await tester.tap(disc);
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(savedListingIdsProvider), contains('e7'));
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(savedListingIdsKeyFor(demoStudentId)), contains('e7'));
    expect(find.descendant(of: disc, matching: find.byIcon(AppIcons.savedOn)), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Remove USB-C hub')), findsWidgets);

    await tester.tap(disc);
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(savedListingIdsProvider), isNot(contains('e7')));
    expect(find.descendant(of: disc, matching: find.byIcon(AppIcons.savedOff)), findsOneWidget);
  });

  testOnPhone('the first tap on the search field opens the keyboard (the field is not rebuilt)', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    final EditableTextState before = tester.state(searchBox());
    await tester.tap(find.byKey(const Key('home-search-field')));
    await tester.pumpAndSettle();
    // The filters button became a back arrow, and the field kept its state and its keyboard.
    expect(find.byKey(const Key('home-search-back')), findsOneWidget);
    expect(find.byKey(const Key('home-filters')), findsNothing);
    expect(tester.state(searchBox()), same(before));
    expect(tester.testTextInput.isVisible, isTrue);
    // While the field is empty it offers the categories to browse.
    expect(find.text('BROWSE'), findsOneWidget);
    expect(find.byKey(const Key('browse-textbooks-course-materials')), findsOneWidget);
  });

  testOnPhone('search is live: every keystroke changes the results, and the rows give way to a grid', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await search(tester, 'desk');
    expect(find.text('3 listings match “desk”'), findsOneWidget);
    expect(find.byKey(const Key('card-results-p2')), findsOneWidget); // desk lamp
    expect(find.byKey(const Key('card-results-o1')), findsOneWidget); // IKEA desk
    expect(find.byKey(const Key('card-results-e6')), findsOneWidget); // HP DeskJet printer
    expect(find.byKey(const Key('home-row-history')), findsNothing);
    // The right-hand column sits 24 lower than the left.
    final Rect left = tester.getRect(find.byKey(const Key('card-results-p2')));
    final Rect right = tester.getRect(find.byKey(const Key('card-results-o1')));
    expect(right.top - left.top, AppCards.gridStagger);
    expect(right.left, greaterThan(left.right));

    await search(tester, 'desk lamp');
    expect(find.text('1 listing matches “desk lamp”'), findsOneWidget);
    expect(find.byKey(const Key('card-results-o1')), findsNothing);

    await search(tester, 'zzzz');
    expect(find.text('Nothing matches'), findsOneWidget);
    expect(find.text('0 listings match “zzzz”'), findsOneWidget);

    // The clear button empties the field; the rows come back once search is left.
    await tester.tap(find.byKey(const Key('search-clear')));
    await tester.pumpAndSettle();
    expect(find.text('BROWSE'), findsOneWidget);
    await tester.tap(find.byKey(const Key('home-search-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-row-history')), findsOneWidget);
    expect(containerOf(tester).read(listingSearchQueryProvider), isEmpty);
  });

  testOnPhone('the Search key remembers the search; a recent search is one tap away next time', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await search(tester, 'fridge');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(recentSearchesProvider), <String>['fridge']);

    await tester.tap(find.byKey(const Key('home-search-back')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-search-field')));
    await tester.pumpAndSettle();
    expect(find.text('RECENT'), findsOneWidget);
    await tester.tap(find.byKey(const Key('recent-fridge')));
    await tester.pumpAndSettle();
    expect(find.text('1 listing matches “fridge”'), findsOneWidget);
  });

  testOnPhone('a press on the search start list does not close it before the press is over', (
    WidgetTester tester,
  ) async {
    // In a phone's browser a finger put down outside a text box takes the keyboard from it at once, before the finger
    // lifts. Tests do not run in a browser, but a mouse on a phone meets the same rule here, so a mouse stands in.
    Future<void> press(Finder target) async {
      final TestGesture finger = await tester.startGesture(tester.getCenter(target), kind: PointerDeviceKind.mouse);
      await tester.pump(const Duration(milliseconds: 90));
      await finger.up();
      await tester.pumpAndSettle();
      await finger.removePointer();
    }

    await pumpApp(tester, signedIn: true);
    Future<void> open() async {
      containerOf(tester).read(recentSearchesProvider.notifier).record('fridge');
      await tester.tap(find.byKey(const Key('home-search-field')));
      await tester.pumpAndSettle();
      expect(find.text('RECENT'), findsOneWidget);
    }

    // Anywhere else still closes the search.
    await open();
    await press(find.text('Home').first);
    expect(find.text('RECENT'), findsNothing);
    // "Clear" clears, and the list stays.
    await open();
    await press(find.text('Clear'));
    expect(containerOf(tester).read(recentSearchesProvider), isEmpty);
    expect(find.byKey(const Key('browse-housing')), findsOneWidget);
    // A recent search runs.
    containerOf(tester).read(recentSearchesProvider.notifier).record('fridge');
    await tester.pumpAndSettle();
    await press(find.byKey(const Key('recent-fridge')));
    expect(find.text('1 listing matches “fridge”'), findsOneWidget);
    await tester.tap(find.byKey(const Key('home-search-back')));
    await tester.pumpAndSettle();
    // A category opens.
    await open();
    await press(find.byKey(const Key('browse-housing')));
    expect(containerOf(tester).read(listingFiltersProvider).categories, <String>{'housing'});
  });

  testOnPhone('browsing a category from the search start turns that category\'s filter on', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await tester.tap(find.byKey(const Key('home-search-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('browse-housing')));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(listingFiltersProvider).categories, <String>{'housing'});
    expect(find.text('4 listings match'), findsOneWidget);
    expect(find.byKey(const Key('card-results-h1')), findsOneWidget);
  });

  group('the filters sheet', () {
    testOnPhone('opens from the filters button, counts live, and Home follows it', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await tester.tap(find.byKey(const Key('home-filters')));
      await tester.pumpAndSettle();
      expect(find.text('Filters'), findsOneWidget);
      expect(find.text('Show 45 listings'), findsOneWidget);

      await scrollSheetTo(tester, find.text('CATEGORY'));
      await tester.tap(find.byKey(const Key('filter-category-housing')));
      await tester.pumpAndSettle();
      expect(find.text('Show 4 listings'), findsOneWidget);
      // A selected chip is blue with a tick, not just blue.
      expect(
        find.descendant(of: find.byKey(const Key('filter-category-housing')), matching: find.byIcon(AppIcons.tick)),
        findsOneWidget,
      );

      // With the eleven categories above it, scrolling to the PRICE heading leaves its chips under the button:
      // scrolling on to the format chips under them brings them up.
      await scrollSheetTo(tester, find.byKey(const Key('filter-format-priced')));
      await tester.tap(find.byKey(const Key('filter-price-100')));
      await tester.pumpAndSettle();
      expect(find.text('No matches'), findsOneWidget); // no room costs under $100
      // Any is the first chip of the same row, still on show.
      await tester.ensureVisible(find.byKey(const Key('filter-price-any')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('filter-price-any')));
      await tester.pumpAndSettle();
      expect(find.text('Show 4 listings'), findsOneWidget);

      await tester.tap(find.byKey(const Key('filters-show')));
      await tester.pumpAndSettle();
      expect(find.text('Filters'), findsNothing);
      // Home shows the grid, the count, a chip for the filter, and a badge on the button.
      expect(find.text('4 listings match'), findsOneWidget);
      expect(find.byKey(const Key('card-results-h1')), findsOneWidget);
      expect(find.byKey(const Key('home-filters-count')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('home-filters-count')), matching: find.text('1')), findsOneWidget);
      expect(find.bySemanticsLabel('Filters, 1 on'), findsWidgets);

      // Tapping the chip takes the filter off, and the rows return.
      await tester.tap(find.bySemanticsLabel('Remove Housing'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-row-history')), findsOneWidget);
      expect(find.byKey(const Key('home-filters-count')), findsNothing);
    });

    testOnPhone('sort, major and condition set the same filters, and Reset clears them all', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await tester.tap(find.byKey(const Key('home-filters')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sort-priceLowToHigh')));
      await tester.pumpAndSettle();
      await scrollSheetTo(tester, find.byKey(const Key('filter-major-Biology')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('filter-major-Biology')));
      await tester.pumpAndSettle();
      await scrollSheetTo(tester, find.byKey(const Key('filter-condition-good')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('filter-condition-good')));
      await tester.pumpAndSettle();
      final ListingFilters set = containerOf(tester).read(listingFiltersProvider);
      expect(set.sort, ListingSort.priceLowToHigh);
      expect(set.majors, <String>{'Biology'});
      expect(set.conditions, <ListingCondition>{ListingCondition.good});
      expect(find.text('Show 2 listings'), findsOneWidget);

      await tester.tap(find.byKey(const Key('filters-reset')));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(listingFiltersProvider), ListingFilters.none);
      expect(find.text('Show 45 listings'), findsOneWidget);
    });
  });

  testOnPhone('"See all" opens the row as a page of its own', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await tester.tap(find.text('See all').first);
    await tester.pumpAndSettle();
    expect(titlePill('For you'), findsOneWidget);
    expect(find.text('Recommended based on history'), findsOneWidget);
    expect(find.byKey(const Key('row-count')), findsOneWidget);
    expect(find.byKey(const Key('card-all-history-e7')), findsOneWidget);
  });

  testOnPhone('the search row\'s controls are at least 44 points to tap', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    for (final Key key in const <Key>[Key('home-filters'), Key('home-search-button')]) {
      final Size size = tester.getSize(find.byKey(key));
      expect(size.width, greaterThanOrEqualTo(AppMetrics.minTapTarget), reason: '$key');
      expect(size.height, greaterThanOrEqualTo(AppMetrics.minTapTarget), reason: '$key');
    }
    await search(tester, 'x');
    final Size clear = tester.getSize(find.byKey(const Key('search-clear')));
    expect(clear.width, greaterThanOrEqualTo(AppMetrics.minTapTarget));
    expect(clear.height, greaterThanOrEqualTo(AppMetrics.minTapTarget));
  });
}
