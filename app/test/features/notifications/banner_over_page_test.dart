// No banner on the page it would open (2026-12-21: a notice can arrive a moment BEFORE its page is opened, and its
// banner then sat on the page's header for seconds): a banner already showing goes when its page comes to the front.
// And none shows over the Notifications list itself.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/notifications/data/rating_notifications.dart';

import '../../support/pump_app.dart';
import '../../support/real_font.dart';

void main() {
  setUpAll(loadRealFontOnPhone);

  testOnPhone('a banner showing goes when the page it would open comes to the front', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    containerOf(tester).read(notificationsStoreProvider.notifier).raise(
          recipientId: demoStudentId,
          kind: ratingsKind,
          title: 'Gavriel Mandel rated you',
          body: '5 stars.',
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
          kind: ratingsKind,
          title: 'Eitan Roth rated you',
          body: '4 stars.',
          route: RoutePaths.home,
        );
    await tester.pump();
    expect(containerOf(tester).read(notificationBannerProvider), isNull);
  });
}
