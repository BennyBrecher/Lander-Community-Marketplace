// Counts each student's recent calls so nobody floods LCM: 60 searches, 30 messages and 10 bid attempts a minute
// (SDD 6.1), and 20 meal writes (giving, taking back, claiming, releasing: each claim and release writes a line
// into a chat and tells the giver), and 30 asks for the recommended row (Home asks each time it comes to the front, so
// it has an allowance of its own and never spends the searches). Over a limit, the outcome is temporary_failure.
import 'rule_failure.dart';

/// The kinds of call that are limited, each with its allowance per minute.
enum RateLimitKind {
  search(60),
  message(30),
  bid(10),
  meal(20),
  recommended(30);

  const RateLimitKind(this.perMinute);

  final int perMinute;
}

/// Remembers, per student and kind, the times of the calls made in the last minute.
///
/// The counts live in this process's memory. That is right while LCM runs one Serverpod process (SDD decision
/// D5); a second process would count separately, so the counts move to Redis when that process is added, which
/// is also when the SDD adds Redis.
class RateLimiter {
  RateLimiter({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  /// The one limiter the endpoints share.
  static RateLimiter instance = RateLimiter();

  final DateTime Function() _clock;
  final Map<(int, RateLimitKind), List<DateTime>> _calls = {};

  /// Records one call by [studentId], or throws the temporary_failure refusal if the last minute is already full.
  void check(int studentId, RateLimitKind kind) {
    final now = _clock();
    final windowStart = now.subtract(const Duration(minutes: 1));
    final calls = _calls.putIfAbsent((studentId, kind), () => []);
    calls.removeWhere((time) => !time.isAfter(windowStart));
    if (calls.length >= kind.perMinute) {
      throw RuleFailure.temporary(Reasons.tooManyRequests);
    }
    calls.add(now);
    if (_calls.length > 5000) _dropIdleStudents(windowStart);
  }

  /// Forgets students with no call in the last minute, so the map cannot grow without end.
  void _dropIdleStudents(DateTime windowStart) {
    _calls.removeWhere(
      (_, calls) => calls.every((time) => !time.isAfter(windowStart)),
    );
  }
}
