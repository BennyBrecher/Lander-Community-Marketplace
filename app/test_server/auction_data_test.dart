// The SERVER build's auction data, under the screens: reading Serverpod's answers, the store's copies, a bid, and the
// live link. The pages that show it have their own tests (auction_bid_test, auction_live_test). Run with the command
// in README.md.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/live_link.dart';
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/listings/data/auction_api.dart';
import 'package:lcm/features/listings/data/auction_merge.dart';
import 'package:lcm/features/listings/data/auction_watch.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_draft.dart';
import 'package:lcm/features/listings/data/listing_words.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/server_clock.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/data/serverpod_auction_api.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/pump_app.dart';
import 'auction_fakes.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

final DateTime _end = noon.add(const Duration(minutes: 10));

/// Auction 7 as a full copy has it.
Auction _full({int bid = 20, int count = 1, DateTime? endsAt, int increase = 10}) => Auction(
      id: '7',
      currentBid: bid,
      bidCount: count,
      endsAt: endsAt ?? _end,
      minIncrease: increase,
      floor: count == 0 ? bid : bid + increase,
    );

/// The same auction as a card's short row has it.
Auction _card(Auction full) =>
    Auction(currentBid: full.currentBid, bidCount: full.bidCount, endsAt: full.endsAt, state: full.state);

Listing _desk(Auction? auction, {String sellerId = '31', ListingStatus status = ListingStatus.available}) => Listing(
      id: '40',
      title: 'Oak desk',
      price: 20,
      categorySlug: 'other',
      condition: ListingCondition.good,
      description: 'Oak.',
      seller: Seller(id: sellerId, name: 'covy', major: '', verified: true),
      pickupSpot: '',
      postedAt: noon,
      photoCount: 0,
      tenantId: collegeId,
      auction: auction,
      status: status,
    );

/// The app, signed in as Sara, on Home, with a clock that moves as the test's pretend time does.
class _App {
  _App(this.tester, this.listings, this.auctions);

  final WidgetTester tester;
  final VeiledListings listings;
  final FakeAuctionApi auctions;
  DateTime now = noon;

  ProviderContainer get c => containerOf(tester);

  Listing? get desk => c.read(listingByIdProvider('40'));

  Auction get auction => desk!.auction!;

  bool get reconnecting => c.read(auctionLinkTroubleProvider('40')) == LiveTrouble.reconnecting;

  /// Lets [time] pass, on the clock and on every timer.
  Future<void> pass(Duration time) async {
    now = now.add(time);
    await tester.pump(time);
    await tester.pump();
  }

  /// What a page does: reads the listing in full and holds its auction's live link. The answer closes the "page".
  Future<ProviderSubscription<void>> openPage() async {
    final ProviderSubscription<void> page = c.listen(auctionLiveProvider('40'), (_, _) {});
    await c.read(serverListingsProvider.notifier).load('40');
    await pass(Duration.zero);
    await pass(Duration.zero);
    return page;
  }
}

/// The app on Home, where [up] is the desk's full copy on the "server" and a card's row in Home's list.
Future<_App> _start(WidgetTester tester, Auction up, {String sellerId = '31', bool listed = true}) async {
  final VeiledListings listings = VeiledListings(<Listing>[if (listed) _desk(_card(up), sellerId: sellerId)])
    ..onDetail = (String _) => ListingAnswer.found(_desk(up, sellerId: sellerId));
  final FakeAuctionApi auctions = FakeAuctionApi();
  final _App app = _App(tester, listings, auctions);
  await pumpApp(
    tester,
    clock: () => app.now,
    overrides: <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(listings),
      auctionApiProvider.overrideWithValue(auctions),
      chatApiProvider.overrideWithValue(FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
      servicesApiProvider.overrideWithValue(NoServices()),
      myBusinessApiProvider.overrideWithValue(NoBusiness()),
      bookmarksApiProvider.overrideWithValue(NoBookmarks()),
      lookingForApiProvider.overrideWithValue(NoLookingFor()),
    ],
  );
  return app;
}

