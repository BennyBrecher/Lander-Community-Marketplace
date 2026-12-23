// Settings → Demo controls → Time of day (2026-12-20): the practice copy's meals happen at scripted times, so the
// practice clock can be set to a day and a time. Each quick choice is chosen from the sheet, and Home's "Meals today"
// row shows what the choice says it shows (app-lane where-to-look.md); the free choice sets a weekday and a time in
// 5-minute steps; "Back to the real time" undoes it; the row shows the clock running on from the moment chosen.
import 'package:flutter/gestures.dart' show kPressTimeout;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/fade_mask.dart';
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meal_asks.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/listings/meals/presentation/meals_today_row.dart';
import 'package:lcm/features/settings/presentation/settings_screen.dart';

import '../../support/dashboard_driver.dart' show useWindow;
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

class _Wall {
  _Wall(this.now);
  DateTime now;
}

Future<void> _tap(WidgetTester tester, String key) async {
  // Settings is a long list built as it scrolls: bring the row into being first.
  if (_keyed(key).evaluate().isEmpty) {
    await tester.scrollUntilVisible(_keyed(key), 300, scrollable: find.byType(Scrollable).first);
  }
  await Scrollable.ensureVisible(tester.element(_keyed(key).last), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key).last);
  await tester.pumpAndSettle();
}

