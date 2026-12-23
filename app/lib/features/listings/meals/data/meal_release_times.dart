// THE RELEASE TIMES, in one place, as data. The practice copy reads them here; the server build never does (its
// "today" answer carries each meal's release time, worked out by the server from its own rules), so when the
// server's rules change, nothing here has to.
//
// They are copied from the college's own posted paper, "Policy regarding Unclaimed Meals & Pizza" (a photo of it,
// 2026-12-13), which gives the HEFKER / RELEASE TIME: from that moment every unclaimed meal is free for anyone and no
// permission is needed.
//
//   Lunch    Sunday to Thursday   4:30 PM
//   Lunch    Friday               1:30 PM
//   Dinner   Sunday to Thursday   10:30 PM
//
// There is no dinner on Friday (Shabbos starts), nothing is listed for Saturday, and there is no breakfast. Nothing
// is added to the paper here. The times are the college's wall-clock time, New York (college_time.dart).
import 'package:flutter/foundation.dart';

import '../../../auth/data/tenants.dart';
import 'college_time.dart';
import 'meal.dart';

/// A time on the college's wall clock: 16:30 is 4:30 PM.
@immutable
class MealClock {
  const MealClock(this.hour, this.minute);

  /// 0 to 23.
  final int hour;
  final int minute;
}

const Map<MealType, MealClock> _sundayToThursday = <MealType, MealClock>{
  MealType.lunch: MealClock(16, 30),
  MealType.dinner: MealClock(22, 30),
};

/// Lander College's table: for each day of the week ([DateTime.monday] is 1, [DateTime.sunday] is 7), the meals
/// served and each one's release time. A day that is missing has no meals (Saturday); a meal that is missing from a
/// day is not served that day (Friday's dinner).
const Map<int, Map<MealType, MealClock>> landerReleaseTimes = <int, Map<MealType, MealClock>>{
  DateTime.sunday: _sundayToThursday,
  DateTime.monday: _sundayToThursday,
  DateTime.tuesday: _sundayToThursday,
  DateTime.wednesday: _sundayToThursday,
  DateTime.thursday: _sundayToThursday,
  DateTime.friday: <MealType, MealClock>{MealType.lunch: MealClock(13, 30)},
};

/// The table of the college [tenantId]. Only Lander has posted one, so every other college has no meals.
Map<int, Map<MealType, MealClock>> releaseTimesFor(String tenantId) =>
    tenantId == landerCollegeId ? landerReleaseTimes : const <int, Map<MealType, MealClock>>{};

/// The meals of [day] at the college [tenantId], lunch before dinner, each with its release moment and whether that
/// moment is still ahead of [now].
List<MealPeriod> mealPeriodsOn(MealDay day, {required String tenantId, required DateTime now}) {
  final Map<MealType, MealClock> served = releaseTimesFor(tenantId)[day.weekday] ?? const <MealType, MealClock>{};
  return List<MealPeriod>.unmodifiable(<MealPeriod>[
    for (final MealType type in MealType.values)
      if (served[type] case final MealClock at)
        _period(type, collegeInstant(day.year, day.month, day.day, at.hour, at.minute), now),
  ]);
}

MealPeriod _period(MealType type, DateTime releaseAt, DateTime now) =>
    MealPeriod(type: type, releaseAt: releaseAt, open: now.isBefore(releaseAt));
