// The practice copy's asks and trades (practice_meals.dart, 2026-12-20), with a clock the test drives: dishes on a
// given meal, one live ask per meal time, answering an ask, an ask told when a meal fits and closed when its owner
// gets one, one live trade per meal time, LCM pairing two posts that fit, a tap on "Trade" (first tap wins), cancelling
// a trade, and everything ending at the release time. Also the made-up asks and trades
// of the day, and the developer's practice menu.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meal_asks.dart';
import 'package:lcm/features/listings/meals/data/meal_menu.dart';
import 'package:lcm/features/listings/meals/data/meal_words.dart';
import 'package:lcm/features/listings/meals/data/meals_api.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/listings/meals/data/practice_menu.dart';
import 'package:lcm/features/listings/meals/data/practice_menu_store.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/meal_notifications.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/accounts.dart';
import '../../../support/practice_sales.dart';

/// Tuesday 15 December 2026 at [hour]:[minute] on the college's clock.
DateTime at(int hour, [int minute = 0]) => collegeInstant(2026, 12, 15, hour, minute);

const MealDay tuesday = MealDay(2026, 12, 15);

/// Two more students at Lander, to give, ask and trade as (the made-up students cannot be signed in as).
final StoredAccount dov = testAccount(id: 'acct-dov', username: 'dov_b', email: 'dov@student.touro.edu');
final StoredAccount naf = testAccount(id: 'acct-naf', username: 'naf_s', email: 'naf@student.touro.edu');
const String dovId = 'acct-dov';
const String nafId = 'acct-naf';

class Clock {
  Clock(this.now);
  DateTime now;
}

