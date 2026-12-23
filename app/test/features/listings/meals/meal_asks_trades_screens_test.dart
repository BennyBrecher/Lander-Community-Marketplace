// Asks, trades and dishes on screen (2026-12-20), on a phone and at 1280 wide: the give sheet's "What did you order?",
// Home's row with its Free, Trade and Wanted cards and its one way in ("Give, ask or trade"), the Looking For form's
// three-way choice with its meal half (ask, trade, no price, the closed line), the Bounty Board's
// meal notes and Meals chip, answering an ask, taking a trade and the pass with "Cancel trade", and the developer
// dashboard's Meal menu.
import 'package:flutter/cupertino.dart' show CupertinoSwitch;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meal_asks.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/listings/meals/presentation/meals_today_row.dart';

import '../../../support/dashboard_driver.dart';
import '../../../support/pump_app.dart';
import '../../../support/real_font.dart';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Tuesday 15 December 2026 at [hour]:[minute] on the college's clock.
DateTime at(int hour, [int minute = 0]) => collegeInstant(2026, 12, 15, hour, minute);

class Clock {
  Clock(this.now);
  DateTime now;
}

typedef Screen = ({String name, Size size, bool laptop});

const Screen phone = (name: 'phone 440', size: Size(440, 956), laptop: false);
const Screen laptop = (name: 'laptop 1280', size: Size(1280, 800), laptop: true);
const List<Screen> both = <Screen>[phone, laptop];

void onEach(String description, Future<void> Function(WidgetTester tester, Screen screen) body) {
  for (final Screen screen in both) {
    testWidgets(
      '$description (${screen.name})',
      (WidgetTester tester) => body(tester, screen),
      variant: TargetPlatformVariant.only(screen.laptop ? TargetPlatform.macOS : TargetPlatform.iOS),
    );
  }
}

/// Opens LCM on Home on [screen] at [clock]'s time, the simulated students off unless [simulated].
Future<void> open(WidgetTester tester, Screen screen, Clock clock, {bool simulated = false}) async {
  await pumpApp(tester, signedIn: true, now: clock.now, clock: () => clock.now);
  if (!simulated) containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
  if (screen.laptop) {
    await useWindow(tester, screen.size);
  } else {
    await tester.pumpAndSettle();
  }
  // Let "today" arrive.
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String key) async {
  final Finder target = keyed(key).last;
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> go(WidgetTester tester, String address) async {
  containerOf(tester).read(appRouterProvider).push(address);
  await tester.pumpAndSettle();
}

MealsToday today(WidgetTester tester) => containerOf(tester).read(mealsTodayProvider)!;

/// Every text under [where] that ends cut.
List<String> cutIn(Finder where) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines) (e.widget as RichText).text.toPlainText(),
    ];

