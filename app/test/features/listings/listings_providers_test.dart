// Unit tests for the listings providers: search + filters wiring, viewing history, and saved ids that persist.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_categories.dart';
import 'package:lcm/features/listings/data/listing_filters.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/test_container.dart';

void main() {
  test('the visible list starts as every browsable listing, and follows the search box and the filters', () async {
    final ProviderContainer c = await makeContainer();
    // Every listing of the student's own college (since SRS slice 2 the store also holds another college's).
    expect(c.read(visibleListingsProvider).length, c.read(browsableListingsProvider).length);

    c.read(listingFiltersProvider.notifier).toggleCategory(ListingCategory.housing);
    expect(c.read(visibleListingsProvider).every((Listing l) => l.category == ListingCategory.housing), isTrue);
    expect(c.read(visibleListingsProvider), isNotEmpty);

    c.read(listingSearchQueryProvider.notifier).set('basement');
    expect(c.read(visibleListingsProvider).map((Listing l) => l.id), <String>['h3']);

    c.read(listingSearchQueryProvider.notifier).clear();
    c.read(listingFiltersProvider.notifier).reset();
    expect(c.read(visibleListingsProvider).length, c.read(browsableListingsProvider).length);
  });

  test('filter notifier: toggling twice removes, price range keeps the other filters', () async {
    final ProviderContainer c = await makeContainer();
    final ListingFiltersNotifier f = c.read(listingFiltersProvider.notifier);
    f.toggleMajor('Biology');
    f.toggleCondition(ListingCondition.good);
    f.setPriceRange(min: 5, max: 50);
    f.setSort(ListingSort.priceLowToHigh);
    expect(
      c.read(listingFiltersProvider),
      const ListingFilters(
        minPrice: 5,
        maxPrice: 50,
        conditions: <ListingCondition>{ListingCondition.good},
        majors: <String>{'Biology'},
        sort: ListingSort.priceLowToHigh,
      ),
    );
    f.toggleMajor('Biology');
    expect(c.read(listingFiltersProvider).majors, isEmpty);
    final List<int> prices = c.read(visibleListingsProvider).map((Listing l) => l.currentPrice).toList();
    expect(prices, orderedEquals(<int>[...prices]..sort()));
    expect(prices.every((int p) => p >= 5 && p <= 50), isTrue);
  });

  test('live auctions are the demo auctions, soonest first', () async {
    final ProviderContainer c = await makeContainer();
    final List<Listing> live = liveAuctions(c.read(allListingsProvider), now: testNow);
    expect(live.length, inInclusiveRange(6, 7));
    for (int i = 1; i < live.length; i++) {
      expect(live[i - 1].auction!.endsAt.isAfter(live[i].auction!.endsAt), isFalse);
    }
  });

  test('majors offered by the filter come from the listings', () async {
    final ProviderContainer c = await makeContainer();
    expect(c.read(listingMajorsProvider), containsAll(<String>['Biology', 'Computer Science']));
  });

  test('listingByIdProvider finds one listing', () async {
    final ProviderContainer c = await makeContainer();
    expect(c.read(listingByIdProvider('h1'))?.category, ListingCategory.housing);
    expect(c.read(listingByIdProvider('missing')), isNull);
  });

  test('viewing history: most recent first, each once, capped', () async {
    final ProviderContainer c = await makeContainer();
    final ViewingHistory h = c.read(viewingHistoryProvider.notifier);
    h.record('t1');
    h.record('e1');
    h.record('t1');
    expect(c.read(viewingHistoryProvider), <String>['t1', 'e1']);
    for (int i = 0; i < 30; i++) {
      h.record('x$i');
    }
    expect(c.read(viewingHistoryProvider).length, ViewingHistory.limit);
    expect(c.read(viewingHistoryProvider).first, 'x29');
    h.clear();
    expect(c.read(viewingHistoryProvider), isEmpty);
  });

  test('saved ids: toggle adds and removes, and are written to phone storage', () async {
    final ProviderContainer c = await makeContainer(signedIn: true);
    final SavedListingIds saved = c.read(savedListingIdsProvider.notifier);
    saved.toggle('t1');
    saved.toggle('e2');
    expect(c.read(savedListingIdsProvider), <String>{'t1', 'e2'});
    expect(saved.isSaved('t1'), isTrue);
    saved.toggle('t1');
    expect(c.read(savedListingIdsProvider), <String>{'e2'});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(savedListingIdsKeyFor(demoStudentId)), <String>['e2']);
  });

  test('saved ids survive a restart (a new container reading the same storage)', () async {
    final ProviderContainer c = await makeContainer(signedIn: true, stored: <String, Object>{
      savedListingIdsKeyFor(demoStudentId): <String>['p1', 'c4'],
    });
    expect(c.read(savedListingIdsProvider), <String>{'p1', 'c4'});
  });
}