/// The generated client's Auction endpoint, answering what a test sets.
class _Endpoint implements api.EndpointAuction {
  _Endpoint(this.events);

  final Stream<api.AuctionEvent> events;

  @override
  Stream<api.AuctionEvent> watchAuction(int auctionId) => events;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('reading Serverpod', () {
    test('a full view, with cents as dollars, the lowest bid rounded up, and an older server\'s nulls', () {
      final Auction read = auctionFromView(api.AuctionView(
        id: 7,
        startingPriceCents: 2000,
        minIncrementCents: 1000,
        endsAt: _end.toUtc(),
        status: api.AuctionStatus.closed,
        currentBidCents: 4500,
        minimumNextBidCents: 5401,
        bidCount: 3,
        iAmLeading: false,
        iBid: true,
        iWon: true,
        closedAt: _end.toUtc(),
        winnerUsername: 'dov.brenner',
        conversationId: 9,
      ));
      expect(
        read,
        Auction(
          id: '7',
          currentBid: 45,
          bidCount: 3,
          endsAt: _end,
          minIncrease: 10,
          floor: 55,
          state: AuctionState.ended,
          recorded: true,
          bidByMe: true,
          wonByMe: true,
          winnerName: 'dov.brenner',
          chatId: '9',
        ),
      );
      final Auction older = auctionFromView(api.AuctionView(
        id: 7,
        startingPriceCents: 2000,
        minIncrementCents: 1000,
        endsAt: _end.toUtc(),
        status: api.AuctionStatus.open,
        minimumNextBidCents: 2000,
        bidCount: 0,
        iAmLeading: false,
      ));
      expect(older, _full(bid: 20, count: 0));
    });

    test('an event never says the result is recorded, and hands its time to the clock', () async {
      final List<DateTime?> noted = <DateTime?>[];
      final ServerpodAuctionApi real = ServerpodAuctionApi(
        _Endpoint(Stream<api.AuctionEvent>.value(api.AuctionEvent(
          auctionId: 7,
          listingId: 40,
          status: api.AuctionStatus.closed,
          startingPriceCents: 2000,
          minIncrementCents: 1000,
          minimumNextBidCents: 2000,
          bidCount: 0,
          endsAt: _end.toUtc(),
          closedAt: _end.toUtc(),
          now: noon,
        ))),
        (DateTime? now, {required Duration took}) => noted.add(now),
      );
      final Auction event = await real.watch('7').single;
      expect((event.state, event.recorded, event.currentBid), (AuctionState.ended, false, 20));
      expect(noted, <DateTime?>[noon]);
    });

    test('a refused stream is told from a dropped one', () {
      Stream<Auction> ending(Object error) =>
          ServerpodAuctionApi(_Endpoint(Stream<api.AuctionEvent>.error(error)), (_, {required Duration took}) {})
              .watch('7');
      expect(
        ending(api.LcmFailure(code: api.OutcomeCode.forbidden, reason: 'no')),
        emitsError(isA<AuctionWatchRefused>()),
      );
      expect(
        ending(api.LcmFailure(code: api.OutcomeCode.temporary_failure, reason: 'later')),
        emitsError(isA<api.LcmFailure>()),
      );
    });
  });

