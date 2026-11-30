// A full page reload in a browser starts the app again at the address in the bar. A student who was signed in
// must come back to the page they were on, not to Home (found in the browser runs of 2026-11-30).
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/messages/data/server_chat.dart';

import '../test/support/pump_app.dart';
import 'fakes.dart';

void main() {
  testOnPhone('reloading on Chats, already signed in, comes back to Chats', (WidgetTester tester) async {
    // The address the browser hands the app when it starts: where the student was.
    tester.platformDispatcher.defaultRouteNameTestValue = RoutePaths.chats;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await pumpApp(
      tester,
      overrides: [
        signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
        profileServiceProvider.overrideWithValue(FakeProfiles()),
        listingsApiProvider.overrideWithValue(FakeListings()),
        chatApiProvider.overrideWithValue(FakeChat()),
      ],
    );
    await tester.pumpAndSettle();
    final String at =
        containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.uri.toString();
    expect(at, RoutePaths.chats);
  });
}
