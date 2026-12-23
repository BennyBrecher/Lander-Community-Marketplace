// An address LCM has no page for (round 9 F4, 2026-12-22): it showed the router's own "Page Not Found / GoException".
// The server build's half is in test_server/reload_test.dart.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/router/student_frame.dart';
import 'package:lcm/core/widgets/main_button.dart';

import '../support/dashboard_driver.dart' show testOnDesktop, useWindow;
import '../support/pump_app.dart';
import '../support/real_font.dart';

const List<String> _unknown = <String>['/bounty', '/listing', '/nothing/here?x=1'];

String _tab(WidgetTester tester) => tester.widgetList<Title>(find.byType(Title)).last.title;

Future<void> _goTo(WidgetTester tester, String address) async {
  containerOf(tester).read(appRouterProvider).go(address);
  await tester.pumpAndSettle();
}

void _expectPage(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  expect(find.byKey(const Key('not-found')), findsOneWidget);
  expect(titlePill('Page not found'), findsOneWidget);
  expect(find.text('LCM has no page at this address.'), findsOneWidget);
  expect(find.textContaining('GoException'), findsNothing);
  expect(find.byType(MainButton).hitTestable(), findsOneWidget);
  expect(find.byKey(const Key('page-back')), findsNothing);
  expect(_tab(tester), 'Page not found · LCM');
}

void main() {
  setUpAll(loadRealFont);

  testOnPhone('on a phone: the page, and its button goes Home', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    for (final String address in _unknown) {
      await _goTo(tester, address);
      _expectPage(tester);
      await tester.tap(find.byKey(const Key('not-found-home')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('not-found')), findsNothing);
      expect(titlePill('Home'), findsOneWidget);
      expect(_tab(tester), 'Home · LCM');
    }
  });

  testOnDesktop('on a laptop: beside the rail, which marks nothing and leads away', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await useWindow(tester, const Size(1280, 800));
    for (final (String line, String title) in <(String, String)>[
      ('shell-settings', 'Settings'),
      ('shell-account', 'Account'),
      ('tab-chats', 'Chat Archives'),
    ]) {
      await _goTo(tester, '/bounty');
      _expectPage(tester);
      expect(tester.widget<StudentRail>(find.byKey(const Key('student-rail'))).selected, isNull);
      await tester.tap(find.byKey(Key(line)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(titlePill(title), findsOneWidget, reason: line);
      expect(find.byKey(const Key('not-found')), findsNothing);
    }
    await _goTo(tester, '/bounty');
    await tester.tap(find.byKey(const Key('not-found-home')));
    await tester.pumpAndSettle();
    expect(titlePill('Home'), findsOneWidget);
  });

  testOnPhone('pushed over a page (a link inside the app): the same page and tab title', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    containerOf(tester).read(appRouterProvider).push('/nothing');
    await tester.pumpAndSettle();
    _expectPage(tester);
    await tester.tap(find.byKey(const Key('not-found-home')));
    await tester.pumpAndSettle();
    expect(titlePill('Home'), findsOneWidget);
  });

  testOnPhone('signed out: the sign-in screen first, as for any page', (WidgetTester tester) async {
    await pumpApp(tester);
    await _goTo(tester, '/bounty');
    expect(find.byKey(const Key('not-found')), findsNothing);
    expect(
      containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.uri.toString(),
      RoutePaths.login,
    );
  });
}
