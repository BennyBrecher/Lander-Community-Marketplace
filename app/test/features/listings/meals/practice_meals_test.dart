// The practice copy behind the meals interface (meals_api.dart), with a clock the test drives: a day of made-up
// meals, giving, claiming (first wins) and every refusal, the one-claim rule, releasing and reopening, taking back,
// the pass and who may open it, the line LCM writes in the two students' chat, and the notices.
//
// Times are built on the college's clock ([at]), so the test reads the same in any time zone.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meal_words.dart';
import 'package:lcm/features/listings/meals/data/meals_api.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/listings/meals/data/practice_meals.dart';
import 'package:lcm/features/listings/meals/data/rule_one_claim.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/meal_notifications.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/accounts.dart';
import '../../../support/practice_sales.dart';

/// Tuesday 15 December 2026 at [hour]:[minute] on the college's clock.
DateTime at(int hour, [int minute = 0, int second = 0]) => collegeInstant(2026, 12, 15, hour, minute, second);

const MealDay tuesday = MealDay(2026, 12, 15);

/// A student at the made-up Sample College, which has posted no meal times.
final StoredAccount sample = testAccount(id: 'acct-sample', username: 'riley_s', tenantId: sampleCollegeId);

/// The clock the test moves.
class Clock {
  Clock(this.now);
  DateTime now;
}

