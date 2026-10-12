// Which rows Home shows, in what order, and which listings go in each. Plain functions, no UI.
//
// The order is the whiteboard's, word for word: 1. Recommended based on history, 2. Recommended based on major,
// 3. Bids ending soon, 4. Textbooks, 5. ... (every other category, in the order listing_categories.dart lists them).
//
// THE RECOMMENDATIONS ARE A SIMPLE RULE, NOT MACHINE LEARNING. "Based on history" means: look at what the student
// opened, and show other listings that share a category or a major with those. That is easy to explain and easy
// to test; a smarter rule can replace `recommendFromHistory` later without touching any screen.
import 'package:flutter/foundation.dart';

import 'listing.dart';
import 'listing_categories.dart';
import 'listing_filters.dart';

/// What kind of row this is. The screen picks a card shape from it.
enum HomeRowKind {
  /// Row 1: from what the student viewed (or the newest listings, until they have viewed something).
  history,

  /// Row 2: listings tagged with the student's major.
  major,

  /// Row 3: auctions still taking bids, the one closing soonest first.
  auctions,

  /// Row 4: textbooks.
  textbooks,

  /// Rows 5 and on: one per remaining category.
  category,
}

/// One row of Home: a title, the small line above it, and the listings in it.
@immutable
class HomeRow {
  const HomeRow({
    required this.id,
    required this.kind,
    required this.title,
    required this.kickerWords,
    required this.listings,
  });

  /// A short name used in addresses and picture tags: "history", "major", "auctions", "textbooks", "housing".
  final String id;
  final HomeRowKind kind;

  /// The row's title, in Benny's words from the whiteboard.
  final String title;

  /// The small capitals above the title, WITHOUT the row number ("7 live auctions"). The screen adds "03 · ".
  final String kickerWords;

  final List<Listing> listings;

  @override
  bool operator ==(Object other) =>
      other is HomeRow &&
      other.id == id &&
      other.kind == kind &&
      other.title == title &&
      other.kickerWords == kickerWords &&
      listEquals(other.listings, listings);

  @override
  int get hashCode => Object.hash(id, kind, title, kickerWords, Object.hashAll(listings));
}

/// The most cards a recommendation row holds. Category rows hold everything in the category.
const int recommendationLimit = 8;

/// The longest the kicker's words may be, so that "03 · " plus the words never passes the header's 34
/// characters (spec 4.4: a kicker is written whole, never cut).
const int kickerWordsMaxLength = 29;

/// "1 listing", "4 listings".
String countWords(int count, String one, String many) => '$count ${count == 1 ? one : many}';

/// Other listings that share a category or a major with what the student viewed, best match first.
///
/// How a listing scores: 3 points if it is in the same category as the LAST thing viewed, 2 if it is in the
/// category of anything viewed, 1 for each major it shares with anything viewed. Listings already viewed are
/// left out (the student has seen them), and so are the student's own. Ties go to the newer listing.
List<Listing> recommendFromHistory(
  List<Listing> all,
  List<String> historyIds, {
  required String ownSellerId,
  int limit = recommendationLimit,
}) {
  final Map<String, Listing> byId = <String, Listing>{for (final Listing l in all) l.id: l};
  final List<Listing> viewed = <Listing>[for (final String id in historyIds) ?byId[id]];
  if (viewed.isEmpty) return const <Listing>[];

  final ListingCategory lastCategory = viewed.first.category;
  final Set<ListingCategory> categories = <ListingCategory>{for (final Listing l in viewed) l.category};
  final Set<String> majors = <String>{for (final Listing l in viewed) ...l.majors};
  final Set<String> seen = historyIds.toSet();

  int score(Listing l) =>
      (l.category == lastCategory ? 3 : 0) +
      (categories.contains(l.category) ? 2 : 0) +
      l.majors.where(majors.contains).length;

  final List<Listing> candidates = <Listing>[
    for (final Listing l in all)
      if (!seen.contains(l.id) && l.seller.id != ownSellerId && score(l) > 0) l,
  ];
  candidates.sort((Listing a, Listing b) {
    final int byScore = score(b).compareTo(score(a));
    return byScore != 0 ? byScore : b.postedAt.compareTo(a.postedAt);
  });
  return candidates.take(limit).toList();
}

