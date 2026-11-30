// The services half of the Looking For suggestions (SRS 2.2: "show them the top 5 items/services already in our
// database that they may have missed"). The Bounty Board asks with the words of the request; this file answers with
// the services on the Service Hub that may already do what the student needs.
//
// It answers in PLAIN VALUES (an id, a name, one line of detail, the flyer's address, a score), never a Business, and
// it never imports the Bounty Board: the router hands the board this function (AGENTS.md rule 7). The record type is
// the same one the listings' half returns, so the board reads both without importing either.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/route_paths.dart';
import 'business.dart';
import 'businesses_providers.dart';

/// How much a word counts where it is found: in the name most, then the kind of service, then what they do.
const List<int> _weights = <int>[16, 8, 4];

/// [text] in small letters with every mark turned into a space and a space in front, so a request word is found
/// only where a word STARTS: "ram" finds "ram's horn" but not "Gemara", and "textbook" finds "textbooks".
String _wordsOf(String text) => ' ${text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ')}';

/// [from], scored against the request [words] the same way the listings' half scores: 100 for each word found plus
/// the weight of the best part it was found in. Best first, at most [limit].
List<({String id, String title, String detail, String route, int score})> suggestServices(
  List<Business> from,
  List<String> words, {
  int limit = 5,
}) {
  if (words.isEmpty) return const <({String id, String title, String detail, String route, int score})>[];
  final List<({String id, String title, String detail, String route, int score})> found =
      <({String id, String title, String detail, String route, int score})>[];
  for (final Business b in from) {
    final List<String> parts = <String>[
      _wordsOf(b.name),
      _wordsOf(b.category.label),
      _wordsOf(b.description),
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
    found.add((
      id: b.id,
      title: b.name,
      detail: '${b.category.label} · ${b.priceNote}',
      route: RoutePaths.service(b.id),
      score: score,
    ));
  }
  found.sort((a, b) {
    final int byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : a.title.compareTo(b.title);
  });
  return List<({String id, String title, String detail, String route, int score})>.unmodifiable(found.take(limit));
}

/// The services that may answer a Looking For request with [words]: only ones the student can browse (Available,
/// their own college).
List<({String id, String title, String detail, String route, int score})> serviceSuggestions(
  WidgetRef ref,
  List<String> words,
) =>
    suggestServices(ref.read(browsableBusinessesProvider), words);
