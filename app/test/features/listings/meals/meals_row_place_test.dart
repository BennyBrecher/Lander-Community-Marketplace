// Where Home's "Meals today" row sits, its keyboard, and its empty line (2026-12-17), in a real font
// (support/real_font.dart), on phones 375, 393 and 440 wide and in laptop windows 1024, 1280 and 1440 wide.
//
//   WHERE. A meal is only useful in the minutes after it is given. With a meal to show (one to claim, the student's
//   own, or the one they hold) the row is the FIRST thing in Home's content, at both sizes, whole on the first screen.
//   With only its one line that nobody is giving, it waits lower (under the first row on a phone, under the second in
//   a laptop's window). It used to sit there always, below the fold on a laptop. A meal given or taken back moves the
//   row between its two places, and what is said afterwards (the toast) is still said.
//
//   THE KEYBOARD, in a laptop's window. "Give my meal", each stub's buttons and the empty line's link are stops for
//   Tab, after Home's bar, each with the focus ring; Enter and Space press them. They had been taken out of reach.
//
//   THE EMPTY LINE says what is true in this build. The practice copy's request form has no categories, so the link
//   is "Post a request" (the server build's "Post a request in Meals" is checked in test_server/meals_test.dart).
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/confirm_sheet.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meal_words.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/listings/meals/presentation/give_meal_sheet.dart';
import 'package:lcm/features/listings/meals/presentation/meal_pass_screen.dart';
import 'package:lcm/features/listings/meals/presentation/meals_today_row.dart';
import 'package:lcm/features/listings/presentation/listing_card.dart';

import '../../../support/real_font.dart';
import '../../student_laptop_frame_test.dart' show keyboardOn, railKeys, ringShows;
import 'meals_screens_test.dart'
    show
        Clock,
        Screen,
        app,
        at,
        cutIn,
        dovsLunch,
        homeScroll,
        keyed,
        laptop1024,
        laptop1280,
        laptop1440,
        moveTo,
        onEach,
        open,
        phone375,
        phone393,
        phone440,
        said,
        tap,
        toastGone,
        wordsIn;

const List<Screen> _everyScreen = <Screen>[phone375, phone393, phone440, laptop1024, laptop1280, laptop1440];

/// Where Home's content starts on [screen]: on a phone, the soft edge under the search row; in a laptop's window,
/// 16 points under the line of category chips.
double _contentTop(WidgetTester tester, Screen screen) => screen.laptop
    ? tester.getRect(find.byKey(const Key('home-categories'))).bottom + AppSpace.s16
    : tester.getRect(find.byKey(const Key('home-search-field'))).bottom + AppMetrics.chromeFade;

