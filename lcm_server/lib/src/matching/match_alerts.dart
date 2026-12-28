// The match alert: when a listing is posted, or a service becomes available (staff approve it), each student
// whose open Looking For request it may answer gets ONE notice, "a new listing may match your request".
//
// The rules, each of which a test holds:
//   - a stricter bar than the on-screen check (the rule matching.alert_score), because a notice interrupts;
//   - at most one notice per request and thing, ever (the match_alert table's unique index);
//   - at most matching.alerts_per_day notices to one requester in 24 hours (0 switches the alert off);
//   - never for the requester's own posts, never across colleges, never for a request that is closed or expired;
//   - never when the embedder is down: the check needs the thing's vector, which is made after the write, and
//     the ordinary posts' average (yardstick.dart). The filler runs the check later for anything posted in the
//     last day that was never checked ([catchUp]), so a short outage loses no alert;
//   - it runs after the write has committed, in the background (EmbeddingKeeper.afterWrite), and a failure here
//     never reaches the student who posted.
// Any category: [check] takes a listing or a service whatever it is filed under.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../listings/auction_rules.dart';
import '../listings/listing_rows.dart';
import '../notifications/notifications_service.dart';
import 'embedder.dart';
import 'match_rules.dart';
import 'request_matcher.dart';
import 'yardstick.dart';

class MatchAlerts {
  const MatchAlerts();

  static const _matcher = RequestMatcher();
  static const _notifications = NotificationsService();

  /// How long after it came onto the board a thing's alert may still be checked.
  static const window = Duration(days: 1);

  /// The most requesters one thing tells.
  static const mostPerThing = 50;

  /// The most things one catch-up run checks.
  static const mostPerCatchUp = 200;

  /// Checks the [kind] thing [id] if it is due: a listing or a service, available, on the board for less than
  /// a day, with its vector made and its alert never checked. Returns how many notices were sent. Safe to call
  /// twice at once: the second finds it already taken.
  Future<int> checkIfDue(Session session, EmbeddingKind kind, int id) async {
    final targetKind = switch (kind) {
      EmbeddingKind.listing => AnswerTargetKind.listing,
      EmbeddingKind.service => AnswerTargetKind.service,
      EmbeddingKind.looking_for => null,
    };
    if (targetKind == null) return 0;
    final thing = await _matcher.thing(session, targetKind, id);
    if (thing == null || !thing.available) return 0;
    if (DateTime.now().toUtc().difference(thing.postedAt) > window) return 0;
    // Take it: only the caller that turns the mark from empty to now goes on.
    final taken = await session.db.unsafeQuery(
      'UPDATE embedding SET alert_checked_at = @now::timestamp '
      'WHERE kind = @kind AND target_id = @id AND model = @model '
      'AND alert_checked_at IS NULL RETURNING id',
      parameters: QueryParameters.named({
        'now': _sqlNow(),
        'kind': kind.name,
        'id': id,
        'model': embeddingModel,
      }),
    );
    if (taken.isEmpty) return 0;
    int? sent;
    try {
      sent = await check(session, targetKind, id);
    } finally {
      if (sent == null) {
        // It could not run (the embedder is down) or it failed: give the mark back, so the filler tries again.
        await session.db.unsafeExecute(
          'UPDATE embedding SET alert_checked_at = NULL '
          'WHERE kind = @kind AND target_id = @id',
          parameters: QueryParameters.named({'kind': kind.name, 'id': id}),
        );
      }
    }
    return sent ?? 0;
  }

  /// Checks every available listing created, and every available service approved, in the last day that has
  /// its vector and was never checked. The filler calls it after it has made the missing vectors. Returns how
  /// many notices were sent.
  Future<int> catchUp(Session session) async {
    if (!Embedders.current.configured) return 0;
    final since = _sqlTime(DateTime.now().toUtc().subtract(window));
    final due = await session.db.unsafeQuery(
      // The newest first, so a long backlog never keeps the freshest post waiting.
      'SELECT due.kind, due.target_id FROM ('
      'SELECT e.kind, e.target_id, l.created_at AS posted_at FROM embedding e '
      "JOIN listing l ON e.kind = 'listing' AND l.id = e.target_id "
      'WHERE e.alert_checked_at IS NULL AND e.model = @model '
      "AND l.status = 'available' AND l.created_at > @since::timestamp "
      // An auction that ended is not picked again at every run for a day.
      'AND $listingAuctionLiveNoJoinSql '
      'UNION ALL '
      'SELECT e.kind, e.target_id, COALESCE(s.reviewed_at, s.created_at) '
      'FROM embedding e '
      "JOIN service s ON e.kind = 'service' AND s.id = e.target_id "
      'WHERE e.alert_checked_at IS NULL AND e.model = @model '
      "AND s.status = 'available' "
      'AND COALESCE(s.reviewed_at, s.created_at) > @since::timestamp'
      ') AS due ORDER BY due.posted_at DESC, due.target_id DESC '
      'LIMIT $mostPerCatchUp',
      parameters: QueryParameters.named({
        'model': embeddingModel,
        'since': since,
        'now': auctionSqlTime(AuctionClock.now()),
      }),
    );
    var sent = 0;
    for (final row in due) {
      sent += await checkIfDue(
        session,
        EmbeddingKind.fromJson(row[0] as String),
        row[1] as int,
      );
    }
    return sent;
  }

