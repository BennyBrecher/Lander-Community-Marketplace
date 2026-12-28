// The Riverpod providers for listings: the list, search + filters, auctions, viewing history, saved ids, and the
// writes (post, edit, delete, bid), each of which answers with an Outcome.
//
// A "provider" is a named, shared value that screens can watch. When it changes, only the screens watching it
// redraw. A "Notifier" is a provider plus the methods allowed to change it (screens call those methods through
// `ref.read(someProvider.notifier)`).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/backend/backend.dart';
import '../../../core/backend/server_bookmarks.dart';
import '../../../core/demo/deleted_posts.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_network.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/storage/preferences.dart';
import '../../auth/data/account.dart';
import '../../auth/data/demo_major_store.dart';
import '../../auth/data/major_providers.dart';
import '../../auth/data/majors.dart';
import '../../auth/data/session.dart';
import '../../auth/data/tenants.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../notifications/data/simulated_interest.dart';
import 'auction_words.dart';
import 'category_providers.dart';
import 'demo_listings.dart';
import 'home_feed.dart';
import 'listing.dart';
import 'listing_draft.dart';
import 'listing_filters.dart';
import 'listing_words.dart';
import 'listings_repository.dart';
import 'practice_auctions.dart';
import 'server_clock.dart';
import 'server_listings.dart';
import 'server_recommendations.dart';
import 'server_saved_listings.dart';
import 'server_search.dart';

// ─── Time ─────────────────────────────────────────────────────────────────────

/// The moment the app started. Read once, so the demo listings' "posted 3 hours ago" and "auction ends in 2 hours"
/// are measured from the same instant. Tests replace it with a fixed time.
final Provider<DateTime> listingsLaunchTimeProvider = Provider<DateTime>((Ref ref) => DateTime.now());

/// "What time is it now?" as a function: the demo clock (the real time, plus Settings' "Jump ahead 31 days"). Tests
/// freeze it by handing in a frozen wall clock. Used to tell live auctions from ended ones, and to count the 30 days
/// a deleted listing stays in bookmarks. In the server build it runs by the server's clock (server_clock.dart), because
/// the server decides when an auction ends.
final Provider<DateTime Function()> listingsClockProvider = Provider<DateTime Function()>((Ref ref) {
  final DateTime Function() phone = ref.watch(demoClockProvider);
  final Duration ahead = usesServer ? ref.watch(serverClockProvider) : Duration.zero;
  return () => phone().add(ahead);
});

/// "Now", kept fresh by ONE shared timer. Everything that goes by the time watches this (which auctions are still
/// live, "Posted 5m ago", the 30 days in bookmarks), so there is a single timer for all of it and not one per card.
/// A countdown's own words change between its ticks, so what shows one goes by [countdownNowProvider], below.
///
/// It ticks once a minute, on the minute. Only while some auction is inside its last minute does it tick once
/// a second, because that is the only time a countdown shows seconds.
class ListingsNow extends Notifier<DateTime> {
  Timer? _timer;

  /// The end the next tick was set by, or null when no auction was live.
  DateTime? _end;

  @override
  DateTime build() {
    final DateTime Function() clock = ref.watch(listingsClockProvider);
    ref.onDispose(() => _timer?.cancel());
    // A listing that arrives (or an auction whose end moved) can need an earlier tick than the one set. Listened to
    // and not watched: the time itself did not change. (allListingsProvider must never watch this provider.)
    ref.listen(allListingsProvider, (List<Listing>? _, List<Listing> _) {
      final DateTime at = clock();
      if (_soonestEnd(at) != _end) _scheduleNext(at, clock);
    });
    final DateTime now = clock();
    _scheduleNext(now, clock);
    return now;
  }

  void _scheduleNext(DateTime now, DateTime Function() clock) {
    _timer?.cancel();
    _end = _soonestEnd(now);
    _timer = Timer(delayUntilNextTick(now, _end), () {
      if (!ref.mounted) return;
      final DateTime next = clock();
      state = next;
      _scheduleNext(next, clock);
    });
  }

  /// When the next live auction ends, or null when there is none.
  DateTime? _soonestEnd(DateTime now) {
    DateTime? soonest;
    for (final Listing listing in ref.read(allListingsProvider)) {
      final DateTime? end = listing.auction?.endsAt;
      if (end == null || !end.isAfter(now)) continue;
      if (soonest == null || end.isBefore(soonest)) soonest = end;
    }
    return soonest;
  }

  /// How long to wait before the next tick: to the start of the next minute, or to the moment an auction enters its
  /// last minute when that comes first; one second while an auction is inside its last minute. A plain function so a
  /// test can check it without waiting.
  static Duration delayUntilNextTick(DateTime now, DateTime? soonestEnd) {
    final int intoMinute = now.second * 1000 + now.millisecond;
    final Duration nextMinute = Duration(milliseconds: 60000 - intoMinute);
    if (soonestEnd == null) return nextMinute;
    final Duration lastMinute = soonestEnd.difference(now) - const Duration(minutes: 1);
    if (lastMinute <= Duration.zero) return const Duration(seconds: 1);
    return lastMinute < nextMinute ? lastMinute : nextMinute;
  }
}

