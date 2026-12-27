// The Looking For suggestions (SRS 2.2: "before allowing them to confirm their LFL draft to post after pressing the
// confirm checkmark we can show them the top 5 items/services already in our database that they may have missed that
// may actually resolve their unfulfilled LFL need, as to reduce redundant posts"; plan row 7).
//
// The Bounty Board knows neither listings nor services (AGENTS.md rule 7). The router hands the post form two
// FINDERS, one built in each world (listings/data/listing_suggestions.dart, businesses/data/service_suggestions.dart).
// Each is handed a function that says how well one of its titles answers the request, and answers with plain values.
// The rule behind that function is the Bounty Board's own (match_words.dart): a thing is suggested only when its
// title holds most of the request TITLE's meaningful words. One shared word is not enough, and words of the details
// never make a match by themselves. This file puts the two answers together: never more than five.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bounty.dart';
import 'match_words.dart';

/// One thing already on LCM that may answer the request: its id, its title, one line of detail ("Appliances · $40"),
/// the page that opens it, how well it matched (higher is better), and who posted it (a listing's seller, a
/// service's owner), by account id and the name others see, so the student can message them from the suggestions.
/// [ownerName] is empty when the app was not told it (the server's listing answers name no seller).
typedef MatchSuggestion = ({
  String id,
  String title,
  String detail,
  String route,
  int score,
  String ownerId,
  String ownerName,
});

/// How well a thing with this title answers the request: 0 when it does not, otherwise 60 to 100 (match_words.dart,
/// [wordRuleScore]). A finder asks it about each of its titles and keeps the ones above 0.
typedef TitleScore = int Function(String title);

/// A finder: the request's [TitleScore] in, the matching items (or services) out, best first.
typedef SuggestionFinder = List<MatchSuggestion> Function(WidgetRef ref, TitleScore score, {Set<String>? among});

/// The most suggestions shown (SRS 2.2: "the top 5").
const int maxSuggestions = 5;

/// The [TitleScore] of a request titled [requestTitle]: what the post form hands each finder.
TitleScore titleScoreFor(String requestTitle) => (String title) => wordRuleScore(requestTitle, title);

/// One suggestion and whether it is an item or a service.
typedef KindedSuggestion = ({BountyKind kind, MatchSuggestion match});

/// The PRACTICE copy's suggestions for a request about [kind]: at most [maxSuggestions], BEST FIRST whatever their
/// kind, the way the server lists its answers. Among equal matches the two kinds TAKE TURNS, starting with the kind
/// the student asked for, so a service that already does the job is never hidden behind five equally good items (or
/// the other way round); with only one kind matching, that kind fills the list. Each finder's answer is already best
/// first.
///
/// (Until 2026-12-17 the two kinds took turns down the whole list, which could put a weak match of one kind above a
/// strong match of the other. The server build never comes here: it shows the server's own order as it arrives.)
List<KindedSuggestion> topSuggestions({
  required List<MatchSuggestion> items,
  required List<MatchSuggestion> services,
  required BountyKind? kind,
}) {
  final bool servicesFirst = kind == BountyKind.service;
  final List<KindedSuggestion> first = <KindedSuggestion>[
    if (servicesFirst)
      for (final MatchSuggestion m in services) (kind: BountyKind.service, match: m)
    else
      for (final MatchSuggestion m in items) (kind: BountyKind.item, match: m),
  ];
  final List<KindedSuggestion> second = <KindedSuggestion>[
    if (servicesFirst)
      for (final MatchSuggestion m in items) (kind: BountyKind.item, match: m)
    else
      for (final MatchSuggestion m in services) (kind: BountyKind.service, match: m),
  ];
  // Every score that occurs, the highest first; within one score, the two kinds in turn.
  final List<int> scores = <int>{
    for (final KindedSuggestion s in first) s.match.score,
    for (final KindedSuggestion s in second) s.match.score,
  }.toList()
    ..sort((int a, int b) => b.compareTo(a));
  final List<KindedSuggestion> taken = <KindedSuggestion>[];
  for (final int score in scores) {
    final List<KindedSuggestion> a = <KindedSuggestion>[
      for (final KindedSuggestion s in first)
        if (s.match.score == score) s,
    ];
    final List<KindedSuggestion> b = <KindedSuggestion>[
      for (final KindedSuggestion s in second)
        if (s.match.score == score) s,
    ];
    for (int i = 0; i < a.length || i < b.length; i++) {
      if (i < a.length) taken.add(a[i]);
      if (i < b.length) taken.add(b[i]);
    }
  }
  return List<KindedSuggestion>.unmodifiable(taken.take(maxSuggestions));
}
