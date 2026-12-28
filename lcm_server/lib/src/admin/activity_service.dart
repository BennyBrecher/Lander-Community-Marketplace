// Lifetime activity (staff and developer dashboards): sign-ups, listings and messages per day since counting
// started, kept even when the rows they counted are later deleted.
//
// The 14-day chart counts live rows, so a deleted student or listing vanishes from it. The lifetime chart
// instead writes each finished day down once, in activity_day ("settling" the day), and reads those rows back.
// Only today, which is not finished, is counted live.
//
// Settling is safe to run any number of times and from two requests at once: it takes a database lock, starts
// after the last day already written for each college, and an insert that finds its day already there does
// nothing. It runs when the server starts, at the top of every read, and at the start of every run of the hourly
// clean-up (shared/housekeeper.dart), which deletes rows this chart counts and so must not run ahead of it.
//
// The test data college is never counted: its listings are dated years back on purpose.
import 'package:serverpod/serverpod.dart' hide Message;

import '../generated/protocol.dart';
import '../settings/settings_service.dart';
import '../shared/rule_failure.dart';
import 'admin_audit_log.dart';
import 'developer_alerts.dart';

class ActivityService {
  const ActivityService();

  static const _settings = SettingsService();
  static const _audit = AdminAuditLog();

  /// Where the counting-start moment is kept. Not in the Rules page's registry, so nobody can edit it there;
  /// only a reset moves it.
  static const countingSinceKey = 'internal.activity_counting_since';

  /// The words a developer types to reset the lifetime chart.
  static const resetWords = 'reset activity';

  /// The clock settling and reading go by; a test replaces it.
  static DateTime Function() clock = DateTime.now;

  /// Settling and resetting take turns on this lock. The number is LCM's own.
  static const _lockSql = 'SELECT pg_advisory_xact_lock(4117202613)';

  // -------------------------------------------------------------------------------------------------------
  // Settling
  // -------------------------------------------------------------------------------------------------------

  /// Writes down every finished UTC day after the last one written, for every real college.
  Future<void> settle(Session session) => session.db.transaction((tx) async {
    await session.db.unsafeExecute(_lockSql, transaction: tx);
    final since = await _countingSince(session, tx, remember: true);
    if (since == null) return;
    final today = _dayOf(clock().toUtc());
    final lastFinished = today.subtract(const Duration(days: 1));
    for (final college in await College.db.find(
      session,
      where: (t) => t.isDemo.equals(false),
      transaction: tx,
    )) {
      final newest = await ActivityDay.db.findFirstRow(
        session,
        where: (t) => t.collegeId.equals(college.id!),
        orderBy: (t) => t.day.desc(),
        transaction: tx,
      );
      final first = newest == null
          ? _dayOf(since)
          : _dayOf(newest.day).add(const Duration(days: 1));
      if (first.isAfter(lastFinished)) continue;
      await session.db.unsafeExecute(
        _settleSql,
        parameters: QueryParameters.named({
          'college': college.id,
          'first': _sqlTime(first),
          'last': _sqlTime(lastFinished),
          // Rows of days already written are not read again.
          'since': _sqlTime(since.isAfter(first) ? since : first),
          'until': _sqlTime(today),
        }),
        transaction: tx,
      );
    }
  });

  /// One college's finished days from @first to @last, counted by creation time, rows from @since to @until.
  /// Every day gets a row, zeros included, so the next run knows where to start.
  static const _settleSql = '''
WITH days AS (
  SELECT generate_series(@first::timestamp, @last::timestamp, interval '1 day') AS day
),
s AS (
  SELECT date_trunc('day', created_at) AS day, count(*) AS n FROM student
  WHERE college_id = @college::bigint AND created_at >= @since::timestamp AND created_at < @until::timestamp
  GROUP BY 1
),
l AS (
  SELECT date_trunc('day', created_at) AS day, count(*) AS n FROM listing
  WHERE college_id = @college::bigint AND created_at >= @since::timestamp AND created_at < @until::timestamp
  GROUP BY 1
),
m AS (
  SELECT date_trunc('day', m.created_at) AS day, count(*) AS n
  FROM message m JOIN conversation c ON c.id = m.conversation_id
  WHERE c.college_id = @college::bigint AND m.created_at >= @since::timestamp AND m.created_at < @until::timestamp
    AND m.kind = 'text' -- messages students wrote; a status line LCM wrote is not one
  GROUP BY 1
)
INSERT INTO activity_day (college_id, day, sign_ups, listings, messages, created_at)
SELECT @college::bigint, days.day, COALESCE(s.n, 0), COALESCE(l.n, 0), COALESCE(m.n, 0), now()
FROM days
LEFT JOIN s ON s.day = days.day
LEFT JOIN l ON l.day = days.day
LEFT JOIN m ON m.day = days.day
ON CONFLICT (college_id, day) DO NOTHING
''';