final NotifierProvider<ListingsNow, DateTime> listingsNowProvider =
    NotifierProvider<ListingsNow, DateTime>(ListingsNow.new);

/// "Now" for the countdown of an auction that ends at [end]: fresh at the very moments the countdown's words change.
///
/// [listingsNowProvider] ticks on the minute of the CLOCK, but "2m" turns into "1m" on a whole minute of the time
/// LEFT, which falls anywhere inside a clock minute. A card or a page that went by the shared tick alone kept the old
/// words for up to a minute: it read "2m" with 87 seconds left (found 2026-12-27). So whatever shows a countdown
/// watches this instead ([nowFor]). It changes whenever the shared tick does, and also when the words of this
/// countdown change: at each whole hour left while days are left, at each whole minute left under a day, at each
/// second in the last minute, and never again once the auction is over. Only the cards and the page showing this
/// auction are redrawn by it, and it keeps time only while one of them is on screen.
class CountdownNow extends Notifier<DateTime> {
  CountdownNow(this.end);

  /// When the countdown reaches nothing.
  final DateTime end;
  Timer? _timer;

  @override
  DateTime build() {
    final DateTime Function() clock = ref.watch(listingsClockProvider);
    // The shared tick as well: "Posted 5m ago" on the same page goes by the clock's minutes.
    ref.watch(listingsNowProvider);
    ref.onDispose(() => _timer?.cancel());
    final DateTime now = clock();
    _scheduleNext(now, clock);
    return now;
  }

  void _scheduleNext(DateTime now, DateTime Function() clock, {Duration least = Duration.zero}) {
    _timer?.cancel();
    final Duration? wait = untilWordsChange(end.difference(now));
    if (wait == null) return;
    _timer = Timer(wait < least ? least : wait, () {
      if (!ref.mounted) return;
      final DateTime next = clock();
      state = next;
      // A clock that has not moved (a test holds it still) is looked at again in a second, not at once for ever.
      _scheduleNext(next, clock, least: next.isAfter(now) ? Duration.zero : const Duration(seconds: 1));
    });
  }

  /// How long until a countdown with [left] on it reads differently, or null when it never will again (it is over).
  /// One millisecond is added so the tick lands just inside the next step and not on its edge, where the words are
  /// still the old ones. A plain function so a test can check it without waiting.
  static Duration? untilWordsChange(Duration left) {
    if (left <= Duration.zero) return null;
    // The smallest unit the words show at this distance (listing_words.dart, countdownWords).
    final Duration unit = left.inMinutes < 1
        ? const Duration(seconds: 1)
        : (left.inDays < 1 ? const Duration(minutes: 1) : const Duration(hours: 1));
    return Duration(microseconds: left.inMicroseconds % unit.inMicroseconds) + const Duration(milliseconds: 1);
  }
}

final countdownNowProvider = NotifierProvider.autoDispose.family<CountdownNow, DateTime, DateTime>(CountdownNow.new);

/// The "now" a card or a page showing [listing] goes by: its auction's own countdown beat, or the shared tick when it
/// is not an auction. Use it as `ref.watch(nowFor(listing))`.
ProviderListenable<DateTime> nowFor(Listing listing) {
  final DateTime? end = listing.auction?.endsAt;
  return end == null ? listingsNowProvider : countdownNowProvider(end);
}

// ─── The list ─────────────────────────────────────────────────────────────────

/// Where listings come from: the demo catalogue, or in the server build the listings fetched from Serverpod
/// (server_listings.dart). The one line the two builds differ in; every provider below reads whichever it is.
final Provider<ListingsRepository> listingsRepositoryProvider = Provider<ListingsRepository>(
  (Ref ref) => usesServer
      ? FetchedListingsRepository(ref.watch(serverListingsProvider).listings)
      : DemoListingsRepository(launchedAt: ref.watch(listingsLaunchTimeProvider)),
);

/// Listings written from this phone since the app started, newest first: the ones posted here, and a copy of every
/// listing edited, deleted or bid on here (that copy then wins over the repository's; see allListingsProvider).
///
/// IN MEMORY ONLY. There is no backend yet, so this is the pretend server's store: everything in it is gone when
/// the app is closed. Screens never call `add` themselves; they go through [ListingWrites], which checks the
/// connection, the owner and the rules first. When the AWS repository arrives, the writes call it instead and this
/// list goes away.
class PostedListings extends Notifier<List<Listing>> {
  @override
  List<Listing> build() => const <Listing>[];

  /// Puts [listing] at the front. A listing with the same id replaces the old one.
  void add(Listing listing) {
    state = List<Listing>.unmodifiable(<Listing>[
      listing,
      ...state.where((Listing l) => l.id != listing.id),
    ]);
  }

  /// Takes the listing [id] out for good (the practice dashboard's "Delete for good").
  void remove(String id) {
    state = List<Listing>.unmodifiable(state.where((Listing l) => l.id != id));
    ref.read(deletedListingIdsProvider.notifier).add(id);
  }

