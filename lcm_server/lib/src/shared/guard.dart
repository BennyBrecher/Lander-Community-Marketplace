// The wrapper every endpoint method runs inside: a refused rule becomes its outcome, and anything unexpected
// becomes temporary_failure with one log line (SDD 6.3). And its twin for a stream, which has no outcome to
// return: a refusal ends the stream with an LcmFailure. And the wrapper for work that follows a commit.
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

/// Runs one piece of work that follows a commit (an event, a push). A failure is logged by its type and
/// never reaches the caller: what was saved stays saved, and the answer stays the answer.
Future<void> afterCommit(
  Session session,
  String what,
  Future<void> Function() work,
) async {
  try {
    await work();
  } catch (error, stackTrace) {
    session.log(
      '$what failed: ${error.runtimeType}',
      level: LogLevel.error,
      stackTrace: stackTrace,
    );
  }
}

/// The checks a stream runs before it starts, and the body of a call that answers with a bare list. Neither can
/// return an outcome, so a refusal ends it with an LcmFailure the app can read; anything unexpected becomes
/// temporary_failure, as everywhere else.
Future<T> orFail<T>(
  Session session,
  String operation,
  Future<T> Function() checks,
) async {
  try {
    return await checks();
  } on RuleFailure catch (failure) {
    throw LcmFailure(
      code: failure.outcome.code,
      reason: failure.outcome.reason ?? Reasons.notAllowedHere,
    );
  } catch (error, stackTrace) {
    session.log(
      '$operation failed: ${error.runtimeType}',
      level: LogLevel.error,
      stackTrace: stackTrace,
    );
    throw LcmFailure(
      code: OutcomeCode.temporary_failure,
      reason: Reasons.didNotGoThrough,
    );
  }
}
