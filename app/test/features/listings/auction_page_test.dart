// An auction's page in every state it can be in, on the phone (W1) and in a laptop window (W2): the one line that
// says where the viewer stands, the countdown, and the buttons. The practice copy draws the same page as the server
// build, so each state is put into the phone's memory as a listing and its page is opened. What only the server
// build can show (no bid button before the full read, "Reconnecting…", the page with no copy) is in
// app/test_server/auction_live_test.dart.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/confirm_sheet.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/listings/data/auction_words.dart';
import 'package:lcm/features/listings/data/demo_listings.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/did_it_sell_sheet.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

const Seller _covy = Seller(id: 'covy', name: 'Covy Stuhl', major: 'Finance', classYear: 2027, verified: true);

final DateTime _later = appTestNow.add(const Duration(hours: 2));
final DateTime _before = appTestNow.subtract(const Duration(hours: 1));

/// A running auction: top bid $45 after [bids] bids (or a $45 starting bid with none).
Auction _live({int bids = 3, bool leading = false, bool bidByMe = false}) =>
    Auction(currentBid: 45, bidCount: bids, endsAt: _later, leading: leading, bidByMe: bidByMe);

/// An auction whose end LCM has recorded.
Auction _ended({
  int bids = 3,
  bool bidByMe = false,
  bool wonByMe = false,
  String? winnerName,
  String? chatId,
}) =>
    Auction(
      currentBid: 45,
      bidCount: bids,
      endsAt: _before,
      state: AuctionState.ended,
      recorded: true,
      bidByMe: bidByMe,
      wonByMe: wonByMe,
      winnerName: winnerName,
      chatId: chatId,
    );

/// One state of the page: who looks, the auction, and what the page must show.
class _State {
  const _State(
    this.name, {
    required this.auction,
    required this.status,
    this.mine = false,
    this.bid,
    this.bidPressable = true,
    this.sellerWon = false,
  });

  final String name;
  final Auction auction;

  /// True: the viewer is the seller.
  final bool mine;

  /// The status line, or null for none.
  final String? status;

  /// The words on the bid button, or null for no bid button.
  final String? bid;
  final bool bidPressable;

  /// True: the seller's two buttons of an auction that ended with a winner show.
  final bool sellerWon;

  bool get live => auction.isLiveAt(appTestNow);
}

/// Every row of the status table (spec 7.7), in its order, with the buttons its row of the buttons table gives.
final List<_State> _states = <_State>[
  _State(
    'canceled',
    auction: Auction(currentBid: 45, bidCount: 3, endsAt: _later, state: AuctionState.canceled, recorded: true),
    status: canceledWords,
  ),
  _State(
    'past its end and not recorded yet, to the student who led: never "lost"',
    auction: Auction(currentBid: 45, bidCount: 3, endsAt: _before, leading: true, bidByMe: true),
    status: recordingWords,
  ),
  _State(
    'past its end and not recorded yet, to the seller',
    auction: Auction(currentBid: 45, bidCount: 3, endsAt: _before),
    mine: true,
    status: recordingWords,
  ),
  _State(
    'the seller: recorded, with a winner',
    auction: _ended(winnerName: 'dov.brenner', chatId: 'chat-won'),
    mine: true,
    status: 'dov.brenner won at \$45.',
    sellerWon: true,
  ),
  _State('the seller: recorded, nobody bid', auction: _ended(bids: 0), mine: true, status: sellerNobodyBidWords),
  _State('the seller: recorded, bids, no winner named', auction: _ended(), mine: true, status: 'The top bid was \$45.'),
  _State('the seller: live, with bids', auction: _live(), mine: true, status: sellerHasBidsWords),
  _State('the seller: live, no bids', auction: _live(bids: 0), mine: true, status: null),
  _State(
    'a student: recorded, won',
    auction: _ended(bidByMe: true, wonByMe: true, chatId: 'chat-won'),
    status: 'You won this at \$45.',
  ),
  _State('a student: recorded, bid and lost', auction: _ended(bidByMe: true), status: 'Another student won at \$45.'),
  _State('a student: recorded, bids, never bid', auction: _ended(), status: 'The top bid was \$45.'),
  _State('a student: recorded, nobody bid', auction: _ended(bids: 0), status: nobodyBidWords),
  _State(
    'a student: live, leading',
    auction: _live(leading: true, bidByMe: true),
    status: leadingWords,
    bid: topBidIsYoursLabel,
    bidPressable: false,
  ),
  _State('a student: live, outbid', auction: _live(bidByMe: true), status: outbidWords, bid: bidAgainLabel),
  _State('a student: live, never bid', auction: _live(), status: null, bid: 'Place bid'),
];