  /// An id no listing uses yet: "new-1", "new-2", ... (copies of edited demo listings keep their own ids, so they
  /// are not counted). A deleted one still counts, so its id is never given again.
  String nextId() {
    final Iterable<String> used = state.map((Listing l) => l.id).followedBy(ref.read(deletedListingIdsProvider));
    return 'new-${used.where((String id) => id.startsWith('new-')).length + 1}';
  }
}

final NotifierProvider<PostedListings, List<Listing>> postedListingsProvider =
    NotifierProvider<PostedListings, List<Listing>>(PostedListings.new);

/// The listings LCM staff deleted for good on the practice dashboard (core/demo/deleted_posts.dart).
final NotifierProvider<DeletedPosts, Set<String>> deletedListingIdsProvider =
    NotifierProvider<DeletedPosts, Set<String>>(DeletedPosts.new);

/// Every listing, unfiltered: the ones posted from this phone first, then the repository's.
///
/// An EDITED listing is saved through [PostedListings] under its original id, so a posted copy wins over the
/// repository's copy of the same id: the repository's is left out.
///
/// Every major on them is given by the name it has now (features/auth/data/majors.dart). In the practice copy that is
/// all a rename on the dashboard does to a listing. In the server build the listings are rewritten on the server, and
/// this covers the copies the app fetched before.
final Provider<List<Listing>> allListingsProvider = Provider<List<Listing>>((Ref ref) {
  final MajorCatalog majors = ref.watch(majorCatalogProvider);
  // The practice copy's sellers show the major they picked on Account since.
  final Map<String, String> picks =
      usesServer ? const <String, String>{} : ref.watch(practiceMajorPicksProvider);
  Listing asNow(Listing l) {
    final List<String> tagged = majors.allNowCalled(l.majors);
    final String studies = majors.nowCalled(picks[l.seller.id] ?? l.seller.major);
    if (identical(tagged, l.majors) && studies == l.seller.major) return l;
    return l.copyWith(majors: tagged, seller: l.seller.withMajor(studies));
  }

  final List<Listing> posted = ref.watch(postedListingsProvider);
  final Set<String> leftOut = <String>{
    for (final Listing l in posted) l.id,
    if (!usesServer) ...ref.watch(deletedListingIdsProvider),
  };
  return List<Listing>.unmodifiable(
    <Listing>[
      ...posted,
      ...ref.watch(listingsRepositoryProvider).all().where((Listing l) => !leftOut.contains(l.id)),
    ].map(asNow),
  );
});

/// The signed-in student's college. Nobody signed in only happens on the login screen; Lander stands in then.
final Provider<String> currentTenantIdProvider =
    Provider<String>((Ref ref) => ref.watch(currentAccountProvider)?.tenantId ?? landerCollegeId);

/// The listings a student can BROWSE (Home, search, the filter counts): available ones from their own college.
/// A deleted (Unbrowsable) listing and every other college's listing are left out (SRS 3.2; SRS 1.2, tenants), and so
/// is an auction that is over: nobody can bid on it any more.
final Provider<List<Listing>> browsableListingsProvider = Provider<List<Listing>>((Ref ref) {
  final String tenant = ref.watch(currentTenantIdProvider);
  final DateTime now = ref.watch(listingsNowProvider);
  return List<Listing>.unmodifiable(
    ref.watch(allListingsProvider).where(
          (Listing l) => l.tenantId == tenant && l.isAvailable && (l.auction?.isLiveAt(now) ?? true),
        ),
  );
});

/// The listings a student can still OPEN: their own college's, including deleted ones inside their 30-day bookmark
/// window (SRS 3.2: "still openable by any users who have the listing bookmarked for 30 days"). A deleted listing
/// past the window counts as deleted for good, so it is left out here and nothing can show it any more.
final Provider<List<Listing>> openableListingsProvider = Provider<List<Listing>>((Ref ref) {
  final String tenant = ref.watch(currentTenantIdProvider);
  final DateTime now = ref.watch(listingsNowProvider);
  return List<Listing>.unmodifiable(
    ref.watch(allListingsProvider).where((Listing l) => l.tenantId == tenant && !l.isPurgedAt(now)),
  );
});

/// One listing by id (null if it does not exist, belongs to another college, or was deleted more than 30 days ago).
/// A "family" is a provider that takes an argument. Use it as `ref.watch(listingByIdProvider('t1'))`.
final listingByIdProvider = Provider.family<Listing?, String>((Ref ref, String id) {
  for (final Listing listing in ref.watch(openableListingsProvider)) {
    if (listing.id == id) return listing;
  }
  // Server build: a search result can be older than the newest listings Home holds, so the app has no copy of it
  // yet. Its row in the results is enough to open its page, which then fetches the rest like any other listing's.
  if (usesServer) return ref.watch(serverSearchProvider.select((ServerSearchState search) => search.row(id)));
  return null;
});

// ─── Search + filters ─────────────────────────────────────────────────────────