/// Listings tagged with [major], newest first, without the student's own and without [excludeIds] (what the
/// row above already shows: seeing the same card twice at the top of the page looks like a mistake).
List<Listing> recommendForMajor(
  List<Listing> all,
  String major, {
  required String ownSellerId,
  Set<String> excludeIds = const <String>{},
  int limit = recommendationLimit,
}) {
  final List<Listing> tagged = <Listing>[
    for (final Listing l in all)
      if (l.majors.contains(major) && l.seller.id != ownSellerId && !excludeIds.contains(l.id)) l,
  ];
  return sortListings(tagged, ListingSort.newest, now: DateTime(0)).take(limit).toList();
}

/// The newest listings, without the student's own. Row 1 shows these until there is some history.
List<Listing> newestListings(List<Listing> all, {required String ownSellerId, int limit = recommendationLimit}) =>
    sortListings(
      all.where((Listing l) => l.seller.id != ownSellerId),
      ListingSort.newest,
      now: DateTime(0),
    ).take(limit).toList();

/// Home's rows, top to bottom. A row with nothing in it is left out, so the screen can number what is left
/// 01, 02, 03 with no gaps.
List<HomeRow> buildHomeRows({
  required List<Listing> all,
  required List<String> historyIds,
  required String major,
  required String ownSellerId,
  required DateTime now,
}) {
  final List<Listing> fromHistory = recommendFromHistory(all, historyIds, ownSellerId: ownSellerId);
  // Row 1 shows these until there is some history to go on.
  final List<Listing> firstRow = fromHistory.isNotEmpty ? fromHistory : newestListings(all, ownSellerId: ownSellerId);
  final List<Listing> forMajor = recommendForMajor(
    all,
    major,
    ownSellerId: ownSellerId,
    excludeIds: <String>{for (final Listing l in firstRow) l.id},
  );
  final List<Listing> auctions = liveAuctions(all, now: now);
  List<Listing> inCategory(ListingCategory category) => sortListings(
        all.where((Listing l) => l.category == category),
        ListingSort.newest,
        now: now,
      );
  final List<Listing> textbooks = inCategory(ListingCategory.textbooks);

  final List<HomeRow> rows = <HomeRow>[
    HomeRow(
      id: 'history',
      kind: HomeRowKind.history,
      title: 'Recommended based on history',
      kickerWords: fromHistory.isNotEmpty ? 'From what you viewed' : 'Newest, until you browse',
      listings: firstRow,
    ),
    HomeRow(
      id: 'major',
      kind: HomeRowKind.major,
      title: 'Recommended based on major',
      // A very long major name would overflow the line; the row then says "your major" instead of cutting it.
      kickerWords: major.length <= kickerWordsMaxLength ? major : 'Your major',
      listings: forMajor,
    ),
    HomeRow(
      id: 'auctions',
      kind: HomeRowKind.auctions,
      title: 'Bids ending soon',
      kickerWords: countWords(auctions.length, 'live auction', 'live auctions'),
      listings: auctions,
    ),
    HomeRow(
      id: 'textbooks',
      kind: HomeRowKind.textbooks,
      title: ListingCategory.textbooks.label,
      kickerWords: countWords(textbooks.length, 'book', 'books'),
      listings: textbooks,
    ),
    for (final ListingCategory category in ListingCategory.values)
      if (category != ListingCategory.textbooks)
        HomeRow(
          id: category.name,
          kind: HomeRowKind.category,
          title: category.label,
          kickerWords: countWords(inCategory(category).length, 'listing', 'listings'),
          listings: inCategory(category),
        ),
  ];
  return <HomeRow>[
    for (final HomeRow row in rows)
      if (row.listings.isNotEmpty) row,
  ];
}

/// The small line above a row's title: its place on the page as two digits, a dot, and the row's words.
/// "03 · 7 live auctions". (The header widget turns it into capitals.)
String numberedKicker(int position, String words) => '${position.toString().padLeft(2, '0')} · $words';
