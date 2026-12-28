// Widget tests for SRS slice 2, driven the way a student would on the phone: posting in each of the three price
// modes (SRS 3.2), an auction's lowest next bid and end time, a real bid and one beaten by another student (SRS 6.2),
// deleting a listing (it asks again; it leaves Home and search; bookmarks show "Item No Longer Available" until the
// 30 days end; SRS 3.2), search ranked by relevance and the way out of an empty result (SRS 3.3, 4.1.2), the price
// range and format filters with their chips, a rejected form that keeps every entry and names the wrong field
// (SRS 4.1.1), a failed request that keeps the entries and offers Try again (SRS 4.4, 6.2), the owner-only edit page
// (SRS 5.2), the camera offered only where there is one (SRS 4.2), and the demo controls in Settings.
//
// None of these tests names a category: they take the first one the built-in category catalog offers.
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/listing_filters.dart';
import 'package:lcm/features/listings/data/listing_photo.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/photo_picker.dart';
import 'package:lcm/features/listings/presentation/home_screen.dart';
import 'package:lcm/features/settings/presentation/settings_screen.dart';

import '../../support/pump_app.dart';
import 'home_screen_test.dart' show scrollSheetTo, search;
import 'listing_detail_test.dart' show openListing;
import 'listing_photo_test.dart' show FakePhotoPicker, testPhotoBytes;
import 'post_listing_test.dart' show openForm, scrollFormTo;

/// The key of the first category's chip on the post form, whatever the list holds.
Key firstCategoryChip() => Key('post-category-${CategoryCatalog.builtIn.offeredTopLevel.first.slug}');

/// Taps one of the three price modes on the post form's switch.
Future<void> chooseFormat(WidgetTester tester, SaleFormat format) async {
  await scrollFormTo(tester, find.byKey(const Key('post-sale-kind')));
  await tester.tap(find.descendant(of: find.byKey(const Key('post-sale-kind')), matching: find.text(format.formLabel)));
  await tester.pumpAndSettle();
}

/// Types the title and picks the first category: what every mode needs.
Future<void> fillTitleAndCategory(WidgetTester tester, String title) async {
  await tester.enterText(find.byKey(const Key('post-title')), title);
  await scrollFormTo(tester, find.byKey(firstCategoryChip()));
  await tester.tap(find.byKey(firstCategoryChip()));
  await tester.pumpAndSettle();
}

Future<void> typeInto(WidgetTester tester, Key key, String text) async {
  await scrollFormTo(tester, find.byKey(key));
  await tester.enterText(find.byKey(key), text);
  await tester.pumpAndSettle();
}

Future<void> submit(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('post-submit')));
  await tester.pumpAndSettle();
}

/// What the post form's box [key] holds, read from its controller, wherever the form is scrolled to (a box scrolled
/// out of view is still there, only not on screen).
String fieldText(WidgetTester tester, Key key) => tester
    .widget<CupertinoTextField>(
      find.descendant(
        of: find.byKey(key, skipOffstage: false),
        matching: find.byType(CupertinoTextField, skipOffstage: false),
        skipOffstage: false,
      ),
    )
    .controller!
    .text;

/// The text box inside a price box of the filters sheet.
Finder priceBox(String which) =>
    find.descendant(of: find.byKey(Key('filter-price-$which')), matching: find.byType(EditableText));

