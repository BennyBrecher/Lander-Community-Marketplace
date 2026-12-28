// Listings in the SERVER build: fetched from Serverpod, and every write sent to it. The demo build's catalogue and
// pretend server live in demo_listings.dart and listings_providers.dart; this file is their real counterpart, and
// both feed the same providers, so Home, a listing's page and the post form are the same screens in both builds.
//
// How the pieces fit:
// - [ServerListings] holds the listings the app has fetched: the newest ones for Home (fetched when a student signs
//   in, after each write, and every [listingsRefreshEvery] while LCM is open) and the full details of any listing
//   whose page was opened. A list row from Serverpod is short (no description, no seller name), so opening a
//   listing fetches the rest. With them it holds the student's own taken-down listings that still exist, each with
//   its sale (listMyTakenDownListings), so My listings shows them after the app starts again; they are fetched
//   along with Home's, when My listings opens, and after a sale is saved. And it holds the student's own listings
//   that are still up (listMyPosts): search leaves out an auction that has ended, and its seller still needs it.
//   Which copy of an auction is right, when several are held, is auction_merge.dart's one rule.
// - [FetchedListingsRepository] hands that list to the rest of the app through the same interface the demo
//   catalogue uses (listings_repository.dart).
// - [ServerListingWrites] sends post, edit and delete to Serverpod and answers with the same four outcomes. A bid
//   goes to the server's auction part (auction_api.dart), and its answer is merged into the copy held here; an open
//   listing's page then follows its auction live (auction_watch.dart).
// - [ListingsApi] is the short list of calls this file makes. serverpod_listings_api.dart fills it in with the
//   generated client; a test fills it in with a fake.
// - Search is in server_search.dart. Words in the search box, a category, a price range, one sale format or a price
//   order are answered by the server's own search (SDD tracer bullet TB2), a page of 50 at a time, up to 200
//   results. Until the server answers, and if it does not, the page shows what matches among the listings held
//   here. With no words and no filters Home shows the listings held here, as before.
//
// - Home's first row is the server's own choice for the student (server_recommendations.dart says when it is asked for
//   and what happens when it does not come). Its cards are held with the others, so one that is older than Home's
//   newest still shows and opens.
//
// What is NOT connected yet, and what the server build does about it (nothing here pretends):
// - Photos: uploading needs the server's Photos part. The post form offers no photo, and LCM draws each listing's
//   picture, as it does for any listing without one.
// - Pickup spot and course: the listing table of the design (SDD 5.3) has no column for them, so the post form does
//   not ask and a listing's page does not show them. ("Useful for these majors" is asked and kept since export F.)
// - Filtering by condition or major: the server's search has no such filter, so the app applies them to the rows the
//   server returns (server_search.dart).
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/backend/request_id.dart';
import '../../../core/demo/outcome.dart';
import '../../auth/data/major_providers.dart';
import '../../auth/data/session.dart';
import 'auction_api.dart';
import 'auction_merge.dart';
import 'auction_words.dart';
import 'category_catalog.dart';
import 'category_providers.dart';
import 'home_feed.dart';
import 'listing.dart';
import 'listing_draft.dart';
import 'listing_sales.dart';
import 'listing_words.dart';
import 'listings_providers.dart';
import 'listings_repository.dart';
import 'server_search.dart';

/// How often Home's listings are fetched again while LCM is open.
const Duration listingsRefreshEvery = Duration(seconds: 30);

/// The most listings Home's fetch holds: the newest 200. A college with more up than that has listings the app
/// never fetched, which is one reason the search box asks the server (server_search.dart).
const int homeListingsLimit = 200;

/// How many cards "See all" on Home's first row asks for: the most the server gives.
const int recommendationsInFull = 40;

/// The sale formats the post form offers, the same three in both builds. In the server build a bid goes to
/// Serverpod (auction_api.dart); the practice copy plays the server's part (practice_auctions.dart).
const List<SaleFormat> offeredSaleFormats = SaleFormat.values;

/// The answer to "give me this listing": it, or the word that it was taken down, that it is not there at all, or that
/// the request did not get through.
@immutable
class ListingAnswer {
  const ListingAnswer.found(Listing this.listing)
      : failure = null,
        unavailable = false;
  const ListingAnswer.unavailable()
      : listing = null,
        failure = null,
        unavailable = true;
  const ListingAnswer.gone()
      : listing = null,
        failure = null,
        unavailable = false;
  const ListingAnswer.failed(Failed this.failure)
      : listing = null,
        unavailable = false;

