// Unit tests for the words about an auction (U1, U2, U3): which line its page shows in each state, the server's own
// sentences written once more, the two lines and the page of each of the nine notices, and when LCM asks a second
// time before sending a bid.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/listings/data/auction_words.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/notifications/data/auction_notifications.dart';

import '../../support/test_container.dart';

/// What a reader may know about auction of listing 40: closed at $45 after three bids, nothing of it theirs, and
/// no chat. Each notice below changes only what its reader is.
AuctionNoticeFacts _facts({
  bool open = false,
  bool mine = false,
  bool bidByMe = false,
  bool wonByMe = false,
  int bidCount = 3,
  int? top = 45,
  String? winner,
  String? chat,
}) =>
    (
      open: open,
      mine: mine,
      bidByMe: bidByMe,
      wonByMe: wonByMe,
      bidCount: bidCount,
      topBidDollars: top,
      winnerName: winner,
      listingId: '40',
      chatId: chat,
    );

/// The notice [kind] about the oak desk, for a reader who knows [facts].
({String first, String second, String route}) _notice(AuctionNotice kind, AuctionNoticeFacts? facts) =>
    auctionNoticeWords(kind, facts, 'Oak desk');

/// An auction at $45 with three bids that ends in an hour.
final Auction _live = Auction(currentBid: 45, bidCount: 3, endsAt: testNow.add(const Duration(hours: 1)));

/// The same one after its end, with the result stored.
final Auction _over = Auction(
  currentBid: 45,
  bidCount: 3,
  endsAt: testNow.subtract(const Duration(hours: 1)),
  state: AuctionState.ended,
  recorded: true,
);

String? _student(Auction auction) => auctionStatusWords(mine: false, auction: auction, now: testNow);

String? _seller(Auction auction) => auctionStatusWords(mine: true, auction: auction, now: testNow);

