// The SERVER build's category list, against fakes (fakes.dart): fetched when the student is signed in, fetched again
// whenever Home's listings are and when the app comes back to the front, and the built-in copy standing in until the
// first answer and whenever the call fails. Run with the command in README.md.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/category_providers.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';

import '../test/support/pump_app.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

List<Override> _fakes(FakeListings listings) => <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(listings),
      chatApiProvider.overrideWithValue(FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
    ];

/// The built-in list with Electronics renamed [name] (and, as the server marks it, every row's own flags).
List<CatalogCategory> _renamed(String name) => <CatalogCategory>[
      for (final CatalogCategory c in CategoryCatalog.builtIn.rows)
        if (c.slug == 'electronics') c.copyWith(name: name) else c,
    ];

/// Opens the search start list on Home, where every open top-level category is a row.
Future<void> _openBrowse(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('home-search-field')));
  await tester.pumpAndSettle();
}

Finder _browseRow(String slug, String name) =>
    find.descendant(of: find.byKey(Key('browse-$slug')), matching: find.text(name));

void main() {
  testOnPhone('the server\'s list is fetched at sign-in and its names are what the app shows', (
    WidgetTester tester,
  ) async {
    final FakeListings listings = FakeListings(<Listing>[lamp()])..categoryList = _renamed('Gadgets');
    await pumpApp(tester, overrides: _fakes(listings));
    expect(listings.categoryFetches, greaterThanOrEqualTo(1));
    expect(listings.categoryFetches, lessThanOrEqualTo(2), reason: 'sign-in and Home\'s first fetch share one call');
    await _openBrowse(tester);
    expect(_browseRow('electronics', 'Gadgets'), findsOneWidget);
  });

  testOnPhone('until the list arrives, and when the call fails, the built-in copy stands in', (
    WidgetTester tester,
  ) async {
    final FakeListings listings = FakeListings(<Listing>[lamp()]); // categoryList null: the call does not get through
    await pumpApp(tester, overrides: _fakes(listings));
    expect(listings.categoryFetches, greaterThanOrEqualTo(1));
    expect(containerOf(tester).read(categoryCatalogProvider), CategoryCatalog.builtIn);
    await _openBrowse(tester);
    for (final CatalogCategory c in CategoryCatalog.builtIn.offeredTopLevel) {
      expect(find.byKey(Key('browse-${c.slug}')), findsOneWidget, reason: c.slug);
    }

    // A good list once, then a failed call: the good list stays.
    listings.categoryList = _renamed('Gadgets');
    await containerOf(tester).read(serverCategoriesProvider.notifier).refresh();
    await tester.pumpAndSettle();
    listings.categoryList = null;
    await containerOf(tester).read(serverCategoriesProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(_browseRow('electronics', 'Gadgets'), findsOneWidget);
  });

  testOnPhone('a change on the dashboard shows after Home\'s next refresh, with no new build', (
    WidgetTester tester,
  ) async {
    final FakeListings listings = FakeListings(<Listing>[lamp()])..categoryList = _renamed('Electronics');
    await pumpApp(tester, overrides: _fakes(listings));
    await _openBrowse(tester);
    expect(_browseRow('electronics', 'Electronics'), findsOneWidget);

    // A developer renames it and retires Vehicles; Home's listings are fetched again on their half-minute.
    listings.categoryList = <CatalogCategory>[
      for (final CatalogCategory c in _renamed('Gadgets'))
        if (c.slug == 'vehicles' || c.parentSlug == 'vehicles') c.copyWith(retired: true) else c,
    ];
    final int before = listings.categoryFetches;
    await tester.pump(listingsRefreshEvery);
    await tester.pumpAndSettle();
    expect(listings.categoryFetches, before + 1);
    expect(_browseRow('electronics', 'Gadgets'), findsOneWidget);
    expect(find.byKey(const Key('browse-vehicles')), findsNothing);
  });

  testOnPhone('coming back to the front fetches the list again', (WidgetTester tester) async {
    final FakeListings listings = FakeListings(<Listing>[lamp()])..categoryList = _renamed('Electronics');
    await pumpApp(tester, overrides: _fakes(listings));
    final int before = listings.categoryFetches;
    listings.categoryList = _renamed('Gadgets');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(listings.categoryFetches, before, reason: 'going to the background asks nothing');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(listings.categoryFetches, before + 1);
    await _openBrowse(tester);
    expect(_browseRow('electronics', 'Gadgets'), findsOneWidget);
  });
}
