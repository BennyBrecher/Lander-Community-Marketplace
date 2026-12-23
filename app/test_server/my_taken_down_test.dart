// The SERVER build's taken-down rows in My listings (Account): they come from listMyTakenDownListings (a fake here,
// fakes.dart), each with its sale, so they are there again after the app starts afresh, and they are fetched again
// when the section opens, after a take-down and after a sale is saved. Run with the command in README.md.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_sales.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';

import '../test/support/pump_app.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

/// The seller side of a sale on the "server": no candidates, and a save writes into [listings]' taken-down rows,
/// as the real server's next listMyTakenDownListings would show it. It notes every call.
class _FakeSales implements ListingSalesApi {
  _FakeSales(this.listings);

  final FakeListings listings;
  final List<String> asked = <String>[];

  @override
  Future<SaleCandidatesAnswer> candidates(String listingId) async {
    asked.add('candidates $listingId');
    return const SaleCandidatesAnswer(<SaleCandidate>[]);
  }

  @override
  Future<ListingSaleAnswer> sale(String listingId) async {
    asked.add('sale $listingId');
    for (final TakenDownListing t in listings.takenDown) {
      if (t.listing.id == listingId) return ListingSaleAnswer(t.sale);
    }
    return const ListingSaleAnswer.refused(NotAllowed("You can't do that here."));
  }

  @override
  Future<Outcome> setSale(String listingId, SaleOutcome outcome, {String? buyerId}) async {
    asked.add('set $listingId ${outcome.name}');
    final int at = listings.takenDown.indexWhere((TakenDownListing t) => t.listing.id == listingId);
    final TakenDownListing was = listings.takenDown[at];
    listings.takenDown[at] = TakenDownListing(
      listing: was.listing,
      sale: ListingSale(listingId: listingId, outcome: outcome, buyerId: buyerId, locked: false),
    );
    return const Succeeded();
  }
}

/// One of Sara's own listings (id 12), taken down [daysAgo] days before the tests' "now".
Listing _mine(String id, String title, {int daysAgo = 2}) => Listing(
      id: id,
      title: title,
      price: 20,
      categorySlug: otherCategorySlug,
      condition: ListingCondition.good,
      description: '',
      seller: const Seller(id: '12', name: '', major: '', verified: true),
      pickupSpot: '',
      postedAt: appTestNow.subtract(const Duration(days: 20)),
      photoCount: 0,
      tenantId: collegeId,
      status: ListingStatus.unbrowsable,
      removedAt: appTestNow.subtract(Duration(days: daysAgo)),
    );

/// Sara's taken-down listings on the "server": a bike she sold to someone else, and a lamp sold to covy, who rated her.
void _seed(FakeListings listings) => listings.takenDown.addAll(<TakenDownListing>[
      TakenDownListing(
        listing: _mine('60', 'Old bike', daysAgo: 1),
        sale: const ListingSale(listingId: '60', outcome: SaleOutcome.soldToSomeoneElse, locked: false),
      ),
      TakenDownListing(
        listing: _mine('61', 'Floor lamp', daysAgo: 3),
        sale: const ListingSale(
          listingId: '61',
          outcome: SaleOutcome.soldToStudent,
          buyerId: '31',
          buyerUsername: 'covy',
          locked: true,
        ),
      ),
    ]);

List<Override> _fakes(FakeListings listings, _FakeSales sales) => <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(listings),
      listingSalesApiProvider.overrideWithValue(sales),
      chatApiProvider.overrideWithValue(FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
      // The Account page asks whether Sara may open a dashboard; the demo build's stand-in says no, as the server would.
      adminApiProvider.overrideWithValue(
        DemoAdminApi(
          clock: () => noon,
          caller: () => const DemoCaller(role: AccountRole.student, id: '12', username: 'sara_k'),
        ),
      ),
    ];

/// Starts the app signed in as Sara and opens Account.
Future<void> _openAccount(WidgetTester tester, FakeListings listings, _FakeSales sales) async {
  await pumpApp(tester, overrides: _fakes(listings, sales));
  await tester.pumpAndSettle();
  unawaited(containerOf(tester).read(appRouterProvider).push(RoutePaths.account));
  await tester.pumpAndSettle();
}

