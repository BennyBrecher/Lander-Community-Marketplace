// The PRACTICE copy's MEANING ENGINE: matching a Looking For request with what is on LCM by what the words mean, so a
// "compact refrigerator" finds a small dorm fridge. A copy, rule for rule, of the server's: keep them the same.
//   - "Is it already on LCM?": lcm_server/lib/src/businesses/looking_for_answers.dart (find, _scoreSql, _bestFirst);
//   - the other direction, a new thing against the open requests: lcm_server/lib/src/matching/request_matcher.dart and
//     match_alerts.dart;
//   - the floor: matching/yardstick.dart; the numbers: settings/settings_registry.dart (its defaults).
// The vectors are the real model's (practice_embedder.dart). Nothing here is made up: no list of pairs, no canned
// answer. When there are no vectors to be had every question answers null, and the caller uses the strict word rule
// (match_words.dart), as the server does.
//
// THE SCORE of a thing for a request: its closeness (the cosine of the angle between the two vectors), less the
// request's floor, plus [headStart] when it is in the request's top-level category, less [headStart] when it is the
// other kind of thing (an item for a request for a service).
//
// THE VECTORS are kept in memory by their text: the made-up things' are asked for once, together, when they are first
// needed, and a thing posted or changed since is asked for by itself.
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bounty.dart';
import 'bounty_suggestions.dart';
import 'match_words.dart';
import 'practice_embedder.dart';
import 'practice_meaning_texts.dart';

/// The server's numbers (settings_registry.dart, defaults). A score at or above [answerBar] is suggested before
/// posting; one at or above [sellerBar] is listed for a seller; one at or above [alertBar] sends the requester a
/// notice.
const double answerBar = 0.21;
const double sellerBar = 0.25;
const double alertBar = 0.30;
const double headStart = 0.05;

/// How far below the best match a thing may score and still be shown beside it.
const double answerSpread = 0.06;

/// Taken off a thing that is beside the point (the AirPods, for "a case for my AirPods"): 1 means never shown.
const double besidePenalty = 1;

/// The most match notices one requester is sent in 24 hours.
const int alertsPerDay = 5;

/// How many of each kind go on to the last steps (beside the point, the spread).
const int _shortlist = 20;

/// How long a press waits for the engine before the word rule answers instead.
const Duration meaningPatience = Duration(seconds: 2);

/// One thing on LCM as its own world hands it to the engine, in plain values: the row to show if it answers, the id of
/// its top-level category, the parts of the text the model reads ([thingText]), and the words "beside the point" reads (a listing's title; a service's
/// name and kind).
typedef MatchCandidate = ({MatchSuggestion suggestion, String? category, List<String> textParts, String wordsTitle});

/// A world's things the student could be shown: available, their college's, not their own.
typedef CandidateSource = List<MatchCandidate> Function(WidgetRef ref);

/// One open request and its score.
typedef ScoredRequest = ({Bounty request, double score});

class PracticeMeaning {
  PracticeMeaning(this._embedder);

  final PracticeEmbedder _embedder;

  /// The vectors made so far, by text, each brought to length one.
  final Map<String, List<double>> _vectors = <String, List<double>>{};
  Future<bool>? _making;

  /// Called each time the embedder has answered (practice_match_alerts.dart catches up then).
  void Function()? onAnswer;

  bool get configured => _embedder.configured;

  /// Makes the vectors of [candidates] and of the ordinary posts in the background, so the first check does not wait.
  Future<void> warmUp(Iterable<MatchCandidate> candidates) async {
    if (!configured) return;
    await _make(<String>[...ordinaryPosts, for (final MatchCandidate c in candidates) thingText(c.textParts)]);
  }

  /// The things among [items] and [services] that may answer a request for a [kind] filed under the top-level category
  /// [category], best first, at most five; null
  /// when there are no vectors now, or not in time.
  Future<List<KindedSuggestion>?> answersTo({
    required String title,
    required String details,
    required BountyKind? kind,
    required String? category,
    required List<MatchCandidate> items,
    required List<MatchCandidate> services,
  }) => _inTime(() async {
    final List<String> asked = requestTexts(title, details);
    if (!await _make(<String>[
      ...asked,
      ...ordinaryPosts,
      for (final MatchCandidate c in <MatchCandidate>[...items, ...services]) thingText(c.textParts),
    ])) {
      return null;
    }
    final List<double> request = _directionOf(asked);
    final double floor = _floorOf(request);
    final RequestShape? shape = requestShape(title);
    final List<({KindedSuggestion shown, String words, double score})> kept =
        <({KindedSuggestion shown, String words, double score})>[
      for (final (BountyKind k, List<MatchCandidate> things)
          in <(BountyKind, List<MatchCandidate>)>[(BountyKind.item, items), (BountyKind.service, services)])
        ...(<({KindedSuggestion shown, String words, double score})>[
          for (final MatchCandidate c in things)
            (
              shown: (kind: k, match: c.suggestion),
              words: c.wordsTitle,
              score: _score(
                request,
                floor,
                thingText(c.textParts),
                sameCategory: category != null && category == c.category,
                otherKind: kind != null && kind != k,
              ),
            ),
        ]..sort(_better))
            .where((({KindedSuggestion shown, String words, double score}) c) => c.score >= answerBar)
            .take(_shortlist)
            .where((({KindedSuggestion shown, String words, double score}) c) =>
                c.score - (besideThePoint(shape, c.words) ? besidePenalty : 0) >= answerBar),
    ]..sort(_better);
    if (kept.isEmpty) return const <KindedSuggestion>[];
    final double least = kept.first.score - answerSpread;
    return List<KindedSuggestion>.unmodifiable(<KindedSuggestion>[
      for (final ({KindedSuggestion shown, String words, double score}) c in kept.take(maxSuggestions))
        if (c.score >= least) (kind: c.shown.kind, match: _withScore(c.shown.match, (c.score * 100).round())),
    ]);
  });