  group('the store', () {
    testOnPhone('a seller\'s ended auction stays in the app; a listing taken down long ago does not come back',
        (WidgetTester tester) async {
      final _App app = await _start(tester, _full(), listed: false);
      app.listings.posted
        ..add(_desk(_card(_full()).copyWith(state: AuctionState.ended), sellerId: '12'))
        ..add(lamp(id: '41').copyWith(status: ListingStatus.unbrowsable));
      await app.c.read(serverListingsProvider.notifier).refresh();
      await tester.pump();
      expect(<String>[for (final Listing l in app.c.read(allListingsProvider)) l.id], <String>['40']);
      expect(app.c.read(browsableListingsProvider), isEmpty, reason: 'Home does not show an ended auction');
    });

    testOnPhone('an event with the same bid count and a new end time is not undone by Home\'s older row',
        (WidgetTester tester) async {
      final _App app = await _start(tester, _full(count: 0));
      final ServerListings store = app.c.read(serverListingsProvider.notifier);
      await store.load('40');
      final DateTime later = _end.add(const Duration(hours: 1));
      store.applyAuction('40', _full(bid: 15, count: 0, endsAt: later, increase: 2), from: AuctionSource.event);
      expect((app.auction.currentBid, app.auction.endsAt, app.auction.minIncrease), (15, later, 2));
      expect(nextBidFloor(app.desk!), 15);

      // A newer row, from Home's next fetch, does bring its numbers.
      app.listings.up[0] = _desk(_card(_full(bid: 50, count: 2, endsAt: later)));
      await store.refresh();
      await tester.pump();
      expect((app.auction.currentBid, app.auction.bidCount, app.auction.minIncrease), (50, 2, 2));
      expect(nextBidFloor(app.desk!), 52);
    });

    testOnPhone('the last answer about a listing is kept: found, failed, unavailable', (WidgetTester tester) async {
      final _App app = await _start(tester, _full());
      final ServerListings store = app.c.read(serverListingsProvider.notifier);
      ListingAnswer? answer() => app.c.read(listingAnswerProvider('40'));
      expect(answer(), isNull);
      await store.load('40');
      expect(answer()!.listing, isNotNull);

      app.listings.onDetail = (String _) => const ListingAnswer.failed(Failed(FailureReason.noConnection));
      await store.load('40');
      expect(answer()!.failure!.reason, FailureReason.noConnection);
      expect(app.desk, isNotNull, reason: 'a failed read drops nothing');

      // An answer to an earlier question that arrives after a later one does not bring the listing back.
      final Completer<ListingAnswer> slow = Completer<ListingAnswer>();
      app.listings.onDetail = (String _) => slow.future;
      final Future<ListingAnswer> early = store.load('40');
      app.listings.onDetail = (String _) => const ListingAnswer.unavailable();
      await store.load('40');
      slow.complete(ListingAnswer.found(_desk(_full())));
      await early;
      expect(answer(), const ListingAnswer.unavailable());
      expect(app.desk, isNull);
    });

    testOnPhone('a bookmark\'s taken-down row stays when the server says "unavailable", and goes when it is gone',
        (WidgetTester tester) async {
      final _App app = await _start(tester, _full(), listed: false);
      final ServerListings store = app.c.read(serverListingsProvider.notifier);
      store.hold(<Listing>[_desk(_card(_full()), status: ListingStatus.unbrowsable)]);
      app.listings.onDetail = (String _) => const ListingAnswer.unavailable();
      await store.load('40');
      expect(app.desk!.isAvailable, isFalse);
      app.listings.onDetail = (String _) => const ListingAnswer.gone();
      await store.load('40');
      expect(app.desk, isNull);
    });

    testOnPhone('an auction\'s end is fixed by the listings clock when it is posted', (WidgetTester tester) async {
      final _App app = await _start(tester, _full());
      app.c.read(serverClockProvider.notifier).note(noon.add(const Duration(minutes: 5)), took: Duration.zero);
      await app.c.read(listingWritesProvider).post(const ListingDraft(
            title: 'Oak chair',
            categorySlug: 'other',
            format: SaleFormat.auction,
            priceText: '20',
          ));
      await tester.pumpAndSettle();
      expect(app.listings.sentDrafts.single.endsAt, noon.add(const Duration(days: 1, minutes: 5)));
    });
  });

