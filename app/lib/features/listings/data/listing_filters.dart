// The rules behind search and the filter sheet: which listings show, and in what order. Plain functions, no UI.
//
// "Pure" functions (the output depends only on the inputs, nothing else is touched) are easy to test: a test
// passes in a list and some filters and checks what comes back.
import 'package:flutter/foundation.dart';

import 'listing.dart';
import 'listing_categories.dart';

/// The orders the list can be sorted in.
enum ListingSort {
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
    this.categories = const <ListingCategory>{},
    this.minPrice,
    this.maxPrice,
    this.conditions = const <ListingCondition>{},
    this.majors = const <String>{},
    this.sort = ListingSort.newest,
  });

  /// No filters at all: everything shows, newest first.
  static const ListingFilters none = ListingFilters();

  final Set<ListingCategory> categories;

  /// Whole dollars, compared with what a buyer pays today (the current bid for an auction).
  final int? minPrice;
  final int? maxPrice;
  final Set<ListingCondition> conditions;
  final Set<String> majors;
  final ListingSort sort;

  /// How many filter controls differ from [none] (for a badge on the filter button).
  int get activeCount =>
      (categories.isEmpty ? 0 : 1) +
      (minPrice == null && maxPrice == null ? 0 : 1) +
      (conditions.isEmpty ? 0 : 1) +
      (majors.isEmpty ? 0 : 1) +
      (sort == ListingSort.newest ? 0 : 1);

  @override
  bool operator ==(Object other) =>
      other is ListingFilters &&
      setEquals(other.categories, categories) &&
      other.minPrice == minPrice &&
      other.maxPrice == maxPrice &&
      setEquals(other.conditions, conditions) &&
      setEquals(other.majors, majors) &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(
        Object.hashAllUnordered(categories),
        minPrice,
        maxPrice,
        Object.hashAllUnordered(conditions),
        Object.hashAllUnordered(majors),
        sort,
      );
}

/// Every major any listing is tagged with, A to Z, each once: the choices the "major" filter offers.
List<String> distinctMajors(Iterable<Listing> listings) {
  final List<String> majors = <String>{for (final Listing l in listings) ...l.majors}.toList();
  majors.sort();
  return majors;
}

/// True if [query] (already lower-cased and trimmed) appears in the listing's title, description, course,
/// category or seller name. An empty query matches everything.
bool matchesQuery(Listing listing, String query) {
  if (query.isEmpty) return true;
  final String haystack = <String>[
    listing.title,
    listing.description,
    listing.course ?? '',
    listing.category.label,
    listing.seller.name,
  ].join(' ').toLowerCase();
  return haystack.contains(query);
}

/// Returns a NEW sorted list (the input is never changed). [now] decides which auctions are still live for
/// "ending soon".
List<Listing> sortListings(Iterable<Listing> listings, ListingSort sort, {required DateTime now}) {
  int newestFirst(Listing a, Listing b) => b.postedAt.compareTo(a.postedAt);
  final List<Listing> copy = listings.toList();
  switch (sort) {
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

/// Search text and filters applied together. Returns a new, sorted list.
List<Listing> applyFilters(
  Iterable<Listing> listings,
  ListingFilters filters,
  String query, {
  required DateTime now,
}) {
  final String q = query.trim().toLowerCase();
  final Iterable<Listing> kept = listings.where((Listing l) {
    if (filters.categories.isNotEmpty && !filters.categories.contains(l.category)) return false;
    if (filters.minPrice != null && l.currentPrice < filters.minPrice!) return false;
    if (filters.maxPrice != null && l.currentPrice > filters.maxPrice!) return false;
    if (filters.conditions.isNotEmpty && !filters.conditions.contains(l.condition)) return false;
    if (filters.majors.isNotEmpty && !l.majors.any(filters.majors.contains)) return false;
    return matchesQuery(l, q);
  });
  return sortListings(kept, filters.sort, now: now);
}

/// Auctions still taking bids at [now], the one closing soonest first.
List<Listing> liveAuctions(Iterable<Listing> listings, {required DateTime now}) {
  final List<Listing> live = listings.where((Listing l) => l.auction?.isLiveAt(now) ?? false).toList();
  live.sort((Listing a, Listing b) => a.auction!.endsAt.compareTo(b.auction!.endsAt));
  return live;
}
