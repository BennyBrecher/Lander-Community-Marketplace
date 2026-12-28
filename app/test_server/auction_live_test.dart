// The SERVER build's auction page with its live link: it starts from a card's short row, opens the link when the
// full read brings the auction's id, shows what the link brings with no press, says "Reconnecting…" while the link is
// down, counts down by the server's clock, and says so when the listing is taken down under it. The link itself is
// tested in auction_data_test.dart. Run with the command in README.md.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/brand_spinner.dart';
import 'package:lcm/features/listings/data/auction_api.dart';
import 'package:lcm/features/listings/data/auction_words.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/server_clock.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/presentation/listing_detail_screen.dart';

import '../test/support/dashboard_driver.dart' show testOnDesktop;
import '../test/support/pump_app.dart';
import 'auction_app.dart';
import 'auction_fakes.dart';
import 'auction_sides.dart';
import 'fakes.dart';

Finder _keyed(String key) => find.byKey(Key(key));

/// A listing of covy's (student 31) with [auction], as reading it in full answers: his name and a description.
Listing _covys(
  Auction auction, {
  String id = '40',
  String title = 'Oak desk',
  String description = 'Solid oak, two drawers.',
  String sellerName = 'covy',
}) =>
    Listing(
      id: id,
      title: title,
      price: 20,
      categorySlug: 'other',
      condition: ListingCondition.good,
      description: description,
      seller: Seller(id: '31', name: sellerName, major: '', verified: true),
      pickupSpot: '',
      postedAt: noon,
      photoCount: 0,
      tenantId: collegeId,
      auction: auction,
    );

/// The oak desk read in full, with [full] as its auction.
Listing _fullDesk(Auction full, {String description = 'Solid oak, two drawers.'}) =>
    _covys(full, description: description);

/// The oak desk as the server's list sends it: a card's short row, which has no description and does not name the
/// seller, around a card's copy of [full] (no auction id, no step, no lowest next bid).
Listing _cardRow(Auction full) => _covys(cardOf(full), description: '', sellerName: '');

/// What the page of a listing that was taken down says, and that nothing of the auction is left on it.
void _expectNoLongerAvailable(AuctionApp app) {
  expect(_keyed('detail-unavailable-empty'), findsOneWidget);
  expect(find.text('This listing is no longer available'), findsOneWidget);
  expect(find.text('Its seller or LCM staff took it down. Go back to keep browsing.'), findsOneWidget);
  expect(find.text('This listing is gone'), findsNothing);
  expect(_keyed('detail-countdown'), findsNothing);
  expect(_keyed('detail-bid'), findsNothing);
  expect(_keyed('detail-auction-reconnecting'), findsNothing);
}

