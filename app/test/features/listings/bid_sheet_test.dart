// The practice copy's bid sheet and offer sheet, for three faults seen in Safari on 2026-12-27:
//
//   F1  "Bid placed" went on saying "You are the top bidder" after a rival had bid more. Its sentence now follows the
//       auction in the store while it shows.
//   F2  A dot typed in the laptop's box was dropped without a word, so 7.5 became $75. The box now shows it, the
//       sheet says "Whole dollars only, no cents." in red, and nothing is sent until the box holds digits alone.
//   F5  In a short phone window (an iPhone SE inside Safari's bars) the sheet opens taller than half the window, so
//       that the "Done" button of "Bid placed" is whole inside it.
//
// The server build's sheet is in test_server/auction_bid_test.dart.
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/listings/data/auction_words.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_words.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/amount_sheet.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';

import '../../support/dashboard_driver.dart';
import '../../support/practice_sales.dart';
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

Finder _keyed(String key) => find.byKey(Key(key));

/// The headphones: an auction another student posted, at a top bid of $95 in steps of $5.
const String _headphones = 'e1';

/// A textbook at a fixed price: "Make offer" opens the offer sheet on it.
const String _textbook = 't1';

/// A short phone window: an iPhone SE's screen less Safari's own bars.
const Size _shortPhone = Size(375, 548);

/// The demo student signed in, on the phone or (with [window]) in a browser window of that size, with the page of
/// the listing [id] open.
Future<void> _openListing(WidgetTester tester, String id, {Size? window}) async {
  await pumpApp(tester, sessionId: demoStudentId, overrides: <Override>[withoutPracticeSaleChats]);
  if (window != null) await useWindow(tester, window);
  await openAddress(tester, RoutePaths.listing(id));
}

Future<void> _press(WidgetTester tester, String key) async {
  await tester.tap(_keyed(key));
  await tester.pumpAndSettle();
}

/// The headphones as the store has them now.
Auction _auction(WidgetTester tester) => containerOf(tester).read(listingByIdProvider(_headphones))!.auction!;

/// The laptop dialog's main button.
DeskButton _confirm(WidgetTester tester) => tester.widget<DeskButton>(_keyed('amount-confirm'));

/// The sheet's red sentence.
String _problem(WidgetTester tester) => tester.widget<ErrorLine>(_keyed('amount-problem')).message;