  final Listing? listing;
  final Failed? failure;

  /// True when the listing exists but was taken down, and the student is not its seller.
  final bool unavailable;

  @override
  bool operator ==(Object other) =>
      other is ListingAnswer &&
      other.listing == listing &&
      other.failure?.reason == failure?.reason &&
      other.unavailable == unavailable;

  @override
  int get hashCode => Object.hash(listing, failure?.reason, unavailable);
}

/// One of the student's own taken-down listings that still exists: the listing (status unbrowsable, [Listing.removedAt]
/// when it was taken down) and its sale as LCM gives it.
@immutable
class TakenDownListing {
  const TakenDownListing({required this.listing, required this.sale});

  final Listing listing;
  final ListingSale sale;

  @override
  bool operator ==(Object other) => other is TakenDownListing && other.listing == listing && other.sale == sale;

  @override
  int get hashCode => Object.hash(listing, sale);
}

/// The calls listings make to Serverpod's Listings module (SDD table T-api, "Listings").
abstract interface class ListingsApi {
  /// listCategories: every category of the three boards, retired ones included. Null: the request did not get
  /// through (category_providers.dart keeps the list it has).
  Future<List<CatalogCategory>?> categories();

  /// The newest available listings of the student's college, as short rows. Null: the request did not get through.
  /// [tenantId] is the college id the app files them under.
  Future<List<Listing>?> newest({required String tenantId});

  /// searchListings: one page of the available listings that match [request], as short rows in the server's
  /// order, and where the next page starts. [cursor] is that marker from the page before; null asks for the first.
  Future<ListingSearchAnswer> search(ListingSearchRequest request, {String? cursor, required String tenantId});

  /// recommendedListings: the first row of Home as the server chooses it for the signed-in student, at most [limit]
  /// cards, best first. Null for ANY reason it did not come (no connection, a server too old to know the call, too many
  /// asks): nobody is told, and Home works the row out itself.
  Future<RecommendedRow?> recommended({required int limit, required String tenantId});

  /// listMyTakenDownListings: the signed-in student's own taken-down listings that still exist, the latest taken down
  /// first, each with its sale. Null: the request did not get through.
  Future<List<TakenDownListing>?> mineTakenDown({required String tenantId});

  /// listMyPosts: every listing the signed-in student ever posted, as short rows: the taken-down ones too, with no
  /// date. Null: the request did not get through.
  Future<List<Listing>?> mine({required String tenantId});

  /// getListing: one listing in full.
  Future<ListingAnswer> detail(String id, {required String tenantId});

  /// createListing. [requestId] lets a retry after a lost answer find the listing it already made (SDD 6.1).
  /// Succeeded carries the new listing's id.
  Future<Outcome> create(ListingDraft draft, {required String requestId});

  /// updateMyListing.
  Future<Outcome> update(String id, ListingDraft draft);

  /// delistMyListing.
  Future<Outcome> delist(String id);
}

/// The app's one [ListingsApi]. The server build's real one is handed in from main.dart; a test hands in a fake.
final Provider<ListingsApi> listingsApiProvider = Provider<ListingsApi>(
  (Ref ref) => throw StateError(
    'listingsApiProvider was not overridden. The server build passes the real one from main.dart; a test passes a '
    'fake.',
  ),
);

/// What the app has fetched.
@immutable
class ServerListingsState {
  const ServerListingsState({
    this.listings = const <Listing>[],
    this.loading = false,
    this.failure,
    this.reachedLimit = false,
    this.takenDownSales = const <String, ListingSale>{},
    this.answers = const <String, ListingAnswer>{},
    this.recommended,
    this.recommendedInFull,
  });

  /// Every listing the app holds, newest first.
  final List<Listing> listings;

  /// True until the first fetch has answered.
  final bool loading;

  /// Why the last fetch did not get through, or null. Home says so and offers to try again.
  final Failed? failure;

  /// True when the last fetch stopped at [homeListingsLimit]: the college may have more listings up than the app
  /// holds, so a count made from the held ones is "at least", not a total.
  final bool reachedLimit;