Listing _listing(_State state) => Listing(
      id: 'lot',
      title: 'Oak desk',
      price: 20,
      categorySlug: 'other',
      condition: ListingCondition.good,
      description: 'Solid oak.',
      seller: state.mine ? currentStudent : _covy,
      pickupSpot: 'Lander lobby',
      postedAt: appTestNow.subtract(const Duration(hours: 3)),
      photoCount: 1,
      auction: state.auction,
    );

Finder _keyed(String key) => find.byKey(Key(key));

String? _words(WidgetTester tester, String key) => tester.widget<Text>(_keyed(key)).data;

String _at(WidgetTester tester) {
  final GoRouter router = containerOf(tester).read(appRouterProvider);
  return router.routeInformationParser.restoreRouteInformation(router.routerDelegate.currentConfiguration)!.uri
      .toString();
}

/// The app as the demo student, on the phone or in a laptop window, with [state]'s page open.
Future<void> _open(WidgetTester tester, _State state, {required bool laptop}) async {
  if (laptop) {
    await pumpApp(tester, sessionId: demoStudentId);
    await useWindow(tester, laptopWindow);
  } else {
    await pumpApp(tester, signedIn: true);
  }
  containerOf(tester).read(postedListingsProvider.notifier).add(_listing(state));
  await tester.pump();
  await openAddress(tester, RoutePaths.listing('lot'));
}

/// True when the thing with the key [first] comes before the one with [second] as a page is read: above it, or on
/// its line and to its left.
bool _readBefore(WidgetTester tester, String first, String second) {
  final Offset a = tester.getTopLeft(_keyed(first));
  final Offset b = tester.getTopLeft(_keyed(second));
  return a.dy < b.dy || (a.dy == b.dy && a.dx < b.dx);
}

/// The words on the button with [key] and whether it can be pressed: the phone's blue button, or the laptop's.
({String label, bool pressable, bool solid}) _button(WidgetTester tester, String key, {required bool laptop}) {
  if (laptop) {
    final DeskButton button = tester.widget<DeskButton>(_keyed(key));
    return (label: button.label, pressable: button.onTap != null, solid: button.kind == DeskButtonKind.filled);
  }
  final MainButton button = tester.widget<MainButton>(_keyed(key));
  return (label: button.label, pressable: button.onPressed != null, solid: true);
}

