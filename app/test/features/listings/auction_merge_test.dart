// Unit tests for "which copy of an auction is right" (U4) and for the search results that follow it (U7).
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/listings/data/auction_merge.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_filters.dart';
import 'package:lcm/features/listings/data/listing_words.dart';
import 'package:lcm/features/listings/data/server_search.dart';

import '../../support/test_container.dart';

final DateTime _end = testNow.add(const Duration(hours: 3));
final DateTime _later = testNow.add(const Duration(hours: 5));

/// The full copy the app holds: five bids, the signed-in student leads, a $10 increase.
final Auction _held = Auction(
  id: '7',
  currentBid: 100,
  bidCount: 5,
  endsAt: _end,
  minIncrease: 10,
  floor: 110,
  leading: true,
  bidByMe: true,
);

/// An event of auction 7, as the live link hands it over: public numbers only.
Auction _event({int bid = 100, int count = 5, DateTime? endsAt, int increase = 10, int? floor, AuctionState? state}) =>
    Auction(
      id: '7',
      currentBid: bid,
      bidCount: count,
      endsAt: endsAt ?? _end,
      minIncrease: increase,
      floor: floor ?? bid + increase,
      state: state ?? AuctionState.open,
    );

/// A card's short row: no id, no floor, and the app's own default increase.
Auction _card({int bid = 100, int count = 5, DateTime? endsAt, AuctionState state = AuctionState.open}) =>
    Auction(currentBid: bid, bidCount: count, endsAt: endsAt ?? _end, state: state);

Listing _listing(String id, Auction auction, {String description = ''}) => Listing(
      id: id,
      title: 'Desk $id',
      price: 20,
      categorySlug: otherCategorySlug,
      condition: ListingCondition.good,
      description: description,
      seller: const Seller(id: '31', name: 'covy', major: '', verified: true),
      pickupSpot: '',
      postedAt: testNow,
      photoCount: 0,
      auction: auction,
    );

