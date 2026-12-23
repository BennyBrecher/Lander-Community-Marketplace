// The listing form (Sell) of the SERVER build in a laptop's window, 1280 x 800, as the browser run of 2026-12-17 saw
// it against a real local server. Two findings:
//
//   L1  the Price · Free switch (Auction waits until bidding ships): one keyboard stop per part shown, each lying over
//       its own part. The stops had been laid over the switch's whole column, so the first ran past the switch and
//       the second was an empty box to its right that chose Free;
//   L11 at the form's end its last line, "Meet somewhere public on campus…", scrolls clear of the foot.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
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

void main() {
  setUpAll(loadRealFontOnPhone);

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  testOnDesktop('L1 the switch shows Price and Free, and has exactly those two stops, each over its own part',
      (WidgetTester tester) async {
    await _openForm(tester);
    expect(offeredSaleFormats, <SaleFormat>[SaleFormat.priced, SaleFormat.free]);
    expect(find.descendant(of: keyed('post-sale-kind'), matching: find.text('Auction')), findsNothing);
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
    await tabTo(tester, 'post-description', most: 30);
    expectWholeAboveFoot(tester, keyed('post-description'));
    expectWholeAboveFoot(tester, find.textContaining('Meet somewhere public on campus'));
    expect(tester.takeException(), isNull);
  });
}