void _expectState(WidgetTester tester, _State state, {required bool laptop}) {
  // The status line: its own words, or no line at all.
  if (state.status == null) {
    expect(_keyed('detail-auction-status'), findsNothing);
  } else {
    expect(_words(tester, 'detail-auction-status'), state.status);
  }
  // The practice copy has no live link, so it never says it is reconnecting, and nothing is out of date.
  expect(_keyed('detail-auction-reconnecting'), findsNothing);
  expect(_keyed('detail-stale'), findsNothing);
  // The countdown and the "Live" chip follow the auction.
  expect(_words(tester, 'detail-countdown'), state.live ? '2h 0m' : 'Ended');
  expect(find.text('Live'), state.live ? findsOneWidget : findsNothing);
  expect(
    _words(tester, 'detail-next-bid'),
    state.live
        ? '${state.auction.bidCount == 0 ? 'No bids yet' : '3 bids'} · next bid at least '
            '\$${state.auction.bidCount == 0 ? 45 : 50}'
        : '${state.auction.bidCount == 0 ? 'No bids' : '3 bids'} · bidding has closed',
  );
  // The rules line: the step and the end time until the end time has passed, the words after the dot tied together
  // so that they share a line; after it only when it ended, because the step no longer matters to anyone.
  expect(
    _words(tester, 'detail-auction-rules'),
    state.auction.endsAt.isAfter(appTestNow)
        ? 'Bids go up by at least \$5 · ends\u00A0today\u00A0at\u00A02:00\u00A0PM'
        : 'Ended today at 11:00\u00A0AM',
  );

  // The buttons. "Take it down" is the seller's alone, and only where the status line tells them to.
  final bool takeDown = state.status == sellerNobodyBidWords;
  expect(_keyed('detail-take-down'), takeDown ? findsOneWidget : findsNothing);
  if (state.mine) {
    expect(_keyed('detail-bid'), findsNothing);
    expect(_keyed('detail-message'), findsNothing);
    expect(_keyed('detail-did-it-sell'), state.sellerWon ? findsOneWidget : findsNothing);
    expect(_keyed('detail-message-winner'), state.sellerWon ? findsOneWidget : findsNothing);
    if (laptop) {
      // The laptop keeps the line and "Edit listing" in every state; the buttons of an ended auction come first.
      expect(find.text('This is your listing'), findsOneWidget);
      expect(_button(tester, 'detail-edit', laptop: true).solid, !state.sellerWon && !takeDown);
      if (takeDown) {
        final ({String label, bool pressable, bool solid}) down = _button(tester, 'detail-take-down', laptop: true);
        expect((down.label, down.pressable, down.solid), (takeDownLabel, true, true));
        expect(_readBefore(tester, 'detail-take-down', 'detail-edit'), isTrue);
      }
      if (state.sellerWon) {
        final ({String label, bool pressable, bool solid}) sell = _button(tester, 'detail-did-it-sell', laptop: true);
        expect((sell.label, sell.pressable, sell.solid), (didItSellTitle, true, true));
        final ({String label, bool pressable, bool solid}) chat =
            _button(tester, 'detail-message-winner', laptop: true);
        expect((chat.label, chat.pressable, chat.solid), ('Message dov.brenner', true, false));
        // In reading order: "Did it sell?", the winner's chat, then "Edit listing" (they wrap in a narrow column).
        expect(_readBefore(tester, 'detail-did-it-sell', 'detail-message-winner'), isTrue);
        expect(_readBefore(tester, 'detail-message-winner', 'detail-edit'), isTrue);
      }
    } else {
      // The phone's bar holds the line alone, or the buttons of an ended auction in its place.
      expect(find.text('This is your listing'), state.sellerWon || takeDown ? findsNothing : findsOneWidget);
      if (takeDown) {
        final ({String label, bool pressable, bool solid}) down = _button(tester, 'detail-take-down', laptop: false);
        expect((down.label, down.pressable), (takeDownLabel, true));
      }
      if (state.sellerWon) {
        expect(_button(tester, 'detail-did-it-sell', laptop: false).label, didItSellTitle);
        expect(
          find.descendant(of: _keyed('detail-message-winner'), matching: find.text('Message')),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('Message dov.brenner'), findsOneWidget);
      }
    }
    return;
  }
  expect(find.text('This is your listing'), findsNothing);
  expect(_keyed('detail-did-it-sell'), findsNothing);
  expect(_keyed('detail-message-winner'), findsNothing);
  expect(_keyed('detail-message'), findsOneWidget);
  final String? bid = state.bid;
  if (bid == null) {
    // Not live: one button, to the seller.
    expect(_keyed('detail-bid'), findsNothing);
    expect(_button(tester, 'detail-message', laptop: laptop).label, 'Message seller');
  } else {
    final ({String label, bool pressable, bool solid}) button = _button(tester, 'detail-bid', laptop: laptop);
    expect((button.label, button.pressable, button.solid), (bid, state.bidPressable, true));
    // Beside it the way to message the seller: the quiet "Message" on the phone, spelled out on the laptop.
    expect(
      find.descendant(of: _keyed('detail-message'), matching: find.text(laptop ? 'Message seller' : 'Message')),
      findsOneWidget,
    );
  }
}

