// The next meal time (lib/src/meals/meal_table.dart, nextMealAfter): the Looking For form's "The next one is
// Sunday's lunch." Checked on the college's own table at the posted times, on a Saturday, a Friday afternoon,
// late at night and right at a release time, and on a table with no meals, which names none.
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/meals/meal_table.dart';
import 'package:lcm_server/src/settings/settings_registry.dart';
import 'package:test/test.dart';

/// The posted times: lunch 4:30 PM (Friday 1:30 PM), dinner 10:30 PM, as minutes after midnight.
int posted(String rule) => switch (rule) {
  SettingKeys.lunchReleaseSunThu => 16 * 60 + 30,
  SettingKeys.lunchReleaseFri => 13 * 60 + 30,
  SettingKeys.dinnerReleaseSunThu => 22 * 60 + 30,
  _ => throw ArgumentError(rule),
};

(MealType, String)? next(
  DateTime at, [
  Map<int, Map<MealType, String>>? table,
]) {
  final found = nextMealAfter(at, table: table ?? mealTable, minutesOf: posted);
  return found == null ? null : (found.type, found.day);
}

void main() {
  // December 2026: New York is 5 hours behind UTC. Saturday 19, Friday 18, Sunday 20.
  test('a Saturday names Sunday\'s lunch', () {
    expect(next(DateTime.utc(2026, 12, 19, 17)), (
      MealType.lunch,
      '2026-12-20',
    ));
    // Saturday just before midnight, too.
    expect(next(DateTime.utc(2026, 12, 20, 4, 59)), (
      MealType.lunch,
      '2026-12-20',
    ));
  });

  test('a Friday afternoon names Sunday\'s lunch (no dinner on Friday)', () {
    expect(next(DateTime.utc(2026, 12, 18, 19)), (
      MealType.lunch,
      '2026-12-20',
    ));
    // At the very moment Friday's lunch is released it is no longer ahead.
    expect(next(DateTime.utc(2026, 12, 18, 18, 30)), (
      MealType.lunch,
      '2026-12-20',
    ));
    // A minute before, it still is.
    expect(next(DateTime.utc(2026, 12, 18, 18, 29)), (
      MealType.lunch,
      '2026-12-18',
    ));
  });

  test('late at night names the next day\'s lunch', () {
    // Tuesday 15th, 11:00 PM: Wednesday's lunch.
    expect(next(DateTime.utc(2026, 12, 16, 4)), (MealType.lunch, '2026-12-16'));
    // Thursday 17th, 11:30 PM: Friday's lunch.
    expect(next(DateTime.utc(2026, 12, 18, 4, 30)), (
      MealType.lunch,
      '2026-12-18',
    ));
    // Sunday 20th, 11:00 PM: Monday's lunch.
    expect(next(DateTime.utc(2026, 12, 21, 4)), (MealType.lunch, '2026-12-21'));
  });

  test(
    'the week the clocks change keeps the right day (summer time ends Sunday 1 November 2026)',
    () {
      // Saturday 31 October, 11:00 PM summer time (03:00 UTC on 1 November): Sunday 1 November's lunch.
      expect(next(DateTime.utc(2026, 11, 1, 3)), (
        MealType.lunch,
        '2026-11-01',
      ));
    },
  );

  test('a college with no meal times names none', () {
    expect(next(DateTime.utc(2026, 12, 19, 17), const {}), isNull);
  });
}
