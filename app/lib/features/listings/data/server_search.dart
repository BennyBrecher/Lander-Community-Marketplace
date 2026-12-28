// The search box and the filters, answered by the SERVER (server build only). Home holds the newest 200 listings
// (server_listings.dart); a college can have more than that up, and only the server can rank by its own full-text
// index or forgive a misspelling. So when the student types words or sets a filter the server can apply, the app
// asks Serverpod's searchListings and shows ITS rows, in ITS order. The demo build never comes here: its providers
// branch on `usesServer` before they read anything in this file.
//
// How the pieces fit:
// - [searchRequestFor] turns the search box and the filter sheet into the question the server understands, or into
//   null when there is nothing the server could answer better than the listings Home already holds.
// - [ServerSearch] asks. It waits [searchWait] after the last change, drops an answer that arrives for an older
//   question, loads further pages on "Show more", and keeps the last answer's rows until a new answer replaces them.
// - [serverResults] decides what the results page shows: the server's rows once it has answered; until then, or if
//   it does not answer, what the app can tell from the listings it holds, so the page is never blank.
//
// What the server's search does, so the choices below make sense (lcm_server/lib/src/listings/listing_search.dart):
// it matches WHOLE words (PostgreSQL full-text search, with word endings folded: "lamps" finds "lamp"), titles
// counting more than descriptions; when fewer than five listings match it adds near-misses on the title, which is
// what forgives a misspelling and finds a half-typed word; it filters by category, by a price range in cents and
// by ONE sale format; it sorts by relevance, newest, or price either way; and it hands out at most 50 rows a page.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/outcome.dart';
import '../../auth/data/session.dart';
import 'auction_merge.dart';
import 'category_catalog.dart';
import 'category_providers.dart';
import 'listing.dart';
import 'listing_filters.dart';
import 'listings_providers.dart';
import 'server_listings.dart';

/// How long the app waits after the last change to the search box or the filters before it asks the server. The
/// server allows each student 60 searches a minute, and Home's own refresh uses some of them, so a word typed
/// letter by letter must not become a request per letter.
const Duration searchWait = Duration(milliseconds: 300);

/// How many rows one page of results holds: the most the server gives.
const int searchPageSize = 50;

/// How many pages one search loads at most, and so how many results it shows at most: 200, the number of listings
/// Home holds. Past that the page says so and asks for a narrower search.
const int searchMostPages = 4;
const int searchMostResults = searchPageSize * searchMostPages;

/// The longest search the server accepts, in characters (`maxQueryLength` in its listing_search.dart). It refuses a
/// longer one outright, so anything typed past this is not sent.
const int searchMostLetters = 100;

/// The orders the server's search can answer in (its own ListingSort).
enum SearchOrder { relevance, newest, priceLowToHigh, priceHighToLow }

/// One question for the server's search, already in the server's terms: category slugs, cents, one sale format.
/// Two questions with the same parts are equal, so changing a filter the server does not know (condition) is the
/// same question and asks nothing new.
@immutable
class ListingSearchRequest {
  const ListingSearchRequest({
    this.words = '',
    this.categorySlugs = const <String>[],
    this.minPriceCents,
    this.maxPriceCents,
    this.saleFormat,
    this.order = SearchOrder.relevance,
  });

  /// The words typed, in small letters with single spaces. Empty: browse without words.
  final String words;

  /// The server categories to look in (see [searchRequestFor]). Empty: any category.
  final List<String> categorySlugs;

  /// The price range in cents, both ends counted. Null on a side: no limit on that side.
  final int? minPriceCents;
  final int? maxPriceCents;

  /// The one sale format to keep, or null for any.
  final SaleFormat? saleFormat;

  final SearchOrder order;

  @override
  bool operator ==(Object other) =>
      other is ListingSearchRequest &&
      other.words == words &&
      listEquals(other.categorySlugs, categorySlugs) &&
      other.minPriceCents == minPriceCents &&
      other.maxPriceCents == maxPriceCents &&
      other.saleFormat == saleFormat &&
      other.order == order;

  @override
  int get hashCode =>
      Object.hash(words, Object.hashAll(categorySlugs), minPriceCents, maxPriceCents, saleFormat, order);

