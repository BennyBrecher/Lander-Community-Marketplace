// The items half of the Looking For suggestions (SRS 2.2: "before allowing them to confirm their LFL draft ... show
// them the top 5 items/services already in our database that they may have missed"). The Bounty Board asks with the
// words of the request; this file answers with the listings that may already be what the student wants.
//
// It answers in PLAIN VALUES (an id, a title, one line of detail, the page address, a score), never a Listing, and it
// never imports the Bounty Board: the router hands the board this function (AGENTS.md rule 7; the same way Home is
// handed the services' search). A Dart "record" like `({String id, ...})` is a small bundle of named values; two
// records with the same names and types are the same type, so the board can read this one without importing it.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/route_paths.dart';
import 'category_catalog.dart';
import 'category_providers.dart';
import 'listing.dart';
import 'listing_words.dart';
import 'listings_providers.dart';

/// How much a word counts where it is found: in the title most, then the course, the category, the description.
/// (The seller's name is left out: a request for "Moshe's lamp" is not a thing to suggest.)
const List<int> _weights = <int>[16, 8, 4, 2];

/// [text] in small letters with every mark turned into a space and a space in front, so a request word is found
/// only where a word STARTS: "ram" finds "ram's horn" but not "Gemara", and "textbook" finds "textbooks".
String _wordsOf(String text) => ' ${text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ')}';

/// [from], scored against the request [words]: a listing matches when at least one word is found in it, at the start
/// of one of its words. Each word found counts 100 (so a listing holding more of the words always comes first) plus
/// the weight of the best part it was found in. Best first, at most [limit]. [catalog] names each listing's top-level
/// category.
List<({String id, String title, String detail, String route, int score})> suggestListings(
  List<Listing> from,
  List<String> words, {
  required CategoryCatalog catalog,
  int limit = 5,
}) {
  if (words.isEmpty) return const <({String id, String title, String detail, String route, int score})>[];
  final List<({String id, String title, String detail, String route, int score})> found =
      <({String id, String title, String detail, String route, int score})>[];
  for (final Listing l in from) {
    final String category = catalog.shownNameOf(l.categorySlug);
    final List<String> parts = <String>[
      _wordsOf(l.title),
      _wordsOf(l.course ?? ''),
      _wordsOf(category),
      _wordsOf(l.description),
    ];
    int score = 0;
    for (final String word in words) {
      for (int i = 0; i < parts.length; i++) {
        if (parts[i].contains(' $word')) {
          score += 100 + _weights[i];
          break;
        }
      }
    }
    if (score == 0) continue;
    final String price = switch (l.format) {
      SaleFormat.free => 'Free',
      SaleFormat.auction => 'Auction · current bid \$${l.currentPrice}',
      SaleFormat.priced => '\$${l.price}',
    };
    found.add((
      id: l.id,
      title: displayTitle(l),
      detail: '$category · $price',
      route: RoutePaths.listing(l.id),
      score: score,
    ));
  }
  found.sort((a, b) {
    final int byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : a.title.compareTo(b.title);
  });
  return List<({String id, String title, String detail, String route, int score})>.unmodifiable(found.take(limit));
}

/// The listings that may answer a Looking For request with [words]: only ones the student can browse (available,
/// their own college).
List<({String id, String title, String detail, String route, int score})> listingSuggestions(
  WidgetRef ref,
  List<String> words,
) =>
    suggestListings(ref.read(browsableListingsProvider), words, catalog: ref.read(categoryCatalogProvider));
