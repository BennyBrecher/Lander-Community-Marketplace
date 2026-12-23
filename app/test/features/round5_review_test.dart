// Fix round 5 (2026-12-21), two faults seen only on the iPhone simulators, where the system font is wider than the
// test font and the screens have real insets.
//   F1: on the iPhone SE the trade pass did not scroll, and "Open chat" and "Cancel trade" were below the screen. On
//       a phone the pass's actions are now pinned at its foot, and the ticket scrolls above them when it does not fit.
//   F2: no meal card on Home cuts a line with a time. (The line it was found on, "Becomes free at 12:41 PM" on your
//       own trade, went with the 30-minute switch in round 7; your own trade's two dishes now have both its lines.)
// Both are tested at a text size of 1.15, which makes the test font's lines about as long as the phone's.
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meal_asks.dart';
import 'package:lcm/features/listings/meals/data/meal_menu.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/listings/meals/data/practice_meals.dart';

import '../support/dashboard_driver.dart' show useWindow;
import '../support/pump_app.dart';
import '../support/real_font.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Tuesday 15 December 2026 at [hour]:[minute] on the college's clock.
DateTime _at(int hour, [int minute = 0]) => collegeInstant(2026, 12, 15, hour, minute);

const MealDay _tuesday = MealDay(2026, 12, 15);

/// The text size the tests run at: the test font's lines then run about as long as the iPhone's system font's.
const double _scale = 1.15;