  /// The check itself, for the listing or service [id] of any category: every open request of its college, not
  /// its owner's, that it may answer at the alert's bar gets one notice, best match first, unless that pair was
  /// told before or the requester has had the day's notices. Returns how many were sent; 0 when the thing is
  /// not available or has no vector; null when it could not run now (the ordinary posts' average could not be
  /// made: the embedder is down).
  Future<int?> check(Session session, AnswerTargetKind kind, int id) async {
    final thing = await _matcher.thing(session, kind, id);
    if (thing == null || !thing.available) return 0;
    final rules = await MatchRules.load(session);
    if (rules.alertsPerDay <= 0) return 0;
    final average = await Yardstick.average();
    if (average == null) return null;
    final hits = await _matcher.hits(
      session,
      thing,
      average: average,
      rules: rules,
      bar: rules.alertBar,
      limit: mostPerThing,
    );
    var sent = 0;
    for (final hit in hits) {
      final notice = await _tell(session, thing, hit, rules.alertsPerDay);
      if (notice == null) continue;
      sent++;
      // Push, if they turned it on for this kind, after the commit; a failure there is not the alert's.
      try {
        await _notifications.queuePushIfWanted(session, notice);
      } catch (_) {}
    }
    return sent;
  }

  /// Saves the alert of [thing] for the request [hit] and its notification in one transaction, or nothing (and
  /// null) when the pair was told before or the requester has had [perDay] notices in the last 24 hours.
  Future<Notification?> _tell(
    Session session,
    MatchThing thing,
    RequestHit hit,
    int perDay,
  ) => session.db.transaction((tx) async {
    // One alert at a time per requester, so two things posted in the same moment cannot both slip under the cap.
    await session.db.unsafeExecute(
      'SELECT pg_advisory_xact_lock(@space, @recipient)',
      parameters: QueryParameters.named({
        'space': _lockSpace,
        'recipient': hit.requesterId % 2147483647,
      }),
      transaction: tx,
    );
    final today = await session.db.unsafeQuery(
      'SELECT count(*) FROM match_alert WHERE recipient_id = @recipient '
      'AND created_at > @since::timestamp',
      parameters: QueryParameters.named({
        'recipient': hit.requesterId,
        'since': _sqlTime(DateTime.now().toUtc().subtract(window)),
      }),
      transaction: tx,
    );
    if ((today.first[0] as num).toInt() >= perDay) return null;
    final saved = await session.db.unsafeQuery(
      'INSERT INTO match_alert '
      '(post_id, recipient_id, target_kind, target_id, score, created_at) '
      'VALUES (@post, @recipient, @kind, @target, @score, @now::timestamp) '
      'ON CONFLICT (post_id, target_kind, target_id) DO NOTHING RETURNING id',
      parameters: QueryParameters.named({
        'post': hit.postId,
        'recipient': hit.requesterId,
        'kind': thing.kind.name,
        'target': thing.id,
        'score': hit.score,
        'now': _sqlNow(),
      }),
      transaction: tx,
    );
    if (saved.isEmpty) return null;
    final notice = await _notifications.addInTransaction(
      session,
      tx,
      recipientId: hit.requesterId,
      actorId: thing.ownerId,
      kind: NotificationKind.request_match,
      subjectKind: switch (thing.kind) {
        AnswerTargetKind.listing => NotificationSubjectKind.listing,
        AnswerTargetKind.service => NotificationSubjectKind.service,
      },
      subjectId: thing.id,
    );
    await session.db.unsafeExecute(
      'UPDATE match_alert SET notification_id = @notice WHERE id = @id',
      parameters: QueryParameters.named({
        'notice': notice.id,
        'id': saved.first[0] as int,
      }),
      transaction: tx,
    );
    return notice;
  });

  /// The Looking For post each of the request_match notifications [notificationIds] is about, by notification
  /// id (the bell's list names it).
  Future<Map<int, int>> postsOf(
    Session session,
    Set<int> notificationIds,
  ) async {
    if (notificationIds.isEmpty) return const {};
    final rows = await session.db.unsafeQuery(
      'SELECT notification_id, post_id FROM match_alert '
      'WHERE notification_id = ANY(@ids::bigint[])',
      parameters: QueryParameters.named({'ids': notificationIds.toList()}),
    );
    return {for (final r in rows) r[0] as int: r[1] as int};
  }

  /// The first number of the advisory lock that keeps one requester's alerts in a line (any fixed number no
  /// other lock of LCM uses).
  static const _lockSpace = 4117203;

  static String _sqlNow() => _sqlTime(DateTime.now().toUtc());

  /// A time as SQL text in UTC with no zone, matching how Serverpod stores timestamps.
  static String _sqlTime(DateTime at) =>
      at.toUtc().toIso8601String().replaceFirst('Z', '');
}