  /// The sale of each of the student's own taken-down listings, by listing id, as the last fetch of them gave it.
  final Map<String, ListingSale> takenDownSales;

  /// The last answer about each listing the app asked for in full, by listing id ([listingAnswerProvider]).
  final Map<String, ListingAnswer> answers;

  /// Home's first row as the server last chose it, and the longer one behind its "See all". Null: not asked yet, or the
  /// last ask did not come back with a card. (Read through shownRow, server_recommendations.dart.)
  final RecommendedRow? recommended;
  final RecommendedRow? recommendedInFull;

  @override
  bool operator ==(Object other) =>
      other is ServerListingsState &&
      listEquals(other.listings, listings) &&
      other.loading == loading &&
      other.failure == failure &&
      other.reachedLimit == reachedLimit &&
      mapEquals(other.takenDownSales, takenDownSales) &&
      mapEquals(other.answers, answers) &&
      other.recommended == recommended &&
      other.recommendedInFull == recommendedInFull;

  @override
  int get hashCode => Object.hash(
        Object.hashAll(listings),
        loading,
        failure,
        reachedLimit,
        Object.hashAllUnordered(takenDownSales.values),
        Object.hashAllUnordered(answers.values),
        recommended,
        recommendedInFull,
      );
}

class ServerListings extends Notifier<ServerListingsState> {
  /// Listings fetched in full (their page was opened, or they were just posted), by id. A full copy is richer than
  /// a list row, so it wins when both exist.
  final Map<String, Listing> _full = <String, Listing>{};
  List<Listing> _rows = const <Listing>[];

  /// Short rows the app came across elsewhere: the student's bookmarked listings (server_saved_listings.dart), which
  /// can be older than Home's newest, or taken down. Home's rows and full copies win over them.
  final Map<String, Listing> _held = <String, Listing>{};

  /// Home's first row, and the longer one behind its "See all", as the server last chose them. Home's rows, full copies
  /// and every other list win over their cards; [_rows] also says when one of them is gone ([_stillUp]). The counters
  /// drop an answer that arrives after a newer ask.
  RecommendedRow? _recommended;
  RecommendedRow? _recommendedInFull;
  int _recommendedAsks = 0;
  int _recommendedInFullAsks = 0;

  /// True once Home's list has answered for this student. Until then the recommended cards wait: on their own they
  /// would be shown, and counted in the category rows, as if they were all there is.
  bool _rowsRead = false;

  /// The student's own taken-down listings, as the last fetch of them answered.
  List<TakenDownListing> _takenDown = const <TakenDownListing>[];

  /// Counts the fetches of [_takenDown], so an answer that arrives after a newer fetch began is dropped.
  int _takenDownReads = 0;

  /// The student's own listings that are still up, as short rows. Search no longer returns an auction that has ended,
  /// so without these it would leave My listings and its seller could not hand it over. Only the ones still up:
  /// listMyPosts also returns every listing ever taken down, and [_takenDown] alone says which of those still exist.
  List<Listing> _mine = const <Listing>[];
  int _mineReads = 0;

  /// The last answer about each listing asked for in full. [_loads] counts the questions, and [_settledBy] holds the
  /// number of the question a listing's last real answer was to: an answer to an earlier one, arriving late, is
  /// dropped, so a listing taken down meanwhile does not come back.
  final Map<String, ListingAnswer> _answers = <String, ListingAnswer>{};
  int _loads = 0;
  final Map<String, int> _settledBy = <String, int>{};
  Timer? _poll;

  /// Raised each time this is built afresh (another student signed in, or nobody): an answer to a request made
  /// before that is the earlier student's, and is dropped. (A Notifier stays "mounted" when it is built again.)
  int _round = 0;

