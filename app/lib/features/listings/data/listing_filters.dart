// The rules behind search and the filter sheet: which listings show, and in what order. Plain functions, no UI.
//
// "Pure" functions (the output depends only on the inputs, nothing else is touched) are easy to test: a test
// passes in a list and some filters and checks what comes back.
//
// SRS 3.3 (Search): the results are "ranked by relevancy". SRS 3.3 (Filter): a price range, one or more
// categories, a buying format (priced / auction / free) and a sort order. Nothing here names a category: every
// rule works for whatever list the category catalog holds (category_catalog.dart), which is passed in.
import 'package:flutter/foundation.dart';

import 'category_catalog.dart';
import 'listing.dart';

/// The orders the list can be sorted in.
enum ListingSort {
  /// The most relevant first while words are typed (see [relevance]); newest first while nothing is typed.
  bestMatch('Best match'),
  newest('Newest'),
  priceLowToHigh('Price: low to high'),
  priceHighToLow('Price: high to low'),
  endingSoon('Ending soon');

  const ListingSort(this.label);

  final String label;
}

/// Everything the filter sheet can set. An empty set or a null price means "no restriction".
@immutable
class ListingFilters {
  const ListingFilters({
    this.categories = const <String>{},
    this.minPrice,
    this.maxPrice,
    this.formats = const <SaleFormat>{},
    this.conditions = const <ListingCondition>{},
    this.majors = const <String>{},
    this.sort = ListingSort.bestMatch,
  });

  /// No filters at all: everything shows, best match first (newest first until words are typed).
  static const ListingFilters none = ListingFilters();

  /// The slugs of the top-level categories ticked. A listing passes when it shows under one of them
  /// ([CategoryCatalog.shownUnder]): filed under the category itself or under any of its children.
  final Set<String> categories;

  /// Whole dollars, compared with what a buyer pays today (the current bid for an auction). Both ends count:
  /// a $20 item is inside "$10 to $20".
  final int? minPrice;
  final int? maxPrice;

  /// Priced, Free, Auction: any number of them.
  final Set<SaleFormat> formats;
  final Set<ListingCondition> conditions;
  final Set<String> majors;
  final ListingSort sort;

  bool get hasPriceRange => minPrice != null || maxPrice != null;

  /// How many filter controls differ from [none] (for a badge on the filter button).
  int get activeCount =>
      (categories.isEmpty ? 0 : 1) +
      (hasPriceRange ? 1 : 0) +
      (formats.isEmpty ? 0 : 1) +
      (conditions.isEmpty ? 0 : 1) +
      (majors.isEmpty ? 0 : 1) +
      (sort == ListingSort.bestMatch ? 0 : 1);

  @override
  bool operator ==(Object other) =>
      other is ListingFilters &&
      setEquals(other.categories, categories) &&
      other.minPrice == minPrice &&
      other.maxPrice == maxPrice &&
      setEquals(other.formats, formats) &&
      setEquals(other.conditions, conditions) &&
      setEquals(other.majors, majors) &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(
        Object.hashAllUnordered(categories),
        minPrice,
        maxPrice,
        Object.hashAllUnordered(formats),
        Object.hashAllUnordered(conditions),
        Object.hashAllUnordered(majors),
        sort,
      );
}

/// The words for a price range: "Free", "Under $20" (when the top is one dollar under a round band), "$10 to $50",
/// "$10 and up", "Up to $35". Null when there is no range.
String? priceRangeWords(int? min, int? max) {
  if (min == null && max == null) return null;
  if (max == 0 && (min == null || min == 0)) return 'Free';
  if (min == null || min == 0) return 'Up to \$$max';
  if (max == null) return '\$$min and up';
  return '\$$min to \$$max';
}

/// Every major any listing is tagged with, A to Z, each once: the choices the "major" filter offers.
List<String> distinctMajors(Iterable<Listing> listings) {
  final List<String> majors = <String>{for (final Listing l in listings) ...l.majors}.toList();
  majors.sort();
  return majors;
}

/// The typed search split into lower-case words: "  Desk LAMP " gives ["desk", "lamp"].
List<String> searchWords(String query) =>
    query.trim().toLowerCase().split(RegExp(r'\s+')).where((String w) => w.isNotEmpty).toList();

/// How much a word found in each part of a listing counts, best first (SRS 3.3, "ranked by relevancy"): the title
/// counts most, then the course code, the category, the description, and the seller's name least.
const List<int> _fieldWeights = <int>[16, 8, 4, 2, 1];

