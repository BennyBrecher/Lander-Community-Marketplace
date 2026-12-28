// The listing form (Sell) of the SERVER build in a laptop's window, 1280 x 800, as the browser run of 2026-12-17 saw
// it against a real local server. Two findings:
//
//   L1  the Price · Free switch (Auction waits until bidding ships): one keyboard stop per part shown, each lying over
//       its own part. The stops had been laid over the switch's whole column, so the first ran past the switch and
//       the second was an empty box to its right that chose Free;
//   L11 at the form's end its last line, "Meet somewhere public on campus…", scrolls clear of the foot.
//
// And two faults seen in Safari on 2026-12-27, on the phone and in a laptop window:
//
//   F2  a dot typed in the starting bid was dropped, so 5.50 was sent as $550: it is shown, said in red at once, and
//       nothing is sent;
//   F4  the preview card of an auction with bids read "Starts at $20" under a top bid of $45: it shows the auction
//       as it stands.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/core/widgets/form_parts.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/listings/presentation/post_listing_screen.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';

import '../test/features/laptop_keyboard_review_test.dart' show expectSaleKindStopsOverTheirParts, expectWholeAboveFoot, keyed, tabTo;
import '../test/support/dashboard_driver.dart';
import '../test/support/pump_app.dart';
import '../test/support/real_font.dart';
import 'auction_app.dart';
import 'auction_sides.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

