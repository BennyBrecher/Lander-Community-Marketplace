// The Recommendations module's scoring: each action a student takes adds points to a category for that
// student, and old points fade (SDD 4.7, table T-scoring). It owns user_category_interest, listing_view,
// service_view and looking_for_view.
//
// Every action that earns points, and where the points are awarded. An action whose feature is not on the
// server yet has its method ready here, so the feature adds one line inside its own transaction the day it
// is built.
//
//   Action                                     Points  Awarded by                             Today
//   Open a listing                             1       recordView, from getListing            live
//   Start a chat about a listing               4       Messaging, through the chat's context  live
//   Start a chat about a service               4       the same (ServiceContexts)             live
//   Answer a Looking For post (the claim chat) 4       the same (LookingForContexts)          live (claimRequest)
//   Bookmark a listing or a service            3       recordBookmark, from setBookmark       live
//   Place an accepted bid                      5       placeBid, through addPointsWith        live
//   Post a Looking For request                 5       recordRequestPost, from createRequest  live
//   Open a service                             1       recordServiceView, from getService     live
//   Open a Looking For post                    1       recordRequestView, from getRequest     live
//
// A claim that goes into a chat the student already had about the post adds no chat points: points come only
// with a new conversation (MessagingService.startLocked).
//
// Hefker meals earn nothing on purpose: a claimed dinner every night would drown out every other interest.
//
// What reads the scores: the recommended row on Home (interest_strategy.dart) and the order of equally good search
// results (listings/listing_search.dart). Both fade them with [fadedScoreSql], as every write here does.
//
// The points and the fading speed are rules a developer can change on the dashboard's Rules page
// (settings/settings_registry.dart). The numbers below are their defaults; the code reads the live values.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_service.dart';
import '../shared/housekeeping.dart';

/// Points per action by default (SDD table T-scoring; requestPostPoints was added 2026-12-09).
const viewPoints = 1.0;
const bookmarkPoints = 3.0;
const conversationPoints = 4.0;
const bidPoints = 5.0;
const requestPostPoints = 5.0;

/// By default a score halves every 30 days.
const defaultInterestHalfLife = Duration(days: 30);

/// How many whole UTC days of listing views are kept besides today's (SDD T-retention: a listing view record is
/// deleted after two days). A view row has one use, to stop a second point for the same listing on the same day,
/// so an old one decides nothing.
const listingViewDaysKept = 2;

/// The stored score faded for the time since it last changed, as SQL. Writing and reading both use this one
/// piece, so the two can never disagree. It reads the named parameters @now and @halfLifeSeconds, and the table by
/// its own name, so a query that uses it gives user_category_interest no alias.
///
/// It counts at most 100 halvings. That is as good as nothing left, and without the limit a score untouched for some
/// three years on a half-life of one day would be a number too small for PostgreSQL, which then fails the query.
const fadedScoreSql = '''
user_category_interest.score
    * power(0.5::double precision,
        LEAST(GREATEST(EXTRACT(EPOCH FROM
          (@now::timestamp - user_category_interest.updated_at)), 0)::double precision
        / @halfLifeSeconds::double precision, 100))''';

/// One of a student's interests as it stands now: the category and its faded score.
typedef CategoryInterest = ({int categoryId, double score});

/// What one action earns by the Rules page: its points, and the half-life in seconds that fades the older ones.
/// Read it BEFORE the transaction of the action opens and hand it in. A settings read needs a connection of its
/// own, and ten students acting at once would each hold one of the pool's ten and wait for another.
typedef PointsRule = ({double points, int halfLifeSeconds});

class RecommendationsService {
  const RecommendationsService();

  static const _settings = SettingsService();

  /// The half-life in force, in seconds, for [fadedScoreSql]. A settings read, so never inside a transaction.
  Future<int> halfLifeSecondsNow(Session session) async =>
      (await _settings.days(
        session,
        SettingKeys.interestHalfLifeDays,
      )).inSeconds;

  /// The time travels as text in UTC with no zone, matching how Serverpod stores timestamps.
  static String _now() =>
      DateTime.now().toUtc().toIso8601String().replaceFirst('Z', '');