  @override
  String toString() =>
      'ListingSearchRequest("$words", $categorySlugs, $minPriceCents to $maxPriceCents, $saleFormat, ${order.name})';
}

/// The answer to one search request: a page of rows and where the next page starts, or the word that the request
/// did not get through.
@immutable
class ListingSearchAnswer {
  const ListingSearchAnswer.page(List<Listing> this.rows, {this.nextCursor}) : failure = null;
  const ListingSearchAnswer.failed(Failed this.failure)
      : rows = null,
        nextCursor = null;

  /// Short rows, like Home's, in the server's order. Null: the request did not get through.
  final List<Listing>? rows;

  /// What to send back to get the next page, or null when this page is the last. The app never reads it.
  final String? nextCursor;

  final Failed? failure;
}

/// The question to put to the server for what the search box ([query]) and the filter sheet ([filters]) hold, or
/// null when the server is NOT asked.
///
/// The server is asked when it can answer something the listings Home holds cannot: words were typed, a category,
/// a price range or exactly one sale format is set, or the order is by price. It is not asked:
/// - with no words and no filters, which is plain Home;
/// - for "Newest" or "Ending soon" alone, or for a condition or major alone: the server knows none of those
///   filters and has no "ending soon" order, so its answer would be the very listings Home already holds, newest
///   first, only slower and a page at a time;
/// - for a price range typed backwards (from $50 to $10): nothing can match, the server would refuse the question,
///   and the filter sheet already says what is wrong.
///
/// How the app's filters become the server's:
/// - categories: each top-level category ticked becomes every category whose listings show under it, from [catalog]
///   ([CategoryCatalog.slugsShownUnder]): itself and its children, retired ones included, and for Other also the
///   categories of a retired top-level one. A to Z, so the same ticks always make the same question;
/// - price: whole dollars become cents;
/// - sale format: the app lets several be ticked and the server takes one, so one ticked is sent and two are left
///   for the app to apply to the rows that come back (all three is the same as none);
/// - condition and major: not sent; the app applies them to the rows that come back;
/// - order: "Best match" is the server's relevance (which is newest first when no words are typed), "Newest" and
///   the two price orders are the server's own, and "Ending soon" is asked for as relevance and then put in order
///   by the app, among the rows it has loaded.
ListingSearchRequest? searchRequestFor(String query, ListingFilters filters, {required CategoryCatalog catalog}) {
  final int? min = filters.minPrice;
  final int? max = filters.maxPrice;
  if (min != null && max != null && min > max) return null;

  String words = searchWords(query).join(' ');
  if (words.length > searchMostLetters) words = words.substring(0, searchMostLetters).trimRight();
  final SaleFormat? format = filters.formats.length == 1 ? filters.formats.single : null;
  final bool byPrice = filters.sort == ListingSort.priceLowToHigh || filters.sort == ListingSort.priceHighToLow;
  final bool worthAsking =
      words.isNotEmpty || filters.categories.isNotEmpty || filters.hasPriceRange || format != null || byPrice;
  if (!worthAsking) return null;

  return ListingSearchRequest(
    words: words,
    categorySlugs: (<String>{
      for (final String top in filters.categories) ...catalog.slugsShownUnder(top),
    }.toList()..sort()),
    minPriceCents: min == null ? null : min * 100,
    maxPriceCents: max == null ? null : max * 100,
    saleFormat: format,
    order: switch (filters.sort) {
      ListingSort.bestMatch || ListingSort.endingSoon => SearchOrder.relevance,
      ListingSort.newest => SearchOrder.newest,
      ListingSort.priceLowToHigh => SearchOrder.priceLowToHigh,
      ListingSort.priceHighToLow => SearchOrder.priceHighToLow,
    },
  );
}

/// The question the search box and the filters make right now, or null (see [searchRequestFor]).
final Provider<ListingSearchRequest?> serverSearchRequestProvider = Provider<ListingSearchRequest?>(
  (Ref ref) => searchRequestFor(
    ref.watch(listingSearchQueryProvider),
    ref.watch(listingFiltersProvider),
    catalog: ref.watch(categoryCatalogProvider),
  ),
);

