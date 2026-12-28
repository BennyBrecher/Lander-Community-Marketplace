// How the recommended row on Home is ranked today: by what the student has shown interest in (SDD 4.7, decision D13).
//
//   A student LCM knows (their item interests add up to establishedScore):
//     interest in the category + freshness + the major's push, and in every eight cards two places kept for the best
//     (freshness + popularity) of the categories they do not follow.
//   A new student:
//     freshness + popularity + the major's push.
//
// The interest in a category is the student's own faded score there, or half of their best one among the categories
// under the same parent, whichever is more. Every number is in recommendation_numbers.dart.
//
// Left out: the student's own listings, another college's, anything that is not for sale (an auction past its deadline
// included, whether or not it has been closed yet), and what they opened today or in the two days before.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../listings/auction_rules.dart';
import '../listings/listing_rows.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_service.dart';
import '../shared/schema_extras.dart';
import 'recommendation_numbers.dart';
import 'recommendation_strategy.dart';
import 'recommendations_service.dart';

class InterestStrategy implements RecommendationStrategy {
  const InterestStrategy();

  static const _settings = SettingsService();
  static const _recommendations = RecommendationsService();

  @override
  Future<RecommendedListings> rank(
    Session session, {
    required Student caller,
    required int limit,
  }) async {
    await SchemaExtras.ensure(session);
    final now = AuctionClock.now();
    final firstViewDay = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: viewDaysCounted));

    final rows = await session.db.unsafeQuery(
      _rankSql,
      parameters: QueryParameters.named({
        'student': caller.id,
        // Tenant scoping: the college comes from the caller's own profile, as in search.
        'college': caller.marketCollegeId,
        // A profile without a major matches no listing.
        'major': caller.major ?? '',
        'now': auctionSqlTime(now),
        'halfLifeSeconds': await _recommendations.halfLifeSecondsNow(session),
        'firstViewDay': auctionSqlTime(firstViewDay),
        'viewPoints': await _settings.decimal(session, SettingKeys.viewPoints),
        'bookmarkPoints': await _settings.decimal(
          session,
          SettingKeys.bookmarkPoints,
        ),
        'chatPoints': await _settings.decimal(
          session,
          SettingKeys.conversationPoints,
        ),
        'bidPoints': await _settings.decimal(session, SettingKeys.bidPoints),
        'limit': limit,
      }),
    );

    // The query numbers every listing twice: its place by the student's ranking, and, where they do not follow the
    // category, its place among those. It hands over the first [limit] of each.
    final byRank = <_Ranked>[];
    final unfollowed = <_Ranked>[];
    var personal = false;
    for (final row in rows) {
      final ranked = (
        card: listingCardFromRow(row, now),
        place: row[listingCardColumnCount] as int,
        otherPlace: row[listingCardColumnCount + 1] as int?,
      );
      personal = row[listingCardColumnCount + 2] as bool;
      if (ranked.place <= limit) byRank.add(ranked);
      if (ranked.otherPlace != null) unfollowed.add(ranked);
    }
    byRank.sort((a, b) => a.place.compareTo(b.place));
    unfollowed.sort((a, b) => a.otherPlace!.compareTo(b.otherPlace!));

    return RecommendedListings(
      cards: _row(
        [for (final r in byRank) r.card],
        // A new student follows nothing yet, so there is nothing to keep places from.
        personal ? [for (final r in unfollowed) r.card] : const [],
        limit,
      ),
      personal: personal,
      now: now,
    );
  }

  /// The row itself: [byRank] in its order, with the [keptPlaces] of every eight given to the best of [unfollowed]
  /// that is not in the row yet. When none is left (a small college, or a student who follows everything) the place
  /// goes to the next by rank: never an empty place, never a listing twice.
  static List<ListingCard> _row(
    List<ListingCard> byRank,
    List<ListingCard> unfollowed,
    int limit,
  ) {
    final row = <ListingCard>[];
    final shown = <int>{};
    ListingCard? nextOf(List<ListingCard> cards) =>
        cards.where((card) => !shown.contains(card.id)).firstOrNull;

    for (var place = 1; place <= limit; place++) {
      final kept = keptPlaces.contains(
        (place - 1) % recommendedRowLength + 1,
      );
      final next = (kept ? nextOf(unfollowed) : null) ?? nextOf(byRank);
      if (next == null) break;
      row.add(next);
      shown.add(next.id);
    }
    return row;
  }

  /// The whole ranking in one statement, so every part of it sees the same moment. The numbers written into it are
  /// our own constants; everything that comes from a student or a setting travels as a named parameter.
  ///
  /// It reads tables of other modules (bookmark, conversation, auction, bid), each only to count what students did
  /// about a listing this week: asking each module for its share would be four more trips for every Home.
  static final _rankSql =
      '''
WITH interest AS (
  -- The student's faded score in each ITEM category. Interests in services and requests say nothing of a listing.
  SELECT c.id AS category_id, COALESCE(c.parent_id, c.id) AS family, $fadedScoreSql AS score
  FROM user_category_interest
  JOIN category c ON c.id = user_category_interest.category_id
  WHERE user_category_interest.student_id = @student AND c.kind = 'item'
),
known AS (
  SELECT COALESCE(sum(score), 0) >= $establishedScore AS personal FROM interest
),
best_of_family AS (
  SELECT family, max(score) AS score FROM interest GROUP BY family
),
earned AS (
  -- What other students earned on each listing this week, by the Rules page's points. A chat with the student in it
  -- is the student's own doing, and a seller's bookmark on their own listing earns nothing (BookmarksService.set).
  SELECT b.target_id AS listing_id, count(*) * @bookmarkPoints::double precision AS points
  FROM bookmark b JOIN listing s ON s.id = b.target_id AND s.seller_id <> b.student_id
  WHERE b.target_kind = 'listing' AND b.student_id <> @student AND b.created_at > $_weekAgoSql
  GROUP BY b.target_id
  UNION ALL
  SELECT v.context_id, count(*) * @chatPoints::double precision
  FROM conversation v
  WHERE v.context_kind = 'listing' AND v.created_at > $_weekAgoSql
    AND NOT EXISTS (SELECT 1 FROM conversation_participant p
                    WHERE p.conversation_id = v.id AND p.student_id = @student)
  GROUP BY v.context_id
  UNION ALL
  SELECT x.listing_id, count(*) * @bidPoints::double precision
  FROM bid o JOIN auction x ON x.id = o.auction_id
  WHERE o.bidder_id <> @student AND o.created_at > $_weekAgoSql
  GROUP BY x.listing_id
  UNION ALL
  SELECT w.listing_id, count(*) * @viewPoints::double precision
  FROM listing_view w
  WHERE w.student_id <> @student AND w.viewed_on >= @firstViewDay::timestamp
  GROUP BY w.listing_id
),
popular AS (
  SELECT listing_id, LEAST(sum(points), $popularityCap) / $popularityDivisor AS points
  FROM earned GROUP BY listing_id
),
candidate AS (
  SELECT l.id, l.created_at,
    GREATEST(COALESCE(i.score, 0), $familyShare * COALESCE(f.score, 0)) AS interest,
    -- At most 100 halvings, for the reason fadedScoreSql gives.
    $freshnessPoints * power(0.5::double precision,
      LEAST(GREATEST(EXTRACT(EPOCH FROM (@now::timestamp - l.created_at)), 0)::double precision
        / ${freshnessHalfLife.inSeconds}, 100)) AS freshness,
    COALESCE(p.points, 0) AS popularity,
    CASE WHEN json_typeof(l.majors) = 'array' AND EXISTS (
      SELECT 1 FROM json_array_elements_text(l.majors) AS m(name) WHERE m.name = @major
    ) THEN $majorBoost ELSE 0 END AS for_major
  FROM listing l
  JOIN category c ON c.id = l.category_id
  LEFT JOIN auction a ON a.listing_id = l.id
  LEFT JOIN interest i ON i.category_id = l.category_id
  LEFT JOIN best_of_family f ON f.family = COALESCE(c.parent_id, c.id)
  LEFT JOIN popular p ON p.listing_id = l.id
  WHERE l.college_id = @college AND l.status = 'available' AND l.seller_id <> @student
    AND $listingAuctionLiveSql
    AND NOT EXISTS (SELECT 1 FROM listing_view w
                    WHERE w.listing_id = l.id AND w.student_id = @student
                      AND w.viewed_on >= @firstViewDay::timestamp)
),
ranked AS (
  -- Equal scores go to the newer listing, and the id settles the rest, so the order is always the same.
  SELECT id, personal,
    row_number() OVER (ORDER BY
      CASE WHEN personal THEN interest ELSE popularity END + freshness + for_major DESC,
      created_at DESC, id DESC) AS place,
    CASE WHEN interest < $followedInterest THEN
      row_number() OVER (PARTITION BY interest < $followedInterest
        ORDER BY freshness + popularity DESC, created_at DESC, id DESC)
    END AS other_place
  FROM candidate CROSS JOIN known
)
${listingCardSelect.replaceFirst('\nFROM listing l', ', r.place, r.other_place, r.personal\nFROM listing l')}JOIN ranked r ON r.id = l.id
WHERE r.place <= @limit OR r.other_place <= @limit
''';

  static final _weekAgoSql =
      "@now::timestamp - interval '${popularityWindow.inSeconds} seconds'";
}

/// One listing of the answer: its place by the student's ranking, and its place among the categories they do not
/// follow (null where they do).
typedef _Ranked = ({ListingCard card, int place, int? otherPlace});
