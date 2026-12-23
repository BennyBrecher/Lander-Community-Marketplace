// No banner on the page it would open (2026-12-21: the "your trade is set" banner sat on the pass's header for
// seconds, because the notice arrives a moment BEFORE the pass is opened). In the real order of events: the student
// confirms a trade, the pass opens, and no banner is up. And a banner already showing goes when its page comes to
// the front.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/listings/meals/data/meal_asks.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/notifications/data/meal_notifications.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';

import '../../support/pump_app.dart';
import '../../support/real_font.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

Future<void> _tap(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key).last), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRealFontOnPhone);

  testOnPhone('a trade confirmed from Home opens its pass with no banner over it', (WidgetTester tester) async {
    final DateTime now = collegeInstant(2026, 12, 15, 12, 10);
    await pumpApp(tester, signedIn: true, now: now, clock: () => now);
    containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    // A trade that wants one dish: the plain confirm, then the pass.
    final MealTrade trade =
        containerOf(tester).read(mealsTodayProvider)!.trades.firstWhere((MealTrade t) => t.wantDishId != null);
    await _tap(tester, 'meal-trade-${trade.id}');
    await _tap(tester, 'meal-take-trade-confirm');
    await tester.pump(const Duration(milliseconds: 100));
    expect(_keyed('meal-pass-ticket'), findsOneWidget);
    expect(containerOf(tester).read(notificationBannerProvider), isNull);
    // The notice is still in the bell.
    expect(
      containerOf(tester).read(myNotificationsProvider).where((n) => n.title.contains('trade with')),
      isNotEmpty,
    );
    expect(tester.takeException(), isNull);
  });

  testOnPhone('a banner showing goes when the page it would open comes to the front', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    containerOf(tester).read(notificationsStoreProvider.notifier).raise(
          recipientId: demoStudentId,
          kind: mealsKind,
          title: 'Your lunch trade with Gavriel Mandel is set',
          body: 'Pick up Baked Ziti.',
          route: RoutePaths.settings,
        );
    await tester.pump();
    expect(containerOf(tester).read(notificationBannerProvider), isNotNull);
    containerOf(tester).read(appRouterProvider).push(RoutePaths.settings);
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(notificationBannerProvider), isNull);
  });

  // C13 (round 3): no banner while the Notifications list itself is in front.
  testOnPhone('no banner over the Notifications list', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    containerOf(tester).read(appRouterProvider).push(RoutePaths.notifications);
    await tester.pumpAndSettle();
    containerOf(tester).read(notificationsStoreProvider.notifier).raise(
          recipientId: demoStudentId,
          kind: mealsKind,
          title: 'Eitan Roth is giving a lunch',
          body: 'Lunch, Tue 15 Dec',
          route: RoutePaths.home,
        );
    await tester.pump();
    expect(containerOf(tester).read(notificationBannerProvider), isNull);
  });
}