void main() {
  // A real font, so "the button is whole" says what a reader sees (the stand-in's letters are twice as wide).
  setUpAll(loadRealFontOnPhone);

  for (final bool laptop in <bool>[false, true]) {
    (laptop ? testOnDesktop : testOnPhone)(
        'F1: "Bid placed" follows the auction: a rival\'s bid changes its sentence with no tap, '
        '${laptop ? 'in a laptop window' : 'on the phone'}', (WidgetTester tester) async {
      await _openListing(tester, _headphones, window: laptop ? laptopWindow : null);
      containerOf(tester).read(rivalBidderProvider.notifier).set(on: true);
      await _press(tester, 'detail-bid');
      await _press(tester, 'amount-confirm');
      expect(find.text('Bid placed'), findsOneWidget);
      expect(
        find.text(
          'You are the top bidder at \$100 on "Sony WH-1000XM4 noise-cancelling headphones". The listing shows your '
          'bid now.',
        ),
        findsOneWidget,
      );
      expect(_auction(tester).currentBid, 100);

      // The made-up rival bids three seconds after the sheet opened, while "Bid placed" is still showing.
      await tester.pump(rivalBidDelay);
      await tester.pump();
      expect(_auction(tester).currentBid, 105, reason: 'the rival has bid');
      expect(find.text('Bid placed'), findsOneWidget);
      expect(find.text('Your \$100 bid was placed. Another student has bid more since.'), findsOneWidget);
      expect(find.text(bidPlacedOutbidWords(100)), findsOneWidget);
      expect(find.textContaining('You are the top bidder'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testOnPhone(
      'F5: in a short phone window (375 x 548) the "Done" button of "Bid placed" is whole inside the sheet, with each '
      'sentence it comes to hold', (WidgetTester tester) async {
    await _openListing(tester, _headphones, window: _shortPhone);
    containerOf(tester).read(rivalBidderProvider.notifier).set(on: true);
    await _press(tester, 'detail-bid');
    await _press(tester, 'amount-confirm');
    expect(find.text('Bid placed'), findsOneWidget);

    void expectDoneWhole(String when) {
      final Rect sheet = tester.getRect(find.byType(AmountSheet));
      final Rect done = tester.getRect(_keyed('sheet-done'));
      final Rect tick =
          tester.getRect(find.descendant(of: find.byType(AmountSheet), matching: find.byIcon(AppIcons.done)));
      expect(sheet.bottom, lessThanOrEqualTo(_shortPhone.height), reason: '$when: the sheet ends inside the window');
      expect(sheet.top, greaterThanOrEqualTo(0), reason: '$when: the sheet starts inside the window');
      // The sheet's own margins: 32 above its first thing, 24 under its last.
      expect(tick.top, greaterThanOrEqualTo(sheet.top + AppSpace.s32), reason: '$when: the tick is whole');
      expect(done.bottom, lessThanOrEqualTo(sheet.bottom - AppSpace.s24), reason: '$when: "Done" is whole');
      expect(done.height, greaterThanOrEqualTo(AppMetrics.minTapTarget), reason: '$when: "Done" keeps its height');
      // A column too tall for its sheet is an error in a test, as it is a cut-off button on a phone.
      expect(tester.takeException(), isNull, reason: when);
    }

    expect(find.textContaining('You are the top bidder at \$100'), findsOneWidget);
    expectDoneWhole('leading');
    // Half the window would not have held it: that is why the sheet opens taller here.
    expect(tester.getRect(find.byType(AmountSheet)).height, greaterThan(_shortPhone.height / 2));

    // The rival bids: the sentence changes inside the sheet that is already open, and still fits.
    await tester.pump(rivalBidDelay);
    await tester.pump();
    expect(find.text(bidPlacedOutbidWords(100)), findsOneWidget);
    expectDoneWhole('outbid');

    await _press(tester, 'sheet-done');
    expect(find.text('Bid placed'), findsNothing);
  });

  group('F2: a dot typed in the laptop\'s box is shown and answered, not dropped', () {
    testOnDesktop('a bid: 7.5 stays 7.5, the line says whole dollars only, and nothing is sent', (
      WidgetTester tester,
    ) async {
      await _openListing(tester, _headphones, window: laptopWindow);
      final int least = nextBidFloor(containerOf(tester).read(listingByIdProvider(_headphones))!);
      await _press(tester, 'detail-bid');
      expect(typedIn(tester, 'amount-box'), '$least');

      // "100.5" used to become $1,005: above the least, so the button would have sent it.
      for (final String typed in <String>['100.5', '7.5', '12.']) {
        await typeIn(tester, 'amount-box', typed);
        expect(typedIn(tester, 'amount-box'), typed, reason: 'the box shows what was typed');
        expect(_problem(tester), 'Whole dollars only, no cents.', reason: typed);
        expect(_problem(tester), wholeDollarsWords);
        expect(_confirm(tester).onTap, isNull, reason: '$typed: the button is greyed');
        expect(_confirm(tester).label, 'Bid', reason: '$typed: the greyed button names no amount');
        // Enter presses the button, and the button sends nothing.
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(find.text('Bid placed'), findsNothing, reason: typed);
        expect(_auction(tester).currentBid, least - 5, reason: '$typed: no bid was placed');
      }

      // Letters and a minus sign still do not go in.
      await typeIn(tester, 'amount-box', '-1x2');
      expect(typedIn(tester, 'amount-box'), '12');
      expect(_problem(tester), 'Your bid must be at least \$$least.');

      // Nor does a comma: it stands between thousands, and what it leaves is the amount that was meant.
      await typeIn(tester, 'amount-box', '1,200');
      expect(typedIn(tester, 'amount-box'), '1200');
      expect(_keyed('amount-problem'), findsNothing);
      expect(_confirm(tester).label, 'Bid \$1,200');

      // The plus button starts again from the least LCM takes, and the sentence goes.
      await typeIn(tester, 'amount-box', '7.5');
      await _press(tester, 'amount-plus');
      expect(typedIn(tester, 'amount-box'), '$least');
      expect(_keyed('amount-problem'), findsNothing);

      // Digits alone: the sentence goes and the bid is sent.
      await typeIn(tester, 'amount-box', '7.5');
      await typeIn(tester, 'amount-box', '${least + 2}');
      expect(_keyed('amount-problem'), findsNothing);
      expect(_confirm(tester).label, 'Bid \$${least + 2}');
      await _press(tester, 'amount-confirm');
      expect(find.text('Bid placed'), findsOneWidget);
      expect(_auction(tester).currentBid, least + 2);
      expect(tester.takeException(), isNull);
    });

    testOnDesktop('an offer: 7.5 stays 7.5, the line says whole dollars only, and no message is sent', (
      WidgetTester tester,
    ) async {
      await _openListing(tester, _textbook, window: laptopWindow);
      await _press(tester, 'detail-offer');
      expect(find.text('Make an offer'), findsOneWidget);

      for (final String typed in <String>['7.5', '30.50']) {
        await typeIn(tester, 'amount-box', typed);
        expect(typedIn(tester, 'amount-box'), typed, reason: 'the box shows what was typed');
        expect(_problem(tester), 'Whole dollars only, no cents.', reason: typed);
        expect(_confirm(tester).onTap, isNull, reason: '$typed: the button is greyed');
        expect(_confirm(tester).label, 'Offer', reason: '$typed: the greyed button names no amount');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump(messageSendLatency);
        await tester.pumpAndSettle();
        expect(find.text('Offer sent'), findsNothing, reason: typed);
        expect(containerOf(tester).read(chatArchiveProvider).all, isEmpty, reason: '$typed: no offer was sent');
      }

      await typeIn(tester, 'amount-box', '30');
      expect(_keyed('amount-problem'), findsNothing);
      expect(_confirm(tester).label, 'Offer \$30');
      await tester.tap(_keyed('amount-confirm'));
      await tester.pump(messageSendLatency);
      await tester.pumpAndSettle();
      expect(find.text('Offer sent'), findsOneWidget);
      expect(containerOf(tester).read(chatArchiveProvider).all.single.latest!.text, 'Offer: \$30');
      expect(tester.takeException(), isNull);
    });
  });
}
