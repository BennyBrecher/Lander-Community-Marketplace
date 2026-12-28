// Hefker meals: the table of days and release times (Friday, Saturday, both changes of the clocks, the hours
// around midnight) and the college's clock checked against PostgreSQL's own time zone database; the three times
// as rules; giving a meal and each refusal; the request-ID replay; first claim wins with several students at the
// same moment; the one-claim rule on and off; releasing and re-opening; taking back; the pass and who may read
// it; LCM's status line (written once, never by a student, never counted as "wrote"); running out with no worker;
// the notices, among them "a meal was just given" to students with an open request in Meals; that a meal is not
// a listing; and the student purge. The clock the meal rules go by is set by each test. Each group works in a
// college of its own, so no other test's meals turn up in its answers.
import 'dart:async';

import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/meals/college_time.dart';
import 'package:lcm_server/src/meals/meal_table.dart';
import 'package:lcm_server/src/meals/meals_service.dart';
import 'package:lcm_server/src/messaging/messaging_service.dart';
import 'package:lcm_server/src/notifications/notifications_service.dart';
import 'package:lcm_server/src/notifications/push_job_queue.dart';
import 'package:lcm_server/src/settings/settings_registry.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:lcm_server/src/shared/rule_failure.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

/// A short unique tag for colleges.
String tag() => requestId().substring(0, 8);

/// Records the push jobs it is handed, standing in for the SQS queue.
class RecordingQueue implements PushJobQueue {
  final jobs = <PushJob>[];

  @override
  Future<void> enqueue(Session session, PushJob job) async => jobs.add(job);
}

// Moments used below, written as UTC. In December New York is 5 hours behind UTC, so noon there is 17:00 UTC.
// 15 December 2026 is a Tuesday: lunch is released at 4:30 PM (21:30 UTC) and dinner at 10:30 PM (03:30 UTC on
// the 16th).
final tuesdayNoon = DateTime.utc(2026, 12, 15, 17);
final tuesdayLunchRelease = DateTime.utc(2026, 12, 15, 21, 30);
final tuesdayDinnerRelease = DateTime.utc(2026, 12, 16, 3, 30);
const tuesday = '2026-12-15';