/// Where the app is with the server's search.
@immutable
class ServerSearchState {
  const ServerSearchState({
    this.request,
    this.answered,
    this.rows = const <Listing>[],
    this.nextCursor,
    this.capped = false,
    this.loading = false,
    this.failure,
    this.loadingMore = false,
    this.moreFailure,
  });

  /// The question being asked now, or null when the server is not asked.
  final ListingSearchRequest? request;

  /// The question [rows] answer. It is [request] once the server has answered it; while a newer question is on its
  /// way it is still the one before, whose rows the app keeps so the page has something to show.
  final ListingSearchRequest? answered;

  /// The rows of the last answer, every page loaded so far, in the server's order, each listing once.
  final List<Listing> rows;

  /// Where the next page of [answered] starts, or null when there is none (or the most was reached).
  final String? nextCursor;

  /// True when the search stopped at [searchMostResults] while the server still had more.
  final bool capped;

  /// True from a change of question until its first page arrives or fails (the wait before asking included).
  final bool loading;

  /// Why the first page of [request] did not arrive, or null.
  final Failed? failure;

  /// True while a further page is on its way.
  final bool loadingMore;

  /// Why the last "Show more" did not arrive, or null.
  final Failed? moreFailure;

  /// True when [rows] are the server's answer to the question being asked now.
  bool get isAnswered => request != null && request == answered;

  /// True when "Show more" has another page to fetch.
  bool get hasMore => isAnswered && nextCursor != null;

  /// True when the most results are loaded and the server has more still.
  bool get reachedMost => isAnswered && capped;

