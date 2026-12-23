// A refused action. A service throws one when a rule says no; the endpoint turns it into the outcome the app shows.
import '../generated/protocol.dart';

/// The sentences every screen shows for the same outcome (SDD table T-outcomes).
abstract final class Reasons {
  static const signInNeeded = 'Sign in to do this.';
  static const onboardingNeeded = 'Finish setting up your profile to do this.';
  static const notAllowedHere = "You can't do that here.";
  static const didNotGoThrough = "Didn't go through.";
  static const tooManyRequests = 'Too many requests; try again in a minute.';
  static const staffInviteExpired =
      'This invitation has expired. Ask a developer to send it again.';
  static const staffInviteWithdrawn = 'This invitation was withdrawn.';
}

/// Thrown by a service when a marketplace rule refuses the request. It is not a crash: it carries the outcome
/// (forbidden, invalid_input, temporary_failure) and the sentence for the student.
class RuleFailure implements Exception {
  RuleFailure(this.outcome);

  /// Signed in, but not allowed: not onboarded, not the owner, not a participant.
  RuleFailure.forbidden([String reason = Reasons.notAllowedHere])
    : outcome = Outcome(code: OutcomeCode.forbidden, reason: reason);

  /// One entry is wrong; [field] names it so the form can mark it.
  RuleFailure.invalid(String field, String reason)
    : outcome = Outcome(
        code: OutcomeCode.invalid_input,
        reason: reason,
        field: field,
      );

  /// Not saved for a passing reason (a rate limit); the app offers Retry.
  RuleFailure.temporary([String reason = Reasons.didNotGoThrough])
    : outcome = Outcome(code: OutcomeCode.temporary_failure, reason: reason);

  final Outcome outcome;

  @override
  String toString() => 'RuleFailure(${outcome.code.name})';
}

/// The outcome of a write or read that worked.
Outcome successOutcome() => Outcome(code: OutcomeCode.success);
