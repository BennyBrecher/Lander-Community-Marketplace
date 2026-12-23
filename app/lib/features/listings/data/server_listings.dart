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
//   along with Home's, when My listings opens, and after a sale is saved.
// - [FetchedListingsRepository] hands that list to the rest of the app through the same interface the demo
//   catalogue uses (listings_repository.dart).
// - [ServerListingWrites] sends post, edit and delete to Serverpod and answers with the same four outcomes.
// - [ListingsApi] is the short list of calls this file makes. serverpod_listings_api.dart fills it in with the
//   generated client; a test fills it in with a fake.
// - Search is in server_search.dart. Words in the search box, a category, a price range, one sale format or a price
//   order are answered by the server's own search (SDD tracer bullet TB2), a page of 50 at a time, up to 200
//   results. Until the server answers, and if it does not, the page shows what matches among the listings held
//   here. With no words and no filters Home shows the listings held here, as before.
//
// What is NOT connected yet, and what the server build does about it (nothing here pretends):
// - Photos: uploading needs the server's Photos part. The post form offers no photo, and LCM draws each listing's
//   picture, as it does for any listing without one.
// - Bids: the server's auction part is not connected, so the post form does not offer "Auction" and [bid] refuses.
// - Pickup spot, course and "useful for these majors": the listing table of the design (SDD 5.3) has no column for
//   them, so the post form does not ask and a listing's page does not show them.
// - Filtering by condition: the server's search has no such filter, so the app applies it to the rows the server
//   returns (server_search.dart). The major filter has no chips in this build, because no listing carries a major.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/backend/request_id.dart';
import '../../../core/demo/outcome.dart';
import '../../auth/data/session.dart';
import 'category_catalog.dart';
import 'category_providers.dart';
import 'listing.dart';
import 'listing_draft.dart';
import 'listing_sales.dart';
import 'listings_providers.dart';
import 'listings_repository.dart';
import 'server_search.dart';

/// How often Home's listings are fetched again while LCM is open.
const Duration listingsRefreshEvery = Duration(seconds: 30);

/// The most listings Home's fetch holds: the newest 200. A college with more up than that has listings the app
/// never fetched, which is one reason the search box asks the server (server_search.dart).
const int homeListingsLimit = 200;

/// The sale formats the post form offers in this build. The server build leaves out Auction until bidding is
/// connected: an auction nobody can bid on would be a listing that cannot be bought.
const List<SaleFormat> offeredSaleFormats =
    usesServer ? <SaleFormat>[SaleFormat.priced, SaleFormat.free] : SaleFormat.values;

/// The answer to "give me this listing": it, or the word that it is gone, or that the request did not get through.
@immutable
class ListingAnswer {
  const ListingAnswer.found(Listing this.listing) : failure = null;
  const ListingAnswer.gone()
      : listing = null,
        failure = null;
  const ListingAnswer.failed(Failed this.failure) : listing = null;

  final Listing? listing;
  final Failed? failure;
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

  /// listMyTakenDownListings: the signed-in student's own taken-down listings that still exist, the latest taken down
  /// first, each with its sale. Null: the request did not get through.
  Future<List<TakenDownListing>?> mineTakenDown({required String tenantId});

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

  @override
  bool operator ==(Object other) =>
      other is ServerListingsState &&
      listEquals(other.listings, listings) &&
      other.loading == loading &&
      other.failure == failure &&
      other.reachedLimit == reachedLimit &&
      mapEquals(other.takenDownSales, takenDownSales);