/// Each listing's own parts in small letters (all but the category), worked out the first time the listing is
/// searched and remembered after that. An Expando is a side table that hangs a value on an object without changing
/// it; a listing never changes (an edit makes a new one), so what is remembered is always right, and typing a search
/// letter by letter does not lower-case the whole catalogue again on every keystroke. The category's name is NOT
/// remembered: it can be renamed while the app runs, so it is looked up in the catalog each time.
final Expando<List<String>> _loweredFields = Expando<List<String>>('search fields');

List<String> _searchFields(Listing listing, CategoryCatalog catalog) {
  final List<String> own = _loweredFields[listing] ??= <String>[
    listing.title.toLowerCase(),
    (listing.course ?? '').toLowerCase(),
    listing.description.toLowerCase(),
    listing.seller.name.toLowerCase(),
  ];
  return <String>[own[0], own[1], catalog.shownNameOf(listing.categorySlug).toLowerCase(), own[2], own[3]];
}

/// How well [listing] matches the search [words]: 0 means it does not match at all. [catalog] names its category.
///
/// Every word must be found somewhere (in any of the five parts), or the listing does not match. Each word then
/// scores the weight of the BEST part it was found in, so a word in the title beats the same word in the
/// description. Two extras: the whole search found as it was typed in the title (+8), and a title that starts
/// with the first word (+4). Plain arithmetic, so it is easy to explain and to test.
int relevance(Listing listing, List<String> words, {required CategoryCatalog catalog}) {
  if (words.isEmpty) return 1;
  final List<String> fields = _searchFields(listing, catalog);
  int score = 0;
  for (final String word in words) {
    int best = 0;
    // The parts are in weight order, so the first part the word is in is its best.
    for (int i = 0; i < fields.length; i++) {
      if (fields[i].contains(word)) {
        best = _fieldWeights[i];
        break;
      }
    }
    if (best == 0) return 0; // one word found nowhere: not a match
    score += best;
  }
  final String title = fields.first;
  if (words.length > 1 && title.contains(words.join(' '))) score += 8;
  if (title.startsWith(words.first)) score += 4;
  return score;
}

/// True if every word of [query] is found in the listing's title, course, category, description or seller name.
/// Capitals and outer spaces do not matter. An empty query matches everything.
bool matchesQuery(Listing listing, String query, {required CategoryCatalog catalog}) =>
    relevance(listing, searchWords(query), catalog: catalog) > 0;

/// Returns a NEW sorted list (the input is never changed). [now] decides which auctions are still live for
/// "ending soon". [words] are the search words, for "best match"; with none it is newest first. [catalog] names the
/// categories when words are scored here (applyFilters hands in its scores instead).
List<Listing> sortListings(
  Iterable<Listing> listings,
  ListingSort sort, {
  required DateTime now,
  List<String> words = const <String>[],
  Map<String, int>? scores,
  CategoryCatalog catalog = CategoryCatalog.builtIn,
}) {
  int newestFirst(Listing a, Listing b) => b.postedAt.compareTo(a.postedAt);
  final List<Listing> copy = listings.toList();
  switch (sort) {
    case ListingSort.bestMatch:
      if (words.isEmpty) {
        copy.sort(newestFirst);
      } else {
        // Each score worked out once (or handed in by applyFilters), not again at every comparison.
        final Map<String, int> score = scores ?? <String, int>{for (final Listing l in copy) l.id: relevance(l, words, catalog: catalog)};
        copy.sort((Listing a, Listing b) {
          final int byScore = score[b.id]!.compareTo(score[a.id]!);
          return byScore != 0 ? byScore : newestFirst(a, b);
        });
      }
    case ListingSort.newest:
      copy.sort(newestFirst);
    case ListingSort.priceLowToHigh:
      copy.sort((Listing a, Listing b) {
        final int byPrice = a.currentPrice.compareTo(b.currentPrice);
        return byPrice != 0 ? byPrice : newestFirst(a, b);
      });
    case ListingSort.priceHighToLow:
      copy.sort((Listing a, Listing b) {
        final int byPrice = b.currentPrice.compareTo(a.currentPrice);
        return byPrice != 0 ? byPrice : newestFirst(a, b);
      });
    case ListingSort.endingSoon:
      // Live auctions first, the one closing soonest at the top; everything else after, newest first.
      copy.sort((Listing a, Listing b) {
        final bool aLive = a.auction?.isLiveAt(now) ?? false;
        final bool bLive = b.auction?.isLiveAt(now) ?? false;
        if (aLive && bLive) return a.auction!.endsAt.compareTo(b.auction!.endsAt);
        if (aLive) return -1;
        if (bLive) return 1;
        return newestFirst(a, b);
      });
  }
  return copy;
}