void main() {
  group('posting in each price mode (SRS 3.2)', () {
    testOnPhone('Price: a price is typed, and the listing\'s page shows it', (WidgetTester tester) async {
      await openForm(tester);
      await fillTitleAndCategory(tester, 'Desk lamp, barely used');
      await typeInto(tester, const Key('post-price'), '14');
      await submit(tester);
      expect(find.byKey(const Key('detail-title')), findsOneWidget);
      expect(find.text('\$14'), findsOneWidget);
      expect(containerOf(tester).read(postedListingsProvider).single.format, SaleFormat.priced);
    });

    testOnPhone('Free: the price box goes away, and the page says Free', (WidgetTester tester) async {
      await openForm(tester);
      await fillTitleAndCategory(tester, 'Two folding chairs');
      await chooseFormat(tester, SaleFormat.free);
      expect(find.byKey(const Key('post-price')), findsNothing);
      expect(find.byKey(const Key('post-free-note')), findsOneWidget);
      await submit(tester);
      expect(find.byKey(const Key('detail-title')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('detail-price')), matching: find.text('Free')), findsOneWidget);
      expect(containerOf(tester).read(postedListingsProvider).single.format, SaleFormat.free);
    });

    testOnPhone('Auction: a starting bid, its own minimum increase and an end time; the page shows all three', (
      WidgetTester tester,
    ) async {
      await openForm(tester);
      await fillTitleAndCategory(tester, 'Mini fridge');
      await chooseFormat(tester, SaleFormat.auction);
      expect(find.text('Starting bid  Required', findRichText: true), findsOneWidget);
      // The increase starts at $1.
      expect(fieldText(tester, const Key('post-increase')), '1');
      await typeInto(tester, const Key('post-price'), '20');
      await typeInto(tester, const Key('post-increase'), '10');
      await scrollFormTo(tester, find.byKey(const Key('post-length-threeDays')));
      await tester.tap(find.byKey(const Key('post-length-threeDays')));
      await tester.pumpAndSettle();
      // 29 September 2026 is a Tuesday; three days on is Friday 2 October at noon.
      expect(find.text('Bidding ends Fri 2 Oct at 12:00 PM'), findsOneWidget);
      await submit(tester);

      final Listing posted = containerOf(tester).read(postedListingsProvider).single;
      expect(posted.auction!.minIncrease, 10);
      expect(posted.auction!.endsAt, appTestNow.add(const Duration(days: 3)));
      expect(find.text('3d 0h'), findsOneWidget);
      // Nobody has bid yet, so the lowest next bid is the starting bid.
      expect(find.text('No bids yet · next bid at least \$20'), findsOneWidget);
      // The words after the dot are tied with no-break spaces: on a narrow phone they go to the next line together.
      expect(
        find.text('Bids go up by at least \$10 · ends\u00A0Fri\u00A02\u00A0Oct\u00A0at\u00A012:00\u00A0PM'),
        findsOneWidget,
      );
    });

    testOnPhone('an exact end date and time can be picked on the iPhone\'s own wheels, in the form', (
      WidgetTester tester,
    ) async {
      await openForm(tester);
      await chooseFormat(tester, SaleFormat.auction);
      await scrollFormTo(tester, find.byKey(const Key('post-end-pick')));
      await tester.tap(find.byKey(const Key('post-end-pick')));
      await tester.pumpAndSettle();
      // The wheels open inside the form, on the quick choice that was on (1 day), and that exact time is now set.
      expect(find.byKey(const Key('post-end-wheels')), findsOneWidget);
      expect(find.byType(CupertinoDatePicker), findsOneWidget);
      expect(find.text('Exact time'), findsOneWidget);
      expect(find.text('Bidding ends tomorrow at 12:00 PM'), findsOneWidget);
      // A quick choice closes the wheels again.
      await scrollFormTo(tester, find.byKey(const Key('post-length-sixHours')));
      await tester.tap(find.byKey(const Key('post-length-sixHours')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('post-end-wheels')), findsNothing);
      expect(find.text('Bidding ends today at 6:00 PM'), findsOneWidget);
    });
  });

  group('bidding', () {
    testOnPhone('a bid is placed for real: the listing\'s price and lowest next bid go up', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await openListing(tester, 'e1'); // top bid $95, 9 bids, steps of $5
      await tester.tap(find.byKey(const Key('detail-bid')));
      await tester.pumpAndSettle();
      expect(find.text('Top bid \$95 · next bid at least \$100'), findsOneWidget);
      await tester.tap(find.byKey(const Key('amount-plus')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('amount-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Bid placed'), findsOneWidget);
      expect(find.textContaining('You are the top bidder at \$105'), findsOneWidget);
      await tester.tap(find.byKey(const Key('sheet-done')));
      await tester.pumpAndSettle();
      expect(find.text('\$105'), findsOneWidget);
      expect(find.text('10 bids · next bid at least \$110'), findsOneWidget);
    });

    testOnPhone('another student bids first: the bid is refused with the new lowest bid, which then goes through', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      containerOf(tester).read(rivalBidderProvider.notifier).set(on: true);
      await openListing(tester, 'e1');
      await tester.tap(find.byKey(const Key('detail-bid')));
      await tester.pumpAndSettle();
      // The made-up rival bids three seconds after the sheet opens, while the student still sees $95.
      await tester.pump(rivalBidDelay);
      await tester.pumpAndSettle();
      expect(find.text('Top bid \$95 · next bid at least \$100'), findsOneWidget);
      await tester.tap(find.byKey(const Key('amount-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Another student bid \$100 first. Your bid must be at least \$105 now.'), findsOneWidget);
      expect(find.text('Bid again \$105'), findsOneWidget);
      expect(containerOf(tester).read(listingByIdProvider('e1'))!.currentPrice, 100);
      await tester.tap(find.byKey(const Key('amount-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Bid placed'), findsOneWidget);
      expect(containerOf(tester).read(listingByIdProvider('e1'))!.currentPrice, 105);
    });

    testOnPhone('behind a network filter the bid is not placed, says why, and offers Try again', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.filtered);
      await openListing(tester, 'e1');
      await tester.tap(find.byKey(const Key('detail-bid')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('amount-confirm')));
      await tester.pumpAndSettle();
      expect(
        find.text('Bid not placed: this network appears to block LCM. Try another network, such as mobile data.'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
      expect(containerOf(tester).read(listingByIdProvider('e1'))!.currentPrice, 95);
      containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      await tester.tap(find.byKey(const Key('amount-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Bid placed'), findsOneWidget);
    });
  });

  testOnPhone('delete asks again, leaves Home and search, shows "Item No Longer Available" in bookmarks for 30 days, '
      'then is gone', (WidgetTester tester) async {
    // The demo student bookmarked his own mouse (e8) earlier, so this phone's bookmarks hold it.
    await pumpApp(tester, signedIn: true, stored: <String, Object>{savedListingIdsKeyFor(demoStudentId): <String>['e8']});
    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('account-edit-e8')), 300, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.byKey(const Key('account-edit-e8')));
    await tester.pumpAndSettle();

    // The delete button sits top right of the edit form, and asks once more.
    await tester.tap(find.byKey(const Key('post-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Delete this listing?'), findsOneWidget);
    // "Keep it" changes nothing.
    await tester.tap(find.byKey(const Key('delete-cancel')));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(listingByIdProvider('e8'))!.isAvailable, isTrue);
    await tester.tap(find.byKey(const Key('post-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete-confirm')));
    await tester.pumpAndSettle();
    // Then "Did it sell?" (sale_ratings_test.dart), asked over Account once the form has gone (where the row's own
    // "Did it sell?" now shows too); "Not now" says nothing.
    expect(tester.widget<Text>(find.byKey(const Key('sale-title'))).data, 'Did it sell?');
    await tester.tap(find.byKey(const Key('sale-not-now')));
    await tester.pumpAndSettle();

    // Back on Account, where it is no longer among the listings that are up, but shown as taken down.
    expect(titlePill('Account'), findsOneWidget);
    expect(find.byKey(const Key('account-listing-e8')), findsNothing);
    expect(find.byKey(const Key('account-down-e8'), skipOffstage: false), findsOneWidget);
    expect(containerOf(tester).read(listingByIdProvider('e8'))!.status, ListingStatus.unbrowsable);

    // Not on Home, and not found by search.
    await tester.tap(find.byKey(const Key('page-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('card-history-e8')), findsNothing);
    await search(tester, 'Logitech');
    expect(find.text('Nothing matches'), findsOneWidget);

    // In Bookmarks, covered, with its days left; it still opens, with a banner and no actions.
    await tester.tap(tab('Bookmarks'));
    await tester.pumpAndSettle();
    final Finder card = find.byKey(const Key('card-saved-e8'));
    expect(card, findsOneWidget);
    expect(find.descendant(of: card, matching: find.text('Item No Longer Available')), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text('Gone from bookmarks in 30 days')), findsOneWidget);
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('detail-unavailable')), findsOneWidget);
    expect(find.byKey(const Key('detail-action-bar')), findsNothing);
    expect(find.byKey(const Key('detail-message')), findsNothing);
    await tester.tap(find.byKey(const Key('page-back')));
    await tester.pumpAndSettle();

    // 31 days later it is gone from bookmarks without a trace.
    containerOf(tester).read(demoClockOffsetProvider.notifier).jumpAhead();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('card-saved-e8')), findsNothing);
    expect(find.byKey(const Key('saved-empty')), findsOneWidget);
  });

  group('search and filters (SRS 3.3)', () {
    testOnPhone('results are ranked best match first: a title beats a newer listing with the word in its description',
        (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await search(tester, 'cable');
      // e9 has "cable" in its title; e1 and e2 are newer but have it only in their descriptions.
      expect(containerOf(tester).read(visibleListingsProvider).map((Listing l) => l.id), <String>['e9', 'e1', 'e2']);
      final Rect first = tester.getRect(find.byKey(const Key('card-results-e9')));
      final Rect second = tester.getRect(find.byKey(const Key('card-results-e1')));
      final Rect third = tester.getRect(find.byKey(const Key('card-results-e2')));
      expect(first.left, lessThan(second.left)); // e9 first in the top line, e1 beside it
      expect(third.top, greaterThan(first.bottom)); // e2 on the next line
    });

    testOnPhone('no results says so and offers to clear the search and the filters', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      containerOf(tester).read(listingFiltersProvider.notifier).toggleFormat(SaleFormat.free);
      await search(tester, 'zzzz');
      expect(find.text('Nothing matches'), findsOneWidget);
      expect(find.text('0 listings match “zzzz”'), findsOneWidget);
      await tester.tap(find.text('Clear search and filters'));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(listingFiltersProvider), ListingFilters.none);
      expect(find.byKey(const Key('home-row-history')), findsOneWidget);
    });

    testOnPhone('a typed price range and a format show as chips on the results, and each chip takes itself off', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await tester.tap(find.byKey(const Key('home-filters')));
      await tester.pumpAndSettle();
      await scrollSheetTo(tester, find.byKey(const Key('filter-price-max')));
      await tester.enterText(priceBox('min'), '10');
      await tester.enterText(priceBox('max'), '50');
      await tester.pumpAndSettle();
      await scrollSheetTo(tester, find.byKey(const Key('filter-format-auction')));
      await tester.tap(find.byKey(const Key('filter-format-auction')));
      await tester.pumpAndSettle();
      final ListingFilters set = containerOf(tester).read(listingFiltersProvider);
      expect(set.minPrice, 10);
      expect(set.maxPrice, 50);
      expect(set.formats, <SaleFormat>{SaleFormat.auction});
      final List<Listing> found = containerOf(tester).read(visibleListingsProvider);
      expect(found, isNotEmpty);
      for (final Listing l in found) {
        expect(l.format, SaleFormat.auction);
        expect(l.currentPrice, inInclusiveRange(10, 50));
      }
      expect(find.text(found.length == 1 ? 'Show 1 listing' : 'Show ${found.length} listings'), findsOneWidget);

      await tester.tap(find.byKey(const Key('filters-show')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('active-price')), findsOneWidget);
      expect(find.text('\$10 to \$50'), findsOneWidget);
      expect(find.byKey(const Key('active-format-auction')), findsOneWidget);
      await tester.tap(find.byKey(const Key('active-price')));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(listingFiltersProvider).hasPriceRange, isFalse);
      await tester.tap(find.byKey(const Key('active-format-auction')));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(listingFiltersProvider), ListingFilters.none);
    });

    testOnPhone('a backwards range is named in red under the boxes', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await tester.tap(find.byKey(const Key('home-filters')));
      await tester.pumpAndSettle();
      await scrollSheetTo(tester, find.byKey(const Key('filter-price-max')));
      await tester.enterText(priceBox('min'), '80');
      await tester.enterText(priceBox('max'), '20');
      await tester.pumpAndSettle();
      expect(find.text('The lowest price is above the highest. Lower "From" or raise "To".'), findsOneWidget);
      expect(find.text('No matches'), findsOneWidget);
    });
  });

  group('form feedback and request feedback (SRS 4.1.1, 4.4)', () {
    testOnPhone('a rejected form keeps every entry and names each wrong field under it', (WidgetTester tester) async {
      await openForm(tester);
      await tester.enterText(find.byKey(const Key('post-title')), 'Bookshelf');
      await typeInto(tester, const Key('post-description'), 'Solid wood, three shelves.');
      await chooseFormat(tester, SaleFormat.auction);
      await typeInto(tester, const Key('post-increase'), '');
      // Required fields are marked before anything is pressed.
      expect(find.textContaining('Required'), findsWidgets);
      await submit(tester);

      // Nothing was posted; the form is still open with a sentence under each wrong field.
      expect(containerOf(tester).read(postedListingsProvider), isEmpty);
      expect(find.text('Fix the 3 fields marked in red. Everything else you typed is kept.'), findsOneWidget);
      await scrollFormTo(tester, find.byKey(const Key('post-error-category')));
      expect(find.text('Choose a category.'), findsOneWidget);
      await scrollFormTo(tester, find.byKey(const Key('post-error-price')));
      expect(find.text('Type a starting bid in whole dollars.'), findsOneWidget);
      expect(find.text('Type a minimum bid increase between \$1 and \$1000.'), findsOneWidget);
      // Everything typed is still there.
      expect(fieldText(tester, const Key('post-title')), 'Bookshelf');
      expect(fieldText(tester, const Key('post-description')), 'Solid wood, three shelves.');

      // Fixing a field takes its sentence away at once; when all are fixed it posts.
      await scrollFormTo(tester, find.byKey(firstCategoryChip()));
      await tester.tap(find.byKey(firstCategoryChip()));
      await tester.pumpAndSettle();
      expect(find.text('Choose a category.'), findsNothing);
      await typeInto(tester, const Key('post-price'), '25');
      await typeInto(tester, const Key('post-increase'), '5');
      expect(find.text('Type a starting bid in whole dollars.'), findsNothing);
      await submit(tester);
      final Listing posted = containerOf(tester).read(postedListingsProvider).single;
      expect(posted.title, 'Bookshelf');
      expect(posted.description, 'Solid wood, three shelves.');
    });

    testOnPhone('with no connection the post fails, says so, keeps every entry, and Try again posts it', (
      WidgetTester tester,
    ) async {
      await openForm(tester);
      containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      await fillTitleAndCategory(tester, 'Desk lamp');
      await typeInto(tester, const Key('post-price'), '12');
      await submit(tester);
      expect(
        find.text("Not posted: LCM can't reach its server from this network. Your entries are kept. Try again."),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
      expect(containerOf(tester).read(postedListingsProvider), isEmpty);
      expect(fieldText(tester, const Key('post-title')), 'Desk lamp');
      expect(fieldText(tester, const Key('post-price')), '12');

      containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      await submit(tester);
      expect(find.byKey(const Key('detail-title')), findsOneWidget);
      expect(containerOf(tester).read(postedListingsProvider).single.title, 'Desk lamp');
    });

    testOnPhone('another student\'s listing cannot be opened for editing (SRS 5.2)', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      GoRouter.of(tester.element(find.byType(HomeScreen))).push(RoutePaths.editListing('t1'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('post-not-yours')), findsOneWidget);
      expect(find.text('Only the student who posted a listing can edit it.'), findsOneWidget);
      expect(find.byKey(const Key('post-submit')), findsNothing);
    });

    testOnPhone('editing changes the same listing everywhere, under the same id', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      GoRouter.of(tester.element(find.byType(HomeScreen))).push(RoutePaths.editListing('e8'));
      await tester.pumpAndSettle();
      expect(titlePill('Edit listing'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('post-title')), 'Logitech MX Master 2S, with box');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('post-submit')));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(listingByIdProvider('e8'))!.title, 'Logitech MX Master 2S, with box');
      expect(find.text('Logitech MX Master 2S, with box'), findsOneWidget);
    });
  });

  group('the camera (SRS 4.2)', () {
    testOnPhone('on a phone with a camera, Photo offers Take photo and Choose from library', (
      WidgetTester tester,
    ) async {
      final FakePhotoPicker picker = FakePhotoPicker(ListingPhoto(testPhotoBytes, name: 'IMG_0009.png'), hasCamera: true);
      await pumpApp(tester, signedIn: true, overrides: [photoPickerProvider.overrideWithValue(picker)]);
      await tester.tap(find.byKey(const Key('shell-account')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('account-post')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('post-photo-add')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('photo-source-camera')), findsOneWidget);
      expect(find.byKey(const Key('photo-source-library')), findsOneWidget);
      await tester.tap(find.byKey(const Key('photo-source-camera')));
      await tester.pumpAndSettle();
      expect(picker.cameraOpened, 1);
      expect(find.byKey(const Key('post-photo-change')), findsOneWidget);
    });

    testOnPhone('with no camera (the Simulator) Photo goes straight to the library', (WidgetTester tester) async {
      final FakePhotoPicker picker = FakePhotoPicker(ListingPhoto(testPhotoBytes, name: 'IMG_0009.png'));
      await pumpApp(tester, signedIn: true, overrides: [photoPickerProvider.overrideWithValue(picker)]);
      await tester.tap(find.byKey(const Key('shell-account')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('account-post')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('post-photo-add')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('photo-source-camera')), findsNothing);
      expect(picker.opened, 1);
    });
  });

  testOnPhone('Settings has the demo controls: the connection, the 31-day jump and the rival bidder', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await tester.tap(find.byKey(const Key('shell-settings')));
    await tester.pumpAndSettle();
    final Finder scroll = find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.byKey(const Key('settings-demo-rival')), 300, scrollable: scroll);
    // In the middle of the screen, clear of the glass header (slice 4 made the page longer).
    await Scrollable.ensureVisible(tester.element(find.byKey(const Key('settings-demo-connection'))), alignment: 0.5);
    await tester.pumpAndSettle();
    expect(find.text('DEMO CONTROLS'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('settings-demo-connection')), matching: find.text('Normal')),
        findsOneWidget);

    await tester.tap(find.byKey(const Key('settings-demo-connection')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('connection-none')));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(demoConnectionProvider), DemoConnection.none);
    expect(find.descendant(of: find.byKey(const Key('settings-demo-connection')), matching: find.text('No connection')),
        findsOneWidget);

    await tester.tap(find.byKey(const Key('settings-demo-jump')));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(demoClockOffsetProvider), const Duration(days: 31));
    expect(find.text('31 days ahead. Close LCM to come back to today.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('settings-demo-rival')));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(rivalBidderProvider), isTrue);
  });
}
