// The SERVER build's bid sheet, opened from an auction's page: what the student reads for each answer of placeBid
// (accepted, the price changed, the auction has closed, already leading, a lost answer), the second ask before a
// bid above twice the lowest bid, and the line under the amount. The data under it is in auction_data_test.dart.
// Run with the command in README.md.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/features/listings/data/auction_api.dart';
import 'package:lcm/features/listings/data/auction_words.dart';
import 'package:lcm/features/listings/data/listing.dart';

import '../test/support/dashboard_driver.dart' show testOnDesktop;
import '../test/support/pump_app.dart';
import 'auction_app.dart';

// The server's own sentences (lcm_server/lib/src/listings/auction_words.dart), as its answers carry them.
const String _biddingClosed = 'Bidding on this auction has closed.';
const String _alreadyLeading = 'You already have the top bid.';
const String _bidTooLow = 'Your bid is below the lowest bid LCM takes now.';

Finder _keyed(String key) => find.byKey(Key(key));

/// The sheet's red sentence.
String _problem(WidgetTester tester) => tester.widget<ErrorLine>(_keyed('amount-problem')).message;

void main() {
  testOnPhone('V1: an accepted bid shows "Bid placed", and the page behind reads "You have the top bid."', (
    WidgetTester tester,
  ) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction());
    await app.openDesk();
    expect(_keyed('detail-auction-status'), findsNothing, reason: 'sara has not bid yet');
    await app.openBidSheet();
    expect(app.button('amount-confirm'), (label: 'Bid \$30', pressable: true));

    app.auctions.answers.add(BidAnswer(
      const Succeeded(),
      auction: deskAuction(bid: 30, count: 2).copyWith(leading: true, bidByMe: true),
    ));
    await app.press('amount-confirm');
    expect(app.auctions.bids.single.auctionId, '7');
    expect(app.auctions.bids.single.dollars, 30);
    expect(find.text('Bid placed'), findsOneWidget);
    expect(
      find.text('You are the top bidder at \$30 on "Oak desk". The listing shows your bid now.'),
      findsOneWidget,
    );

    await app.press('sheet-done');
    expect(find.text('Bid placed'), findsNothing);
    expect(app.words('detail-auction-status'), leadingWords);
    expect(app.words('detail-next-bid'), '2 bids · next bid at least \$40');
    expect(find.descendant(of: _keyed('detail-price'), matching: find.text('\$30')), findsOneWidget);
    // The leader cannot bid over their own top bid.
    expect(app.button('detail-bid'), (label: topBidIsYoursLabel, pressable: false));
  });

  testOnPhone('V2: the price changed: the red sentence names the new lowest bid, and the button moves to it', (
    WidgetTester tester,
  ) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction(bid: 40, count: 2, increase: 5));
    await app.openDesk();
    await app.openBidSheet();
    expect(app.button('amount-confirm').label, 'Bid \$45');

    // Another student bid $50 while the sheet was open.
    app.auctions.answers.add(BidAnswer(
      const Invalid(<String, String>{'amount': _bidTooLow}),
      auction: deskAuction(bid: 50, count: 3, increase: 5),
    ));
    await app.press('amount-confirm');
    expect(
      _problem(tester),
      'Another student bid \$50 first. Your bid must be at least \$55 now.',
    );
    expect(app.words('amount-value'), '\$55');
    expect(app.words('amount-helper'), 'Top bid \$50 · next bid at least \$55');
    expect(app.button('amount-confirm'), (label: 'Bid again \$55', pressable: true));

    // The next press is a new request, for the new amount.
    app.auctions.answers.add(BidAnswer(
      const Succeeded(),
      auction: deskAuction(bid: 55, count: 4, increase: 5).copyWith(leading: true, bidByMe: true),
    ));
    await app.press('amount-confirm');
    expect(find.text('Bid placed'), findsOneWidget);
    expect(<int>[for (final bid in app.auctions.bids) bid.dollars], <int>[45, 55]);
    expect(app.auctions.bids[1].requestId, isNot(app.auctions.bids[0].requestId));
  });

  testOnPhone('V3: the auction has closed: the server\'s sentence, how it ended, and "Close"; the page reads Ended', (
    WidgetTester tester,
  ) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction());
    await app.openDesk();
    await app.openBidSheet();

    // The bid arrived a moment after the end: someone else won at $50.
    app.auctions.answers.add(BidAnswer(
      const NotAllowed(_biddingClosed),
      auction: deskAuction(bid: 50, count: 3).copyWith(state: AuctionState.ended, recorded: true),
    ));
    await app.press('amount-confirm');
    expect(_problem(tester), _biddingClosed);
    expect(app.words('amount-helper'), 'The top bid was \$50.');
    expect(app.button('amount-confirm'), (label: 'Close', pressable: true));
    expect(find.text('Bid placed'), findsNothing);

    await app.press('amount-confirm');
    expect(find.text('Place a bid'), findsNothing, reason: '"Close" closes the sheet');
    expect(app.auctions.bids, hasLength(1), reason: '"Close" sends nothing');
    expect(app.words('detail-countdown'), 'Ended');
    expect(app.words('detail-next-bid'), '3 bids · bidding has closed');
    expect(_keyed('detail-bid'), findsNothing);
  });

  testOnPhone('V3: an auction nobody bid on closes: the helper line says so', (WidgetTester tester) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction(count: 0));
    await app.openDesk();
    await app.openBidSheet();
    app.auctions.answers.add(BidAnswer(
      const NotAllowed(_biddingClosed),
      auction: deskAuction(count: 0).copyWith(state: AuctionState.ended, recorded: true),
    ));
    await app.press('amount-confirm');
    expect(_problem(tester), _biddingClosed);
    expect(app.words('amount-helper'), nobodyBidWords);
    expect(app.button('amount-confirm').label, 'Close');
  });

  testOnPhone('V3: already leading: the server\'s sentence and "Close"; the page behind reads that she leads', (
    WidgetTester tester,
  ) async {
    // The app's copy wrongly says sara does not lead: she bid $30 from another device.
    final AuctionApp app = await startAuctionApp(tester, deskAuction(bid: 30, count: 2));
    await app.openDesk();
    expect(app.button('detail-bid').label, 'Place bid');
    await app.openBidSheet();

    app.auctions.answers.add(BidAnswer(
      const NotAllowed(_alreadyLeading),
      auction: deskAuction(bid: 30, count: 2).copyWith(leading: true, bidByMe: true),
    ));
    await app.press('amount-confirm');
    expect(_problem(tester), _alreadyLeading);
    // The auction is still running, so the line under the amount is still about the next bid.
    expect(app.words('amount-helper'), 'Top bid \$30 · next bid at least \$40');
    expect(app.button('amount-confirm'), (label: 'Close', pressable: true));

    await app.press('amount-confirm');
    expect(find.text('Place a bid'), findsNothing);
    expect(app.words('detail-auction-status'), leadingWords);
    expect(app.button('detail-bid'), (label: topBidIsYoursLabel, pressable: false));
  });

  testOnPhone('V4: a lost answer: "Try again" sends the same request ID, and "Bid placed" says she was outbid since', (
    WidgetTester tester,
  ) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction());
    await app.openDesk();
    await app.openBidSheet();

    // No answer comes back. (LCM did save the bid: the repeated request is answered with its first decision.)
    await app.press('amount-confirm');
    expect(
      _problem(tester),
      "Bid not placed: LCM can't reach its server from this network. Your entries are kept. Try again.",
    );
    expect(app.button('amount-confirm'), (label: 'Try again', pressable: true));

    // Meanwhile another student bid $40, so the answer's view says sara no longer leads.
    app.auctions.answers.add(BidAnswer(
      const Succeeded(),
      auction: deskAuction(bid: 40, count: 3).copyWith(bidByMe: true),
    ));
    await app.press('amount-confirm');
    expect(app.auctions.bids, hasLength(2));
    expect(app.auctions.bids[1].requestId, app.auctions.bids[0].requestId);
    expect(app.auctions.bids[1].dollars, 30);
    expect(find.text('Bid placed'), findsOneWidget);
    expect(find.text('Your \$30 bid was placed. Another student has bid more since.'), findsOneWidget);
    expect(find.textContaining('You are the top bidder'), findsNothing);

    // The page behind says the same, and the next bid is a new request.
    await app.press('sheet-done');
    expect(app.words('detail-auction-status'), outbidWords);
    expect(app.button('detail-bid'), (label: bidAgainLabel, pressable: true));
    await app.openBidSheet();
    expect(app.button('amount-confirm').label, 'Bid \$50');
    app.auctions.answers.add(BidAnswer(
      const Succeeded(),
      auction: deskAuction(bid: 50, count: 4).copyWith(leading: true, bidByMe: true),
    ));
    await app.press('amount-confirm');
    expect(app.auctions.bids, hasLength(3));
    expect(app.auctions.bids[2].requestId, isNot(app.auctions.bids[0].requestId));
    expect(find.text('You are the top bidder at \$50 on "Oak desk". The listing shows your bid now.'), findsOneWidget);
  });

  testOnPhone('V4: a bid accepted in the last moment reads "LCM is recording the result", never "outbid"', (
    WidgetTester tester,
  ) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction());
    await app.openDesk();
    await app.openBidSheet();

    // The view is past its end and the close is not stored yet: it says neither "leading" nor "won".
    app.auctions.answers.add(BidAnswer(
      const Succeeded(),
      auction: deskAuction(bid: 30, count: 2).copyWith(state: AuctionState.ended, bidByMe: true),
    ));
    await app.press('amount-confirm');
    expect(find.text('Bid placed'), findsOneWidget);
    expect(find.text('Your \$30 bid was placed. LCM is recording the result.'), findsOneWidget);
    expect(find.text(bidPlacedOutbidWords(30)), findsNothing);
    expect(find.textContaining('You are the top bidder'), findsNothing);

    await app.press('sheet-done');
    expect(app.words('detail-auction-status'), recordingWords);
  });

  testOnPhone('V4: the same holds when the view still says open but its end has passed by the listings clock', (
    WidgetTester tester,
  ) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction());
    await app.openDesk();
    await app.openBidSheet();
    // Nine minutes and fifty-nine seconds on, she presses; the answer comes back with an end already behind the clock.
    await app.pass(const Duration(minutes: 9, seconds: 59));
    app.auctions.answers.add(BidAnswer(
      const Succeeded(),
      auction: deskAuction(bid: 30, count: 2, endsAt: app.now.subtract(const Duration(seconds: 1)))
          .copyWith(leading: true, bidByMe: true),
    ));
    await app.press('amount-confirm');
    expect(find.text(bidPlacedRecordingWords(30)), findsOneWidget);
    expect(find.text(bidPlacedOutbidWords(30)), findsNothing);
    expect(find.textContaining('You are the top bidder'), findsNothing);
  });

  testOnPhone('V5: a bid above twice the lowest bid is asked about once more before it is sent', (
    WidgetTester tester,
  ) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction());
    await app.openDesk();
    await app.openBidSheet();
    // The lowest bid is $30. Three steps up is $60, exactly twice: no ask. One more is $70.
    for (int i = 0; i < 4; i++) {
      await app.press('amount-plus');
    }
    expect(app.button('amount-confirm').label, 'Bid \$70');

    // The first press sends nothing.
    await app.press('amount-confirm');
    expect(app.auctions.bids, isEmpty);
    expect(
      _problem(tester),
      'That is more than twice the lowest bid (\$30). Press again to bid \$70.',
    );
    expect(app.button('amount-confirm'), (label: 'Yes, bid \$70', pressable: true));
    expect(_keyed('amount-notice'), findsNothing);

    // Changing the amount puts both back; exactly twice the lowest bid is not asked about.
    await app.press('amount-minus');
    expect(_keyed('amount-problem'), findsNothing);
    expect(app.words('amount-notice'), bidRulesNotice);
    expect(app.button('amount-confirm').label, 'Bid \$60');

    // Up again: it asks again, and the second press sends it.
    await app.press('amount-plus');
    await app.press('amount-confirm');
    expect(app.auctions.bids, isEmpty);
    expect(app.button('amount-confirm').label, 'Yes, bid \$70');
    app.auctions.answers.add(BidAnswer(
      const Succeeded(),
      auction: deskAuction(bid: 70, count: 2).copyWith(leading: true, bidByMe: true),
    ));
    await app.press('amount-confirm');
    expect(app.auctions.bids.single.dollars, 70);
    expect(find.text('Bid placed'), findsOneWidget);
  });

  testOnPhone('V5: after the second press a lost answer\'s "Try again" does not ask a third time', (
    WidgetTester tester,
  ) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction());
    await app.openDesk();
    await app.openBidSheet();
    for (int i = 0; i < 4; i++) {
      await app.press('amount-plus');
    }
    await app.press('amount-confirm');
    await app.press('amount-confirm');
    expect(app.auctions.bids, hasLength(1));
    expect(app.button('amount-confirm').label, 'Try again');
    await app.press('amount-confirm');
    expect(app.auctions.bids, hasLength(2));
    expect(app.auctions.bids[1].requestId, app.auctions.bids[0].requestId);
  });

  // Seen on 2026-12-27: "Bid placed" went on saying "You are the top bidder" after another student had bid more.
  for (final bool laptop in <bool>[false, true]) {
    (laptop ? testOnDesktop : testOnPhone)(
        'V4c: "Bid placed" follows the auction while it shows: a rival\'s bid changes its sentence with no tap, '
        '${laptop ? 'in a laptop window' : 'on the phone'}', (WidgetTester tester) async {
      final AuctionApp app = await startAuctionApp(tester, deskAuction(), laptop: laptop);
      await app.openDesk();
      await app.openBidSheet();
      app.auctions.answers.add(BidAnswer(
        const Succeeded(),
        auction: deskAuction(bid: 30, count: 2).copyWith(leading: true, bidByMe: true),
      ));
      await app.press('amount-confirm');
      expect(find.text('Bid placed'), findsOneWidget);
      expect(
        find.text('You are the top bidder at \$30 on "Oak desk". The listing shows your bid now.'),
        findsOneWidget,
      );

      // Another student bids $40. The auction's live link brings it into the store; nobody touches the sheet.
      app.auctions.send(deskAuction(bid: 40, count: 3).copyWith(bidByMe: true));
      await tester.pumpAndSettle();
      expect(app.auction.currentBid, 40);
      expect(find.text('Bid placed'), findsOneWidget);
      expect(find.text('Your \$30 bid was placed. Another student has bid more since.'), findsOneWidget);
      expect(find.text(bidPlacedOutbidWords(30)), findsOneWidget);
      expect(find.textContaining('You are the top bidder'), findsNothing);

      // The page behind says the same.
      await app.press('sheet-done');
      expect(app.words('detail-auction-status'), outbidWords);
    });
  }

  testOnPhone('V4c: "Bid placed" follows the auction to its end: "recording the result", then "You won this"', (
    WidgetTester tester,
  ) async {
    final AuctionApp app = await startAuctionApp(tester, deskAuction());
    await app.openDesk();
    await app.openBidSheet();
    app.auctions.answers.add(BidAnswer(
      const Succeeded(),
      auction: deskAuction(bid: 30, count: 2).copyWith(leading: true, bidByMe: true),
    ));
    await app.press('amount-confirm');
    expect(find.textContaining('You are the top bidder at \$30'), findsOneWidget);

    // The end passes with the sheet still open. The app reads the auction then: LCM has not stored the close yet,
    // so neither "leading" nor "won" is true.
    final Auction ended = deskAuction(bid: 30, count: 2).copyWith(state: AuctionState.ended, bidByMe: true);
    app.auctions.onRead = () => ended;
    await app.pass(const Duration(minutes: 10));
    expect(find.text('Bid placed'), findsOneWidget);
    expect(find.text('Your \$30 bid was placed. LCM is recording the result.'), findsOneWidget);
    expect(find.textContaining('You are the top bidder'), findsNothing);
    expect(find.text(bidPlacedOutbidWords(30)), findsNothing);

    // The next read, two seconds on, brings the stored close: she won.
    app.auctions.onRead = () => ended.copyWith(recorded: true, wonByMe: true);
    await app.pass(const Duration(seconds: 2));
    expect(find.text('Bid placed'), findsOneWidget);
    // In the sheet: the page behind says the same in its own status line.
    Finder inSheet(String words) => find.descendant(of: _keyed('sheet-confirmation'), matching: find.text(words));
    expect(inSheet('You won this at \$30.'), findsOneWidget);
    expect(inSheet(wonWords(30)), findsOneWidget);
    expect(find.text(bidPlacedRecordingWords(30)), findsNothing);
    expect(app.words('detail-auction-status'), wonWords(30));
  });

  for (final bool laptop in <bool>[false, true]) {
    (laptop ? testOnDesktop : testOnPhone)(
        'V6: the sheet shows the two rules of a bid and no "Demo:" words, '
        '${laptop ? 'in a laptop window' : 'on the phone'}',
        (WidgetTester tester) async {
      final AuctionApp app = await startAuctionApp(tester, deskAuction(), laptop: laptop);
      await app.openDesk();
      await app.openBidSheet();
      expect(find.text('Place a bid'), findsOneWidget);
      expect(
        app.words('amount-notice'),
        'A bid cannot be taken back. Of two equal bids, the first accepted by LCM wins.',
      );
      expect(find.textContaining('Demo'), findsNothing);
      expect(find.textContaining('made up'), findsNothing);
      expect(_keyed(laptop ? 'amount-box' : 'amount-value'), findsOneWidget);
    });
  }
}