  /// Adds [points] to the student's interest in a category, in the same transaction as the action that earned
  /// them. Before adding, the stored score is faded for the time since it last changed, so interests can move.
  /// The half-life is handed in because no setting is read inside a transaction (see [PointsRule]).
  ///
  /// It is one statement on purpose. "Insert the row, or if it is already there update it" as a single
  /// INSERT ... ON CONFLICT cannot be split by another request, so two actions by the same student at the
  /// same moment both count instead of one of them failing.
  Future<void> addPointsWith(
    Session session,
    Transaction tx, {
    required int studentId,
    required int categoryId,
    required double points,
    required int halfLifeSeconds,
  }) async {
    await session.db.unsafeExecute(
      '''
INSERT INTO user_category_interest
  (student_id, category_id, score, updated_at, created_at)
VALUES (@student, @category, @points, @now::timestamp, @now::timestamp)
ON CONFLICT (student_id, category_id) DO UPDATE SET
  score = $fadedScoreSql
    + EXCLUDED.score,
  updated_at = EXCLUDED.updated_at
''',
      parameters: QueryParameters.named({
        'student': studentId,
        'category': categoryId,
        'points': points,
        'now': _now(),
        'halfLifeSeconds': halfLifeSeconds,
      }),
      transaction: tx,
    );
  }

  // What each action earns now. Every one of these is read before the action's transaction opens.

  /// An accepted bid.
  Future<PointsRule> bidRulesNow(Session session) =>
      _rulesNow(session, SettingKeys.bidPoints);

  /// A new chat (MessagingService.startLocked).
  Future<PointsRule> conversationRulesNow(Session session) =>
      _rulesNow(session, SettingKeys.conversationPoints);

  /// A new bookmark ([recordBookmark]).
  Future<PointsRule> bookmarkRulesNow(Session session) =>
      _rulesNow(session, SettingKeys.bookmarkPoints);

  /// A posted Looking For request ([recordRequestPost]).
  Future<PointsRule> requestPostRulesNow(Session session) =>
      _rulesNow(session, SettingKeys.requestPostPoints);

  Future<PointsRule> _rulesNow(Session session, String pointsKey) async => (
    points: await _settings.decimal(session, pointsKey),
    halfLifeSeconds: await halfLifeSecondsNow(session),
  );

  /// Records that a student opened a listing. A view scores at most once per listing a day, so the day's row is
  /// inserted first and the point is added only when that row is new.
  Future<void> recordView(
    Session session, {
    required int studentId,
    required int listingId,
    required int categoryId,
  }) async {
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final points = await _settings.decimal(session, SettingKeys.viewPoints);
    // Read before the transaction: no setting is read while one is open.
    final halfLifeSeconds = await halfLifeSecondsNow(session);
    await session.db.transaction((tx) async {
      final inserted = await ListingView.db.insert(
        session,
        [
          ListingView(
            studentId: studentId,
            listingId: listingId,
            viewedOn: today,
          ),
        ],
        transaction: tx,
        ignoreConflicts: true,
      );
      if (inserted.isEmpty) return;
      await addPointsWith(
        session,
        tx,
        studentId: studentId,
        categoryId: categoryId,
        points: points,
        halfLifeSeconds: halfLifeSeconds,
      );
    });
  }

  /// Records that a student opened a service: the same once-a-day rule as [recordView], in service_view. The
  /// day's row is inserted first and the point is added only when that row is new. Returns whether it was new.
  /// The owner's dashboard counts these rows as the service's views.
  /// getService calls it the way getListing calls [recordView].
  Future<bool> recordServiceView(
    Session session, {
    required int studentId,
    required int serviceId,
    required int categoryId,
  }) async {
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final points = await _settings.decimal(session, SettingKeys.viewPoints);
    // Read before the transaction: no setting is read while one is open.
    final halfLifeSeconds = await halfLifeSecondsNow(session);
    return session.db.transaction((tx) async {
      final inserted = await ServiceView.db.insert(
        session,
        [
          ServiceView(
            studentId: studentId,
            serviceId: serviceId,
            viewedOn: today,
          ),
        ],
        transaction: tx,
        ignoreConflicts: true,
      );
      if (inserted.isEmpty) return false;
      await addPointsWith(
        session,
        tx,
        studentId: studentId,
        categoryId: categoryId,
        points: points,
        halfLifeSeconds: halfLifeSeconds,
      );
      return true;
    });
  }

  /// Records that a student opened a Looking For post: the same once-a-day rule as [recordView], in
  /// looking_for_view. The day's row is inserted first and the point is added only when that row is new. Returns
  /// whether it was new. getRequest calls it for an open post that is not the caller's own.
  Future<bool> recordRequestView(
    Session session, {
    required int studentId,
    required int postId,
    required int categoryId,
  }) async {
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final points = await _settings.decimal(session, SettingKeys.viewPoints);
    // Read before the transaction: no setting is read while one is open.
    final halfLifeSeconds = await halfLifeSecondsNow(session);
    return session.db.transaction((tx) async {
      final inserted = await LookingForView.db.insert(
        session,
        [LookingForView(studentId: studentId, postId: postId, viewedOn: today)],
        transaction: tx,
        ignoreConflicts: true,
      );
      if (inserted.isEmpty) return false;
      await addPointsWith(
        session,
        tx,
        studentId: studentId,
        categoryId: categoryId,
        points: points,
        halfLifeSeconds: halfLifeSeconds,
      );
      return true;
    });
  }