  /// The row for the listing [id] among the last answer's, or null.
  Listing? row(String id) {
    for (final Listing listing in rows) {
      if (listing.id == id) return listing;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is ServerSearchState &&
      other.request == request &&
      other.answered == answered &&
      listEquals(other.rows, rows) &&
      other.nextCursor == nextCursor &&
      other.capped == capped &&
      other.loading == loading &&
      other.failure == failure &&
      other.loadingMore == loadingMore &&
      other.moreFailure == moreFailure;

  @override
  int get hashCode => Object.hash(
        request,
        answered,
        Object.hashAll(rows),
        nextCursor,
        capped,
        loading,
        failure,
        loadingMore,
        moreFailure,
      );
}

/// Asks the server's search, and holds its answer.
///
/// Why a change of question is handled in [build] and not in a listener: Riverpod runs `build` again whenever a
/// value it watches changes, and that is the one moment a provider may hand out a new state while a screen is
/// being drawn. The answer held is kept in the fields below, so a new `build` can still show it.
class ServerSearch extends Notifier<ServerSearchState> {
  Timer? _wait;

  /// Counts the questions. Every change of question adds one; an answer is kept only if the count is still what it
  /// was when its request left, so an answer to an older question is dropped however late it arrives.
  int _question = 0;

  /// The answer held: the question it answers, its rows (every page loaded so far), where its next page starts,
  /// whether it stopped at the most a search loads, and how many pages were loaded.
  ListingSearchRequest? _answered;
  List<Listing> _rows = const <Listing>[];
  String? _next;
  bool _capped = false;
  int _pages = 0;

  /// Who the answer held was fetched for.
  String? _student;
  String? _college;

  @override
  ServerSearchState build() {
    ref.onDispose(() => _wait?.cancel());
    _wait?.cancel();
    _question += 1;
    // The search belongs to whoever is signed in, in the college they are browsing: a different student, or a
    // developer who starts or stops browsing another college, starts from nothing (as the fetched listings do).
    final String? student = ref.watch(signedInStudentIdProvider);
    final String? college = ref.watch(browsingCollegeNameProvider);
    final ListingSearchRequest? request = ref.watch(serverSearchRequestProvider);
    if (student != _student || college != _college || student == null || request == null) _hold(null);
    _student = student;
    _college = college;
    if (student == null || request == null) return const ServerSearchState();
    // Back at the question already answered (a letter typed and taken back, a chip tapped on and off): its rows are
    // still here, so nothing is asked.
    if (request == _answered) return _state(request);
    _wait = Timer(searchWait, () => unawaited(_ask(request)));
    return _state(request, loading: true);
  }

  ListingsApi get _api => ref.read(listingsApiProvider);

  String get _tenant => ref.read(currentTenantIdProvider);

  /// Keeps [rows] as the answer to [answered] (null: keeps nothing).
  void _hold(ListingSearchRequest? answered, {List<Listing> rows = const <Listing>[], String? next, int pages = 0}) {
    final bool stopHere = pages >= searchMostPages && next != null;
    _answered = answered;
    // The server's page marker is a position in its list, so a listing posted between two pages can push one row
    // onto the next page as well: a listing already held is not added a second time.
    final Set<String> seen = <String>{};
    _rows = List<Listing>.unmodifiable(<Listing>[
      for (final Listing row in rows)
        if (seen.add(row.id)) row,
    ]);
    _next = stopHere ? null : next;
    _capped = stopHere;
    _pages = pages;
  }

  /// Where the search is, for the question [request], around the answer held.
  ServerSearchState _state(
    ListingSearchRequest request, {
    bool loading = false,
    Failed? failure,
    bool loadingMore = false,
    Failed? moreFailure,
  }) =>
      ServerSearchState(
        request: request,
        answered: _answered,
        rows: _rows,
        nextCursor: _next,
        capped: _capped,
        loading: loading,
        failure: failure,
        loadingMore: loadingMore,
        moreFailure: moreFailure,
      );

  /// Fetches the first page of [request].
  Future<void> _ask(ListingSearchRequest request) async {
    final int question = _question;
    final ListingSearchAnswer answer = await _api.search(request, tenantId: _tenant);
    // The student has asked something else since, or signed out: this is the answer to an older question.
    if (!ref.mounted || question != _question) return;
    final List<Listing>? rows = answer.rows;
    if (rows == null) {
      // The answer before stays held: the page shows what the app can tell from the listings it holds.
      state = _state(request, failure: answer.failure ?? const Failed(FailureReason.serviceDown));
      return;
    }
    _hold(request, rows: rows, next: answer.nextCursor, pages: 1);
    state = _state(request);
  }

  /// "Try again" on the line that says the search did not answer: asks the same question again, at once.
  void retry() {
    final ListingSearchRequest? request = state.request;
    if (request == null || state.failure == null) return;
    _wait?.cancel();
    _question += 1;
    state = _state(request, loading: true);
    unawaited(_ask(request));
  }

  /// "Show more": fetches the next page of the answer on show and adds it to the end.
  Future<void> more() async {
    final ListingSearchRequest? request = state.request;
    final String? cursor = state.nextCursor;
    if (request == null || cursor == null || !state.hasMore || state.loadingMore) return;
    final int question = _question;
    state = _state(request, loadingMore: true);
    final ListingSearchAnswer answer = await _api.search(request, cursor: cursor, tenantId: _tenant);
    if (!ref.mounted || question != _question) return;
    final List<Listing>? rows = answer.rows;
    if (rows == null) {
      state = _state(request, moreFailure: answer.failure ?? const Failed(FailureReason.serviceDown));
      return;
    }
    _hold(request, rows: <Listing>[..._rows, ...rows], next: answer.nextCursor, pages: _pages + 1);
    state = _state(request);
  }

  /// The listing [id] turned out to be gone (its page was opened and the server no longer has it): it leaves the
  /// results too.
  void forget(String id) {
    if (state.row(id) == null) return;
    _changeRows(<Listing>[
      for (final Listing row in _rows)
        if (row.id != id) row,
    ]);
  }

  /// The store was given a newer full copy of the auction of the listing [id]: the row found before it learns the
  /// same numbers, so the older row is not taken for news later (serverResults).
  void learn(String id, Auction auction) {
    if (state.row(id)?.auction == null) return;
    _changeRows(<Listing>[for (final Listing row in _rows) row.id == id ? row.learning(auction) : row]);
  }

  /// Puts [rows] in place of the answer's rows, and leaves the rest of the search as it is.
  void _changeRows(List<Listing> rows) {
    _rows = List<Listing>.unmodifiable(rows);
    final ServerSearchState now = state;
    final ListingSearchRequest? request = now.request;
    if (request == null) return;
    state = _state(
      request,
      loading: now.loading,
      failure: now.failure,
      loadingMore: now.loadingMore,
      moreFailure: now.moreFailure,
    );
  }
}

final NotifierProvider<ServerSearch, ServerSearchState> serverSearchProvider =
    NotifierProvider<ServerSearch, ServerSearchState>(ServerSearch.new);

/// What the results page shows in the server build, from where the search is ([search]) and the listings the app
/// holds: [browsable] are the ones Home can show, [all] every copy held (a deleted listing's too).
///
/// - The server is not asked: the search text and filters applied to the listings Home holds, as the demo build
///   does. [reachedLimit] says Home's fetch stopped at its 200, so there may be listings it never saw.
/// - The server has answered: its rows, in its order. The words are NOT matched again here (the server found a row
///   by a misspelling, a folded word ending or the description, none of which a short row would pass), but the
///   filters are: that is where condition, major and a second sale format are applied, and where a row the server's
///   wider category brought along is left out. "Ending soon" is put in order here, among the rows loaded.
/// - In both of the next two an auction that is over at [now] is left out, as Home leaves it out.
/// - The server has not answered yet, or did not answer: what the app can tell from the listings it holds, which
///   includes the rows of the answer before, so a longer word narrows what is on show instead of emptying it.
ListingResults serverResults({
  required ServerSearchState search,
  required List<Listing> browsable,
  required List<Listing> all,
  required bool reachedLimit,
  required ListingFilters filters,
  required String query,
  required DateTime now,
  required CategoryCatalog catalog,
}) {
  if (search.request == null) {
    return ListingResults(
      applyFilters(browsable, filters, query, now: now, catalog: catalog),
      progress: reachedLimit ? ResultsProgress.beyondLimit : ResultsProgress.complete,
    );
  }
  final Map<String, Listing> held = <String, Listing>{for (final Listing listing in all) listing.id: listing};
  bool over(Listing listing) => !(listing.auction?.isLiveAt(now) ?? true);
  if (search.isAnswered) {
    final List<Listing> rows = <Listing>[];
    for (final Listing row in search.rows) {
      // The copy the app holds is the fuller and the fresher one: it has the description once the page was opened,
      // and it knows when its owner has just edited or deleted the listing. Only an auction's numbers can be fresher
      // in the row: other students bid.
      final Listing listing = held[row.id]?.withFresherRow(row) ?? row;
      if (listing.isAvailable && !over(listing) && passesFilters(listing, filters, catalog: catalog)) rows.add(listing);
    }
    return ListingResults(
      filters.sort == ListingSort.endingSoon ? sortListings(rows, ListingSort.endingSoon, now: now) : rows,
      progress: search.hasMore
          ? ResultsProgress.moreToLoad
          : search.reachedMost
              ? ResultsProgress.beyondLimit
              : ResultsProgress.complete,
    );
  }
  final List<Listing> known = <Listing>[
    for (final Listing listing in browsable)
      if (!over(listing)) listing,
    for (final Listing row in search.rows)
      if (!held.containsKey(row.id) && !over(row)) row,
  ];
  return ListingResults(
    applyFilters(known, filters, query, now: now, catalog: catalog),
    progress: search.failure != null ? ResultsProgress.unanswered : ResultsProgress.searching,
  );
}

/// The server build's results page (see [serverResults]). listings_providers.dart reads it in place of its own
/// on-device filter when the build uses the server.
final Provider<ListingResults> serverResultsProvider = Provider<ListingResults>(
  (Ref ref) => serverResults(
    search: ref.watch(serverSearchProvider),
    browsable: ref.watch(browsableListingsProvider),
    all: ref.watch(allListingsProvider),
    reachedLimit: ref.watch(serverListingsProvider.select((ServerListingsState s) => s.reachedLimit)),
    filters: ref.watch(listingFiltersProvider),
    query: ref.watch(listingSearchQueryProvider),
    now: ref.watch(listingsNowProvider),
    catalog: ref.watch(categoryCatalogProvider),
  ),
);