/// The text in the search box. It belongs to the student signed in: signing out, or another student signing in on
/// the same phone, starts with an empty box (until slice 5 the last search stayed on Home for the next person).
class ListingSearchQuery extends Notifier<String> {
  @override
  String build() {
    ref.watch(signedInStudentIdProvider);
    return '';
  }

  void set(String query) => state = query;

  void clear() => state = '';
}

final NotifierProvider<ListingSearchQuery, String> listingSearchQueryProvider =
    NotifierProvider<ListingSearchQuery, String>(ListingSearchQuery.new);

/// What the filter sheet has set. Every method builds a NEW ListingFilters rather than changing the old one, so
/// Riverpod can compare old and new with `==` and tell the screens.
class ListingFiltersNotifier extends Notifier<ListingFilters> {
  /// Like the search text, the filters start afresh for each student who signs in.
  @override
  ListingFilters build() {
    ref.watch(signedInStudentIdProvider);
    // A major picked here that gets a new name on the dashboard is still picked, as the listings still carry it.
    ref.listen(majorCatalogProvider, (MajorCatalog? _, MajorCatalog now) {
      if (state.majors.isEmpty) return;
      state = _copy(majors: <String>{for (final String m in state.majors) now.nowCalled(m)});
    });
    return ListingFilters.none;
  }

  /// Adds the top-level category [slug] if it is not selected, removes it if it is.
  void toggleCategory(String slug) => state = _copy(categories: _toggled(state.categories, slug));

  /// Null on either side means "no limit on that side".
  void setPriceRange({int? min, int? max}) => state = ListingFilters(
        categories: state.categories,
        minPrice: min,
        maxPrice: max,
        formats: state.formats,
        conditions: state.conditions,
        majors: state.majors,
        sort: state.sort,
      );

  /// Adds the sale format if it is not selected, removes it if it is.
  void toggleFormat(SaleFormat format) => state = _copy(formats: _toggled(state.formats, format));

  void toggleCondition(ListingCondition condition) =>
      state = _copy(conditions: _toggled(state.conditions, condition));

  void toggleMajor(String major) => state = _copy(majors: _toggled(state.majors, major));

  void setSort(ListingSort sort) => state = _copy(sort: sort);

  void reset() => state = ListingFilters.none;

  /// A new ListingFilters with the given fields replaced and the price range kept as it is.
  ListingFilters _copy({
    Set<String>? categories,
    Set<SaleFormat>? formats,
    Set<ListingCondition>? conditions,
    Set<String>? majors,
    ListingSort? sort,
  }) =>
      ListingFilters(
        categories: categories ?? state.categories,
        minPrice: state.minPrice,
        maxPrice: state.maxPrice,
        formats: formats ?? state.formats,
        conditions: conditions ?? state.conditions,
        majors: majors ?? state.majors,
        sort: sort ?? state.sort,
      );

  static Set<T> _toggled<T>(Set<T> set, T value) =>
      set.contains(value) ? (Set<T>.of(set)..remove(value)) : <T>{...set, value};
}

final NotifierProvider<ListingFiltersNotifier, ListingFilters> listingFiltersProvider =
    NotifierProvider<ListingFiltersNotifier, ListingFilters>(ListingFiltersNotifier.new);

/// What the results page shows: search text + filters applied, sorted, and how much of the whole answer that is.
/// Only browsable listings: a deleted one or another college's never appears in results.
///
/// The demo build works it out on the phone, from the catalogue it holds, and its answer is always complete. The
/// server build asks the server's search when there are words or a filter the server can apply (server_search.dart).
final Provider<ListingResults> listingResultsProvider = Provider<ListingResults>((Ref ref) {
  if (usesServer) return ref.watch(serverResultsProvider);
  return ListingResults(
    applyFilters(
      ref.watch(browsableListingsProvider),
      ref.watch(listingFiltersProvider),
      ref.watch(listingSearchQueryProvider),
      now: ref.watch(listingsNowProvider),
      catalog: ref.watch(categoryCatalogProvider),
    ),
  );
});

/// The listings the Home feed shows (the list inside [listingResultsProvider]).
final Provider<List<Listing>> visibleListingsProvider =
    Provider<List<Listing>>((Ref ref) => ref.watch(listingResultsProvider).listings);

/// How many listings a set of filters would show, with the search text as it is now, and whether that is the whole
/// answer. The filters sheet uses it for its "Show 23 listings" button, which says "Show 50+ listings" or just
/// "Show listings" when the app does not have the total.
final Provider<ListingCount> visibleListingCountProvider = Provider<ListingCount>((Ref ref) {
  final ListingResults results = ref.watch(listingResultsProvider);
  return ListingCount(results.listings.length, results.progress);
});

/// The choices for the "major" filter.
final Provider<List<String>> listingMajorsProvider =
    Provider<List<String>>((Ref ref) => distinctMajors(ref.watch(browsableListingsProvider)));

// ─── Viewing history ──────────────────────────────────────────────────────────