  @override
  int get hashCode => Object.hash(
        Object.hashAll(listings),
        loading,
        failure,
        reachedLimit,
        Object.hashAllUnordered(takenDownSales.values),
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

  /// The student's own taken-down listings, as the last fetch of them answered.
  List<TakenDownListing> _takenDown = const <TakenDownListing>[];

  /// Counts the fetches of [_takenDown], so an answer that arrives after a newer fetch began is dropped.
  int _takenDownReads = 0;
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
    _rows = const <Listing>[];
    _takenDown = const <TakenDownListing>[];
    _takenDownReads += 1;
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

  /// Fetches Home's listings again, and the category list with them (a developer may have changed it).
  Future<void> refresh() async {
    if (!ref.mounted) return;
    if (usesServer) unawaited(ref.read(serverCategoriesProvider.notifier).refresh());
    unawaited(refreshTakenDown());
    final int round = _round;
    final List<Listing>? rows = await _api.newest(tenantId: _tenant);
    if (!ref.mounted || round != _round) return;
    if (rows == null) {
      state = ServerListingsState(
        listings: state.listings,
        failure: const Failed(FailureReason.serviceDown),
        reachedLimit: state.reachedLimit,
        takenDownSales: state.takenDownSales,
      );
      return;
    }
    _rows = rows;
    _publish();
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

  /// Fetches the listing [id] in full: its page was opened, or it was just posted or changed.
  Future<ListingAnswer> load(String id) async {
    final int round = _round;
    final ListingAnswer answer = await _api.detail(id, tenantId: _tenant);
    if (!ref.mounted || round != _round) return answer;
    final Listing? listing = answer.listing;
    if (listing != null) {
      _full[id] = listing;
      _publish();
    } else if (answer.failure == null) {
      // Gone for good: it leaves the app's copy too, and the search results if it was found there.
      _full.remove(id);
      _held.remove(id);
      _rows = <Listing>[
        for (final Listing l in _rows)
          if (l.id != id) l,
      ];
      _publish();
      ref.read(serverSearchProvider.notifier).forget(id);
    }
    return answer;
  }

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
    final List<Listing> all = <Listing>[
      for (final Listing row in _rows)
        if (!down.containsKey(row.id)) _full[row.id] ?? row,
      ...down.values,
      // Opened or posted listings the list does not (or no longer) show: a deleted one still opens from its page.
      for (final Listing full in _full.values)
        if (!listed.contains(full.id)) full,
      // Bookmarked listings held from the bookmark list and found nowhere else.
      for (final Listing row in _held.values)
        if (!listed.contains(row.id) && !_full.containsKey(row.id)) row,
    ]..sort((Listing a, Listing b) => b.postedAt.compareTo(a.postedAt));
    state = ServerListingsState(
      listings: List<Listing>.unmodifiable(all),
      loading: keepStatus && state.loading,
      failure: keepStatus ? state.failure : null,
      reachedLimit: _rows.length >= homeListingsLimit,
      takenDownSales: Map<String, ListingSale>.unmodifiable(<String, ListingSale>{
        for (final TakenDownListing t in _takenDown) t.listing.id: t.sale,
      }),
    );
  }
}

final NotifierProvider<ServerListings, ServerListingsState> serverListingsProvider =
    NotifierProvider<ServerListings, ServerListingsState>(ServerListings.new);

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

  ListingsApi get _api => _ref.read(listingsApiProvider);

  ServerListings get _store => _ref.read(serverListingsProvider.notifier);

  static Invalid _invalid(Map<DraftField, String> problems) =>
      Invalid(<String, String>{for (final MapEntry<DraftField, String> p in problems.entries) p.key.name: p.value});

  @override
  Future<Outcome> post(ListingDraft draft) async {
    // The form's own rules first, so a mistake is answered at once; Serverpod checks its rules again.
    final Map<DraftField, String> problems = draft.problems(now: _ref.read(listingsClockProvider)());
    if (problems.isNotEmpty) return _invalid(problems);
    final String requestId = draft == _lastDraft && _lastRequestId != null
        ? _lastRequestId!
        : newRequestId();
    _lastDraft = draft;
    _lastRequestId = requestId;
    final Outcome outcome = await _api.create(draft, requestId: requestId);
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
    final Map<DraftField, String> problems =
        draft.problems(now: _ref.read(listingsClockProvider)(), editing: before);
    if (problems.isNotEmpty) return _invalid(problems);
    final Outcome outcome = await _api.update(id, draft);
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
  Future<Outcome> bid(String id, int amount, {required int seenTopBid}) async =>
      const NotAllowed('Bidding is not connected to the server yet.');

  @override
  void rivalBid(String id) {}
}
