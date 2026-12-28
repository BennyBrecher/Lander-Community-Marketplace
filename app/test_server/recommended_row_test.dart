// Home's first row as LCM's server chooses it (export F, spec 4.3), on the phone and in a laptop window:
//   - it shows the server's cards in the server's order, with the small line that fits the answer, and row 2 leaves out
//     what it shows; its id and its cards' keys stay "history";
//   - when the call fails, for any reason, nothing is said and Home shows the row it worked out before this call
//     existed;
//   - it is asked for at sign-in and each time the student comes back to Home, never on the 30-second beat;
//   - an auction that ends, and a listing taken down, leave the row while Home is open; a listing older than Home's
//     newest shows in it and opens;
//   - "See all" asks for 40, and keeps the cards it came with when that is refused or fails.
// Run with the command in README.md.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/server_trouble.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/listings/data/home_feed.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/data/serverpod_listings_api.dart';
import 'package:lcm/features/listings/presentation/listing_row_screen.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/dashboard_driver.dart' show testOnDesktop, useWindow;
import '../test/support/pump_app.dart';
import '../test/support/real_font.dart';
import 'auction_app.dart' show AuctionApp;
import 'auction_fakes.dart' show VeiledListings;
import 'auction_sides.dart';
import 'fakes.dart';

/// A card's short row of a listing covy (student 31) posted [hoursAgo].
Listing _row(String id, {int hoursAgo = 1, Auction? auction, List<String> majors = const <String>[]}) => Listing(
      id: id,
      title: 'Thing $id',
      price: 10,
      categorySlug: 'other',
      condition: ListingCondition.good,
      description: '',
      seller: const Seller(id: '31', name: '', major: '', verified: true),
      pickupSpot: '',
      postedAt: noon.subtract(Duration(hours: hoursAgo)),
      photoCount: 0,
      majors: majors,
      auction: auction,
      tenantId: collegeId,
    );

/// Six listings, 1 the newest.
List<Listing> _six() => <Listing>[for (int i = 1; i <= 6; i++) _row('$i', hoursAgo: i)];

RecommendedRow _chosen(List<Listing> cards, {bool personal = false}) =>
    RecommendedRow(listings: cards, personal: personal);

HomeRow _first(AuctionApp app) => app.c.read(homeRowsProvider).first;

List<String> _ids(HomeRow row) => <String>[for (final Listing l in row.listings) l.id];

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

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

// ─── The real call, with a client that answers by hand ────────────────────────

class _NoNetwork implements api.EndpointCaller {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('a fake endpoint tried to reach the network: ${invocation.memberName}');
}

class _Listings extends api.EndpointListings {
  _Listings(this.answer) : super(_NoNetwork());

  final Future<api.RecommendedListings> Function(int? limit) answer;

  @override
  Future<api.RecommendedListings> recommendedListings({int? limit}) => answer(limit);
}

class _Client extends api.Client {
  _Client(Future<api.RecommendedListings> Function(int? limit) answer)
      : _fake = _Listings(answer),
        super('http://api.test/');

  final _Listings _fake;

  @override
  api.EndpointListings get listings => _fake;
}

