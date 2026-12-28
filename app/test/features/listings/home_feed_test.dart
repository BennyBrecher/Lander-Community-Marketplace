// Unit tests for Home's rows: the whiteboard's order, what goes in each row, and the words above each one.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/widgets/section_header.dart';
import 'package:lcm/features/listings/data/demo_listings.dart';
import 'package:lcm/features/listings/data/home_feed.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';

import '../../support/test_container.dart';

Listing _byId(List<Listing> all, String id) => all.firstWhere((Listing l) => l.id == id);

void main() {
  final List<Listing> all = buildDemoListings(testNow);

  List<HomeRow> rows({List<String> history = const <String>[], String major = 'Computer Science'}) =>
      buildHomeRows(
        all: all,
        historyIds: history,
        major: major,
        ownSellerId: currentStudentSellerId,
        now: testNow,
        catalog: CategoryCatalog.builtIn,
      );

  test('the rows are the whiteboard\'s, in its order and in Benny\'s words', () {
    expect(
      <String>[for (final HomeRow r in rows()) r.title],
      <String>[
        'Recommended based on history',
        'Recommended based on major',
        'Bids ending soon',
        'Textbooks & course materials',
        // "5. ..." on the whiteboard: every other top-level category that has listings, in the catalog's order.
        'Electronics',
        'Clothing, shoes & accessories',
        'Home, furniture & kitchen',
        'Housing',
        'Other',
      ],
    );
    expect(
      <HomeRowKind>[for (final HomeRow r in rows().take(4)) r.kind],
      <HomeRowKind>[HomeRowKind.history, HomeRowKind.major, HomeRowKind.auctions, HomeRowKind.textbooks],
    );
  });

  test('with no history, row 1 shows the newest listings and says so', () {
    final HomeRow first = rows().first;
    expect(first.kickerWords, 'Newest, until you browse');
    expect(first.listings.length, recommendationLimit);
    for (int i = 1; i < first.listings.length; i++) {
      expect(first.listings[i - 1].postedAt.isBefore(first.listings[i].postedAt), isFalse);
    }
  });

  test('after viewing a textbook, row 1 recommends other textbooks first, never the one viewed', () {
    final HomeRow first = rows(history: <String>['t3']).first; // Campbell Biology
    expect(first.kickerWords, 'From what you viewed');
    expect(first.listings.map((Listing l) => l.id), isNot(contains('t3')));
    expect(CategoryCatalog.builtIn.shownUnder(first.listings.first.categorySlug), textbooksCategorySlug);
    // t10 (General Chemistry) shares the category AND the Biology major, so it outranks every other book.
    expect(first.listings.first.id, 't10');
  });

  test('row 1 never recommends the student\'s own listings', () {
    // e1 is tagged Computer Science, like the student's own e8 and e9.
    final HomeRow first = rows(history: <String>['e1']).first;
    expect(first.listings.any((Listing l) => l.seller.id == currentStudentSellerId), isFalse);
  });

  test('row 2 holds listings tagged with the student\'s major, and repeats nothing row 1 shows', () {
    final List<HomeRow> built = rows();
    final Set<String> inFirst = <String>{for (final Listing l in built[0].listings) l.id};
    final HomeRow second = built[1];
    expect(second.kickerWords, 'Computer Science');
    expect(second.listings, isNotEmpty);
    expect(second.listings.every((Listing l) => l.majors.contains('Computer Science')), isTrue);
    expect(second.listings.any((Listing l) => inFirst.contains(l.id)), isFalse);
    expect(second.listings.any((Listing l) => l.seller.id == currentStudentSellerId), isFalse);
  });

  test('FA 4.3: a row the server chose stands in row 1 as it is, with its own small line; its id stays', () {
    // Newest last, and with the listing just viewed: neither rule of the app's own row is applied to it.
    final List<Listing> chosen = <Listing>[for (final String id in <String>['t3', 'e1', 'p3']) _byId(all, id)];
    HomeRow first({required bool personal}) => buildHomeRows(
          all: all,
          historyIds: const <String>['t3'],
          major: 'Computer Science',
          ownSellerId: currentStudentSellerId,
          now: testNow,
          catalog: CategoryCatalog.builtIn,
          recommended: RecommendedRow(listings: chosen, personal: personal),
        ).first;
    expect(first(personal: true).id, 'history');
    expect(first(personal: true).title, 'Recommended based on history');
    expect(first(personal: true).listings, chosen);
    expect(first(personal: true).kickerWords, 'From what you viewed');
    expect(first(personal: false).kickerWords, 'New and popular, until you browse');
    expect(numberedKicker(1, newAndPopularWords).length, SectionHeader.kickerMaxLength);
  });

  test('FA 4.3: row 2 leaves out what the server\'s row 1 shows', () {
    final List<Listing> forMajor = rows()[1].listings;
    final List<HomeRow> built = buildHomeRows(
      all: all,
      historyIds: const <String>[],
      major: 'Computer Science',
      ownSellerId: currentStudentSellerId,
      now: testNow,
      catalog: CategoryCatalog.builtIn,
      recommended: RecommendedRow(listings: <Listing>[forMajor.first], personal: false),
    );
    expect(built[1].kind, HomeRowKind.major);
    expect(built[1].listings, isNotEmpty);
    expect(built[1].listings, isNot(contains(forMajor.first)));
  });

  test('row 3 counts the live auctions, soonest to close first', () {
    final HomeRow auctions = rows()[2];
    expect(auctions.kickerWords, '7 live auctions');
    expect(auctions.listings.first.id, 'p3'); // the standing fan closes 1.2 hours after launch
    for (int i = 1; i < auctions.listings.length; i++) {
      expect(
        auctions.listings[i - 1].auction!.endsAt.isAfter(auctions.listings[i].auction!.endsAt),
        isFalse,
      );
    }
  });

  test('an auction that has ended drops out of row 3', () {
    final DateTime twoHoursOn = testNow.add(const Duration(hours: 2));
    final List<HomeRow> later = buildHomeRows(
      all: all,
      historyIds: const <String>[],
      major: 'Computer Science',
      ownSellerId: currentStudentSellerId,
      now: twoHoursOn,
      catalog: CategoryCatalog.builtIn,
    );
    final HomeRow auctions = later.firstWhere((HomeRow r) => r.kind == HomeRowKind.auctions);
    expect(auctions.kickerWords, '6 live auctions');
    expect(auctions.listings.map((Listing l) => l.id), isNot(contains('p3')));
  });

  test('row 4 counts the books, with a word, never a bare number', () {
    final HomeRow books = rows()[3];
    expect(books.kickerWords, '12 books');
    expect(books.listings.every((Listing l) => l.categorySlug == 'textbooks'), isTrue);
  });

  test('a row with nothing in it is left out, and the numbers close up', () {
    // Nobody tags a listing "Underwater Basket Weaving", so the major row is empty.
    final List<HomeRow> built = rows(major: 'Underwater Basket Weaving');
    expect(built.any((HomeRow r) => r.kind == HomeRowKind.major), isFalse);
    expect(built[1].kind, HomeRowKind.auctions);
    expect(numberedKicker(2, built[1].kickerWords), '02 · 7 live auctions');
  });

  test('every kicker fits the header\'s 34 characters, so none is ever cut', () {
    final List<HomeRow> built = rows(history: <String>['t3']);
    for (int i = 0; i < built.length; i++) {
      final String kicker = numberedKicker(i + 1, built[i].kickerWords);
      expect(kicker.length, lessThanOrEqualTo(SectionHeader.kickerMaxLength), reason: kicker);
    }
    // A major with a very long name is replaced, not cut.
    final List<Listing> tagged = <Listing>[
      for (final Listing l in all)
        if (l.id == 'e1')
          Listing(
            id: l.id,
            title: l.title,
            price: l.price,
            categorySlug: l.categorySlug,
            condition: l.condition,
            description: l.description,
            seller: l.seller,
            pickupSpot: l.pickupSpot,
            postedAt: l.postedAt,
            photoCount: l.photoCount,
            majors: const <String>['Speech-Language Pathology and Audiology'],
          )
        else
          l,
    ];
    final List<HomeRow> long = buildHomeRows(
      all: tagged,
      historyIds: const <String>['t3'],
      major: 'Speech-Language Pathology and Audiology',
      ownSellerId: currentStudentSellerId,
      now: testNow,
      catalog: CategoryCatalog.builtIn,
    );
    expect(long.firstWhere((HomeRow r) => r.kind == HomeRowKind.major).kickerWords, 'Your major');
  });
}