  @override
  ServerListingsState build() {
    _round += 1;
    ref.onDispose(() => _poll?.cancel());
    _full.clear();
    _held.clear();
    _recommended = null;
    _recommendedInFull = null;
    _rowsRead = false;
    _rows = const <Listing>[];
    _takenDown = const <TakenDownListing>[];
    _takenDownReads += 1;
    _mine = const <Listing>[];
    _mineReads += 1;
    _answers.clear();
    _settledBy.clear();
    _poll?.cancel();
    // The listings belong to whoever is signed in (their college's): a different student starts from nothing.
    final String? student = ref.watch(signedInStudentIdProvider);
    // A developer who starts or stops browsing another college (the dashboard's demo college) is shown a different
    // college's listings by the server, so the fetched ones start again from nothing then too.
    ref.watch(browsingCollegeNameProvider);
    if (student == null) return const ServerListingsState();
    unawaited(Future<void>.microtask(refresh));
    _poll = Timer.periodic(listingsRefreshEvery, (_) => unawaited(refresh()));
    return const ServerListingsState(loading: true);
  }

  ListingsApi get _api => ref.read(listingsApiProvider);

  String get _tenant => ref.read(currentTenantIdProvider);

  /// Fetches Home's listings again, and the lists of categories and majors with them (a developer may have changed
  /// one).
  Future<void> refresh() async {
    if (!ref.mounted) return;
    if (usesServer) unawaited(ref.read(serverCategoriesProvider.notifier).refresh());
    if (usesServer) unawaited(ref.read(serverMajorsProvider.notifier).refresh());
    unawaited(refreshTakenDown());
    unawaited(_refreshMine());
    final int round = _round;
    final List<Listing>? rows = await _api.newest(tenantId: _tenant);
    if (!ref.mounted || round != _round) return;
    if (rows == null) {
      state = ServerListingsState(
        listings: state.listings,
        failure: const Failed(FailureReason.serviceDown),
        reachedLimit: state.reachedLimit,
        takenDownSales: state.takenDownSales,
        answers: state.answers,
        recommended: state.recommended,
        recommendedInFull: state.recommendedInFull,
      );
      return;
    }
    _rows = rows;
    _rowsRead = true;
    _eachRecommended(_stillUp);
    _publish();
  }

  /// Asks for Home's first row; for the longer one behind "See all" with [inFull] ([recommendationsInFull] cards, the
  /// most the server gives). Whatever keeps the answer from coming, nothing is said: the row is then null, and Home
  /// works its own out. The row before stays until the answer is here.
  Future<void> askRecommended({bool inFull = false}) async {
    if (!ref.mounted || ref.read(signedInStudentIdProvider) == null) return;
    final int round = _round;
    final int ask = inFull ? ++_recommendedInFullAsks : ++_recommendedAsks;
    final RecommendedRow? answer = await _api.recommended(
      limit: inFull ? recommendationsInFull : recommendationLimit,
      tenantId: _tenant,
    );
    if (!ref.mounted || round != _round || ask != (inFull ? _recommendedInFullAsks : _recommendedAsks)) return;
    final RecommendedRow? row = answer == null || answer.listings.isEmpty ? null : answer;
    if (inFull) {
      _recommendedInFull = row;
    } else {
      _recommended = row;
    }
    _publish(keepStatus: true);
  }

  /// The page behind "See all" closed: its longer row goes, and so does an answer still on its way to it.
  void dropRecommendedInFull() {
    if (!ref.mounted) return;
    _recommendedInFullAsks += 1;
    if (_recommendedInFull == null) return;
    _recommendedInFull = null;
    _publish(keepStatus: true);
  }

  /// Runs the cards of both recommended rows through [change].
  void _eachRecommended(List<Listing> Function(List<Listing> cards) change) {
    RecommendedRow? changed(RecommendedRow? row) =>
        row == null ? null : RecommendedRow(listings: change(row.listings), personal: row.personal);
    _recommended = changed(_recommended);
    _recommendedInFull = changed(_recommendedInFull);
  }

  /// [cards] without those that Home's list shows to be gone. It holds the newest listings, so it holds every one
  /// posted since its oldest: a recommended card from that time that is not in it was taken down (or its auction
  /// ended) after the server chose the row. An older card is kept; only the next answer about the row knows.
  List<Listing> _stillUp(List<Listing> cards) {
    if (_rows.isEmpty) return const <Listing>[];
    final Set<String> up = <String>{for (final Listing l in _rows) l.id};
    final DateTime oldest =
        _rows.map((Listing l) => l.postedAt).reduce((DateTime a, DateTime b) => a.isBefore(b) ? a : b);
    return <Listing>[
      for (final Listing l in cards)
        if (up.contains(l.id) || l.postedAt.isBefore(oldest)) l,
    ];
  }