/// The ids of listings the student opened, most recent first, each once. Kept in memory only: it starts empty
/// every launch (saving it on the phone is a later choice), and again whenever another student signs in, so Home's
/// "based on history" row is never the last person's history.
class ViewingHistory extends Notifier<List<String>> {
  /// The most ids remembered; older ones drop off the end.
  static const int limit = 20;

  @override
  List<String> build() {
    ref.watch(signedInStudentIdProvider);
    return const <String>[];
  }

  /// Moves [listingId] to the front (adding it if new).
  void record(String listingId) {
    final List<String> next = <String>[listingId, ...state.where((String id) => id != listingId)];
    state = List<String>.unmodifiable(next.take(limit));
  }

  void clear() => state = const <String>[];
}

final NotifierProvider<ViewingHistory, List<String>> viewingHistoryProvider =
    NotifierProvider<ViewingHistory, List<String>>(ViewingHistory.new);

// ─── Saved listings (the Items tab of Bookmarks) ──────────────────────────────

/// Where builds before slice 5 kept ONE list of saved ids for the whole phone, so a second student signing in on the
/// same phone saw the first one's bookmarks. The list now moves to the student's own key (see [takePerPhoneList]).
const String perPhoneSavedListingIdsKey = 'lcm.listings.saved_ids';

/// The storage key the student [accountId]'s saved ids live under. Only this file reads or writes it.
String savedListingIdsKeyFor(String accountId) => '$perPhoneSavedListingIdsKey.$accountId';

/// The ids of listings the signed-in student saved, remembered on the phone across restarts, one list per student
/// (SRS 3.3, "the user's archive collection of bookmarked posts"). Empty while nobody (or an admin) is signed in.
///
/// The server build keeps them on the server instead: they are fetched when the student signs in (getMyBookmarkIds),
/// and a tap shows at once, then goes back with a message if the server refuses it or cannot be reached
/// (server_saved_listings.dart, savedListingTroubleProvider). The server tells the seller itself.
class SavedListingIds extends Notifier<Set<String>> {
  /// The server build's half: the fetch and the sends (core/backend/server_bookmarks.dart).
  final BookmarkSync _sync = BookmarkSync(BookmarkKind.listing);

  /// The students whose stored list was cleared of an earlier run's leftovers since the app opened (see [build]).
  final Set<String> _cleared = <String>{};

  @override
  Set<String> build() {
    if (usesServer) {
      final String? student = ref.watch(signedInStudentIdProvider);
      return _sync.start(ref, student, onIds: (Set<String> ids) => state = ids);
    }
    final SharedPreferences prefs = ref.watch(sharedPreferencesProvider);
    final String? student = ref.watch(signedInStudentIdProvider);
    if (student == null) return const <String>{};
    final String key = savedListingIdsKeyFor(student);
    final List<String> stored = takePerPhoneList(prefs, perPhoneKey: perPhoneSavedListingIdsKey, accountKey: key);
    // A listing posted from this phone lives in memory only, so when the app opens again its bookmark points at
    // nothing, and the next listing posted would be handed the same id ("new-1") and show up already bookmarked.
    // So a bookmark whose listing is not in the catalogue when the app opens is dropped from the phone: a listing
    // that is gone leaves no trace in bookmarks (SRS 3.2).
    // Once for each student: when they sign in again in the same run, what the list has gained since are bookmarks on
    // listings that are still here, those another student posted from this phone among them.
    if (!_cleared.add(student)) return Set<String>.unmodifiable(stored);
    final ListingsRepository catalogue = ref.read(listingsRepositoryProvider);
    final List<String> kept = <String>[for (final String id in stored) if (catalogue.byId(id) != null) id];
    if (kept.length != stored.length) unawaited(prefs.setStringList(key, kept));
    return Set<String>.unmodifiable(kept);
  }

  bool isSaved(String listingId) => state.contains(listingId);

  /// Saves the listing if it is not saved, un-saves it if it is. Saving another student's listing tells them
  /// (SRS 3.3: "The Owner of the post you bookmarked is also simultaneously notified"). Nothing happens while no
  /// student is signed in.
  void toggle(String listingId) {
    final String? student = ref.read(signedInStudentIdProvider);
    if (student == null) return;
    final bool adding = !state.contains(listingId);
    final Set<String> next = adding ? <String>{...state, listingId} : (Set<String>.of(state)..remove(listingId));
    state = Set<String>.unmodifiable(next);
    if (usesServer) {
      _sync.send(
        ref,
        listingId,
        on: adding,
        read: () => state,
        write: (Set<String> ids) => state = ids,
        onTrouble: ref.read(savedListingTroubleProvider.notifier).report,
      );
      return;
    }
    // The in-memory copy updates at once; the file write finishes in the background.
    unawaited(ref.read(sharedPreferencesProvider).setStringList(savedListingIdsKeyFor(student), next.toList()));
    final Account? me = ref.read(currentAccountProvider);
    final Listing? listing = ref.read(listingByIdProvider(listingId));
    if (adding && me != null && listing != null) {
      ref.read(notificationsStoreProvider.notifier).bookmarked(
            ownerId: listing.seller.id,
            actorId: me.id,
            actorName: me.displayName,
            what: 'listing',
            title: displayTitle(listing),
            route: RoutePaths.listing(listing.id),
          );
    }
  }
}

