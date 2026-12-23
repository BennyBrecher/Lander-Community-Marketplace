// Fix round 4 (2026-12-21), the polish items: R6 a toast on a meal's
// pass stays above its pinned buttons; R7 the dashboards' logo name opens to the right of the icon-only rail and is
// spoken "LCM, go to ..."; R8 Settings with the rail hidden starts Back on the content's left edge; R9 the practice
// script's two lunch trades never give the same dish; R12 the iPhone SE pass leaves 16 points under its last action; R14 spoken rows
// add no "." after a part that already ends a sentence.
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/util/words.dart';
import 'package:lcm/core/widgets/student_desk.dart' show DeskGroup;
import 'package:lcm/core/widgets/toast.dart';
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meal_asks.dart';
import 'package:lcm/features/listings/meals/data/meal_menu.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/listings/meals/data/practice_meals.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Tuesday 15 December 2026 at [hour]:[minute] on the college's clock.
DateTime _at(int hour, [int minute = 0]) => collegeInstant(2026, 12, 15, hour, minute);

Future<void> _open(WidgetTester tester, {Size? phone, Size? window, DateTime? now, double bottom = 0}) async {
  final DateTime when = now ?? _at(12, 10);
  await pumpApp(tester, signedIn: true, now: when, clock: () => when);
  containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
  if (window != null) {
    await useWindow(tester, window);
  } else if (phone != null) {
    tester.view.physicalSize = phone * phonePixelRatio;
    tester.view.padding = FakeViewPadding(top: 20 * phonePixelRatio, bottom: bottom * phonePixelRatio);
    tester.view.viewPadding = tester.view.padding;
  }
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  // Home's meal cards are a row that scrolls sideways, built as it scrolls.
  if (_keyed(key).evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      _keyed(key),
      200,
      scrollable: find.descendant(of: _keyed('meals-stubs'), matching: find.byType(Scrollable)).first,
    );
  }
  await Scrollable.ensureVisible(tester.element(_keyed(key).last), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key).last);
  await tester.pumpAndSettle();
}

MealsToday _today(WidgetTester tester) => containerOf(tester).read(mealsTodayProvider)!;

/// Takes a practice lunch trade (one that wants anything), which opens the trade's pass.
Future<void> _openTradePass(WidgetTester tester) async {
  final MealTrade trade = _today(tester).trades.firstWhere((MealTrade x) => x.wantDishId == null);
  await _tap(tester, 'meal-trade-${trade.id}');
  await _tap(tester, 'meal-take-trade-have');
  final String give =
      _today(tester).menu.firstWhere((MealDish d) => d.type == MealType.lunch && d.id != trade.haveDishId).id;
  await _tap(tester, 'dish-choice-$give');
  await _tap(tester, 'meal-take-trade-confirm');
}

