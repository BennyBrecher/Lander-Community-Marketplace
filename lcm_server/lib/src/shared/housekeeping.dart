// What the steps of the hourly clean-up share (shared/housekeeper.dart is the timer that runs them): the one way
// a step runs its work "for real or count only", where its lines go, and how it writes a time into SQL. Each step
// itself is a method of the module that owns the rows it deletes.
import 'dart:io';

import 'package:serverpod/serverpod.dart';

abstract final class Housekeeping {
  /// Where the clean-up's lines go, and the start's line about majors (shared/schema_extras.dart): the server's
  /// standard output, and its standard error for a failure. A test replaces them to read the lines.
  static void Function(String line) say = _toStdout;
  static void Function(String line) complain = _toStderr;

  static void _toStdout(String line) => stdout.writeln(line);
  static void _toStderr(String line) => stderr.writeln(line);

  /// Runs [work] in a transaction of its own and returns its answer. With [countOnly] the transaction is rolled
  /// back once [work] has finished, the way the dashboard's delete preview is: every query, lock, check and
  /// delete of a real run happened, so the count is the real one, and no table is left changed. A count can
  /// therefore never disagree with the delete it stands for, and a foreign key the delete forgot fails the count
  /// first.
  static Future<T> inTransaction<T>(
    Session session, {
    required bool countOnly,
    required Future<T> Function(Transaction tx) work,
  }) async {
    if (!countOnly) return session.db.transaction(work);
    late final T counted;
    try {
      await session.db.transaction<void>((tx) async {
        counted = await work(tx);
        throw const _CountedOnly();
      });
    } on _CountedOnly {
      // Rolled back, as intended.
    }
    return counted;
  }

  /// The line for one row a step could not delete: [what] it is, its id, and the error's type. Never the error's
  /// text (a database error can quote the values of the failed statement), and never a title or a name.
  static void rowFailed(String what, int id, Object error) => complain(
    'LCM housekeeper: $what $id was not deleted: ${error.runtimeType}.',
  );

  /// A time as SQL text in UTC with no zone, matching how Serverpod stores timestamps; cast with ::timestamp.
  static String sqlTime(DateTime at) =>
      at.toUtc().toIso8601String().replaceFirst('Z', '');
}

/// Thrown by [Housekeeping.inTransaction] to roll a count back.
class _CountedOnly implements Exception {
  const _CountedOnly();
}
