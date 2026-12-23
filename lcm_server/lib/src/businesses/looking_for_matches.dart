// "N students are looking for this": right after a student posts a listing (or their service is approved), the
// open Looking For requests of their college that it may answer, so they can message each with one tap
// (claimRequest). The same match score as the "Already on LCM?" check, in the other direction
// (matching/request_matcher.dart), at its own bar (the rule matching.seller_score).
//
// The thing's vector is made in the background after the write, and the app asks right after posting, so the
// call first makes sure the vector exists (one call to the embedder when it does not). When there are no vectors
// to be had (the embedder cannot be reached) it falls back to the strict word rule, as the check does: a request
// is listed when the thing's title holds most of the request title's meaningful words.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../matching/embedding_store.dart';
import '../matching/match_rules.dart';
import '../matching/match_words.dart';
import '../matching/request_matcher.dart';
import '../matching/yardstick.dart';
import '../shared/rule_failure.dart';
import '../shared/schema_extras.dart';
import 'looking_for_rows.dart';

/// The most requests listed.
const maxRequestMatches = 5;

class LookingForMatches {
  const LookingForMatches();

  static const _matcher = RequestMatcher();
  static const _store = EmbeddingStore();

  static const notYours =
      'Only your own listing or service can be checked for students looking '
      'for it.';

  /// The open, unexpired requests of other students of the thing's college that [owner]'s listing or service
  /// [id] may answer, best first, at most five. Another student's thing, and one that does not exist, are
  /// refused in the same words. Empty while the thing is not available (a service waiting for review, an
  /// unlisted listing).
  Future<List<RequestMatch>> forThing(
    Session session,
    Student owner,
    AnswerTargetKind kind,
    int id,
  ) async {
    await SchemaExtras.ensure(session);
    final thing = await _matcher.thing(session, kind, id);
    if (thing == null || thing.ownerId != owner.id) {
      throw RuleFailure.forbidden(notYours);
    }
    if (!thing.available) return const [];
    final rules = await MatchRules.load(session);

    // The vector, if the background job has not made it yet; nothing is sent when it is already there.
    await _store.refresh(session, embeddingKindOf(kind), {id});
    final average = await _matcher.hasVector(session, thing)
        ? await Yardstick.average()
        : null;
    final List<({int postId, int score})> found;
    if (average != null) {
      found = [
        for (final hit in await _matcher.hits(
          session,
          thing,
          average: average,
          rules: rules,
          bar: rules.sellerBar,
          limit: maxRequestMatches,
        ))
          (postId: hit.postId, score: (hit.score * 100).round()),
      ];
    } else {
      found = await _byWords(session, thing, rules.wordShare);
    }
    if (found.isEmpty) return const [];

    final ids = [for (final f in found) f.postId];
    final now = DateTime.now().toUtc();
    final cards = {
      for (final row in await session.db.unsafeQuery(
        '$requestCardSelect WHERE p.id = ANY(@ids::bigint[])',
        parameters: QueryParameters.named({'ids': ids}),
      ))
        row[0] as int: requestCardFromRow(row, now),
    };
    final claimed = {
      for (final row in await session.db.unsafeQuery(
        'SELECT post_id FROM bounty_claim WHERE claimant_id = @me '
        'AND post_id = ANY(@ids::bigint[])',
        parameters: QueryParameters.named({'me': owner.id, 'ids': ids}),
      ))
        row[0] as int,
    };
    return [
      for (final f in found)
        if (cards[f.postId] != null)
          RequestMatch(
            request: cards[f.postId]!,
            score: f.score,
            claimedByMe: claimed.contains(f.postId),
          ),
    ];
  }

  /// Which of the requests [postIds] the listing [listingId] answers, by the test of this list: the same score
  /// at the same bar, or the same word fallback when the listing has no vector, plus every request whose
  /// requester LCM already told about this listing (the match alert, matching/match_alerts.dart). Unlike the
  /// list, a request is weighed in any state and the listing whether or not it is still up: "Did it sell?" asks
  /// after the fact (ratings_service.dart, saleCandidates). Never the listing's own seller's requests. Nothing
  /// is sent to the embedder here.
  Future<Set<int>> matchingAmong(
    Session session,
    int listingId,
    Set<int> postIds, {
    Transaction? tx,
  }) async {
    if (postIds.isEmpty) return const {};
    final thing = await _matcher.thing(
      session,
      AnswerTargetKind.listing,
      listingId,
    );
    if (thing == null) return const {};
    final found = <int>{
      for (final row in await session.db.unsafeQuery(
        "SELECT post_id FROM match_alert WHERE target_kind = 'listing' "
        'AND target_id = @listing AND post_id = ANY(@ids::bigint[])',
        parameters: QueryParameters.named({
          'listing': listingId,
          'ids': postIds.toList(),
        }),
        transaction: tx,
      ))
        row[0] as int,
    };
    final rest = postIds.difference(found);
    if (rest.isEmpty) return found;
    final rules = await MatchRules.load(session);
    final average = await _matcher.hasVector(session, thing)
        ? await Yardstick.average()
        : null;
    if (average != null) {
      found.addAll([
        for (final hit in await _matcher.hits(
          session,
          thing,
          average: average,
          rules: rules,
          bar: rules.sellerBar,
          limit: rest.length,
          among: rest,
          tx: tx,
        ))
          hit.postId,
      ]);
    } else {
      found.addAll([
        for (final f in await _byWords(
          session,
          thing,
          rules.wordShare,
          among: rest,
          tx: tx,
        ))
          f.postId,
      ]);
    }
    return found;
  }

  /// The word fallback: the open requests of the thing's college, not its owner's, whose title's meaningful
  /// words are mostly in the thing's title, and that the thing is not beside the point of. The highest share
  /// first, then the newest. With [among], only those requests, in any state.
  Future<List<({int postId, int score})>> _byWords(
    Session session,
    MatchThing thing,
    double share, {
    Set<int>? among,
    Transaction? tx,
  }) async {
    final which = among == null
        ? "p.status = 'open' AND p.expires_at > @now::timestamp "
        : 'p.id = ANY(@among::bigint[]) ';
    final rows = await session.db.unsafeQuery(
      'SELECT p.id, p.title FROM looking_for_post p '
      'WHERE p.college_id = @college AND $which'
      'AND p.requester_id <> @owner '
      'ORDER BY p.created_at DESC, p.id DESC',
      parameters: QueryParameters.named({
        'college': thing.collegeId,
        'owner': thing.ownerId,
        if (among == null) 'now': sqlTime(DateTime.now()),
        if (among != null) 'among': among.toList(),
      }),
      transaction: tx,
    );
    final kept = <({int postId, double share, int order})>[];
    for (var i = 0; i < rows.length; i++) {
      final title = rows[i][1] as String;
      final words = titleWords(title);
      if (words.isEmpty) continue;
      final found = titleShare(words, thing.wordsTitle, near: true);
      if (found < share) continue;
      if (besideThePoint(requestShape(title), thing.wordsTitle)) continue;
      kept.add((postId: rows[i][0] as int, share: found, order: i));
    }
    kept.sort((a, b) {
      final byShare = b.share.compareTo(a.share);
      return byShare != 0 ? byShare : a.order.compareTo(b.order);
    });
    return [
      for (final k in among == null ? kept.take(maxRequestMatches) : kept)
        (postId: k.postId, score: (k.share * 100).round()),
    ];
  }
}
