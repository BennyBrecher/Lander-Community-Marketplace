// The one SQL shape every list of service cards uses, and the code that turns one of its rows into a card. The
// Service Hub, its search, its spotlight and the Services tab of Bookmarks all read services the same way.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';

/// Selects the columns of a card: the service, its owner's username and, joined so a caller can match on it, its
/// category (c). A caller appends its own WHERE, ORDER BY and LIMIT.
const serviceCardSelect = '''
SELECT s.id, s.name, s.category_id, s.description, s.price_note, s.hours, s.area,
       s.owner_id, o.username, s.rating_sum, s.rating_count, s.status, s.created_at
FROM service s
JOIN student o ON o.id = s.owner_id
JOIN category c ON c.id = s.category_id
''';

/// Builds a card from one row of [serviceCardSelect].
ServiceCard serviceCardFromRow(DatabaseResultRow row) {
  final ratingCount = row[10] as int;
  return ServiceCard(
    id: row[0] as int,
    name: row[1] as String,
    categoryId: row[2] as int,
    description: row[3] as String,
    priceNote: row[4] as String?,
    hours: row[5] as String?,
    area: row[6] as String?,
    ownerId: row[7] as int,
    ownerUsername: row[8] as String,
    ratingAverage: ratingCount == 0 ? null : (row[9] as int) / ratingCount,
    ratingCount: ratingCount,
    status: ServiceStatus.fromJson(row[11] as String),
    createdAt: (row[12] as DateTime).toUtc(),
  );
}

/// The cards of [ids], keyed by id. Ids with no service are left out.
Future<Map<int, ServiceCard>> serviceCardsById(
  Session session,
  Iterable<int> ids, {
  Transaction? tx,
}) async {
  final wanted = ids.toSet().toList();
  if (wanted.isEmpty) return const {};
  final rows = await session.db.unsafeQuery(
    '$serviceCardSelect WHERE s.id = ANY(@ids)',
    parameters: QueryParameters.named({'ids': wanted}),
    transaction: tx,
  );
  return {
    for (final card in rows.map(serviceCardFromRow)) card.id: card,
  };
}