/// Home's page, scrolled back to its top.
Future<void> _toTop(WidgetTester tester) async {
  tester.state<ScrollableState>(homeScroll()).position.jumpTo(0);
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

/// [keyboardOn], false while nothing keyed [key] is built (a row scrolled out of the window).
bool _on(WidgetTester tester, String key) => find.byKey(Key(key)).evaluate().isNotEmpty && keyboardOn(tester, key);

/// Presses Tab until the keyboard is on [key]: not before the [atLeast]th press, and within 60. The first press is
/// on the rail's first line: the rail comes first on every laptop page, Home too (2026-12-17).
Future<void> _tabTo(WidgetTester tester, String key, {required int atLeast}) async {
  int presses = 0;
  while (!_on(tester, key) && presses < 60) {
    await _press(tester, LogicalKeyboardKey.tab);
    presses += 1;
    if (presses == 1) expect(keyboardOn(tester, railKeys.first), isTrue, reason: 'the rail comes first');
  }
  expect(_on(tester, key), isTrue, reason: 'Tab reaches $key');
  expect(presses, greaterThanOrEqualTo(atLeast), reason: 'the rail and the bar come first');
}

void main() {
  setUpAll(loadRealFontOnPhone);

  test('the row leads while it has a stub, and only then', () {
    MealsToday day({List<MealOffer> offers = const <MealOffer>[], bool open = true}) => MealsToday(
          now: at(12),
          day: const MealDay(2026, 12, 15),
          periods: <MealPeriod>[MealPeriod(type: MealType.lunch, releaseAt: at(16, 30), open: open)],
          offers: offers,
          myOffers: const <MealOffer>[],
          myClaims: const <MealOffer>[],
        );
    expect(mealsRowLeads(null), isFalse);
    expect(mealsRowLeads(day()), isFalse, reason: 'nobody is giving: the empty line');
    expect(mealsRowLeads(day(open: false)), isFalse, reason: 'no row at all');
  });

  group('where the row sits', () {
    onEach(_everyScreen, 'with a meal to claim it is the first thing in Home\'s content, whole on the first screen',
        (WidgetTester tester, Screen screen) async {
      await open(tester, screen, Clock(at(12)));
      expect(app(tester).read(mealsRowLeadsProvider), isTrue);
      expect(tester.state<ScrollableState>(homeScroll()).position.pixels, 0, reason: 'nothing had to be scrolled');
      final Rect strip = tester.getRect(keyed('meals-today'));
      expect(strip.top, _contentTop(tester, screen));
      // Row 01 follows it, its heading still numbered 01.
      final Rect firstRow = tester.getRect(find.byKey(const Key('home-row-history')));
      expect(firstRow.top, strip.bottom);
      expect(find.textContaining('01 · '), findsOneWidget);
      // The whole strip is on the first screen, clear of the phone's tab bar, and row 01's cards begin under it.
      final double floor =
          screen.laptop ? screen.size.height : screen.size.height - screen.bottom - AppMetrics.tabBarReach;
      expect(tester.getRect(keyed('meal-stub-$dovsLunch')).bottom, lessThan(floor));
      expect(tester.getRect(find.byType(ListingCard).first).top, lessThan(floor));
      expect(wordsIn(keyed('meal-stub-$dovsLunch')), <String>['Lunch from Dov B.', 'until 4:30 PM', 'Claim']);
      expect(cutIn(keyed('meals-today')), isEmpty);
      expect(tester.takeException(), isNull);
    });

    onEach(_everyScreen, 'with only its empty line it waits lower, and Home opens on row 01',
        (WidgetTester tester, Screen screen) async {
      await open(tester, screen, Clock(at(9)));
      expect(app(tester).read(mealsRowLeadsProvider), isFalse);
      await _toTop(tester);
      final Rect firstRow = tester.getRect(find.byKey(const Key('home-row-history')));
      expect(firstRow.top, _contentTop(tester, screen), reason: 'the first row starts the content');
      final Rect quiet = tester.getRect(keyed('meals-today'));
      // Under the first row on a phone, under the second in a laptop's window.
      final Rect above =
          tester.getRect(find.byKey(Key(screen.laptop ? 'home-row-major' : 'home-row-history'), skipOffstage: false));
      expect(quiet.top, above.bottom);
      expect(keyed('meals-none'), findsOneWidget);
      expect(keyed('meals-stubs'), findsNothing);
    });

    onEach(<Screen>[phone393, laptop1280], 'giving a meal when nobody is brings the row to the top, and the toast '
        'still says so; taken back, it goes back down, and says so', (WidgetTester tester, Screen screen) async {
      await open(tester, screen, Clock(at(9)), simulated: false);
      expect(app(tester).read(mealsRowLeadsProvider), isFalse);
      await tap(tester, 'meals-give'); // "Give, ask or trade", then its first choice (2026-12-20).
      await tap(tester, 'meal-action-give');
      expect(find.byType(GiveMealSheet), findsOneWidget);
      await tap(tester, 'give-lunch');
      await tap(tester, 'give-confirm');
      // The row moved while the sheet was closing; what it had to say is said all the same.
      expect(said('Your lunch is up until 4:30 PM.'), findsOneWidget);
      expect(app(tester).read(mealsRowLeadsProvider), isTrue);
      await _toTop(tester);
      final String mine = app(tester).read(mealsTodayProvider)!.myOffers.single.id;
      final Rect strip = tester.getRect(keyed('meals-today'));
      expect(strip.top, _contentTop(tester, screen));
      expect(tester.getRect(find.byKey(const Key('home-row-history'))).top, strip.bottom);
      expect(wordsIn(keyed('meal-stub-$mine')), <String>['Your lunch', 'Up until 4:30 PM', 'Take back']);
      await toastGone(tester);

      await tap(tester, 'meal-take-back-$mine');
      expect(find.byType(ConfirmSheet), findsOneWidget);
      await tap(tester, 'meal-take-back-confirm');
      expect(said('Your lunch is yours again.'), findsOneWidget);
      expect(app(tester).read(mealsRowLeadsProvider), isFalse);
      await _toTop(tester);
      expect(tester.getRect(find.byKey(const Key('home-row-history'))).top, _contentTop(tester, screen));
      expect(keyed('meals-none'), findsOneWidget);
      await toastGone(tester);
    });

    onEach(<Screen>[phone393, laptop1280], 'the meal the student holds keeps the row first when nobody else is giving',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(12));
      await open(tester, screen, clock);
      await tap(tester, 'meal-claim-$dovsLunch');
      expect(find.byType(MealPassScreen), findsOneWidget);
      app(tester).read(appRouterProvider).pop();
      await tester.pumpAndSettle();
      await moveTo(tester, clock, at(12, 5));
      expect(app(tester).read(mealsTodayProvider)!.offers, isEmpty, reason: 'nobody else is giving now');
      final Rect strip = tester.getRect(keyed('meals-today'));
      expect(strip.top, _contentTop(tester, screen));
      expect(wordsIn(keyed('meal-stub-$dovsLunch')).take(2), <String>['Lunch from Dov B.', 'Yours until 4:30 PM']);
    });
  });

  group('the keyboard, in a laptop\'s window', () {
    onEach(<Screen>[laptop1024, laptop1280], 'Tab goes from Home\'s bar to "Give my meal", then to Claim, each with '
        'the focus ring; Enter claims', (WidgetTester tester, Screen screen) async {
      await open(tester, screen, Clock(at(12)));
      // The rail's lines, then Home's bar (the search box, the filters, Post), then the line of category chips, which
      // became Tab stops on 2026-12-17 (it was three presses to the bar's end, the fourth on "Give my meal"), then the
      // row.
      await _tabTo(tester, 'meals-give', atLeast: railKeys.length + 4);
      expect(ringShows(tester, 'meals-give'), isTrue);
      await _press(tester, LogicalKeyboardKey.tab);
      expect(keyboardOn(tester, 'meal-claim-$dovsLunch'), isTrue);
      expect(ringShows(tester, 'meal-claim-$dovsLunch'), isTrue);
      expect(ringShows(tester, 'meals-give'), isFalse, reason: 'one ring at a time');
      // The next Tab leaves the row for row 01, whose "See all" and cards are Tab stops since 2026-12-17 (it went
      // to the rail).
      await _press(tester, LogicalKeyboardKey.tab);
      expect(_on(tester, 'meal-claim-$dovsLunch'), isFalse);
      expect(_on(tester, 'meals-give'), isFalse);
      // Back to Claim, and Enter.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await _press(tester, LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(keyboardOn(tester, 'meal-claim-$dovsLunch'), isTrue);
      await _press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(MealPassScreen), findsOneWidget);
      expect(app(tester).read(mealsTodayProvider)!.myClaims.single.id, dovsLunch);
    });

    onEach(<Screen>[laptop1280], 'Space opens "Give my meal"; the empty line\'s link is a stop too, and Enter opens '
        'a new request', (WidgetTester tester, Screen screen) async {
      await open(tester, screen, Clock(at(9)));
      // Past the rail, the bar, the category chips and row 01's and row 02's stops (2026-12-17: four presses until
      // then).
      await _tabTo(tester, 'meals-give', atLeast: railKeys.length + 4);
      expect(ringShows(tester, 'meals-give'), isTrue);
      // Space opens the way in, "Give, ask or trade" (2026-12-20); its first choice opens "Give my meal".
      await _press(tester, LogicalKeyboardKey.space);
      await tap(tester, 'meal-action-give');
      expect(find.byType(GiveMealSheet), findsOneWidget);
      await tap(tester, 'give-cancel');
      expect(find.byType(GiveMealSheet), findsNothing);
      // On to the line that nobody is giving: its link.
      await _press(tester, LogicalKeyboardKey.tab);
      expect(keyboardOn(tester, 'meals-request'), isTrue);
      expect(ringShows(tester, 'meals-request'), isTrue);
      await _press(tester, LogicalKeyboardKey.enter);
      expect(
        app(tester).read(appRouterProvider).routerDelegate.currentConfiguration.matches.last.matchedLocation,
        RoutePaths.newBounty,
      );
    });

    onEach(<Screen>[laptop1280], 'the meal the student holds: Chat and Pass are both reached',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(12));
      await open(tester, screen, clock);
      await app(tester).read(mealsTodayProvider.notifier).claim(dovsLunch);
      await tester.pumpAndSettle();
      final List<String> stops = <String>[];
      // The rail first (2026-12-17).
      await _press(tester, LogicalKeyboardKey.tab);
      expect(keyboardOn(tester, railKeys.first), isTrue, reason: 'the rail comes first');
      // Up to the row's last stop. (Until 2026-12-17 the rail came straight after it, within eight presses; the
      // category chips before the row are stops now.)
      for (int i = 0; i < 60 && !_on(tester, 'meal-show-pass-$dovsLunch'); i++) {
        await _press(tester, LogicalKeyboardKey.tab);
        for (final String key in <String>['meals-give', 'meal-chat-$dovsLunch', 'meal-show-pass-$dovsLunch']) {
          if (_on(tester, key)) {
            stops.add(key);
            expect(ringShows(tester, key), isTrue, reason: key);
          }
        }
      }
      expect(stops, <String>['meals-give', 'meal-chat-$dovsLunch', 'meal-show-pass-$dovsLunch']);
    });
  });

  group('the empty line', () {
    onEach(<Screen>[phone375, phone393, laptop1280], 'in the practice copy the link says "Post a request", and the '
        'form it opens asks "An item, a service or a meal?" with Meal chosen', (WidgetTester tester, Screen screen) async {
      expect(usesServer, isFalse, reason: 'this file is the practice copy\'s');
      expect(noMealsLink, noMealsLinkInPractice);
      await open(tester, screen, Clock(at(9)));
      expect(wordsIn(keyed('meals-none')).join(), 'Nobody is giving a meal right now. Want one? Ask for a meal.');
      expect(find.textContaining('in Meals'), findsNothing);
      // One line in a laptop's window; on a phone the link goes onto a second line, with a thumb's target.
      if (screen.laptop) expect(tester.getSize(keyed('meals-none')).height, lessThan(30));
      expect(cutIn(keyed('meals-none')), isEmpty);
      await tap(tester, 'meals-request');
      expect(
        app(tester).read(appRouterProvider).routerDelegate.currentConfiguration.matches.last.matchedLocation,
        RoutePaths.newBounty,
      );
      // The practice copy's form has no categories to file a request under; it opens with Meal chosen (2026-12-20).
      expect(find.textContaining('An item, a service or a meal?', findRichText: true), findsOneWidget);
      expect(keyed('meal-mode-ask'), findsOneWidget);
      expect(find.textContaining('What kind of thing?', findRichText: true), findsNothing);
    });
  });
}
