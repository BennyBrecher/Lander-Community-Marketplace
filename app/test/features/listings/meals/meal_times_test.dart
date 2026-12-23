// The meal times: the college's own clock (New York, whatever zone the phone or the test machine is set to), the
// release table copied from the college's posted paper, and the words times and days are printed in.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meal_release_times.dart';
import 'package:lcm/features/listings/meals/data/meal_words.dart';

void main() {
  group("the college's clock is New York's", () {
    test('winter: five hours behind the reference clock', () {
      final CollegeWall wall = collegeWall(DateTime.utc(2026, 12, 15, 21, 30));
      expect(<int>[wall.year, wall.month, wall.day, wall.hour, wall.minute], <int>[2026, 12, 15, 16, 30]);
      expect(wall.weekday, DateTime.tuesday);
      expect(collegeInstant(2026, 12, 15, 16, 30), DateTime.utc(2026, 12, 15, 21, 30));
    });

    test('summer: four hours behind', () {
      final CollegeWall wall = collegeWall(DateTime.utc(2026, 9, 29, 20, 30));
      expect(<int>[wall.day, wall.hour, wall.minute], <int>[29, 16, 30]);
      expect(collegeInstant(2026, 9, 29, 16, 30), DateTime.utc(2026, 9, 29, 20, 30));
    });

    test('the two changes of the year fall on the right Sundays (8 March and 1 November 2026)', () {
      // The second Sunday of March, 2:00 AM: one minute before is winter time, the minute itself is summer time.
      expect(collegeWall(DateTime.utc(2026, 3, 8, 6, 59)).hour, 1);
      expect(collegeWall(DateTime.utc(2026, 3, 8, 7)).hour, 3);
      // The first Sunday of November, 2:00 AM summer time: the clock goes back to 1:00 AM.
      expect(collegeWall(DateTime.utc(2026, 11, 1, 5, 59)).hour, 1);
      expect(collegeWall(DateTime.utc(2026, 11, 1, 6)).hour, 1);
      expect(collegeWall(DateTime.utc(2026, 11, 1, 7)).hour, 2);
    });

    test('a wall-clock time and its moment agree all year round, for every meal time', () {
      for (int month = 1; month <= 12; month++) {
        for (final (int hour, int minute) in <(int, int)>[(13, 30), (16, 30), (22, 30)]) {
          final CollegeWall back = collegeWall(collegeInstant(2026, month, 16, hour, minute));
          expect(<int>[back.month, back.day, back.hour, back.minute], <int>[month, 16, hour, minute]);
        }
      }
    });

    test("late in the evening it is still the college's day, though the reference clock is on the next one", () {
      final DateTime lateTuesday = DateTime.utc(2026, 12, 16, 3, 15); // 10:15 PM Tuesday in New York
      expect(MealDay.at(lateTuesday), const MealDay(2026, 12, 15));
      expect(MealDay.at(lateTuesday).weekday, DateTime.tuesday);
    });
  });

  group("the release table is the college's posted paper, and nothing more", () {
    List<String> periodsOn(MealDay day, {String tenant = landerCollegeId}) => <String>[
          for (final MealPeriod p
              in mealPeriodsOn(day, tenantId: tenant, now: collegeInstant(day.year, day.month, day.day)))
            '${p.type.name} ${mealClock(p.releaseAt)}',
        ];

    test('Sunday to Thursday: lunch at 4:30 PM and dinner at 10:30 PM', () {
      // 13 to 17 December 2026 are Sunday to Thursday.
      for (int day = 13; day <= 17; day++) {
        expect(
          periodsOn(MealDay(2026, 12, day)),
          <String>['lunch 4:30 PM', 'dinner 10:30 PM'],
          reason: 'December $day',
        );
      }
      expect(const MealDay(2026, 12, 13).weekday, DateTime.sunday);
      expect(const MealDay(2026, 12, 17).weekday, DateTime.thursday);
    });

    test('Friday: lunch at 1:30 PM and no dinner', () {
      expect(const MealDay(2026, 12, 18).weekday, DateTime.friday);
      expect(periodsOn(const MealDay(2026, 12, 18)), <String>['lunch 1:30 PM']);
    });

    test('Saturday: nothing', () {
      expect(const MealDay(2026, 12, 19).weekday, DateTime.saturday);
      expect(periodsOn(const MealDay(2026, 12, 19)), isEmpty);
    });

    test('there is no breakfast, and no meal type but the two', () {
      expect(MealType.values, <MealType>[MealType.lunch, MealType.dinner]);
      for (final Map<MealType, MealClock> day in landerReleaseTimes.values) {
        expect(day.keys.toSet().difference(MealType.values.toSet()), isEmpty);
      }
      expect(landerReleaseTimes.containsKey(DateTime.saturday), isFalse);
      expect(landerReleaseTimes[DateTime.friday]!.containsKey(MealType.dinner), isFalse);
    });

    test('only Lander has posted a table: another college has no meals', () {
      expect(periodsOn(const MealDay(2026, 12, 15), tenant: sampleCollegeId), isEmpty);
    });

    test('a period is open until its release moment, and not at it', () {
      const MealDay tuesday = MealDay(2026, 12, 15);
      MealPeriod lunchAt(int hour, int minute, [int second = 0]) => mealPeriodsOn(
            tuesday,
            tenantId: landerCollegeId,
            now: collegeInstant(2026, 12, 15, hour, minute, second),
          ).first;
      expect(lunchAt(16, 29, 59).open, isTrue);
      expect(lunchAt(16, 30).open, isFalse);
      expect(lunchAt(9, 0).releaseAt, collegeInstant(2026, 12, 15, 16, 30));
    });
  });

  group('how times and days are printed', () {
    test('the clock, with and without seconds', () {
      expect(mealClock(collegeInstant(2026, 12, 15, 16, 30)), '4:30 PM');
      expect(mealClock(collegeInstant(2026, 12, 15, 0, 5)), '12:05 AM');
      expect(mealClock(collegeInstant(2026, 12, 15, 12)), '12:00 PM');
      expect(mealClockWithSeconds(collegeInstant(2026, 12, 15, 18, 14, 7)), '6:14:07 PM');
    });

    test('the day, long and short, and the meal by its day', () {
      const MealDay day = MealDay(2026, 12, 9);
      expect(mealDayWords(day), 'Wednesday, December 9');
      expect(mealShortDay(day), 'Wed 9 Dec');
      expect(mealOfDay(MealType.dinner, day), "Wednesday's dinner");
      expect(mealOfToday(MealType.dinner), "tonight's dinner");
      expect(mealOfToday(MealType.lunch), "today's lunch");
      expect(mealChatTitle(MealType.lunch, day), 'Lunch, Wed 9 Dec');
    });
  });
}