final NotifierProvider<SavedListingIds, Set<String>> savedListingIdsProvider =
    NotifierProvider<SavedListingIds, Set<String>>(SavedListingIds.new);

// ─── The usual pickup spot ────────────────────────────────────────────────────

/// The storage key the usual pickup spot lives under. Only this file reads or writes it.
const String usualPickupSpotKey = 'lcm.listings.pickup_spot';

/// Where the student usually meets buyers, chosen in Settings and remembered on the phone. Null until chosen;
/// the post form then starts every new listing at this spot.
class UsualPickupSpot extends Notifier<String?> {
  @override
  String? build() => ref.watch(sharedPreferencesProvider).getString(usualPickupSpotKey);

  void choose(String spot) {
    unawaited(ref.read(sharedPreferencesProvider).setString(usualPickupSpotKey, spot));
    state = spot;
  }
}

final NotifierProvider<UsualPickupSpot, String?> usualPickupSpotProvider =
    NotifierProvider<UsualPickupSpot, String?>(UsualPickupSpot.new);

// ─── Recent searches ──────────────────────────────────────────────────────────

/// Where builds before slice 5 kept one list of recent searches for the whole phone. It moves to the student signed
/// in, like the bookmarks (see [takePerPhoneList]).
const String perPhoneRecentSearchesKey = 'lcm.listings.recent_searches';

/// The storage key the student [accountId]'s recent searches live under. Only this file reads or writes it.
String recentSearchesKeyFor(String accountId) => '$perPhoneRecentSearchesKey.$accountId';

/// The last few things the signed-in student searched for, most recent first, remembered on the phone, one list per
/// student. Empty while no student is signed in.
class RecentSearches extends Notifier<List<String>> {
  /// How many are kept (spec 4.2: "the last five searches").
  static const int limit = 5;

  @override
  List<String> build() {
    final String? student = ref.watch(signedInStudentIdProvider);
    if (student == null) return const <String>[];
    return List<String>.unmodifiable(
      takePerPhoneList(
        ref.watch(sharedPreferencesProvider),
        perPhoneKey: perPhoneRecentSearchesKey,
        accountKey: recentSearchesKeyFor(student),
      ),
    );
  }

  /// Remembers [query]. Blank text is ignored; a repeat moves to the front (capitals do not count as different).
  void record(String query) {
    final String text = query.trim();
    final String? student = ref.read(signedInStudentIdProvider);
    if (text.isEmpty || student == null) return;
    final List<String> next = <String>[
      text,
      ...state.where((String q) => q.toLowerCase() != text.toLowerCase()),
    ].take(limit).toList();
    state = List<String>.unmodifiable(next);
    unawaited(ref.read(sharedPreferencesProvider).setStringList(recentSearchesKeyFor(student), next));
  }

  void clear() {
    final String? student = ref.read(signedInStudentIdProvider);
    state = const <String>[];
    if (student != null) unawaited(ref.read(sharedPreferencesProvider).remove(recentSearchesKeyFor(student)));
  }
}

final NotifierProvider<RecentSearches, List<String>> recentSearchesProvider =
    NotifierProvider<RecentSearches, List<String>>(RecentSearches.new);

// ─── The signed-in student, and Home's rows ───────────────────────────────────

/// The signed-in student as a seller: their account id, name (or username) and major. Home's row 02 reads the
/// major; "My listings" picks out the listings whose seller id matches.
///
/// Nobody signed in only happens on the login screen, where no listing is shown; the demo student stands in then,
/// so a listings provider never has to ask "is anyone there?". The server build has no demo student, so a blank
/// seller stands in there instead, and the demo student's details stay out of that build.
final Provider<Seller> currentStudentProvider = Provider<Seller>((Ref ref) {
  final Account? account = ref.watch(currentAccountProvider);
  if (account == null) return usesServer ? const Seller(id: '', name: '', major: '', verified: false) : currentStudent;
  return Seller(
    id: account.id,
    name: account.displayName,
    major: account.major,
    classYear: account.classYear,
    // Every account passed the school-email check in the wizard (or is a demo person). Shape only, for now.
    verified: true,
  );
});

/// Home's rows, top to bottom, in the whiteboard's order. Rebuilt when a listing is posted, when the student
/// views something (row 1 follows their history), and when the shared clock ticks (an ended auction drops out). In the
/// server build row 1 is the server's whenever it has answered (server_recommendations.dart).
final Provider<List<HomeRow>> homeRowsProvider = Provider<List<HomeRow>>((Ref ref) {
  final Seller student = ref.watch(currentStudentProvider);
  final List<Listing> all = ref.watch(browsableListingsProvider);
  return buildHomeRows(
    all: all,
    historyIds: ref.watch(viewingHistoryProvider),
    major: student.major,
    ownSellerId: student.id,
    now: ref.watch(listingsNowProvider),
    catalog: ref.watch(categoryCatalogProvider),
    recommended: usesServer
        ? shownRow(ref.watch(serverListingsProvider.select((ServerListingsState s) => s.recommended)), all)
        : null,
  );
});