void main() {
  group('U4: fresher', () {
    test('an event with fewer bids changes nothing', () {
      expect(fresher(_held, _event(bid: 90, count: 4), from: AuctionSource.event), _held);
    });

    test('an event with more bids gives its numbers and ends "leading"', () {
      expect(
        fresher(_held, _event(bid: 120, count: 6), from: AuctionSource.event),
        _held.copyWith(currentBid: 120, bidCount: 6, floor: 130, leading: false),
      );
    });

    test('an event with the same bids keeps "leading"', () {
      expect(fresher(_held, _event(), from: AuctionSource.event), _held);
    });

    test('an event of an auction without bids is taken: its seller changed the starting bid or the end', () {
      final Auction noBids = Auction(id: '7', currentBid: 20, bidCount: 0, endsAt: _end, minIncrease: 5, floor: 20);
      final Auction now = fresher(
        noBids,
        _event(bid: 15, count: 0, endsAt: _later, increase: 2, floor: 15),
        from: AuctionSource.event,
      );
      expect((now.currentBid, now.bidCount, now.endsAt, now.minIncrease, now.floor), (15, 0, _later, 2, 15));
    });

    test('an ended copy beats an open one, whichever came first', () {
      final Auction ended = _held.copyWith(state: AuctionState.ended, recorded: true, leading: false, wonByMe: true);
      expect(fresher(_held, ended, from: AuctionSource.full), ended);
      // Even an open copy that names more bids is the older one.
      expect(fresher(ended, _event(bid: 120, count: 6), from: AuctionSource.event), ended);
      expect(fresher(ended, _held, from: AuctionSource.full), ended);
    });

    test('an event that says ended leaves the result unrecorded and ends "leading"', () {
      final Auction now = fresher(_held, _event(state: AuctionState.ended), from: AuctionSource.event);
      expect(now.state, AuctionState.ended);
      expect(now.recorded, isFalse);
      expect(now.leading, isFalse);
      expect(now.bidByMe, isTrue);
    });

    test('an event after the result keeps the result', () {
      final Auction result = _held.copyWith(
        state: AuctionState.ended,
        recorded: true,
        leading: false,
        winnerName: 'dov.brenner',
        chatId: '9',
      );
      expect(fresher(result, _event(state: AuctionState.ended), from: AuctionSource.event), result);
    });

    test('a card with more bids gives price, count, end and state, and never its made-up increase', () {
      final Auction now = fresher(
        _held,
        _card(bid: 140, count: 7, endsAt: _later, state: AuctionState.ended),
        from: AuctionSource.card,
      );
      expect((now.currentBid, now.bidCount, now.endsAt, now.state), (140, 7, _later, AuctionState.ended));
      expect(now.minIncrease, 10);
      expect(now.floor, isNull);
      expect((now.id, now.leading, now.bidByMe, now.recorded), ('7', false, true, false));
      // The lowest next bid is then worked out from the seller's own increase.
      expect(nextBidFloor(_listing('a', now)), 150);
    });

    test('a full copy of the same age or newer replaces everything', () {
      final Auction same = _held.copyWith(endsAt: _later, leading: false, minIncrease: 20, floor: 120);
      expect(fresher(_held, same, from: AuctionSource.full), same);
      final Auction newer = Auction(id: '7', currentBid: 150, bidCount: 8, endsAt: _end, floor: 155);
      expect(fresher(_held, newer, from: AuctionSource.full), newer);
    });

    test('an older full copy changes only the id and "I bid", and does not bring back "leading"', () {
      // The event of bid 6 came first; the answer to the student's own bid 5 arrives after it.
      final Auction afterEvent = Auction(currentBid: 120, bidCount: 6, endsAt: _end, minIncrease: 10, floor: 130);
      expect(
        fresher(afterEvent, _held, from: AuctionSource.full),
        afterEvent.copyWith(id: '7', bidByMe: true),
      );
    });

    test('a full copy without the result, arriving after the one that has it, does not take the result away', () {
      final Auction recorded = _held.copyWith(state: AuctionState.ended, recorded: true, wonByMe: true, leading: false);
      // The read that was sent before LCM stored the close: ended, the same five bids, nothing recorded.
      final Auction late = _held.copyWith(state: AuctionState.ended, leading: false);
      final Auction kept = fresher(recorded, late, from: AuctionSource.full);
      expect(kept.recorded, isTrue);
      expect(kept.wonByMe, isTrue);
      // The other way round, the result is taken as before.
      expect(fresher(late, recorded, from: AuctionSource.full).recorded, isTrue);
    });

    test('another auction on the same listing replaces the one held', () {
      final Auction ended = _held.copyWith(state: AuctionState.ended, recorded: true);
      final Auction next = Auction(id: '8', currentBid: 30, bidCount: 0, endsAt: _later, floor: 30);
      expect(fresher(ended, next, from: AuctionSource.full), next);
    });
  });

  test('the lowest next bid is the server\'s own when the app was told it', () {
    expect(nextBidFloor(_listing('a', _held.copyWith(floor: 112))), 112);
  });

  group('U7: the search results', () {
    const ListingSearchRequest request = ListingSearchRequest(words: 'desk');
    ListingResults results({required List<Listing> rows, List<Listing> held = const <Listing>[], bool answered = true}) =>
        serverResults(
          search: ServerSearchState(request: request, answered: answered ? request : null, rows: rows),
          browsable: held,
          all: held,
          reachedLimit: false,
          filters: ListingFilters.none,
          query: 'desk',
          now: testNow,
          catalog: CategoryCatalog.builtIn,
        );

    final Listing live = _listing('a', _card());
    final Listing past = _listing('b', _card(endsAt: testNow));
    final Listing ended = _listing('c', _card(state: AuctionState.ended));

    test('leave out an auction that is over, answered or not', () {
      for (final bool answered in <bool>[true, false]) {
        expect(
          results(rows: <Listing>[live, past, ended], answered: answered).listings.map((Listing l) => l.id),
          <String>['a'],
          reason: 'answered: $answered',
        );
      }
      // Held by the app, and over since.
      expect(results(rows: <Listing>[past], held: <Listing>[past], answered: false).listings, isEmpty);
    });

    test('show the row\'s higher bid count on the copy the app holds', () {
      final Listing held = _listing('a', _held, description: 'Oak.');
      final Listing shown =
          results(rows: <Listing>[_listing('a', _card(bid: 140, count: 7))], held: <Listing>[held]).listings.single;
      expect(shown.description, 'Oak.');
      expect((shown.auction!.currentBid, shown.auction!.bidCount, shown.auction!.minIncrease), (140, 7, 10));
      // A row older than the held copy changes nothing.
      expect(
        results(rows: <Listing>[_listing('a', _card(bid: 90, count: 4))], held: <Listing>[held]).listings.single,
        held,
      );
    });
  });
}
