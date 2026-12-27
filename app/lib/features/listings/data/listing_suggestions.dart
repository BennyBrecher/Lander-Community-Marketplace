// The items half of the Looking For suggestions (SRS 2.2: "before allowing them to confirm their LFL draft ... show
// them the top 5 items/services already in our database that they may have missed"). The Bounty Board asks how well
// each listing's title answers the request; this file answers with the listings that may already be what the student
// wants.
//
// It answers in PLAIN VALUES (an id, a title, one line of detail, the page address, a score, who is selling it), never
// a Listing, and it never imports the Bounty Board: the router hands the board this function (AGENTS.md rule 7; the
// same way Home is handed the services' search). A Dart "record" like `({String id, ...})` is a small bundle of named
// values; two records with the same names and types are the same type, so the board can read this one without
// importing it.
//
// THE RULE IS THE BOARD'S. This file is handed a function, `score`, that says how well a title answers the request
// (0: it does not), and keeps every listing it does not say 0 about. It never sees the request's words. The rule
// behind the function is strict (features/bounties/data/match_words.dart): the listing's TITLE must hold most of the
// request title's meaningful words, so a bike is not suggested for "bike lock". The earlier rule here suggested
// anything that shared ONE word with the request, wherever it was found (the course, the category, the description),
// which is the defect the strict rule replaced.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/route_paths.dart';
import 'category_catalog.dart';
import 'category_providers.dart';
import 'listing.dart';
import 'listing_words.dart';
import 'listings_providers.dart';

/// One suggested listing, in plain values: the board's own record type, spelled out here because this file may not
/// import the board.
typedef SuggestedListing = ({
  String id,
  String title,
  String detail,
  String route,
  int score,
  String ownerId,
  String ownerName,
});

/// Those of [from] whose title [score] says may answer the request (above 0): the highest score first, then the
/// title in character order, then the id; at most [limit]. A listing by [notBy] (the student asking) is left out:
/// nobody is shown their own listing as the answer. [catalog] names each listing's top-level category.
List<SuggestedListing> suggestListings(
  List<Listing> from,
  int Function(String title) score, {
  required CategoryCatalog catalog,
  String? notBy,
  int limit = 5,
}) {
  final List<SuggestedListing> found = <SuggestedListing>[];
  for (final Listing l in from) {
    if (l.seller.id == notBy) continue;
    // The whole title, course code and all: it is what the seller wrote.
    final int matched = score(l.title);
    if (matched <= 0) continue;
    found.add(_row(l, matched, catalog));
  }
  found.sort((SuggestedListing a, SuggestedListing b) {
    final int byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    final int byTitle = a.title.compareTo(b.title);
    return byTitle != 0 ? byTitle : a.id.compareTo(b.id);
  });
  return List<SuggestedListing>.unmodifiable(found.take(limit));
}

/// The listings that may answer a Looking For request, by [score]: only ones the student can browse (available, their
/// own college), and never one of their own; given [among], only those ids.
List<SuggestedListing> listingSuggestions(WidgetRef ref, int Function(String title) score, {Set<String>? among}) =>
    suggestListings(
      <Listing>[
        for (final Listing l in ref.read(browsableListingsProvider))
          if (among == null || among.contains(l.id)) l,
      ],
      score,
      catalog: ref.read(categoryCatalogProvider),
      notBy: ref.read(currentStudentProvider).id,
    );

/// [l] as one row of the suggestions.
SuggestedListing _row(Listing l, int score, CategoryCatalog catalog) {
  final String category = catalog.shownNameOf(l.categorySlug);
  final String price = switch (l.format) {
    SaleFormat.free => 'Free',
    SaleFormat.auction => 'Auction · current bid \$${l.currentPrice}',
    SaleFormat.priced => '\$${l.price}',
  };
  return (
    id: l.id,
    title: displayTitle(l),
    detail: '$category · $price',
    route: RoutePaths.listing(l.id),
    score: score,
    ownerId: l.seller.id,
    ownerName: l.seller.name,
  );
}

/// The PRACTICE copy's same listings for the board's meaning engine (features/bounties/data/practice_meaning.dart,
/// `MatchCandidate`): each one's row, its top-level category, the parts of the text the model reads, and its title. Which of them answer is the
/// board's to say, so none is left out here and none has a score yet.
List<({SuggestedListing suggestion, String? category, List<String> textParts, String wordsTitle})> listingCandidates(WidgetRef ref) {
  final CategoryCatalog catalog = ref.read(categoryCatalogProvider);
  final String me = ref.read(currentStudentProvider).id;
  return <({SuggestedListing suggestion, String? category, List<String> textParts, String wordsTitle})>[
    for (final Listing l in ref.read(browsableListingsProvider))
      if (l.seller.id != me)
        (
          suggestion: _row(l, 0, catalog),
          category: topCategoryOf(l, catalog),
          textParts: listingTextParts(l),
          wordsTitle: l.title,
        ),
  ];
}

/// The parts of [l]'s text the model reads.
List<String> listingTextParts(Listing l) => <String>[l.title, l.description];

/// The short name of the top-level category [l] is filed under, or null when [catalog] does not know it.
String? topCategoryOf(Listing l, CategoryCatalog catalog) {
  final CatalogCategory? c = catalog.bySlug(l.categorySlug);
  return c == null ? null : c.parentSlug ?? c.slug;
}