  /// A bookmark was saved (SDD T-scoring: +3, once per listing). Call it inside the transaction that inserts
  /// the bookmark row, and only when that row is new, so pressing the bookmark twice scores once.
  /// [categoryId] is the category of the listing or service that was bookmarked; [rules] is [bookmarkRulesNow].
  Future<void> recordBookmark(
    Session session,
    Transaction tx, {
    required int studentId,
    required int categoryId,
    required PointsRule rules,
  }) => addPointsWith(
    session,
    tx,
    studentId: studentId,
    categoryId: categoryId,
    points: rules.points,
    halfLifeSeconds: rules.halfLifeSeconds,
  );

  /// A Looking For request was posted: the student said in words what they want, which is as strong a sign
  /// of interest as a bid. Call it inside the transaction that saves the post. [categoryId] is the post's;
  /// [rules] is [requestPostRulesNow].
  Future<void> recordRequestPost(
    Session session,
    Transaction tx, {
    required int studentId,
    required int categoryId,
    required PointsRule rules,
  }) => addPointsWith(
    session,
    tx,
    studentId: studentId,
    categoryId: categoryId,
    points: rules.points,
    halfLifeSeconds: rules.halfLifeSeconds,
  );

  /// The student's strongest interests as they stand NOW, best first, at most [limit].
  ///
  /// A stored score is only faded when points are added to it, so a row nobody touched for two months still
  /// holds its old number. Reading it as stored would let that old burst outrank what the student did this
  /// week. So every score is faded here for the time since it last changed, and the faded numbers are the
  /// ones compared and returned.
  Future<List<CategoryInterest>> topCategories(
    Session session, {
    required int studentId,
    int limit = 5,
  }) async {
    final halfLifeSeconds = await halfLifeSecondsNow(session);
    final rows = await session.db.unsafeQuery(
      'SELECT category_id, $fadedScoreSql AS faded '
      'FROM user_category_interest '
      'WHERE student_id = @student '
      // The category breaks a tie, so the order is always the same.
      'ORDER BY faded DESC, category_id ASC '
      'LIMIT ${limit.clamp(1, 50)}',
      parameters: QueryParameters.named({
        'student': studentId,
        'now': _now(),
        'halfLifeSeconds': halfLifeSeconds,
      }),
    );
    return [
      for (final row in rows)
        (categoryId: row[0] as int, score: (row[1] as num).toDouble()),
    ];
  }

  // ---------------------------------------------------------------------------------------------------------
  // The hourly clean-up (shared/housekeeper.dart)
  // ---------------------------------------------------------------------------------------------------------

  /// Deletes the listing views of UTC days before the day [listingViewDaysKept] days ago, and returns how many
  /// went. Today's rows always stay, and so do the two days' before: without today's, a second visit would score
  /// again. The interest scores are stored apart (user_category_interest) and do not change. With [countOnly]
  /// nothing is deleted and the answer is how many would go.
  ///
  /// Only listing_view. A service's views and a Looking For post's are kept as long as their service or post:
  /// the owner's dashboard counts all-time views from those rows.
  ///
  /// [now] is for tests; the days are UTC days, the same days [recordView] stores.
  Future<int> sweepListingViews(
    Session session, {
    bool countOnly = false,
    DateTime? now,
  }) async {
    final at = (now ?? DateTime.now()).toUtc();
    final firstKept = DateTime.utc(
      at.year,
      at.month,
      at.day,
    ).subtract(const Duration(days: listingViewDaysKept));
    final where = QueryParameters.named({
      'firstKept': Housekeeping.sqlTime(firstKept),
    });
    if (countOnly) {
      final rows = await session.db.unsafeQuery(
        'SELECT count(*) FROM listing_view '
        'WHERE viewed_on < @firstKept::timestamp',
        parameters: where,
      );
      return (rows.first[0] as num).toInt();
    }
    return session.db.unsafeExecute(
      'DELETE FROM listing_view WHERE viewed_on < @firstKept::timestamp',
      parameters: where,
    );
  }
}