  /// The [requests] that the [kind] thing with these [textParts] may answer at [bar], best first, at most [limit]; null
  /// when there are no vectors now, or not in time. [wordsTitle] and [category] as in [MatchCandidate]; [categoryOf] is
  /// a request's top-level category.
  Future<List<ScoredRequest>?> requestsFor({
    required BountyKind kind,
    required List<String> textParts,
    required String wordsTitle,
    required String? category,
    required String? Function(Bounty request) categoryOf,
    required List<Bounty> requests,
    required double bar,
    int limit = maxSuggestions,
  }) => _inTime(() async {
    final String thing = thingText(textParts);
    if (!await _make(<String>[
      thing,
      ...ordinaryPosts,
      for (final Bounty b in requests) ...requestTexts(b.title, b.details),
    ])) {
      return null;
    }
    final List<ScoredRequest> hits = <ScoredRequest>[];
    for (final Bounty b in requests) {
      final List<double> request = _directionOf(requestTexts(b.title, b.details));
      final double score = _score(
            request,
            _floorOf(request),
            thing,
            sameCategory: category != null && category == categoryOf(b),
            otherKind: b.kind != kind,
          ) -
          (besideThePoint(requestShape(b.title), wordsTitle) ? besidePenalty : 0);
      if (score >= bar) hits.add((request: b, score: score));
    }
    hits.sort((ScoredRequest a, ScoredRequest b) {
      final int byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.request.id.compareTo(b.request.id);
    });
    return List<ScoredRequest>.unmodifiable(hits.take(limit));
  });

  /// Best first; a tie: listings before services, then the lower id.
  static int _better(
    ({KindedSuggestion shown, String words, double score}) a,
    ({KindedSuggestion shown, String words, double score}) b,
  ) {
    final int byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    final int byKind = a.shown.kind.index.compareTo(b.shown.kind.index);
    return byKind != 0 ? byKind : a.shown.match.id.compareTo(b.shown.match.id);
  }

  double _score(
    List<double> request,
    double floor,
    String thing, {
    required bool sameCategory,
    required bool otherKind,
  }) =>
      _dot(request, _vectors[thing]!) - floor + (sameCategory ? headStart : 0) - (otherKind ? headStart : 0);

  /// How close [request] is to posts in general: its average closeness to the ordinary posts.
  double _floorOf(List<double> request) {
    double sum = 0;
    for (final String post in ordinaryPosts) {
      sum += _dot(request, _vectors[post]!);
    }
    return sum / ordinaryPosts.length;
  }

  /// The average direction of the vectors of [texts], of length one.
  List<double> _directionOf(List<String> texts) {
    final List<double> sum = List<double>.filled(_vectors[texts.first]!.length, 0);
    for (final String text in texts) {
      final List<double> vector = _vectors[text]!;
      for (int i = 0; i < sum.length; i++) {
        sum[i] += vector[i];
      }
    }
    return _unit(sum);
  }

  /// Sees to it that every one of [texts] has its vector. False when the embedder gives none. One at a time, so a press
  /// while the made-up things are being read waits for them and asks for nothing twice.
  Future<bool> _make(List<String> texts) async {
    while (_making != null) {
      await _making;
    }
    final List<String> missing = <String>[
      for (final String text in <String>{...texts})
        if (!_vectors.containsKey(text)) text,
    ];
    if (missing.isEmpty) return true;
    final Future<bool> making = _ask(missing);
    _making = making;
    try {
      return await making;
    } finally {
      _making = null;
    }
  }

  Future<bool> _ask(List<String> texts) async {
    final List<List<double>>? got = await _embedder.embed(texts);
    if (got == null || got.length != texts.length) return false;
    for (int i = 0; i < texts.length; i++) {
      _vectors[texts[i]] = _unit(got[i]);
    }
    onAnswer?.call();
    return true;
  }

  /// [ask]'s answer, or null when there is no embedder or it takes longer than [meaningPatience]. (What it was fetching
  /// is still kept when it arrives.)
  Future<T?> _inTime<T>(Future<T?> Function() ask) =>
      configured ? ask().timeout(meaningPatience, onTimeout: () => null) : Future<T?>.value();
}

MatchSuggestion _withScore(MatchSuggestion m, int score) => (
      id: m.id,
      title: m.title,
      detail: m.detail,
      route: m.route,
      score: score,
      ownerId: m.ownerId,
      ownerName: m.ownerName,
    );

double _dot(List<double> a, List<double> b) {
  double sum = 0;
  for (int i = 0; i < a.length; i++) {
    sum += a[i] * b[i];
  }
  return sum;
}

/// [v] brought to length one (as it is when it has no length).
List<double> _unit(List<double> v) {
  final double length = math.sqrt(_dot(v, v));
  return length == 0 ? v : <double>[for (final double x in v) x / length];
}

/// The engine, kept while the app is open.
final Provider<PracticeMeaning> practiceMeaningProvider =
    Provider<PracticeMeaning>((Ref ref) => PracticeMeaning(ref.watch(practiceEmbedderProvider)));
