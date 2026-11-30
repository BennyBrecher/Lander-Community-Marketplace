// The wrapper every endpoint method runs inside: a refused rule becomes its outcome, and anything unexpected
// becomes temporary_failure with one log line (SDD 6.3).
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import 'rule_failure.dart';

/// Runs [body]. If a rule refuses, [onFailure] builds the endpoint's answer from the refusal's outcome. If
/// anything else goes wrong, the app is told "Didn't go through" and the log keeps the operation name, the
/// request ID and the kind of error. The log never gets the error's own text, because a database error can
/// quote the values of the failed statement, and those values can be a student's message.
Future<T> guard<T>(
  Session session,
  String operation, {
  String? requestId,
  required T Function(Outcome outcome) onFailure,
  required Future<T> Function() body,
}) async {
  try {
    return await body();
  } on RuleFailure catch (failure) {
    return onFailure(failure.outcome);
  } catch (error, stackTrace) {
    session.log(
      '$operation failed${requestId == null ? '' : ' (request $requestId)'}: '
      '${error.runtimeType}',
      level: LogLevel.error,
      stackTrace: stackTrace,
    );
    return onFailure(
      Outcome(
        code: OutcomeCode.temporary_failure,
        reason: Reasons.didNotGoThrough,
      ),
    );
  }
}
