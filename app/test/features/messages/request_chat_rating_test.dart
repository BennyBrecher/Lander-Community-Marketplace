// A buyer met through their own Looking For request rates the seller in that request's chat (2026-12-20). In the
// practice copy Eitan Roth sold the demo student his desk lamp through the demo student's request for a desk lamp
// (features/auth/data/demo_sales.dart): the bell's ask opens that request chat with the rating sheet up, the chat
// shows the buyer's banner. The demo student's chat through Avi Lerner's request, where the demo student is the
// seller, offers nothing.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/demo_sales.dart';
import 'package:lcm/features/auth/presentation/rate_seller_sheet.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';

import '../../support/dashboard_driver.dart' show openAddress;
import '../../support/pump_app.dart';

void main() {
  testOnPhone('the ask opens the request chat with the sheet up', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    final String route = RoutePaths.chatRateSeller(demoRequestBuyChatId, demoRequestBuyListingId);
    final AppNotification ask =
        containerOf(tester).read(notificationsStoreProvider).firstWhere((AppNotification n) => n.route == route);
    expect(ask.title, contains('Eitan Roth'));
    await openAddress(tester, ask.route);
    expect(find.byType(RateSellerSheet), findsOneWidget);
    expect(find.text('Rate Eitan Roth'), findsOneWidget);
  });

  testOnPhone('the request chat shows the buyer\'s banner; the seller\'s side of a request chat shows none', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await openAddress(tester, RoutePaths.chat(demoRequestBuyChatId));
    expect(find.byKey(const Key('chat-seller-rating')), findsOneWidget);
    expect(find.byType(RateSellerSheet), findsNothing);
    await openAddress(tester, RoutePaths.chat(demoShelfRequestChatId));
    expect(find.byKey(const Key('chat-seller-rating')), findsNothing);
  });
}