  group('a bid', () {
    testOnPhone('a lost answer keeps its request id; every other answer ends it', (WidgetTester tester) async {
      final _App app = await _start(tester, _full());
      final ListingWrites writes = app.c.read(listingWritesProvider);
      expect(await writes.bid('40', 30, seenTopBid: 20), isA<NotAllowed>(), reason: 'only a card\'s row is held');
      expect(app.auctions.bids, isEmpty);

      await app.c.read(serverListingsProvider.notifier).load('40');
      expect(await writes.bid('40', 30, seenTopBid: 20), isA<Failed>());
      app.auctions.answers.add(BidAnswer(
        const Succeeded(),
        auction: _full(bid: 30, count: 2).copyWith(leading: true, bidByMe: true),
      ));
      expect(await writes.bid('40', 30, seenTopBid: 20), isA<Succeeded>());
      expect((app.auction.currentBid, app.auction.leading), (30, true));
      app.auctions.answers.add(const BidAnswer(NotAllowed('You already have the top bid.')));
      expect(await writes.bid('40', 30, seenTopBid: 30), isA<NotAllowed>());

      final List<String> ids = <String>[for (final bid in app.auctions.bids) bid.requestId];
      expect(ids[1], ids[0]);
      expect(ids[2], isNot(ids[0]));
      expect(app.auctions.bids.first.auctionId, '7');
    });

    testOnPhone('"the price changed" names the new top bid and the new lowest one', (WidgetTester tester) async {
      final _App app = await _start(tester, _full());
      await app.c.read(serverListingsProvider.notifier).load('40');
      app.auctions.answers.add(BidAnswer(
        const Invalid(<String, String>{'amount': 'Your bid is below the lowest bid LCM takes now.'}),
        auction: _full(bid: 50, count: 2),
      ));
      final Outcome outcome = await app.c.read(listingWritesProvider).bid('40', 30, seenTopBid: 20);
      expect(
        (outcome as Invalid).problems['amount'],
        'Another student bid \$50 first. Your bid must be at least \$60 now.',
      );
    });
  });

