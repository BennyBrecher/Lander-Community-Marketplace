// The Requests module: remembers each retryable write's request ID and its first outcome, and replays that
// outcome on a retry (SDD 6.1, Request IDs). It owns the idempotency_record table.
import 'dart:convert';

import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../shared/rule_failure.dart';

/// How long a request ID is remembered.
const requestMemory = Duration(hours: 24);

/// The longest request ID accepted. The app sends a UUID (36 characters).
const maxRequestIdLength = 100;

class RequestsService {
  const RequestsService();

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
    final expired = record.createdAt.isBefore(
      DateTime.now().toUtc().subtract(requestMemory),
    );
    if (expired) {
      await IdempotencyRecord.db.deleteRow(session, record, transaction: tx);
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
    final expired = record.createdAt.isBefore(
      DateTime.now().toUtc().subtract(requestMemory),
    );
    return expired ? null : jsonDecode(record.result) as Map<String, dynamic>;
  }
}