/// A test of the practice meals: signed in as the demo student (Yoni Adler), at noon on Tuesday unless [start] says
/// otherwise. The body moves [Clock.now] to move time.
void testMeals(
  String description,
  Future<void> Function(WidgetTester tester, ProviderContainer c, Clock clock) body, {
  DateTime? start,
}) {
  testWidgets(description, (WidgetTester tester) async {
    final Clock clock = Clock(start ?? at(12));
    SharedPreferences.setMockInitialValues(<String, Object>{
      sessionKey: demoStudentId,
      ...storedAccounts(<StoredAccount>[sample]),
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final ProviderContainer c = ProviderContainer(
      overrides: [
        withoutPracticeSaleChats,
        sharedPreferencesProvider.overrideWithValue(prefs),
        listingsLaunchTimeProvider.overrideWithValue(clock.now),
        wallClockProvider.overrideWithValue(() => clock.now),
      ],
    );
    try {
      await body(tester, c, clock);
    } finally {
      c.dispose();
    }
  });
}

void signIn(ProviderContainer c, String id) {
  c.read(sessionProvider.notifier).signOut();
  expect(c.read(sessionProvider.notifier).signInAs(id), isTrue);
}

MealsApi api(ProviderContainer c) => c.read(mealsApiProvider);

Future<MealsToday> today(ProviderContainer c) async => (await api(c).today()).value!;

/// Words as a reader sees them: a space a line never breaks at (which keeps a time or a name on one line) is a
/// space.
String plain(String words) => words.replaceAll('\u00A0', ' ');

String reason(Outcome outcome) => plain((outcome as NotAllowed).reason);

/// The names of the students whose meals can be claimed now, with the meal: "lunch Dov Brenner".
Future<List<String>> offered(ProviderContainer c) async =>
    <String>[for (final MealOffer o in (await today(c)).offers) '${o.type.name} ${o.giver.name}'];

List<AppNotification> notesFor(ProviderContainer c, String id) => <AppNotification>[
      for (final AppNotification n in c.read(notificationsStoreProvider))
        if (n.recipientId == id && n.kind == mealsKind && n.title.contains(RegExp('lunch|dinner'))) n,
    ];

Conversation chatOf(ProviderContainer c, String ownerId, String conversationId) =>
    c.read(messagesStoreProvider).singleWhere((Conversation x) => x.ownerId == ownerId && x.id == conversationId);

void main() {
  group('the practice copy is the meals interface in the practice build', () {
    testMeals('the one switch hands out the practice copy',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      expect(c.read(mealsApiProvider), isA<PracticeMealsApi>());
    });
  });

  group('a day of made-up meals, by the clock', () {
    testMeals('in the morning both meals are open and nobody has given one yet',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      final MealsToday t = await today(c);
      expect(t.now, at(9));
      expect(t.day, tuesday);
      expect(<String>[for (final MealPeriod p in t.periods) '${p.type.name} ${mealClock(p.releaseAt)} ${p.open}'],
          <String>['lunch 4:30 PM true', 'dinner 10:30 PM true']);
      expect(t.offers, isEmpty);
      expect(t.myOffers, isEmpty);
      expect(t.myClaims, isEmpty);
    }, start: at(9));

    testMeals('meals appear as their times pass, and a made-up student claims one first',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      expect(await offered(c), isEmpty);
      clock.now = at(10, 45);
      expect(await offered(c), <String>['lunch Dov Brenner']);
      clock.now = at(12, 25);
      expect(await offered(c), <String>['lunch Dov Brenner', 'lunch Avi Lerner']);
      // 12:32 PM: Zev Kramer claims Avi Lerner's lunch.
      clock.now = at(12, 32);
      expect(await offered(c), <String>['lunch Dov Brenner']);
      clock.now = at(14, 5);
      expect(await offered(c), <String>['lunch Dov Brenner', 'lunch Naftali Stern']);
      // 4:30 PM: lunch is released. Unclaimed lunches are over; lunch is closed. Two early dinners are up already, so
      // there is something to claim until the first evening dinner comes (2026-12-23: there was nothing until 5:15).
      clock.now = at(16, 30);
      expect(await offered(c), <String>['dinner Binyomin Feuer', 'dinner Eitan Roth']);
      clock.now = at(17, 14);
      expect(await offered(c), hasLength(2));
      clock.now = at(17, 15);
      expect(await offered(c), <String>['dinner Meir Danziger'], reason: 'the early two are claimed as his appears');
      clock.now = at(16, 30);
      MealsToday t = await today(c);
      expect(t.period(MealType.lunch)!.open, isFalse);
      expect(t.period(MealType.dinner)!.open, isTrue);
      clock.now = at(20, 30);
      // Naftali Stern's dinner trade found nobody by 5:30 PM, and he had asked for it to go free then (2026-12-20).
      expect(await offered(c), <String>['dinner Meir Danziger', 'dinner Gavriel Mandel', 'dinner Naftali Stern']);
      // 10:30 PM: nothing is left of the day.
      clock.now = at(22, 30);
      t = await today(c);
      expect(t.offers, isEmpty);
      expect(t.hasOpenPeriod, isFalse);
      expect(mealsRowShows(t), isFalse);
    }, start: at(10));

    testMeals('opened in the afternoon, the day is already as it would stand then',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      expect(await offered(c), <String>['lunch Dov Brenner', 'lunch Naftali Stern']);
      final MealOffer dov = (await today(c)).offers.first;
      expect(dov.id, scriptedMealId(tuesday, 1));
      expect(dov.postedAt, at(10, 45));
      expect(dov.releaseAt, at(16, 30));
      expect(dov.state, MealOfferState.open);
      // Who holds a claimed meal is nobody else's business: an open meal names no one.
      expect(dov.claimer, isNull);
    }, start: at(15));

    testMeals('Friday has lunch until 1:30 PM and no dinner; Saturday has nothing',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      MealsToday t = await today(c);
      expect(<MealType>[for (final MealPeriod p in t.periods) p.type], <MealType>[MealType.lunch]);
      expect(mealClock(t.periods.single.releaseAt), '1:30 PM');
      expect(await offered(c), <String>['lunch Dov Brenner']);
      expect(mealsRowShows(t), isTrue);
      // 1:30 PM on Friday: over for the day. The 2:05 PM lunch and the evening's dinners never appear.
      clock.now = collegeInstant(2026, 12, 18, 13, 30);
      t = await today(c);
      expect(t.hasOpenPeriod, isFalse);
      expect(mealsRowShows(t), isFalse);
      clock.now = collegeInstant(2026, 12, 18, 21);
      expect(await offered(c), isEmpty);
      // Saturday.
      clock.now = collegeInstant(2026, 12, 19, 12);
      t = await today(c);
      expect(t.periods, isEmpty);
      expect(t.offers, isEmpty);
      expect(mealsRowShows(t), isFalse);
      // Sunday: a new day, the same script.
      clock.now = collegeInstant(2026, 12, 20, 12);
      expect(await offered(c), <String>['lunch Dov Brenner']);
      expect((await today(c)).offers.single.id, scriptedMealId(const MealDay(2026, 12, 20), 1));
    }, start: collegeInstant(2026, 12, 18, 12));

    testMeals('a student of a college with no posted times has no meals at all',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      signIn(c, sample.account.id);
      final MealsToday t = await today(c);
      expect(t.periods, isEmpty);
      expect(t.offers, isEmpty);
      expect(mealsRowShows(t), isFalse);
      expect(reason(await api(c).offer(MealType.lunch)), 'No meals are listed for Tuesday.');
      // And Lander's meals are not theirs to claim.
      expect(reason(await api(c).claim(scriptedMealId(tuesday, 1))), mealGone.reason);
    });

    testMeals('an admin is not on the meal plan: nothing to see, nothing to do',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      signIn(c, demoStaffId);
      expect((await api(c).today()).value, isNull);
      expect(reason(await api(c).offer(MealType.lunch)), mealsForStudents.reason);
      expect(reason(await api(c).claim(scriptedMealId(tuesday, 1))), mealsForStudents.reason);
    });
  });

  group('giving', () {
    testMeals('a given meal is up until its release time, and is the giver\'s own in "today"',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      c.read(simulatedStudentsProvider.notifier).set(on: false);
      final Outcome gave = await api(c).offer(MealType.lunch);
      final String id = (gave as Succeeded).id!;
      MealsToday t = await today(c);
      expect(t.myOffers.single.id, id);
      expect(t.myOffers.single.state, MealOfferState.open);
      expect(t.myOffers.single.giver, const MealPerson(id: demoStudentId, name: 'Yoni Adler'));
      expect(t.myOffers.single.releaseAt, at(16, 30));
      // A student never sees their own meal among the ones to claim.
      expect(t.offers.any((MealOffer o) => o.id == id), isFalse);
      // The other demo student does.
      signIn(c, demoOwnerId);
      expect((await today(c)).offers.map((MealOffer o) => o.id), contains(id));
      // It ends by itself at 4:30 PM.
      signIn(c, demoStudentId);
      clock.now = at(16, 30);
      t = await today(c);
      expect(t.myOffers.single.state, MealOfferState.over);
      expect(t.myOffers.single.isLive, isFalse);
    });

    testMeals('refused in plain words: already given, already released, not served today',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      c.read(simulatedStudentsProvider.notifier).set(on: false);
      expect(await api(c).offer(MealType.lunch), isA<Succeeded>());
      expect(reason(await api(c).offer(MealType.lunch)), "You already gave today's lunch.");
      expect(await api(c).offer(MealType.dinner), isA<Succeeded>());
      expect(reason(await api(c).offer(MealType.dinner)), "You already gave tonight's dinner.");
      // The other demo student, after lunch's release time.
      signIn(c, demoOwnerId);
      clock.now = at(16, 30);
      expect(reason(await api(c).offer(MealType.lunch)), 'Lunch is already free for everyone since 4:30 PM.');
      clock.now = at(22, 45);
      expect(reason(await api(c).offer(MealType.dinner)), 'Dinner is already free for everyone since 10:30 PM.');
      // Friday has no dinner; Saturday has no meals.
      clock.now = collegeInstant(2026, 12, 18, 11);
      expect(reason(await api(c).offer(MealType.dinner)), 'There is no dinner on Friday.');
      clock.now = collegeInstant(2026, 12, 19, 11);
      expect(reason(await api(c).offer(MealType.lunch)), 'No meals are listed for Saturday.');
    });

    testMeals('with no connection nothing is given, and the answer says so',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      final Outcome outcome = await api(c).offer(MealType.lunch);
      expect(outcome, isA<Failed>());
      expect(mealProblemWords(outcome), "LCM can't reach its server from this network. Try again.");
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      expect((await today(c)).myOffers, isEmpty);
    });
  });

  group('taking a meal back', () {
    testMeals('the giver may while nobody has claimed it; then it can be given again',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      c.read(simulatedStudentsProvider.notifier).set(on: false);
      final String id = ((await api(c).offer(MealType.lunch)) as Succeeded).id!;
      // Not someone else's to take back.
      signIn(c, demoOwnerId);
      expect(reason(await api(c).withdraw(id)), onlyGiverTakesBack.reason);
      signIn(c, demoStudentId);
      expect(await api(c).withdraw(id), isA<Succeeded>());
      MealsToday t = await today(c);
      expect(t.myOffers.single.state, MealOfferState.withdrawn);
      expect(reason(await api(c).withdraw(id)), alreadyTakenBack.reason);
      // Nobody can claim it now.
      signIn(c, demoOwnerId);
      expect((await today(c)).offers.any((MealOffer o) => o.id == id), isFalse);
      expect(reason(await api(c).claim(id)), 'Yoni Adler took this meal back.');
      // A meal taken back does not count as given: it can be given again.
      signIn(c, demoStudentId);
      expect(await api(c).offer(MealType.lunch), isA<Succeeded>());
      t = await today(c);
      expect(<MealOfferState>[for (final MealOffer o in t.myOffers) o.state],
          <MealOfferState>[MealOfferState.withdrawn, MealOfferState.open]);
    });

    testMeals('not once someone has claimed it, and not after its release time',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      c.read(simulatedStudentsProvider.notifier).set(on: false);
      final String lunch = ((await api(c).offer(MealType.lunch)) as Succeeded).id!;
      final String dinner = ((await api(c).offer(MealType.dinner)) as Succeeded).id!;
      signIn(c, demoOwnerId);
      expect(await api(c).claim(lunch), isA<Succeeded>());
      signIn(c, demoStudentId);
      expect(reason(await api(c).withdraw(lunch)), 'Noam Sternberg already claimed it, so it is theirs now.');
      clock.now = at(22, 30);
      expect(reason(await api(c).withdraw(dinner)), 'This meal already ended at 10:30 PM.');
    });
  });

  group('claiming: first wins', () {
    testMeals('a claim makes the meal the claimer\'s, and only the two students learn who holds it',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      final String id = scriptedMealId(tuesday, 1); // Dov Brenner's lunch
      clock.now = at(12, 4);
      final Outcome claimed = await api(c).claim(id);
      expect((claimed as Succeeded).id, id);
      final MealsToday t = await today(c);
      expect(t.offers.any((MealOffer o) => o.id == id), isFalse);
      final MealOffer mine = t.myClaims.single;
      expect(mine.state, MealOfferState.claimed);
      expect(mine.claimer, const MealPerson(id: demoStudentId, name: 'Yoni Adler'));
      expect(mine.claimedAt, at(12, 4));
      expect(mine.conversationId, isNotNull);
      // Claiming it again is no refusal: it is already theirs.
      expect(await api(c).claim(id), isA<Succeeded>());
      // Another student is told only that someone was faster.
      signIn(c, demoOwnerId);
      expect((await today(c)).offers.any((MealOffer o) => o.id == id), isFalse);
      expect(reason(await api(c).claim(id)), 'Someone claimed it a moment before you.');
    });

    testMeals('the made-up student was faster: a student still looking at the meal is refused',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      // 12:25 PM: Avi Lerner's lunch is there to claim.
      final MealOffer avi = (await today(c)).offers.singleWhere((MealOffer o) => o.giver.name == 'Avi Lerner');
      // The student keeps looking. At 12:32 PM Zev Kramer claims it; at 12:33 PM the student presses Claim.
      clock.now = at(12, 33);
      expect(reason(await api(c).claim(avi.id)), 'Someone claimed it a moment before you.');
      expect((await today(c)).myClaims, isEmpty);
    }, start: at(12, 25));

    testMeals('refused in plain words: your own meal, over, gone, no connection',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      c.read(simulatedStudentsProvider.notifier).set(on: false);
      final String own = ((await api(c).offer(MealType.lunch)) as Succeeded).id!;
      expect(reason(await api(c).claim(own)), 'This is your own meal, so there is nobody to claim it from.');
      expect(reason(await api(c).claim('meal-nowhere')), 'This meal is no longer on LCM.');
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.filtered);
      expect(await api(c).claim(scriptedMealId(tuesday, 1)), isA<Failed>());
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      clock.now = at(16, 30);
      expect(
        reason(await api(c).claim(scriptedMealId(tuesday, 1))),
        'Lunch is already free for everyone since 4:30 PM.',
      );
    });

    testMeals('RULE one claim: one lunch and one dinner a day, and a released one no longer counts',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      final String dov = scriptedMealId(tuesday, 1);
      final String naftali = scriptedMealId(tuesday, 3);
      expect(await api(c).claim(dov), isA<Succeeded>());
      expect(reason(await api(c).claim(naftali)), 'You already hold a lunch today. Release it to claim another.');
      expect(alreadyHoldsOne(MealType.dinner).reason, 'You already hold a dinner today. Release it to claim another.');
      // A dinner is another meal period: holding a lunch does not stop it.
      clock.now = at(17, 20);
      expect(await api(c).claim(scriptedMealId(tuesday, 4)), isA<Succeeded>());
      clock.now = at(20, 31);
      expect(
        reason(await api(c).claim(scriptedMealId(tuesday, 6))),
        'You already hold a dinner today. Release it to claim another.',
      );
      // Released, it no longer counts: the other dinner can be claimed.
      expect(await api(c).release(scriptedMealId(tuesday, 4)), isA<Succeeded>());
      expect(await api(c).claim(scriptedMealId(tuesday, 6)), isA<Succeeded>());
    }, start: at(14, 10));

    testMeals('the rule, by itself: only a claim that is still good counts',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      MealOffer held(MealType type, MealOfferState state) => MealOffer(
            id: 'x',
            type: type,
            day: tuesday,
            giver: const MealPerson(id: 'g', name: 'Giver'),
            postedAt: at(9),
            releaseAt: at(16, 30),
            state: state,
          );
      expect(oneClaimPerMeal(const <MealOffer>[], MealType.lunch), isNull);
      expect(oneClaimPerMeal(<MealOffer>[held(MealType.lunch, MealOfferState.claimed)], MealType.lunch), isNotNull);
      expect(oneClaimPerMeal(<MealOffer>[held(MealType.lunch, MealOfferState.claimed)], MealType.dinner), isNull);
      expect(oneClaimPerMeal(<MealOffer>[held(MealType.lunch, MealOfferState.over)], MealType.lunch), isNull);
    });
  });

  group('RULE release: the claimer gives a meal back', () {
    testMeals('it is open again for someone else, and the giver is told',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      c.read(simulatedStudentsProvider.notifier).set(on: false);
      final String id = ((await api(c).offer(MealType.dinner)) as Succeeded).id!;
      signIn(c, demoOwnerId);
      expect(await api(c).claim(id), isA<Succeeded>());
      // Not the giver's to release, only the claimer's.
      signIn(c, demoStudentId);
      expect(reason(await api(c).release(id)), onlyClaimerReleases.reason);
      signIn(c, demoOwnerId);
      clock.now = at(18);
      expect(await api(c).release(id), isA<Succeeded>());
      MealsToday t = await today(c);
      expect(t.myClaims, isEmpty);
      expect(t.offers.singleWhere((MealOffer o) => o.id == id).state, MealOfferState.open);
      // The giver sees it up again, with nobody on it, and has a notice.
      signIn(c, demoStudentId);
      t = await today(c);
      expect(t.myOffers.single.state, MealOfferState.open);
      expect(t.myOffers.single.claimer, isNull);
      final AppNotification note = notesFor(c, demoStudentId).last;
      expect(note.title, 'Noam Sternberg released your dinner');
      expect(note.body, 'Dinner, Tue 15 Dec · up for a claim again');
      expect(note.route, RoutePaths.home);
      // The giver may now take it back, or a third student may claim it.
      expect(await api(c).withdraw(id), isA<Succeeded>());
    });

    testMeals('not after the release time: there is nothing left to give back',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      final String id = scriptedMealId(tuesday, 1);
      expect(await api(c).claim(id), isA<Succeeded>());
      clock.now = at(16, 30);
      expect(reason(await api(c).release(id)), 'This meal already ended at 4:30 PM.');
      // It is over, and still the student's own in "today".
      expect((await today(c)).myClaims.single.state, MealOfferState.over);
    });
  });

  group('the pass', () {
    testMeals('carries both names, the meal, the day, when it was claimed, until when it is good, and now',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      final String id = scriptedMealId(tuesday, 4); // Meir Danziger's dinner
      clock.now = at(18, 12);
      expect(await api(c).claim(id), isA<Succeeded>());
      clock.now = at(18, 14, 7);
      final MealPass pass = (await api(c).pass(id)).value!;
      expect(pass.offerId, id);
      expect(pass.giver, const MealPerson(id: 's8', name: 'Meir Danziger'));
      expect(pass.receiver, const MealPerson(id: demoStudentId, name: 'Yoni Adler'));
      expect(pass.type, MealType.dinner);
      expect(pass.day, tuesday);
      expect(pass.claimedAt, at(18, 12));
      expect(pass.goodUntil, at(22, 30));
      expect(pass.now, at(18, 14, 7));
      // Its words.
      // (Each name is held on one line by spaces a line never breaks at.)
      expect(passSentence(pass, pass.now), "Meir\u00A0Danziger gave tonight's dinner to Yoni\u00A0Adler.");
      expect(mealIsUpWords(MealType.dinner, pass.goodUntil), 'Your dinner is up until 10:30\u00A0PM.');
      expect(releasedToast(pass), 'Released. It is up for someone else until 10:30\u00A0PM.');
      expect(releaseMessage(pass), contains('until 10:30\u00A0PM, and'));
      expect(passGoodUntilWords(pass), '10:30 PM tonight');
      expect(passIsOver(pass, pass.now), isFalse);
      // After the release time the same pass is plainly over.
      clock.now = at(22, 30);
      final MealPass later = (await api(c).pass(id)).value!;
      expect(passIsOver(later, later.now), isTrue);
      expect(passSentence(later, later.now), "Meir\u00A0Danziger gave Tuesday's dinner to Yoni\u00A0Adler.");
      expect(
        plain(passOverNote(later)),
        'This pass is over. Since 10:30 PM dinner is free for everyone, with no pass.',
      );
    }, start: at(18));

    testMeals('only the two students on it can open it',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      c.read(simulatedStudentsProvider.notifier).set(on: false);
      final String id = ((await api(c).offer(MealType.lunch)) as Succeeded).id!;
      // Unclaimed: its giver learns nobody holds it; anyone else learns nothing.
      expect(reason((await api(c).pass(id)).problem!), nobodyHoldsIt.reason);
      signIn(c, demoOwnerId);
      expect(reason((await api(c).pass(id)).problem!), passIsForTheTwo.reason);
      expect(await api(c).claim(id), isA<Succeeded>());
      // The claimer and the giver both can.
      expect((await api(c).pass(id)).value!.receiver.name, 'Noam Sternberg');
      signIn(c, demoStudentId);
      expect((await api(c).pass(id)).value!.giver.name, 'Yoni Adler');
      // A pass between two other students is nobody else's: the made-up student's claim of 12:32 PM.
      clock.now = at(12, 40);
      expect(reason((await api(c).pass(scriptedMealId(tuesday, 2))).problem!), passIsForTheTwo.reason);
      expect(reason((await api(c).pass('meal-nowhere')).problem!), mealGone.reason);
    });
  });

  group('the line LCM writes in the two students\' chat', () {
    testMeals('a claim opens their conversation with one status line, in both copies; nobody typed it',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      final String id = scriptedMealId(tuesday, 1);
      clock.now = at(12, 4);
      expect(await api(c).claim(id), isA<Succeeded>());
      final String chatId = (await today(c)).myClaims.single.conversationId!;
      for (final (String owner, String peer) in <(String, String)>[(demoStudentId, 's2'), ('s2', demoStudentId)]) {
        final Conversation chat = chatOf(c, owner, chatId);
        expect(chat.peerId, peer);
        final ChatMessage line = chat.messages.single;
        expect(line.statusLine, isTrue);
        expect(line.senderId, lcmSenderId);
        expect(plain(line.text), "Dov Brenner gave Tuesday's lunch to Yoni Adler. Claimed 12:04 PM.");
        expect(line.status, MessageStatus.sent);
        // What the conversation is about is plain values the messages feature only shows.
        expect(chat.subject.kind, ChatSubjectKind.other);
        expect(chat.subject.kindLabel, 'Meal');
        expect(chat.subject.title, 'Lunch, Tue 15 Dec');
        expect(chat.subject.route, RoutePaths.mealPass(id));
        expect(chat.subject.icon, AppIcons.mealPass);
      }
      // The student who claimed has nothing unread (it is their own doing); the giver has one.
      expect(chatOf(c, demoStudentId, chatId).unread, 0);
      expect(chatOf(c, 's2', chatId).unread, 1);
      // It is in the claimer's Chat Archives, shown as it is (never as "You: ...").
      expect(c.read(chatArchiveProvider).all.map((Conversation x) => x.id), contains(chatId));
    });

    testMeals('a release adds a second line to the same conversation',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      final String id = scriptedMealId(tuesday, 1);
      expect(await api(c).claim(id), isA<Succeeded>());
      final String chatId = (await today(c)).myClaims.single.conversationId!;
      clock.now = at(12, 30);
      expect(await api(c).release(id), isA<Succeeded>());
      final List<ChatMessage> lines = chatOf(c, 's2', chatId).messages;
      expect(lines, hasLength(2));
      expect(lines.last.statusLine, isTrue);
      expect(plain(lines.last.text), "Yoni Adler released Tuesday's lunch. It is up for a claim again until 4:30 PM.");
      // Claimed again, the line joins the same conversation: one chat about one meal.
      clock.now = at(12, 45);
      expect(await api(c).claim(id), isA<Succeeded>());
      expect((await today(c)).myClaims.single.conversationId, chatId);
      expect(chatOf(c, demoStudentId, chatId).messages, hasLength(3));
    });

    testMeals('the students can write under it like in any chat',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      c.read(simulatedStudentsProvider.notifier).set(on: false);
      final String id = scriptedMealId(tuesday, 1);
      expect(await api(c).claim(id), isA<Succeeded>());
      final String chatId = (await today(c)).myClaims.single.conversationId!;
      final SendAttempt sent = c.read(messagesWritesProvider).sendIn(chatId, 'Thank you!');
      await tester.pump(messageSendLatency);
      expect(await sent.outcome, isA<Succeeded>());
      final List<ChatMessage> mine = chatOf(c, demoStudentId, chatId).messages;
      expect(<bool>[for (final ChatMessage m in mine) m.statusLine], <bool>[true, false]);
      expect(chatOf(c, 's2', chatId).messages.last.text, 'Thank you!');
    });
  });

  group('the notices', () {
    testMeals('the giver is told who claimed their meal; the notice opens the pass',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      c.read(simulatedStudentsProvider.notifier).set(on: false);
      final String id = ((await api(c).offer(MealType.lunch)) as Succeeded).id!;
      signIn(c, demoOwnerId);
      expect(await api(c).claim(id), isA<Succeeded>());
      final String chatId = (await today(c)).myClaims.single.conversationId!;
      // The claimer is told nothing: they did it.
      expect(notesFor(c, demoOwnerId), isEmpty);
      final AppNotification note = notesFor(c, demoStudentId).single;
      expect(note.title, 'Noam Sternberg claimed your lunch');
      expect(note.body, 'Lunch, Tue 15 Dec');
      expect(note.route, RoutePaths.mealPass(id));
      expect(note.kind, NotificationKind.messages);
      expect(note.actorId, demoOwnerId);
      expect(note.read, isFalse);
      // Opening the two students' chat marks it read.
      signIn(c, demoStudentId);
      c.read(messagesWritesProvider).markRead(chatId);
      expect(notesFor(c, demoStudentId).single.read, isTrue);
    });

    testMeals('the words of the four, written once', (WidgetTester tester, ProviderContainer c, Clock clock) async {
      expect(mealClaimedTitle('Ari Tennenbaum', 'dinner'), 'Ari Tennenbaum claimed your dinner');
      expect(mealClaimedBody('Dinner, Tue 15 Dec'), 'Dinner, Tue 15 Dec');
      expect(mealReleasedTitle('Ari Tennenbaum', 'dinner'), 'Ari Tennenbaum released your dinner');
      expect(mealReleasedBody('Dinner, Tue 15 Dec'), 'Dinner, Tue 15 Dec · up for a claim again');
      expect(mealOfferedTitle('Dov Brenner', 'lunch'), 'Dov Brenner is giving a lunch');
      expect(mealOfferedBody('Lunch, Tue 15 Dec'), 'Lunch, Tue 15 Dec · the first to claim it gets it');
      expect(mealTakenBackTitle('Dov Brenner', 'lunch'), 'Dov Brenner took back the lunch you claimed');
      expect(mealTakenBackBody('Lunch, Tue 15 Dec'), 'Lunch, Tue 15 Dec · no longer yours');
      // The last has no caller under the rules as built; raised by hand, it reaches the claimer.
      c.read(notificationsStoreProvider.notifier).mealTakenBack(
            claimerId: demoStudentId,
            giverId: 's2',
            giverName: 'Dov Brenner',
            meal: 'lunch',
            mealTitle: 'Lunch, Tue 15 Dec',
          );
      expect(notesFor(c, demoStudentId).single.title, 'Dov Brenner took back the lunch you claimed');
      expect(notesFor(c, demoStudentId).single.route, RoutePaths.home);
    });
  });

  group('the simulated student who claims the meal YOU give', () {
    testMeals('claims it a few seconds later: the line, the notice and the pass are all there',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      final String id = ((await api(c).offer(MealType.dinner)) as Succeeded).id!;
      await tester.pump(simulatedClaimDelay - const Duration(milliseconds: 1));
      expect((await today(c)).myOffers.single.state, MealOfferState.open);
      clock.now = at(12, 0, 8);
      await tester.pump(const Duration(milliseconds: 1));
      final MealOffer mine = (await today(c)).myOffers.single;
      expect(mine.state, MealOfferState.claimed);
      final MealPerson taker = mine.claimer!;
      expect(isSimulatedPerson(taker.id), isTrue);
      expect(demoPersonById(taker.id)!.tenantId, landerCollegeId);
      expect(mine.claimedAt, at(12, 0, 8));
      final AppNotification note = notesFor(c, demoStudentId).single;
      expect(note.title, '${taker.name} claimed your dinner');
      final ChatMessage line = chatOf(c, demoStudentId, mine.conversationId!).messages.single;
      expect(plain(line.text), "Yoni Adler gave Tuesday's dinner to ${taker.name}. Claimed 12:00 PM.");
      // News to the giver: counted unread.
      expect(chatOf(c, demoStudentId, mine.conversationId!).unread, 1);
      expect((await api(c).pass(id)).value!.receiver, taker);
    });

    testMeals('not when the simulated students are switched off, and not a meal taken back in time',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      c.read(simulatedStudentsProvider.notifier).set(on: false);
      await api(c).offer(MealType.lunch);
      await tester.pump(simulatedClaimDelay * 2);
      expect((await today(c)).myOffers.single.state, MealOfferState.open);
      c.read(simulatedStudentsProvider.notifier).set(on: true);
      final String dinner = ((await api(c).offer(MealType.dinner)) as Succeeded).id!;
      expect(await api(c).withdraw(dinner), isA<Succeeded>());
      await tester.pump(simulatedClaimDelay * 2);
      expect((await today(c)).myOffers.last.state, MealOfferState.withdrawn);
      expect(notesFor(c, demoStudentId), isEmpty);
    });
  });

  group('"today", kept fresh for the screens', () {
    testMeals('it is asked when first read, after every write, and again at the release time',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      c.read(simulatedStudentsProvider.notifier).set(on: false);
      // Kept alive, as Home's row keeps it.
      final ProviderSubscription<MealsToday?> watching = c.listen(mealsTodayProvider, (_, _) {});
      expect(c.read(mealsTodayProvider), isNull);
      await tester.pump();
      expect(c.read(mealsTodayProvider)!.offers.single.giver.name, 'Dov Brenner');
      // A write shows at once.
      expect(await c.read(mealsTodayProvider.notifier).give(MealType.lunch), isA<Succeeded>());
      expect(c.read(mealsTodayProvider)!.myOffers.single.state, MealOfferState.open);
      // Time passes: the minute's tick brings the next made-up meal.
      clock.now = at(12, 21);
      await tester.pump(mealsRefreshEvery);
      expect(c.read(mealsTodayProvider)!.offers.map((MealOffer o) => o.giver.name), contains('Avi Lerner'));
      // Another student signs in: theirs is asked afresh. (A moment passes: with no screen to draw, the providers
      // catch up on the next turn of the clock.)
      signIn(c, demoOwnerId);
      await tester.pump(const Duration(milliseconds: 1));
      expect(c.read(mealsTodayProvider)!.myOffers, isEmpty);
      expect(c.read(mealsTodayProvider)!.offers.map((MealOffer o) => o.giver.name), contains('Yoni Adler'));
      // Signed out: nothing.
      c.read(sessionProvider.notifier).signOut();
      await tester.pump(const Duration(milliseconds: 1));
      expect(c.read(mealsTodayProvider), isNull);
      watching.close();
    });

    testMeals('a refusal still brings the row up to date',
        (WidgetTester tester, ProviderContainer c, Clock clock) async {
      final ProviderSubscription<MealsToday?> watching = c.listen(mealsTodayProvider, (_, _) {});
      await tester.pump();
      final MealOffer avi =
          c.read(mealsTodayProvider)!.offers.singleWhere((MealOffer o) => o.giver.name == 'Avi Lerner');
      clock.now = at(12, 33);
      expect(reason(await c.read(mealsTodayProvider.notifier).claim(avi.id)), someoneWasFaster.reason);
      expect(c.read(mealsTodayProvider)!.offers.any((MealOffer o) => o.id == avi.id), isFalse);
      watching.close();
    }, start: at(12, 25));
  });
}
