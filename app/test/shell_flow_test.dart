// Walks the shell the way a student would, with motion ON and in each glass mode: change tabs, open Account,
// come back, open Settings. It guards the page wiring; what glass LOOKS like is checked in the simulator.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/glass/lcm_glass.dart';

import 'support/pump_app.dart';

void main() {
  for (final GlassMode mode in GlassMode.values) {
    testOnPhone('tabs, then pages over the tabs, in ${mode.label} glass', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true, mode: mode, stillness: false);
      // The glass tab bar has no keys of its own, so tap where each fifth of the pill is. The pill is measured
      // afresh each time: on Home it is narrower, to make room for the Post button beside it.
      Offset fifth(int index) {
        final Rect bar = tester.getRect(find.byType(LcmGlassTabBar));
        return Offset(bar.left + 20 + (bar.width - 40) * (2 * index + 1) / 10, bar.center.dy);
      }

      await tester.tapAt(fifth(0));
      await pumpFor(tester, const Duration(seconds: 1));
      expect(titlePill('Service Hub'), findsOneWidget);

      await tester.tapAt(fifth(4));
      await pumpFor(tester, const Duration(seconds: 1));
      expect(titlePill('Bookmarks'), findsOneWidget);

      await tester.tap(find.byKey(const Key('shell-account')));
      await pumpFor(tester, const Duration(seconds: 2));
      expect(titlePill('Account'), findsOneWidget);

      await tester.tap(find.byKey(const Key('page-back')));
      await pumpFor(tester, const Duration(seconds: 2));
      expect(titlePill('Bookmarks'), findsOneWidget);

      await tester.tap(find.byKey(const Key('shell-settings')));
      await pumpFor(tester, const Duration(seconds: 2));
      expect(titlePill('Settings'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testOnPhone('a page pushed over the shell does not make the shell slide aside', (WidgetTester tester) async {
    // The shell's page says "leave me alone" (canTransitionTo is false). If it ever slid aside, Flutter would
    // re-wrap and rebuild the whole shell, which is what crashed the glass package in the simulator.
    await pumpApp(tester, signedIn: true, stillness: false);
    final Offset before = tester.getTopLeft(find.byType(LcmGlassTabBar));
    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150)); // half-way through the slide
    expect(tester.getTopLeft(find.byType(LcmGlassTabBar)), before);
    await pumpFor(tester, const Duration(seconds: 1));
  });
}
