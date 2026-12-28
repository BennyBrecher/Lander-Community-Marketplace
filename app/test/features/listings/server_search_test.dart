// The server build's search (features/listings/data/server_search.dart), with a fake Serverpod: which question the
// search box and the filters make, when the server is asked and when it is not, the wait after the last keystroke,
// a late answer to an old question, a search that does not answer, "Show more", and what the results page shows in
// each case. None of this depends on which build is running, so it runs with every plain `flutter test`; the
// server build's Home screen itself is tested in test_server/.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/home_feed.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_draft.dart';
import 'package:lcm/features/listings/data/listing_filters.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/data/server_search.dart';
import 'package:lcm/features/listings/presentation/filters_sheet.dart';
import 'package:lcm/features/listings/presentation/search_results_parts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/test_container.dart';

/// A short row, as the server's search hands them out: no description, no seller name.
Listing _row(
  String id,
  String title, {
  int price = 10,
  String category = otherCategorySlug,
  ListingCondition condition = ListingCondition.good,
  int hoursAgo = 1,
  Auction? auction,
  String description = '',
  ListingStatus status = ListingStatus.available,
}) =>
    Listing(
      id: id,
      title: title,
      price: price,
      categorySlug: category,
      condition: condition,
      description: description,
      seller: const Seller(id: '31', name: '', major: '', verified: true),
      pickupSpot: '',
      postedAt: testNow.subtract(Duration(hours: hoursAgo)),
      photoCount: 0,
      auction: auction,
      status: status,
    );

/// A live auction that closes [hours] from the tests' "now".
Auction _auctionEndingIn(int hours) =>
    Auction(currentBid: 5, bidCount: 0, endsAt: testNow.add(Duration(hours: hours)));

List<String> _ids(Iterable<Listing> listings) => <String>[for (final Listing l in listings) l.id];

/// The question for the server, with the built-in category list.
ListingSearchRequest? _ask(String query, ListingFilters filters) =>
    searchRequestFor(query, filters, catalog: CategoryCatalog.builtIn);

typedef _Asked = ({ListingSearchRequest request, String? cursor, String tenantId});

/// Serverpod's search, as far as the app can tell. It notes every question; a test either sets what it answers
/// ([onSearch]) or answers each question by hand, in any order ([waiting]).
class _FakeApi implements ListingsApi {
  final List<_Asked> asked = <_Asked>[];

  /// One per search still unanswered, oldest first (only while [onSearch] is null).
  final List<Completer<ListingSearchAnswer>> waiting = <Completer<ListingSearchAnswer>>[];

  ListingSearchAnswer Function(ListingSearchRequest request, String? cursor)? onSearch;

  @override
  Future<ListingSearchAnswer> search(ListingSearchRequest request, {String? cursor, required String tenantId}) {
    asked.add((request: request, cursor: cursor, tenantId: tenantId));
    final ListingSearchAnswer Function(ListingSearchRequest request, String? cursor)? answer = onSearch;
    if (answer != null) return Future<ListingSearchAnswer>.value(answer(request, cursor));
    final Completer<ListingSearchAnswer> held = Completer<ListingSearchAnswer>();
    waiting.add(held);
    return held.future;
  }

  @override
  Future<List<CatalogCategory>?> categories() async => null;

  @override
  Future<List<Listing>?> newest({required String tenantId}) async => const <Listing>[];

  @override
  Future<RecommendedRow?> recommended({required int limit, required String tenantId}) async => null;

  @override
  Future<List<TakenDownListing>?> mineTakenDown({required String tenantId}) async => const <TakenDownListing>[];

  @override
  Future<List<Listing>?> mine({required String tenantId}) async => const <Listing>[];

  @override
  Future<ListingAnswer> detail(String id, {required String tenantId}) async => const ListingAnswer.gone();

  @override
  Future<Outcome> create(ListingDraft draft, {required String requestId}) async => const Succeeded();

  @override
  Future<Outcome> update(String id, ListingDraft draft) async => const Succeeded();

  @override
  Future<Outcome> delist(String id) async => const Succeeded();
}