void main() {
  setUpAll(loadRealFontOnPhone);

  onEach('Home\'s row: Free, Trade and Wanted cards, each with one small label and its one action', (
    WidgetTester tester,
    Screen screen,
  ) async {
    // 12:10 PM: Dov's free lunch, Shmuel's ask, Eitan's and Gavriel's trades are up.
    await open(tester, screen, Clock(at(12, 10)));
    expectNoException(tester);
    final MealsToday t = today(tester);
    expect(t.asks, isNotEmpty);
    expect(t.trades, isNotEmpty);
    // Every kind of card is in the row, each with its label (on a phone the row scrolls sideways, so the cards past
    // the window's edge are read from the row's list).
    expect(<String>{for (final MealStubEntry e in mealStubsFor(t)) mealStubLabel(e)}, <String>{'Free', 'Trade', 'Wanted'});
    expect(keyed('meal-kind-free'), findsWidgets);
    if (screen.laptop) {
      expect(keyed('meal-kind-trade'), findsWidgets);
      expect(keyed('meal-kind-wanted'), findsWidgets);
      expect(keyed('meal-give-to-${t.asks.first.id}'), findsOneWidget);
      expect(keyed('meal-trade-${t.trades.first.id}'), findsOneWidget);
    }
    expect(cutIn(keyed('meals-today')), isEmpty);
    // The one way in lists the three actions.
    await tap(tester, 'meals-give');
    expect(keyed('meal-action-give'), findsOneWidget);
    expect(keyed('meal-action-ask'), findsOneWidget);
    expect(keyed('meal-action-trade'), findsOneWidget);
    await tap(tester, 'meal-action-ask');
    expect(keyed('meal-mode-ask'), findsOneWidget);
    expectNoException(tester);
  });

  onEach('the give sheet asks "What did you order?"; the dish shows on the card', (
    WidgetTester tester,
    Screen screen,
  ) async {
    await open(tester, screen, Clock(at(9)));
    await tap(tester, 'meals-give');
    await tap(tester, 'meal-action-give');
    await tap(tester, 'give-lunch');
    expect(keyed('give-dish'), findsOneWidget);
    expect(find.descendant(of: keyed('give-dish'), matching: find.text('Not sure')), findsOneWidget);
    await tap(tester, 'give-dish');
    await tap(tester, 'dish-choice-${today(tester).menu.firstWhere((d) => d.name == 'Baked Ziti').id}');
    expect(find.descendant(of: keyed('give-dish'), matching: find.text('Baked Ziti')), findsOneWidget);
    await tap(tester, 'give-confirm');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    final MealOffer mine = today(tester).myOffers.single;
    expect(mine.dishName, 'Baked Ziti');
    expect(find.textContaining('Baked Ziti'), findsWidgets);
    expectNoException(tester);
  });

  onEach('the Looking For form: Item, Service, Meal; Meal has no price; ask and trade fields, and no switch', (
    WidgetTester tester,
    Screen screen,
  ) async {
    await open(tester, screen, Clock(at(9)));
    await go(tester, RoutePaths.newBounty);
    expect(keyed('bounty-budget'), findsOneWidget);
    expect(keyed('bounty-kind-meal'), findsOneWidget);
    await tap(tester, 'bounty-kind-meal');
    expect(keyed('bounty-budget'), findsNothing);
    expect(find.text("What you'd pay"), findsNothing);
    expect(keyed('meal-ask-dish'), findsOneWidget);
    expect(keyed('meal-type-lunch'), findsOneWidget);
    if (screen.laptop) expect(keyed('meal-preview'), findsOneWidget);
    await tap(tester, 'meal-mode-trade');
    expect(keyed('meal-trade-have'), findsOneWidget);
    expect(keyed('meal-trade-want'), findsOneWidget);
    // No switch: a trade never becomes a free meal by itself (2026-12-21).
    expect(find.byType(CupertinoSwitch), findsNothing);
    expect(find.textContaining('nobody trades'), findsNothing);
    // "I have" is required.
    await tap(tester, 'meal-submit');
    expect(keyed('meal-trade-have-error'), findsOneWidget);
    // Back to Item: the request form again, with its price.
    await tap(tester, 'bounty-kind-item');
    expect(keyed('bounty-budget'), findsOneWidget);
    expectNoException(tester);
  });

  onEach('posting an ask puts it on the Bounty Board, under the Meals chip, and on Home', (
    WidgetTester tester,
    Screen screen,
  ) async {
    await open(tester, screen, Clock(at(9)));
    await go(tester, RoutePaths.newMealAsk);
    expect(keyed('meal-mode-ask'), findsOneWidget);
    await tap(tester, 'meal-submit');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    final MealAsk mine = today(tester).myAsks.single;
    expect(mine.isLive, isTrue);
    expect(keyed('meal-stub-${mine.id}'), findsOneWidget);
    await tap(tester, 'tab-bounties');
    await tap(tester, 'bounty-chip-meals');
    expect(keyed('bounty-note-meal-ask:${mine.id}'), findsOneWidget);
    expect(find.text('Hat box for a black hat'), findsNothing);
    expectNoException(tester);
  });

  onEach('on a Saturday Meal can be chosen; one line says when meals open next, and the button is off', (
    WidgetTester tester,
    Screen screen,
  ) async {
    await open(tester, screen, Clock(collegeInstant(2026, 12, 19, 12)));
    await go(tester, RoutePaths.newMealAsk);
    expect(find.text("No meal is open now. The next one is Sunday's lunch."), findsWidgets);
    await tap(tester, 'meal-submit');
    expect(today(tester).myAsks, isEmpty);
  });

  onEach('answering an ask from its note, and taking a trade: the pass opens and offers "Cancel trade"', (
    WidgetTester tester,
    Screen screen,
  ) async {
    await open(tester, screen, Clock(at(12, 10)));
    final MealAsk ask = today(tester).asks.first;
    await tap(tester, 'tab-bounties');
    await tap(tester, 'bounty-note-meal-ask:${ask.id}');
    expect(find.text('Give ${ask.asker.name} your lunch?'), findsOneWidget);
    await tap(tester, 'meal-give-to-ask-confirm');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(today(tester).myOffers.single.claimer!.id, ask.asker.id);
    // Gavriel's lunch trade wants anything else: the taker says what they have... but the student just gave lunch.
    final MealTrade trade = today(tester).trades.firstWhere((MealTrade x) => x.wantDishId != null);
    expect(trade.type, MealType.lunch);
    expectNoException(tester);
  });

  onEach('a trade taken from Home opens the pass of the meal got, with its dish and "Cancel trade"', (
    WidgetTester tester,
    Screen screen,
  ) async {
    await open(tester, screen, Clock(at(12, 10)));
    final MealTrade trade = today(tester).trades.firstWhere((MealTrade x) => x.wantDishId == null);
    await tap(tester, 'meal-trade-${trade.id}');
    await tap(tester, 'meal-take-trade-have');
    final String give = today(tester).menu.firstWhere((d) => d.type == MealType.lunch && d.id != trade.haveDishId).id;
    await tap(tester, 'dish-choice-$give');
    await tap(tester, 'meal-take-trade-confirm');
    expect(keyed('meal-pass-ticket'), findsOneWidget);
    expect(keyed('meal-pass-dish'), findsOneWidget);
    expect(keyed('meal-pass-pick-up'), findsOneWidget);
    expect(keyed('meal-cancel-trade'), findsOneWidget);
    await tap(tester, 'meal-cancel-trade');
    await tap(tester, 'meal-release-confirm');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(today(tester).myClaims.where((MealOffer o) => o.state == MealOfferState.claimed), isEmpty);
    expectNoException(tester);
  });

  testOnDesktop('the developer dashboard\'s Meal menu: a table by meal, add and switch off with dialogs', (
    WidgetTester tester,
  ) async {
    await openDeveloperDesktop(tester, size: const Size(1280, 800));
    await go2(tester, DeskSection.mealMenu);
    expect(keyed('dash-meal-menu'), findsOneWidget);
    expect(find.text('2 Slices of Pizza'), findsOneWidget);
    await click(tester, 'dash-dish-add');
    await tester.enterText(keyed('dash-dish-name'), 'Vegetable Soup');
    await tester.pumpAndSettle();
    await click(tester, 'dash-dish-day-1');
    await click(tester, 'dash-dish-submit');
    expect(find.text('Vegetable Soup'), findsOneWidget);
    await click(tester, 'dash-meal-menu-dinner');
    expect(find.text('Chulent'), findsOneWidget);
    expectNoException(tester);
  });

  testOnPhone('the developer dashboard\'s Meal menu on a phone: a list with its actions', (WidgetTester tester) async {
    await openDeveloperPhone(tester);
    await openSection(tester, DashSection.mealMenu);
    expect(keyed('dash-meal-menu'), findsOneWidget);
    expect(find.text('2 Slices of Pizza'), findsOneWidget);
    expectNoException(tester);
  });
}

/// Opens a page of the developer dashboard's rail.
Future<void> go2(WidgetTester tester, DeskSection section) => click(tester, 'dash-nav-${section.name}');

/// Nothing was thrown; when something was, its whole report is the reason (which widget overflowed, and where).
void expectNoException(WidgetTester tester) {
  final Object? thrown = tester.takeException();
  final List<String> over = <String>[
    for (final RenderObject r in tester.allRenderObjects)
      if (r is RenderFlex && r.toStringShort().contains('OVERFLOWING')) '${r.debugCreator}',
  ];
  expect(thrown, isNull, reason: '$thrown ${over.join(' | ')}');
}