  /// Fetches the student's own taken-down listings again, with their sales. When the request does not get through,
  /// the ones held stay, as Home's listings do.
  Future<void> refreshTakenDown() async {
    if (!ref.mounted) return;
    final int read = ++_takenDownReads;
    final List<TakenDownListing>? found = await _api.mineTakenDown(tenantId: _tenant);
    if (!ref.mounted || read != _takenDownReads || found == null) return;
    _takenDown = List<TakenDownListing>.unmodifiable(found);
    // Home's loading and failure are its own fetch's to say, so they stay as they are.
    _publish(keepStatus: true);
  }

  /// Fetches the student's own listings again and keeps the ones still up. When the request does not get through, the
  /// ones held stay.
  Future<void> _refreshMine() async {
    final int read = ++_mineReads;
    final List<Listing>? found = await _api.mine(tenantId: _tenant);
    if (!ref.mounted || read != _mineReads || found == null) return;
    _mine = List<Listing>.unmodifiable(found.where((Listing l) => l.isAvailable));
    _publish(keepStatus: true);
  }

  /// Fetches the listing [id] in full: its page was opened, it was just posted or changed, or its auction's live link
  /// brought word that it changed (auction_watch.dart). The answer is kept for [listingAnswerProvider].
  Future<ListingAnswer> load(String id) async {
    final int round = _round;
    final int question = ++_loads;
    final ListingAnswer answer = await _api.detail(id, tenantId: _tenant);
    if (!ref.mounted || round != _round || question < (_settledBy[id] ?? 0)) return answer;
    _answers[id] = answer;
    if (answer.failure != null) {
      _publish(keepStatus: true);
      return answer;
    }
    _settledBy[id] = question;
    final Listing? listing = answer.listing;
    if (listing != null) {
      final Auction? held = _full[id]?.auction;
      final Auction? read = listing.auction;
      if (read == null) {
        _full[id] = listing;
      } else {
        // An event can overtake this answer: it must not bring the older numbers back.
        final Auction now = held == null ? read : fresher(held, read, from: AuctionSource.full);
        _full[id] = listing.copyWith(auction: now);
        _teachRows(id, now);
      }
      _publish();
      return answer;
    }
    // Taken down, or gone for good: it leaves the app's copy, and the search results if it was found there. The row of
    // a bookmark that already says "taken down" stays while the listing exists: its page shows it, with its banner.
    _full.remove(id);
    if (!answer.unavailable || (_held[id]?.isAvailable ?? false)) _held.remove(id);
    _rows = _without(id, _rows);
    _mine = _without(id, _mine);
    _eachRecommended((List<Listing> cards) => _without(id, cards));
    _publish();
    ref.read(serverSearchProvider.notifier).forget(id);
    return answer;
  }

  static List<Listing> _without(String id, List<Listing> rows) => <Listing>[
        for (final Listing l in rows)
          if (l.id != id) l,
      ];

  /// Another copy of the auction of the listing [listingId] arrived: a bid's answer, a read of the auction, or an
  /// event of its live link. It goes into the full copy by the one rule (auction_merge.dart). With no full copy held
  /// nothing happens: the page's own [load] brings one.
  void applyAuction(String listingId, Auction incoming, {required AuctionSource from}) {
    if (!ref.mounted) return;
    final Listing? full = _full[listingId];
    final Auction? held = full?.auction;
    if (full == null || held == null) return;
    final Auction now = fresher(held, incoming, from: from);
    _full[listingId] = full.copyWith(auction: now);
    _teachRows(listingId, now);
    _publish(keepStatus: true);
  }

  /// Tells the short rows fetched before the full copy's auction [now] about it (Listing.learning says why).
  void _teachRows(String id, Auction now) {
    List<Listing> taught(List<Listing> rows) =>
        <Listing>[for (final Listing l in rows) l.id == id ? l.learning(now) : l];
    _rows = taught(_rows);
    _mine = taught(_mine);
    _eachRecommended(taught);
    ref.read(serverSearchProvider.notifier).learn(id, now);
  }

