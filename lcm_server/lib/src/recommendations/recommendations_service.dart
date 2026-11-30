// The Recommendations module's scoring: each action on a listing adds points to that listing's category for
// the student, and old points fade (SDD 4.7, table T-scoring). It owns user_category_interest and listing_view.
// The recommended row itself (recommendedListings) is not built yet.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';

/// Points per action (SDD table T-scoring).
const viewPoints = 1.0;
const bookmarkPoints = 3.0;
const conversationPoints = 4.0;
const bidPoints = 5.0;

/// A score halves every 30 days.
const _halfLife = Duration(days: 30);

class RecommendationsService {
  const RecommendationsService();

  /// Adds [points] to the student's interest in a category, in the same transaction as the action that earned
  /// them. Before adding, the stored score is faded for the time since it last changed, so interests can move.
  ///
  /// It is one statement on purpose. "Insert the row, or if it is already there update it" as a single
  /// INSERT ... ON CONFLICT cannot be split by another request, so two actions by the same student at the
  /// same moment both count instead of one of them failing.
  Future<void> addPoints(
    Session session,
    Transaction tx, {
    required int studentId,
    required int categoryId,
    required double points,
  }) async {
    await session.db.unsafeExecute(
      '''
INSERT INTO user_category_interest
  (student_id, category_id, score, updated_at, created_at)
VALUES (@student, @category, @points, @now::timestamp, @now::timestamp)
ON CONFLICT (student_id, category_id) DO UPDATE SET
  score = user_category_interest.score
    * power(0.5::double precision,
        GREATEST(EXTRACT(EPOCH FROM
          (@now::timestamp - user_category_interest.updated_at)), 0)::double precision
        / @halfLifeSeconds::double precision)
    + EXCLUDED.score,
  updated_at = EXCLUDED.updated_at
''',
      parameters: QueryParameters.named({
        'student': studentId,
        'category': categoryId,
        'points': points,
        // The time travels as text in UTC with no zone, matching how Serverpod stores timestamps.
        'now': DateTime.now().toUtc().toIso8601String().replaceFirst('Z', ''),
        'halfLifeSeconds': _halfLife.inSeconds,
      }),
      transaction: tx,
    );
  }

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
      await addPoints(
        session,
        tx,
        studentId: studentId,
        categoryId: categoryId,
        points: viewPoints,
      );
    });
  }
}