// ─── Writes (the pretend server) ──────────────────────────────────────────────

/// Every change to a listing goes through here: posting, saving an edit, deleting, bidding. Each one answers with
/// an [Outcome] (SRS 4.4, "Request outcomes"): Succeeded, Invalid (a sentence per field), NotAllowed, or Failed.
///
/// This is the interface the screens know. Each method answers LATER (a `Future`), because a real request travels
/// to a server and back. Two classes fill it in: [DemoListingWrites] below, the pretend server of the demo build,
/// and ServerListingWrites (server_listings.dart), which sends each one to Serverpod. The screens read the same
/// four outcomes from either.
abstract interface class ListingWrites {
  /// Posts [draft] as a new listing by the signed-in student, in their college. Succeeded carries the new id.
  Future<Outcome> post(ListingDraft draft);

  /// Saves [draft] over the listing [id]: the same id, so the change shows everywhere it appears (SRS 3.2, Edit an
  /// Item Listing). Only its owner may.
  Future<Outcome> saveEdit(String id, ListingDraft draft);

  /// Deletes the listing [id] the way SRS 3.2 says: it is not wiped, it turns Unbrowsable, so it leaves Home and
  /// search at once but stays openable from bookmarks for 30 days.
  Future<Outcome> remove(String id);

  /// Places a bid of [amount] on the auction [id]. [seenTopBid] is the top bid the student was looking at when
  /// they chose the amount (SRS 6.2, two people bidding at once).
  Future<Outcome> bid(String id, int amount, {required int seenTopBid});

  /// Demo only: a made-up student's bid (Settings → Demo controls → Rival bidder). Does nothing on a real server.
  void rivalBid(String id);
}

/// The demo build's writes. It plays the part of the server the demo does not have, in the order a server would
/// work:
///   1. the request has to get through: the demo connection (Settings → Demo controls) can stop it;
///   2. the listing has to exist, in the student's own college;
///   3. only its owner may change it (SRS 5.2), and nobody bids on their own;
///   4. what was typed must pass the same rules the form checks (listing_draft.dart);
///   5. only then does the store change.
/// Everything happens at once, in memory; each answer is already there when the method returns (the `async` word
/// only wraps it in the Future the interface asks for).
class DemoListingWrites implements ListingWrites {
  DemoListingWrites(this._ref);

  final Ref _ref;

  DateTime get _now => _ref.read(listingsClockProvider)();

  Failed? get _networkFailure => demoNetworkFailure(_ref.read(demoConnectionProvider));

  Seller get _me => _ref.read(currentStudentProvider);

  PostedListings get _store => _ref.read(postedListingsProvider.notifier);

  /// Who bid and who won (practice_auctions.dart).
  PracticeAuctions get _auctions => _ref.read(practiceAuctionsProvider.notifier);

  /// The listing [id] as the store holds it now, in the student's college, or null.
  Listing? _find(String id) {
    final String tenant = _ref.read(currentTenantIdProvider);
    for (final Listing listing in _ref.read(allListingsProvider)) {
      if (listing.id == id && listing.tenantId == tenant) return listing;
    }
    return null;
  }

  /// [draft] with its majors as the server would save them, or null when one of them is not on the list and not one of
  /// [saved] (MajorCatalog.settled).
  ListingDraft? _withMajorsSettled(ListingDraft draft, {List<String> saved = const <String>[]}) {
    final MajorCatalog catalog = _ref.read(majorCatalogProvider);
    final Set<String> majors = <String>{};
    for (final String name in draft.majors) {
      final String? settled = catalog.settled(name, saved: saved);
      if (settled == null) return null;
      majors.add(settled);
    }
    return draft.copyWith(majors: majors);
  }

  static const Invalid _majorsRefused = Invalid(<String, String>{'majors': pickMajorsFromTheListWords});

  static Invalid _invalid(Map<DraftField, String> problems) =>
      Invalid(<String, String>{for (final MapEntry<DraftField, String> p in problems.entries) p.key.name: p.value});