/// A test of the notifier that asks the server. It runs on the test's pretend clock, so "wait 300 ms" takes no real
/// time: `tester.pump(duration)` moves the clock, and a plain `tester.pump()` lets a finished request be handled.
/// The demo student is signed in, so the search has someone to belong to.
void _searchTest(
  String description,
  Future<void> Function(WidgetTester tester, ProviderContainer c, _FakeApi api) body,
) {
  testWidgets(description, (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{sessionKey: demoStudentId});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final _FakeApi api = _FakeApi();
    final ProviderContainer c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        listingsLaunchTimeProvider.overrideWithValue(testNow),
        wallClockProvider.overrideWithValue(() => testNow),
        listingsApiProvider.overrideWithValue(api),
      ],
    );
    // Something has to be listening, as Home's results page is in the app, or the notifier sleeps.
    c.listen(serverSearchProvider, (_, _) {});
    try {
      await body(tester, c, api);
    } finally {
      c.dispose();
    }
  });
}

/// Types [text] into the search box (the provider behind it) and lets the notifier see the new question.
ServerSearchState _type(ProviderContainer c, String text) {
  c.read(listingSearchQueryProvider.notifier).set(text);
  return c.read(serverSearchProvider);
}

/// Lets [searchWait] pass and the request that then leaves be answered.
Future<void> _waitOut(WidgetTester tester) async {
  await tester.pump(searchWait);
  await tester.pump();
}

const ListingFilters _none = ListingFilters.none;

