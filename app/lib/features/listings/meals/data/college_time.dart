// The college's own clock. A meal's release time is a time on the wall of the cafeteria ("4:30 PM"), and the
// cafeteria is in New York, so every meal time is worked out and printed in New York time, whatever time zone the
// phone is set to.
//
// Dart has no list of the world's time zones built in (that takes a package), and LCM needs exactly one zone, so
// its rule is written here: New York is 5 hours behind UTC (the world's reference clock) in winter and 4 hours behind
// in summer. Summer time starts at 2:00 AM on the second Sunday of March and ends at 2:00 AM on the first Sunday of
// November (the United States' rule since 2007).
//
// Two directions:
//   [collegeWall]     a moment           -> what the cafeteria's wall clock shows then
//   [collegeInstant]  a wall-clock time  -> the moment it happens
// A "moment" is a DateTime; which zone it is written in does not matter, only when it is.
import 'package:flutter/foundation.dart';

/// What the college's wall clock and calendar show at one moment.
@immutable
class CollegeWall {
  const CollegeWall({
    required this.year,
    required this.month,
    required this.day,
    required this.hour,
    required this.minute,
    required this.second,
    required this.weekday,
  });

  final int year;
  final int month;
  final int day;

  /// 0 to 23.
  final int hour;
  final int minute;
  final int second;

  /// Monday is 1 and Sunday is 7, as [DateTime.weekday] counts them.
  final int weekday;
}

/// The moment summer time starts ([nth] = 2, March) or ends ([nth] = 1, November) in [year]: the [nth] Sunday of
/// [month], at [utcHour] on the world's reference clock.
DateTime _nthSunday(int year, int month, int nth, int utcHour) {
  final DateTime first = DateTime.utc(year, month);
  final int toSunday = (DateTime.sunday - first.weekday) % 7;
  return DateTime.utc(year, month, 1 + toSunday + 7 * (nth - 1), utcHour);
}

/// How far New York's clock is from UTC at the moment [utc]: 4 hours behind in summer time, 5 otherwise.
int _hoursBehind(DateTime utc) {
  // 2:00 AM winter time is 07:00 UTC; 2:00 AM summer time is 06:00 UTC.
  final DateTime starts = _nthSunday(utc.year, DateTime.march, 2, 7);
  final DateTime ends = _nthSunday(utc.year, DateTime.november, 1, 6);
  return !utc.isBefore(starts) && utc.isBefore(ends) ? 4 : 5;
}

/// What the college's wall clock shows at [moment].
CollegeWall collegeWall(DateTime moment) {
  final DateTime utc = moment.toUtc();
  // A UTC DateTime moved back by the gap is used only as a holder of the six numbers and the weekday.
  final DateTime wall = utc.subtract(Duration(hours: _hoursBehind(utc)));
  return CollegeWall(
    year: wall.year,
    month: wall.month,
    day: wall.day,
    hour: wall.hour,
    minute: wall.minute,
    second: wall.second,
    weekday: wall.weekday,
  );
}

/// The moment the college's wall clock shows [hour]:[minute] on [year]-[month]-[day], as a UTC DateTime.
///
/// (The one hour a year that happens twice, and the one that never happens, are in the middle of the night; no meal
/// time is near them. For such an hour this answers with the winter reading.)
DateTime collegeInstant(int year, int month, int day, [int hour = 0, int minute = 0, int second = 0]) {
  final DateTime asIfUtc = DateTime.utc(year, month, day, hour, minute, second);
  final DateTime summer = asIfUtc.add(const Duration(hours: 4));
  if (_hoursBehind(summer) == 4) return summer;
  return asIfUtc.add(const Duration(hours: 5));
}