  @override
  Future<Outcome> post(ListingDraft draft) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final DateTime now = _now;
    final Map<DraftField, String> problems = draft.problems(now: now);
    if (problems.isNotEmpty) return _invalid(problems);
    final ListingDraft? settled = _withMajorsSettled(draft);
    if (settled == null) return _majorsRefused;
    final String id = _store.nextId();
    final Listing posted = settled.toListing(
      id: id,
      seller: _me,
      now: now,
      // No spot picked and none usual in Settings: none at all. (It was the first spot in the list, which told buyers
      // "Lander lobby" though the seller never chose it.)
      pickupFallback: _ref.read(usualPickupSpotProvider) ?? '',
      tenantId: _ref.read(currentTenantIdProvider),
    );
    _store.add(posted);
    // Demo only: a simulated student bookmarks it a few seconds later, so the owner's notification can be seen.
    _ref.read(simulatedInterestProvider).bookmarkSoon(
          ownerId: posted.seller.id,
          tenantId: posted.tenantId,
          postId: id,
          what: 'listing',
          title: displayTitle(posted),
          route: RoutePaths.listing(id),
        );
    // And one bids on an auction, so its seller's side can be seen.
    if (posted.auction != null) _auctions.bidSoon(id);
    return Succeeded(id: id);
  }

  @override
  Future<Outcome> saveEdit(String id, ListingDraft draft) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Listing? before = _find(id);
    if (before == null || !before.isAvailable) {
      return const NotAllowed('This listing is no longer up, so it cannot be changed.');
    }
    if (before.seller.id != _me.id) {
      return const NotAllowed('Only the student who posted this listing can change it.');
    }
    final DateTime now = _now;
    // An ended auction's listing is what its winner bought: nothing about it changes any more.
    final Auction? auction = before.auction;
    if (auction != null && !auction.isLiveAt(now)) return const NotAllowed(auctionEndedNoEditWords);
    final Map<DraftField, String> problems = draft.problems(now: now, editing: before);
    if (problems.isNotEmpty) return _invalid(problems);
    // The form locks these three; a bid can still land while it is open.
    if (auction != null &&
        auction.bidCount > 0 &&
        (draft.price != before.price ||
            draft.increase != auction.minIncrease ||
            draft.endTime(now) != auction.endsAt)) {
      return const NotAllowed(lockedRulesNote);
    }
    final ListingDraft? settled = _withMajorsSettled(draft, saved: before.majors);
    if (settled == null) return _majorsRefused;
    _store.add(
      settled.toListing(
        id: id,
        seller: before.seller,
        now: now,
        pickupFallback: before.pickupSpot,
        tenantId: before.tenantId,
        editing: before,
      ),
    );
    return Succeeded(id: id);
  }

  /// Not wiped: it turns Unbrowsable and is stamped with the time.
  @override
  Future<Outcome> remove(String id) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Listing? listing = _find(id);
    if (listing == null || !listing.isAvailable) return const NotAllowed('This listing was already deleted.');
    if (listing.seller.id != _me.id) {
      return const NotAllowed('Only the student who posted this listing can delete it.');
    }
    final Auction? auction = listing.auction;
    if (auction != null) {
      if (auction.isLiveAt(_now)) {
        if (auction.bidCount > 0) return const NotAllowed(auctionHasBidsWords);
      } else {
        // Its end comes first: who won is written down, and they are told, before the listing leaves the board.
        _auctions.closeDue();
      }
    }
    // Read again: closing it changed it.
    _store.add((_find(id) ?? listing).copyWith(status: ListingStatus.unbrowsable, removedAt: _now));
    return const Succeeded();
  }

  /// If someone else has bid since [seenTopBid], and the amount no longer clears the new lowest bid, the bid is
  /// refused with the new lowest bid. The field name in the Invalid outcome is "amount".
  @override
  Future<Outcome> bid(String id, int amount, {required int seenTopBid}) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Listing? listing = _find(id);
    final Auction? auction = listing?.auction;
    if (listing == null || auction == null || !listing.isAvailable) {
      return const NotAllowed('This listing no longer takes bids.');
    }
    if (!auction.isLiveAt(_now)) return const NotAllowed('Bidding on this auction has closed.');
    if (listing.seller.id == _me.id) return const NotAllowed('You cannot bid on your own listing.');
    if (auction.leading) return const NotAllowed(alreadyLeadingWords);
    final int floor = nextBidFloor(listing);
    if (amount < floor) {
      return Invalid(<String, String>{
        'amount': bidTooLowWords(
          top: auction.currentBid,
          floor: floor,
          topChanged: auction.currentBid > seenTopBid,
        ),
      });
    }
    // The student now has the top bid, as the server's answer would say.
    _auctions.takeBid(listing, bidderId: _me.id, amount: amount);
    return const Succeeded();
  }

  /// A made-up student's bid at the lowest amount the auction [id] takes (Settings → Demo controls → Rival bidder).
  /// It is "someone else's phone", so the demo connection does not stop it. Does nothing on an auction that is
  /// closed, deleted or the student's own. A student who led until then is told they were outbid.
  @override
  void rivalBid(String id) {
    final Listing? listing = _find(id);
    final Auction? auction = listing?.auction;
    if (listing == null || auction == null || !listing.isAvailable || !auction.isLiveAt(_now)) return;
    if (listing.seller.id == _me.id) return;
    _auctions.takeBid(listing, bidderId: _auctions.madeUpBidderOf(listing)?.id, amount: nextBidFloor(listing));
  }
}

/// The one [ListingWrites]: the demo's pretend server, or in the server build the one that calls Serverpod. Screens
/// call `await ref.read(listingWritesProvider).post(draft)` and so on.
final Provider<ListingWrites> listingWritesProvider = Provider<ListingWrites>(
  (Ref ref) => usesServer ? ServerListingWrites(ref) : DemoListingWrites(ref),
);
