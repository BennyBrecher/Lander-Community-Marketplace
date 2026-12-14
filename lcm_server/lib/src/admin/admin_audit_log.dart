// The dashboard's own log: one line per write, saved in the same transaction as the write itself, so a
// change and its line are kept together or not at all.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';

class AdminAuditLog {
  const AdminAuditLog();

  /// Saves one line. [detail] is one short plain sentence. It never holds an email address or message text:
  /// name a student by username, a listing by its title.
  Future<void> record(
    Session session, {
    Transaction? tx,
    required Student actor,
    required String action,
    String? targetKind,
    int? targetId,
    int? collegeId,
    String? detail,
  }) => AdminAudit.db.insertRow(
    session,
    AdminAudit(
      actorId: actor.id!,
      actorName: actor.username,
      action: action,
      targetKind: targetKind,
      targetId: targetId,
      collegeId: collegeId,
      detail: detail,
    ),
    transaction: tx,
  );

  /// The newest 50 lines, or the 50 before [beforeId].
  Future<List<AuditEntry>> page(Session session, {int? beforeId}) async {
    final rows = await AdminAudit.db.find(
      session,
      where: beforeId == null ? null : (t) => t.id < beforeId,
      orderBy: (t) => t.id.desc(),
      limit: 50,
    );
    final collegeIds = {
      for (final row in rows)
        if (row.collegeId != null) row.collegeId!,
    };
    final colleges = collegeIds.isEmpty
        ? <College>[]
        : await College.db.find(session, where: (t) => t.id.inSet(collegeIds));
    final names = {for (final college in colleges) college.id!: college.name};
    return [
      for (final row in rows)
        AuditEntry(
          id: row.id!,
          at: row.createdAt,
          actorName: row.actorName,
          action: row.action,
          targetKind: row.targetKind,
          targetId: row.targetId,
          collegeName: names[row.collegeId],
          detail: row.detail,
        ),
    ];
  }
}
