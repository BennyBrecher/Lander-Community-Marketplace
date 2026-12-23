// The college's clock (lib/src/meals/college_time.dart) against facts known without it: the published dates on
// which the United States changes its clocks, what New York's wall clock shows just before and after each, the
// hours around midnight, and the three posted release times on the days the clocks change. (The same rule is
// compared with PostgreSQL's own time zone database, hour by hour, in test/integration/meals_test.dart.)
import 'package:lcm_server/src/meals/college_time.dart';
import 'package:test/test.dart';

/// "2026-03-08 03:00:00 Sun" for [wall]: easy to read in a failure.
String shown(CollegeWall wall) {
  const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  String two(int n) => n.toString().padLeft(2, '0');
  return '${wall.dayText} ${two(wall.hour)}:${two(wall.minute)}:'
      '${two(wall.second)} ${names[wall.weekday - 1]}';
}

void main() {
  group('Given the dates the clocks change (the second Sunday of March and '
      'the first Sunday of November)', () {
    // (year, March day, November day): the published dates.
    const changes = [
      (2024, 10, 3),
      (2025, 9, 2),
      (2026, 8, 1),
      (2027, 14, 7),
      (2028, 12, 5),
      (2029, 11, 4),
      (2030, 10, 3),
    ];

    test('then in March the wall clock jumps from 1:59:59 AM to 3:00 AM, at '
        '07:00 UTC', () {
      for (final (year, march, _) in changes) {
        final lastWinterSecond = DateTime.utc(year, 3, march, 6, 59, 59);
        final firstSummerSecond = DateTime.utc(year, 3, march, 7);
        expect(collegeHoursBehindUtc(lastWinterSecond), 5, reason: '$year');
        expect(collegeHoursBehindUtc(firstSummerSecond), 4, reason: '$year');
        final day = collegeDayText(year, 3, march);
        expect(shown(collegeWall(lastWinterSecond)), '$day 01:59:59 Sun');
        expect(shown(collegeWall(firstSummerSecond)), '$day 03:00:00 Sun');
      }
    });

    test('then in November the wall clock goes from 1:59:59 AM back to '
        '1:00 AM, at 06:00 UTC', () {
      for (final (year, _, november) in changes) {
        final lastSummerSecond = DateTime.utc(year, 11, november, 5, 59, 59);
        final firstWinterSecond = DateTime.utc(year, 11, november, 6);
        expect(collegeHoursBehindUtc(lastSummerSecond), 4, reason: '$year');
        expect(collegeHoursBehindUtc(firstWinterSecond), 5, reason: '$year');
        final day = collegeDayText(year, 11, november);
        expect(shown(collegeWall(lastSummerSecond)), '$day 01:59:59 Sun');
        expect(shown(collegeWall(firstWinterSecond)), '$day 01:00:00 Sun');
      }
    });

    test('then the day before each change still has the old gap and the day '
        'after has the new one', () {
      for (final (year, march, november) in changes) {
        // Noon New York, as UTC, on the Saturday before and the Monday after.
        expect(collegeHoursBehindUtc(DateTime.utc(year, 3, march - 1, 17)), 5);
        expect(collegeHoursBehindUtc(DateTime.utc(year, 3, march + 1, 16)), 4);
        expect(
          collegeHoursBehindUtc(DateTime.utc(year, 11, november - 1, 16)),
          4,
        );
        expect(
          collegeHoursBehindUtc(DateTime.utc(year, 11, november + 1, 17)),
          5,
        );
      }
    });
  });

  group('Given the hours around midnight', () {
    test('then the college day turns at midnight New York time, not at '
        'midnight UTC: 05:00 UTC in winter', () {
      // Monday 14 December 2026, 11:59:59 PM, and one second later.
      expect(
        shown(collegeWall(DateTime.utc(2026, 12, 15, 4, 59, 59))),
        '2026-12-14 23:59:59 Mon',
      );
      expect(
        shown(collegeWall(DateTime.utc(2026, 12, 15, 5))),
        '2026-12-15 00:00:00 Tue',
      );
      // At midnight UTC it is still the evening before in New York.
      expect(
        shown(collegeWall(DateTime.utc(2026, 12, 15))),
        '2026-12-14 19:00:00 Mon',
      );
    });

    test('and at 04:00 UTC in summer', () {
      expect(
        shown(collegeWall(DateTime.utc(2026, 7, 1, 3, 59, 59))),
        '2026-06-30 23:59:59 Tue',
      );
      expect(
        shown(collegeWall(DateTime.utc(2026, 7, 1, 4))),
        '2026-07-01 00:00:00 Wed',
      );
    });

    test('then the year turns at New York midnight too', () {
      expect(
        shown(collegeWall(DateTime.utc(2027, 1, 1, 4, 59, 59))),
        '2026-12-31 23:59:59 Thu',
      );
      expect(
        shown(collegeWall(DateTime.utc(2027, 1, 1, 5))),
        '2027-01-01 00:00:00 Fri',
      );
    });

    test('then a moment written in another zone is the same moment', () {
      final utc = DateTime.utc(2026, 12, 15, 21, 30);
      expect(shown(collegeWall(utc.toLocal())), shown(collegeWall(utc)));
      expect(shown(collegeWall(utc)), '2026-12-15 16:30:00 Tue');
    });
  });

  group('Given a time on the college\'s wall clock', () {
    test('then the three posted release times happen 5 hours after the same '
        'UTC reading in winter and 4 in summer', () {
      // Winter: Tuesday 15 December 2026.
      expect(
        collegeInstant(2026, 12, 15, 16, 30),
        DateTime.utc(2026, 12, 15, 21, 30),
      );
      expect(
        collegeInstant(2026, 12, 15, 22, 30),
        DateTime.utc(2026, 12, 16, 3, 30),
      );
      // Friday 18 December 2026, 1:30 PM.
      expect(
        collegeInstant(2026, 12, 18, 13, 30),
        DateTime.utc(2026, 12, 18, 18, 30),
      );
      // Summer: Tuesday 16 June 2026.
      expect(
        collegeInstant(2026, 6, 16, 16, 30),
        DateTime.utc(2026, 6, 16, 20, 30),
      );
      expect(
        collegeInstant(2026, 6, 16, 22, 30),
        DateTime.utc(2026, 6, 17, 2, 30),
      );
      expect(
        collegeInstant(2026, 6, 19, 13, 30),
        DateTime.utc(2026, 6, 19, 17, 30),
      );
    });

    test('then on the Sunday the clocks go forward (8 March 2026) lunch and '
        'dinner are already on summer time, and the Friday before is on '
        'winter time', () {
      expect(
        collegeInstant(2026, 3, 8, 16, 30),
        DateTime.utc(2026, 3, 8, 20, 30),
      );
      expect(
        collegeInstant(2026, 3, 8, 22, 30),
        DateTime.utc(2026, 3, 9, 2, 30),
      );
      expect(
        collegeInstant(2026, 3, 6, 13, 30),
        DateTime.utc(2026, 3, 6, 18, 30),
      );
      // The Monday after: still summer time.
      expect(
        collegeInstant(2026, 3, 9, 16, 30),
        DateTime.utc(2026, 3, 9, 20, 30),
      );
    });

    test('then on the Sunday the clocks go back (1 November 2026) lunch and '
        'dinner are already on winter time, and the Friday before is on '
        'summer time', () {
      expect(
        collegeInstant(2026, 11, 1, 16, 30),
        DateTime.utc(2026, 11, 1, 21, 30),
      );
      expect(
        collegeInstant(2026, 11, 1, 22, 30),
        DateTime.utc(2026, 11, 2, 3, 30),
      );
      expect(
        collegeInstant(2026, 10, 30, 13, 30),
        DateTime.utc(2026, 10, 30, 17, 30),
      );
      // Thursday's dinner, three days before: summer time.
      expect(
        collegeInstant(2026, 10, 29, 22, 30),
        DateTime.utc(2026, 10, 30, 2, 30),
      );
    });

    test('then midnight itself is the start of that college day, on both '
        'kinds of day and on the days the clocks change', () {
      expect(collegeInstant(2026, 12, 15), DateTime.utc(2026, 12, 15, 5));
      expect(collegeInstant(2026, 7, 1), DateTime.utc(2026, 7, 1, 4));
      // Midnight comes before the 2:00 AM change, so it still has the old gap.
      expect(collegeInstant(2026, 3, 8), DateTime.utc(2026, 3, 8, 5));
      expect(collegeInstant(2026, 11, 1), DateTime.utc(2026, 11, 1, 4));
    });

    test('then going to a moment and back gives the same wall clock, for '
        'every quarter hour of the two days the clocks change', () {
      for (final (month, day) in [(3, 8), (11, 1)]) {
        for (var minutes = 0; minutes < 24 * 60; minutes += 15) {
          // 2:00 to 2:59 AM never happens in March; it is tested below.
          if (month == 3 && minutes >= 120 && minutes < 180) continue;
          final at = collegeInstant(
            2026,
            month,
            day,
            minutes ~/ 60,
            minutes % 60,
          );
          final wall = collegeWall(at);
          expect(
            (wall.month, wall.day, wall.hour, wall.minute),
            (month, day, minutes ~/ 60, minutes % 60),
            reason: '2026-$month-$day at $minutes minutes',
          );
        }
      }
    });

    test('then the hour that never happens reads an hour later, and the hour '
        'that happens twice reads as its first time round', () {
      // 2:30 AM on 8 March 2026 does not exist: 3:30 AM summer time.
      expect(
        collegeInstant(2026, 3, 8, 2, 30),
        DateTime.utc(2026, 3, 8, 7, 30),
      );
      expect(
        shown(collegeWall(collegeInstant(2026, 3, 8, 2, 30))),
        '2026-03-08 03:30:00 Sun',
      );
      // 1:30 AM on 1 November 2026 happens twice: the first, on summer time.
      expect(
        collegeInstant(2026, 11, 1, 1, 30),
        DateTime.utc(2026, 11, 1, 5, 30),
      );
    });
  });

  group('Given a moment to print', () {
    test('then it is printed on the college\'s clock as the app prints '
        'times', () {
      expect(collegeClockText(DateTime.utc(2026, 12, 15, 21, 30)), '4:30 PM');
      expect(collegeClockText(DateTime.utc(2026, 12, 15, 23, 42)), '6:42 PM');
      expect(collegeClockText(DateTime.utc(2026, 12, 15, 5)), '12:00 AM');
      expect(collegeClockText(DateTime.utc(2026, 12, 15, 17, 5)), '12:05 PM');
      expect(collegeClockText(DateTime.utc(2026, 6, 16, 13, 9)), '9:09 AM');
    });

    test('then a day is named as YYYY-MM-DD and read back', () {
      expect(collegeDayText(2026, 3, 8), '2026-03-08');
      final parts = collegeDayParts('2026-12-18');
      expect((parts.year, parts.month, parts.day), (2026, 12, 18));
      expect(parts.weekday, DateTime.friday);
    });
  });
}
