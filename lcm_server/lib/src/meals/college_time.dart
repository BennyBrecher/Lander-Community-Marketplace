// The college's own clock. A meal's release time is a time on the wall of the cafeteria ("4:30 PM"), and the
// cafeteria is in New York, so every meal time and every "day" here is New York's, whatever zone the server or a
// phone is set to.
//
// Dart's DateTime knows only UTC and the computer's own zone, and LCM needs exactly one other zone, so its rule is
// written here instead of taking a package with every zone of the world: New York is 5 hours behind UTC in winter
// and 4 hours behind in summer. Summer time starts at 2:00 AM on the second Sunday of March and ends at 2:00 AM on
// the first Sunday of November (United States law since 2007). The app's practice copy holds the same rule
// (app/lib/features/listings/meals/data/college_time.dart), so both builds agree.
//
// How it is known to be right: test/unit/college_time_test.dart checks it against the published dates of the
// changes, and test/integration/meals_test.dart compares it with PostgreSQL's own time zone database
// (AT TIME ZONE 'America/New_York'): every half hour of twelve years, and every minute around each change of the
// clocks. If the law ever changes, that test fails once PostgreSQL knows the new rule.
//
// Two directions:
//   [collegeWall]     a moment           -> what the cafeteria's wall clock and calendar show then
//   [collegeInstant]  a wall-clock time  -> the moment it happens
// A "moment" is a DateTime; which zone it is written in does not matter, only when it is.

/// What the college's wall clock and calendar show at one moment.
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

  /// The calendar day as YYYY-MM-DD: how a meal names its day.
  String get dayText => collegeDayText(year, month, day);
}

/// YYYY-MM-DD.
String collegeDayText(int year, int month, int day) =>
    '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-'
    '${day.toString().padLeft(2, '0')}';

/// The year, month and day of a YYYY-MM-DD text, as a UTC date used only as a holder of the three numbers and
/// the weekday.
DateTime collegeDayParts(String dayText) {
  final parts = dayText.split('-');
  return DateTime.utc(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

/// The moment summer time starts ([nth] = 2, March) or ends ([nth] = 1, November) in [year]: the [nth] Sunday of
/// [month], at [utcHour] on the world's reference clock.
DateTime _nthSunday(int year, int month, int nth, int utcHour) {
  final first = DateTime.utc(year, month);
  final toSunday = (DateTime.sunday - first.weekday) % 7;
  return DateTime.utc(year, month, 1 + toSunday + 7 * (nth - 1), utcHour);
}

/// How far New York's clock is behind UTC at the moment [utc]: 4 hours in summer time, 5 otherwise.
int collegeHoursBehindUtc(DateTime utc) {
  // 2:00 AM winter time is 07:00 UTC; 2:00 AM summer time is 06:00 UTC. Both changes are months away from the
  // turn of the year, so the UTC year is the right year to look them up in.
  final starts = _nthSunday(utc.year, DateTime.march, 2, 7);
  final ends = _nthSunday(utc.year, DateTime.november, 1, 6);
  return !utc.isBefore(starts) && utc.isBefore(ends) ? 4 : 5;
}

/// What the college's wall clock shows at [moment].
CollegeWall collegeWall(DateTime moment) {
  final utc = moment.toUtc();
  // A UTC DateTime moved back by the gap is used only as a holder of the six numbers and the weekday.
  final wall = utc.subtract(Duration(hours: collegeHoursBehindUtc(utc)));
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
/// Two hours a year are not ordinary, both in the middle of the night, far from any meal: 2:00 to 2:59 AM on the
/// March Sunday never happens (the clock jumps from 2:00 to 3:00), and 1:00 to 1:59 AM on the November Sunday
/// happens twice. For the hour that never happens this answers with the moment an hour later on the wall clock
/// (2:30 reads as 3:30 summer time); for the hour that happens twice, with its first time round (summer time).
DateTime collegeInstant(
  int year,
  int month,
  int day, [
  int hour = 0,
  int minute = 0,
  int second = 0,
]) {
  final asIfUtc = DateTime.utc(year, month, day, hour, minute, second);
  final summer = asIfUtc.add(const Duration(hours: 4));
  if (collegeHoursBehindUtc(summer) == 4) return summer;
  return asIfUtc.add(const Duration(hours: 5));
}

/// "4:30 PM": [moment] on the college's wall clock, as the app prints times.
String collegeClockText(DateTime moment) {
  final wall = collegeWall(moment);
  final hour12 = wall.hour % 12 == 0 ? 12 : wall.hour % 12;
  final minute = wall.minute.toString().padLeft(2, '0');
  return '$hour12:$minute ${wall.hour < 12 ? 'AM' : 'PM'}';
}
