// The Requests module: remembers each retryable write's request ID and its first outcome, and replays that
// outcome on a retry (SDD 6.1, Request IDs). It owns the idempotency_record table.
import 'dart:convert';

import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../shared/housekeeping.dart';
import '../shared/rule_failure.dart';

/// How long a request ID is remembered. [RequestsService.find] answers from a record until it is this old, and
/// the hourly clean-up ([RequestsService.sweepOld]) deletes only records older than this.
const requestMemory = Duration(hours: 24);

/// The longest request ID accepted. The app sends a UUID (36 characters).
const maxRequestIdLength = 100;

class RequestsService {
  const RequestsService();

  /// The clock a record's age is measured by; a test replaces it.
  static DateTime Function() clock = DateTime.now;

  /// The moment before which a record is too old to answer from.
  static DateTime _tooOldBefore() => clock().toUtc().subtract(requestMemory);

  /// Refuses a missing or oversized request ID before anything is saved.
  void checkRequestId(String requestId) {
    if (requestId.trim().isEmpty || requestId.length > maxRequestIdLength) {
      throw RuleFailure.invalid('requestId', 'A request ID is required.');
    }
  }

  /// The outcome stored the first time this student ran [operation] with [requestId] in the last 24 hours, as
  /// JSON, or null if this is the first time. A record older than 24 hours is removed so the ID can be reused.
  Future<Map<String, dynamic>?> find(
    Session session,
    Transaction tx, {
    required int studentId,
    required String operation,
    required String requestId,
  }) async {
    final record = await IdempotencyRecord.db.findFirstRow(
      session,
      where: (t) =>
          t.studentId.equals(studentId) &
          t.operation.equals(operation) &
          t.requestId.equals(requestId),
      transaction: tx,
    );
    if (record == null) return null;
    if (record.createdAt.isBefore(_tooOldBefore())) {
      // deleteWhere, not deleteRow: the hourly clean-up may have removed this record since it was read, and
      // deleteRow throws when its row is already gone. The student's write must not fail over that.
      await IdempotencyRecord.db.deleteWhere(
        session,
        where: (t) => t.id.equals(record.id!),
        transaction: tx,
        noReturn: true,
      );
      return null;
    }
    return jsonDecode(record.result) as Map<String, dynamic>;
  }

  /// Stores the first outcome, in the same transaction as the write it describes. If two copies of the same
  /// request run at once, the unique key (student, operation, request ID) lets only one of them commit.
  Future<void> store(
    Session session,
    Transaction tx, {
    required int studentId,
    required String operation,
    required String requestId,
    required Map<String, dynamic> result,
  }) async {
    await IdempotencyRecord.db.insertRow(
      session,
      IdempotencyRecord(
        studentId: studentId,
        operation: operation,
        requestId: requestId,
        result: jsonEncode(result),
      ),
      transaction: tx,
    );
  }

  /// Reads a stored outcome outside any transaction: used after a write lost the race described in [store].
  /// A record older than 24 hours is ignored, as [find] ignores it, but not deleted here: a failed transaction
  /// puts back a record [find] had just removed as too old, and that old answer must not be replayed.
  Future<Map<String, dynamic>?> findCommitted(
    Session session, {
    required int studentId,
    required String operation,
    required String requestId,
  }) async {
    final record = await IdempotencyRecord.db.findFirstRow(
      session,
      where: (t) =>
          t.studentId.equals(studentId) &
          t.operation.equals(operation) &
          t.requestId.equals(requestId),
    );
    if (record == null) return null;
    final expired = record.createdAt.isBefore(_tooOldBefore());
    return expired ? null : jsonDecode(record.result) as Map<String, dynamic>;
  }

  // ---------------------------------------------------------------------------------------------------------
  // The hourly clean-up (shared/housekeeper.dart)
  // ---------------------------------------------------------------------------------------------------------

  /// Deletes the records older than [requestMemory], oldest first, [batch] rows a statement and [limit] rows a
  /// call at most, and returns how many went. A stored answer holds the whole first outcome, and for a chat
  /// message that is the message's text, so an old record is not only clutter: it is a copy of a message that
  /// outlives its chat. With [countOnly] nothing is deleted and the answer is how many would go.
  ///
  /// "Older" is the same strict comparison [find] makes, against a moment read once before the first statement,
  /// so a record [find] would still answer from is never deleted. The rows are never read into the server's
  /// memory: the delete is one SQL statement a batch, and it answers with a count.
  Future<int> sweepOld(
    Session session, {
    bool countOnly = false,
    int batch = 2000,
    int limit = 20000,
  }) async {
    final parameters = <String, Object?>{
      'before': Housekeeping.sqlTime(_tooOldBefore()),
    };
    if (countOnly) {
      // The same rows the batches below would take: the oldest [limit] of them, counted and left alone.
      final rows = await session.db.unsafeQuery(
        'SELECT count(*) FROM (SELECT 1 FROM idempotency_record '
        'WHERE created_at < @before::timestamp LIMIT @limit) AS old',
        parameters: QueryParameters.named({...parameters, 'limit': limit}),
      );
      return (rows.first[0] as num).toInt();
    }
    var deleted = 0;
    while (deleted < limit) {
      final size = limit - deleted < batch ? limit - deleted : batch;
      // By id, so each statement takes the next rows in line and holds its locks only as long as one batch.
      final gone = await session.db.unsafeExecute(
        'DELETE FROM idempotency_record WHERE id IN ('
        'SELECT id FROM idempotency_record '
        'WHERE created_at < @before::timestamp ORDER BY id LIMIT @size)',
        parameters: QueryParameters.named({...parameters, 'size': size}),
      );
      deleted += gone;
      if (gone < size) break;
    }
    return deleted;
  }
}
