// A listing opened from a card in the SERVER build, before its full read has answered and when that read fails (export
// F, spec 4.10), on the phone and in a laptop window:
//   - while the read is on its way a buyer's buttons are greyed and do nothing, a greyed "Place bid" standing where the
//     bid button comes on a live auction: a message would be addressed to nobody by name;
//   - when it fails, a plain listing says why where the description goes, with "Try again", and names no seller; it
//     never says "The seller did not add a description.";
//   - an auction keeps its own line in its panel, and gets no second link.
// Run with the command in README.md.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/message_sheet.dart';
import 'package:lcm/features/listings/data/auction_words.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/server_listings.dart';

import '../test/support/dashboard_driver.dart' show testOnDesktop;
import '../test/support/pump_app.dart';
import '../test/support/real_font.dart';
import 'auction_app.dart';
import 'auction_fakes.dart' show VeiledListings;
import 'auction_sides.dart';
import 'fakes.dart';

const String _noDescription = 'The seller did not add a description.';

/// The desk as a card's short row has it: no description, its seller by id only.
Listing _row({Auction? auction, int price = 20, String sellerId = '31'}) => Listing(
      id: '40',
      title: 'Oak desk',
      price: price,
      categorySlug: 'other',
      condition: ListingCondition.good,
      description: '',
      seller: Seller(id: sellerId, name: '', major: '', verified: true),
      pickupSpot: '',
      postedAt: noon,
      photoCount: 0,
      tenantId: collegeId,
      auction: auction,
    );

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

String? _text(WidgetTester tester, String key) => tester.widget<Text>(_keyed(key)).data;

/// Whether the phone's quiet button or link, or either layout's main button, with [key] can be pressed: what a screen
/// reader is told.
bool _pressable(WidgetTester tester, String key) {
  final Iterable<Semantics> said = tester
      .widgetList<Semantics>(find.descendant(of: _keyed(key), matching: find.byType(Semantics, skipOffstage: false)))
      .where((Semantics s) => s.properties.button ?? false);
  return said.first.properties.enabled ?? false;
}