  /// What the app shows of the listing whose short row is [row]: the full copy when there is one, with the row's own
  /// auction numbers where they are newer.
  Listing _best(Listing row) => _full[row.id]?.withFresherRow(row) ?? row;

  /// Keeps [rows] (bookmarked listings as the server's bookmark list has them), so their pages open at once and the
  /// Items tab of Bookmarks can show them. A row already held replaces the one before; Home's own rows, full copies
  /// and the student's taken-down listings still win.
  void hold(List<Listing> rows) {
    if (!ref.mounted || rows.isEmpty) return;
    for (final Listing row in rows) {
      _held[row.id] = row;
    }
    _publish(keepStatus: true);
  }

  /// [keepStatus]: leave Home's loading and failure as they are (only the taken-down listings were fetched).
  void _publish({bool keepStatus = false}) {
    final Map<String, Listing> down = <String, Listing>{
      for (final TakenDownListing t in _takenDown)
        // A copy opened in full since then is richer, and is just as taken down.
        t.listing.id: switch (_full[t.listing.id]) {
          final Listing full? when !full.isAvailable => full,
          _ => t.listing,
        },
    };
    final Set<String> listed = <String>{for (final Listing l in _rows) l.id, ...down.keys};
    final List<Listing> mineOnly = <Listing>[
      for (final Listing row in _mine)
        if (listed.add(row.id)) row,
    ];
    final List<Listing> recommendedOnly = <Listing>[
      if (_rowsRead)
        for (final Listing row in <Listing>[...?_recommended?.listings, ...?_recommendedInFull?.listings])
          if (!_full.containsKey(row.id) && !_held.containsKey(row.id) && listed.add(row.id)) row,
    ];
    final List<Listing> all = <Listing>[
      for (final Listing row in _rows)
        if (!down.containsKey(row.id)) _best(row),
      ...down.values,
      // The student's own that no other list has: an auction that ended, or one older than Home's newest.
      for (final Listing row in mineOnly) _best(row),
      // Opened or posted listings the list does not (or no longer) show: a deleted one still opens from its page.
      for (final Listing full in _full.values)
        if (!listed.contains(full.id)) full,
      // Bookmarked listings held from the bookmark list and found nowhere else.
      for (final Listing row in _held.values)
        if (!listed.contains(row.id) && !_full.containsKey(row.id)) row,
      // Cards of Home's first row that nothing above holds: listings older than Home's newest.
      for (final Listing row in recommendedOnly) row,
    ]..sort((Listing a, Listing b) => b.postedAt.compareTo(a.postedAt));
    state = ServerListingsState(
      listings: List<Listing>.unmodifiable(all),
      loading: keepStatus && state.loading,
      failure: keepStatus ? state.failure : null,
      reachedLimit: _rows.length >= homeListingsLimit,
      takenDownSales: Map<String, ListingSale>.unmodifiable(<String, ListingSale>{
        for (final TakenDownListing t in _takenDown) t.listing.id: t.sale,
      }),
      answers: Map<String, ListingAnswer>.unmodifiable(_answers),
      recommended: _recommended,
      recommendedInFull: _recommendedInFull,
    );
  }
}

final NotifierProvider<ServerListings, ServerListingsState> serverListingsProvider =
    NotifierProvider<ServerListings, ServerListingsState>(ServerListings.new);

/// The store's LAST answer about one listing, whoever asked: its page, or the live link of its auction. Null until a
/// [ServerListings.load] of it has answered since this student signed in. Always null in the practice copy, which
/// fetches nothing.
final listingAnswerProvider = Provider.family<ListingAnswer?, String>((Ref ref, String listingId) {
  if (!usesServer) return null;
  return ref.watch(serverListingsProvider.select((ServerListingsState s) => s.answers[listingId]));
});

/// The fetched listings behind the interface every screen already reads listings through.
class FetchedListingsRepository implements ListingsRepository {
  const FetchedListingsRepository(this._listings);

  final List<Listing> _listings;

  @override
  List<Listing> all() => _listings;

  @override
  Listing? byId(String id) {
    for (final Listing listing in _listings) {
      if (listing.id == id) return listing;
    }
    return null;
  }
}

/// The server build's writes.
class ServerListingWrites implements ListingWrites {
  ServerListingWrites(this._ref);

  final Ref _ref;