  /// When counting started. Until a reset sets it, the earliest sign-up, listing or message of a real college
  /// is the start; with [remember] that moment is saved, so a later delete of that row cannot move it.
  Future<DateTime?> _countingSince(
    Session session,
    Transaction? tx, {
    bool remember = false,
  }) async {
    final stored = await _settings.internal(session, countingSinceKey, tx: tx);
    final parsed = stored == null ? null : DateTime.tryParse(stored);
    if (parsed != null) return parsed.toUtc();
    final rows = await session.db.unsafeQuery(
      "SELECT to_char(min(t), 'YYYY-MM-DD\"T\"HH24:MI:SS.US') FROM ("
      ' SELECT min(s.created_at) AS t FROM student s'
      '  JOIN college c ON c.id = s.college_id WHERE NOT c.is_demo'
      ' UNION ALL SELECT min(l.created_at) FROM listing l'
      '  JOIN college c ON c.id = l.college_id WHERE NOT c.is_demo'
      ' UNION ALL SELECT min(m.created_at) FROM message m'
      '  JOIN conversation v ON v.id = m.conversation_id'
      '  JOIN college c ON c.id = v.college_id WHERE NOT c.is_demo'
      "  AND m.kind = 'text'"
      ') AS firsts',
      transaction: tx,
    );
    final text = rows.first[0] as String?;
    if (text == null) return null;
    final earliest = DateTime.parse('${text}Z');
    if (remember) {
      await _settings.setInternal(
        session,
        countingSinceKey,
        earliest.toIso8601String(),
        tx: tx,
      );
    }
    return earliest;
  }

  // -------------------------------------------------------------------------------------------------------
  // Reading
  // -------------------------------------------------------------------------------------------------------

  /// The lifetime chart. Staff get their own college whatever they ask for; a developer may name a college,
  /// or pass null for every real college added together.
  Future<LifetimeActivity> read(
    Session session, {
    required Student viewer,
    required bool developer,
    int? collegeId,
  }) async {
    await settle(session);
    final wanted = developer ? collegeId : viewer.collegeId;
    final List<College> colleges;
    if (wanted == null) {
      colleges = await College.db.find(
        session,
        where: (t) => t.isDemo.equals(false),
      );
    } else {
      final college = await College.db.findById(session, wanted);
      if (college == null) throw RuleFailure.forbidden('No such college.');
      if (college.isDemo) {
        throw RuleFailure.forbidden(
          'The test data college is not counted: its posts are dated years '
          'back on purpose.',
        );
      }
      colleges = [college];
    }
    final ids = <int>{for (final c in colleges) c.id!};
    final since = await _countingSince(session, null);
    final single = wanted == null ? null : colleges.single;
    if (since == null || ids.isEmpty) {
      return LifetimeActivity(
        collegeId: single?.id,
        collegeName: single?.name,
        days: [],
        signUps: 0,
        listings: 0,
        messages: 0,
      );
    }

    final now = clock().toUtc();
    final today = _dayOf(now);
    final firstDay = _dayOf(since);
    final byDay = <DateTime, DailyCount>{};
    for (final row in await ActivityDay.db.find(
      session,
      where: (t) => t.collegeId.inSet(ids) & (t.day >= firstDay),
    )) {
      final day = _dayOf(row.day);
      final held = byDay[day];
      byDay[day] = DailyCount(
        day: day,
        signUps: (held?.signUps ?? 0) + row.signUps,
        listings: (held?.listings ?? 0) + row.listings,
        messages: (held?.messages ?? 0) + row.messages,
      );
    }
    // Today is not finished, so it is counted live: rows from today's midnight (or from the start, if that is
    // later) until now.
    final from = since.isAfter(today) ? since : today;
    byDay[today] = await _liveCount(session, ids, from, today);

    final days = <DailyCount>[
      for (
        var day = firstDay;
        !day.isAfter(today);
        day = DateTime.utc(day.year, day.month, day.day + 1)
      )
        byDay[day] ??
            DailyCount(day: day, signUps: 0, listings: 0, messages: 0),
    ];
    return LifetimeActivity(
      collegeId: single?.id,
      collegeName: single?.name,
      countingSince: since,
      days: days,
      signUps: days.fold(0, (sum, d) => sum + d.signUps),
      listings: days.fold(0, (sum, d) => sum + d.listings),
      messages: days.fold(0, (sum, d) => sum + d.messages),
    );
  }