void _onBoth(String description, Future<void> Function(WidgetTester tester, bool laptop) body) {
  for (final bool laptop in <bool>[false, true]) {
    (laptop ? testOnDesktop : testOnPhone)(
      '$description, ${laptop ? 'in a laptop window' : 'on the phone'}',
      (WidgetTester tester) async {
        await body(tester, laptop);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

/// The app with [row] on Home and its full read answering [onDetail], on the desk's page.
Future<AuctionApp> _open(
  WidgetTester tester,
  Listing row,
  FutureOr<ListingAnswer> Function(String id) onDetail, {
  required bool laptop,
}) async {
  final VeiledListings listings = VeiledListings(<Listing>[row])..onDetail = onDetail;
  final AuctionApp app = await startSidesApp(tester, listings: listings, laptop: laptop);
  await app.openDesk();
  return app;
}

void main() {
  setUpAll(loadRealFontOnPhone);

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  _onBoth('FA 4.10: a priced listing: "Make offer" and "Message seller" are greyed until the read answers', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final Completer<ListingAnswer> read = Completer<ListingAnswer>();
    await _open(tester, _row(), (String _) => read.future, laptop: laptop);
    for (final String key in <String>['detail-offer', 'detail-message']) {
      expect(_keyed(key), findsOneWidget);
      expect(_pressable(tester, key), isFalse, reason: key);
      await tester.tap(_keyed(key), warnIfMissed: false);
      await tester.pumpAndSettle();
    }
    expect(find.byType(MessageSheet), findsNothing);
    expect(find.byKey(const Key('message-box')), findsNothing);
    expect(_keyed('detail-bid-waiting'), findsNothing, reason: 'it is no auction');
    expect(_keyed('detail-description-failed'), findsNothing, reason: 'the read has not failed');

    read.complete(ListingAnswer.found(oakDesk(null)));
    await tester.pumpAndSettle();
    expect(_pressable(tester, 'detail-offer'), isTrue);
    expect(_pressable(tester, 'detail-message'), isTrue);
    await tester.tap(_keyed('detail-message'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('message-box')), findsOneWidget);
    expect(find.textContaining('covy'), findsWidgets, reason: 'addressed by name');
  });

  _onBoth('FA 4.10: a live auction: a greyed "Place bid" stands beside a greyed "Message" until the read answers', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final Completer<ListingAnswer> read = Completer<ListingAnswer>();
    final AuctionApp app = await _open(
      tester,
      _row(auction: cardOf(deskAuction())),
      (String _) => read.future,
      laptop: laptop,
    );
    expect(app.button('detail-bid-waiting'), (label: 'Place bid', pressable: false));
    expect(_keyed('detail-bid'), findsNothing);
    expect(_pressable(tester, 'detail-message'), isFalse);
    final Rect waiting = tester.getRect(_keyed('detail-bid-waiting'));
    final Rect message = tester.getRect(_keyed('detail-message'));

    read.complete(ListingAnswer.found(oakDesk(deskAuction())));
    await tester.pumpAndSettle();
    expect(app.button('detail-bid'), (label: 'Place bid', pressable: true));
    expect(_keyed('detail-bid-waiting'), findsNothing);
    expect(_pressable(tester, 'detail-message'), isTrue);
    // The buttons do not move when they come alive.
    expect(tester.getRect(_keyed('detail-bid')), waiting);
    expect(tester.getRect(_keyed('detail-message')), message);
  });

  _onBoth('FA 4.10: a read that fails says why where the description goes, with "Try again", and names nobody', (
    WidgetTester tester,
    bool laptop,
  ) async {
    const Failed failed = Failed(FailureReason.noConnection);
    final AuctionApp app =
        await _open(tester, _row(), (String _) => const ListingAnswer.failed(failed), laptop: laptop);
    expect(find.text(_noDescription), findsNothing);
    expect(_text(tester, 'detail-description-failed'), failed.plainSentence);
    expect(find.text('Try again', skipOffstage: false), findsOneWidget);
    // The seller's panel stands empty at the height its one row has.
    expect(_keyed('detail-seller-loading'), findsOneWidget);
    expect(find.descendant(of: _keyed('detail-seller'), matching: find.byType(Text)), findsNothing);
    final Size seller = tester.getSize(_keyed('detail-seller'));
    expect(_pressable(tester, 'detail-message'), isFalse, reason: 'there is still no name to write to');

    // "Try again" reads it again: greyed while that is on its way, with the sentence still there.
    final Completer<ListingAnswer> read = Completer<ListingAnswer>();
    app.listings.onDetail = (String _) => read.future;
    await tester.ensureVisible(_keyed('detail-description-retry'));
    await tester.pumpAndSettle();
    await app.press('detail-description-retry');
    expect(app.listings.details, <String>['40', '40']);
    expect(_text(tester, 'detail-description-failed'), failed.plainSentence);
    expect(_pressable(tester, 'detail-description-retry'), isFalse);

    read.complete(ListingAnswer.found(oakDesk(null)));
    await tester.pumpAndSettle();
    expect(_keyed('detail-description-failed'), findsNothing);
    expect(find.text('Try again', skipOffstage: false), findsNothing);
    expect(find.text('Oak.', skipOffstage: false), findsOneWidget);
    expect(find.descendant(of: _keyed('detail-seller'), matching: find.text('covy', skipOffstage: false)),
        findsOneWidget);
    expect(tester.getSize(_keyed('detail-seller')), seller, reason: 'the page does not jump');
    expect(_pressable(tester, 'detail-message'), isTrue);
  });

  // Export F's look, V10: the greyed buttons showed, and why only after a scroll.
  for (final (Size window, double text, FailureReason reason) in <(Size, double, FailureReason)>[
    (const Size(375, 553), 1, FailureReason.noConnection),
    (const Size(375, 553), 1, FailureReason.serviceDown),
    (const Size(375, 667), 1, FailureReason.filtered),
    (const Size(440, 795), 1, FailureReason.noConnection),
    (const Size(375, 553), 2, FailureReason.noConnection),
  ]) {
    testOnPhone('a priced listing not read (${reason.name}) says why over its greyed buttons, in view at '
        '${window.width.round()} by ${window.height.round()}, text $text', (WidgetTester tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = text;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final AuctionApp app =
          await _open(tester, _row(), (String _) => ListingAnswer.failed(Failed(reason)), laptop: false);
      tester.view.physicalSize = window * tester.view.devicePixelRatio;
      await tester.pumpAndSettle();
      final Rect why = tester.getRect(_keyed('detail-description-failed'));
      final Rect again = tester.getRect(_keyed('detail-description-retry'));
      final Rect bar = tester.getRect(_keyed('detail-action-bar'));
      expect(_text(tester, 'detail-description-failed'), Failed(reason).plainSentence);
      expect(why.top, greaterThanOrEqualTo(0));
      expect(why.left, greaterThanOrEqualTo(0));
      expect(why.right, lessThanOrEqualTo(window.width));
      expect(math.max(why.bottom, again.bottom), lessThanOrEqualTo(bar.top + 0.5));
      expect(bar.top - math.max(why.bottom, again.bottom), lessThan(16), reason: 'right over the buttons');
      expect(bar.bottom, lessThanOrEqualTo(window.height));
      expect(find.text('ABOUT THIS ITEM', skipOffstage: false), findsNothing, reason: 'said once');
      // The end of the page scrolls clear of the sentence.
      final ScrollableState page = tester.state<ScrollableState>(
        find.ancestor(of: _keyed('detail-tile'), matching: find.byType(Scrollable)).first,
      );
      page.position.jumpTo(page.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.textContaining('Meet somewhere public')).bottom, lessThanOrEqualTo(why.top));
      // Pressed where it stands, the link reads the listing again; then the bar is as it always was.
      app.listings.onDetail = (String _) => ListingAnswer.found(oakDesk(null));
      await tester.tapAt(again.center);
      await tester.pumpAndSettle();
      expect(_keyed('detail-description-failed'), findsNothing);
      expect(tester.getRect(_keyed('detail-action-bar')), bar);
      expect(find.text('ABOUT THIS ITEM', skipOffstage: false), findsOneWidget);
      expect(tester.takeException(), isNull);
      await goBack(tester);
    });
  }

  _onBoth('FA 4.10: an auction whose read fails keeps its own line and gets no second link', (
    WidgetTester tester,
    bool laptop,
  ) async {
    const Failed failed = Failed(FailureReason.serviceDown);
    await _open(
      tester,
      _row(auction: cardOf(deskAuction())),
      (String _) => const ListingAnswer.failed(failed),
      laptop: laptop,
    );
    expect(_text(tester, 'detail-stale'), staleWords);
    expect(find.text('Try again', skipOffstage: false), findsOneWidget);
    expect(_keyed('detail-description-retry'), findsNothing);
    expect(find.text(_noDescription, skipOffstage: false), findsNothing);
    expect(_text(tester, 'detail-description-failed'), failed.plainSentence);
    expect(_keyed('detail-seller-loading'), findsOneWidget);
  });

  _onBoth('FA 4.10: a listing already read in full keeps its words when a later read of it fails', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final AuctionApp app =
        await _open(tester, _row(), (String _) => ListingAnswer.found(oakDesk(null)), laptop: laptop);
    await goBack(tester);
    app.listings.onDetail = (String _) => const ListingAnswer.failed(Failed(FailureReason.noConnection));
    await openPage(tester, RoutePaths.listing('40'));
    expect(app.listings.details, <String>['40', '40']);
    expect(find.text('Oak.', skipOffstage: false), findsOneWidget);
    expect(_keyed('detail-description-failed'), findsNothing);
    expect(_pressable(tester, 'detail-message'), isTrue);
  });

  testOnDesktop('FA 4.10: the seller\'s own "Edit listing" waits for nothing: its form reads the listing itself', (
    WidgetTester tester,
  ) async {
    final Completer<ListingAnswer> read = Completer<ListingAnswer>();
    await _open(tester, _row(sellerId: '12'), (String _) => read.future, laptop: true);
    expect(tester.widget<DeskButton>(_keyed('detail-edit')).onTap, isNotNull);
    read.complete(ListingAnswer.found(oakDesk(null, sellerId: '12')));
    await tester.pumpAndSettle();
  });
}
