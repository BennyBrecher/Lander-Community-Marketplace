// The meal sheets opened from a Bounty Board note ("Give my meal" on an ask that wants any dish, "Trade" on a trade
// that wants anything else) on a phone: the board is navy, and the sheets used to take its colours, so their dark
// words sat on dark navy (found on the real local stack, 2026-12-20). Each sheet's title is checked against the
// panel actually painted behind it (a contrast ratio, the way spec 2.1 counts it), and the panel must end one margin
// under "Cancel", not half a screen below it. At 375 by 667 and at the reference phone.
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meal_asks.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';

import '../../../support/pump_app.dart';
import '../../../support/real_font.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// The relative luminance of [c] (WCAG 2), as spec 2.1 counts contrast.
double _luminance(Color c) {
  double channel(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrast(Color a, Color b) {
  final double la = _luminance(a);
  final double lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

Future<void> _tap(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key).last), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key).last);
  await tester.pumpAndSettle();
}

/// The colour the title [titleKey] is painted in, the panel painted behind it, and how far the panel's bottom edge
/// is under the bottom of [cancelKey].
({Color words, Color panel, double under}) _read(WidgetTester tester, String titleKey, String cancelKey) {
  final Element title = tester.element(_keyed(titleKey));
  final RichText text = tester.widget<RichText>(find.descendant(of: _keyed(titleKey), matching: find.byType(RichText)));
  final Color words = text.text.style!.color!;
  // The nearest box with a painted colour around the title: the sheet's panel.
  Color? panel;
  Rect? panelRect;
  title.visitAncestorElements((Element e) {
    final Widget w = e.widget;
    if (w is DecoratedBox && w.decoration is ShapeDecoration && (w.decoration as ShapeDecoration).color != null) {
      panel = (w.decoration as ShapeDecoration).color;
      final RenderBox box = e.renderObject! as RenderBox;
      panelRect = box.localToGlobal(Offset.zero) & box.size;
      return false;
    }
    return true;
  });
  expect(panel, isNotNull, reason: 'the sheet paints a panel behind its words');
  final double cancelBottom = tester.getRect(_keyed(cancelKey).last).bottom;
  return (
    words: words,
    panel: Color.alphaBlend(panel!, const Color(0xFF000000)),
    under: panelRect!.bottom - cancelBottom,
  );
}

void main() {
  setUpAll(loadRealFontOnPhone);

  for (final Size size in <Size>[const Size(375, 667), phoneSize]) {
    testOnPhone('over the Bounty Board the ask and trade sheets are the light sheet, readable, and end under '
        '"Cancel" (${size.width.toInt()} by ${size.height.toInt()})', (WidgetTester tester) async {
      // Tuesday 15 December 2026, 12:10 PM: the practice copy's asks and trades are up.
      final DateTime now = collegeInstant(2026, 12, 15, 12, 10);
      await pumpApp(tester, signedIn: true, now: now, clock: () => now);
      containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
      tester.view.physicalSize = size * phonePixelRatio;
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      final MealsToday today = containerOf(tester).read(mealsTodayProvider)!;
      final MealAsk ask = today.asks.firstWhere((MealAsk a) => a.dishId == null);
      final MealTrade trade = today.trades.firstWhere((MealTrade t) => t.wantDishId == null);

      await _tap(tester, 'tab-bounties');
      await _tap(tester, 'bounty-chip-meals');

      // "Give my meal" on an ask for any dish: the dish question.
      await _tap(tester, 'bounty-note-meal-ask:${ask.id}');
      final ({Color words, Color panel, double under}) give =
          _read(tester, 'meal-give-to-ask-title', 'meal-give-to-ask-cancel');
      expect(_contrast(give.words, give.panel), greaterThanOrEqualTo(4.5),
          reason: 'the title ${give.words} on the panel ${give.panel}');
      expect(give.under, inInclusiveRange(20, 32), reason: 'the panel ends one margin under "Cancel"');
      await _tap(tester, 'meal-give-to-ask-cancel');
      expect(_keyed('meal-give-to-ask-title'), findsNothing);

      // "Trade" on a trade that wants anything else: what the taker has.
      await _tap(tester, 'bounty-note-meal-trade:${trade.id}');
      final ({Color words, Color panel, double under}) take =
          _read(tester, 'meal-take-trade-title', 'meal-take-trade-cancel');
      expect(_contrast(take.words, take.panel), greaterThanOrEqualTo(4.5),
          reason: 'the title ${take.words} on the panel ${take.panel}');
      // Room is kept for the longest sentence the sheet can say once a dish is picked ("You give your ... lunch and
      // get their ..."), so the sheet does not grow under the student's finger: at most one line more than now.
      expect(take.under, inInclusiveRange(20, 52), reason: 'the panel ends about one margin under "Cancel"');

      // Its dish list is the light sheet too.
      await _tap(tester, 'meal-take-trade-have');
      final Element list = tester.element(find.byKey(const Key('dish-list'), skipOffstage: false).last);
      Color? listPanel;
      list.visitAncestorElements((Element e) {
        final Widget w = e.widget;
        if (w is DecoratedBox && w.decoration is ShapeDecoration && (w.decoration as ShapeDecoration).color != null) {
          listPanel = (w.decoration as ShapeDecoration).color;
          return false;
        }
        return true;
      });
      expect(_luminance(listPanel!), greaterThan(0.8), reason: 'the dish list sits on the white sheet');
      expect(tester.takeException(), isNull);
    });
  }
}
