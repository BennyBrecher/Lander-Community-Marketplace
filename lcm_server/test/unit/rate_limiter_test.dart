// The rate limiter: the allowance per minute, per student and per kind of call.
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/shared/rate_limiter.dart';
import 'package:lcm_server/src/shared/rule_failure.dart';
import 'package:test/test.dart';

void main() {
  group('Given a student who has sent 30 messages in the last minute', () {
    late DateTime now;
    late RateLimiter limiter;

    setUp(() {
      now = DateTime.utc(2026, 11, 30, 9);
      limiter = RateLimiter(clock: () => now);
      for (var i = 0; i < 30; i++) {
        limiter.check(1, RateLimitKind.message);
      }
    });

    test('when they send one more then it is a temporary failure with '
        'the rate-limit sentence', () {
      expect(
        () => limiter.check(1, RateLimitKind.message),
        throwsA(
          isA<RuleFailure>()
              .having(
                (f) => f.outcome.code,
                'code',
                OutcomeCode.temporary_failure,
              )
              .having(
                (f) => f.outcome.reason,
                'reason',
                'Too many requests; try again in a minute.',
              ),
        ),
      );
    });

    test('when another student sends then they are not affected', () {
      expect(() => limiter.check(2, RateLimitKind.message), returnsNormally);
    });

    test('when the same student searches then that allowance is separate', () {
      expect(() => limiter.check(1, RateLimitKind.search), returnsNormally);
    });

    test('when a minute has passed then they can send again', () {
      now = now.add(const Duration(seconds: 61));
      expect(() => limiter.check(1, RateLimitKind.message), returnsNormally);
    });
  });

  test('Given the SDD limits when read then they are 60 searches, 30 messages '
      'and 10 bids a minute', () {
    expect(RateLimitKind.search.perMinute, 60);
    expect(RateLimitKind.message.perMinute, 30);
    expect(RateLimitKind.bid.perMinute, 10);
  });
}
