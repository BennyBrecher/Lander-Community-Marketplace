// Paging cursors: what one call hands out, the next call reads back; anything else is the caller's mistake.
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/shared/cursor.dart';
import 'package:lcm_server/src/shared/rule_failure.dart';
import 'package:test/test.dart';

void main() {
  test(
    'Given a cursor LCM made when it is read back then its parts return',
    () {
      final cursor = encodeCursor([1, '2026-11-30 07:00:00.000000', 42]);
      expect(decodeCursor(cursor, parts: 3), [
        '1',
        '2026-11-30 07:00:00.000000',
        '42',
      ]);
      expect(cursorInt('42'), 42);
    },
  );

  test('Given text that is not a cursor when it is read then it is invalid '
      'input on the cursor field', () {
    for (final bad in [
      'not a cursor',
      '',
      encodeCursor(['only-one']),
    ]) {
      expect(
        () => decodeCursor(bad, parts: 2),
        throwsA(
          isA<RuleFailure>()
              .having((f) => f.outcome.code, 'code', OutcomeCode.invalid_input)
              .having((f) => f.outcome.field, 'field', 'cursor'),
        ),
      );
    }
    expect(() => cursorInt('abc'), throwsA(isA<RuleFailure>()));
  });

  test('Given any requested page size when it is clamped then a page holds '
      'between 1 and 50 rows', () {
    expect(clampPageSize(0), 1);
    expect(clampPageSize(-5), 1);
    expect(clampPageSize(20), 20);
    expect(clampPageSize(500), 50);
    expect(maxPageSize, 50);
  });
}