void main() {
  withServerpod(
    'Given hefker meals',
    (sessionBuilder, endpoints) {
      late Session session;
      late Category mealsCategory;
      late Category textbooks;
      late TestStudent developer;
      late RecordingQueue queue;

      /// The clock the meal rules go by. Every test starts on Tuesday at noon, New York time.
      var clockNow = tuesdayNoon;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        Future<Category> bySlug(String slug) async =>
            (await Category.db.findFirstRow(
              session,
              where: (t) => t.slug.equals(slug),
            ))!;
        mealsCategory = await bySlug('meals');
        textbooks = await bySlug('textbooks');
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
      });
      setUp(() {
        resetRateLimits();
        final now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        clockNow = tuesdayNoon;
        MealsService.clock = () => clockNow;
        queue = RecordingQueue();
        NotificationsService.pushQueue = queue;
      });
      tearDownAll(() {
        MealsService.clock = DateTime.now;
        NotificationsService.pushQueue = PushNotConfigured();
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
      });

      Future<College> newCollege() {
        final t = tag();
        return College.db.insertRow(
          session,
          College(
            name: 'Meal College $t',
            shortName: 'meal-$t',
            emailDomains: ['meal-$t.test'],
          ),
        );
      }

      Future<TestStudent> studentOf(College college) =>
          makeStudent(sessionBuilder, collegeId: college.id);

      Future<MealOfferResult> give(
        TestStudent who,
        MealType type, [
        String? id,
      ]) => endpoints.meals.offerMeal(who.calls, type, id ?? requestId());

      /// Gives a meal and returns its id.
      Future<int> given(TestStudent who, MealType type) async {
        final result = await give(who, type);
        expect(
          result.outcome.code,
          OutcomeCode.success,
          reason: result.outcome.reason,
        );
        return result.offer!.id;
      }

      Future<MealOfferResult> claim(TestStudent who, int offerId) =>
          endpoints.meals.claimMeal(who.calls, offerId);

      Future<MealOfferResult> claimed(TestStudent who, int offerId) async {
        final result = await claim(who, offerId);
        expect(
          result.outcome.code,
          OutcomeCode.success,
          reason: result.outcome.reason,
        );
        return result;
      }

      Future<MealOfferResult> release(TestStudent who, int offerId) =>
          endpoints.meals.releaseMeal(who.calls, offerId);

      Future<MealOfferResult> withdraw(TestStudent who, int offerId) =>
          endpoints.meals.withdrawMeal(who.calls, offerId);

      Future<MealPassResult> pass(TestStudent who, int offerId) =>
          endpoints.meals.getMealPass(who.calls, offerId);

      Future<MealsTodayResult> today(TestStudent who) async {
        final result = await endpoints.meals.getMealsToday(who.calls);
        expect(
          result.outcome.code,
          OutcomeCode.success,
          reason: result.outcome.reason,
        );
        return result;
      }

      Future<MealOffer> row(int offerId) async =>
          (await MealOffer.db.findById(session, offerId))!;

      Future<List<Message>> messagesOf(int conversationId) => Message.db.find(
        session,
        where: (t) => t.conversationId.equals(conversationId),
        orderBy: (t) => t.id,
      );

      Future<List<Notification>> notices(
        TestStudent who, [
        NotificationKind? kind,
      ]) => Notification.db.find(
        session,
        where: (t) => kind == null
            ? t.recipientId.equals(who.id)
            : t.recipientId.equals(who.id) & t.kind.equals(kind),
        orderBy: (t) => t.id,
      );

      Future<NotificationView> bellRow(
        TestStudent who,
        NotificationKind kind,
      ) async {
        final list = await endpoints.notifications.listMyNotifications(
          who.calls,
          pageSize: 30,
        );
        expect(list.outcome.code, OutcomeCode.success);
        return list.items.singleWhere((n) => n.kind == kind);
      }

      /// Posts a Looking For request through the endpoint and returns its id.
      Future<int> request(
        TestStudent who, {
        Category? category,
        String title = 'A dinner tonight',
      }) async {
        final posted = await endpoints.lookingFor.createRequest(
          who.calls,
          RequestDraft(
            title: title,
            categoryId: (category ?? mealsCategory).id,
            details: 'Anything from the cafeteria.',
            budgetCents: 0,
          ),
          requestId(),
        );
        expect(
          posted.outcome.code,
          OutcomeCode.success,
          reason: posted.outcome.reason,
        );
        return posted.postId!;
      }

      Future<void> rule(String key, String value) async {
        final set = await endpoints.admin.setSetting(
          developer.calls,
          key,
          value,
        );
        expect(set.outcome.code, OutcomeCode.success);
        addTearDown(() => endpoints.admin.resetSetting(developer.calls, key));
      }

      void refused(Outcome outcome, String reason) {
        expect(outcome.reason, reason);
        expect(outcome.code, OutcomeCode.forbidden);
      }

      Future<int> interestRows(TestStudent who) => UserCategoryInterest.db
          .count(session, where: (t) => t.studentId.equals(who.id));

      // -----------------------------------------------------------------------------------------------------
      group('when the college\'s day and its meals are read', () {
        late TestStudent student;

        setUpAll(() async {
          student = await studentOf(await newCollege());
        });

        /// Matches what [periodsAt] answers: the day, and its periods one by one.
        Matcher isDay(String day, List<(MealType, DateTime, bool)> periods) =>
            isA<(String, List<(MealType, DateTime, bool)>)>()
                .having((r) => r.$1, 'day', day)
                .having((r) => r.$2, 'periods', periods);

        /// The periods of the day at [moment], as (meal, release moment, still open).
        Future<(String, List<(MealType, DateTime, bool)>)> periodsAt(
          DateTime moment,
        ) async {
          clockNow = moment;
          final result = await today(student);
          expect(result.now, moment);
          return (
            result.day,
            [for (final p in result.periods) (p.type, p.releaseAt, p.open)],
          );
        }

        test('then Sunday to Thursday have lunch until 4:30 PM and dinner '
            'until 10:30 PM, Friday has lunch until 1:30 PM and no dinner, '
            'and Saturday has nothing (winter)', () async {
          // The week of Sunday 13 to Saturday 19 December 2026, each day at 9:00 AM New York (14:00 UTC).
          expect(DateTime.utc(2026, 12, 13).weekday, DateTime.sunday);
          for (var day = 13; day <= 17; day++) {
            expect(
              await periodsAt(DateTime.utc(2026, 12, day, 14)),
              isDay(
                '2026-12-$day',
                [
                  (MealType.lunch, DateTime.utc(2026, 12, day, 21, 30), true),
                  (
                    MealType.dinner,
                    DateTime.utc(2026, 12, day + 1, 3, 30),
                    true,
                  ),
                ],
              ),
              reason: 'December $day',
            );
          }
          expect(
            await periodsAt(DateTime.utc(2026, 12, 18, 14)),
            isDay(
              '2026-12-18',
              [(MealType.lunch, DateTime.utc(2026, 12, 18, 18, 30), true)],
            ),
          );
          expect(
            await periodsAt(DateTime.utc(2026, 12, 19, 14)),
            isDay(
              '2026-12-19',
              <(MealType, DateTime, bool)>[],
            ),
          );
        });

        test('then the answer names the next meal time: Sunday\'s lunch on a '
            'Saturday and on a Friday afternoon, tomorrow\'s lunch late at '
            'night, and the open meal while one is open', () async {
          Future<(MealType?, String?)> nextAt(DateTime moment) async {
            clockNow = moment;
            final result = await today(student);
            return (result.nextMealType, result.nextMealDay);
          }

          // Saturday 19 December 2026, noon in New York: nothing today, Sunday 20th's lunch next.
          expect(
            await nextAt(DateTime.utc(2026, 12, 19, 17)),
            (MealType.lunch, '2026-12-20'),
          );
          // Friday 18th at 2:00 PM: lunch went at 1:30 PM and there is no dinner on Friday.
          expect(
            await nextAt(DateTime.utc(2026, 12, 18, 19)),
            (MealType.lunch, '2026-12-20'),
          );
          // Tuesday 15th at 11:00 PM: dinner went at 10:30 PM; Wednesday's lunch is next.
          expect(
            await nextAt(DateTime.utc(2026, 12, 16, 4)),
            (MealType.lunch, '2026-12-16'),
          );
          // Thursday 17th at 11:00 PM: Friday's lunch.
          expect(
            await nextAt(DateTime.utc(2026, 12, 18, 4)),
            (MealType.lunch, '2026-12-18'),
          );
          // Tuesday at 5:00 PM: lunch went at 4:30 PM, dinner is still open today.
          expect(
            await nextAt(DateTime.utc(2026, 12, 15, 22)),
            (MealType.dinner, tuesday),
          );
        });

        test('then the same wall-clock times are an hour earlier in UTC in '
            'summer', () async {
          // The week of Sunday 14 to Saturday 20 June 2026, each day at 9:00 AM New York (13:00 UTC).
          expect(DateTime.utc(2026, 6, 14).weekday, DateTime.sunday);
          for (var day = 14; day <= 18; day++) {
            expect(
              await periodsAt(DateTime.utc(2026, 6, day, 13)),
              isDay(
                '2026-06-$day',
                [
                  (MealType.lunch, DateTime.utc(2026, 6, day, 20, 30), true),
                  (
                    MealType.dinner,
                    DateTime.utc(2026, 6, day + 1, 2, 30),
                    true,
                  ),
                ],
              ),
              reason: 'June $day',
            );
          }
          expect(
            await periodsAt(DateTime.utc(2026, 6, 19, 13)),
            isDay(
              '2026-06-19',
              [(MealType.lunch, DateTime.utc(2026, 6, 19, 17, 30), true)],
            ),
          );
          expect(
            await periodsAt(DateTime.utc(2026, 6, 20, 13)),
            isDay(
              '2026-06-20',
              <(MealType, DateTime, bool)>[],
            ),
          );
        });

        test('then on the Sunday the clocks go forward (8 March 2026) both '
            'meals are on summer time, and the Friday before on winter '
            'time', () async {
          expect(
            await periodsAt(DateTime.utc(2026, 3, 8, 13)),
            isDay(
              '2026-03-08',
              [
                (MealType.lunch, DateTime.utc(2026, 3, 8, 20, 30), true),
                (MealType.dinner, DateTime.utc(2026, 3, 9, 2, 30), true),
              ],
            ),
          );
          expect(
            await periodsAt(DateTime.utc(2026, 3, 6, 14)),
            isDay(
              '2026-03-06',
              [(MealType.lunch, DateTime.utc(2026, 3, 6, 18, 30), true)],
            ),
          );
          // Thursday's dinner, three days before the change: winter time, 03:30 UTC on Friday.
          expect((await periodsAt(DateTime.utc(2026, 3, 5, 14))).$2.last, (
            MealType.dinner,
            DateTime.utc(2026, 3, 6, 3, 30),
            true,
          ));
          // The first second of summer time itself (07:00 UTC, 3:00 AM on the wall) is already that Sunday.
          expect(
            (await periodsAt(DateTime.utc(2026, 3, 8, 7))).$1,
            '2026-03-08',
          );
        });

        test('then on the Sunday the clocks go back (1 November 2026) both '
            'meals are on winter time, and the Friday before on summer '
            'time', () async {
          expect(
            await periodsAt(DateTime.utc(2026, 11, 1, 14)),
            isDay(
              '2026-11-01',
              [
                (MealType.lunch, DateTime.utc(2026, 11, 1, 21, 30), true),
                (MealType.dinner, DateTime.utc(2026, 11, 2, 3, 30), true),
              ],
            ),
          );
          expect(
            await periodsAt(DateTime.utc(2026, 10, 30, 13)),
            isDay(
              '2026-10-30',
              [(MealType.lunch, DateTime.utc(2026, 10, 30, 17, 30), true)],
            ),
          );
          // Thursday's dinner before it: summer time, 02:30 UTC on Friday.
          expect((await periodsAt(DateTime.utc(2026, 10, 29, 13))).$2.last, (
            MealType.dinner,
            DateTime.utc(2026, 10, 30, 2, 30),
            true,
          ));
        });

        test('then a meal is open until the second before its release time '
            'and closed from that time on', () async {
          final before = await periodsAt(
            tuesdayLunchRelease.subtract(const Duration(seconds: 1)),
          );
          expect(before.$2.map((p) => p.$3), [true, true]);
          final atRelease = await periodsAt(tuesdayLunchRelease);
          expect(atRelease.$2.map((p) => p.$3), [false, true]);
          final atDinner = await periodsAt(tuesdayDinnerRelease);
          expect(atDinner.$1, tuesday);
          expect(atDinner.$2.map((p) => p.$3), [false, false]);
        });

        test('then the day is New York\'s, not UTC\'s: it turns at 05:00 UTC '
            'in winter and 04:00 UTC in summer', () async {
          // Midnight UTC is 7:00 PM on Tuesday in New York: still Tuesday, with dinner open.
          final utcMidnight = await periodsAt(DateTime.utc(2026, 12, 16));
          expect(utcMidnight.$1, tuesday);
          expect(utcMidnight.$2.map((p) => p.$3), [false, true]);
          // 11:59:59 PM on Tuesday: still Tuesday, both meals released.
          final lastSecond = await periodsAt(
            DateTime.utc(2026, 12, 16, 4, 59, 59),
          );
          expect(lastSecond.$1, tuesday);
          expect(lastSecond.$2.map((p) => p.$3), [false, false]);
          // Midnight: Wednesday, with its own two meals ahead.
          expect(
            await periodsAt(DateTime.utc(2026, 12, 16, 5)),
            isDay(
              '2026-12-16',
              [
                (MealType.lunch, DateTime.utc(2026, 12, 16, 21, 30), true),
                (MealType.dinner, DateTime.utc(2026, 12, 17, 3, 30), true),
              ],
            ),
          );
          // Summer: Tuesday 30 June turns into Wednesday 1 July at 04:00 UTC.
          expect(
            (await periodsAt(DateTime.utc(2026, 7, 1, 3, 59, 59))).$1,
            '2026-06-30',
          );
          expect(
            (await periodsAt(DateTime.utc(2026, 7, 1, 4))).$1,
            '2026-07-01',
          );
          // Friday night turns into Saturday, which has no meals; Saturday night into Sunday, which has two.
          expect(
            await periodsAt(DateTime.utc(2026, 12, 19, 5)),
            isDay(
              '2026-12-19',
              <(MealType, DateTime, bool)>[],
            ),
          );
          expect(
            (await periodsAt(DateTime.utc(2026, 12, 20, 5))).$2,
            hasLength(2),
          );
        });

        test('then the table itself lists exactly the paper\'s meals', () {
          expect(mealTable.keys.toSet(), {
            DateTime.sunday,
            DateTime.monday,
            DateTime.tuesday,
            DateTime.wednesday,
            DateTime.thursday,
            DateTime.friday,
          });
          for (final day in [
            DateTime.sunday,
            DateTime.monday,
            DateTime.tuesday,
            DateTime.wednesday,
            DateTime.thursday,
          ]) {
            expect(mealTable[day], {
              MealType.lunch: SettingKeys.lunchReleaseSunThu,
              MealType.dinner: SettingKeys.dinnerReleaseSunThu,
            });
          }
          expect(mealTable[DateTime.friday], {
            MealType.lunch: SettingKeys.lunchReleaseFri,
          });
          expect(mealTable[DateTime.saturday], isNull);
          expect(MealType.values, [MealType.lunch, MealType.dinner]);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when the college\'s clock is compared with PostgreSQL\'s own time '
          'zone database', () {
        test('then every half hour of 2020 to 2031 shows the same wall clock '
            'and weekday', () async {
          final rows = await session.db.unsafeQuery(
            'SELECT extract(epoch FROM g)::bigint, '
            "to_char(g AT TIME ZONE 'America/New_York', "
            "'YYYY-MM-DD HH24:MI:SS ID') "
            "FROM generate_series('2020-01-01 00:00:00+00'::timestamptz, "
            "'2032-01-01 00:00:00+00'::timestamptz, interval '30 minutes') g",
          );
          expect(rows.length, greaterThan(200000));
          String two(int n) => n.toString().padLeft(2, '0');
          var wrong = 0;
          String? first;
          for (final r in rows) {
            final moment = DateTime.fromMillisecondsSinceEpoch(
              (r[0] as int) * 1000,
              isUtc: true,
            );
            final wall = collegeWall(moment);
            final ours =
                '${wall.dayText} ${two(wall.hour)}:${two(wall.minute)}:'
                '${two(wall.second)} ${wall.weekday}';
            if (ours != r[1]) {
              wrong++;
              first ??= '$moment: ours $ours, PostgreSQL ${r[1]}';
            }
          }
          expect(wrong, 0, reason: first);
        });

        test('then every minute of the four hours around each change of the '
            'clocks, 2020 to 2031, shows the same wall clock', () async {
          // The changes are at 07:00 UTC (March) and 06:00 UTC (November) on a Sunday; every Sunday of those
          // two months is covered, from 04:00 to 09:00 UTC.
          final rows = await session.db.unsafeQuery(
            'SELECT extract(epoch FROM m)::bigint, '
            "to_char(m AT TIME ZONE 'America/New_York', 'YYYY-MM-DD HH24:MI') "
            "FROM generate_series('2020-01-01 04:00:00+00'::timestamptz, "
            "'2031-12-31 04:00:00+00'::timestamptz, interval '1 day') d, "
            "generate_series(d, d + interval '5 hours', interval '1 minute') m "
            'WHERE extract(month FROM d) IN (3, 11) '
            'AND extract(isodow FROM d) = 7',
          );
          expect(rows.length, greaterThan(30000));
          String two(int n) => n.toString().padLeft(2, '0');
          for (final r in rows) {
            final moment = DateTime.fromMillisecondsSinceEpoch(
              (r[0] as int) * 1000,
              isUtc: true,
            );
            final wall = collegeWall(moment);
            final ours =
                '${wall.dayText} ${two(wall.hour)}:${two(wall.minute)}';
            if (ours != r[1]) fail('$moment: ours $ours, PostgreSQL ${r[1]}');
          }
        });

        test('then every half hour on the wall clock from 3:00 AM to '
            'midnight, every day of 2020 to 2031, happens at the same '
            'moment', () async {
          // 3:00 AM onward leaves out the two odd hours of the year (the one that never happens and the one
          // that happens twice), which no meal time is near; midnight and 12:30 AM are added back below.
          final rows = await session.db.unsafeQuery(
            "SELECT to_char(d, 'YYYY-MM-DD'), minutes, "
            "extract(epoch FROM ((d + minutes * interval '1 minute') "
            "AT TIME ZONE 'America/New_York'))::bigint "
            "FROM generate_series('2020-01-01'::timestamp, "
            "'2031-12-31'::timestamp, interval '1 day') d, "
            'unnest(@minutes::int[]) minutes',
            parameters: QueryParameters.named({
              'minutes': [
                0,
                30,
                for (var m = 180; m < 24 * 60; m += 30) m,
                // The three posted release times and the last minute of the day.
                13 * 60 + 30,
                16 * 60 + 30,
                22 * 60 + 30,
                23 * 60 + 59,
              ],
            }),
          );
          expect(rows.length, greaterThan(190000));
          for (final r in rows) {
            final day = collegeDayParts(r[0] as String);
            final minutes = r[1] as int;
            final ours = collegeInstant(
              day.year,
              day.month,
              day.day,
              minutes ~/ 60,
              minutes % 60,
            );
            final theirs = DateTime.fromMillisecondsSinceEpoch(
              (r[2] as int) * 1000,
              isUtc: true,
            );
            if (ours != theirs) {
              fail('${r[0]} at $minutes minutes: ours $ours, theirs $theirs');
            }
          }
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a developer changes the meal rules', () {
        late College college;
        late TestStudent giver;
        late TestStudent other;

        setUp(() async {
          college = await newCollege();
          giver = await studentOf(college);
          other = await studentOf(college);
        });

        test('then the Rules page lists the three release times, the '
            'one-claim switch, with the paper\'s times as defaults', () async {
          final list = await endpoints.admin.listSettings(developer.calls);
          expect(list.outcome.code, OutcomeCode.success);
          final meals = [
            for (final row in list.settings)
              if (row.group == 'Meals')
                (row.key, row.defaultValue, row.kind, row.min, row.max),
          ];
          expect(meals, [
            (
              'meals.lunch_release_sun_thu',
              '990',
              SettingKind.whole_number,
              0.0,
              1439.0,
            ),
            (
              'meals.lunch_release_fri',
              '810',
              SettingKind.whole_number,
              0.0,
              1439.0,
            ),
            (
              'meals.dinner_release_sun_thu',
              '1350',
              SettingKind.whole_number,
              0.0,
              1439.0,
            ),
            (
              'meals.one_claim_per_meal',
              '1',
              SettingKind.whole_number,
              0.0,
              1.0,
            ),
          ]);
          // 990 minutes is 4:30 PM, 810 is 1:30 PM, 1350 is 10:30 PM.
          expect((990 ~/ 60, 990 % 60), (16, 30));
          expect((810 ~/ 60, 810 % 60), (13, 30));
          expect((1350 ~/ 60, 1350 % 60), (22, 30));
        });

        test('then a new release time moves that meal for every day it '
            'covers, and a meal already given keeps the time it was given '
            'with', () async {
          final early = await given(giver, MealType.lunch);
          expect((await row(early)).releaseAt, tuesdayLunchRelease);

          // 3:00 PM instead of 4:30 PM: 15 x 60 = 900 minutes after midnight.
          await rule(SettingKeys.lunchReleaseSunThu, '900');
          final periods = (await today(other)).periods;
          expect(periods.first.type, MealType.lunch);
          expect(periods.first.releaseAt, DateTime.utc(2026, 12, 15, 20));
          // Dinner did not move.
          expect(periods.last.releaseAt, tuesdayDinnerRelease);
          // The meal given before the change still ends at 4:30 PM.
          expect((await row(early)).releaseAt, tuesdayLunchRelease);
          expect(
            (await today(other)).offers.single.releaseAt,
            tuesdayLunchRelease,
          );
          // A lunch given now ends at 3:00 PM; past 3:00 PM none can be given.
          final now = await given(other, MealType.lunch);
          expect((await row(now)).releaseAt, DateTime.utc(2026, 12, 15, 20));
          clockNow = DateTime.utc(2026, 12, 15, 20);
          final third = await studentOf(college);
          refused(
            (await give(third, MealType.lunch)).outcome,
            'Lunch is already free for everyone since 3:00 PM.',
          );

          // Friday's lunch has its own rule and did not move.
          clockNow = DateTime.utc(2026, 12, 18, 14);
          expect(
            (await today(other)).periods.single.releaseAt,
            DateTime.utc(2026, 12, 18, 18, 30),
          );
          await rule(SettingKeys.lunchReleaseFri, '720');
          expect(
            (await today(other)).periods.single.releaseAt,
            DateTime.utc(2026, 12, 18, 17),
          );
        });

        test('then a time outside the day is refused and changes '
            'nothing', () async {
          for (final value in ['1440', '-1', '16:30', '990.5']) {
            final set = await endpoints.admin.setSetting(
              developer.calls,
              SettingKeys.dinnerReleaseSunThu,
              value,
            );
            expect(set.outcome.code, OutcomeCode.invalid_input, reason: value);
          }
          expect(
            (await today(other)).periods.last.releaseAt,
            tuesdayDinnerRelease,
          );
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a student gives a meal', () {
        late College college;
        late TestStudent giver;
        late TestStudent other;

        setUp(() async {
          college = await newCollege();
          giver = await studentOf(college);
          other = await studentOf(college);
        });

        test('then it is saved for today in their college, open until that '
            'meal\'s release time, and the answer carries the server\'s '
            'clock', () async {
          final result = await give(giver, MealType.lunch);
          expect(result.outcome.code, OutcomeCode.success);
          expect(result.now, tuesdayNoon);
          final offer = result.offer!;
          expect(offer.type, MealType.lunch);
          expect(offer.day, tuesday);
          expect(offer.giverId, giver.id);
          expect(offer.giverUsername, giver.row.username);
          expect(offer.postedAt, tuesdayNoon);
          expect(offer.releaseAt, tuesdayLunchRelease);
          expect(offer.state, MealOfferState.open);
          expect(offer.claimerId, isNull);
          expect(offer.claimerUsername, isNull);
          expect(offer.claimedAt, isNull);
          expect(offer.conversationId, isNull);

          final saved = await row(offer.id);
          expect(saved.collegeId, college.id);
          expect(saved.giverId, giver.id);
          expect(saved.mealType, MealType.lunch);
          expect(saved.day, tuesday);
          expect(saved.releaseAt, tuesdayLunchRelease);
          expect(saved.status, MealOfferState.open);
          expect(saved.createdAt, tuesdayNoon);
          expect(saved.claimerId, isNull);
        });

        test(
          'then other students of the college see it as claimable, and '
          'the giver sees it among their own, not among the others\'',
          () async {
            final lunch = await given(giver, MealType.lunch);
            clockNow = tuesdayNoon.add(const Duration(minutes: 5));
            final dinner = await given(giver, MealType.dinner);

            final theirs = await today(other);
            expect(theirs.now, clockNow);
            expect(theirs.day, tuesday);
            expect(theirs.offers.map((o) => o.id), [lunch, dinner]);
            expect(theirs.offers.map((o) => o.state), [
              MealOfferState.open,
              MealOfferState.open,
            ]);
            expect(theirs.myOffers, isEmpty);
            expect(theirs.myClaims, isEmpty);

            final mine = await today(giver);
            expect(mine.offers, isEmpty);
            expect(mine.myOffers.map((o) => o.id), [lunch, dinner]);
            expect(mine.myClaims, isEmpty);

            // Another college sees nothing of it.
            final outsider = await studentOf(await newCollege());
            final elsewhere = await today(outsider);
            expect(elsewhere.offers, isEmpty);
            expect(elsewhere.periods, hasLength(2));
          },
        );

        test('then a meal that is not served today is refused, in the '
            'paper\'s terms', () async {
          final before = await MealOffer.db.count(session);
          // Friday 18 December, 9:00 AM: lunch only.
          clockNow = DateTime.utc(2026, 12, 18, 14);
          refused(
            (await give(giver, MealType.dinner)).outcome,
            'There is no dinner on Friday.',
          );
          expect(
            (await give(giver, MealType.lunch)).outcome.code,
            OutcomeCode.success,
          );
          // Saturday 19 December: nothing at all.
          clockNow = DateTime.utc(2026, 12, 19, 17);
          for (final type in MealType.values) {
            refused(
              (await give(other, type)).outcome,
              'No meals are listed for Saturday.',
            );
          }
          // Friday night, after midnight UTC but still Friday in New York (8:00 PM): still no dinner.
          clockNow = DateTime.utc(2026, 12, 19, 1);
          refused(
            (await give(other, MealType.dinner)).outcome,
            'There is no dinner on Friday.',
          );
          expect(await MealOffer.db.count(session), before + 1);
        });

        test('then a meal whose release time has come is refused: it is '
            'already free for everyone', () async {
          clockNow = tuesdayLunchRelease.subtract(const Duration(seconds: 1));
          expect(
            (await give(giver, MealType.lunch)).outcome.code,
            OutcomeCode.success,
          );
          clockNow = tuesdayLunchRelease;
          refused(
            (await give(other, MealType.lunch)).outcome,
            'Lunch is already free for everyone since 4:30 PM.',
          );
          // Dinner is still ahead.
          expect(
            (await give(other, MealType.dinner)).outcome.code,
            OutcomeCode.success,
          );
          clockNow = tuesdayDinnerRelease.add(const Duration(minutes: 20));
          final late = await studentOf(college);
          refused(
            (await give(late, MealType.dinner)).outcome,
            'Dinner is already free for everyone since 10:30 PM.',
          );
          // Friday's lunch is released at 1:30 PM.
          clockNow = DateTime.utc(2026, 12, 18, 18, 30);
          refused(
            (await give(late, MealType.lunch)).outcome,
            'Lunch is already free for everyone since 1:30 PM.',
          );
        });

        test('then the same meal cannot be given twice in a day, while the '
            'other meal and the next day\'s can', () async {
          await given(giver, MealType.lunch);
          refused(
            (await give(giver, MealType.lunch)).outcome,
            "You already gave today's lunch.",
          );
          await given(giver, MealType.dinner);
          refused(
            (await give(giver, MealType.dinner)).outcome,
            "You already gave tonight's dinner.",
          );
          // Another student's lunch is their own to give.
          await given(other, MealType.lunch);
          // Wednesday is a new day.
          clockNow = DateTime.utc(2026, 12, 16, 17);
          await given(giver, MealType.lunch);
          expect(
            await MealOffer.db.count(
              session,
              where: (t) => t.giverId.equals(giver.id),
            ),
            3,
          );
        });

        test('then only an onboarded student may give one', () async {
          final staff = await promote(
            sessionBuilder,
            await studentOf(college),
            StudentRole.college_staff,
          );
          refused(
            (await give(staff, MealType.lunch)).outcome,
            'Meals are for students. Sign in with a student account.',
          );
          final fresh = await makeStudent(
            sessionBuilder,
            onboarded: false,
            collegeId: college.id,
          );
          refused(
            (await give(fresh, MealType.lunch)).outcome,
            Reasons.onboardingNeeded,
          );
          // Reading is refused to staff in the same words, and answers with the clock all the same.
          final read = await endpoints.meals.getMealsToday(staff.calls);
          refused(
            read.outcome,
            'Meals are for students. Sign in with a student account.',
          );
          expect(read.now, tuesdayNoon);
          expect(read.day, tuesday);
          expect(read.periods, isEmpty);
          // A request with no request ID is refused before anything is saved.
          final blank = await give(giver, MealType.lunch, ' ');
          expect(blank.outcome.code, OutcomeCode.invalid_input);
          expect(blank.outcome.field, 'requestId');
          expect(
            await MealOffer.db.count(
              session,
              where: (t) => t.collegeId.equals(college.id!),
            ),
            0,
          );
        });

        test('then a developer of the college gives one and reads the day '
            'like any student, while staff stay refused', () async {
          final dev = await promote(
            sessionBuilder,
            await studentOf(college),
            StudentRole.developer,
          );
          final offerId = await given(dev, MealType.lunch);
          final read = await endpoints.meals.getMealsToday(dev.calls);
          expect(read.outcome.code, OutcomeCode.success);
          expect((await row(offerId)).giverId, dev.id);
          final staff = await promote(
            sessionBuilder,
            await studentOf(college),
            StudentRole.college_staff,
          );
          refused(
            (await give(staff, MealType.lunch)).outcome,
            'Meals are for students. Sign in with a student account.',
          );
        });

        test('then a retry with the same request ID returns the first '
            'answer and saves nothing twice, even after the release '
            'time', () async {
          final id = requestId();
          final first = await give(giver, MealType.lunch, id);
          expect(first.outcome.code, OutcomeCode.success);

          clockNow = tuesdayNoon.add(const Duration(minutes: 3));
          final again = await give(giver, MealType.lunch, id);
          expect(again.outcome.code, OutcomeCode.success);
          expect(again.offer!.id, first.offer!.id);
          // The first answer, word for word: its clock too.
          expect(again.toJson(), first.toJson());

          // Past the release time a new request would be refused; the retry still gets the first answer.
          clockNow = tuesdayLunchRelease.add(const Duration(hours: 1));
          final late = await give(giver, MealType.lunch, id);
          expect(late.toJson(), first.toJson());
          expect(
            await MealOffer.db.count(
              session,
              where: (t) => t.giverId.equals(giver.id),
            ),
            1,
          );
        });

        test('then two copies of one request at the same moment save one '
            'meal, and two different requests at the same moment save one '
            'and refuse the other', () async {
          final id = requestId();
          final copies = await Future.wait([
            for (var i = 0; i < 4; i++) give(giver, MealType.lunch, id),
          ]);
          expect(copies.map((r) => r.outcome.code).toSet(), {
            OutcomeCode.success,
          });
          expect(copies.map((r) => r.offer!.id).toSet(), hasLength(1));

          final different = await Future.wait([
            for (var i = 0; i < 4; i++) give(other, MealType.dinner),
          ]);
          expect(
            different.where((r) => r.outcome.code == OutcomeCode.success),
            hasLength(1),
          );
          for (final r in different) {
            if (r.outcome.code == OutcomeCode.success) continue;
            refused(r.outcome, "You already gave tonight's dinner.");
          }
          expect(
            await MealOffer.db.count(
              session,
              where: (t) => t.collegeId.equals(college.id!),
            ),
            2,
          );
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a student claims a meal', () {
        late College college;
        late TestStudent giver;
        late TestStudent claimer;
        late TestStudent third;

        setUp(() async {
          college = await newCollege();
          giver = await studentOf(college);
          claimer = await studentOf(college);
          third = await studentOf(college);
        });

        test('then, in one go: the meal is theirs, LCM writes one status '
            'line into a chat between the two, the giver is told, and nobody '
            'earns interest points', () async {
          final offerId = await given(giver, MealType.dinner);
          // 6:42 PM New York.
          clockNow = DateTime.utc(2026, 12, 15, 23, 42);
          final result = await claimed(claimer, offerId);
          expect(result.now, clockNow);
          final offer = result.offer!;
          expect(offer.state, MealOfferState.claimed);
          expect(offer.claimerId, claimer.id);
          expect(offer.claimerUsername, claimer.row.username);
          expect(offer.claimedAt, clockNow);
          expect(offer.conversationId, isNotNull);

          final saved = await row(offerId);
          expect(saved.status, MealOfferState.claimed);
          expect(saved.claimerId, claimer.id);
          expect(saved.claimedAt, clockNow);
          expect(saved.conversationId, offer.conversationId);

          // The chat: about this meal, with exactly the two of them in it.
          final conversation = (await Conversation.db.findById(
            session,
            offer.conversationId!,
          ))!;
          expect(conversation.contextKind, ConversationContextKind.meal);
          expect(conversation.contextId, offerId);
          expect(conversation.collegeId, college.id);
          final members = await ConversationParticipant.db.find(
            session,
            where: (t) => t.conversationId.equals(conversation.id!),
          );
          expect(members.map((m) => m.studentId).toSet(), {
            giver.id,
            claimer.id,
          });

          // The line: one, of kind status, in the words the app's practice copy writes.
          final lines = await messagesOf(conversation.id!);
          expect(lines, hasLength(1));
          expect(lines.single.kind, MessageKind.status);
          expect(
            lines.single.body,
            "${giver.row.username} gave Tuesday's dinner to "
            '${claimer.row.username}. Claimed 6:42 PM.',
          );
          expect(lines.single.senderId, claimer.id);
          expect(lines.single.createdAt, clockNow);

          // The giver is told once, as meal_claimed about that chat; nobody gets a "message" notification.
          final told = await notices(giver);
          expect(told, hasLength(1));
          expect(told.single.kind, NotificationKind.meal_claimed);
          expect(told.single.actorId, claimer.id);
          expect(told.single.subjectKind, NotificationSubjectKind.conversation);
          expect(told.single.subjectId, conversation.id);
          expect(await notices(claimer), isEmpty);

          // Meals earn no interest points, for either of them, in any category.
          expect(await interestRows(giver), 0);
          expect(await interestRows(claimer), 0);
        });

        test('then claiming a meal they already hold succeeds again and '
            'writes nothing more', () async {
          final offerId = await given(giver, MealType.lunch);
          final first = await claimed(claimer, offerId);
          clockNow = tuesdayNoon.add(const Duration(minutes: 9));
          final again = await claimed(claimer, offerId);
          expect(again.offer!.claimedAt, tuesdayNoon);
          expect(again.offer!.conversationId, first.offer!.conversationId);
          expect(await messagesOf(first.offer!.conversationId!), hasLength(1));
          expect(await notices(giver), hasLength(1));
        });

        test('then the giver and the claimer see who holds it, and nobody '
            'else does', () async {
          final offerId = await given(giver, MealType.lunch);
          final conversationId = (await claimed(
            claimer,
            offerId,
          )).offer!.conversationId;

          final givers = await today(giver);
          expect(givers.myOffers.single.state, MealOfferState.claimed);
          expect(givers.myOffers.single.claimerId, claimer.id);
          expect(givers.myOffers.single.claimerUsername, claimer.row.username);
          expect(givers.myOffers.single.claimedAt, tuesdayNoon);
          expect(givers.myOffers.single.conversationId, conversationId);

          final claimers = await today(claimer);
          expect(claimers.offers, isEmpty);
          expect(claimers.myClaims.single.id, offerId);
          expect(claimers.myClaims.single.state, MealOfferState.claimed);
          expect(claimers.myClaims.single.claimerId, claimer.id);
          expect(claimers.myClaims.single.conversationId, conversationId);
          expect(claimers.myOffers, isEmpty);

          // A third student no longer sees it at all: it cannot be claimed.
          final others = await today(third);
          expect(others.offers, isEmpty);
          expect(others.myClaims, isEmpty);
          // And is told only that someone was faster, not who.
          final late = await claim(third, offerId);
          refused(late.outcome, 'Someone claimed it a moment before you.');
          expect(late.offer, isNull);
        });

        test('then each refusal says why, in plain words, and changes '
            'nothing', () async {
          final offerId = await given(giver, MealType.lunch);
          refused(
            (await claim(giver, offerId)).outcome,
            'This is your own meal, so there is nobody to claim it from.',
          );
          // Another college's meal reads like one that does not exist.
          final outsider = await studentOf(await newCollege());
          refused(
            (await claim(outsider, offerId)).outcome,
            'This meal is no longer on LCM.',
          );
          refused(
            (await claim(claimer, 1 << 40)).outcome,
            'This meal is no longer on LCM.',
          );
          final staff = await promote(
            sessionBuilder,
            await studentOf(college),
            StudentRole.college_staff,
          );
          refused(
            (await claim(staff, offerId)).outcome,
            'Meals are for students. Sign in with a student account.',
          );
          final fresh = await makeStudent(
            sessionBuilder,
            onboarded: false,
            collegeId: college.id,
          );
          refused(
            (await claim(fresh, offerId)).outcome,
            Reasons.onboardingNeeded,
          );
          expect((await row(offerId)).claimerId, isNull);

          // Taken back by its giver.
          expect(
            (await withdraw(giver, offerId)).outcome.code,
            OutcomeCode.success,
          );
          refused(
            (await claim(claimer, offerId)).outcome,
            '${giver.row.username} took this meal back.',
          );

          // Over: its release time has come.
          final dinner = await given(giver, MealType.dinner);
          clockNow = tuesdayDinnerRelease;
          refused(
            (await claim(claimer, dinner)).outcome,
            'Dinner is already free for everyone since 10:30 PM.',
          );
          expect((await row(dinner)).claimerId, isNull);
          expect(
            await Conversation.db.count(
              session,
              where: (t) => t.collegeId.equals(college.id!),
            ),
            0,
          );
        });

        test(
          'then a developer of the college claims one like any student',
          () async {
            final dev = await promote(
              sessionBuilder,
              await studentOf(college),
              StudentRole.developer,
            );
            final offerId = await given(giver, MealType.lunch);
            final result = await claimed(dev, offerId);
            expect(result.offer!.claimerId, dev.id);
            expect((await row(offerId)).claimerId, dev.id);
          },
        );

        test('then with eight students claiming at the same moment exactly '
            'one wins, and there is one status line and one notice', () async {
          final offerId = await given(giver, MealType.lunch);
          final rivals = [
            claimer,
            third,
            for (var i = 0; i < 6; i++) await studentOf(college),
          ];
          final results = await Future.wait([
            for (final rival in rivals) claim(rival, offerId),
          ]);
          final winners = [
            for (var i = 0; i < rivals.length; i++)
              if (results[i].outcome.code == OutcomeCode.success) rivals[i],
          ];
          expect(winners, hasLength(1));
          for (final result in results) {
            if (result.outcome.code == OutcomeCode.success) continue;
            refused(result.outcome, 'Someone claimed it a moment before you.');
          }
          final saved = await row(offerId);
          expect(saved.claimerId, winners.single.id);
          expect(saved.status, MealOfferState.claimed);

          final conversations = await Conversation.db.find(
            session,
            where: (t) =>
                t.contextKind.equals(ConversationContextKind.meal) &
                t.contextId.equals(offerId),
          );
          expect(conversations, hasLength(1));
          expect(conversations.single.id, saved.conversationId);
          final lines = await messagesOf(saved.conversationId!);
          expect(lines, hasLength(1));
          expect(lines.single.senderId, winners.single.id);
          expect(await notices(giver), hasLength(1));
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when the one-claim rule is asked', () {
        late College college;
        late TestStudent first;
        late TestStudent second;
        late TestStudent hungry;

        setUp(() async {
          college = await newCollege();
          first = await studentOf(college);
          second = await studentOf(college);
          hungry = await studentOf(college);
        });

        test('then a student holds one lunch and one dinner at a time, and '
            'must release one to claim another', () async {
          final lunchA = await given(first, MealType.lunch);
          final lunchB = await given(second, MealType.lunch);
          final dinnerA = await given(first, MealType.dinner);
          final dinnerB = await given(second, MealType.dinner);

          await claimed(hungry, lunchA);
          refused(
            (await claim(hungry, lunchB)).outcome,
            'You already hold a lunch today. Release it to claim another.',
          );
          // A dinner is another meal time.
          await claimed(hungry, dinnerA);
          refused(
            (await claim(hungry, dinnerB)).outcome,
            'You already hold a dinner today. Release it to claim another.',
          );
          expect((await row(lunchB)).claimerId, isNull);
          expect((await row(dinnerB)).claimerId, isNull);

          // Releasing makes room.
          expect(
            (await release(hungry, lunchA)).outcome.code,
            OutcomeCode.success,
          );
          await claimed(hungry, lunchB);
          // And the released one can be claimed by them again only after releasing the second.
          refused(
            (await claim(hungry, lunchA)).outcome,
            'You already hold a lunch today. Release it to claim another.',
          );
          // The rule is per student: someone else takes the lunch they released.
          await claimed(second, lunchA);
        });

        test('then a claim of an earlier day does not count', () async {
          final monday = DateTime.utc(2026, 12, 14, 17);
          clockNow = monday;
          await claimed(hungry, await given(first, MealType.lunch));
          clockNow = tuesdayNoon;
          await claimed(hungry, await given(first, MealType.lunch));
        });

        test('then one student claiming two lunches at the same moment gets '
            'exactly one', () async {
          final lunches = [
            await given(first, MealType.lunch),
            await given(second, MealType.lunch),
            await given(await studentOf(college), MealType.lunch),
          ];
          final results = await Future.wait([
            for (final id in lunches) claim(hungry, id),
          ]);
          expect(
            results.where((r) => r.outcome.code == OutcomeCode.success),
            hasLength(1),
          );
          for (final r in results) {
            if (r.outcome.code == OutcomeCode.success) continue;
            refused(
              r.outcome,
              'You already hold a lunch today. Release it to claim another.',
            );
          }
          expect(
            await MealOffer.db.count(
              session,
              where: (t) => t.claimerId.equals(hungry.id),
            ),
            1,
          );
        });

        test('then a developer can switch it off, and on again', () async {
          final lunchA = await given(first, MealType.lunch);
          final lunchB = await given(second, MealType.lunch);
          await claimed(hungry, lunchA);

          await rule(SettingKeys.oneClaimPerMeal, '0');
          await claimed(hungry, lunchB);
          final mine = await today(hungry);
          expect(mine.myClaims.map((o) => o.id).toSet(), {lunchA, lunchB});

          await endpoints.admin.setSetting(
            developer.calls,
            SettingKeys.oneClaimPerMeal,
            '1',
          );
          final lunchC = await given(await studentOf(college), MealType.lunch);
          refused(
            (await claim(hungry, lunchC)).outcome,
            'You already hold a lunch today. Release it to claim another.',
          );
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when the student who claimed a meal releases it', () {
        late College college;
        late TestStudent giver;
        late TestStudent claimer;
        late TestStudent third;

        setUp(() async {
          college = await newCollege();
          giver = await studentOf(college);
          claimer = await studentOf(college);
          third = await studentOf(college);
        });

        test('then it is open again, a second status line records it, and '
            'the giver is told', () async {
          final offerId = await given(giver, MealType.lunch);
          final conversationId = (await claimed(
            claimer,
            offerId,
          )).offer!.conversationId!;
          clockNow = tuesdayNoon.add(const Duration(minutes: 30));
          final result = await release(claimer, offerId);
          expect(result.outcome.code, OutcomeCode.success);
          expect(result.now, clockNow);
          expect(result.offer!.state, MealOfferState.open);
          expect(result.offer!.claimerId, isNull);
          expect(result.offer!.conversationId, isNull);

          final saved = await row(offerId);
          expect(saved.status, MealOfferState.open);
          expect(saved.claimerId, isNull);
          expect(saved.claimedAt, isNull);
          expect(saved.conversationId, isNull);

          final lines = await messagesOf(conversationId);
          expect(lines.map((m) => m.kind), [
            MessageKind.status,
            MessageKind.status,
          ]);
          expect(
            lines.last.body,
            "${claimer.row.username} released Tuesday's lunch. "
            'It is up for a claim again until 4:30 PM.',
          );
          expect(lines.last.senderId, claimer.id);

          final told = await notices(giver);
          expect(told.map((n) => n.kind), [
            NotificationKind.meal_claimed,
            NotificationKind.meal_released,
          ]);
          expect(told.last.actorId, claimer.id);
          expect(told.last.subjectKind, NotificationSubjectKind.conversation);
          expect(told.last.subjectId, conversationId);

          // Everyone can claim it again; the giver's row shows it open.
          expect((await today(third)).offers.single.id, offerId);
          expect((await today(claimer)).offers.single.id, offerId);
          expect((await today(claimer)).myClaims, isEmpty);
          expect(
            (await today(giver)).myOffers.single.state,
            MealOfferState.open,
          );
        });

        test('then another student who claims it gets a chat of their own '
            'with the giver, and the first claimer who claims it again gets '
            'their old chat', () async {
          final offerId = await given(giver, MealType.lunch);
          final firstChat = (await claimed(
            claimer,
            offerId,
          )).offer!.conversationId!;
          await release(claimer, offerId);

          final thirdChat = (await claimed(
            third,
            offerId,
          )).offer!.conversationId!;
          expect(thirdChat, isNot(firstChat));
          expect(await messagesOf(thirdChat), hasLength(1));
          await release(third, offerId);

          final again = (await claimed(
            claimer,
            offerId,
          )).offer!.conversationId!;
          expect(again, firstChat);
          final lines = await messagesOf(firstChat);
          expect(lines, hasLength(3));
          expect(lines.every((m) => m.kind == MessageKind.status), isTrue);
          expect(lines.last.body, contains('gave Tuesday\'s lunch to'));
        });

        test('then only the student who holds it may release it', () async {
          final offerId = await given(giver, MealType.lunch);
          // Nobody holds it yet.
          refused(
            (await release(claimer, offerId)).outcome,
            'Only the student who claimed this meal can release it.',
          );
          await claimed(claimer, offerId);
          for (final who in [giver, third]) {
            refused(
              (await release(who, offerId)).outcome,
              'Only the student who claimed this meal can release it.',
            );
          }
          final outsider = await studentOf(await newCollege());
          refused(
            (await release(outsider, offerId)).outcome,
            'This meal is no longer on LCM.',
          );
          refused(
            (await release(claimer, 1 << 40)).outcome,
            'This meal is no longer on LCM.',
          );
          expect((await row(offerId)).claimerId, claimer.id);
        });

        test('then past the release time there is nothing to give back: it '
            'is refused and the meal stays theirs on the record', () async {
          final offerId = await given(giver, MealType.lunch);
          final conversationId = (await claimed(
            claimer,
            offerId,
          )).offer!.conversationId!;
          clockNow = tuesdayLunchRelease;
          refused(
            (await release(claimer, offerId)).outcome,
            'This meal already ended at 4:30 PM.',
          );
          final saved = await row(offerId);
          expect(saved.claimerId, claimer.id);
          expect(saved.conversationId, conversationId);
          expect(await messagesOf(conversationId), hasLength(1));
          expect(await notices(giver), hasLength(1));
          // One second earlier it would have been released.
          final dinner = await given(third, MealType.dinner);
          await claimed(claimer, dinner);
          clockNow = tuesdayDinnerRelease.subtract(const Duration(seconds: 1));
          expect(
            (await release(claimer, dinner)).outcome.code,
            OutcomeCode.success,
          );
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a giver takes a meal back', () {
        late College college;
        late TestStudent giver;
        late TestStudent other;

        setUp(() async {
          college = await newCollege();
          giver = await studentOf(college);
          other = await studentOf(college);
        });

        test('then an unclaimed meal is withdrawn, nobody can claim it, and '
            'it can be given again', () async {
          final offerId = await given(giver, MealType.lunch);
          final result = await withdraw(giver, offerId);
          expect(result.outcome.code, OutcomeCode.success);
          expect(result.now, tuesdayNoon);
          expect(result.offer!.state, MealOfferState.withdrawn);
          expect((await row(offerId)).status, MealOfferState.withdrawn);

          expect((await today(other)).offers, isEmpty);
          expect(
            (await today(giver)).myOffers.single.state,
            MealOfferState.withdrawn,
          );
          refused(
            (await withdraw(giver, offerId)).outcome,
            'You already took this meal back.',
          );

          // They changed their mind, and may change it again.
          final second = await given(giver, MealType.lunch);
          expect(second, isNot(offerId));
          expect((await today(other)).offers.single.id, second);
          expect((await today(giver)).myOffers.map((o) => o.state), [
            MealOfferState.withdrawn,
            MealOfferState.open,
          ]);
        });

        test('then only its giver may, only while nobody has claimed it, '
            'and only before its release time', () async {
          final offerId = await given(giver, MealType.lunch);
          refused(
            (await withdraw(other, offerId)).outcome,
            'Only the student who gave this meal can take it back.',
          );
          final outsider = await studentOf(await newCollege());
          refused(
            (await withdraw(outsider, offerId)).outcome,
            'This meal is no longer on LCM.',
          );
          refused(
            (await withdraw(giver, 1 << 40)).outcome,
            'This meal is no longer on LCM.',
          );

          await claimed(other, offerId);
          refused(
            (await withdraw(giver, offerId)).outcome,
            '${other.row.username} already claimed it, so it is theirs now.',
          );
          expect((await row(offerId)).status, MealOfferState.claimed);

          final dinner = await given(giver, MealType.dinner);
          clockNow = tuesdayDinnerRelease;
          refused(
            (await withdraw(giver, dinner)).outcome,
            'This meal already ended at 10:30 PM.',
          );
          expect((await row(dinner)).status, MealOfferState.open);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when the meal pass is asked for', () {
        late College college;
        late TestStudent giver;
        late TestStudent claimer;
        late TestStudent third;

        setUp(() async {
          college = await newCollege();
          giver = await studentOf(college);
          claimer = await studentOf(college);
          third = await studentOf(college);
        });

        test('then the giver and the claimer get it: who gives which meal of '
            'which day to whom, claimed when, good until when, and the '
            'server\'s clock', () async {
          final offerId = await given(giver, MealType.dinner);
          clockNow = DateTime.utc(2026, 12, 15, 23, 42);
          await claimed(claimer, offerId);
          clockNow = DateTime.utc(2026, 12, 15, 23, 50, 7);

          for (final who in [giver, claimer]) {
            final result = await pass(who, offerId);
            expect(result.outcome.code, OutcomeCode.success);
            expect(result.now, clockNow);
            final p = result.pass!;
            expect(p.offerId, offerId);
            expect(p.giverId, giver.id);
            expect(p.giverUsername, giver.row.username);
            expect(p.receiverId, claimer.id);
            expect(p.receiverUsername, claimer.row.username);
            expect(p.type, MealType.dinner);
            expect(p.day, tuesday);
            expect(p.claimedAt, DateTime.utc(2026, 12, 15, 23, 42));
            expect(p.goodUntil, tuesdayDinnerRelease);
          }
        });

        test('then everyone else is refused in the same words as for a meal '
            'that does not exist', () async {
          final offerId = await given(giver, MealType.lunch);
          await claimed(claimer, offerId);
          const gone = 'This meal is no longer on LCM.';

          final missing = await pass(claimer, 1 << 40);
          refused(missing.outcome, gone);
          expect(missing.pass, isNull);
          expect(missing.now, tuesdayNoon);

          final stranger = await pass(third, offerId);
          refused(stranger.outcome, gone);
          expect(stranger.pass, isNull);
          expect(stranger.outcome.toJson(), missing.outcome.toJson());

          final outsider = await studentOf(await newCollege());
          expect(
            (await pass(outsider, offerId)).outcome.toJson(),
            missing.outcome.toJson(),
          );
          final staff = await promote(
            sessionBuilder,
            await studentOf(college),
            StudentRole.college_staff,
          );
          refused(
            (await pass(staff, offerId)).outcome,
            'Meals are for students. Sign in with a student account.',
          );
        });

        test('then a meal nobody holds has no pass: its giver is told so, '
            'and anyone else learns nothing', () async {
          final offerId = await given(giver, MealType.lunch);
          refused(
            (await pass(giver, offerId)).outcome,
            'Nobody holds this meal right now, so it has no pass.',
          );
          refused(
            (await pass(third, offerId)).outcome,
            'This meal is no longer on LCM.',
          );
          // Claimed and given back: the student who released it is no longer on it.
          await claimed(claimer, offerId);
          await release(claimer, offerId);
          refused(
            (await pass(claimer, offerId)).outcome,
            'This meal is no longer on LCM.',
          );
          refused(
            (await pass(giver, offerId)).outcome,
            'Nobody holds this meal right now, so it has no pass.',
          );
        });

        test('then past the release time the pass is still answered, with a '
            'clock that shows it is over', () async {
          final offerId = await given(giver, MealType.lunch);
          await claimed(claimer, offerId);
          clockNow = tuesdayLunchRelease.add(const Duration(minutes: 1));
          final result = await pass(claimer, offerId);
          expect(result.outcome.code, OutcomeCode.success);
          expect(result.pass!.goodUntil, tuesdayLunchRelease);
          expect(result.now.isAfter(result.pass!.goodUntil), isTrue);
          // Days later too: it is the record of the meal.
          clockNow = DateTime.utc(2026, 12, 20, 17);
          expect((await pass(giver, offerId)).pass!.receiverId, claimer.id);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when LCM writes a status line', () {
        late College college;
        late TestStudent giver;
        late TestStudent claimer;

        setUp(() async {
          college = await newCollege();
          giver = await studentOf(college);
          claimer = await studentOf(college);
        });

        test('then the chat\'s read calls say which messages are status '
            'lines, and the Chats list shows the meal, the line and an '
            'unread count for the giver only', () async {
          final offerId = await given(giver, MealType.lunch);
          final conversationId = (await claimed(
            claimer,
            offerId,
          )).offer!.conversationId!;
          final line =
              "${giver.row.username} gave Tuesday's lunch to "
              '${claimer.row.username}. Claimed 12:00 PM.';

          for (final who in [giver, claimer]) {
            final read = await endpoints.chat.getMessages(
              who.calls,
              conversationId,
              pageSize: 50,
            );
            expect(read.outcome.code, OutcomeCode.success);
            expect(read.messages.single.kind, MessageKind.status);
            expect(read.messages.single.body, line);
            expect(read.messages.single.senderId, claimer.id);
          }

          final givers = (await endpoints.chat.listMyConversations(
            giver.calls,
            pageSize: 30,
          )).items.single;
          expect(givers.id, conversationId);
          expect(givers.contextKind, ConversationContextKind.meal);
          expect(givers.contextId, offerId);
          expect(givers.contextTitle, 'Lunch, Tue 15 Dec');
          expect(givers.contextAvailable, isTrue);
          expect(givers.otherStudentId, claimer.id);
          expect(givers.lastMessagePreview, line);
          expect(givers.lastMessageKind, MessageKind.status);
          // News for the giver; no news for the student whose own claim it reports.
          expect(givers.unreadCount, 1);
          final claimers = (await endpoints.chat.listMyConversations(
            claimer.calls,
            pageSize: 30,
          )).items.single;
          expect(claimers.unreadCount, 0);
          expect(claimers.lastMessageKind, MessageKind.status);
          expect(claimers.otherStudentId, giver.id);

          // The two write to each other in it like in any chat; what they type is an ordinary message.
          final typed = await endpoints.chat.sendMessage(
            giver.calls,
            conversationId,
            'Enjoy it. Counter 2.',
            requestId(),
          );
          expect(typed.outcome.code, OutcomeCode.success);
          expect(typed.message!.kind, MessageKind.text);
          final after = (await endpoints.chat.listMyConversations(
            claimer.calls,
            pageSize: 30,
          )).items.single;
          expect(after.lastMessageKind, MessageKind.text);
          expect(after.unreadCount, 1);
          // Past its release time the meal is no longer available, and the chat stays.
          clockNow = tuesdayLunchRelease;
          final later = (await endpoints.chat.listMyConversations(
            giver.calls,
            pageSize: 30,
          )).items.single;
          expect(later.contextAvailable, isFalse);
          expect(later.contextTitle, 'Lunch, Tue 15 Dec');
        });

        test(
          'then both students\' streams carry it once it is saved',
          () async {
            final offerId = await given(giver, MealType.lunch);
            final giverEvents = <ConversationEvent>[];
            final claimerEvents = <ConversationEvent>[];
            final subs = [
              endpoints.chat
                  .watchMyConversations(giver.calls)
                  .listen(giverEvents.add),
              endpoints.chat
                  .watchMyConversations(claimer.calls)
                  .listen(claimerEvents.add),
            ];
            await flushEventQueue();
            final conversationId = (await claimed(
              claimer,
              offerId,
            )).offer!.conversationId!;
            await flushEventQueue();
            for (final events in [giverEvents, claimerEvents]) {
              expect(events, hasLength(1));
              expect(events.single.conversationId, conversationId);
              expect(events.single.message.kind, MessageKind.status);
            }
            for (final sub in subs) {
              await sub.cancel();
            }
          },
        );

        test('then no call a student can make writes one: what they send is '
            'always an ordinary message, and nobody starts a meal chat by '
            'writing', () async {
          final offerId = await given(giver, MealType.lunch);
          // Nobody can open a chat about a meal with words of their own, before or after the claim.
          final before = await endpoints.chat.startConversation(
            claimer.calls,
            ConversationContextKind.meal,
            offerId,
            'Can I have it?',
            requestId(),
          );
          expect(before.outcome.code, OutcomeCode.forbidden);
          expect(
            await Conversation.db.count(
              session,
              where: (t) =>
                  t.contextKind.equals(ConversationContextKind.meal) &
                  t.contextId.equals(offerId),
            ),
            0,
          );

          final conversationId = (await claimed(
            claimer,
            offerId,
          )).offer!.conversationId!;
          // A message that copies LCM's own sentence is still only a message someone typed.
          final forged =
              "${giver.row.username} gave Tuesday's dinner to "
              '${claimer.row.username}. Claimed 6:42 PM.';
          final sent = await endpoints.chat.sendMessage(
            claimer.calls,
            conversationId,
            forged,
            requestId(),
          );
          expect(sent.outcome.code, OutcomeCode.success);
          expect(sent.message!.kind, MessageKind.text);
          final again = await endpoints.chat.startConversation(
            claimer.calls,
            ConversationContextKind.meal,
            offerId,
            forged,
            requestId(),
          );
          expect(again.outcome.code, OutcomeCode.forbidden);

          final saved = await messagesOf(conversationId);
          expect(saved.map((m) => m.kind), [
            MessageKind.status,
            MessageKind.text,
          ]);
          // Exactly one status line exists in this college, and it is the claim's.
          final statusLines = await session.db.unsafeQuery(
            'SELECT count(*) FROM message m '
            'JOIN conversation c ON c.id = m.conversation_id '
            "WHERE c.college_id = @college AND m.kind = 'status'",
            parameters: QueryParameters.named({'college': college.id}),
          );
          expect(statusLines.first[0], 1);
          // The database takes no other word for a message's kind.
          await expectLater(
            session.db.unsafeExecute(
              "UPDATE message SET kind = 'system' WHERE id = @id",
              parameters: QueryParameters.named({'id': saved.first.id}),
            ),
            throwsA(isA<DatabaseException>()),
          );
        });

        test('then a message saved before the kind existed reads as an '
            'ordinary one', () async {
          // What an old stored answer looks like: a message with no kind in it.
          final old = MessageView.fromJson({
            'id': 1,
            'conversationId': 2,
            'senderId': 3,
            'body': 'Is it still available?',
            'createdAt': '2026-11-30T12:00:00.000Z',
          });
          expect(old.kind, MessageKind.text);
          // And the column's default, for a row inserted without naming it.
          final listingId = (await endpoints.listings.createListing(
            giver.calls,
            fixedDraft(),
            requestId(),
          )).listingId!;
          final started = await endpoints.chat.startConversation(
            claimer.calls,
            ConversationContextKind.listing,
            listingId,
            'Is it still available?',
            requestId(),
          );
          await session.db.unsafeExecute(
            'INSERT INTO message (conversation_id, sender_id, body) '
            "VALUES (@c, @s, 'A row with no kind named.')",
            parameters: QueryParameters.named({
              'c': started.conversationId,
              's': claimer.id,
            }),
          );
          final read = await endpoints.chat.getMessages(
            claimer.calls,
            started.conversationId!,
            pageSize: 50,
          );
          expect(read.messages.map((m) => m.kind), [
            MessageKind.text,
            MessageKind.text,
          ]);
        });

        test('then it never counts as someone having written: not for '
            'naming a buyer, not for rating a service, not for who wrote '
            'last', () async {
          const messaging = MessagingService();
          Future<void> lcmLine(
            ConversationContextKind kind,
            int contextId, {
            required TestStudent owner,
            required TestStudent other,
          }) async {
            final line = await session.db.transaction(
              (tx) => messaging.statusLineLocked(
                session,
                tx,
                contextKind: kind,
                contextId: contextId,
                collegeId: college.id!,
                ownerId: owner.id,
                otherId: other.id,
                causedById: owner.id,
                body: 'LCM noted that something happened here.',
                at: DateTime.now().toUtc(),
              ),
            );
            await messaging.publishStatusLine(session, line);
          }

          // A listing: the buyer wrote, and LCM wrote a line "about" the seller. The seller has not written.
          final seller = giver;
          final buyer = claimer;
          final listingId = (await endpoints.listings.createListing(
            seller.calls,
            fixedDraft(),
            requestId(),
          )).listingId!;
          final chat = await endpoints.chat.startConversation(
            buyer.calls,
            ConversationContextKind.listing,
            listingId,
            'Is it still available?',
            requestId(),
          );
          await lcmLine(
            ConversationContextKind.listing,
            listingId,
            owner: seller,
            other: buyer,
          );
          // The line went into their one chat and made no second one.
          final lines = await messagesOf(chat.conversationId!);
          expect(lines.map((m) => m.kind), [
            MessageKind.text,
            MessageKind.status,
          ]);
          expect(lines.last.senderId, seller.id);
          var candidates = await endpoints.listings.getMySaleCandidates(
            seller.calls,
            listingId,
          );
          expect(candidates.outcome.code, OutcomeCode.success);
          expect(candidates.candidates, isEmpty);
          // Once the seller really writes, the buyer can be named.
          await endpoints.chat.sendMessage(
            seller.calls,
            chat.conversationId!,
            'Yes, it is.',
            requestId(),
          );
          candidates = await endpoints.listings.getMySaleCandidates(
            seller.calls,
            listingId,
          );
          expect(candidates.candidates.single.studentId, buyer.id);

          // A service: the customer wrote, LCM wrote a line "about" the owner. Rating it needs both to have
          // written.
          final tutoring = (await Category.db.findFirstRow(
            session,
            where: (t) => t.slug.equals('tutoring-lessons'),
          ))!;
          final service = await Service.db.insertRow(
            session,
            Service(
              collegeId: college.id!,
              ownerId: seller.id,
              categoryId: tutoring.id!,
              name: 'Calculus tutoring',
              description: 'An hour at a time.',
              status: ServiceStatus.available,
            ),
          );
          final serviceChat = await endpoints.chat.startConversation(
            buyer.calls,
            ConversationContextKind.service,
            service.id!,
            'Are you free on Sunday?',
            requestId(),
          );
          await lcmLine(
            ConversationContextKind.service,
            service.id!,
            owner: seller,
            other: buyer,
          );
          final early = await endpoints.ratings.rateService(
            buyer.calls,
            service.id!,
            5,
          );
          expect(early.outcome.code, OutcomeCode.forbidden);
          expect(early.refusal, RatingRefusal.chat_first);
          // The owner's dashboard: the customer wrote last, whatever LCM added after.
          final board = await endpoints.business.getMyBusiness(seller.calls);
          expect(board.outcome.code, OutcomeCode.success);
          expect(
            board.business!.inbox.single.conversationId,
            serviceChat.conversationId,
          );
          expect(board.business!.inbox.single.fromOther, isTrue);

          await endpoints.chat.sendMessage(
            seller.calls,
            serviceChat.conversationId!,
            'Sunday at two.',
            requestId(),
          );
          final rated = await endpoints.ratings.rateService(
            buyer.calls,
            service.id!,
            5,
          );
          expect(rated.outcome.code, OutcomeCode.success);
        });

        test('then the dashboard\'s message counts are of messages students '
            'wrote', () async {
          final offerId = await given(giver, MealType.lunch);
          final conversationId = (await claimed(
            claimer,
            offerId,
          )).offer!.conversationId!;
          await endpoints.chat.sendMessage(
            giver.calls,
            conversationId,
            'See you at the counter.',
            requestId(),
          );
          final summary = await endpoints.admin.getCollegeSummary(
            developer.calls,
            collegeId: college.id,
          );
          expect(summary.outcome.code, OutcomeCode.success);
          expect(summary.summary!.conversations, 1);
          expect(summary.summary!.messages, 1);
          expect(summary.summary!.daily.last.messages, 1);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a meal\'s release time passes with no worker running', () {
        late College college;
        late TestStudent giver;
        late TestStudent claimer;
        late TestStudent third;

        setUp(() async {
          college = await newCollege();
          giver = await studentOf(college);
          claimer = await studentOf(college);
          third = await studentOf(college);
        });

        test('then every rule treats it as over from that moment, before '
            'anything has marked its row', () async {
          final unclaimed = await given(giver, MealType.lunch);
          final held = await given(third, MealType.lunch);
          await claimed(claimer, held);
          final dinner = await given(giver, MealType.dinner);

          clockNow = tuesdayLunchRelease;
          // Nothing has read "today" since, so the rows still say open and claimed.
          expect((await row(unclaimed)).status, MealOfferState.open);
          expect((await row(held)).status, MealOfferState.claimed);
          refused(
            (await claim(third, unclaimed)).outcome,
            'Lunch is already free for everyone since 4:30 PM.',
          );
          refused(
            (await withdraw(giver, unclaimed)).outcome,
            'This meal already ended at 4:30 PM.',
          );
          refused(
            (await release(claimer, held)).outcome,
            'This meal already ended at 4:30 PM.',
          );
          expect((await row(unclaimed)).status, MealOfferState.open);
          expect((await row(held)).status, MealOfferState.claimed);

          // Reading "today" shows them over, and marks the rows with one statement. Dinner is untouched.
          final seen = await today(third);
          expect(seen.offers.map((o) => o.id), [dinner]);
          expect(seen.myOffers.single.id, held);
          expect(seen.myOffers.single.state, MealOfferState.over);
          expect(seen.myOffers.single.claimerId, claimer.id);
          expect((await row(unclaimed)).status, MealOfferState.over);
          expect((await row(held)).status, MealOfferState.over);
          expect((await row(dinner)).status, MealOfferState.open);
          // What was claimed stays on the record: the claimer's own list and the pass.
          final mine = await today(claimer);
          expect(mine.myClaims.single.id, held);
          expect(mine.myClaims.single.state, MealOfferState.over);
          expect((await row(held)).claimerId, claimer.id);
          expect((await pass(claimer, held)).outcome.code, OutcomeCode.success);
          expect((await today(giver)).myOffers.map((o) => o.state), [
            MealOfferState.over,
            MealOfferState.open,
          ]);
        });

        test('then the sweep marks only what is past its time, whatever '
            'college it is in, and running it again changes nothing', () async {
          final lunch = await given(giver, MealType.lunch);
          final dinner = await given(giver, MealType.dinner);
          final taken = await given(third, MealType.lunch);
          await withdraw(third, taken);
          clockNow = tuesdayLunchRelease.add(const Duration(minutes: 1));
          // A student of ANOTHER college reads their own "today": the one statement covers every college.
          await today(await studentOf(await newCollege()));
          expect((await row(lunch)).status, MealOfferState.over);
          expect((await row(dinner)).status, MealOfferState.open);
          expect((await row(taken)).status, MealOfferState.withdrawn);
          expect(await const MealsService().sweepOver(session, clockNow), 0);
        });

        test('then the next day starts empty, and yesterday\'s meals are '
            'not in it', () async {
          await given(giver, MealType.lunch);
          await claimed(claimer, await given(third, MealType.dinner));
          clockNow = DateTime.utc(2026, 12, 16, 14);
          for (final who in [giver, claimer, third]) {
            final next = await today(who);
            expect(next.day, '2026-12-16');
            expect(next.offers, isEmpty);
            expect(next.myOffers, isEmpty);
            expect(next.myClaims, isEmpty);
          }
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when the notices are read in the bell', () {
        late College college;
        late TestStudent giver;
        late TestStudent claimer;

        setUp(() async {
          college = await newCollege();
          giver = await studentOf(college);
          claimer = await studentOf(college);
        });

        test('then the giver\'s "claimed" notice names the claimer, the chat '
            'and the meal, and opening that chat marks it read', () async {
          final offerId = await given(giver, MealType.lunch);
          final conversationId = (await claimed(
            claimer,
            offerId,
          )).offer!.conversationId!;

          final view = await bellRow(giver, NotificationKind.meal_claimed);
          expect(view.subjectKind, NotificationSubjectKind.conversation);
          expect(view.subjectId, conversationId);
          expect(view.subjectTitle, 'Lunch, Tue 15 Dec');
          expect(view.actorId, claimer.id);
          expect(view.actorUsername, claimer.row.username);
          expect(view.readAt, isNull);
          expect(view.requestId, isNull);
          final meal = view.meal!;
          expect(meal.id, offerId);
          expect(meal.type, MealType.lunch);
          expect(meal.day, tuesday);
          expect(meal.releaseAt, tuesdayLunchRelease);
          expect(meal.state, MealOfferState.claimed);
          expect(meal.claimerId, claimer.id);
          expect(meal.conversationId, conversationId);

          final lineId = (await messagesOf(conversationId)).single.id!;
          final read = await endpoints.chat.markConversationRead(
            giver.calls,
            conversationId,
            lineId,
          );
          expect(read.outcome.code, OutcomeCode.success);
          expect(
            (await bellRow(giver, NotificationKind.meal_claimed)).readAt,
            isNotNull,
          );
          expect(
            (await endpoints.chat.listMyConversations(
              giver.calls,
              pageSize: 30,
            )).items.single.unreadCount,
            0,
          );
        });

        test('then the giver\'s "released" notice names the same chat, and '
            'the meal as it now stands', () async {
          final offerId = await given(giver, MealType.dinner);
          final conversationId = (await claimed(
            claimer,
            offerId,
          )).offer!.conversationId!;
          await release(claimer, offerId);

          final view = await bellRow(giver, NotificationKind.meal_released);
          expect(view.subjectKind, NotificationSubjectKind.conversation);
          expect(view.subjectId, conversationId);
          expect(view.subjectTitle, 'Dinner, Tue 15 Dec');
          expect(view.actorUsername, claimer.row.username);
          expect(view.meal!.id, offerId);
          expect(view.meal!.state, MealOfferState.open);
          expect(view.meal!.claimerId, isNull);
          expect(view.meal!.releaseAt, tuesdayDinnerRelease);
          // Export F turned the default round: a switch nobody touched counts as on, as Settings has always shown
          // it. So the giver, who touched none, gets a push for the claim and one for the release.
          expect(queue.jobs.map((j) => j.notificationId), [
            (await notices(giver, NotificationKind.meal_claimed)).single.id,
            (await notices(giver, NotificationKind.meal_released)).single.id,
          ]);
        });

        test('then a giver gets one push job for the claim, and none once '
            'they switched messages off', () async {
          // Export F: push is on until it is switched off, and one switch covers every kind of its group.
          final quiet = await studentOf(college);
          await endpoints.notifications.setNotificationSetting(
            quiet.calls,
            NotificationKind.message,
            false,
          );
          await claimed(claimer, await given(quiet, MealType.dinner));
          expect(queue.jobs, isEmpty);
          expect(
            await notices(quiet, NotificationKind.meal_claimed),
            hasLength(1),
          );
          final offerId = await given(giver, MealType.lunch);
          await claimed(claimer, offerId);
          expect(queue.jobs, hasLength(1));
          expect(queue.jobs.single.recipientId, giver.id);
          expect(
            queue.jobs.single.notificationId,
            (await notices(giver, NotificationKind.meal_claimed)).single.id,
          );
        });

        test('then an ordinary notification carries no meal', () async {
          final listingId = (await endpoints.listings.createListing(
            giver.calls,
            fixedDraft(),
            requestId(),
          )).listingId!;
          await endpoints.chat.startConversation(
            claimer.calls,
            ConversationContextKind.listing,
            listingId,
            'Is it still available?',
            requestId(),
          );
          final view = await bellRow(giver, NotificationKind.message);
          expect(view.meal, isNull);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a meal is given while students have open requests in '
          'Meals', () {
        late College college;
        late TestStudent giver;
        late TestStudent waiting;

        setUp(() async {
          college = await newCollege();
          giver = await studentOf(college);
          waiting = await studentOf(college);
        });

        test('then each of them is told once, by category and whatever the '
            'request says, and the notice carries the meal', () async {
          await request(waiting, title: 'zzz nothing to do with food');
          final offerId = await given(giver, MealType.dinner);

          final told = await notices(waiting, NotificationKind.meal_offered);
          expect(told, hasLength(1));
          expect(told.single.actorId, giver.id);
          expect(told.single.subjectKind, NotificationSubjectKind.meal);
          expect(told.single.subjectId, offerId);

          final view = await bellRow(waiting, NotificationKind.meal_offered);
          expect(view.subjectKind, NotificationSubjectKind.meal);
          expect(view.subjectId, offerId);
          expect(view.subjectTitle, 'Dinner, Tue 15 Dec');
          expect(view.actorId, giver.id);
          expect(view.actorUsername, giver.row.username);
          expect(view.meal!.id, offerId);
          expect(view.meal!.type, MealType.dinner);
          expect(view.meal!.state, MealOfferState.open);
          expect(view.meal!.giverUsername, giver.row.username);
          expect(view.meal!.releaseAt, tuesdayDinnerRelease);

          // Once someone else claims it, the notice shows it claimed, without saying by whom.
          await claimed(await studentOf(college), offerId);
          final later = await bellRow(waiting, NotificationKind.meal_offered);
          expect(later.meal!.state, MealOfferState.claimed);
          expect(later.meal!.claimerId, isNull);
          expect(later.meal!.claimerUsername, isNull);
          expect(later.meal!.conversationId, isNull);
        });

        test('then a student with two open requests in Meals is told once '
            'per meal, and again for the next meal', () async {
          await request(waiting, title: 'Lunch today');
          await request(waiting, title: 'Dinner tonight');
          final lunch = await given(giver, MealType.lunch);
          expect(
            (await notices(waiting, NotificationKind.meal_offered)).map(
              (n) => n.subjectId,
            ),
            [lunch],
          );
          final dinner = await given(giver, MealType.dinner);
          expect(
            (await notices(waiting, NotificationKind.meal_offered)).map(
              (n) => n.subjectId,
            ),
            [lunch, dinner],
          );
        });

        test('then a retried request, and a meal released and open again, '
            'tell nobody a second time', () async {
          await request(waiting);
          final id = requestId();
          final first = await give(giver, MealType.lunch, id);
          await give(giver, MealType.lunch, id);
          final offerId = first.offer!.id;
          final claimer = await studentOf(college);
          await claimed(claimer, offerId);
          await release(claimer, offerId);
          await claimed(claimer, offerId);
          await release(claimer, offerId);
          expect(
            await notices(waiting, NotificationKind.meal_offered),
            hasLength(1),
          );
        });

        test('then nobody else is told: not the giver, not a request in '
            'another category, not a closed, settled or expired one, not '
            'another college', () async {
          // The giver's own request in Meals.
          await request(giver);
          // A request filed under something else.
          final elsewhere = await studentOf(college);
          await request(
            elsewhere,
            category: textbooks,
            title: 'Dinner tonight',
          );
          // A request its requester took down.
          final closed = await studentOf(college);
          final closedPost = await request(closed);
          expect(
            (await endpoints.lookingFor.closeMyRequest(
              closed.calls,
              closedPost,
            )).outcome.code,
            OutcomeCode.success,
          );
          // A request that ran out (still marked open, past its expiry) and one that was settled.
          final expired = await studentOf(college);
          final settled = await studentOf(college);
          for (final (who, status, expiresIn) in [
            (expired, LookingForStatus.open, const Duration(minutes: -1)),
            (settled, LookingForStatus.settled, const Duration(days: 20)),
          ]) {
            await LookingForPost.db.insertRow(
              session,
              LookingForPost(
                collegeId: college.id!,
                requesterId: who.id,
                categoryId: mealsCategory.id!,
                title: 'A meal',
                details: 'Any.',
                status: status,
                expiresAt: DateTime.now().toUtc().add(expiresIn),
              ),
            );
          }
          // An open request in Meals at another college.
          final outsider = await studentOf(await newCollege());
          await request(outsider);
          // A student with no request at all.
          final bystander = await studentOf(college);
          // And one who should be told, so the test knows the notice went out.
          await request(waiting);

          final offerId = await given(giver, MealType.lunch);
          expect(
            await Notification.db.find(
              session,
              where: (t) =>
                  t.kind.equals(NotificationKind.meal_offered) &
                  t.subjectId.equals(offerId),
            ),
            hasLength(1),
          );
          expect(
            await notices(waiting, NotificationKind.meal_offered),
            hasLength(1),
          );
          for (final who in [
            giver,
            elsewhere,
            closed,
            expired,
            settled,
            outsider,
            bystander,
          ]) {
            expect(await notices(who, NotificationKind.meal_offered), isEmpty);
          }
        });

        test('then those who switched it off get only the notice, and the '
            'others a push job too', () async {
          final quiet = await studentOf(college);
          await request(waiting);
          await request(quiet);
          // Export F: push is on until it is switched off, so it is the quiet student who has to say so.
          await endpoints.notifications.setNotificationSetting(
            quiet.calls,
            NotificationKind.meal_offered,
            false,
          );
          await given(giver, MealType.lunch);
          expect(queue.jobs.map((j) => j.recipientId), [waiting.id]);
          expect(
            await notices(quiet, NotificationKind.meal_offered),
            hasLength(1),
          );
        });

        test('then posting the request itself earns its usual points, and '
            'the meals that follow add none', () async {
          await request(waiting);
          final before = await UserCategoryInterest.db.find(
            session,
            where: (t) => t.studentId.equals(waiting.id),
          );
          final offerId = await given(giver, MealType.lunch);
          await claimed(waiting, offerId);
          await release(waiting, offerId);
          await claimed(waiting, offerId);
          final after = await UserCategoryInterest.db.find(
            session,
            where: (t) => t.studentId.equals(waiting.id),
          );
          expect(
            {for (final r in after) r.categoryId: r.score},
            {for (final r in before) r.categoryId: r.score},
          );
          expect(await interestRows(giver), 0);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when the rest of LCM looks for a meal', () {
        late College college;
        late TestStudent giver;
        late TestStudent claimer;

        setUp(() async {
          college = await newCollege();
          giver = await studentOf(college);
          claimer = await studentOf(college);
        });

        test('then it finds none: a meal is not a listing, so it is never '
            'searched, never asks "Did it sell?", and is never a candidate '
            'for a request', () async {
          final listingsBefore = await Listing.db.count(session);
          Future<int> thingVectors() => Embedding.db.count(
            session,
            where: (t) => t.kind.notEquals(EmbeddingKind.looking_for),
          );
          final vectorsBefore = await thingVectors();
          final alertsBefore = await MatchAlert.db.count(session);
          await request(claimer, title: 'Lunch today please');
          final offerId = await given(giver, MealType.lunch);
          await claimed(claimer, offerId);
          clockNow = tuesdayLunchRelease;
          await today(giver);

          expect(await Listing.db.count(session), listingsBefore);
          expect(await MatchAlert.db.count(session), alertsBefore);
          // The request's own meaning vector may be made; none is ever made for a meal.
          expect(await thingVectors(), vectorsBefore);

          final search = await endpoints.listings.searchListings(
            claimer.calls,
            categorySlugs: ['meals'],
            sort: ListingSort.relevance,
            pageSize: 20,
          );
          expect(search.outcome.code, OutcomeCode.success);
          expect(search.items, isEmpty);
          final takenDown = await endpoints.listings.listMyTakenDownListings(
            giver.calls,
          );
          expect(takenDown.outcome.code, OutcomeCode.success);
          expect(takenDown.listings, isEmpty);
          final check = await endpoints.lookingFor.findAnswers(
            claimer.calls,
            'Lunch today please',
            '',
            CategoryKind.item,
          );
          expect(check.outcome.code, OutcomeCode.success);
          expect(check.answers, isEmpty);
          // No request_match notice about it either: that is the match alert's, and a meal is not matched.
          expect(
            await notices(claimer, NotificationKind.request_match),
            isEmpty,
          );
        });

        test('then the database itself refuses a meal that breaks its own '
            'rules', () async {
          final offerId = await given(giver, MealType.lunch);
          Future<void> broken(String set) => expectLater(
            session.db.unsafeExecute(
              'UPDATE meal_offer SET $set WHERE id = @id',
              parameters: QueryParameters.named({
                'id': offerId,
                if (set.contains('@giver')) 'giver': giver.id,
                if (set.contains('@claimer')) 'claimer': claimer.id,
              }),
            ),
            throwsA(isA<DatabaseException>()),
            reason: set,
          );
          // Claimed by its own giver.
          await broken(
            "status = 'claimed', claimer_id = @giver, "
            'claimed_at = CURRENT_TIMESTAMP',
          );
          // A claimer with no time, and a status that does not fit its claimer.
          await broken("status = 'claimed', claimer_id = @claimer");
          await broken("status = 'claimed'");
          await broken('claimer_id = @claimer, claimed_at = CURRENT_TIMESTAMP');
          // A word the two lists do not have.
          await broken("status = 'sold'");
          await broken("meal_type = 'breakfast'");
          expect((await row(offerId)).status, MealOfferState.open);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a student is deleted', () {
        late College college;
        late TestStudent giver;
        late TestStudent claimer;
        late TestStudent waiting;

        setUp(() async {
          college = await newCollege();
          giver = await studentOf(college);
          claimer = await studentOf(college);
          waiting = await studentOf(college);
          await request(waiting);
        });

        Map<String, int> counted(PurgeReport report) => {
          for (final c in report.counts) c.what: c.rows,
        };

        test('then the meals they gave go with them, with the chats about '
            'them and every notice that names them', () async {
          final lunch = await given(giver, MealType.lunch);
          final dinner = await given(giver, MealType.dinner);
          final conversationId = (await claimed(
            claimer,
            lunch,
          )).offer!.conversationId!;
          await endpoints.chat.sendMessage(
            claimer.calls,
            conversationId,
            'Thank you!',
            requestId(),
          );
          // The meal the giver claimed from someone else stays, with that student.
          final theirs = await given(claimer, MealType.dinner);
          await claimed(giver, theirs);

          final preview = await endpoints.admin.previewDeleteStudent(
            developer.calls,
            giver.id,
          );
          expect(preview.outcome.code, OutcomeCode.success);
          expect(preview.preview, isTrue);
          expect(await MealOffer.db.findById(session, lunch), isNotNull);

          final report = await endpoints.admin.deleteStudent(
            developer.calls,
            giver.id,
            giver.row.username,
          );
          expect(report.outcome.code, OutcomeCode.success, reason: report.note);
          expect(counted(report), counted(preview));
          expect(counted(report)['meals'], 2);
          // Two chats: about the lunch they gave, and about the dinner they claimed.
          expect(counted(report)['conversations'], 2);
          expect(counted(report)['messages'], 3);

          expect(await MealOffer.db.findById(session, lunch), isNull);
          expect(await MealOffer.db.findById(session, dinner), isNull);
          expect(await Student.db.findById(session, giver.id), isNull);
          expect(
            await Conversation.db.findById(session, conversationId),
            isNull,
          );
          // The waiting student's "a meal was given" notices about the two meals are gone with them.
          expect(
            (await notices(waiting, NotificationKind.meal_offered)).map(
              (n) => n.subjectId,
            ),
            [theirs],
          );
          // The dinner they had claimed is the other student's again: open, with nobody on it.
          final kept = await row(theirs);
          expect(kept.giverId, claimer.id);
          expect(kept.status, MealOfferState.open);
          expect(kept.claimerId, isNull);
          expect(kept.claimedAt, isNull);
          expect(kept.conversationId, isNull);
          expect(await notices(claimer), isEmpty);
          // And the bell of the student who stays still reads.
          final bell = await endpoints.notifications.listMyNotifications(
            waiting.calls,
            pageSize: 30,
          );
          expect(bell.outcome.code, OutcomeCode.success);
          expect(bell.items.single.meal!.id, theirs);
          expect(
            (await today(claimer)).myOffers.single.state,
            MealOfferState.open,
          );
        });

        test('then a meal they had claimed, now over, stays with its giver '
            'as over and forgets them', () async {
          final lunch = await given(giver, MealType.lunch);
          await claimed(claimer, lunch);
          clockNow = tuesdayLunchRelease;
          await today(giver);
          expect((await row(lunch)).status, MealOfferState.over);

          final report = await endpoints.admin.deleteStudent(
            developer.calls,
            claimer.id,
            claimer.row.username,
          );
          expect(report.outcome.code, OutcomeCode.success, reason: report.note);
          expect(counted(report)['meals'], isNull);
          final kept = await row(lunch);
          expect(kept.status, MealOfferState.over);
          expect(kept.claimerId, isNull);
          expect(kept.conversationId, isNull);
          expect(await notices(giver), isEmpty);
          refused(
            (await pass(giver, lunch)).outcome,
            'Nobody holds this meal right now, so it has no pass.',
          );
        });

        test('then a student who was only told about meals is deleted '
            'cleanly', () async {
          await given(giver, MealType.lunch);
          expect(
            await notices(waiting, NotificationKind.meal_offered),
            hasLength(1),
          );
          final report = await endpoints.admin.deleteStudent(
            developer.calls,
            waiting.id,
            waiting.row.username,
          );
          expect(report.outcome.code, OutcomeCode.success, reason: report.note);
          expect(await Student.db.findById(session, waiting.id), isNull);
          expect((await today(giver)).myOffers, hasLength(1));
        });
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
