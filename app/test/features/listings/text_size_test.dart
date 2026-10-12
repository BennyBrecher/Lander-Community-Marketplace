// The accessibility floor for text size (spec 7): everything follows the phone's text-size setting up to 200 %,
// and nothing is cut or overflows. These tests build the busiest screens at 200 % and fail on any layout error.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/listings/presentation/home_screen.dart';

import '../../support/pump_app.dart';

void main() {
  Future<void> pumpAtTwoHundredPercent(WidgetTester tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, savedEmail: testEmail);
  }

  testOnPhone('Home at 200 % text: every row grows with its words and nothing overflows', (
    WidgetTester tester,
  ) async {
    await pumpAtTwoHundredPercent(tester);
    expect(tester.takeException(), isNull);
    // Scroll through every row; a card that overflowed its row would throw.
    final Finder scroll = find.descendant(of: find.byType(HomeScreen), matching: find.byType(Scrollable)).first;
    for (int i = 0; i < 12; i++) {
      await tester.drag(scroll, const Offset(0, -500), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testOnPhone('a listing\'s page and the post form at 200 % text do not overflow', (WidgetTester tester) async {
    await pumpAtTwoHundredPercent(tester);
    final GoRouter router = GoRouter.of(tester.element(find.byType(HomeScreen)));
    for (final String id in <String>['e1', 't1', 'h4', 'o4']) {
      router.push(RoutePaths.listing(id));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: id);
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -900), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$id scrolled');
      router.pop();
      await tester.pumpAndSettle();
    }
    router.push(RoutePaths.postListing);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (int i = 0; i < 6; i++) {
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -700), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
