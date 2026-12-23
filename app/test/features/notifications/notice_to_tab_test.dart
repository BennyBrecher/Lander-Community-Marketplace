// A notice whose page is one of the tabs (Home: a meal released, taken back, a trade canceled) is GONE to, never
// pushed (2026-12-21: on the iPhone simulator a tap on such a notice left a second copy of the tabs over the
// Notifications page, and from then on Back, the tab bar and swipes did nothing until the app was killed). The whole
// app with its real router: open the bell, tap the notice, then the app still answers.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/meal_notifications.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';

import '../../support/pump_app.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// The page stack, bottom first, as addresses.
List<String> _stack(WidgetTester tester) => <String>[
      for (final RouteMatchBase m in containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration
          .matches)
        m.matchedLocation,
    ];

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  for (final String route in <String>[RoutePaths.home, RoutePaths.bounties, RoutePaths.chats]) {
    testOnPhone('a notice that opens $route goes to that tab, and the app still answers', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      final AppNotification note = containerOf(tester).read(notificationsStoreProvider.notifier).raise(
            recipientId: demoStudentId,
            kind: mealsKind,
            title: 'Your lunch trade with Gavriel Mandel is set',
            body: tradeWasCanceledBody,
            route: route,
            banner: false,
          );
      await tester.pumpAndSettle();
      // The bell, then the notice.
      await _tap(tester, find.byKey(const Key('shell-notifications')).hitTestable());
      expect(_stack(tester).last, RoutePaths.notifications);
      await _tap(tester, _keyed('notification-${note.id}'));
      // The tab is in front and nothing is left over it: one copy of the tabs, no Notifications page above.
      expect(_stack(tester).last, route);
      expect(_stack(tester).where((String p) => p == RoutePaths.notifications), isEmpty);
      // Another tab answers.
      await _tap(tester, find.byKey(const Key('tab-bookmarks')).hitTestable());
      expect(_stack(tester).last, RoutePaths.bookmarks);
      // The bell opens Notifications again, and Back leaves it.
      await _tap(tester, find.byKey(const Key('shell-notifications')).hitTestable());
      expect(_stack(tester).last, RoutePaths.notifications);
      await _tap(tester, find.byKey(const Key('page-back')).hitTestable());
      expect(_stack(tester).last, RoutePaths.bookmarks);
      expect(tester.takeException(), isNull);
    });
  }
}
