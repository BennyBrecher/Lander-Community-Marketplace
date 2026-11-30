// The Looking For suggestions (SRS 2.2: "before allowing them to confirm their LFL draft to post after pressing the
// confirm checkmark we can show them the top 5 items/services already in our database that they may have missed that
// may actually resolve their unfulfilled LFL need, as to reduce redundant posts"; plan row 7).
//
// The Bounty Board knows neither listings nor services (AGENTS.md rule 7). The router hands the post form two
// FINDERS, one built in each world (listings/data/listing_suggestions.dart, businesses/data/service_suggestions.dart);
// each takes the words of the request and answers with plain values. This file picks the words and puts the two
// answers together: never more than five.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bounty.dart';

/// One thing already on LCM that may answer the request: its id, its title, one line of detail ("Appliances · $40"),
/// the page that opens it, and how well it matched (higher is better).
typedef MatchSuggestion = ({String id, String title, String detail, String route, int score});

/// A finder: the words of a request in, the matching items (or services) out, best first.
typedef SuggestionFinder = List<MatchSuggestion> Function(WidgetRef ref, List<String> words);

/// The most suggestions shown (SRS 2.2: "the top 5").
const int maxSuggestions = 5;

/// Little words that say nothing about what is wanted, left out of the search.
const Set<String> _stopWords = <String>{
  'the', 'and', 'for', 'with', 'any', 'anyone', 'someone', 'somebody', 'need', 'needs', 'looking', 'want', //
  'wanted', 'who', 'can', 'could', 'please', 'help', 'your', 'this', 'that', 'from', 'into', 'about', 'some', //
  'just', 'get', 'buy', 'used', 'new', 'good', 'one', 'two', 'have', 'has', 'are', 'will', 'would', 'like', //
  'before', 'after', 'week', 'mine', 'our', 'out', 'off', 'not', 'all', 'but',
};

/// The words of [text] worth searching for: small letters, three letters or more, little words dropped, each once,
/// and a plain plural made singular ("textbooks" finds "textbook").
List<String> suggestionWords(String text) {
  final List<String> words = <String>[];
  for (final String raw in text.toLowerCase().split(RegExp(r'[^a-z0-9]+'))) {
    if (raw.length < 3 || _stopWords.contains(raw)) continue;
    // A plain plural ("textbooks") loses its s; "glass", "calculus" and "analysis" are not plurals and keep theirs.
    final bool plural = raw.length > 4 && raw.endsWith('s') && !raw.endsWith('ss') && !raw.endsWith('us') &&
        !raw.endsWith('is');
    final String word = plural ? raw.substring(0, raw.length - 1) : raw;
    if (!words.contains(word)) words.add(word);
  }
  return words;
}

/// One suggestion and whether it is an item or a service.
typedef KindedSuggestion = ({BountyKind kind, MatchSuggestion match});

/// The suggestions to show for a request about [kind]: at most [maxSuggestions], best first within each kind, the two
/// kinds TAKING TURNS, starting with the kind the student asked for. So a service that already does the job is never
/// hidden behind five similar items (or the other way round), and with only one kind matching, that kind fills the
/// list. Each finder's answer is already best first.
List<KindedSuggestion> topSuggestions({
  required List<MatchSuggestion> items,
  required List<MatchSuggestion> services,
  required BountyKind? kind,
}) {
  final List<KindedSuggestion> first = <KindedSuggestion>[
    if (kind == BountyKind.service)
      for (final MatchSuggestion m in services) (kind: BountyKind.service, match: m)
    else
      for (final MatchSuggestion m in items) (kind: BountyKind.item, match: m),
  ];
  final List<KindedSuggestion> second = <KindedSuggestion>[
    if (kind == BountyKind.service)
      for (final MatchSuggestion m in items) (kind: BountyKind.item, match: m)
    else
      for (final MatchSuggestion m in services) (kind: BountyKind.service, match: m),
  ];
  final List<KindedSuggestion> taken = <KindedSuggestion>[];
  for (int i = 0; taken.length < maxSuggestions && (i < first.length || i < second.length); i++) {
    if (i < first.length) taken.add(first[i]);
    if (i < second.length && taken.length < maxSuggestions) taken.add(second[i]);
  }
  return List<KindedSuggestion>.unmodifiable(taken);
}