void testMeals(
  String description,
  Future<void> Function(WidgetTester tester, ProviderContainer c, Clock clock) body, {
  DateTime? start,
  bool simulated = false,
}) {
  testWidgets(description, (WidgetTester tester) async {
    final Clock clock = Clock(start ?? at(9));
    SharedPreferences.setMockInitialValues(<String, Object>{
      sessionKey: demoStudentId,
      ...storedAccounts(<StoredAccount>[dov, naf]),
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
    if (!simulated) c.read(simulatedStudentsProvider.notifier).set(on: false);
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

/// The dish of today's [type] menu named [name].
Future<MealDish> dish(ProviderContainer c, MealType type, String name) async =>
    dishesOf((await today(c)).menu, type).firstWhere((MealDish d) => d.name == name);

String reason(Outcome o) => (o as NotAllowed).reason.replaceAll('\u00A0', ' ');

String idOf(Outcome o) => (o as Succeeded).id!;

List<AppNotification> notesFor(ProviderContainer c, String id) => <AppNotification>[
      for (final AppNotification n in c.read(notificationsStoreProvider))
        if (n.recipientId == id) n,
    ];

void main() {
  group('the menu', () {
    test('the practice menu is the canon file: 57 dishes, lunch then dinner, weekdays from Monday 1 to Sunday 7', () {
      expect(practiceMenu, hasLength(57));
      expect(practiceMenu.first.name, '2 Slices of Pizza');
      expect(practiceMenu.first.weekdays, <int>[2, 4, 5, 7]);
      expect(practiceMenu.where((PracticeDish d) => d.type == MealType.lunch), hasLength(34));
      expect(practiceMenu.where((PracticeDish d) => d.type == MealType.dinner), hasLength(23));
    });

    testMeals('today\'s menu holds the switched-on dishes served today, at Lander only', (
      WidgetTester tester,
      ProviderContainer c,
      Clock clock,
    ) async {
      final MealsToday t = await today(c);
      // Tuesday: pizza is on the Sun/Tue/Thu/Fri lunch list; the Mon/Wed-only dishes are not.
      final List<String> lunch = <String>[for (final MealDish d in dishesOf(t.menu, MealType.lunch)) d.name];
      expect(lunch.first, '2 Slices of Pizza');
      for (final MealDish d in t.menu) {
        expect(d.weekdays, contains(DateTime.tuesday), reason: d.name);
      }
      // A switched-off dish leaves today's menu.
      final PracticeMenu menu = c.read(practiceMenuProvider.notifier);
      final StoredDish pizza = menu.of(landerCollegeId).first;
      expect(menu.setActive(pizza.id, active: false), isNull);
      expect(dishesOf((await today(c)).menu, MealType.lunch).map((MealDish d) => d.name), isNot(contains(pizza.name)));
      // Renames and reorders are checked as the server checks them.
      expect(menu.update(pizza.id, name: 'x', weekdays: const <int>[1]).refusal, dishNameLengthWords);
      expect(menu.update(pizza.id, name: 'Pizza', weekdays: const <int>[]).refusal, dishWeekdaysWords);
      expect(menu.reorder(tenantId: landerCollegeId, type: MealType.lunch, orderedIds: <String>[pizza.id]),
          dishOrderWords);
      expect(menu.todayAt(sampleCollegeId, tuesday), isEmpty);
    });
  });

  group('giving with a dish', () {
    testMeals('the dish shows on the meal and on the pass; a dish not on today\'s menu is refused', (
      WidgetTester tester,
      ProviderContainer c,
      Clock clock,
    ) async {
      final MealDish ziti = await dish(c, MealType.lunch, 'Baked Ziti');
      final Outcome gave = await api(c).offer(MealType.lunch, dishId: ziti.id);
      final MealOffer mine = (await today(c)).myOffers.single;
      expect(mine.dishName, 'Baked Ziti');
      expect(mealWithDish(mine.type, mine.dishName), 'Lunch · Baked Ziti');
      signIn(c, dovId);
      expect(await api(c).claim(idOf(gave)), isA<Succeeded>());
      final MealPass pass = (await api(c).pass(idOf(gave))).value!;
      expect(pass.dishName, 'Baked Ziti');
      expect(passPickUpWords(pass).replaceAll('\u00A0', ' '), "Pick up Baked Ziti. It is under Yoni Adler's name.");
      // A dish from the dinner list (or another day) is refused for lunch.
      signIn(c, nafId);
      final MealDish dinner = dishesOf((await today(c)).menu, MealType.dinner).first;
      expect(reason(await api(c).offer(MealType.lunch, dishId: dinner.id)), dishNotOnMenu(MealType.lunch).reason);
    });
  });

  group('asking for a meal', () {
    testMeals('one live ask per meal time; it ends at the release time; its owner can delete it', (
      WidgetTester tester,
      ProviderContainer c,
      Clock clock,
    ) async {
      final Outcome asked = await api(c).ask(MealType.lunch, note: 'Any dish is great.');
      expect(asked, isA<Succeeded>());
      expect(reason(await api(c).ask(MealType.lunch)), alreadyAsked(MealType.lunch).reason);
      expect(await api(c).ask(MealType.dinner), isA<Succeeded>());
      MealsToday t = await today(c);
      expect(t.myAsks.where((MealAsk a) => a.isLive), hasLength(2));
      // Others see it.
      signIn(c, dovId);
      expect((await today(c)).asks.map((MealAsk a) => a.id), contains(idOf(asked)));
      expect(reason(await api(c).deleteAsk(idOf(asked))), onlyAskerDeletes.reason);
      signIn(c, demoStudentId);
      expect(await api(c).deleteAsk(idOf(asked)), isA<Succeeded>());
      t = await today(c);
      expect(t.myAsks.firstWhere((MealAsk a) => a.id == idOf(asked)).state, MealAskState.deleted);
      // Deleted, it may be asked again.
      final Outcome again = await api(c).ask(MealType.lunch);
      clock.now = at(16, 30);
      t = await today(c);
      expect(t.myAsks.firstWhere((MealAsk a) => a.id == idOf(again)).state, MealAskState.over);
      expect(reason(await api(c).ask(MealType.lunch)), reason(mealAlreadyFree(MealType.lunch, at(16, 30))));
    });

    testMeals('answering an ask gives the meal straight to the asker, who holds it and is told; the ask closes', (
      WidgetTester tester,
      ProviderContainer c,
      Clock clock,
    ) async {
      final Outcome asked = await api(c).ask(MealType.lunch);
      signIn(c, dovId);
      final MealDish ziti = await dish(c, MealType.lunch, 'Baked Ziti');
      final Outcome gave = await api(c).giveToAsk(idOf(asked), dishId: ziti.id);
      expect(gave, isA<Succeeded>());
      // A second giver is too late.
      signIn(c, nafId);
      expect(reason(await api(c).giveToAsk(idOf(asked))), askAnswered.reason);
      signIn(c, demoStudentId);
      final MealsToday t = await today(c);
      final MealOffer held = t.myClaims.single;
      expect(held.id, idOf(gave));
      expect(held.giver.id, dovId);
      expect(held.dishName, 'Baked Ziti');
      expect(t.myAsks.single.state, MealAskState.gotMeal);
      expect(notesFor(c, demoStudentId).where((AppNotification n) => n.title.contains('gave you their lunch')),
          hasLength(1));
      // The asker may not ask again for that meal: they hold one.
      expect(reason(await api(c).ask(MealType.lunch)), alreadyHaveMeal(MealType.lunch).reason);
    });

    testMeals('an ask that named a dish is given as that dish; a giver who gave already, or an asker who holds one, '
        'is refused', (WidgetTester tester, ProviderContainer c, Clock clock) async {
      final MealDish salmon = await dish(c, MealType.lunch, 'Teriyaki Salmon');
      final Outcome asked = await api(c).ask(MealType.lunch, dishId: salmon.id);
      signIn(c, dovId);
      expect(await api(c).offer(MealType.lunch), isA<Succeeded>());
      expect(reason(await api(c).giveToAsk(idOf(asked))), alreadyGave(MealType.lunch).reason);
      signIn(c, nafId);
      final Outcome gave = await api(c).giveToAsk(idOf(asked), dishId: (await dish(c, MealType.lunch, 'Baked Ziti')).id);
      signIn(c, demoStudentId);
      expect((await today(c)).myClaims.single.id, idOf(gave));
      expect((await today(c)).myClaims.single.dishName, 'Teriyaki Salmon');
    });

    testMeals('a meal given the ordinary way tells each student whose live ask it fits, once; claiming closes the ask', (
      WidgetTester tester,
      ProviderContainer c,
      Clock clock,
    ) async {
      final MealDish salmon = await dish(c, MealType.lunch, 'Teriyaki Salmon');
      await api(c).ask(MealType.lunch, dishId: salmon.id);
      signIn(c, dovId);
      // Another dish does not fit; Teriyaki Salmon does.
      final Outcome ziti = await api(c).offer(MealType.lunch, dishId: (await dish(c, MealType.lunch, 'Baked Ziti')).id);
      expect(ziti, isA<Succeeded>());
      expect(notesFor(c, demoStudentId).where((AppNotification n) => n.title.contains('is giving a lunch')), isEmpty);
      signIn(c, nafId);
      final Outcome fits = await api(c).offer(MealType.lunch, dishId: salmon.id);
      expect(notesFor(c, demoStudentId).where((AppNotification n) => n.title.contains('is giving a lunch')),
          hasLength(1));
      signIn(c, demoStudentId);
      expect(await api(c).claim(idOf(fits)), isA<Succeeded>());
      expect((await today(c)).myAsks.single.state, MealAskState.gotMeal);
    });

    testMeals('a simulated student answers the demo student\'s ask a few seconds later', (
      WidgetTester tester,
      ProviderContainer c,
      Clock clock,
    ) async {
      await api(c).ask(MealType.lunch);
      await tester.pump(simulatedClaimDelay + const Duration(seconds: 1));
      final MealsToday t = await today(c);
      expect(t.myClaims, hasLength(1));
      expect(t.myAsks.single.state, MealAskState.gotMeal);
    }, simulated: true);

    // Found 2026-12-20: at 12:10 a lunch ask was never answered (the giver picked had a lunch trade up, and the give
    // was refused without a word). At every scripted time some simulated student who can really give answers.
    for (final (int hour, int minute, MealType type) when in <(int, int, MealType)>[
      (11, 0, MealType.lunch),
      (12, 10, MealType.lunch),
      (13, 0, MealType.lunch),
      (17, 40, MealType.dinner),
    ]) {
      testMeals('a simulated student answers an ask posted at ${when.$1}:${when.$2.toString().padLeft(2, '0')}', (
        WidgetTester tester,
        ProviderContainer c,
        Clock clock,
      ) async {
        expect(await api(c).ask(when.$3), isA<Succeeded>());
        await tester.pump(simulatedClaimDelay + const Duration(seconds: 1));
        final MealsToday t = await today(c);
        expect(t.myAsks.single.state, MealAskState.gotMeal);
        expect(t.myClaims.where((MealOffer o) => o.type == when.$3), hasLength(1));
      }, simulated: true, start: at(when.$1, when.$2));
    }
  });

  group('trading', () {
    testMeals('one live trade per meal time, not while giving; "I have" is today\'s menu; want differs from have', (
      WidgetTester tester,
      ProviderContainer c,
      Clock clock,
    ) async {
      final MealDish ziti = await dish(c, MealType.lunch, 'Baked Ziti');
      final MealDish salmon = await dish(c, MealType.lunch, 'Teriyaki Salmon');
      expect(reason(await api(c).postTrade(MealType.lunch, haveDishId: ziti.id, wantDishId: ziti.id)),
          sameDishTrade.reason);
      final Outcome posted = await api(c).postTrade(MealType.lunch, haveDishId: ziti.id, wantDishId: salmon.id);
      expect(posted, isA<Succeeded>());
      expect(reason(await api(c).postTrade(MealType.lunch, haveDishId: salmon.id)), alreadyTrading(MealType.lunch).reason);
      expect(reason(await api(c).offer(MealType.lunch)), giveWhileTrading(MealType.lunch).reason);
      // Giving first, a trade is refused.
      expect(await api(c).offer(MealType.dinner), isA<Succeeded>());
      final MealDish dinner = dishesOf((await today(c)).menu, MealType.dinner).first;
      expect(reason(await api(c).postTrade(MealType.dinner, haveDishId: dinner.id)), tradeWhileGiving(MealType.dinner).reason);
      // Its owner may delete it while it waits; then it is gone from the board.
      expect(await api(c).deleteTrade(idOf(posted)), isA<Succeeded>());
      expect((await today(c)).myTrades.single.state, MealTradeState.deleted);
    });

    testMeals('LCM pairs a new post with the oldest post that fits, at once: two meals given to each other', (
      WidgetTester tester,
      ProviderContainer c,
      Clock clock,
    ) async {
      final MealDish ziti = await dish(c, MealType.lunch, 'Baked Ziti');
      final MealDish salmon = await dish(c, MealType.lunch, 'Teriyaki Salmon');
      signIn(c, dovId);
      final Outcome older = await api(c).postTrade(MealType.lunch, haveDishId: salmon.id);
      clock.now = at(9, 5);
      signIn(c, nafId);
      final Outcome alsoFits = await api(c).postTrade(MealType.lunch, haveDishId: salmon.id, wantDishId: ziti.id);
      clock.now = at(9, 10);
      signIn(c, demoStudentId);
      final Outcome mine = await api(c).postTrade(MealType.lunch, haveDishId: ziti.id, wantDishId: salmon.id);
      final MealsToday t = await today(c);
      final MealTrade trade = t.myTrades.single;
      expect(trade.id, idOf(mine));
      expect(trade.state, MealTradeState.paired);
      // The oldest that fits: Dov Brenner's (wants anything else), not Naftali's.
      expect(trade.partner!.id, dovId);
      final MealOffer got = t.myClaims.single;
      expect(got.giver.id, dovId);
      expect(got.dishName, 'Teriyaki Salmon');
      expect(got.isTrade, isTrue);
      expect(t.myOffers.single.claimer!.id, dovId);
      expect(t.myOffers.single.dishName, 'Baked Ziti');
      expect(t.trades.map((MealTrade x) => x.id), <String>[idOf(alsoFits)]);
      expect(t.trades.map((MealTrade x) => x.id), isNot(contains(idOf(older))));
      // Both sides are told, with what to pick up and under whose name.
      expect(
        notesFor(c, demoStudentId).where((AppNotification n) => n.body == "Pick up Teriyaki Salmon. It is under "
            "${dov.account.displayName}'s name."),
        hasLength(1),
      );
      expect(notesFor(c, dovId).where((AppNotification n) => n.title.contains('trade with Yoni Adler is set')),
          hasLength(1));
      // The pass offers "Cancel trade".
      final MealPass pass = (await api(c).pass(got.id)).value!;
      expect(pass.isTrade, isTrue);
    });

    testMeals('a tap on "Trade": first tap wins; a post that wants anything else takes the taker\'s dish', (
      WidgetTester tester,
      ProviderContainer c,
      Clock clock,
    ) async {
      final MealDish ziti = await dish(c, MealType.lunch, 'Baked Ziti');
      final MealDish salmon = await dish(c, MealType.lunch, 'Teriyaki Salmon');
      signIn(c, dovId);
      final Outcome post = await api(c).postTrade(MealType.lunch, haveDishId: salmon.id);
      signIn(c, demoStudentId);
      expect(reason(await api(c).takeTrade(idOf(post))), pickWhatYouHave.reason);
      expect(reason(await api(c).takeTrade(idOf(post), haveDishId: salmon.id)), sameDishTrade.reason);
      final Outcome took = await api(c).takeTrade(idOf(post), haveDishId: ziti.id);
      expect(took, isA<Succeeded>());
      final MealsToday t = await today(c);
      expect(t.myClaims.single.id, idOf(took));
      expect(t.myClaims.single.dishName, 'Teriyaki Salmon');
      // A second tap is too late.
      signIn(c, nafId);
      expect(reason(await api(c).takeTrade(idOf(post), haveDishId: ziti.id)), tradeAlreadyPaired.reason);
      expect(reason(await api(c).deleteTrade(idOf(post))), onlyOwnerDeletesTrade.reason);
    });

    testMeals('either side may cancel until the release time: both meals go back, the other side is told, their post '
        'goes back up and the canceller\'s is gone', (WidgetTester tester, ProviderContainer c, Clock clock) async {
      final MealDish ziti = await dish(c, MealType.lunch, 'Baked Ziti');
      final MealDish salmon = await dish(c, MealType.lunch, 'Teriyaki Salmon');
      signIn(c, dovId);
      final Outcome theirs = await api(c).postTrade(MealType.lunch, haveDishId: salmon.id, wantDishId: ziti.id);
      signIn(c, demoStudentId);
      final Outcome mine = await api(c).postTrade(MealType.lunch, haveDishId: ziti.id, wantDishId: salmon.id);
      final MealOffer got = (await today(c)).myClaims.single;
      expect(await api(c).cancelTrade(got.id), isA<Succeeded>());
      MealsToday t = await today(c);
      expect(t.myClaims.where((MealOffer o) => o.state == MealOfferState.claimed), isEmpty);
      expect(t.myTrades.firstWhere((MealTrade x) => x.id == idOf(mine)).state, MealTradeState.deleted);
      expect(t.trades.map((MealTrade x) => x.id), contains(idOf(theirs)));
      expect(notesFor(c, dovId).where((AppNotification n) => n.title.contains('canceled your lunch trade')),
          hasLength(1));
      // P13: the older "trade is set" notices of both sides say what became of it and open Home, not a dead pass.
      final List<AppNotification> set = <AppNotification>[
        for (final AppNotification n in c.read(notificationsStoreProvider))
          if (n.title.contains('trade with')) n,
      ];
      expect(set, isNotEmpty);
      for (final AppNotification n in set) {
        expect(n.body, tradeWasCanceledBody);
        expect(n.route, RoutePaths.home);
        // C12 (round 3): its title no longer says "is set".
        expect(n.title, isNot(endsWith('is set')));
      }
      // After the release time there is nothing to cancel.
      signIn(c, nafId);
      final Outcome again = await api(c).postTrade(MealType.lunch, haveDishId: ziti.id, wantDishId: salmon.id);
      t = await today(c);
      expect(t.myTrades.firstWhere((MealTrade x) => x.id == idOf(again)).state, MealTradeState.paired);
      final MealOffer got2 = t.myClaims.single;
      clock.now = at(16, 30);
      expect(reason(await api(c).cancelTrade(got2.id)), reason(mealAlreadyEnded(at(16, 30))));
    });

    testMeals('a trade nobody takes stays up until the release time, and never becomes a free meal', (
      WidgetTester tester,
      ProviderContainer c,
      Clock clock,
    ) async {
      final MealDish ziti = await dish(c, MealType.lunch, 'Baked Ziti');
      final List<MealDish> lunch = dishesOf((await today(c)).menu, MealType.lunch);
      await api(c).postTrade(
        MealType.lunch,
        haveDishId: ziti.id,
        wantDishId: lunch.lastWhere((MealDish d) => d.id != ziti.id).id,
      );
      for (final DateTime moment in <DateTime>[at(9, 31), at(11), at(16, 29)]) {
        clock.now = moment;
        final MealsToday t = await today(c);
        expect(t.myTrades.single.state, MealTradeState.open, reason: '$moment');
        expect(t.myOffers, isEmpty);
      }
      expect(notesFor(c, demoStudentId).where((AppNotification n) => n.title.contains('trade')), isEmpty);
      clock.now = at(16, 30);
      expect((await today(c)).myTrades.single.state, MealTradeState.over);
    });
  });

  group('the made-up asks and trades of the day', () {
    testMeals('they appear at their times, one trade is taken by a made-up student', (
      WidgetTester tester,
      ProviderContainer c,
      Clock clock,
    ) async {
      MealsToday t = await today(c);
      expect(t.asks, isEmpty);
      expect(t.trades, isEmpty);
      clock.now = at(11, 15);
      t = await today(c);
      expect(t.asks.map((MealAsk a) => a.asker.id), <String>['s3']);
      clock.now = at(12, 10);
      t = await today(c);
      expect(t.trades.map((MealTrade x) => x.owner.id), <String>['s7', 's12']);
      // 12:50: Moshe Kaplowitz trades with Gavriel's post, so it leaves the board.
      clock.now = at(12, 50);
      t = await today(c);
      expect(t.trades.map((MealTrade x) => x.owner.id), <String>['s7']);
      // 5:31 PM: Naftali gives his dinner, with its dish: an ordinary free meal, no trade before it.
      bool his(MealOffer o) => o.giver.id == 's6' && o.type == MealType.dinner;
      clock.now = at(17, 30);
      t = await today(c);
      expect(t.offers.where(his), isEmpty);
      expect(t.trades.where((MealTrade x) => x.type == MealType.dinner), isEmpty);
      clock.now = at(17, 31);
      t = await today(c);
      expect(t.offers.where(his).single.dishName, 'Poppers');
      expect(idOf(await api(c).claim(t.offers.where(his).single.id)), isNotEmpty);
      // At the release time asks and trades leave.
      clock.now = at(22, 30);
      t = await today(c);
      expect(t.asks, isEmpty);
      expect(t.trades, isEmpty);
    });

    testMeals('Eitan\'s lunch trade fits a student who has Teriyaki Salmon and wants pizza: LCM pairs them', (
      WidgetTester tester,
      ProviderContainer c,
      Clock clock,
    ) async {
      final MealDish pizza = await dish(c, MealType.lunch, '2 Slices of Pizza');
      final MealDish salmon = await dish(c, MealType.lunch, 'Teriyaki Salmon');
      await api(c).postTrade(MealType.lunch, haveDishId: salmon.id, wantDishId: pizza.id);
      clock.now = at(11, 31);
      final MealsToday t = await today(c);
      expect(t.myTrades.single.state, MealTradeState.paired);
      expect(t.myTrades.single.partner!.id, 's7');
      expect(t.myClaims.single.dishName, '2 Slices of Pizza');
    });
  });
}
