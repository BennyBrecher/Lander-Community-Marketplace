// THE MEAL TABLE, in one place: which meal is served on which day of the week, and which rule holds its hefker
// (release) time. It is the college's own posted paper, "Policy regarding Unclaimed Meals & Pizza":
//
//   Lunch    Sunday to Thursday   4:30 PM
//   Lunch    Friday               1:30 PM
//   Dinner   Sunday to Thursday   10:30 PM
//
// There is no breakfast, no dinner on Friday and nothing on Saturday. Nothing is added to the paper here.
//
// The three TIMES are rules a developer can change on the dashboard's Rules page (settings/settings_registry.dart,
// group "Meals"), each a time on the college's wall clock in New York, kept as minutes after midnight. Which meal
// exists on which weekday is this table and nothing else.
//
// One table for every college on LCM: the paper is Lander's, and the rules registry holds one value per rule, not
// one per college. A second college with other times needs its own table.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_service.dart';
import 'college_time.dart';

const Map<MealType, String> _sundayToThursday = {
  MealType.lunch: SettingKeys.lunchReleaseSunThu,
  MealType.dinner: SettingKeys.dinnerReleaseSunThu,
};

/// For each day of the week ([DateTime.monday] is 1, [DateTime.sunday] is 7), the meals served and the rule that
/// holds each one's release time. A day that is missing has no meals (Saturday); a meal that is missing from a
/// day is not served that day (Friday's dinner).
const Map<int, Map<MealType, String>> mealTable = {
  DateTime.sunday: _sundayToThursday,
  DateTime.monday: _sundayToThursday,
  DateTime.tuesday: _sundayToThursday,
  DateTime.wednesday: _sundayToThursday,
  DateTime.thursday: _sundayToThursday,
  DateTime.friday: {MealType.lunch: SettingKeys.lunchReleaseFri},
};

/// One of a day's meals and the moment it is released.
typedef MealPeriod = ({MealType type, DateTime releaseAt});

/// The next meal time after [at]: the first meal, today's included, whose release time is still ahead, as its meal
/// and its college day (YYYY-MM-DD). [table] says which meal is served on which weekday (the college's [mealTable])
/// and [minutesOf] gives each rule's release time in minutes after midnight. Looks one week ahead; null when the
/// table lists no meal in that week. The Looking For form's "The next one is Sunday's lunch." The practice copy
/// works it out the same way (app: meal_request_page.dart, nextMealAfter).
({MealType type, String day})? nextMealAfter(
  DateTime at, {
  required Map<int, Map<MealType, String>> table,
  required int Function(String rule) minutesOf,
}) {
  final today = collegeWall(at);
  for (var ahead = 0; ahead <= 7; ahead++) {
    // Calendar days counted on a UTC holder, so a change of the clocks never skips or repeats a day.
    final date = DateTime.utc(
      today.year,
      today.month,
      today.day,
    ).add(Duration(days: ahead));
    final served = table[date.weekday] ?? const <MealType, String>{};
    for (final type in MealType.values) {
      final rule = served[type];
      if (rule == null) continue;
      final minutes = minutesOf(rule);
      final releaseAt = collegeInstant(
        date.year,
        date.month,
        date.day,
        minutes ~/ 60,
        minutes % 60,
      );
      if (at.isBefore(releaseAt)) {
        return (
          type: type,
          day: collegeDayText(date.year, date.month, date.day),
        );
      }
    }
  }
  return null;
}

class MealTable {
  const MealTable();

  static const _settings = SettingsService();

  /// The meals of the college day [day] (the wall clock's calendar day, college_time.dart), lunch before dinner,
  /// each with the moment it is released under the rules in force now.
  Future<List<MealPeriod>> periodsOn(Session session, CollegeWall day) async {
    final served = mealTable[day.weekday] ?? const <MealType, String>{};
    final periods = <MealPeriod>[];
    for (final type in MealType.values) {
      final rule = served[type];
      if (rule == null) continue;
      final minutes = await _settings.wholeNumber(session, rule);
      periods.add((
        type: type,
        releaseAt: collegeInstant(
          day.year,
          day.month,
          day.day,
          minutes ~/ 60,
          minutes % 60,
        ),
      ));
    }
    return periods;
  }

  /// The next meal time after [at] under the rules in force now ([nextMealAfter] over [table]).
  Future<({MealType type, String day})?> nextAfter(
    Session session,
    DateTime at, {
    Map<int, Map<MealType, String>> table = mealTable,
  }) async {
    final minutes = <String, int>{
      for (final rule in {for (final day in table.values) ...day.values})
        rule: await _settings.wholeNumber(session, rule),
    };
    return nextMealAfter(at, table: table, minutesOf: (rule) => minutes[rule]!);
  }
}