  group('the live link', () {
    testOnPhone('opens once the id is known, applies events with no read, and closes with the page',
        (WidgetTester tester) async {
      final _App app = await _start(tester, _full());
      final ProviderSubscription<void> early = app.c.listen(auctionLiveProvider('40'), (_, _) {});
      await app.pass(Duration.zero);
      expect(app.auctions.streams, isEmpty, reason: 'a card\'s row has no auction id');
      final ProviderSubscription<void> page = await app.openPage();
      expect(app.auctions.watched, <String>['7']);
      expect(app.auctions.reads, hasLength(1));

      app.auctions.send(_full(bid: 30, count: 2));
      await app.pass(Duration.zero);
      expect(app.auction.currentBid, 30);
      expect(app.auctions.reads, hasLength(1));
      expect(app.auctions.streams, hasLength(1));

      page.close();
      early.close();
      await app.pass(Duration.zero);
      expect(app.auctions.isWatched, isFalse);
      // Its countdown is gone too: the end passes with no read.
      await app.pass(const Duration(minutes: 11));
      expect(app.auctions.reads, hasLength(1));
    });

    testOnPhone('canceled: the listing is read once, and the auction is not', (WidgetTester tester) async {
      final _App app = await _start(tester, _full());
      final ProviderSubscription<void> page = await app.openPage();
      app.listings.details.clear();
      app.auctions.reads.clear();
      app.listings.onDetail = (String _) => const ListingAnswer.unavailable();
      app.auctions.send(_full().copyWith(state: AuctionState.canceled));
      await app.pass(Duration.zero);
      await app.pass(const Duration(minutes: 1));
      expect(app.listings.details, <String>['40']);
      expect(app.auctions.reads, isEmpty);
      expect(app.auctions.isWatched, isFalse);
      expect(app.c.read(listingAnswerProvider('40')), const ListingAnswer.unavailable());
      page.close();
      await app.pass(Duration.zero);
    });

    testOnPhone('dropped: it waits longer each time, says so until the next event, and a refusal ends it',
        (WidgetTester tester) async {
      final _App app = await _start(tester, _full());
      final ProviderSubscription<void> page = await app.openPage();
      expect(app.reconnecting, isFalse);
      app.auctions.drop();
      await app.pass(Duration.zero);
      expect(app.reconnecting, isTrue);
      await app.pass(const Duration(seconds: 1));
      expect(app.auctions.streams, hasLength(2));
      expect(app.reconnecting, isTrue, reason: 'connecting is not enough: an event has to arrive');
      app.auctions.drop();
      await app.pass(const Duration(seconds: 1));
      expect(app.auctions.streams, hasLength(2), reason: 'the second wait is two seconds');
      await app.pass(const Duration(seconds: 1));
      expect(app.auctions.streams, hasLength(3));
      app.auctions.send(_full());
      await app.pass(Duration.zero);
      expect(app.reconnecting, isFalse);

      app.listings.details.clear();
      app.auctions
        ..refuses = true
        ..drop();
      await app.pass(const Duration(seconds: 1));
      await app.pass(Duration.zero);
      expect(app.auctions.streams, hasLength(4), reason: 'an event set the waits back to one second');
      expect(app.reconnecting, isFalse);
      await app.pass(const Duration(seconds: 30));
      expect(app.auctions.streams, hasLength(4));
      expect(app.listings.details, <String>['40']);
      page.close();
      await app.pass(Duration.zero);
    });

    testOnPhone('the end, by the server\'s clock: three reads until the result is there, then it stops listening',
        (WidgetTester tester) async {
      final _App app = await _start(tester, _full());
      final ProviderSubscription<void> page = await app.openPage();
      // The server is 5 minutes ahead, so 5 of the 10 minutes are left.
      app.c.read(serverClockProvider.notifier).note(noon.add(const Duration(minutes: 5)), took: Duration.zero);
      await app.pass(Duration.zero);
      app.auctions.reads.clear();
      final Auction ended = _full().copyWith(state: AuctionState.ended);
      app.auctions.onRead = () => ended;
      await app.pass(const Duration(minutes: 4, seconds: 59));
      expect(app.auctions.reads, isEmpty);
      await app.pass(const Duration(seconds: 1));
      expect(app.auctions.reads, hasLength(1));
      expect((app.auction.state, app.auction.recorded), (AuctionState.ended, false));
      await app.pass(const Duration(seconds: 2));
      expect(app.auctions.reads, hasLength(2));
      await app.pass(const Duration(seconds: 7));
      expect(app.auctions.reads, hasLength(2));
      app.auctions.onRead = () => ended.copyWith(recorded: true, bidByMe: true, wonByMe: true);
      await app.pass(const Duration(seconds: 1));
      expect(app.auctions.reads, hasLength(3));
      expect((app.auction.recorded, app.auction.wonByMe), (true, true));
      expect(app.auctions.isWatched, isFalse);
      await app.pass(const Duration(minutes: 1));
      expect(app.auctions.reads, hasLength(3));
      page.close();
      await app.pass(Duration.zero);
    });

    testOnPhone('three reads that bring nothing: the listing is read once; the close\'s own event asks again',
        (WidgetTester tester) async {
      final _App app = await _start(tester, _full());
      final ProviderSubscription<void> page = await app.openPage();
      app.auctions.reads.clear();
      app.listings.details.clear();
      await app.pass(const Duration(minutes: 10));
      await app.pass(const Duration(seconds: 2));
      expect(app.listings.details, isEmpty);
      await app.pass(const Duration(seconds: 8));
      expect(app.auctions.reads, hasLength(3));
      expect(app.listings.details, <String>['40']);
      await app.pass(const Duration(minutes: 1));
      expect(app.auctions.reads, hasLength(3));
      expect(app.listings.details, <String>['40']);

      app.auctions
        ..onRead = (() => _full().copyWith(state: AuctionState.ended, recorded: true))
        ..send(_full().copyWith(state: AuctionState.ended));
      await app.pass(Duration.zero);
      expect(app.auctions.reads, hasLength(4));
      expect(app.auction.recorded, isTrue);
      page.close();
      await app.pass(Duration.zero);
    });
  });
}
