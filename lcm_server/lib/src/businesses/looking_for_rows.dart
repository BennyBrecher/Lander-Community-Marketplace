// The one SQL shape every list of Looking For cards uses, the code that turns one of its rows into a card, and the
// expiry rule every read obeys.
//
// Expiry without a worker: a post is open for 30 days from posting or its last renewal (SDD 5.5). There is no
// background sweep yet, so every read counts an open post whose expires_at has passed as expired ([isOpenNow]),
// and the board and Account lists first mark such rows expired with one statement ([sweepExpired]).
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';

/// How long a post stays on the Bounty Board after posting or renewal.
const requestLifetime = Duration(days: 30);

/// True while [post] takes claims: open, and its expiry still ahead of [now].
bool isOpenNow(LookingForPost post, DateTime now) =>
    post.status == LookingForStatus.open && post.expiresAt.isAfter(now);

/// A time as SQL text in UTC with no zone, matching how Serverpod stores timestamps; cast with ::timestamp.
String sqlTime(DateTime at) =>
    at.toUtc().toIso8601String().replaceFirst('Z', '');

/// Marks every open post whose expiry has passed as expired. One statement over the (status, expires_at) index;
/// a settled or already expired row is never touched. Returns how many rows it marked.
Future<int> sweepExpired(Session session, {Transaction? tx}) =>
    session.db.unsafeExecute(
      "UPDATE looking_for_post SET status = 'expired' "
      "WHERE status = 'open' AND expires_at <= @now::timestamp",
      parameters: QueryParameters.named({
        'now': sqlTime(DateTime.now()),
      }),
      transaction: tx,
    );

/// The students of the college [collegeId] who have at least one request that is open now (status open, expiry
/// still ahead) in the category whose fixed key is [categorySlug], each once, in id order. Closed accounts are left
/// out. The hefker meals' notice reads it: a student with an open request in Meals is told when a meal is given
/// (meals/meal_alerts.dart).
Future<List<int>> openRequestersIn(
  Session session, {
  required int collegeId,
  required String categorySlug,
  Transaction? tx,
}) async {
  final rows = await session.db.unsafeQuery(
    'SELECT DISTINCT p.requester_id FROM looking_for_post p '
    'JOIN category c ON c.id = p.category_id '
    'JOIN student s ON s.id = p.requester_id '
    "WHERE p.college_id = @college AND c.slug = @slug AND p.status = 'open' "
    'AND p.expires_at > @now::timestamp AND s.deleted_at IS NULL '
    'ORDER BY p.requester_id',
    parameters: QueryParameters.named({
      'college': collegeId,
      'slug': categorySlug,
      'now': sqlTime(DateTime.now()),
    }),
    transaction: tx,
  );
  return [for (final row in rows) row[0] as int];
}

/// Selects the columns of a card: the post, its category's board, its requester's username and how many claims
/// it has. A caller appends its own WHERE, ORDER BY and LIMIT.
const requestCardSelect = '''
SELECT p.id, p.title, p.details, p.budget_cents, p.category_id, c.kind, p.requester_id, r.username, p.status,
       (SELECT count(*) FROM bounty_claim b WHERE b.post_id = p.id) AS claims, p.created_at, p.expires_at
FROM looking_for_post p
JOIN category c ON c.id = p.category_id
JOIN student r ON r.id = p.requester_id
''';

/// Builds a card from one row of [requestCardSelect]. No budget is shown as 0 ("hoping for free"), and an open
/// post past its expiry as expired.
RequestCard requestCardFromRow(DatabaseResultRow row, DateTime now) {
  final expiresAt = (row[11] as DateTime).toUtc();
  var status = LookingForStatus.fromJson(row[8] as String);
  if (status == LookingForStatus.open && !expiresAt.isAfter(now)) {
    status = LookingForStatus.expired;
  }
  return RequestCard(
    id: row[0] as int,
    title: row[1] as String,
    details: row[2] as String,
    budgetCents: (row[3] as int?) ?? 0,
    categoryId: row[4] as int,
    categoryKind: CategoryKind.fromJson(row[5] as String),
    requesterId: row[6] as int,
    requesterUsername: row[7] as String,
    status: status,
    claimCount: (row[9] as num).toInt(),
    createdAt: (row[10] as DateTime).toUtc(),
    expiresAt: expiresAt,
  );
}

/// The card of the post [id], or null when there is none.
Future<RequestCard?> requestCardById(
  Session session,
  int id, {
  Transaction? tx,
}) async {
  final rows = await session.db.unsafeQuery(
    '$requestCardSelect WHERE p.id = @id',
    parameters: QueryParameters.named({'id': id}),
    transaction: tx,
  );
  if (rows.isEmpty) return null;
  return requestCardFromRow(rows.first, DateTime.now().toUtc());
}