void main() {
  group('U1: the status line of an auction\'s page', () {
    test('anyone: canceled, and past its end before LCM stored the result', () {
      final Auction canceled = _over.copyWith(state: AuctionState.canceled);
      // The clock reached the end, and the app was not told anything yet.
      final Auction pastByTheClock = _live.copyWith(endsAt: testNow);
      // The server said it ended, a little before this phone's clock got there.
      final Auction saidEnded = _live.copyWith(state: AuctionState.ended);
      for (final bool mine in <bool>[true, false]) {
        String? words(Auction a) => auctionStatusWords(mine: mine, auction: a, now: testNow);
        expect(words(canceled), 'This auction was canceled.');
        expect(words(pastByTheClock), 'LCM is recording the result.');
        expect(words(saidEnded), 'LCM is recording the result.');
      }
      // The one who led to the end is not told they lost while the result is being recorded.
      expect(_student(saidEnded.copyWith(bidByMe: true)), 'LCM is recording the result.');
      expect(_student(pastByTheClock.copyWith(bidByMe: true, leading: true)), 'LCM is recording the result.');
    });

    test('the seller', () {
      expect(_seller(_over.copyWith(winnerName: 'dov.brenner')), 'dov.brenner won at \$45.');
      expect(
        _seller(_over.copyWith(bidCount: 0)),
        'Nobody bid. Take it down, then post it again to try once more.',
      );
      expect(_seller(_over), 'The top bid was \$45.');
      expect(
        _seller(_live),
        'It has bids, so its price rules and end time are fixed. Only LCM staff can cancel it.',
      );
      expect(_seller(_live.copyWith(bidCount: 0)), isNull);
    });

    test('a student', () {
      expect(_student(_over.copyWith(bidByMe: true, wonByMe: true)), 'You won this at \$45.');
      expect(_student(_over.copyWith(bidByMe: true)), 'Another student won at \$45.');
      expect(_student(_over), 'The top bid was \$45.');
      expect(_student(_over.copyWith(bidCount: 0)), 'Nobody bid.');
      expect(_student(_live.copyWith(bidByMe: true, leading: true)), 'You have the top bid.');
      expect(_student(_live.copyWith(bidByMe: true)), 'You were outbid.');
      expect(_student(_live), isNull);
    });
  });

  test('U1: the five sentences that are the server\'s own are its words, letter for letter', () {
    expect(wonLineWords('dov.brenner', 45), 'dov.brenner won this at \$45.');
    expect(wonLineWords('dov.brenner', 1200), 'dov.brenner won this at \$1,200.');
    expect(auctionEndedNoEditWords, 'This auction has ended, so the listing can no longer be changed.');
    expect(auctionHasBidsWords, 'This auction has bids, so only LCM staff can cancel it.');
    expect(
      unsoldTooEarlyWords,
      'This can be marked as not sold three days after the auction closed, if the winner has not answered by then.',
    );
    expect(unsoldWinnerAnsweredWords, 'The winner answered you, so this cannot be marked as not sold.');
  });

  group('U2: the two lines of each notice, and the page a tap opens', () {
    final String listing = RoutePaths.listing('40');
    final String chat = RoutePaths.chat('9');

    test('N1, outbid: the top bid while it is open, "it has ended" after; the listing', () {
      expect(
        _notice(AuctionNotice.outbid, _facts(open: true, bidByMe: true, top: 50)),
        (first: 'Someone bid more than you', second: 'Oak desk · top bid \$50', route: listing),
      );
      expect(
        _notice(AuctionNotice.outbid, _facts(bidByMe: true, top: 50)),
        (first: 'Someone bid more than you', second: 'Oak desk · it has ended', route: listing),
      );
    });

    test('N2, won: the chat with the seller, or the listing when there is none', () {
      final AuctionNoticeFacts won = _facts(bidByMe: true, wonByMe: true, chat: '9');
      expect(
        _notice(AuctionNotice.won, won),
        (first: 'You won at \$45', second: 'Oak desk · message the seller to arrange pickup', route: chat),
      );
      expect(_notice(AuctionNotice.won, _facts(bidByMe: true, wonByMe: true)).route, listing);
      expect(_notice(AuctionNotice.won, _facts(wonByMe: true, top: 1200, chat: '9')).first, 'You won at \$1,200');
    });

    test('N3, closed, to the seller of an auction with bids: who won; the chat, or the listing', () {
      expect(
        _notice(AuctionNotice.closed, _facts(mine: true, winner: 'dov.brenner', chat: '9')),
        (
          first: 'dov.brenner won your auction at \$45',
          second: 'Oak desk · message them to arrange pickup',
          route: chat,
        ),
      );
      expect(_notice(AuctionNotice.closed, _facts(mine: true, winner: 'dov.brenner')).route, listing);
    });

    test('N4, closed, to a student who bid and lost: no name; the listing', () {
      expect(
        _notice(AuctionNotice.closed, _facts(bidByMe: true)),
        (
          first: 'An auction you bid on has ended',
          second: 'Oak desk · another student won at \$45',
          route: listing,
        ),
      );
    });

    test('N5, closed, to the seller of an auction nobody bid on: the listing', () {
      expect(
        _notice(AuctionNotice.closed, _facts(mine: true, bidCount: 0, top: null)),
        (
          first: 'Your auction ended with no bids',
          second: 'Oak desk · take it down, or post it again',
          route: listing,
        ),
      );
    });

    test('N6 and N8, canceled, to a bidder and to a follower who never bid: the listing', () {
      expect(
        _notice(AuctionNotice.canceled, _facts(bidByMe: true)),
        (
          first: 'An auction you bid on was canceled',
          second: 'Oak desk · your bid no longer counts',
          route: listing,
        ),
      );
      expect(
        _notice(AuctionNotice.canceled, _facts()),
        (first: 'An auction you follow was canceled', second: 'Oak desk', route: listing),
      );
    });

    test('N7, canceled, to the seller: "its bidders were told" only when it had bids; the listing', () {
      expect(
        _notice(AuctionNotice.canceled, _facts(mine: true)),
        (first: 'LCM staff canceled your auction', second: 'Oak desk · its bidders were told', route: listing),
      );
      expect(
        _notice(AuctionNotice.canceled, _facts(mine: true, bidCount: 0, top: null)),
        (first: 'LCM staff canceled your auction', second: 'Oak desk', route: listing),
      );
    });

    test('N9, closed, to the winner once the seller marked it as not sold: the chat, or the listing', () {
      expect(
        _notice(AuctionNotice.closed, _facts(bidByMe: true, wonByMe: true, chat: '9')),
        (
          first: 'The seller marked this as not sold',
          second: 'Oak desk · you can no longer rate the seller for it',
          route: chat,
        ),
      );
      expect(_notice(AuctionNotice.closed, _facts(bidByMe: true, wonByMe: true)).route, listing);
    });

    test('the closed rows are told apart in this order: the seller\'s, the winner\'s, then a bidder\'s', () {
      // A seller's row never reads as a bidder's, whatever else the view says.
      expect(
        _notice(AuctionNotice.closed, _facts(mine: true, bidByMe: true, wonByMe: true, winner: 'dov.brenner')).first,
        'dov.brenner won your auction at \$45',
      );
      expect(_notice(AuctionNotice.closed, _facts()).first, 'An auction you bid on has ended');
    });

    test('with no auction (it is gone, or the server is one release older): today\'s words, and no page', () {
      const Map<AuctionNotice, String> plain = <AuctionNotice, String>{
        AuctionNotice.outbid: 'Someone bid more than you',
        AuctionNotice.won: 'You won an auction',
        AuctionNotice.closed: 'An auction you follow has ended',
        AuctionNotice.canceled: 'An auction you follow was canceled',
      };
      expect(plain.keys, AuctionNotice.values);
      for (final MapEntry<AuctionNotice, String> row in plain.entries) {
        expect(_notice(row.key, null), (first: row.value, second: 'Oak desk', route: ''));
        expect(
          auctionNoticeWords(row.key, null, null),
          (first: row.value, second: 'It is no longer on LCM.', route: ''),
        );
      }
    });
  });

  test('U3: LCM asks a second time above twice the lowest bid, and not at exactly twice', () {
    expect(bidNeedsSecondAsk(floor: 105, amount: 211), isTrue);
    expect(bidNeedsSecondAsk(floor: 105, amount: 210), isFalse);
    expect(bidNeedsSecondAsk(floor: 105, amount: 105), isFalse);
    expect(askAgainWords(105, 500), 'That is more than twice the lowest bid (\$105). Press again to bid \$500.');
    expect(yesBidLabel(500), 'Yes, bid \$500');
  });

  test('U4: whole dollars: one sentence, a dot is told from digits, and a box lets the dot in but no comma', () {
    expect(wholeDollarsWords, 'Whole dollars only, no cents.');
    for (final String typed in <String>['7.5', '5.50', '.', '12.', '1,200.50']) {
      expect(hasCents(typed), isTrue, reason: typed);
    }
    // A comma stands between thousands: "1,200" is whole dollars.
    for (final String typed in <String>['', '7', '75', '100000', '1,200', ',']) {
      expect(hasCents(typed), isFalse, reason: typed);
    }
    // What a box for dollars lets in, one character at a time: digits and the dot; nothing else, the comma neither.
    for (final String key in <String>['0', '5', '9', '.']) {
      expect(dollarKeys.hasMatch(key), isTrue, reason: key);
    }
    for (final String key in <String>['-', 'x', ' ', '\$', '+', 'e', ',']) {
      expect(dollarKeys.hasMatch(key), isFalse, reason: key);
    }
  });
}