/// The tests both layouts share: W1 on the phone, W2 in a laptop window.
void _pageTests({required bool laptop}) {
  final void Function(String, Future<void> Function(WidgetTester)) run = laptop ? testOnDesktop : testOnPhone;

  for (final _State state in _states) {
    run(state.name, (WidgetTester tester) async {
      await _open(tester, state, laptop: laptop);
      _expectState(tester, state, laptop: laptop);
      expect(tester.takeException(), isNull);
    });
  }

  run('the greyed "Top bid is yours" opens nothing; "Bid again" opens the bid sheet at the lowest bid', (
    WidgetTester tester,
  ) async {
    await _open(tester, _states.firstWhere((_State s) => s.bid == topBidIsYoursLabel), laptop: laptop);
    await tester.tap(_keyed('detail-bid'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Place a bid'), findsNothing);

    // The made-up rival takes the lead: the page says so and the button wakes up, with no press.
    containerOf(tester).read(listingWritesProvider).rivalBid('lot');
    await tester.pumpAndSettle();
    expect(_words(tester, 'detail-auction-status'), outbidWords);
    final ({String label, bool pressable, bool solid}) again = _button(tester, 'detail-bid', laptop: laptop);
    expect((again.label, again.pressable), (bidAgainLabel, true));
    await tester.tap(_keyed('detail-bid'));
    await tester.pumpAndSettle();
    expect(find.text('Place a bid'), findsOneWidget);
    expect(_button(tester, 'amount-confirm', laptop: laptop).label, 'Bid \$55');

    // The bid goes through: the page behind reads "You have the top bid." and the button is greyed again.
    await tester.tap(_keyed('amount-confirm'));
    await tester.pumpAndSettle();
    expect(find.text('Bid placed'), findsOneWidget);
    expect(find.textContaining('You are the top bidder at \$55'), findsOneWidget);
    await tester.tap(_keyed('sheet-done'));
    await tester.pumpAndSettle();
    expect(_words(tester, 'detail-auction-status'), leadingWords);
    final ({String label, bool pressable, bool solid}) mine = _button(tester, 'detail-bid', laptop: laptop);
    expect((mine.label, mine.pressable), (topBidIsYoursLabel, false));
  });

  run('the winner\'s "Message seller" opens the chat that says they won; anyone else\'s opens the message sheet', (
    WidgetTester tester,
  ) async {
    await _open(tester, _states.firstWhere((_State s) => s.auction.wonByMe), laptop: laptop);
    await tester.tap(_keyed('detail-message'));
    await tester.pumpAndSettle();
    expect(_at(tester), RoutePaths.chat('chat-won'));
    expect(_keyed('message-send'), findsNothing);
  });

  run('a student who lost writes to the seller through the message sheet', (WidgetTester tester) async {
    await _open(tester, _states.firstWhere((_State s) => s.status == 'Another student won at \$45.'), laptop: laptop);
    await tester.tap(_keyed('detail-message'));
    await tester.pumpAndSettle();
    expect(_keyed('message-send'), findsOneWidget);
    expect(_at(tester), RoutePaths.listing('lot'));
  });

  run('the seller\'s "Message" opens the winner\'s chat, and "Did it sell?" asks before taking the listing down', (
    WidgetTester tester,
  ) async {
    final _State won = _states.firstWhere((_State s) => s.sellerWon);
    await _open(tester, won, laptop: laptop);
    await tester.tap(_keyed('detail-did-it-sell'));
    await tester.pumpAndSettle();
    expect(find.text(takeDownTitle), findsOneWidget);
    expect(find.text(takeDownLine), findsOneWidget);
    expect(find.descendant(of: _keyed('takedown-confirm'), matching: find.text(takeDownLabel)), findsOneWidget);
    // "Keep it" changes nothing: the listing is still up.
    await tester.tap(_keyed('takedown-cancel'));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(listingByIdProvider('lot'))!.isAvailable, isTrue);

    await tester.tap(_keyed('detail-message-winner'));
    await tester.pumpAndSettle();
    expect(_at(tester), RoutePaths.chat('chat-won'));
  });

  run('the seller\'s "Take it down" on an auction nobody bid on is the edit form\'s Delete: the same question, and the '
      'listing comes down', (WidgetTester tester) async {
    await _open(tester, _states.firstWhere((_State s) => s.status == sellerNobodyBidWords), laptop: laptop);

    /// The words of the question on screen, top to bottom.
    List<String?> question() => <String?>[
          for (final Text words in tester.widgetList<Text>(
            find.descendant(of: find.byType(ConfirmSheet), matching: find.byType(Text)),
          ))
            words.data,
        ];

    // What "Delete listing" asks on the edit form of the same auction.
    await openAddress(tester, RoutePaths.editListing('lot'));
    await tester.tap(_keyed('post-delete'));
    await tester.pumpAndSettle();
    final List<String?> formAsks = question();
    expect(formAsks.first, 'Delete this listing?');
    await tester.tap(_keyed('delete-cancel'));
    await tester.pumpAndSettle();
    containerOf(tester).read(appRouterProvider).pop();
    await tester.pumpAndSettle();
    expect(_at(tester), RoutePaths.listing('lot'));

    // The page's button asks the same, word for word; "Keep it" changes nothing.
    await tester.tap(_keyed('detail-take-down'));
    await tester.pumpAndSettle();
    expect(question(), formAsks);
    await tester.tap(_keyed('delete-cancel'));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(listingByIdProvider('lot'))!.isAvailable, isTrue);

    // "Delete" takes it down. Nobody won, so there is no buyer to ask about, and one sentence says what happened.
    await tester.tap(_keyed('detail-take-down'));
    await tester.pumpAndSettle();
    await tester.tap(_keyed('delete-confirm'));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(listingByIdProvider('lot'))!.isAvailable, isFalse);
    expect(find.byType(DidItSellSheet), findsNothing);
    expect(find.text('Listing deleted. Bookmarks show it as no longer available for 30 days.'), findsOneWidget);
    // The page stays, on the listing as it is now: taken down, with nothing left to press.
    expect(_at(tester), RoutePaths.listing('lot'));
    expect(_keyed('detail-unavailable'), findsOneWidget);
    expect(_keyed('detail-take-down'), findsNothing);
    expect(_keyed('detail-action-bar'), findsNothing);
    expect(tester.takeException(), isNull);
    await toastGone(tester);
  });
}

void main() {
  group('W1: an auction\'s page in each state, on the phone:', () => _pageTests(laptop: false));
  group('W2: an auction\'s page in each state, in a laptop window:', () => _pageTests(laptop: true));
}
