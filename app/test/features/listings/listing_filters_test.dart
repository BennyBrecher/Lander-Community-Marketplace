// Unit tests for search + filters: category, price range, condition, major, and the four sort orders.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_filters.dart';

const Seller seller = Seller(id: 's', name: 'Test Seller', major: 'Biology', classYear: 2027, verified: true);
final DateTime now = DateTime(2026, 9, 29, 12);

/// A small listing with only the fields a test cares about set.
Listing item(
  String id, {
  int price = 10,
  String categorySlug = 'other',
  ListingCondition condition = ListingCondition.good,
  List<String> majors = const <String>[],
  int hoursAgo = 1,
  Auction? auction,
  String title = 'Thing',
}) =>
    Listing(
      id: id,
      title: title,
      price: price,
      categorySlug: categorySlug,
      condition: condition,
      description: 'desc',
      seller: seller,
      pickupSpot: 'Lander lobby',
      postedAt: now.subtract(Duration(hours: hoursAgo)),
      photoCount: 1,
      majors: majors,
      auction: auction,
    );

List<String> ids(List<Listing> listings) => listings.map((Listing l) => l.id).toList();

void main() {
  final List<Listing> sample = <Listing>[
    item('book', price: 40, categorySlug: 'textbooks', majors: <String>['Biology'], hoursAgo: 5, title: 'Campbell Biology'),
    item('fridge', price: 40, categorySlug: 'appliances', hoursAgo: 2,
        auction: Auction(currentBid: 70, bidCount: 3, endsAt: now.add(const Duration(hours: 2)))),
    item('fan', price: 8, categorySlug: 'appliances', condition: ListingCondition.fair, hoursAgo: 3,
        auction: Auction(currentBid: 12, bidCount: 1, endsAt: now.add(const Duration(hours: 1)))),
    item('old-auction', price: 5, hoursAgo: 30,
        auction: Auction(currentBid: 9, bidCount: 2, endsAt: now.subtract(const Duration(hours: 1)))),
    item('calc', price: 60, categorySlug: 'electronics', condition: ListingCondition.likeNew,
        majors: <String>['Mathematics', 'Computer Science'], hoursAgo: 4),
    item('free', price: 0, hoursAgo: 6),
  ];

  List<String> run(ListingFilters f, [String q = '']) => ids(applyFilters(sample, f, q, now: now, catalog: CategoryCatalog.builtIn));

  test('no filters: everything, newest first', () {
    expect(run(ListingFilters.none), <String>['fridge', 'fan', 'calc', 'book', 'free', 'old-auction']);
  });

  test('category filter keeps only the chosen top-level categories, their children included', () {
    // The fridge and the fan are filed under Appliances, a child of Home, furniture & kitchen.
    expect(run(const ListingFilters(categories: <String>{'home-furniture-kitchen'})), <String>['fridge', 'fan']);
    expect(
      run(const ListingFilters(categories: <String>{'home-furniture-kitchen', textbooksCategorySlug})),
      <String>['fridge', 'fan', 'book'],
    );
  });

  test('price range compares what a buyer pays today (the current bid on an auction)', () {
    // The fridge asks 40 but is bid up to 70, so a 0-50 range leaves it out.
    expect(run(const ListingFilters(minPrice: 0, maxPrice: 50)), <String>['fan', 'book', 'free', 'old-auction']);
    expect(run(const ListingFilters(minPrice: 60)), <String>['fridge', 'calc']);
    expect(run(const ListingFilters(maxPrice: 0)), <String>['free']);
  });

  test('condition filter', () {
    expect(run(const ListingFilters(conditions: <ListingCondition>{ListingCondition.fair})), <String>['fan']);
  });

  test('major filter keeps listings tagged with ANY chosen major', () {
    expect(run(const ListingFilters(majors: <String>{'Biology'})), <String>['book']);
    expect(run(const ListingFilters(majors: <String>{'Biology', 'Computer Science'})), <String>['calc', 'book']);
  });

  test('filters combine (all must match)', () {
    expect(
      run(const ListingFilters(categories: <String>{'home-furniture-kitchen'}, maxPrice: 20)),
      <String>['fan'],
    );
  });

  test('search matches title, category name, ignoring case and outer spaces', () {
    expect(run(ListingFilters.none, '  CAMPBELL '), <String>['book']);
    expect(run(ListingFilters.none, 'electronics'), <String>['calc']);
    expect(run(ListingFilters.none, 'no such thing'), isEmpty);
  });

  test('sort: price low to high, ties broken newest first', () {
    expect(
      run(const ListingFilters(sort: ListingSort.priceLowToHigh)),
      <String>['free', 'old-auction', 'fan', 'book', 'calc', 'fridge'],
    );
  });

  test('sort: price high to low', () {
    expect(
      run(const ListingFilters(sort: ListingSort.priceHighToLow)),
      <String>['fridge', 'calc', 'book', 'fan', 'old-auction', 'free'],
    );
  });

  test('sort: ending soon puts live auctions first, soonest close on top; an ended auction is not "live"', () {
    expect(run(const ListingFilters(sort: ListingSort.endingSoon)).take(2), <String>['fan', 'fridge']);
    expect(run(const ListingFilters(sort: ListingSort.endingSoon)).last, 'old-auction');
  });

  test('liveAuctions: only auctions still open, soonest first', () {
    expect(ids(liveAuctions(sample, now: now)), <String>['fan', 'fridge']);
  });

  test('distinctMajors: each major once, A to Z', () {
    expect(distinctMajors(sample), <String>['Biology', 'Computer Science', 'Mathematics']);
  });

  test('the input list is never re-ordered', () {
    final List<String> before = ids(sample);
    applyFilters(
      sample,
      const ListingFilters(sort: ListingSort.priceHighToLow),
      '',
      now: now,
      catalog: CategoryCatalog.builtIn,
    );
    expect(ids(sample), before);
  });

  test('ListingFilters compare by value, and activeCount counts changed controls', () {
    expect(const ListingFilters(majors: <String>{'A', 'B'}), const ListingFilters(majors: <String>{'B', 'A'}));
    expect(const ListingFilters(maxPrice: 5) == const ListingFilters(maxPrice: 6), isFalse);
    expect(ListingFilters.none.activeCount, 0);
    expect(
      const ListingFilters(
        categories: <String>{housingCategorySlug},
        minPrice: 1,
        sort: ListingSort.priceHighToLow,
      ).activeCount,
      3,
    );
  });
}
