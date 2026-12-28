// Matching in the other direction: given ONE listing or service, the open Looking For requests it may answer.
//
// The same match score as the "Already on LCM?" check (businesses/looking_for_answers.dart), read from the
// stored vectors: a request's vector was made when it was posted, the thing's when it was. Nothing is embedded
// here, so the embedder is not called (the average of the ordinary posts, yardstick.dart, is made once per
// server process). Used by the seller's list ("N students are looking for this") and by the match alert.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../listings/auction_rules.dart';
import '../listings/listing_rows.dart';
import 'embedder.dart';
import 'match_rules.dart';
import 'match_words.dart';
import 'yardstick.dart';

/// A listing or a service as matching sees it. [wordsTitle] is what its words are read from: a listing's
/// title; a service's name and category name. [postedAt] is when it came onto the board: a listing's creation,
/// a service's approval.
typedef MatchThing = ({
  AnswerTargetKind kind,
  int id,
  int collegeId,
  int ownerId,
  int categoryId,
  String title,
  String wordsTitle,
  bool available,
  DateTime postedAt,
});

/// One open request a thing may answer.
typedef RequestHit = ({
  int postId,
  int requesterId,
  String title,
  double score,
});

/// The embedding kind of a thing's vector.
EmbeddingKind embeddingKindOf(AnswerTargetKind kind) => switch (kind) {
  AnswerTargetKind.listing => EmbeddingKind.listing,
  AnswerTargetKind.service => EmbeddingKind.service,
};

class RequestMatcher {
  const RequestMatcher();

  /// The listing or service [id], or null when there is none. An auction that no longer takes bids is not
  /// available.
  Future<MatchThing?> thing(
    Session session,
    AnswerTargetKind kind,
    int id,
  ) async {
    final rows = await session.db.unsafeQuery(
      switch (kind) {
        AnswerTargetKind.listing =>
          'SELECT l.college_id, l.seller_id, l.category_id, l.title, l.title, '
              "(l.status = 'available' AND $listingAuctionLiveNoJoinSql), "
              'l.created_at FROM listing l '
              'WHERE l.id = @id',
        AnswerTargetKind.service =>
          'SELECT s.college_id, s.owner_id, s.category_id, s.name, '
              "s.name || ' ' || c.name, s.status = 'available', "
              'COALESCE(s.reviewed_at, s.created_at) FROM service s '
              'JOIN category c ON c.id = s.category_id WHERE s.id = @id',
      },
      parameters: QueryParameters.named({
        'id': id,
        // Only the listing's SQL names @now, and the driver refuses a value the SQL does not name.
        if (kind == AnswerTargetKind.listing)
          'now': auctionSqlTime(AuctionClock.now()),
      }),
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return (
      kind: kind,
      id: id,
      collegeId: r[0] as int,
      ownerId: r[1] as int,
      categoryId: r[2] as int,
      title: r[3] as String,
      wordsTitle: r[4] as String,
      available: r[5] as bool,
      postedAt: (r[6] as DateTime).toUtc(),
    );
  }

  /// Whether [thing] has a vector of the model in use.
  Future<bool> hasVector(Session session, MatchThing thing) async {
    final rows = await session.db.unsafeQuery(
      'SELECT 1 FROM embedding WHERE kind = @kind AND target_id = @id '
      'AND model = @model',
      parameters: QueryParameters.named({
        'kind': embeddingKindOf(thing.kind).name,
        'id': thing.id,
        'model': embeddingModel,
      }),
    );
    return rows.isNotEmpty;
  }

  /// The open, unexpired requests of [thing]'s college, not its owner's, whose match score with [thing] is at
  /// or above [bar], best first, at most [limit]. [average] is the yardstick's average vector. A request that
  /// [thing] is beside the point of loses the beside penalty. Empty when [thing] has no vector.
  ///
  /// With [among], only those requests are weighed, in any state: open or not, expired or not. "Did it sell?"
  /// asks it after the fact, when the request may be closed and the listing taken down
  /// (businesses/looking_for_matches.dart, [LookingForMatches.matchingAmong]).
  Future<List<RequestHit>> hits(
    Session session,
    MatchThing thing, {
    required List<double> average,
    required MatchRules rules,
    required double bar,
    required int limit,
    Set<int>? among,
    Transaction? tx,
  }) async {
    final which = among == null
        ? "p.status = 'open' AND p.expires_at > @now::timestamp "
        : 'p.id = ANY(@among::bigint[]) ';
    final rows = await session.db.unsafeQuery(
      'SELECT p.id, p.requester_id, p.title, m.score '
      'FROM looking_for_post p '
      'JOIN category rc ON rc.id = p.category_id '
      "JOIN embedding re ON re.kind = 'looking_for' AND re.target_id = p.id "
      'AND re.model = @model '
      'JOIN embedding te ON te.kind = @thingKind AND te.target_id = @thing '
      'AND te.model = @model '
      'JOIN category tc ON tc.id = @thingCategory '
      // The request's floor: its closeness to the ordinary posts' average, scaled by that average's length.
      'CROSS JOIN LATERAL (SELECT 1 - (re.embedding <=> te.embedding) AS closeness, '
      '@averageLength::double precision * '
      '(1 - (re.embedding <=> @average::text::vector)) AS floor) AS v '
      'CROSS JOIN LATERAL (SELECT v.closeness - v.floor + '
      '${headStartSql(requestTop: 'COALESCE(rc.parent_id, rc.id)', requestIsItem: "(rc.kind = 'item')", thing: 'tc')} '
      'AS score) AS m '
      'WHERE p.college_id = @college AND $which'
      'AND p.requester_id <> @owner '
      'AND m.score >= @bar::double precision '
      'ORDER BY m.score DESC, p.id ASC '
      // Some may still drop out as beside the point, so more than [limit] are read.
      'LIMIT ${limit * 3 + 10}',
      parameters: QueryParameters.named({
        'model': embeddingModel,
        'thingKind': embeddingKindOf(thing.kind).name,
        'thing': thing.id,
        'thingCategory': thing.categoryId,
        'average': vectorLiteral(average),
        'averageLength': Yardstick.lengthOf(average),
        'head': rules.headStart,
        'college': thing.collegeId,
        'owner': thing.ownerId,
        if (among == null)
          'now': DateTime.now().toUtc().toIso8601String().replaceFirst('Z', ''),
        'bar': bar,
        if (among != null) 'among': among.toList(),
      }),
      transaction: tx,
    );
    final hits = <RequestHit>[];
    for (final r in rows) {
      final title = r[2] as String;
      var score = (r[3] as num).toDouble();
      if (besideThePoint(requestShape(title), thing.wordsTitle)) {
        score -= rules.besidePenalty;
      }
      if (score < bar) continue;
      hits.add((
        postId: r[0] as int,
        requesterId: r[1] as int,
        title: title,
        score: score,
      ));
    }
    hits.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.postId.compareTo(b.postId);
    });
    return hits.take(limit).toList();
  }
}