Finder _key(String key) => find.byKey(Key(key));

void main() {
  testOnPhone('the taken-down rows come from the call with their sales, and are there again after a fresh start',
      (WidgetTester tester) async {
    final FakeListings listings = FakeListings();
    _seed(listings);
    final _FakeSales sales = _FakeSales(listings);
    await _openAccount(tester, listings, sales);

    expect(listings.takenDownFetches, greaterThanOrEqualTo(1));
    // The latest taken down first.
    expect(tester.getTopLeft(_key('account-down-60')).dy, lessThan(tester.getTopLeft(_key('account-down-61')).dy));
    expect(find.text('Sold. No buyer named.'), findsOneWidget);
    expect(_key('account-sale-change-60'), findsOneWidget);
    expect(find.text('Sold to covy'), findsOneWidget);
    expect(_key('account-sale-change-61'), findsNothing);
    expect(_key('account-sale-locked-61'), findsOneWidget);
    expect(_key('account-no-listings'), findsNothing);
    expect(sales.asked, isEmpty, reason: 'the sales came with the rows, not one call per row');

    // The app starts again from nothing: nothing was kept on the phone, and the rows come back from the call.
    await tester.pumpWidget(const SizedBox());
    final _FakeSales again = _FakeSales(listings);
    final int before = listings.takenDownFetches;
    await _openAccount(tester, listings, again);
    expect(listings.takenDownFetches, greaterThan(before));
    expect(_key('account-down-60'), findsOneWidget);
    expect(_key('account-down-61'), findsOneWidget);
    expect(find.text('Sold. No buyer named.'), findsOneWidget);
    expect(_key('account-sale-locked-61'), findsOneWidget);
  });

  testOnPhone('a sale saved from Change is fetched again with the rows', (WidgetTester tester) async {
    final FakeListings listings = FakeListings();
    _seed(listings);
    final _FakeSales sales = _FakeSales(listings);
    await _openAccount(tester, listings, sales);
    final int before = listings.takenDownFetches;

    await tester.tap(_key('account-sale-change-60'));
    await tester.pumpAndSettle();
    await tester.tap(_key('sale-choice-not-sold'));
    await tester.pumpAndSettle();
    await tester.tap(_key('sale-save'));
    await tester.pumpAndSettle();

    expect(sales.asked, contains('set 60 didNotSell'));
    expect(listings.takenDownFetches, greaterThan(before));
    // The row's line, and its chip, which now says what became of it as the laptop's State column does (P18,
    // 2026-12-20).
    expect(find.text('Did not sell'), findsNWidgets(2));
    expect(find.text('Sold. No buyer named.'), findsNothing);
  });

  testOnPhone('a take-down fetches the rows again', (WidgetTester tester) async {
    final FakeListings listings = FakeListings(<Listing>[
      _mine('70', 'Desk chair').copyWith(status: ListingStatus.available),
    ]);
    final _FakeSales sales = _FakeSales(listings);
    await _openAccount(tester, listings, sales);
    final int before = listings.takenDownFetches;

    final Outcome removed = await containerOf(tester).read(listingWritesProvider).remove('70');
    await tester.pumpAndSettle();
    expect(removed, isA<Succeeded>());
    expect(listings.takenDownFetches, greaterThan(before));
  });

  testOnPhone('when the call does not get through, the rows already shown stay', (WidgetTester tester) async {
    final FakeListings listings = FakeListings();
    _seed(listings);
    final _FakeSales sales = _FakeSales(listings);
    await _openAccount(tester, listings, sales);
    expect(_key('account-down-60'), findsOneWidget);

    listings.takenDownFails = true;
    final int before = listings.takenDownFetches;
    await containerOf(tester).read(serverListingsProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(listings.takenDownFetches, greaterThan(before));
    expect(_key('account-down-60'), findsOneWidget);
    expect(_key('account-down-61'), findsOneWidget);
    expect(find.text('Sold. No buyer named.'), findsOneWidget);
  });
}