void main() {
  setUpAll(loadRealFontOnPhone);

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  _onBoth('FA 4.3: the first row is the server\'s, in its order, with its small line; row 2 leaves out what it shows', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final List<Listing> up = <Listing>[
      _row('1', hoursAgo: 1, majors: const <String>['Biology']),
      _row('2', hoursAgo: 2, majors: const <String>['Biology']),
      ..._six().skip(2),
    ];
    final VeiledListings listings = VeiledListings(up)
      ..onRecommended = (int _) => _chosen(<Listing>[up[4], up[0], up[2]]);
    final AuctionApp app = await startSidesApp(
      tester,
      listings: listings,
      profiles: FakeProfiles()..major = 'Biology',
      laptop: laptop,
    );
    expect(listings.recommendedAsks.first, 8);
    expect(_first(app).id, 'history');
    expect(_ids(_first(app)), <String>['5', '1', '3']);
    expect(find.text('01 · NEW AND POPULAR, UNTIL YOU BROWSE'), findsOneWidget);
    expect(find.text('Recommended based on history'), findsOneWidget);
    expect(tester.getTopLeft(_keyed('card-history-5')).dx, lessThan(tester.getTopLeft(_keyed('card-history-1')).dx));
    // Both 1 and 2 are for Biology; row 1 shows 1, so row 2 shows 2 alone.
    final HomeRow second = app.c.read(homeRowsProvider)[1];
    expect(second.kind, HomeRowKind.major);
    expect(_ids(second), <String>['2']);
    expect(_keyed('card-major-1'), findsNothing);
  });

  _onBoth('FA 4.3: a row the student\'s own interests chose says so', (WidgetTester tester, bool laptop) async {
    final List<Listing> up = _six();
    final VeiledListings listings = VeiledListings(up)
      ..onRecommended = (int _) => _chosen(<Listing>[up[3]], personal: true);
    await startSidesApp(tester, listings: listings, laptop: laptop);
    expect(find.text('01 · FROM WHAT YOU VIEWED'), findsOneWidget);
    expect(_keyed('card-history-4'), findsOneWidget);
    expect(_keyed('card-history-1'), findsNothing);
  });

  _onBoth('FA 4.3: when the call fails Home shows its own row and says nothing', (
    WidgetTester tester,
    bool laptop,
  ) async {
    // The fake answers as the real call does for any failure (the test below): with nothing.
    final VeiledListings listings = VeiledListings(_six());
    final AuctionApp app = await startSidesApp(tester, listings: listings, laptop: laptop);
    expect(listings.recommendedAsks, isNotEmpty, reason: 'it was asked');
    expect(_ids(_first(app)), <String>['1', '2', '3', '4', '5', '6']);
    expect(find.text('01 · NEWEST, UNTIL YOU BROWSE'), findsOneWidget);
    expect(find.textContaining('blocked'), findsNothing);
    expect(find.textContaining('did not answer'), findsNothing);
    expect(_keyed('home-unreachable'), findsNothing);
  });

  testOnPhone('FA 4.3: an answer with no card in it is no row either', (WidgetTester tester) async {
    final VeiledListings listings = VeiledListings(_six())..onRecommended = (int _) => _chosen(const <Listing>[]);
    final AuctionApp app = await startSidesApp(tester, listings: listings);
    expect(_first(app).kickerWords, 'Newest, until you browse');
  });

  for (final (String what, Future<api.RecommendedListings> Function() fails)
      in <(String, Future<api.RecommendedListings> Function())>[
    ('an old server that does not know it (404)', () async => throw api.ServerpodClientNotFound()),
    ('an old server that refuses it (400)', () async => throw api.ServerpodClientBadRequest()),
    ('no connection', () async => throw const api.ServerpodClientNetworkException('down')),
    ('an answer the app cannot read', () async => throw const FormatException('<html>')),
  ]) {
    test('FA 4.3: the real call answers nothing, and reports nothing, on $what', () async {
      final List<FailureReason> reported = <FailureReason>[];
      final StreamSubscription<FailureReason> watching = ServerTrouble.reports.listen(reported.add);
      final ServerpodListingsApi real =
          ServerpodListingsApi(_Client((int? _) => fails()), (DateTime? _, {required Duration took}) {});
      expect(await real.recommended(limit: 8, tenantId: collegeId), isNull);
      await Future<void>.delayed(Duration.zero);
      expect(reported, isEmpty, reason: 'the maintenance notice hears nothing of it');
      await watching.cancel();
    });
  }

  test('FA 4.3: the real call asks for as many as it is told, and keeps the order and the server\'s clock', () async {
    int? asked;
    DateTime? clock;
    api.ListingCard card(int id) => api.ListingCard(
          id: id,
          title: 'Thing $id',
          categorySlug: 'other',
          condition: api.ListingCondition.good,
          saleFormat: api.SaleFormat.fixed,
          status: api.ListingStatus.available,
          priceCents: 1000,
          sellerId: 31,
          createdAt: noon.toUtc(),
        );
    final ServerpodListingsApi real = ServerpodListingsApi(
      _Client((int? limit) async {
        asked = limit;
        return api.RecommendedListings(
          cards: <api.ListingCard>[card(9), card(4)],
          personal: true,
          now: noon.toUtc(),
        );
      }),
      (DateTime? now, {required Duration took}) => clock = now,
    );
    final RecommendedRow? row = await real.recommended(limit: 40, tenantId: collegeId);
    expect(asked, 40);
    expect(row!.personal, isTrue);
    expect(<String>[for (final Listing l in row.listings) l.id], <String>['9', '4']);
    expect(row.listings.first.tenantId, collegeId);
    expect(clock, noon.toUtc());
  });

  _onBoth('FA 4.3: it is asked for at sign-in and on coming back to Home, never on the beat of the other listings', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final List<Listing> up = _six();
    final VeiledListings listings = VeiledListings(up)..onRecommended = (int _) => _chosen(<Listing>[up[4], up[0]]);
    final AuctionApp app = await startSidesApp(tester, listings: listings, laptop: laptop);
    final int atStart = listings.recommendedAsks.length;
    expect(atStart, greaterThanOrEqualTo(1));

    // Two beats: nothing is asked, so the row cannot move under a student reading it.
    listings.onRecommended = (int _) => _chosen(<Listing>[up[1]]);
    await app.pass(listingsRefreshEvery);
    await app.pass(listingsRefreshEvery);
    expect(listings.recommendedAsks, hasLength(atStart));
    expect(_ids(_first(app)), <String>['5', '1']);

    // A listing opened and closed: asked once more, and the new row stands.
    await openPage(tester, RoutePaths.listing('5'));
    expect(listings.recommendedAsks, hasLength(atStart), reason: 'not while another page is in front');
    await goBack(tester);
    expect(listings.recommendedAsks, hasLength(atStart + 1));
    expect(_ids(_first(app)), <String>['2']);

    // Back from another tab: the same. This ask fails, so Home's own row stands again, and nothing is said.
    listings.onRecommended = (int _) => null;
    await tester.tap(find.byKey(const Key('tab-chats')));
    await tester.pumpAndSettle();
    expect(listings.recommendedAsks, hasLength(atStart + 1));
    await tester.tap(find.byKey(const Key('tab-home')));
    await tester.pumpAndSettle();
    expect(listings.recommendedAsks, hasLength(atStart + 2));
    expect(_first(app).kickerWords, 'From what you viewed', reason: 'the listing opened above');
  });

  _onBoth('FA 4.3: an auction that ends and a listing taken down leave the row while Home is open', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final Listing auction = _row(
      '7',
      hoursAgo: 3,
      auction: Auction(currentBid: 5, bidCount: 0, endsAt: noon.add(const Duration(minutes: 2))),
    );
    final List<Listing> up = <Listing>[..._six(), auction];
    final VeiledListings listings = VeiledListings(up)
      ..onRecommended = (int _) => _chosen(<Listing>[auction, up[1], up[2]]);
    final AuctionApp app = await startSidesApp(tester, listings: listings, laptop: laptop);
    expect(_ids(_first(app)), <String>['7', '2', '3']);

    // Listing 2 is taken down: the next beat of Home's listings no longer has it.
    listings.up.removeWhere((Listing l) => l.id == '2');
    await app.pass(listingsRefreshEvery);
    expect(_ids(_first(app)), <String>['7', '3']);

    // The auction's time runs out, with the row as it was asked for.
    for (int i = 0; i < 4; i++) {
      await app.pass(listingsRefreshEvery);
    }
    expect(_ids(_first(app)), <String>['3']);
    expect(listings.recommendedAsks.toSet(), <int>{8});
  });

  testOnPhone('FA 4.3: a card older than Home\'s newest shows in the row and opens', (WidgetTester tester) async {
    final Listing old = _row('90', hoursAgo: 500);
    final VeiledListings listings = VeiledListings(_six())
      ..older.add(old)
      ..onRecommended = (int _) => _chosen(<Listing>[old]);
    final AuctionApp app = await startSidesApp(tester, listings: listings);
    expect(_ids(_first(app)), <String>['90']);
    // It outlives the beat: only the next answer about the row knows whether it is still up.
    await app.pass(listingsRefreshEvery);
    expect(_ids(_first(app)), <String>['90']);
    await tester.tap(_keyed('card-history-90'));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('detail-title'))).data, 'Thing 90');
  });

  _onBoth('FA 4.3: "See all" asks for 40 and shows them; when that fails it shows what Home shows', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final List<Listing> up = <Listing>[for (int i = 1; i <= 30; i++) _row('$i', hoursAgo: i)];
    final VeiledListings listings = VeiledListings(up)
      ..onRecommended = (int limit) => _chosen(up.reversed.take(limit == 40 ? 25 : 8).toList());
    await startSidesApp(tester, listings: listings, laptop: laptop);
    await openPage(tester, RoutePaths.listingRow('history'));
    expect(listings.recommendedAsks.last, 40);
    expect(tester.widget<Text>(find.byKey(const Key('row-count'))).data, '25 listings');
    expect(_keyed('card-all-history-30'), findsOneWidget, reason: 'the server\'s first');

    await goBack(tester);
    listings.onRecommended = (int limit) => limit == 40 ? null : _chosen(up.reversed.take(8).toList());
    await openPage(tester, RoutePaths.listingRow('history'));
    expect(listings.recommendedAsks.last, 40);
    expect(tester.widget<Text>(find.byKey(const Key('row-count'))).data, '8 listings');
  });

  for (final (String what, Object error) in <(String, Object)>[
    ('refused', api.ServerpodClientBadRequest()),
    ('not answered', const api.ServerpodClientNetworkException('down')),
  ]) {
    _onBoth('M6b: "See all" when its ask for 40 is $what: the page keeps the cards it came with, never empty', (
      WidgetTester tester,
      bool laptop,
    ) async {
      final List<Listing> up = <Listing>[for (int i = 1; i <= 30; i++) _row('$i', hoursAgo: i)];
      // One card is older than Home's newest: only the first row holds it.
      final Listing old = _row('90', hoursAgo: 500);
      final List<Listing> came = <Listing>[old, ...up.reversed.take(7)];
      // The ask for 40 goes through the real call, whose client holds its answer and then fails.
      final Completer<void> answer = Completer<void>();
      final ServerpodListingsApi real = ServerpodListingsApi(
        _Client((int? _) async {
          await answer.future;
          throw error;
        }),
        (DateTime? _, {required Duration took}) {},
      );
      final VeiledListings listings = VeiledListings(up)
        ..older.add(old)
        ..onRecommended =
            (int limit) => limit == 40 ? real.recommended(limit: limit, tenantId: collegeId) : _chosen(came);
      final AuctionApp app = await startSidesApp(tester, listings: listings, laptop: laptop);
      List<String> shown() => _ids(app.c.read(fullRowsProvider).firstWhere((HomeRow r) => r.id == 'history'));
      void expectsWhatItCameWith(String when) {
        expect(tester.widget<Text>(find.byKey(const Key('row-count'))).data, '8 listings', reason: when);
        expect(shown(), <String>[for (final Listing l in came) l.id], reason: when);
        expect(_keyed('card-all-history-90'), findsOneWidget, reason: when);
        expect(_keyed('card-all-history-1'), findsNothing, reason: when);
        expect(find.text('Nothing here now'), findsNothing, reason: when);
      }

      await openPage(tester, RoutePaths.listingRow('history'));
      expect(listings.recommendedAsks.last, 40);
      expectsWhatItCameWith('while the ask is on its way');
      answer.complete();
      await tester.pumpAndSettle();
      expectsWhatItCameWith('after it failed');
      await app.pass(listingsRefreshEvery);
      expectsWhatItCameWith('after the next beat of Home\'s listings');
    });
  }

  _onBoth('M6b: "See all" when the server chose no row at all: everything Home\'s own rule finds, never empty', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final VeiledListings listings = VeiledListings(_six());
    await startSidesApp(tester, listings: listings, laptop: laptop);
    await openPage(tester, RoutePaths.listingRow('history'));
    expect(listings.recommendedAsks.last, 40);
    expect(tester.widget<Text>(find.byKey(const Key('row-count'))).data, '6 listings');
    expect(find.text('Nothing here now'), findsNothing);
  });

  testOnPhone('FA 4.3: the longest small line is whole on a 375-wide phone, clear of "See all"', (
    WidgetTester tester,
  ) async {
    final VeiledListings listings = VeiledListings(_six())..onRecommended = (int _) => _chosen(_six());
    await startSidesApp(tester, listings: listings);
    await useWindow(tester, const Size(375, 667));
    final Rect line = tester.getRect(find.text('01 · NEW AND POPULAR, UNTIL YOU BROWSE'));
    final Rect seeAll = tester.getRect(find.text('See all').first);
    expect(line.right, lessThanOrEqualTo(seeAll.left));
    expect(line.height, lessThan(20), reason: 'one line');
  });
}