/// Opens Settings, then Time of day, and picks [choice].
Future<void> _choose(WidgetTester tester, String choice) async {
  containerOf(tester).read(appRouterProvider).push(RoutePaths.settings);
  await tester.pumpAndSettle();
  await _tap(tester, 'settings-demo-time');
  await _tap(tester, choice);
  containerOf(tester).read(appRouterProvider).pop();
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

Set<String> _labels(WidgetTester tester) {
  final MealsToday? t = containerOf(tester).read(mealsTodayProvider);
  return t == null ? <String>{} : <String>{for (final MealStubEntry e in mealStubsFor(t)) mealStubLabel(e)};
}

void main() {
  setUpAll(loadRealFontOnPhone);

  // A Wednesday morning in the real world; the practice clock is moved from there.
  final _Wall wall = _Wall(collegeInstant(2026, 12, 16, 8));

  Future<void> open(WidgetTester tester) async {
    wall.now = collegeInstant(2026, 12, 16, 8);
    await pumpApp(tester, signedIn: true, now: wall.now, clock: () => wall.now);
    containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
    await tester.pumpAndSettle();
  }

  DateTime practiceNow(WidgetTester tester) => containerOf(tester).read(demoClockProvider)();

  // The real clock is Wednesday 8:00 AM: every meal choice's time is later than that on Wednesday, so they land on
  // Tuesday, the last day with both meals at or before the real clock (R1, round 4), and name it.
  testOnPhone('each quick choice sets the practice clock and Home shows what it says', (WidgetTester tester) async {
    await open(tester);

    await _choose(tester, 'demo-time-0');
    CollegeWall w = collegeWall(practiceNow(tester));
    expect((w.weekday, w.hour, w.minute), (DateTime.tuesday, 11, 0));
    // Before lunch trades: no trade card yet.
    expect(_labels(tester), isNot(contains('Trade')));

    await _choose(tester, 'demo-time-1');
    w = collegeWall(practiceNow(tester));
    expect((w.weekday, w.hour, w.minute), (DateTime.tuesday, 12, 10));
    expect(_labels(tester), containsAll(<String>['Free', 'Trade', 'Wanted']));
    final int tradesAt1210 = containerOf(tester).read(mealsTodayProvider)!.trades.length;

    await _choose(tester, 'demo-time-2');
    w = collegeWall(practiceNow(tester));
    expect((w.weekday, w.hour, w.minute), (DateTime.tuesday, 12, 55));
    // Gavriel's trade was taken at 12:50.
    expect(containerOf(tester).read(mealsTodayProvider)!.trades.length, lessThan(tradesAt1210));

    await _choose(tester, 'demo-time-3');
    w = collegeWall(practiceNow(tester));
    expect((w.weekday, w.hour, w.minute), (DateTime.tuesday, 17, 35));
    // Naftali's dinner: a free Poppers card.
    expect(
      containerOf(tester).read(mealsTodayProvider)!.offers.where((MealOffer o) => o.dishName == 'Poppers'),
      isNotEmpty,
    );

    await _choose(tester, 'demo-time-4');
    w = collegeWall(practiceNow(tester));
    expect((w.weekday, w.hour, w.minute), (DateTime.tuesday, 18, 15));
    expect(
      containerOf(tester).read(mealsTodayProvider)!.trades.where((MealTrade t) => t.type == MealType.dinner),
      isNotEmpty,
    );

    await _choose(tester, 'demo-time-5');
    w = collegeWall(practiceNow(tester));
    expect(w.weekday, DateTime.saturday);
    expect(_keyed('meals-stubs'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testOnPhone('a day and a time of one\'s own, the clock running on, and back to the real time', (
    WidgetTester tester,
  ) async {
    await open(tester);
    containerOf(tester).read(appRouterProvider).push(RoutePaths.settings);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(_keyed('settings-demo-time'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text(practiceClockWords(practiceNow(tester)), skipOffstage: false), findsOneWidget);
    await _tap(tester, 'settings-demo-time');
    await _tap(tester, 'demo-time-day-5');
    // From 8:00 AM, two steps later and one earlier: 8:05.
    await _tap(tester, 'demo-time-later');
    await _tap(tester, 'demo-time-later');
    await _tap(tester, 'demo-time-earlier');
    expect(find.text('8:05\u00A0AM', skipOffstage: false), findsOneWidget);
    await _tap(tester, 'demo-time-set');
    CollegeWall w = collegeWall(practiceNow(tester));
    expect((w.weekday, w.hour, w.minute), (DateTime.friday, 8, 5));
    expect(find.text(practiceClockWords(practiceNow(tester)), skipOffstage: false), findsOneWidget);
    // It runs on from there.
    wall.now = wall.now.add(const Duration(minutes: 10));
    await tester.pump(const Duration(seconds: 21));
    w = collegeWall(practiceNow(tester));
    expect((w.weekday, w.hour, w.minute), (DateTime.friday, 8, 15));
    expect(find.textContaining('Fri 8:15 AM', skipOffstage: false), findsOneWidget);
    // The 31-day jump still adds to it (the Friday chosen is the one before the real Wednesday, five days back).
    await _tap(tester, 'settings-demo-jump');
    expect(containerOf(tester).read(demoClockOffsetProvider.notifier).jumped, demoJump);
    expect(containerOf(tester).read(demoClockOffsetProvider).inDays, 26);
    await _tap(tester, 'settings-demo-time');
    await _tap(tester, 'demo-time-real');
    expect(containerOf(tester).read(demoClockOffsetProvider), Duration.zero);
    expect(find.text('Wed 8:10 AM', skipOffstage: false), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // S3 (2026-12-21): the app opened late on Sunday evening, when the real clock had already played the whole day.
  // Setting the practice clock back shows exactly what the made-up students had done by then, none of what came
  // later, in both directions.
  testOnPhone('opened at Sunday 11:56 PM, each quick choice in turn, both ways, shows only what came by then', (
    WidgetTester tester,
  ) async {
    wall.now = collegeInstant(2026, 12, 20, 23, 56);
    await pumpApp(tester, signedIn: true, now: wall.now, clock: () => wall.now);
    containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
    await tester.pumpAndSettle();

    void expectAt(int choice) {
      final MealsToday? t = containerOf(tester).read(mealsTodayProvider);
      final List<MealStubEntry> stubs = t == null ? const <MealStubEntry>[] : mealStubsFor(t);
      final Set<MealType> types = <MealType>{for (final MealStubEntry e in stubs) mealStubType(e)};
      final Set<String> labels = <String>{for (final MealStubEntry e in stubs) mealStubLabel(e)};
      switch (choice) {
        case 0: // 11:00, before lunch trades
          expect(types, isNot(contains(MealType.dinner)), reason: '11:00');
          expect(labels, isNot(contains('Trade')), reason: '11:00');
        case 1: // 12:10, lunch: free, trade and wanted
          expect(types, <MealType>{MealType.lunch}, reason: '12:10');
          expect(labels, containsAll(<String>['Free', 'Trade', 'Wanted']), reason: '12:10');
        case 2: // 12:55, after a trade is taken
          expect(types, <MealType>{MealType.lunch}, reason: '12:55');
        case 3: // 5:35 PM, dinner: Naftali's free Poppers
          expect(t!.offers.where((MealOffer o) => o.dishName == 'Poppers'), isNotEmpty, reason: '5:35 PM');
          expect(t.trades.where((MealTrade x) => x.type == MealType.dinner && x.postedAt.isAfter(practiceNow(tester))),
              isEmpty);
        case 4: // 6:15 PM, dinner: a trade
          expect(t!.trades.where((MealTrade x) => x.type == MealType.dinner), isNotEmpty, reason: '6:15 PM');
        case 5: // Saturday
          expect(stubs, isEmpty, reason: 'Saturday');
      }
      // Nothing posted after the moment shown.
      if (t != null) {
        final DateTime shown = practiceNow(tester);
        for (final MealOffer o in t.offers) {
          expect(o.postedAt.isAfter(shown), isFalse, reason: 'meal ${o.id} at choice $choice');
        }
        for (final MealAsk a in t.asks) {
          expect(a.postedAt.isAfter(shown), isFalse, reason: 'ask ${a.id} at choice $choice');
        }
        for (final MealTrade x in t.trades) {
          expect(x.postedAt.isAfter(shown), isFalse, reason: 'trade ${x.id} at choice $choice');
        }
      }
    }

    // In turn both ways, then the reviewer's order (6:15 PM, 12:10 PM, 11:00 AM, Saturday, 12:10 PM).
    for (final int choice in <int>[0, 1, 2, 3, 4, 5, 4, 3, 2, 1, 0, 4, 1, 0, 5, 1]) {
      await _choose(tester, 'demo-time-$choice');
      expectAt(choice);
    }
    expect(tester.takeException(), isNull);
  });

  // T1 (2026-12-21): on a 667-point phone "Back to the real time" is in sight when the sheet opens, and the rest
  // scrolls with its scrollbar showing.
  testOnPhone('at 375 by 667 the sheet opens with "Back to the real time" in sight', (WidgetTester tester) async {
    await open(tester);
    tester.view.physicalSize = const Size(375, 667) * phonePixelRatio;
    await tester.pumpAndSettle();
    containerOf(tester).read(appRouterProvider).push(RoutePaths.settings);
    await tester.pumpAndSettle();
    await _tap(tester, 'settings-demo-time');
    expect(find.byKey(const Key('demo-time-real')).hitTestable(), findsOneWidget);
    expect(find.byType(RawScrollbar), findsWidgets);
    // R1 (round 4): the help, with its new sentence, is at most five lines.
    final RenderParagraph help = tester.renderObject<RenderParagraph>(find.textContaining('A choice goes back'));
    final TextPainter lines =
        TextPainter(text: help.text, textDirection: TextDirection.ltr, textScaler: help.textScaler)
      ..layout(maxWidth: help.size.width);
    expect(lines.computeLineMetrics().length, lessThanOrEqualTo(5));
    lines.dispose();
  });

  // B2 (round 3): the script behaves the same on every day with both meals, so a choice can land on today.
  for (final int day in <int>[20, 21, 22, 23, 24]) {
    testOnPhone('on 2026-12-$day the 12:10 PM day has Free, Trade and Wanted, and 6:15 PM has a dinner trade', (
      WidgetTester tester,
    ) async {
      wall.now = collegeInstant(2026, 12, day, 12, 10);
      await pumpApp(tester, signedIn: true, now: wall.now, clock: () => wall.now);
      containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
      await tester.pumpAndSettle();
      expect(_labels(tester), containsAll(<String>['Free', 'Trade', 'Wanted']));
      wall.now = collegeInstant(2026, 12, day, 18, 15);
      await tester.pump(mealsRefreshEvery);
      await tester.pumpAndSettle();
      expect(
        containerOf(tester).read(mealsTodayProvider)!.trades.where((MealTrade t) => t.type == MealType.dinner),
        isNotEmpty,
      );
    });
  }

  // B3 (round 3): "Set ..." and "Back to the real time" are pinned at the foot and in sight, the choices scroll with a
  // scrollbar, and the seven day chips sit on one line in the laptop's dialog, four and three on a phone.
  for (final (Size size, bool laptop) in <(Size, bool)>[
    (const Size(1280, 800), true),
    (const Size(1100, 720), true),
    (const Size(1024, 640), true),
    (const Size(390, 844), false),
    (const Size(375, 667), false),
  ]) {
    testWidgets('the Time of day ${laptop ? 'dialog' : 'sheet'} at ${size.width.toInt()} by ${size.height.toInt()} '
        'keeps its foot in sight', (WidgetTester tester) async {
      await open(tester);
      if (laptop) {
        await useWindow(tester, size);
      } else {
        tester.view.physicalSize = size * phonePixelRatio;
        await tester.pumpAndSettle();
      }
      containerOf(tester).read(appRouterProvider).push(RoutePaths.settings);
      await tester.pumpAndSettle();
      await _tap(tester, 'settings-demo-time');
      for (final String key in <String>['demo-time-set', 'demo-time-real']) {
        expect(find.byKey(Key(key)).hitTestable(), findsOneWidget, reason: key);
        expect(tester.getRect(find.byKey(Key(key))).bottom, lessThanOrEqualTo(size.height), reason: key);
      }
      expect(find.byType(RawScrollbar), findsWidgets);
      final Map<double, int> perLine = <double, int>{};
      for (int d = 1; d <= 7; d++) {
        final double top = tester.getRect(_keyed('demo-time-day-$d')).top;
        perLine[top] = (perLine[top] ?? 0) + 1;
      }
      expect(perLine.values.toList()..sort(), laptop ? <int>[7] : <int>[3, 4]);
      // R2 (round 4): the scrollbar has a gutter of its own at the right, never on the words; the six quick choices are
      // pressable rows with a hairline between them; a fade at the foot says there is more, and goes at the end.
      final Rect scroll = tester.getRect(_keyed('demo-time-scroll'));
      for (int i = 0; i < practiceTimeChoices.length; i++) {
        expect(tester.getRect(_keyed('demo-time-$i')).right, lessThanOrEqualTo(scroll.right - AppSpace.s12));
      }
      final Finder hairlines = find.descendant(
        of: _keyed('demo-time-scroll'),
        matching: find.byWidgetPredicate((Widget w) => w is ColoredBox && w.color == AppColors.separator),
      );
      expect(hairlines, findsNWidgets(practiceTimeChoices.length - 1));
      final TestGesture press = await tester.startGesture(tester.getCenter(_keyed('demo-time-0')));
      // Inside a scroll view a press shows after the tap timeout, so a scroll is not taken for one.
      await tester.pump(kPressTimeout + const Duration(milliseconds: 20));
      expect(
        find.descendant(
          of: _keyed('demo-time-0'),
          matching: find.byWidgetPredicate((Widget w) => w is Container && w.color == AppColors.surfaceSunken),
        ),
        findsOneWidget,
      );
      await press.cancel();
      await tester.pumpAndSettle();
      final ScrollPosition position = tester.state<ScrollableState>(
        find.descendant(of: _keyed('demo-time-scroll'), matching: find.byType(Scrollable)).first,
      ).position;
      FadeMask fade() => tester.widget<FadeMask>(
            find.ancestor(of: _keyed('demo-time-scroll'), matching: find.byType(FadeMask)).first,
          );
      expect(fade().end, position.extentAfter > 0.5);
      if (position.extentAfter > 0.5) {
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(fade().end, isFalse);
        position.jumpTo(0);
        await tester.pumpAndSettle();
      }
      // The hour steps.
      await tester.ensureVisible(_keyed('demo-time-hour-later'));
      await tester.pumpAndSettle();
      final String before = tester.widget<Text>(_keyed('demo-time-shown')).data!;
      await tester.tap(_keyed('demo-time-hour-later'));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(_keyed('demo-time-shown')).data, isNot(before));
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(laptop ? TargetPlatform.macOS : TargetPlatform.iOS));
  }
}
