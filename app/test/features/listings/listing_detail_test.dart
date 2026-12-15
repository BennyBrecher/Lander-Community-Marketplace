// Widget tests for a listing's own page: what it shows, and what its buttons do (since slice 4 Message seller and
// Make offer really send, into the Chat Archives; there is still no backend, so it all lives in memory).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/home_screen.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';

import '../../support/pump_app.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import '../../support/practice_sales.dart';

/// Opens the page of listing [id] the way a tapped card would (the router carries the card's paper).
Future<void> openListing(WidgetTester tester, String id, {String? from, int? stock}) async {
  GoRouter.of(tester.element(find.byType(HomeScreen))).push(RoutePaths.listing(id, from: from, stock: stock));
  await tester.pumpAndSettle();
}

void main() {
  testOnPhone('tapping a card opens the listing, with its picture, title, price, seller and pickup spot', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    await tester.tap(find.byKey(const Key('card-history-e7')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('detail-tile')), findsOneWidget);
    expect(find.text('USB-C hub with HDMI + SD reader'), findsOneWidget);
    expect(find.text('\$15'), findsOneWidget);
    expect(find.text('ELECTRONICS · LIKE NEW'), findsOneWidget);
    expect(find.text('Posted 1h ago'), findsOneWidget);
    // The seller, with their major and class year, and the word "Verified".
    expect(find.text('Dov Brenner'), findsOneWidget);
    expect(find.text('Computer Science · Class of 2026'), findsOneWidget);
    expect(find.text('Verified'), findsOneWidget);
    expect(find.bySemanticsLabel('Verified Lander student'), findsWidgets);
    // The picture at the very top, edge to edge, and the buttons floating on it.
    final Rect tile = tester.getRect(find.byKey(const Key('detail-tile')));
    expect(tile.top, 0);
    expect(tile.width, phoneSize.width);
    expect(tile.height, AppCards.detailTileHeight);
    expect(tester.getRect(find.byKey(const Key('page-back'))).top, greaterThanOrEqualTo(phoneSafeTop));
    expect(find.byKey(const Key('detail-save')), findsOneWidget);
    // Below the fold: the description, the facts, the pickup spot.
    final Finder pickup = find.byKey(const Key('detail-pickup'));
    await tester.scrollUntilVisible(pickup, 300, scrollable: find.byType(Scrollable).last);
    expect(find.descendant(of: pickup, matching: find.text('Lander lobby')), findsOneWidget);
    expect(find.text('ABOUT THIS ITEM'), findsOneWidget);
    expect(find.textContaining('Meet somewhere public'), findsOneWidget);
    // The tab bar stays underneath, covered.
    expect(find.byKey(const Key('shell-tab-bar')).hitTestable(), findsNothing);
  });

  testOnPhone('opening a listing is remembered, and Home\'s first row changes to what was viewed', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    expect(find.text('01 · NEWEST, UNTIL YOU BROWSE'), findsOneWidget);
    await tester.tap(find.byKey(const Key('card-history-e7')));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(viewingHistoryProvider), <String>['e7']);
    await tester.tap(find.byKey(const Key('page-back')));
    await tester.pumpAndSettle();
    expect(find.text('01 · FROM WHAT YOU VIEWED'), findsOneWidget);
    expect(find.byKey(const Key('card-history-e7')), findsNothing); // seen already
  });

  testOnPhone('the save button on the page and the bookmark on the card are the same switch', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    await tester.tap(find.byKey(const Key('card-history-e7')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('detail-save')));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(savedListingIdsProvider), contains('e7'));
    expect(
      find.descendant(of: find.byKey(const Key('detail-save')), matching: find.byIcon(AppIcons.savedOn)),
      findsOneWidget,
    );
  });

  group('a fixed-price listing', () {
    testOnPhone('offers "Message seller" and "Make offer"; the message sheet sends into the Chat Archives', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
      await openListing(tester, 'p2'); // the desk lamp, $12
      expect(find.byKey(const Key('detail-message')), findsOneWidget);
      expect(find.text('Message seller'), findsOneWidget);
      expect(find.byKey(const Key('detail-offer')), findsOneWidget);
      expect(find.byKey(const Key('detail-bid')), findsNothing);

      await tester.tap(find.byKey(const Key('detail-message')));
      await tester.pumpAndSettle();
      expect(find.text('Message Moshe Kaplowitz'), findsOneWidget);
      expect(find.text('Item · Desk lamp with USB charging port'), findsOneWidget);
      // The demo note says the seller is simulated, not that nothing is sent.
      expect(find.textContaining('Moshe Kaplowitz is a simulated student'), findsOneWidget);
      // Nothing to send yet: the button is greyed.
      expect(tester.widget<MainButton>(find.byKey(const Key('message-send'))).onPressed, isNull);
      await tester.enterText(find.byKey(const Key('message-box')), 'Is the lamp still available?');
      await tester.pumpAndSettle();
      expect(tester.widget<MainButton>(find.byKey(const Key('message-send'))).onPressed, isNotNull);
      await tester.tap(find.byKey(const Key('message-send')));
      await tester.pump();
      // Not "sent" until LCM accepts it (SRS 4.4).
      expect(find.text('Sending…'), findsOneWidget);
      expect(find.byKey(const Key('sheet-confirmation')), findsNothing);
      await tester.pump(messageSendLatency);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sheet-confirmation')), findsOneWidget);
      expect(find.text('Message sent'), findsOneWidget);
      expect(find.byKey(const Key('sheet-open-chat')), findsOneWidget);
      await tester.tap(find.byKey(const Key('sheet-done')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sheet-confirmation')), findsNothing);
      expect(find.text('Desk lamp with USB charging port'), findsOneWidget);
    });

    testOnPhone('the offer sheet starts at the asking price and steps by \$5; confirming sends it as a chat message', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
      await openListing(tester, 'p2');
      await tester.tap(find.byKey(const Key('detail-offer')));
      await tester.pumpAndSettle();
      expect(find.text('Make an offer'), findsOneWidget);
      expect(find.byKey(const Key('amount-value')), findsOneWidget);
      expect(find.text('\$12'), findsWidgets);
      await tester.tap(find.byKey(const Key('amount-plus')));
      await tester.pumpAndSettle();
      expect(find.text('Offer \$17'), findsOneWidget);
      await tester.tap(find.byKey(const Key('amount-minus')));
      await tester.tap(find.byKey(const Key('amount-minus')));
      await tester.pumpAndSettle();
      // It cannot go under $5.
      expect(find.text('Offer \$7'), findsOneWidget);
      await tester.tap(find.byKey(const Key('amount-confirm')));
      await tester.pump();
      expect(find.text('Sending…'), findsOneWidget);
      await tester.pump(messageSendLatency);
      await tester.pumpAndSettle();
      expect(find.text('Offer sent'), findsOneWidget);
      // The offer is a message in the chat with the seller about this item (plan 2.7).
      final ChatArchive archive = containerOf(tester).read(chatArchiveProvider);
      expect(archive.all.single.peerName, 'Moshe Kaplowitz');
      expect(archive.all.single.subject.id, 'p2');
      expect(archive.all.single.latest!.text, 'Offer: \$7');
      // The listing did not change.
      final Listing lamp = containerOf(tester).read(listingByIdProvider('p2'))!;
      expect(lamp.price, 12);
    });
  });

  group('an auction', () {
    testOnPhone('shows the countdown, the top bid and the next bid, with "Place bid" as the main button', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
      await openListing(tester, 'e1'); // the headphones: top bid $95, 9 bids, closes in 3.1 hours
      expect(find.byKey(const Key('detail-bid')), findsOneWidget);
      expect(find.text('Place bid'), findsOneWidget);
      expect(find.byKey(const Key('detail-message')), findsOneWidget);
      expect(find.byKey(const Key('detail-offer')), findsNothing);
      expect(find.text('3h 6m'), findsOneWidget);
      expect(find.text('\$95'), findsOneWidget);
      expect(find.text('top bid'), findsOneWidget);
      expect(find.text('9 bids · next bid at least \$100'), findsOneWidget);
      expect(find.text('ENDS IN'), findsOneWidget);
    });

    testOnPhone('the bid sheet starts at the lowest next bid, never goes under it, and places the bid for real', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
      await openListing(tester, 'e1');
      await tester.tap(find.byKey(const Key('detail-bid')));
      await tester.pumpAndSettle();
      expect(find.text('Place a bid'), findsOneWidget);
      expect(find.text('Bid \$100'), findsOneWidget);
      // SRS slice 2: bids are placed (in the phone's memory), so the old "not placed yet" notice is gone.
      expect(find.text('Demo: the other bidders are made up. Your bid stays on this phone.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('amount-minus')));
      await tester.pumpAndSettle();
      expect(find.text('Bid \$100'), findsOneWidget);
      await tester.tap(find.byKey(const Key('amount-plus')));
      await tester.tap(find.byKey(const Key('amount-plus')));
      await tester.pumpAndSettle();
      expect(find.text('Bid \$110'), findsOneWidget);
      await tester.tap(find.byKey(const Key('amount-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Bid placed'), findsOneWidget);
      expect(find.textContaining('You are the top bidder at \$110'), findsOneWidget);
      // The listing changed: its top bid is the student's.
      expect(containerOf(tester).read(listingByIdProvider('e1'))!.auction!.currentBid, 110);
      expect(containerOf(tester).read(listingByIdProvider('e1'))!.auction!.bidCount, 10);
    });

    testOnPhone('an ended auction cannot be bid on', (WidgetTester tester) async {
      // The fan closes 1.2 hours after launch; the clock is set two hours on.
      await pumpApp(
        tester,
        signedIn: true,
        overrides: <Override>[withoutPracticeSaleChats],
        clock: () => appTestNow.add(const Duration(hours: 2)),
      );
      await openListing(tester, 'p3');
      expect(find.text('Ended'), findsWidgets);
      expect(find.byKey(const Key('detail-bid')), findsNothing);
      expect(find.text('Message seller'), findsOneWidget);
      expect(find.text('3 bids · bidding has closed'), findsOneWidget);
    });
  });

  testOnPhone('a free listing has no "Make offer"', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    await openListing(tester, 'o4'); // two folding chairs, free
    expect(find.text('Free'), findsOneWidget);
    expect(find.byKey(const Key('detail-offer')), findsNothing);
    expect(find.text('Message seller'), findsOneWidget);
  });

  testOnPhone('the student\'s own listing offers no way to message or bid against themselves', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    await openListing(tester, 'e8'); // the demo student's mouse
    expect(find.text('This is your listing'), findsOneWidget);
    expect(find.byKey(const Key('detail-message')), findsNothing);
    expect(find.byKey(const Key('detail-bid')), findsNothing);
    expect(find.byKey(const Key('detail-offer')), findsNothing);
  });

  testOnPhone('a seller whose account is not confirmed is marked in words', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    await openListing(tester, 't11'); // Binyomin Feuer, not yet verified
    expect(find.text('Not verified'), findsOneWidget);
    expect(find.byIcon(AppIcons.verified), findsNothing);
  });

  testOnPhone('a listing that does not exist gets a page that says so, not a crash', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    await openListing(tester, 'nope');
    expect(find.text('This listing is gone'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
