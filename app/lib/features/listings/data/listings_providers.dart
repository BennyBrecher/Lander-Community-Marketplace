// The Riverpod providers for listings: the list, search + filters, auctions, viewing history, and saved ids.
//
// A "provider" is a named, shared value that screens can watch. When it changes, only the screens watching it
// redraw. A "Notifier" is a provider plus the methods allowed to change it (screens call those methods through
// `ref.read(someProvider.notifier)`).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences.dart';
import 'demo_listings.dart';
import 'home_feed.dart';
import 'listing.dart';
import 'listing_categories.dart';
import 'listing_filters.dart';
import 'listings_repository.dart';

// ─── Time ─────────────────────────────────────────────────────────────────────

/// The moment the app started. Read once, so the demo listings' "posted 3 hours ago" and "auction ends in 2 hours"
/// are measured from the same instant. Tests replace it with a fixed time.
final Provider<DateTime> listingsLaunchTimeProvider = Provider<DateTime>((Ref ref) => DateTime.now());

/// "What time is it now?" as a function, so tests can freeze the clock. Used to tell live auctions from ended ones.
final Provider<DateTime Function()> listingsClockProvider =
    Provider<DateTime Function()>((Ref ref) => DateTime.now);

/// "Now", kept fresh by ONE shared timer. Every countdown on every card watches this, so there is a single
/// timer in the whole app and not one per card.
///
/// It ticks once a minute, on the minute. Only while some auction is inside its last minute does it tick once
/// a second, because that is the only time a countdown shows seconds.
class ListingsNow extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    final DateTime Function() clock = ref.watch(listingsClockProvider);
    ref.onDispose(() => _timer?.cancel());
    final DateTime now = clock();
    _scheduleNext(now, clock);
    return now;
  }

  void _scheduleNext(DateTime now, DateTime Function() clock) {
    _timer?.cancel();
    _timer = Timer(delayUntilNextTick(now, _soonestEnd(now)), () {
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

  /// How long to wait before the next tick: to the start of the next minute, or one second while an auction is
  /// inside its last minute. A plain function so a test can check it without waiting.
  static Duration delayUntilNextTick(DateTime now, DateTime? soonestEnd) {
    if (soonestEnd != null && soonestEnd.difference(now) <= const Duration(minutes: 1)) {
      return const Duration(seconds: 1);
    }
    final int intoMinute = now.second * 1000 + now.millisecond;
    return Duration(milliseconds: 60000 - intoMinute);
  }
}

final NotifierProvider<ListingsNow, DateTime> listingsNowProvider =
    NotifierProvider<ListingsNow, DateTime>(ListingsNow.new);

// ─── The list ─────────────────────────────────────────────────────────────────

/// Where listings come from. Today the demo data; later the AWS-backed repository replaces this one line.
final Provider<ListingsRepository> listingsRepositoryProvider = Provider<ListingsRepository>(
  (Ref ref) => DemoListingsRepository(launchedAt: ref.watch(listingsLaunchTimeProvider)),
);

/// Listings the student posted from this phone since the app started, newest first.
///
/// IN MEMORY ONLY. There is no backend yet, so a posted listing lives here until the app is closed. When the
/// AWS repository arrives, `add` becomes a call to it and this list goes away.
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

  /// An id no listing uses yet: "new-1", "new-2", ...
  String nextId() => 'new-${state.length + 1}';
}

final NotifierProvider<PostedListings, List<Listing>> postedListingsProvider =
    NotifierProvider<PostedListings, List<Listing>>(PostedListings.new);

/// Every listing, unfiltered: the ones posted from this phone first, then the repository's.
///
/// An EDITED listing is saved through [PostedListings] under its original id, so a posted copy wins over the
/// repository's copy of the same id: the repository's is left out.
final Provider<List<Listing>> allListingsProvider = Provider<List<Listing>>((Ref ref) {
  final List<Listing> posted = ref.watch(postedListingsProvider);
  final Set<String> postedIds = <String>{for (final Listing l in posted) l.id};
  return List<Listing>.unmodifiable(<Listing>[
    ...posted,
    ...ref.watch(listingsRepositoryProvider).all().where((Listing l) => !postedIds.contains(l.id)),
  ]);
});

/// One listing by id (null if it does not exist). A "family" is a provider that takes an argument.
/// Use it as `ref.watch(listingByIdProvider('t1'))`.
final listingByIdProvider = Provider.family<Listing?, String>((Ref ref, String id) {
  for (final Listing listing in ref.watch(allListingsProvider)) {
    if (listing.id == id) return listing;
  }
  return null;
});

// ─── Search + filters ─────────────────────────────────────────────────────────

/// The text in the search box.
class ListingSearchQuery extends Notifier<String> {
  @override
  String build() => '';

  void set(String query) => state = query;

  void clear() => state = '';
}

final NotifierProvider<ListingSearchQuery, String> listingSearchQueryProvider =
    NotifierProvider<ListingSearchQuery, String>(ListingSearchQuery.new);

/// What the filter sheet has set. Every method builds a NEW ListingFilters rather than changing the old one, so
/// Riverpod can compare old and new with `==` and tell the screens.
class ListingFiltersNotifier extends Notifier<ListingFilters> {
  @override
  ListingFilters build() => ListingFilters.none;

  /// Adds the category if it is not selected, removes it if it is.
  void toggleCategory(ListingCategory category) => state = _copy(categories: _toggled(state.categories, category));

  /// Null on either side means "no limit on that side".
  void setPriceRange({int? min, int? max}) => state = ListingFilters(
        categories: state.categories,
        minPrice: min,
        maxPrice: max,
        conditions: state.conditions,
        majors: state.majors,
        sort: state.sort,
      );

  void toggleCondition(ListingCondition condition) =>
      state = _copy(conditions: _toggled(state.conditions, condition));

  void toggleMajor(String major) => state = _copy(majors: _toggled(state.majors, major));

  void setSort(ListingSort sort) => state = _copy(sort: sort);

  void reset() => state = ListingFilters.none;

  /// A new ListingFilters with the given fields replaced and the price range kept as it is.
  ListingFilters _copy({
    Set<ListingCategory>? categories,
    Set<ListingCondition>? conditions,
    Set<String>? majors,
    ListingSort? sort,
  }) =>
      ListingFilters(
        categories: categories ?? state.categories,
        minPrice: state.minPrice,
        maxPrice: state.maxPrice,
        conditions: conditions ?? state.conditions,
        majors: majors ?? state.majors,
        sort: sort ?? state.sort,
      );

  static Set<T> _toggled<T>(Set<T> set, T value) =>
      set.contains(value) ? (Set<T>.of(set)..remove(value)) : <T>{...set, value};
}

final NotifierProvider<ListingFiltersNotifier, ListingFilters> listingFiltersProvider =
    NotifierProvider<ListingFiltersNotifier, ListingFilters>(ListingFiltersNotifier.new);

/// The listings the Home feed shows: search text + filters applied, sorted.
final Provider<List<Listing>> visibleListingsProvider = Provider<List<Listing>>(
  (Ref ref) => applyFilters(
    ref.watch(allListingsProvider),
    ref.watch(listingFiltersProvider),
    ref.watch(listingSearchQueryProvider),
    now: ref.watch(listingsNowProvider),
  ),
);

/// How many listings a set of filters would show, with the search text as it is now. The filters sheet uses it
/// for its "Show 23 listings" button.
final Provider<int> visibleListingCountProvider =
    Provider<int>((Ref ref) => ref.watch(visibleListingsProvider).length);

/// The choices for the "major" filter.
final Provider<List<String>> listingMajorsProvider =
    Provider<List<String>>((Ref ref) => distinctMajors(ref.watch(allListingsProvider)));

// ─── Viewing history ──────────────────────────────────────────────────────────

/// The ids of listings the student opened, most recent first, each once. Kept in memory only: it starts empty
/// every launch (saving it on the phone is a later choice).
class ViewingHistory extends Notifier<List<String>> {
  /// The most ids remembered; older ones drop off the end.
  static const int limit = 20;

  @override
  List<String> build() => const <String>[];

  /// Moves [listingId] to the front (adding it if new).
  void record(String listingId) {
    final List<String> next = <String>[listingId, ...state.where((String id) => id != listingId)];
    state = List<String>.unmodifiable(next.take(limit));
  }

  void clear() => state = const <String>[];
}

final NotifierProvider<ViewingHistory, List<String>> viewingHistoryProvider =
    NotifierProvider<ViewingHistory, List<String>>(ViewingHistory.new);

// ─── Saved listings (the Saved tab) ───────────────────────────────────────────

/// The storage key the saved ids live under. Only this file reads or writes it.
const String savedListingIdsKey = 'lcm.listings.saved_ids';

/// The ids of listings the student saved, remembered on the phone across restarts.
class SavedListingIds extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final List<String> stored =
        ref.watch(sharedPreferencesProvider).getStringList(savedListingIdsKey) ?? const <String>[];
    return Set<String>.unmodifiable(stored);
  }

  bool isSaved(String listingId) => state.contains(listingId);

  /// Saves the listing if it is not saved, un-saves it if it is.
  void toggle(String listingId) {
    final Set<String> next = state.contains(listingId)
        ? (Set<String>.of(state)..remove(listingId))
        : <String>{...state, listingId};
    state = Set<String>.unmodifiable(next);
    // The in-memory copy updates at once; the file write finishes in the background.
    unawaited(ref.read(sharedPreferencesProvider).setStringList(savedListingIdsKey, next.toList()));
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

/// The storage key the recent searches live under. Only this file reads or writes it.
const String recentSearchesKey = 'lcm.listings.recent_searches';

/// The last few things the student searched for, most recent first, remembered on the phone.
class RecentSearches extends Notifier<List<String>> {
  /// How many are kept (spec 4.2: "the last five searches").
  static const int limit = 5;

  @override
  List<String> build() => List<String>.unmodifiable(
        ref.watch(sharedPreferencesProvider).getStringList(recentSearchesKey) ?? const <String>[],
      );

  /// Remembers [query]. Blank text is ignored; a repeat moves to the front (capitals do not count as different).
  void record(String query) {
    final String text = query.trim();
    if (text.isEmpty) return;
    final List<String> next = <String>[
      text,
      ...state.where((String q) => q.toLowerCase() != text.toLowerCase()),
    ].take(limit).toList();
    state = List<String>.unmodifiable(next);
    unawaited(ref.read(sharedPreferencesProvider).setStringList(recentSearchesKey, next));
  }

  void clear() {
    state = const <String>[];
    unawaited(ref.read(sharedPreferencesProvider).remove(recentSearchesKey));
  }
}

final NotifierProvider<RecentSearches, List<String>> recentSearchesProvider =
    NotifierProvider<RecentSearches, List<String>>(RecentSearches.new);

// ─── The signed-in student, and Home's rows ───────────────────────────────────

/// The signed-in student's profile: their name, major and class year. Today it is the invented demo student;
/// real accounts arrive with the AWS backend and replace this one line.
final Provider<Seller> currentStudentProvider = Provider<Seller>((Ref ref) => currentStudent);

/// Home's rows, top to bottom, in the whiteboard's order. Rebuilt when a listing is posted, when the student
/// views something (row 1 follows their history), and when the shared clock ticks (an ended auction drops out).
final Provider<List<HomeRow>> homeRowsProvider = Provider<List<HomeRow>>((Ref ref) {
  final Seller student = ref.watch(currentStudentProvider);
  return buildHomeRows(
    all: ref.watch(allListingsProvider),
    historyIds: ref.watch(viewingHistoryProvider),
    major: student.major,
    ownSellerId: student.id,
    now: ref.watch(listingsNowProvider),
  );
});