/// True if [listing] passes every filter in [filters] (the search words aside). [catalog] says which top-level
/// category the listing shows under.
bool passesFilters(Listing listing, ListingFilters filters, {required CategoryCatalog catalog}) {
  if (filters.categories.isNotEmpty && !filters.categories.contains(catalog.shownUnder(listing.categorySlug))) {
    return false;
  }
  if (filters.minPrice != null && listing.currentPrice < filters.minPrice!) return false;
  if (filters.maxPrice != null && listing.currentPrice > filters.maxPrice!) return false;
  if (filters.formats.isNotEmpty && !filters.formats.contains(listing.format)) return false;
  if (filters.conditions.isNotEmpty && !filters.conditions.contains(listing.condition)) return false;
  if (filters.majors.isNotEmpty && !listing.majors.any(filters.majors.contains)) return false;
  return true;
}

/// Search text and filters applied together. Returns a new, sorted list.
List<Listing> applyFilters(
  Iterable<Listing> listings,
  ListingFilters filters,
  String query, {
  required DateTime now,
  required CategoryCatalog catalog,
}) {
  final List<String> words = searchWords(query);
  // One pass: each listing's score is worked out once, and kept for "best match".
  final Map<String, int> scores = <String, int>{};
  final List<Listing> kept = <Listing>[];
  for (final Listing l in listings) {
    if (!passesFilters(l, filters, catalog: catalog)) continue;
    final int score = relevance(l, words, catalog: catalog);
    if (score == 0) continue;
    scores[l.id] = score;
    kept.add(l);
  }
  return sortListings(kept, filters.sort, now: now, words: words, scores: scores);
}

/// How much of the whole answer a list of results is. The demo build's answer is always [complete]: everything it
/// can search is on the phone. The server build has the other four, because its search is answered by the server a
/// page at a time (server_search.dart), and a request can still be on its way or fail.
enum ResultsProgress {
  /// Everything that matches is in the list.
  complete,

  /// The list is right as far as it goes, and the server has another page: "Show more" fetches it.
  moreToLoad,

  /// The list is right as far as it goes, and more match than LCM loads (search stops at 200 results, and Home
  /// holds the newest 200 listings).
  beyondLimit,

  /// The server is being asked. Until it answers, the list is what the app can tell from the listings it holds.
  searching,

  /// The server did not answer. The list is what the app can tell from the listings it holds.
  unanswered;

  /// True while the list may still gain listings without the student changing anything but a tap on "Show more" or
  /// "Try again", so a page showing none of them must not say "Nothing matches".
  bool get mayFill => this == searching || this == unanswered || this == moreToLoad;
}

/// What the results page shows: the listings, in order, and how much of the whole answer they are.
@immutable
class ListingResults {
  const ListingResults(this.listings, {this.progress = ResultsProgress.complete});

  final List<Listing> listings;
  final ResultsProgress progress;

  @override
  bool operator ==(Object other) =>
      other is ListingResults && listEquals(other.listings, listings) && other.progress == progress;

  @override
  int get hashCode => Object.hash(Object.hashAll(listings), progress);
}

/// How many listings the search and filters show, and whether that is the whole answer. The filters sheet's button
/// is worded from it, so the button never states a total the app does not have.
@immutable
class ListingCount {
  const ListingCount(this.shown, [this.progress = ResultsProgress.complete]);

  final int shown;
  final ResultsProgress progress;

  /// True when the app knows that nothing matches, and that nothing more can be loaded.
  bool get isNone => shown == 0 && !progress.mayFill;

  @override
  bool operator ==(Object other) => other is ListingCount && other.shown == shown && other.progress == progress;

  @override
  int get hashCode => Object.hash(shown, progress);
}

/// Auctions still taking bids at [now], the one closing soonest first.
List<Listing> liveAuctions(Iterable<Listing> listings, {required DateTime now}) {
  final List<Listing> live = listings.where((Listing l) => l.auction?.isLiveAt(now) ?? false).toList();
  live.sort((Listing a, Listing b) => a.auction!.endsAt.compareTo(b.auction!.endsAt));
  return live;
}