/// Signs sara in on the server build, in a laptop's window, and opens the listing form.
Future<void> _openForm(WidgetTester tester) async {
  await pumpApp(
    tester,
    overrides: [
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(FakeListings()),
      chatApiProvider.overrideWithValue(FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
    ],
  );
  await useWindow(tester, const Size(1280, 800));
  await openAddress(tester, RoutePaths.postListing);
}

/// Listing 40, the oak desk, as sara (student 12) posted it: $20 to start, with [auction] as it stands now.
Listing _saraDesk(Auction auction, {String description = 'Solid oak, two drawers.'}) => Listing(
      id: '40',
      title: 'Oak desk',
      price: 20,
      categorySlug: 'other',
      condition: ListingCondition.good,
      description: description,
      seller: const Seller(id: '12', name: 'sara_k', major: '', verified: true),
      pickupSpot: '',
      postedAt: noon.subtract(const Duration(days: 2)),
      photoCount: 0,
      tenantId: collegeId,
      auction: auction,
    );

/// A test on the phone and the same in a laptop window: every word and every control is the same on both.
void _onBoth(String description, Future<void> Function(WidgetTester tester, bool laptop) body) {
  for (final bool laptop in <bool>[false, true]) {
    (laptop ? testOnDesktop : testOnPhone)(
      '$description, ${laptop ? 'in a laptop window' : 'on the phone'}',
      (WidgetTester tester) => body(tester, laptop),
    );
  }
}

/// Brings [target] to the middle of the form and presses it.
Future<void> _press(WidgetTester tester, Finder target) async {
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// The box to type in inside the field with [key], on the screen or not. (A panel of the phone's form that is
/// scrolled out of sight is built, but counts as "offstage" to a finder.)
Finder _box(String key) =>
    find.descendant(of: keyed(key), matching: find.byType(EditableText, skipOffstage: false), skipOffstage: false);

/// What is typed in the box with [key].
String _typed(WidgetTester tester, String key) => tester.widget<EditableText>(_box(key)).controller.text;

/// Types [words] in the box with [key].
Future<void> _type(WidgetTester tester, String key, String words) async {
  await Scrollable.ensureVisible(tester.element(keyed(key)), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.enterText(_box(key), words);
  await tester.pumpAndSettle();
}

/// Leaves every page over the tabs and lets what they started end, so no timer is left running.
Future<void> _closeAll(WidgetTester tester) async {
  for (int i = 0; i < 4; i++) {
    await goBack(tester);
  }
  await tester.pump();
}

void main() {
  setUpAll(loadRealFontOnPhone);

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  testOnDesktop('L1 the switch shows Price, Free and Auction, and has exactly those three stops, each over its own part',
      (WidgetTester tester) async {
    await _openForm(tester);
    expect(offeredSaleFormats, <SaleFormat>[SaleFormat.priced, SaleFormat.free, SaleFormat.auction]);
    expect(find.descendant(of: keyed('post-sale-kind'), matching: find.text('Auction')), findsOneWidget);
    expectSaleKindStopsOverTheirParts(tester);
    expect(tester.takeException(), isNull);
  });

  testOnDesktop('L11 at the form\'s end its last line scrolls clear of the foot', (WidgetTester tester) async {
    await _openForm(tester);
    final Finder page = find.descendant(of: find.byType(PostListingScreen), matching: find.byType(Scrollable)).first;
    await tester.drag(page, const Offset(0, -5000));
    await tester.pumpAndSettle();
    final Rect last = tester.getRect(find.textContaining('Meet somewhere public on campus'));
    // The room the page scrolls in ends at the foot's hairline; its last [AppMetrics.chromeFade] is the soft edge.
    final Rect room = tester.getRect(page);
    expect(last.bottom, lessThanOrEqualTo(room.bottom - AppMetrics.chromeFade),
        reason: 'the last line ends at ${last.bottom}; the room ends at ${room.bottom}');
    expect(tester.takeException(), isNull);
  });

  // Browser run of 2026-12-17 (server build, 1280 x 800): Tab to the description stopped with the box just above the
  // foot and "Meet somewhere public…" hidden behind it; the wheel showed it whole, so the room was there.
  testOnDesktop('L12 Tab to the description brings the box and its line into view, 40 points clear of the foot',
      (WidgetTester tester) async {
    await _openForm(tester);
    Finder box(String key) => find.descendant(of: keyed(key), matching: find.byType(EditableText));
    Future<void> click(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tester.enterText(box('post-title'), 'Tehillim, pocket size');
    await click(keyed('post-category-seforim-judaica'));
    expect(keyed('post-type-seforim'), findsOneWidget, reason: 'the Type row shows');
    await click(keyed('post-condition-likeNew'));
    await click(keyed('post-sale-kind-priced'));
    await tester.enterText(box('post-price'), '5');
    await tester.pumpAndSettle();
    await click(box('post-title'));
    // Past the switch, the price and the eleven majors.
    await tabTo(tester, 'post-description', most: 40);
    expectWholeAboveFoot(tester, keyed('post-description'));
    expectWholeAboveFoot(tester, find.textContaining('Meet somewhere public on campus'));
    expect(tester.takeException(), isNull);
  });

  _onBoth('F4: the edit form\'s preview shows an auction with bids as it stands: its top bid and its bids', (
    WidgetTester tester,
    bool laptop,
  ) async {
    // $20 to start; $45 now, after three bids.
    final Auction full = deskAuction(bid: 45, count: 3);
    final SellerListings listings = SellerListings(<Listing>[_saraDesk(cardOf(full), description: '')]);
    listings.posted.add(_saraDesk(cardOf(full), description: ''));
    listings.onDetail = (String _) => ListingAnswer.found(_saraDesk(full));
    await startSidesApp(tester, listings: listings, laptop: laptop);
    await openPage(tester, RoutePaths.editListing('40'));
    String? words(String key) => tester.widget<Text>(find.byKey(Key(key), skipOffstage: false)).data;

    // The form's box holds what it started at; the card shows where it stands.
    expect(_typed(tester, 'post-price'), '20');
    expect(words('post-preview-top-bid'), 'Top bid \$45');
    expect(words('post-preview-bid-count'), '3 bids');
    expect(find.byKey(const Key('post-preview-starting-bid'), skipOffstage: false), findsNothing);
    expect(find.textContaining('Starts at', skipOffstage: false), findsNothing);
    expect(tester.takeException(), isNull);
    await _closeAll(tester);
  });

  _onBoth('M1: the minimum bid increase starts at 1 and is sent as \$1', (WidgetTester tester, bool laptop) async {
    final SellerListings listings = SellerListings();
    await startSidesApp(tester, listings: listings, laptop: laptop);
    await openPage(tester, RoutePaths.postListing);
    await _type(tester, 'post-title', 'Tehillim, pocket size');
    await _press(tester, keyed('post-category-seforim-judaica'));
    await Scrollable.ensureVisible(tester.element(keyed('post-sale-kind')), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byKey(const Key('post-sale-kind')), matching: find.text('Auction')));
    await tester.pumpAndSettle();
    expect(_typed(tester, 'post-increase'), '1');
    expect(tester.widget<FormTextBox>(keyed('post-increase')).placeholder, '1');
    await _type(tester, 'post-price', '20');
    await tester.tap(keyed('post-submit'));
    await tester.pumpAndSettle();
    expect(listings.sentDrafts.single.increase, 1);
    await _closeAll(tester);
  });

  _onBoth('F2: a dot typed in the starting bid is shown and said at once, and nothing is sent to the server', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final SellerListings listings = SellerListings();
    await startSidesApp(tester, listings: listings, laptop: laptop);
    await openPage(tester, RoutePaths.postListing);
    String? red(String key) => keyed(key).evaluate().isEmpty ? null : tester.widget<ErrorLine>(keyed(key)).message;

    await _type(tester, 'post-title', 'Tehillim, pocket size');
    await _press(tester, keyed('post-category-seforim-judaica'));
    // The switch draws each word twice, one of them out of sight: the word is looked for once the switch shows.
    await Scrollable.ensureVisible(tester.element(keyed('post-sale-kind')), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byKey(const Key('post-sale-kind')), matching: find.text('Auction')));
    await tester.pumpAndSettle();
    await _type(tester, 'post-price', '5.50');
    await _type(tester, 'post-increase', '2.5');
    expect(_typed(tester, 'post-price'), '5.50');
    expect(_typed(tester, 'post-increase'), '2.5');
    expect(red('post-error-price'), 'Whole dollars only, no cents.');
    expect(red('post-error-increase'), 'Whole dollars only, no cents.');

    await tester.tap(keyed('post-submit'));
    await tester.pumpAndSettle();
    expect(listings.sentDrafts, isEmpty, reason: 'nothing was sent');
    expect(find.byType(PostListingScreen), findsOneWidget);

    // Digits alone: it is sent as $5 in steps of $2.
    await _type(tester, 'post-price', '5');
    await _type(tester, 'post-increase', '2');
    expect(red('post-error-price'), isNull);
    expect(red('post-error-increase'), isNull);
    await tester.tap(keyed('post-submit'));
    await tester.pumpAndSettle();
    expect(listings.sentDrafts.single.price, 5);
    expect(listings.sentDrafts.single.increase, 2);
    await _closeAll(tester);
  });
}