  Future<DailyCount> _liveCount(
    Session session,
    Set<int> collegeIds,
    DateTime from,
    DateTime today,
  ) async {
    // The IDs are numbers read from the college table, so writing them into the statement is safe.
    final colleges = collegeIds.join(', ');
    final rows = await session.db.unsafeQuery(
      'SELECT'
      ' (SELECT count(*) FROM student WHERE college_id IN ($colleges)'
      '   AND created_at >= @from::timestamp),'
      ' (SELECT count(*) FROM listing WHERE college_id IN ($colleges)'
      '   AND created_at >= @from::timestamp),'
      // Messages students wrote: a status line LCM wrote (kind status) is not one.
      ' (SELECT count(*) FROM message m JOIN conversation c'
      '   ON c.id = m.conversation_id WHERE c.college_id IN ($colleges)'
      "   AND m.created_at >= @from::timestamp AND m.kind = 'text')",
      parameters: QueryParameters.named({'from': _sqlTime(from)}),
    );
    final row = rows.first;
    return DailyCount(
      day: today,
      signUps: (row[0] as num).toInt(),
      listings: (row[1] as num).toInt(),
      messages: (row[2] as num).toInt(),
    );
  }

  // -------------------------------------------------------------------------------------------------------
  // Resetting
  // -------------------------------------------------------------------------------------------------------

  /// Empties the lifetime chart: the written days are deleted and counting starts again now, so only rows
  /// created from this moment on are counted. [typed] must be the words "reset activity".
  Future<void> reset(
    Session session, {
    required Student actor,
    required String typed,
  }) async {
    if (typed.trim().toLowerCase() != resetWords) {
      throw RuleFailure.invalid(
        'confirm',
        'Type "$resetWords" to empty the lifetime chart.',
      );
    }
    await session.db.transaction((tx) async {
      await session.db.unsafeExecute(_lockSql, transaction: tx);
      final removed = await ActivityDay.db.deleteWhere(
        session,
        where: (t) => Constant.bool(true),
        transaction: tx,
      );
      final now = clock().toUtc();
      await _settings.setInternal(
        session,
        countingSinceKey,
        now.toIso8601String(),
        tx: tx,
        updatedBy: actor.id,
      );
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'activity.reset',
        detail:
            'Reset the lifetime activity chart: removed ${removed.length} '
            'saved days; counting starts again now.',
      );
    });
    await DeveloperAlerts.tell(
      session,
      actor: actor,
      subject: 'reset the lifetime activity chart',
      what:
          'Reset the lifetime activity chart: the saved days were deleted '
          'and counting starts again now.',
    );
  }

  // -------------------------------------------------------------------------------------------------------

  static DateTime _dayOf(DateTime time) {
    final utc = time.toUtc();
    return DateTime.utc(utc.year, utc.month, utc.day);
  }

  /// A UTC time as text with no zone, the way Serverpod stores timestamps.
  static String _sqlTime(DateTime time) =>
      time.toUtc().toIso8601String().replaceFirst('Z', '');
}
