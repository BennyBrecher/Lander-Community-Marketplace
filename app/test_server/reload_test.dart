// A full page reload in a browser starts the app again at the address in the bar. A student who was signed in
// must come back to the page they were on, not to Home (found in the browser runs of 2026-11-30).
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';

import '../test/support/pump_app.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

void main() {
  wantedPageTests();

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
        mealsApiProvider.overrideWithValue(NoMeals()),
        notificationsApiProvider.overrideWithValue(NoNotifications()),
      ],
    );
    await tester.pumpAndSettle();
    final String at =
        containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.uri.toString();
    expect(at, RoutePaths.chats);
  });

  // Since 2026-12-15 the address bar shows a page opened OVER a tab too (app_router.dart), so a reload can start on
  // one: the sign-in check must hand back that page, alone, and not the tab it was opened from.
  testOnPhone('reloading on Settings, a page opened over the tabs, comes back to Settings', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = RoutePaths.settings;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await pumpApp(
      tester,
      overrides: [
        signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
        profileServiceProvider.overrideWithValue(FakeProfiles()),
        listingsApiProvider.overrideWithValue(FakeListings()),
        chatApiProvider.overrideWithValue(FakeChat()),
        mealsApiProvider.overrideWithValue(NoMeals()),
        notificationsApiProvider.overrideWithValue(NoNotifications()),
      ],
    );
    await tester.pumpAndSettle();
    final GoRouter router = containerOf(tester).read(appRouterProvider);
    expect(router.routerDelegate.currentConfiguration.uri.toString(), RoutePaths.settings);
    expect(
      router.routeInformationParser.restoreRouteInformation(router.routerDelegate.currentConfiguration)!.uri.path,
      RoutePaths.settings,
    );
  });
}

// A link opened while signed out (found in the browser runs of 2026-12-17): the app sends the student to sign in,
// Keycloak sends the browser back to /redirect.html, the page reloads, and the app starts afresh. The page asked for
// must survive that reload, in the browser's storage, and be opened once the student is in.
void wantedPageTests() {
  List<Override> serverFakes({SignedIn? remembered, FakeProfiles? profiles}) => <Override>[
        signInGatewayProvider.overrideWithValue(FakeGateway(remembered: remembered)),
        profileServiceProvider.overrideWithValue(profiles ?? FakeProfiles()),
        listingsApiProvider.overrideWithValue(FakeListings()),
        chatApiProvider.overrideWithValue(FakeChat()),
        mealsApiProvider.overrideWithValue(NoMeals()),
        notificationsApiProvider.overrideWithValue(NoNotifications()),
      ];

  String addressOf(WidgetTester tester) =>
      containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.uri.toString();

  String freshNote(String address) => '${DateTime.now().millisecondsSinceEpoch}|$address';

  testOnPhone('signed out on Chats: the sign-in screen, and Chats is kept in the browser for after the reload', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = RoutePaths.chats;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await pumpApp(tester, overrides: serverFakes());
    await tester.pumpAndSettle();
    expect(addressOf(tester), RoutePaths.login);
    final String? note = containerOf(tester).read(sharedPreferencesProvider).getString(wantedPageKey);
    expect(note, isNotNull);
    expect(note!.split('|').last, RoutePaths.chats);
  });

  // Round 9 F4: an address LCM has no page for showed the router's own error page.
  testOnPhone('an address with no page, signed in: "Page not found", and its button goes Home', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/bounty';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await pumpApp(tester, overrides: serverFakes(remembered: sara));
    await tester.pumpAndSettle();
    expect(find.text('LCM has no page at this address.'), findsOneWidget);
    expect(find.textContaining('GoException'), findsNothing);
    await tester.tap(find.byKey(const Key('not-found-home')));
    await tester.pumpAndSettle();
    expect(addressOf(tester), RoutePaths.home);
  });

  testOnPhone('an address with no page, signed out: the sign-in screen first, as for any page', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/bounty';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await pumpApp(tester, overrides: serverFakes());
    await tester.pumpAndSettle();
    expect(addressOf(tester), RoutePaths.login);
    expect(find.textContaining('GoException'), findsNothing);
  });

  testOnPhone('back from Keycloak on the sign-in screen: the kept page opens, and the note is used up', (
    WidgetTester tester,
  ) async {
    // The reload: the app starts on the sign-in screen (where Keycloak sends the browser back to), signed in.
    tester.platformDispatcher.defaultRouteNameTestValue = RoutePaths.login;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await pumpApp(
      tester,
      stored: <String, Object>{wantedPageKey: freshNote(RoutePaths.chats)},
      overrides: serverFakes(remembered: sara),
    );
    await tester.pumpAndSettle();
    expect(addressOf(tester), RoutePaths.chats);
    expect(containerOf(tester).read(sharedPreferencesProvider).getString(wantedPageKey), isNull);
  });

  testOnPhone('a brand-new account does the wizard first, then lands on the kept page', (WidgetTester tester) async {
    tester.platformDispatcher.defaultRouteNameTestValue = RoutePaths.login;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await pumpApp(
      tester,
      stored: <String, Object>{wantedPageKey: freshNote(RoutePaths.chats)},
      overrides: serverFakes(remembered: sara, profiles: FakeProfiles(onboarded: false)),
    );
    await tester.pumpAndSettle();
    expect(addressOf(tester), startsWith(RoutePaths.onboardingPrefix));
    expect(
      containerOf(tester).read(sharedPreferencesProvider).getString(wantedPageKey),
      isNotNull,
      reason: 'kept through the wizard',
    );
    await containerOf(tester).read(serverSessionProvider.notifier).finishOnboarding(major: 'Biology');
    await tester.pumpAndSettle();
    expect(addressOf(tester), RoutePaths.chats);
    expect(containerOf(tester).read(sharedPreferencesProvider).getString(wantedPageKey), isNull);
  });

  testOnPhone('a kept address outside the app, or one too old, is never followed: Home instead', (
    WidgetTester tester,
  ) async {
    for (final String note in <String>[
      freshNote('//elsewhere.example/steal'),
      freshNote('https://elsewhere.example/'),
      '${DateTime.now().subtract(wantedPageLife * 2).millisecondsSinceEpoch}|${RoutePaths.chats}',
    ]) {
      tester.platformDispatcher.defaultRouteNameTestValue = RoutePaths.login;
      await pumpApp(tester, stored: <String, Object>{wantedPageKey: note}, overrides: serverFakes(remembered: sara));
      await tester.pumpAndSettle();
      expect(addressOf(tester), RoutePaths.home, reason: note);
      expect(containerOf(tester).read(sharedPreferencesProvider).getString(wantedPageKey), isNull, reason: note);
      await tester.pumpWidget(const SizedBox());
    }
    tester.platformDispatcher.clearDefaultRouteNameTestValue();
  });

  test('only a page of this app counts as one', () {
    expect(isAddressInsideApp('/bookmarks'), isTrue);
    expect(isAddressInsideApp('/service/1?rate=1'), isTrue);
    expect(isAddressInsideApp('//elsewhere.example'), isFalse);
    expect(isAddressInsideApp('https://elsewhere.example/'), isFalse);
    expect(isAddressInsideApp('bookmarks'), isFalse);
    expect(isAddressInsideApp(r'/\elsewhere.example'), isFalse);
  });
}