  /// The draft last sent to createListing and the request id it went with. Pressing Post again on the SAME entries
  /// after "did not get through" sends the same id, so a listing whose answer was lost is not posted twice.
  ListingDraft? _lastDraft;
  String? _lastRequestId;

  /// The request id of each bid that has had no answer yet, by auction and amount. "Try again" after a lost answer
  /// sends the same id, so LCM answers with its first decision; every other bid is a new request.
  final Map<(String, int), String> _bidIds = <(String, int), String>{};

  ListingsApi get _api => _ref.read(listingsApiProvider);

  ServerListings get _store => _ref.read(serverListingsProvider.notifier);

  static Invalid _invalid(Map<DraftField, String> problems) =>
      Invalid(<String, String>{for (final MapEntry<DraftField, String> p in problems.entries) p.key.name: p.value});

  /// [draft] with an auction's end time fixed as a date and time: "1 day" is counted from [now], by the listings
  /// clock, and never by the class that sends it.
  static ListingDraft _withEndFixed(ListingDraft draft, DateTime now) =>
      draft.isAuction ? draft.endingAt(draft.endTime(now)) : draft;

  @override
  Future<Outcome> post(ListingDraft draft) async {
    // The form's own rules first, so a mistake is answered at once; Serverpod checks its rules again.
    final DateTime now = _ref.read(listingsClockProvider)();
    final Map<DraftField, String> problems = draft.problems(now: now);
    if (problems.isNotEmpty) return _invalid(problems);
    final String requestId = draft == _lastDraft && _lastRequestId != null
        ? _lastRequestId!
        : newRequestId();
    _lastDraft = draft;
    _lastRequestId = requestId;
    final Outcome outcome = await _api.create(_withEndFixed(draft, now), requestId: requestId);
    if (outcome is! Failed) {
      _lastDraft = null;
      _lastRequestId = null;
    }
    if (outcome case Succeeded(:final String id?)) {
      // Fetch it in full now, so its page (which the form opens next) has it, and Home shows it.
      await _store.load(id);
      unawaited(_store.refresh());
    }
    return outcome;
  }

  @override
  Future<Outcome> saveEdit(String id, ListingDraft draft) async {
    final Listing? before = _ref.read(listingByIdProvider(id));
    final DateTime now = _ref.read(listingsClockProvider)();
    final Map<DraftField, String> problems = draft.problems(now: now, editing: before);
    if (problems.isNotEmpty) return _invalid(problems);
    final Outcome outcome = await _api.update(id, _withEndFixed(draft, now));
    if (outcome.succeeded) {
      await _store.load(id);
      unawaited(_store.refresh());
      return Succeeded(id: id);
    }
    return outcome;
  }

  @override
  Future<Outcome> remove(String id) async {
    final Outcome outcome = await _api.delist(id);
    if (outcome.succeeded) {
      await _store.load(id);
      unawaited(_store.refresh());
    }
    return outcome;
  }

  @override
  Future<Outcome> bid(String id, int amount, {required int seenTopBid}) async {
    // The page offers no bid before the full read has brought the auction's id, so this is a safety net.
    final String? auctionId = _ref.read(listingByIdProvider(id))?.auction?.id;
    if (auctionId == null) return const NotAllowed('Open the listing again to bid.');
    final (String, int) bid = (auctionId, amount);
    final String requestId = _bidIds.putIfAbsent(bid, newRequestId);
    final BidAnswer answer = await _ref.read(auctionApiProvider).placeBid(auctionId, amount, requestId: requestId);
    // An answer of any kind but "LCM did not answer" ends this bid: the next press is a new request.
    if (answer.outcome is! Failed) _bidIds.remove(bid);
    final Auction? seen = answer.auction;
    // Before returning, so the sheet and the page behind it read the new numbers at once.
    if (seen != null) _store.applyAuction(id, seen, from: AuctionSource.full);
    if (answer.priceChanged) {
      final Listing? now = _ref.read(listingByIdProvider(id));
      if (now != null) {
        final int top = now.currentPrice;
        return Invalid(<String, String>{
          'amount': bidTooLowWords(top: top, floor: nextBidFloor(now), topChanged: top > seenTopBid),
        });
      }
    }
    return answer.outcome;
  }

  @override
  void rivalBid(String id) {}
}