void main() {
  setUpAll(loadRealFontOnPhone);

  // R6.
  for (final (Size? phone, Size? window, String button) in <(Size?, Size?, String)>[
    (phoneSize, null, 'meal-pass-chat'),
    (null, const Size(1280, 800), 'meal-cancel-trade'),
  ]) {
    final String where = phone != null ? '390 phone' : '1280 window';
    testWidgets('R6: on a $where a toast over the pass stays above its buttons', (WidgetTester tester) async {
      await _open(tester, phone: phone, window: window);
      await _openTradePass(tester);
      expect(_keyed(button), findsOneWidget);
      showLcmToast(tester.element(_keyed('meal-pass-ticket')), message: 'A toast over the pass');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final Rect toast = tester.getRect(find.text('A toast over the pass'));
      for (final String key in <String>['meal-pass-chat', 'meal-cancel-trade']) {
        if (_keyed(key).evaluate().isEmpty) continue;
        expect(toast.bottom, lessThanOrEqualTo(tester.getRect(_keyed(key)).top), reason: key);
      }
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }, variant: TargetPlatformVariant.only(phone != null ? TargetPlatform.iOS : TargetPlatform.macOS));
  }

  // R12.
  testOnPhone('R12: on an iPhone SE the pass leaves at least 16 points under its last action', (
    WidgetTester tester,
  ) async {
    await _open(tester, phone: const Size(375, 667));
    await _openTradePass(tester);
    final ScrollableState scroll = tester.state<ScrollableState>(
      find.descendant(of: _keyed('meal-pass-page'), matching: find.byType(Scrollable)).first,
    );
    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    final Rect last = tester.getRect(_keyed('meal-cancel-trade'));
    expect(last.bottom, lessThanOrEqualTo(667 - AppSpace.s16 + 0.5));
  });

  // R7.
  testWidgets('R7: at 1100 the developer dashboard names its logo to the right of the rail', (
    WidgetTester tester,
  ) async {
    await openDeveloperDesktop(tester, size: const Size(1100, 800));
    final Rect rail = tester.getRect(find.byKey(const Key('dash-rail')));
    final Rect logo = tester.getRect(find.byKey(const Key('dash-rail-home')));
    final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(logo.center);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    final Iterable<Rect> tips = find.text('Home').evaluate().map((Element e) => tester.getRect(find.byWidget(e.widget)));
    expect(
      tips.where((Rect r) => r.left >= rail.right && (r.center.dy - logo.center.dy).abs() < AppSpace.s24),
      isNotEmpty,
      reason: 'rail $rail, logo $logo, "Home" at $tips',
    );
    await mouse.moveTo(const Offset(600, 400));
    await tester.pumpAndSettle();
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  // R8.
  testWidgets('R8: Settings at 1280 with the rail hidden starts Back and the title on the content\'s left edge', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await useWindow(tester, const Size(1280, 900));
    await tester.tap(find.byKey(const Key('student-rail-grip')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-rail')), findsNothing);
    await openAddress(tester, RoutePaths.settings);
    final Rect back = tester.getRect(find.byKey(const Key('page-back')).last);
    Rect boxOf(String label) {
      final Finder group = find.ancestor(of: find.text(label.toUpperCase()), matching: find.byType(DeskGroup));
      return tester.getRect(find.descendant(of: group.first, matching: find.byType(ClipRSuperellipse)).first);
    }
    final Rect card = boxOf('Appearance');
    final Rect last = boxOf('About LCM');
    expect(back.left, moreOrLessEquals(card.left, epsilon: 1), reason: 'Back $back, first card $card');
    // The content sits in the window's middle.
    expect(card.left, moreOrLessEquals(1280 - last.right, epsilon: 2), reason: 'first card $card, last $last');
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  // R9.
  for (final int day in <int>[20, 21, 22, 23, 24]) {
    testOnPhone('R9: on 2026-12-$day the two scripted lunch trades give different dishes', (
      WidgetTester tester,
    ) async {
      await _open(tester, now: collegeInstant(2026, 12, day, 19));
      final MealDay meals = MealDay(2026, 12, day);
      final List<PracticeTrade> all = containerOf(tester).read(practiceTradesProvider);
      for (final MealType type in MealType.values) {
        final List<String> gives = <String>[
          for (int i = 0; i < practiceTradeScript.length; i++)
            if (practiceTradeScript[i].type == type)
              ?all.where((PracticeTrade t) => t.id == scriptedTradeId(meals, i + 1)).firstOrNull?.haveDishName,
        ];
        expect(gives.length, type == MealType.lunch ? 2 : 1, reason: '$type on $day');
        expect(gives.toSet().length, gives.length, reason: '$type on $day: $gives');
      }
    });
  }

  // R14.
  test('R14: a spoken row adds no "." after a part that ends a sentence', () {
    expect(spokenJoin(<String>['Dana', 'about the desk lamp', 'Is it still free?', '2 unread']),
        'Dana. about the desk lamp. Is it still free? 2 unread');
    expect(spokenJoin(<String>['New', 'Trade taken.', 'Open your pass.', 'just now'], closed: true),
        'New. Trade taken. Open your pass. just now.');
    expect(spokenJoin(<String>['You wrote: See you there!', '', '5m ago'], closed: true),
        'You wrote: See you there! 5m ago.');
    expect(spokenJoin(<String>['He said "yes."', 'ok'], closed: true), 'He said "yes." ok.');
  });
}