void main() {
  for (final bool laptop in <bool>[false, true]) {
    (laptop ? testOnDesktop : testOnPhone)(
        'V7: from a card\'s short row: no bid button, only a greyed "Place bid", and no stream until the full read '
        'answers; then an event changes the page with no press, ${laptop ? 'in a laptop window' : 'on the phone'}',
        (WidgetTester tester) async {
      final Completer<ListingAnswer> read = Completer<ListingAnswer>();
      final AuctionApp app =
          await startAuctionApp(tester, deskAuction(), laptop: laptop, onDetail: (String _) => read.future);
      await app.openDesk();
      // The card's row shows, with its buttons greyed and nothing to bid with. A row knows the bid count and the end
      // time, not the next bid or the step, so the panel says only those two.
      expect(app.words('detail-countdown'), '10m');
      expect(app.words('detail-next-bid'), '1 bid');
      expect(app.words('detail-auction-rules'), 'Ends today at 12:10\u00A0PM');
      expect(_keyed('detail-message'), findsOneWidget);
      expect(_keyed('detail-bid'), findsNothing);
      expect(app.button('detail-bid-waiting'), (label: 'Place bid', pressable: false));
      expect(_keyed('detail-stale'), findsNothing, reason: 'the read is on its way: it has not failed');
      expect(app.listings.details, <String>['40']);
      expect(app.auctions.streams, isEmpty);

      // The full read arrives: the button shows, and the stream is opened once.
      read.complete(ListingAnswer.found(oakDesk(deskAuction())));
      await tester.pumpAndSettle();
      expect(app.button('detail-bid'), (label: 'Place bid', pressable: true));
      expect(_keyed('detail-bid-waiting'), findsNothing);
      expect(app.words('detail-next-bid'), '1 bid · next bid at least \$30');
      expect(app.auctions.watched, <String>['7']);
      expect(app.auctions.isWatched, isTrue);

      // Another student bids $30: the page changes with no press, and nothing is read for it.
      final int reads = app.auctions.reads.length;
      app.auctions.send(deskAuction(bid: 30, count: 2));
      await tester.pumpAndSettle();
      expect(find.descendant(of: _keyed('detail-price'), matching: find.text('\$30')), findsOneWidget);
      expect(app.words('detail-next-bid'), '2 bids · next bid at least \$40');
      expect(app.auctions.reads, hasLength(reads));
      expect(app.auctions.streams, hasLength(1));
      expect(app.listings.details, <String>['40']);
    });
  }

  testOnPhone('V7: the full read fails: the card\'s row stays, with "may be out of date" and no bid button', (
    WidgetTester tester,
  ) async {
    final AuctionApp app = await startAuctionApp(
      tester,
      deskAuction(),
      onDetail: (String _) => const ListingAnswer.failed(Failed(FailureReason.noConnection)),
    );
    await app.openDesk();
    expect(app.words('detail-stale'), staleWords);
    expect(app.words('detail-countdown'), '10m');
    expect(_keyed('detail-bid'), findsNothing);
    expect(_keyed('detail-message'), findsOneWidget);
    expect(app.auctions.streams, isEmpty);
    // The copy is still a card's row: the panel gives no next bid and no step, which a row does not know.
    expect(app.words('detail-next-bid'), '1 bid');
    expect(app.words('detail-auction-rules'), 'Ends today at 12:10\u00A0PM');
    expect(_keyed('detail-stale-retry'), findsOneWidget);

    // "Try again" reads the listing again: the line goes and the bid button comes.
    app.listings.onDetail = (String _) => ListingAnswer.found(oakDesk(deskAuction()));
    await app.press('detail-stale-retry');
    expect(app.listings.details, <String>['40', '40']);
    expect(_keyed('detail-stale'), findsNothing);
    expect(app.button('detail-bid'), (label: 'Place bid', pressable: true));
    expect(app.auctions.watched, <String>['7']);
  });

  for (final bool laptop in <bool>[false, true]) {
    (laptop ? testOnDesktop : testOnPhone)(
        'V7c: while only a card\'s short row is held and the read is on its way, the page says nothing the row does '
        'not know; the answer brings the real words, ${laptop ? 'in a laptop window' : 'on the phone'}',
        (WidgetTester tester) async {
      // On the "server" the desk stands at $5 after one bid and goes up in steps of $1, so the next bid is $6. A
      // card's row knows neither; the app's stand-ins for them would read "$5" and "$6".
      final Auction up = deskAuction(bid: 5, count: 1, increase: 1);
      final Completer<ListingAnswer> read = Completer<ListingAnswer>();
      final VeiledListings listings = VeiledListings(<Listing>[_cardRow(up)])..onDetail = (String _) => read.future;
      final AuctionApp app = await startSidesApp(tester, listings: listings, laptop: laptop);
      await app.openDesk();
      expect(listings.details, <String>['40'], reason: 'the read is on its way');

      // The auction's panel: the count and the end time, no next bid and no step.
      expect(app.words('detail-next-bid'), '1 bid');
      expect(app.words('detail-auction-rules'), 'Ends today at 12:10\u00A0PM');
      expect(find.textContaining('next bid at least'), findsNothing);
      expect(find.textContaining('Bids go up by'), findsNothing);
      expect(_keyed('detail-stale'), findsNothing, reason: 'the read has not failed');
      // Where the description goes: LCM's small loading sign, not a sentence that there is none.
      expect(find.textContaining('did not add a description'), findsNothing);
      expect(tester.widget(_keyed('detail-description-loading')), isA<BrandSpinner>());
      // The seller's panel: empty, with no name, no "Verified" and no initials for nobody.
      expect(_keyed('detail-seller-loading'), findsOneWidget);
      expect(find.descendant(of: _keyed('detail-seller'), matching: find.byType(Text)), findsNothing);
      expect(_keyed('detail-verified'), findsNothing);
      final Size sellerBefore = tester.getSize(_keyed('detail-seller'));

      // The answer: the auction's own numbers, the description and the seller.
      read.complete(ListingAnswer.found(_fullDesk(up)));
      await tester.pumpAndSettle();
      expect(app.words('detail-next-bid'), '1 bid · next bid at least \$6');
      expect(
        app.words('detail-auction-rules'),
        'Bids go up by at least \$1 · ends\u00A0today\u00A0at\u00A012:10\u00A0PM',
      );
      expect(find.text('Solid oak, two drawers.'), findsOneWidget);
      expect(_keyed('detail-description-loading'), findsNothing);
      expect(_keyed('detail-seller-loading'), findsNothing);
      expect(find.descendant(of: _keyed('detail-seller'), matching: find.text('covy')), findsOneWidget);
      expect(_keyed('detail-verified'), findsOneWidget);
      expect(tester.getSize(_keyed('detail-seller')), sellerBefore, reason: 'the page does not jump');
      expect(app.button('detail-bid'), (label: 'Place bid', pressable: true));
    });
  }

  testOnPhone('V7c: a listing with no description says so once the read has answered, and not before', (
    WidgetTester tester,
  ) async {
    final Completer<ListingAnswer> read = Completer<ListingAnswer>();
    final VeiledListings listings = VeiledListings(<Listing>[_cardRow(deskAuction())])
      ..onDetail = (String _) => read.future;
    final AuctionApp app = await startSidesApp(tester, listings: listings);
    await app.openDesk();
    expect(find.text('The seller did not add a description.'), findsNothing);
    expect(_keyed('detail-description-loading'), findsOneWidget);

    read.complete(ListingAnswer.found(_fullDesk(deskAuction(), description: '')));
    await tester.pumpAndSettle();
    expect(find.text('The seller did not add a description.'), findsOneWidget);
    expect(_keyed('detail-description-loading'), findsNothing);
  });

  testOnPhone('V7d: a link opened over an open listing keeps the page; the new listing is read in full and its bid '
      'button shows', (WidgetTester tester) async {
    // Two auctions on the "server": the desk (listing 40, auction 7) and a lamp (listing 41, auction 8).
    final Auction lampUp =
        Auction(id: '8', currentBid: 12, bidCount: 2, endsAt: deskEnd, minIncrease: 2, floor: 14);
    Listing lamp(Auction auction) => _covys(auction, id: '41', title: 'Brass lamp', description: 'Brass.');
    final VeiledListings listings = VeiledListings(<Listing>[oakDesk(cardOf(deskAuction())), lamp(cardOf(lampUp))])
      ..onDetail =
          (String id) => ListingAnswer.found(id == '41' ? lamp(lampUp) : oakDesk(deskAuction()));
    final AuctionApp app = await startSidesApp(tester, listings: listings);
    final GoRouter router = app.c.read(appRouterProvider);

    // The desk's page, opened by its address.
    router.go(RoutePaths.listing('40'));
    await tester.pumpAndSettle();
    expect(listings.details, <String>['40']);
    expect(app.button('detail-bid'), (label: 'Place bid', pressable: true));
    final State<StatefulWidget> page = tester.state(find.byType(ListingDetailScreen));

    // The lamp's address over it: the same page, now showing the lamp.
    router.go(RoutePaths.listing('41'));
    await tester.pumpAndSettle();
    expect(identical(tester.state(find.byType(ListingDetailScreen)), page), isTrue, reason: 'the page stayed');
    expect(
      find.descendant(of: _keyed('detail-title'), matching: find.text('Brass lamp'), matchRoot: true),
      findsOneWidget,
    );
    // It was read in full, so its own numbers and its bid button show, and its live link is open.
    expect(listings.details, <String>['40', '41']);
    expect(app.words('detail-next-bid'), '2 bids · next bid at least \$14');
    expect(app.button('detail-bid'), (label: 'Place bid', pressable: true));
    expect(app.auctions.watched.last, '8');
    expect(app.auctions.isWatched, isTrue);
  });

  testOnPhone('V7b: a canceled event makes the page read the LISTING again, and it reads "no longer available"', (
    WidgetTester tester,
  ) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction());
    await app.openDesk();
    expect(app.c.read(listingAnswerProvider('40'))!.listing, isNotNull, reason: 'the page\'s own read found it');
    expect(app.button('detail-bid').label, 'Place bid');
    app.listings.details.clear();
    app.auctions.reads.clear();

    // Staff cancel the auction: the listing is down, so reading it now answers "unavailable".
    app.listings
      ..up.clear()
      ..onDetail = (String _) => const ListingAnswer.unavailable();
    app.auctions.send(deskAuction().copyWith(state: AuctionState.canceled));
    await tester.pumpAndSettle();
    expect(app.listings.details, <String>['40'], reason: 'the listing is read once');
    expect(app.auctions.reads, isEmpty, reason: 'the auction is not asked about: it would only be refused');
    expect(app.auctions.isWatched, isFalse);
    _expectNoLongerAvailable(app);
  });

  testOnPhone('V8: an older event changes nothing', (WidgetTester tester) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction(bid: 30, count: 2));
    await app.openDesk();
    expect(app.words('detail-next-bid'), '2 bids · next bid at least \$40');
    // The event of the first bid, arriving late.
    app.auctions.send(deskAuction());
    await tester.pumpAndSettle();
    expect(app.words('detail-next-bid'), '2 bids · next bid at least \$40');
    expect(find.descendant(of: _keyed('detail-price'), matching: find.text('\$30')), findsOneWidget);
  });

  testOnPhone('V8: the seller of a bid-free auction moves its end: the countdown changes, with no read', (
    WidgetTester tester,
  ) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction(count: 0));
    await app.openDesk();
    expect(app.words('detail-countdown'), '10m');
    expect(app.words('detail-next-bid'), 'No bids yet · next bid at least \$20');
    app.auctions.reads.clear();
    app.listings.details.clear();

    // The same number of bids, none, and a new end time and starting bid.
    app.auctions.send(deskAuction(bid: 15, count: 0, endsAt: deskEnd.add(const Duration(hours: 1))));
    await tester.pumpAndSettle();
    expect(app.words('detail-countdown'), '1h 10m');
    expect(app.words('detail-next-bid'), 'No bids yet · next bid at least \$15');
    expect(app.auctions.reads, isEmpty);
    expect(app.listings.details, isEmpty);
  });

  testOnPhone('V8b: an event with 6 bids, then her own bid\'s answer with 5 and "leading": the page reads outbid', (
    WidgetTester tester,
  ) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction(bid: 40, count: 4));
    await app.openDesk();
    await app.openBidSheet();
    expect(app.button('amount-confirm').label, 'Bid \$50');

    // Her $50 bid was the fifth, and another student bid $60 right after it. The event of that sixth bid overtakes
    // the answer to her own.
    app.auctions.send(deskAuction(bid: 60, count: 6));
    await tester.pumpAndSettle();
    app.auctions.answers.add(BidAnswer(
      const Succeeded(),
      auction: deskAuction(bid: 50, count: 5).copyWith(leading: true, bidByMe: true),
    ));
    await app.press('amount-confirm');
    expect(find.text('Your \$50 bid was placed. Another student has bid more since.'), findsOneWidget);
    await app.press('sheet-done');
    expect(app.words('detail-auction-status'), outbidWords);
    expect(app.words('detail-next-bid'), '6 bids · next bid at least \$70');
    expect(app.button('detail-bid'), (label: bidAgainLabel, pressable: true));
  });

  testOnPhone('V9: the stream drops: "Reconnecting…" shows until the next event, and the auction is read once more', (
    WidgetTester tester,
  ) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction());
    await app.openDesk();
    expect(_keyed('detail-auction-reconnecting'), findsNothing);
    expect(app.auctions.reads, hasLength(1));

    app.auctions.drop();
    await app.pass(Duration.zero);
    expect(app.words('detail-auction-reconnecting'), 'Reconnecting…');
    // It connects again a second later, and reads the auction; the line stays until an event has arrived.
    await app.pass(const Duration(seconds: 1));
    expect(app.auctions.streams, hasLength(2));
    expect(app.auctions.reads, hasLength(2));
    expect(app.words('detail-auction-reconnecting'), 'Reconnecting…');

    app.auctions.send(deskAuction(bid: 30, count: 2));
    await app.pass(Duration.zero);
    expect(_keyed('detail-auction-reconnecting'), findsNothing);
    expect(app.words('detail-next-bid'), '2 bids · next bid at least \$40');
    expect(app.auctions.reads, hasLength(2));
  });

  testOnPhone('V10: a refusal ends the reconnecting for good and reads the LISTING once: "no longer available"', (
    WidgetTester tester,
  ) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction());
    await app.openDesk();
    app.listings.details.clear();

    // The phone slept through a staff cancel: the link drops, and connecting again is refused.
    app.listings
      ..up.clear()
      ..onDetail = (String _) => const ListingAnswer.unavailable();
    app.auctions
      ..refuses = true
      ..drop();
    await app.pass(Duration.zero);
    expect(app.words('detail-auction-reconnecting'), 'Reconnecting…');
    await app.pass(const Duration(seconds: 1));
    await app.pass(Duration.zero);
    expect(app.auctions.streams, hasLength(2));
    expect(app.listings.details, <String>['40']);
    _expectNoLongerAvailable(app);

    // For good: half a minute on, nothing was tried again.
    await app.pass(const Duration(seconds: 30));
    expect(app.auctions.streams, hasLength(2));
    expect(app.listings.details, <String>['40']);
    _expectNoLongerAvailable(app);
  });

  testOnPhone('V11: the countdown runs by the server\'s clock; at zero the page reads "recording", asks, and shows the '
      'result', (WidgetTester tester) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction(bid: 30, count: 2).copyWith(leading: true));
    await app.openDesk();
    expect(app.words('detail-countdown'), '10m');
    expect(app.words('detail-auction-status'), leadingWords);

    // The server is 5 minutes ahead of this phone: 5 of the 10 minutes are left.
    app.c.read(serverClockProvider.notifier).note(noon.add(const Duration(minutes: 5)), took: Duration.zero);
    await app.pass(Duration.zero);
    expect(app.words('detail-countdown'), '5m');
    app.auctions.reads.clear();
    final Auction ended = deskAuction(bid: 30, count: 2).copyWith(state: AuctionState.ended, bidByMe: true);
    app.auctions.onRead = () => ended;
    await app.pass(const Duration(minutes: 4, seconds: 59));
    expect(app.words('detail-countdown'), '1s');
    expect(app.auctions.reads, isEmpty);

    // Zero, by the server's clock: LCM has not stored the end yet.
    await app.pass(const Duration(seconds: 1));
    expect(app.words('detail-countdown'), 'Ended');
    expect(app.words('detail-auction-status'), recordingWords);
    expect(find.text('Live'), findsNothing);
    expect(_keyed('detail-bid'), findsNothing);
    expect(app.auctions.reads, hasLength(1));

    // The next read brings the result: she won.
    app.auctions.onRead = () => ended.copyWith(recorded: true, wonByMe: true, chatId: '9');
    await app.pass(const Duration(seconds: 2));
    expect(app.auctions.reads, hasLength(2));
    expect(app.words('detail-auction-status'), 'You won this at \$30.');
    expect(app.button('detail-message').label, 'Message seller');
    expect(app.auctions.isWatched, isFalse, reason: 'nothing listens once the result is recorded');
  });

  testOnPhone('V11: when all three reads of the result come back with nothing, the LISTING is read once', (
    WidgetTester tester,
  ) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction());
    await app.openDesk();
    app.auctions.reads.clear();
    app.listings.details.clear();
    // The seller took the listing down the moment it ended: the auction's read is refused, which looks like a failure.
    app.listings
      ..up.clear()
      ..onDetail = (String _) => const ListingAnswer.unavailable();
    await app.pass(const Duration(minutes: 10));
    expect(app.words('detail-auction-status'), recordingWords);
    await app.pass(const Duration(seconds: 2));
    expect(app.listings.details, isEmpty);
    await app.pass(const Duration(seconds: 8));
    await app.pass(Duration.zero);
    expect(app.auctions.reads, hasLength(3));
    expect(app.listings.details, <String>['40']);
    // The page does not read "recording" for good: the listing's read told it what happened.
    _expectNoLongerAvailable(app);
    await app.pass(const Duration(minutes: 1));
    expect(app.auctions.reads, hasLength(3));
    expect(app.listings.details, <String>['40']);
  });

  testOnPhone('V12: leaving the page ends the stream', (WidgetTester tester) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction());
    await app.openDesk();
    expect(app.auctions.isWatched, isTrue);
    await app.press('page-back');
    expect(_keyed('detail-countdown'), findsNothing);
    expect(app.auctions.isWatched, isFalse);
    // Its countdown is gone too: the end passes with no read.
    final int reads = app.auctions.reads.length;
    await app.pass(const Duration(minutes: 11));
    expect(app.auctions.reads, hasLength(reads));
    expect(app.auctions.streams, hasLength(1));
  });

  group('the page with no copy of the listing', () {
    testOnPhone('shows the loading sign while it is read, then the listing', (WidgetTester tester) async {
      final Completer<ListingAnswer> read = Completer<ListingAnswer>();
      final AuctionApp app = await startAuctionApp(tester, deskAuction(), onDetail: (String _) => read.future);
      // Home does not hold it (an ended auction, or one opened from a notice).
      app.listings.up.clear();
      await app.c.read(serverListingsProvider.notifier).refresh();
      await tester.pump();
      expect(app.desk, isNull);

      await app.openDesk();
      expect(tester.widget(_keyed('detail-loading')), isA<BrandSpinner>());
      expect(find.text('This listing is gone'), findsNothing);
      read.complete(ListingAnswer.found(oakDesk(deskAuction())));
      await tester.pumpAndSettle();
      expect(_keyed('detail-loading'), findsNothing);
      expect(app.words('detail-countdown'), '10m');
      expect(app.button('detail-bid').label, 'Place bid');
    });

    for (final bool laptop in <bool>[false, true]) {
      (laptop ? testOnDesktop : testOnPhone)(
          'a failed read says so with "Try again", which shows the loading sign and then the page, '
          '${laptop ? 'in a laptop window' : 'on the phone'}', (WidgetTester tester) async {
        final AuctionApp app = await startAuctionApp(
          tester,
          deskAuction(),
          laptop: laptop,
          onDetail: (String _) => const ListingAnswer.failed(Failed(FailureReason.serviceDown)),
        );
        app.listings.up.clear();
        await app.c.read(serverListingsProvider.notifier).refresh();
        await tester.pump();

        await app.openDesk();
        expect(find.text('This listing did not load'), findsOneWidget);
        expect(find.text('LCM did not answer. Try again in a moment.'), findsOneWidget);
        expect(find.text('This listing is gone'), findsNothing);

        final Completer<ListingAnswer> again = Completer<ListingAnswer>();
        app.listings.onDetail = (String _) => again.future;
        await app.press('detail-retry');
        expect(_keyed('detail-loading'), findsOneWidget, reason: 'the answer held is the old failure');
        expect(find.text('This listing did not load'), findsNothing);
        again.complete(ListingAnswer.found(oakDesk(deskAuction())));
        await tester.pumpAndSettle();
        expect(app.words('detail-countdown'), '10m');
      });
    }

    testOnPhone('opened again after a failed read, it shows the loading sign, not the old failure', (
      WidgetTester tester,
    ) async {
      final AuctionApp app = await startAuctionApp(
        tester,
        deskAuction(),
        onDetail: (String _) => const ListingAnswer.failed(Failed(FailureReason.noConnection)),
      );
      app.listings.up.clear();
      await app.c.read(serverListingsProvider.notifier).refresh();
      await tester.pump();
      await app.openDesk();
      expect(find.text('This listing did not load'), findsOneWidget);
      await app.press('page-back');

      final Completer<ListingAnswer> again = Completer<ListingAnswer>();
      app.listings.onDetail = (String _) => again.future;
      await app.openDesk();
      expect(_keyed('detail-loading'), findsOneWidget);
      expect(find.text('This listing did not load'), findsNothing);
      again.complete(const ListingAnswer.unavailable());
      await tester.pumpAndSettle();
      expect(find.text('This listing is no longer available'), findsOneWidget);
    });

    testOnPhone('a listing that is gone reads "This listing is gone"', (WidgetTester tester) async {
      final AuctionApp app =
          await startAuctionApp(tester, deskAuction(), onDetail: (String _) => const ListingAnswer.gone());
      app.listings.up.clear();
      await app.c.read(serverListingsProvider.notifier).refresh();
      await tester.pump();
      await app.openDesk();
      expect(find.text('This listing is gone'), findsOneWidget);
      expect(_keyed('detail-unavailable-empty'), findsNothing);
      expect(_keyed('detail-loading'), findsNothing);
    });
  });
}