void main() {
  group('the question for the server (searchRequestFor)', () {
    test('nothing is asked with no words and no filters, or when the server could add nothing', () {
      expect(_ask('', _none), isNull);
      expect(_ask('   ', _none), isNull);
      // The server has no "ending soon" order, and its "newest" is the listings Home already holds.
      expect(_ask('', const ListingFilters(sort: ListingSort.newest)), isNull);
      expect(_ask('', const ListingFilters(sort: ListingSort.endingSoon)), isNull);
      // Filters the server does not know.
      expect(
        _ask('', const ListingFilters(conditions: <ListingCondition>{ListingCondition.good})),
        isNull,
      );
      expect(_ask('', const ListingFilters(majors: <String>{'Biology'})), isNull);
      // The server takes ONE sale format: two is the app's to apply, and all three is no filter at all.
      expect(
        _ask('', const ListingFilters(formats: <SaleFormat>{SaleFormat.priced, SaleFormat.free})),
        isNull,
      );
      expect(_ask('', ListingFilters(formats: SaleFormat.values.toSet())), isNull);
    });

    test('a price range typed backwards is not sent, even with words: nothing can match it', () {
      expect(_ask('desk', const ListingFilters(minPrice: 50, maxPrice: 10)), isNull);
    });

    test('words go in small letters with single spaces, in the server\'s relevance order', () {
      expect(_ask('  Desk   LAMP ', _none), const ListingSearchRequest(words: 'desk lamp'));
      final ListingSearchRequest asked = _ask('desk', _none)!;
      expect(asked.categorySlugs, isEmpty);
      expect(asked.minPriceCents, isNull);
      expect(asked.maxPriceCents, isNull);
      expect(asked.saleFormat, isNull);
      expect(asked.order, SearchOrder.relevance);
    });

    test('a search longer than the server takes is cut to its first 100 characters', () {
      final String long = List<String>.filled(30, 'lamp').join(' '); // 149 characters
      final String sent = _ask(long, _none)!.words;
      expect(sent.length, lessThanOrEqualTo(searchMostLetters));
      expect(long.startsWith(sent), isTrue);
      expect(sent.endsWith(' '), isFalse);
    });

    test('each top-level category ticked becomes itself and every category under it', () {
      List<String> slugsFor(Set<String> tops, [CategoryCatalog catalog = CategoryCatalog.builtIn]) =>
          searchRequestFor('', ListingFilters(categories: tops), catalog: catalog)!.categorySlugs;

      expect(slugsFor(<String>{textbooksCategorySlug}), <String>[
        'calculators-study-supplies',
        'other-books',
        'textbooks',
        'textbooks-course-materials',
      ]);
      expect(slugsFor(<String>{housingCategorySlug}), <String>['apartments-rooms', 'housing', 'roommates']);
      expect(slugsFor(<String>{'clothing-shoes-accessories'}), hasLength(6));
      expect(slugsFor(<String>{'clothing-shoes-accessories'}), contains('shoes-sneakers'));
      expect(slugsFor(<String>{'electronics'}), hasLength(10));
      expect(slugsFor(<String>{'electronics'}), contains('laptops-desktops'));
      expect(slugsFor(<String>{otherCategorySlug}), <String>['other']);

      // Two ticked: both lists, A to Z, so the same ticks always make the same question.
      expect(
        slugsFor(<String>{housingCategorySlug, 'vehicles'}),
        <String>['apartments-rooms', 'cars-bikes-parts', 'housing', 'roommates', 'vehicles'],
      );

      // A retired child is still asked for under its parent (its listings still show there). A retired top-level
      // category's listings show under Other, so Other asks for them.
      final CategoryCatalog retired = CategoryCatalog(<CatalogCategory>[
        for (final CatalogCategory c in CategoryCatalog.builtIn.rows)
          if (c.slug == 'roommates' || c.slug == 'vehicles') c.copyWith(retired: true) else c,
      ]);
      expect(slugsFor(<String>{housingCategorySlug}, retired), <String>['apartments-rooms', 'housing', 'roommates']);
      expect(slugsFor(<String>{otherCategorySlug}, retired), <String>['cars-bikes-parts', 'other', 'vehicles']);
    });

    test('a price range goes in cents, each end only when it is set', () {
      final ListingSearchRequest both = _ask('', const ListingFilters(minPrice: 5, maxPrice: 50))!;
      expect((both.minPriceCents, both.maxPriceCents), (500, 5000));

      final ListingSearchRequest free = _ask('', const ListingFilters(maxPrice: 0))!;
      expect((free.minPriceCents, free.maxPriceCents), (null, 0));

      final ListingSearchRequest andUp = _ask('', const ListingFilters(minPrice: 100))!;
      expect((andUp.minPriceCents, andUp.maxPriceCents), (10000, null));
    });

    test('one sale format is sent; two are left for the app to apply', () {
      for (final SaleFormat format in SaleFormat.values) {
        expect(_ask('', ListingFilters(formats: <SaleFormat>{format}))!.saleFormat, format);
      }
      expect(
        _ask('desk', const ListingFilters(formats: <SaleFormat>{SaleFormat.priced, SaleFormat.free}))!
            .saleFormat,
        isNull,
      );
    });

    test('each order: the server\'s own where it has one, relevance for "Ending soon"', () {
      SearchOrder orderFor(ListingSort sort) => _ask('desk', ListingFilters(sort: sort))!.order;
      expect(orderFor(ListingSort.bestMatch), SearchOrder.relevance);
      expect(orderFor(ListingSort.newest), SearchOrder.newest);
      expect(orderFor(ListingSort.priceLowToHigh), SearchOrder.priceLowToHigh);
      expect(orderFor(ListingSort.priceHighToLow), SearchOrder.priceHighToLow);
      expect(orderFor(ListingSort.endingSoon), SearchOrder.relevance);

      // A price order is a reason to ask on its own: only the server knows the cheapest of ALL the listings.
      expect(
        _ask('', const ListingFilters(sort: ListingSort.priceLowToHigh)),
        const ListingSearchRequest(order: SearchOrder.priceLowToHigh),
      );
      expect(
        _ask('', const ListingFilters(sort: ListingSort.priceHighToLow)),
        const ListingSearchRequest(order: SearchOrder.priceHighToLow),
      );
    });

    test('a filter the server does not know leaves the question the same, so nothing new is asked', () {
      expect(
        _ask('desk', const ListingFilters(conditions: <ListingCondition>{ListingCondition.good})),
        _ask('desk', _none),
      );
      expect(
        _ask('desk', const ListingFilters(majors: <String>{'Biology'})),
        _ask('desk', _none),
      );
      expect(_ask('desk ', _none), _ask('desk', _none), reason: 'a space typed after a word');
    });
  });

  group('what the results page shows (serverResults)', () {
    final Listing lamp = _row('1', 'Desk lamp', hoursAgo: 1);
    final Listing desk = _row('2', 'Standing desk', price: 80, hoursAgo: 2);
    final Listing book = _row('3', 'Calculus textbook', category: 'textbooks', hoursAgo: 3);
    final List<Listing> home = <Listing>[lamp, desk, book];

    ListingResults show(
      ServerSearchState search, {
      List<Listing>? held,
      ListingFilters filters = _none,
      String query = '',
      bool reachedLimit = false,
    }) =>
        serverResults(
          search: search,
          browsable: <Listing>[for (final Listing l in held ?? home) if (l.isAvailable) l],
          all: held ?? home,
          reachedLimit: reachedLimit,
          filters: filters,
          query: query,
          now: testNow,
          catalog: CategoryCatalog.builtIn,
        );

    ServerSearchState answered(String words, List<Listing> rows, {String? next, bool capped = false}) {
      final ListingSearchRequest request = ListingSearchRequest(words: words);
      return ServerSearchState(request: request, answered: request, rows: rows, nextCursor: next, capped: capped);
    }

    test('the server is not asked: the listings Home holds, filtered on the phone as before', () {
      const ListingFilters good = ListingFilters(conditions: <ListingCondition>{ListingCondition.good});
      final ListingResults results = show(const ServerSearchState(), filters: good);
      expect(_ids(results.listings), <String>['1', '2', '3']);
      expect(results.progress, ResultsProgress.complete);
      // Home's fetch stopped at its 200: there may be more the app never saw, so the count is a floor.
      expect(show(const ServerSearchState(), filters: good, reachedLimit: true).progress, ResultsProgress.beyondLimit);
    });

    test('answered: the server\'s rows in the server\'s order, words not matched again', () {
      // "Desk lmap" is a misspelling the server forgave, and row 9 is older than anything Home holds.
      final Listing old = _row('9', 'Lamp shade', hoursAgo: 900);
      final ListingResults results = show(answered('lmap', <Listing>[old, lamp]), query: 'lmap');
      expect(_ids(results.listings), <String>['9', '1']);
      expect(results.progress, ResultsProgress.complete);
    });

    test('answered: condition, and a second sale format, are applied by the app to the rows that came back', () {
      final Listing worn = _row('7', 'Old lamp', condition: ListingCondition.fair);
      final Listing free = _row('8', 'Free lamp', price: 0);
      final Listing bids = _row('6', 'Lamp at auction', auction: _auctionEndingIn(2));
      final ServerSearchState search = answered('lamp', <Listing>[lamp, worn, free, bids]);

      const ListingFilters good = ListingFilters(conditions: <ListingCondition>{ListingCondition.good});
      expect(_ids(show(search, filters: good, query: 'lamp').listings), <String>['1', '8', '6']);

      const ListingFilters twoFormats = ListingFilters(formats: <SaleFormat>{SaleFormat.priced, SaleFormat.free});
      expect(_ids(show(search, filters: twoFormats, query: 'lamp').listings), <String>['1', '7', '8']);
    });

    test('answered with a category ticked: a row filed under one of its children stays, any other is left out', () {
      const ListingFilters home = ListingFilters(categories: <String>{'home-furniture-kitchen'});
      final ListingSearchRequest request = _ask('', home)!;
      final Listing fridge = _row('5', 'Mini fridge', category: 'appliances');
      final ServerSearchState search =
          ServerSearchState(request: request, answered: request, rows: <Listing>[lamp, fridge, desk]);
      expect(_ids(show(search, filters: home).listings), <String>['5']);
    });

    test('answered: the copy the app holds wins over the row, and one its owner deleted is left out', () {
      final Listing lampInFull = _row('1', 'Desk lamp', description: 'Works well.');
      final Listing deskDeleted = _row('2', 'Standing desk', status: ListingStatus.unbrowsable);
      final ListingResults results = show(
        answered('desk', <Listing>[_row('1', 'Desk lamp'), _row('2', 'Standing desk')]),
        held: <Listing>[lampInFull, deskDeleted],
        query: 'desk',
      );
      expect(results.listings, <Listing>[lampInFull]);
    });

    test('answered: more to load, the most loaded, or the whole answer', () {
      expect(show(answered('lamp', <Listing>[lamp], next: 'p2')).progress, ResultsProgress.moreToLoad);
      expect(show(answered('lamp', <Listing>[lamp], capped: true)).progress, ResultsProgress.beyondLimit);
      expect(show(answered('lamp', <Listing>[lamp])).progress, ResultsProgress.complete);
    });

    test('answered, "Ending soon": the app puts the rows it has loaded in order, live auctions first', () {
      final Listing soon = _row('6', 'Lamp A', auction: _auctionEndingIn(1));
      final Listing later = _row('7', 'Lamp B', auction: _auctionEndingIn(5));
      final ListingResults results = show(
        answered('lamp', <Listing>[lamp, later, soon]),
        filters: const ListingFilters(sort: ListingSort.endingSoon),
        query: 'lamp',
      );
      expect(_ids(results.listings), <String>['6', '7', '1']);
    });

    test('not answered yet: what matches among the listings held, and among the rows of the answer before', () {
      // The server answered "lam" with a lamp Home does not hold; the student has now typed "lamp".
      final Listing old = _row('9', 'Lamp shade', hoursAgo: 900);
      const ListingSearchRequest before = ListingSearchRequest(words: 'lam');
      final ServerSearchState search = ServerSearchState(
        request: const ListingSearchRequest(words: 'lamp'),
        answered: before,
        rows: <Listing>[old, lamp],
        loading: true,
      );
      final ListingResults results = show(search, query: 'lamp');
      expect(_ids(results.listings).toSet(), <String>{'1', '9'});
      expect(results.progress, ResultsProgress.searching);
    });

    test('the server did not answer: the matches among the listings held stay, marked as unanswered', () {
      final ServerSearchState search = ServerSearchState(
        request: const ListingSearchRequest(words: 'desk'),
        failure: const Failed(FailureReason.noConnection),
      );
      final ListingResults results = show(search, query: 'desk');
      expect(_ids(results.listings).toSet(), <String>{'1', '2'});
      expect(results.progress, ResultsProgress.unanswered);
    });
  });

  group('asking the server (ServerSearch)', () {
    _searchTest('nothing is asked with no words and no filters, or for a filter the server does not know', (
      WidgetTester tester,
      ProviderContainer c,
      _FakeApi api,
    ) async {
      expect(c.read(serverSearchProvider), const ServerSearchState());
      c.read(listingFiltersProvider.notifier).toggleCondition(ListingCondition.good);
      c.read(listingFiltersProvider.notifier).setSort(ListingSort.newest);
      expect(c.read(serverSearchProvider), const ServerSearchState());
      await tester.pump(const Duration(seconds: 2));
      expect(api.asked, isEmpty);
    });

    _searchTest('words are asked once the student has stopped typing for 300 ms, for their own college', (
      WidgetTester tester,
      ProviderContainer c,
      _FakeApi api,
    ) async {
      api.onSearch = (_, _) => ListingSearchAnswer.page(<Listing>[_row('9', 'Desk lamp')], nextCursor: 'p2');

      final ServerSearchState typed = _type(c, 'Desk');
      expect(typed.loading, isTrue);
      expect(typed.isAnswered, isFalse);
      await tester.pump(searchWait - const Duration(milliseconds: 1));
      expect(api.asked, isEmpty, reason: 'still inside the wait');

      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(
        api.asked.single,
        (request: const ListingSearchRequest(words: 'desk'), cursor: null, tenantId: landerCollegeId),
      );
      final ServerSearchState now = c.read(serverSearchProvider);
      expect(now.isAnswered, isTrue);
      expect(now.loading, isFalse);
      expect(_ids(now.rows), <String>['9']);
      expect(now.hasMore, isTrue);
    });

    _searchTest('typing quickly asks once, for the last thing typed', (
      WidgetTester tester,
      ProviderContainer c,
      _FakeApi api,
    ) async {
      api.onSearch = (_, _) => const ListingSearchAnswer.page(<Listing>[]);
      for (final String text in <String>['d', 'de', 'des', 'desk']) {
        _type(c, text);
        await tester.pump(const Duration(milliseconds: 120));
      }
      expect(api.asked, isEmpty);
      await _waitOut(tester);
      expect(api.asked.single.request.words, 'desk');
    });

    _searchTest('each filter the server can apply asks again, with that filter in the question', (
      WidgetTester tester,
      ProviderContainer c,
      _FakeApi api,
    ) async {
      api.onSearch = (_, _) => const ListingSearchAnswer.page(<Listing>[]);
      final ListingFiltersNotifier filters = c.read(listingFiltersProvider.notifier);
      Future<ListingSearchRequest> after(void Function() change) async {
        change();
        c.read(serverSearchProvider);
        await _waitOut(tester);
        return api.asked.last.request;
      }

      final ListingSearchRequest inCategory = await after(() => filters.toggleCategory(housingCategorySlug));
      expect(inCategory.categorySlugs, <String>['apartments-rooms', 'housing', 'roommates']);
      final ListingSearchRequest priced = await after(() => filters.setPriceRange(min: 10, max: 20));
      expect((priced.minPriceCents, priced.maxPriceCents), (1000, 2000));
      expect(
        priced.categorySlugs,
        <String>['apartments-rooms', 'housing', 'roommates'],
        reason: 'the category is still in the question',
      );
      expect((await after(() => filters.toggleFormat(SaleFormat.free))).saleFormat, SaleFormat.free);
      expect((await after(() => filters.setSort(ListingSort.priceHighToLow))).order, SearchOrder.priceHighToLow);
      expect(api.asked, hasLength(4));

      // A filter the server does not know is the same question: the rows held are filtered again, nothing is asked.
      filters.toggleCondition(ListingCondition.good);
      expect(c.read(serverSearchProvider).isAnswered, isTrue);
      await _waitOut(tester);
      expect(api.asked, hasLength(4));
    });

    _searchTest('an answer that arrives for an older question is dropped', (
      WidgetTester tester,
      ProviderContainer c,
      _FakeApi api,
    ) async {
      _type(c, 'lamp');
      await _waitOut(tester);
      _type(c, 'desk');
      await _waitOut(tester);
      expect(api.asked.map((_Asked a) => a.request.words), <String>['lamp', 'desk']);

      // The newer question is answered first; the older one's answer comes in late.
      api.waiting[1].complete(ListingSearchAnswer.page(<Listing>[_row('2', 'Standing desk')]));
      await tester.pump();
      api.waiting[0].complete(ListingSearchAnswer.page(<Listing>[_row('1', 'Desk lamp')]));
      await tester.pump();

      final ServerSearchState now = c.read(serverSearchProvider);
      expect(now.answered, const ListingSearchRequest(words: 'desk'));
      expect(_ids(now.rows), <String>['2']);
    });

    _searchTest('a search that does not answer keeps the rows held and says why; Try again asks at once', (
      WidgetTester tester,
      ProviderContainer c,
      _FakeApi api,
    ) async {
      api.onSearch = (_, _) => ListingSearchAnswer.page(<Listing>[_row('1', 'Desk lamp')]);
      _type(c, 'lam');
      await _waitOut(tester);

      api.onSearch = (_, _) => const ListingSearchAnswer.failed(Failed(FailureReason.tooManyRequests));
      _type(c, 'lamp');
      await _waitOut(tester);
      ServerSearchState now = c.read(serverSearchProvider);
      expect(now.failure, isA<Failed>().having((Failed f) => f.reason, 'reason', FailureReason.tooManyRequests));
      expect(now.isAnswered, isFalse);
      expect(now.loading, isFalse);
      expect(_ids(now.rows), <String>['1'], reason: 'the answer before is still held');

      api.onSearch = (_, _) => ListingSearchAnswer.page(<Listing>[_row('9', 'Lamp shade')]);
      c.read(serverSearchProvider.notifier).retry();
      expect(c.read(serverSearchProvider).loading, isTrue);
      await tester.pump(); // no wait this time
      now = c.read(serverSearchProvider);
      expect(api.asked, hasLength(3));
      expect(now.failure, isNull);
      expect(now.isAnswered, isTrue);
      expect(_ids(now.rows), <String>['9']);
    });

    _searchTest('"Show more" asks for the next page and adds it to the end, each listing once', (
      WidgetTester tester,
      ProviderContainer c,
      _FakeApi api,
    ) async {
      api.onSearch = (_, String? cursor) => switch (cursor) {
            null => ListingSearchAnswer.page(<Listing>[_row('1', 'Lamp one'), _row('2', 'Lamp two')], nextCursor: 'p2'),
            // A listing posted in between pushed row 2 onto this page as well.
            _ => ListingSearchAnswer.page(<Listing>[_row('2', 'Lamp two'), _row('3', 'Lamp three')]),
          };
      _type(c, 'lamp');
      await _waitOut(tester);
      expect(c.read(serverSearchProvider).hasMore, isTrue);

      unawaited(c.read(serverSearchProvider.notifier).more());
      expect(c.read(serverSearchProvider).loadingMore, isTrue);
      unawaited(c.read(serverSearchProvider.notifier).more()); // a second tap while it loads asks nothing
      await tester.pump();

      expect(api.asked.map((_Asked a) => a.cursor), <String?>[null, 'p2']);
      expect(api.asked.last.request, const ListingSearchRequest(words: 'lamp'));
      final ServerSearchState now = c.read(serverSearchProvider);
      expect(_ids(now.rows), <String>['1', '2', '3']);
      expect(now.hasMore, isFalse);
      expect(now.loadingMore, isFalse);
      expect(now.reachedMost, isFalse);
    });

    _searchTest('a search stops at four pages, 200 results, and says the server had more', (
      WidgetTester tester,
      ProviderContainer c,
      _FakeApi api,
    ) async {
      int page = 0;
      api.onSearch = (_, _) {
        final int first = page * searchPageSize;
        page += 1;
        return ListingSearchAnswer.page(
          <Listing>[for (int i = first; i < first + searchPageSize; i++) _row('$i', 'Lamp $i')],
          nextCursor: 'p${page + 1}',
        );
      };
      _type(c, 'lamp');
      await _waitOut(tester);
      for (int i = 0; i < 5; i++) {
        unawaited(c.read(serverSearchProvider.notifier).more());
        await tester.pump();
      }
      final ServerSearchState now = c.read(serverSearchProvider);
      expect(api.asked, hasLength(searchMostPages));
      expect(now.rows, hasLength(searchMostResults));
      expect(searchMostResults, 200);
      expect(now.hasMore, isFalse);
      expect(now.reachedMost, isTrue);
    });

    _searchTest('a further page that does not load keeps what is shown, and can be asked for again', (
      WidgetTester tester,
      ProviderContainer c,
      _FakeApi api,
    ) async {
      api.onSearch = (_, _) => ListingSearchAnswer.page(<Listing>[_row('1', 'Lamp one')], nextCursor: 'p2');
      _type(c, 'lamp');
      await _waitOut(tester);

      api.onSearch = (_, _) => const ListingSearchAnswer.failed(Failed(FailureReason.noConnection));
      unawaited(c.read(serverSearchProvider.notifier).more());
      await tester.pump();
      ServerSearchState now = c.read(serverSearchProvider);
      expect(now.moreFailure, isNotNull);
      expect(now.failure, isNull, reason: 'the first page did answer');
      expect(_ids(now.rows), <String>['1']);
      expect(now.hasMore, isTrue);

      api.onSearch = (_, _) => ListingSearchAnswer.page(<Listing>[_row('2', 'Lamp two')]);
      unawaited(c.read(serverSearchProvider.notifier).more());
      await tester.pump();
      now = c.read(serverSearchProvider);
      expect(api.asked.last.cursor, 'p2');
      expect(now.moreFailure, isNull);
      expect(_ids(now.rows), <String>['1', '2']);
    });

    _searchTest('back at the question already answered, nothing is asked again', (
      WidgetTester tester,
      ProviderContainer c,
      _FakeApi api,
    ) async {
      api.onSearch = (_, _) => ListingSearchAnswer.page(<Listing>[_row('1', 'Desk lamp')]);
      _type(c, 'lamp');
      await _waitOut(tester);
      expect(api.asked, hasLength(1));

      expect(_type(c, 'lamps').loading, isTrue);
      await tester.pump(const Duration(milliseconds: 100));
      final ServerSearchState back = _type(c, 'lamp');
      expect(back.isAnswered, isTrue);
      expect(back.loading, isFalse);
      await _waitOut(tester);
      expect(api.asked, hasLength(1));
    });

    _searchTest('clearing the search, or signing out, puts the answer away and drops one still on its way', (
      WidgetTester tester,
      ProviderContainer c,
      _FakeApi api,
    ) async {
      _type(c, 'lamp');
      await _waitOut(tester);
      expect(api.waiting, hasLength(1));
      expect(_type(c, ''), const ServerSearchState());
      api.waiting.single.complete(ListingSearchAnswer.page(<Listing>[_row('1', 'Desk lamp')]));
      await tester.pump();
      expect(c.read(serverSearchProvider), const ServerSearchState());

      api.onSearch = (_, _) => ListingSearchAnswer.page(<Listing>[_row('1', 'Desk lamp')]);
      _type(c, 'lamp');
      await _waitOut(tester);
      expect(c.read(serverSearchProvider).isAnswered, isTrue);
      c.read(sessionProvider.notifier).signOut();
      expect(c.read(serverSearchProvider), const ServerSearchState());
      expect(c.read(listingSearchQueryProvider), '', reason: 'the search box belongs to the student who left');
    });

    _searchTest('a result that turned out to be gone leaves the answer held', (
      WidgetTester tester,
      ProviderContainer c,
      _FakeApi api,
    ) async {
      api.onSearch = (_, _) => ListingSearchAnswer.page(<Listing>[_row('1', 'Lamp one'), _row('2', 'Lamp two')]);
      _type(c, 'lamp');
      await _waitOut(tester);
      c.read(serverSearchProvider.notifier).forget('1');
      final ServerSearchState now = c.read(serverSearchProvider);
      expect(_ids(now.rows), <String>['2']);
      expect(now.isAnswered, isTrue);
      expect(now.row('1'), isNull);
      expect(now.row('2')!.title, 'Lamp two');
    });
  });

  group('the demo build', () {
    test('its search and filters are worked out on the phone and never reach for the server', () async {
      expect(usesServer, isFalse, reason: 'plain `flutter test` is the demo build');
      // No fake server is handed in: reading the server API here would throw.
      final ProviderContainer c = await makeContainer(signedIn: true);
      c.read(listingSearchQueryProvider.notifier).set('desk');
      c.read(listingFiltersProvider.notifier)
        ..toggleCategory(otherCategorySlug)
        ..setPriceRange(min: 5, max: 500)
        ..toggleFormat(SaleFormat.priced)
        ..setSort(ListingSort.priceLowToHigh);

      final ListingResults results = c.read(listingResultsProvider);
      expect(results.progress, ResultsProgress.complete);
      expect(c.read(visibleListingsProvider), results.listings);
      expect(c.read(visibleListingCountProvider), ListingCount(results.listings.length));
      expect(c.read(listingByIdProvider('no-such-listing')), isNull);
      expect(c.read(listingByIdProvider(c.read(browsableListingsProvider).first.id)), isNotNull);

      expect(c.exists(serverSearchProvider), isFalse);
      expect(c.exists(serverSearchRequestProvider), isFalse);
      expect(c.exists(serverResultsProvider), isFalse);
      expect(c.exists(serverListingsProvider), isFalse);
      expect(c.exists(listingsApiProvider), isFalse);
    });
  });

  group('words that never state a total the app does not have', () {
    test('the filters sheet\'s button', () {
      expect(showListingsLabel(const ListingCount(0)), 'No matches');
      expect(showListingsLabel(const ListingCount(1)), 'Show 1 listing');
      expect(showListingsLabel(const ListingCount(23)), 'Show 23 listings');
      expect(showListingsLabel(const ListingCount(50, ResultsProgress.moreToLoad)), 'Show 50+ listings');
      expect(showListingsLabel(const ListingCount(0, ResultsProgress.moreToLoad)), 'Show listings');
      expect(showListingsLabel(const ListingCount(200, ResultsProgress.beyondLimit)), 'Show 200+ listings');
      expect(showListingsLabel(const ListingCount(0, ResultsProgress.beyondLimit)), 'No matches');
      expect(showListingsLabel(const ListingCount(6, ResultsProgress.searching)), 'Show listings');
      expect(showListingsLabel(const ListingCount(6, ResultsProgress.unanswered)), 'Show listings');
      expect(showListingsLabel(const ListingCount(0, ResultsProgress.unanswered)), 'Show listings');

      // The button is off only when the app knows there is nothing to show and nothing more to fetch.
      expect(const ListingCount(0).isNone, isTrue);
      expect(const ListingCount(0, ResultsProgress.beyondLimit).isNone, isTrue);
      expect(const ListingCount(0, ResultsProgress.searching).isNone, isFalse);
      expect(const ListingCount(0, ResultsProgress.unanswered).isNone, isFalse);
      expect(const ListingCount(0, ResultsProgress.moreToLoad).isNone, isFalse);
      expect(const ListingCount(3).isNone, isFalse);
    });

    test('the line above the results', () {
      ListingResults of(int count, ResultsProgress progress) =>
          ListingResults(<Listing>[for (int i = 0; i < count; i++) _row('$i', 'Lamp $i')], progress: progress);

      // The whole answer, or the server did not answer: the plain count of what is on the page stays.
      expect(unsettledResultsLine(of(6, ResultsProgress.complete), 'desk'), isNull);
      expect(unsettledResultsLine(of(6, ResultsProgress.unanswered), 'desk'), isNull);

      expect(unsettledResultsLine(of(6, ResultsProgress.searching), 'desk'), 'Searching for “desk”…');
      expect(unsettledResultsLine(of(0, ResultsProgress.searching), ''), 'Searching…');
      expect(unsettledResultsLine(of(50, ResultsProgress.moreToLoad), 'desk'), '50+ listings match “desk”');
      expect(unsettledResultsLine(of(50, ResultsProgress.moreToLoad), ''), '50+ listings match');
      expect(unsettledResultsLine(of(0, ResultsProgress.moreToLoad), 'desk'), 'No matches yet for “desk”');
      expect(unsettledResultsLine(of(0, ResultsProgress.moreToLoad), ''), 'No matches yet');
      expect(unsettledResultsLine(of(200, ResultsProgress.beyondLimit), ''), '200+ listings match');
      expect(unsettledResultsLine(of(0, ResultsProgress.beyondLimit), 'desk'), isNull);
    });
  });
}