Future<void> _open(WidgetTester tester, {Size? phone, Size? window, required DateTime now, double top = 20}) async {
  await pumpApp(tester, signedIn: true, now: now, clock: () => now);
  containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
  tester.platformDispatcher.textScaleFactorTestValue = _scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  if (window != null) {
    await useWindow(tester, window);
  } else if (phone != null) {
    tester.view.physicalSize = phone * phonePixelRatio;
    tester.view.padding = FakeViewPadding(top: top * phonePixelRatio);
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

/// Takes a practice lunch trade that wants anything, giving the longest dish on the menu: the trade's pass opens.
Future<void> _openTradePass(WidgetTester tester) async {
  final MealTrade trade = _today(tester).trades.firstWhere((MealTrade x) => x.wantDishId == null);
  await _tap(tester, 'meal-trade-${trade.id}');
  await _tap(tester, 'meal-take-trade-have');
  final List<MealDish> lunch = <MealDish>[
    for (final MealDish d in _today(tester).menu)
      if (d.type == MealType.lunch && d.id != trade.haveDishId) d,
  ]..sort((MealDish a, MealDish b) => b.name.length.compareTo(a.name.length));
  await _tap(tester, 'dish-choice-${lunch.first.id}');
  await _tap(tester, 'meal-take-trade-confirm');
}

/// Every text under [where] that shows a clock time ("12:41 PM") and is cut.
List<String> _timesCut(Finder where) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if (RegExp(r'\d:\d\d').hasMatch((e.widget as RichText).text.toPlainText()) &&
            (e.renderObject! as RenderParagraph).didExceedMaxLines)
          (e.widget as RichText).text.toPlainText(),
    ];

/// [trade]'s two dishes, with none of their words cut, somewhere in [where].
void _expectDishesWhole(WidgetTester tester, Finder where, MealTrade trade) {
  final Finder line = find.descendant(
    of: where,
    matching: find.byWidgetPredicate((Widget w) => w is RichText && w.text.toPlainText().contains(' for ')),
  );
  final RenderParagraph drawn = tester.renderObject<RenderParagraph>(line.first);
  expect(drawn.text.toPlainText().replaceAll('\u00A0', ' '), '${trade.haveDishName} for ${trade.wantDishName ?? 'anything else'}');
  expect(drawn.didExceedMaxLines, isFalse);
}

void main() {
  setUpAll(loadRealFontOnPhone);

  // F1.
  for (final Size phone in <Size>[const Size(375, 667), const Size(320, 568)]) {
    final String size = '${phone.width.toInt()} by ${phone.height.toInt()}';
    for (final String kind in <String>['traded', 'claimed']) {
      testOnPhone('F1: a $kind pass at $size keeps its actions on screen, and its ticket scrolls above them', (
        WidgetTester tester,
      ) async {
        await _open(tester, phone: phone, now: kind == 'traded' ? _at(12, 10) : _at(18, 12));
        if (kind == 'traded') {
          await _openTradePass(tester);
        } else {
          await _tap(tester, 'meal-claim-${scriptedMealId(_tuesday, 4)}');
        }
        final List<String> actions = <String>[
          'meal-pass-chat',
          if (kind == 'traded') 'meal-cancel-trade' else 'meal-release',
        ];
        for (final String key in actions) {
          expect(_keyed(key), findsOneWidget, reason: key);
          final Rect r = tester.getRect(_keyed(key));
          expect(r.top, greaterThanOrEqualTo(0), reason: '$key $r');
          expect(r.bottom, lessThanOrEqualTo(phone.height - AppSpace.s16 + 0.5), reason: '$key $r');
          expect(find.byKey(Key(key)).hitTestable(), findsOneWidget, reason: key);
        }
        // The ticket scrolls when it does not fit: a drag on it moves it, and its last line comes into view, above
        // the actions.
        final ScrollableState scroll = tester.state<ScrollableState>(
          find.descendant(of: _keyed('meal-pass-scroll'), matching: find.byType(Scrollable)).first,
        );
        final double room = scroll.position.maxScrollExtent;
        if (room > 0) {
          final double before = scroll.position.pixels;
          await tester.drag(_keyed('meal-pass-ticket'), const Offset(0, -300));
          await tester.pumpAndSettle();
          expect(scroll.position.pixels, greaterThan(before + 20));
        }
        await tester.ensureVisible(_keyed('meal-pass-state'));
        await tester.pumpAndSettle();
        final Rect ticket = tester.getRect(_keyed('meal-pass-ticket'));
        final Rect actionsTop = tester.getRect(_keyed(actions.first));
        final Rect viewport = tester.getRect(_keyed('meal-pass-scroll'));
        scroll.position.jumpTo(scroll.position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(tester.getRect(_keyed('meal-pass-ticket')).bottom, lessThanOrEqualTo(viewport.bottom + 0.5));
        expect(viewport.bottom, lessThanOrEqualTo(actionsTop.top + 0.5), reason: 'ticket $ticket');
        expect(tester.takeException(), isNull);
      });
    }
  }

  // F2.
  for (final Size phone in <Size>[const Size(390, 844), const Size(375, 667)]) {
    testOnPhone('F2: at ${phone.width.toInt()} and text x$_scale your own trade shows both dishes whole on its card and its note', (
      WidgetTester tester,
    ) async {
      await _open(tester, phone: phone, now: _at(11, 30));
      containerOf(tester).read(appRouterProvider).push(RoutePaths.newMealTrade);
      await tester.pumpAndSettle();
      await _tap(tester, 'meal-type-lunch');
      await _tap(tester, 'meal-trade-have');
      final List<MealDish> lunch = <MealDish>[
        for (final MealDish d in _today(tester).menu)
          if (d.type == MealType.lunch) d,
      ]..sort((MealDish a, MealDish b) => b.name.length.compareTo(a.name.length));
      await _tap(tester, 'dish-choice-${lunch.first.id}');
      await _tap(tester, 'meal-trade-want');
      await _tap(tester, 'dish-choice-${lunch[1].id}');
      await _tap(tester, 'meal-submit');
      containerOf(tester).read(appRouterProvider).go(RoutePaths.home);
      await tester.pumpAndSettle();
      final MealTrade mine = _today(tester).myTrades.single;
      _expectDishesWhole(tester, _keyed('meal-stub-${mine.id}'), mine);
      expect(find.descendant(of: _keyed('meals-stubs'), matching: find.textContaining('free at')), findsNothing);
      // Every card of the row: no line with a time is cut.
      expect(_timesCut(_keyed('meals-stubs')), isEmpty);
      // The note on the board: both dishes, "Lunch trade", and no more.
      await _tap(tester, 'tab-bounties');
      await _tap(tester, 'bounty-chip-meals');
      final Finder note = _keyed('bounty-note-meal-trade:${mine.id}');
      _expectDishesWhole(tester, note, mine);
      expect(find.descendant(of: note, matching: find.text('Lunch trade')), findsOneWidget);
      expect(find.descendant(of: note, matching: find.textContaining('…')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  // (Round 8 P1: the menu's two longest dishes, which a laptop's card had cut after two lines.)
  for (final (Size window, double text) in <(Size, double)>[
    for (final Size size in <Size>[const Size(1280, 800), const Size(1100, 720), const Size(1024, 640)])
      for (final double text in <double>[1, _scale]) (size, text),
  ]) {
    testWidgets('F2: in a ${window.width.toInt()} window at text x$text your own trade card shows both dishes whole', (
      WidgetTester tester,
    ) async {
      await _open(tester, window: window, now: _at(11, 30));
      tester.platformDispatcher.textScaleFactorTestValue = text;
      await tester.pumpAndSettle();
      containerOf(tester).read(appRouterProvider).push(RoutePaths.newMealTrade);
      await tester.pumpAndSettle();
      await _tap(tester, 'meal-type-lunch');
      await _tap(tester, 'meal-trade-have');
      final List<MealDish> lunch = <MealDish>[
        for (final MealDish d in _today(tester).menu)
          if (d.type == MealType.lunch) d,
      ]..sort((MealDish a, MealDish b) => b.name.length.compareTo(a.name.length));
      await _tap(tester, 'dish-choice-${lunch.first.id}');
      await _tap(tester, 'meal-trade-want');
      await _tap(tester, 'dish-choice-${lunch[1].id}');
      await _tap(tester, 'meal-submit');
      containerOf(tester).read(appRouterProvider).go(RoutePaths.home);
      await tester.pumpAndSettle();
      final MealTrade mine = _today(tester).myTrades.single;
      _expectDishesWhole(tester, _keyed('meal-stub-${mine.id}'), mine);
      expect(_timesCut(_keyed('meals-stubs')), isEmpty);
      // Whole inside the card, 12 from its foot, and the cards of its line level with it.
      final Rect card = tester.getRect(_keyed('meal-stub-${mine.id}'));
      final Finder words = find.descendant(of: _keyed('meal-stub-${mine.id}'), matching: find.byType(RichText));
      for (final Element e in words.evaluate()) {
        final RenderBox box = e.renderObject! as RenderBox;
        expect(box.localToGlobal(Offset(0, box.size.height)).dy, lessThanOrEqualTo(card.bottom - 8));
      }
      final Finder all = find.byWidgetPredicate((Widget w) => '${w.key}'.contains("'meal-stub-"));
      for (final Element e in all.evaluate()) {
        final RenderBox box = e.renderObject! as RenderBox;
        final double top = box.localToGlobal(Offset.zero).dy;
        if ((top - card.top).abs() < 1) expect(box.size.height, closeTo(card.height, 0.5));
      }
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }

  // F2 on the other students' cards, on phones and a laptop, at 12:10 (free, trade and wanted).
  for (final (Size? phone, Size? window) in <(Size?, Size?)>[
    (const Size(390, 844), null),
    (const Size(375, 667), null),
    (null, const Size(1280, 800)),
    (null, const Size(1100, 720)),
  ]) {
    final String where = phone != null ? '${phone.width.toInt()} phone' : '${window!.width.toInt()} window';
    testWidgets('F2: on a $where at text x$_scale no meal card cuts a line with a time', (WidgetTester tester) async {
      await _open(tester, phone: phone, window: window, now: _at(12, 10));
      expect(_keyed('meals-stubs'), findsOneWidget);
      expect(_timesCut(_keyed('meals-stubs')), isEmpty);
      // On a phone the row scrolls sideways: each card in turn.
      final Finder scrolls = find.descendant(of: _keyed('meals-stubs'), matching: find.byType(Scrollable));
      if (scrolls.evaluate().isNotEmpty) {
        final ScrollableState row = tester.state<ScrollableState>(scrolls.first);
        for (double at = 0; at <= row.position.maxScrollExtent + 1; at += 120) {
          row.position.jumpTo(at.clamp(0, row.position.maxScrollExtent).toDouble());
          await tester.pumpAndSettle();
          expect(_timesCut(_keyed('meals-stubs')), isEmpty, reason: 'scrolled $at');
        }
      }
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(phone != null ? TargetPlatform.iOS : TargetPlatform.macOS));
  }
}
