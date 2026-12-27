// A page that is the only one open can still be left.
//
// In a browser a refreshed tab, or a link opened directly, shows one page with nothing underneath. Back, Close
// and Cancel then did nothing at all, and a form that closed itself after saving left a blank screen. Each now
// goes to Home (or the page's own tab) instead. With a page underneath, they go back to it as before.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/listings/presentation/home_screen.dart';

import '../support/pump_app.dart';

/// Shows [location] as the only page, the way a refreshed browser tab does.
Future<void> _openAlone(WidgetTester tester, String location) async {
  containerOf(tester).read(appRouterProvider).go(location);
  await tester.pumpAndSettle();
}

String _where(WidgetTester tester) =>
    containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.uri.toString();

Future<void> _tapKey(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(find.byKey(Key(key))), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String key, String text) async {
  await Scrollable.ensureVisible(tester.element(find.byKey(Key(key))), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.enterText(find.descendant(of: find.byKey(Key(key)), matching: find.byType(EditableText)), text);
  await tester.pumpAndSettle();
}

void main() {
  // Each form's Cancel, with the form as the only page.
  for (final (String name, String location, String cancelKey) in <(String, String, String)>[
    ('New listing', RoutePaths.postListing, 'post-cancel'),
    ('New service', RoutePaths.newService, 'service-cancel'),
    ('Looking for', RoutePaths.newBounty, 'bounty-cancel'),
  ]) {
    testOnPhone('$name opened alone: Cancel goes Home', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await _openAlone(tester, location);
      expect(_where(tester), location);
      await tester.tap(find.byKey(Key(cancelKey)));
      await tester.pumpAndSettle();
      expect(_where(tester), RoutePaths.home);
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  }

  testOnPhone('Edit service opened alone: Cancel goes Home', (WidgetTester tester) async {
    await pumpApp(tester, sessionId: demoOwnerId);
    await _openAlone(tester, RoutePaths.editService('p01'));
    await tester.tap(find.byKey(const Key('service-cancel')));
    await tester.pumpAndSettle();
    expect(_where(tester), RoutePaths.home);
  });

  testOnPhone('an ordinary page opened alone: the back arrow goes Home', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await _openAlone(tester, RoutePaths.settings);
    await tester.tap(find.byKey(const Key('page-back')));
    await tester.pumpAndSettle();
    expect(_where(tester), RoutePaths.home);
  });

  testOnPhone('a listing opened alone: the back arrow goes Home', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await _openAlone(tester, RoutePaths.listing('e8'));
    await tester.tap(find.byKey(const Key('page-back')));
    await tester.pumpAndSettle();
    expect(_where(tester), RoutePaths.home);
  });

  testOnPhone('a service page opened alone: Close goes to the Services tab', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await _openAlone(tester, RoutePaths.service('p01'));
    await tester.tap(find.byKey(const Key('flyer-close')));
    await tester.pumpAndSettle();
    expect(_where(tester), RoutePaths.services);
  });

  testOnPhone('a request opened alone: Close goes to the Bounties tab', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await _openAlone(tester, RoutePaths.bounty('lf-1'));
    await tester.tap(find.byKey(const Key('bounty-close')));
    await tester.pumpAndSettle();
    expect(_where(tester), RoutePaths.bounties);
  });

  testOnPhone('posting from a form opened alone lands on Home, never on a blank screen', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await _openAlone(tester, RoutePaths.newBounty);
    await _type(tester, 'bounty-title', 'Shofar for Elul');
    await _tapKey(tester, 'bounty-kind-item');
    await pickBountyCategory(tester, 'judaica');
    await _type(tester, 'bounty-details', "A ram's horn that is kosher.");
    await _type(tester, 'bounty-budget', '40');
    await _tapKey(tester, 'bounty-submit');
    expect(containerOf(tester).read(openBountiesProvider).first.title, 'Shofar for Elul');
    expect(_where(tester), RoutePaths.home);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testOnPhone('with a page underneath, Cancel still goes back to it', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    containerOf(tester).read(appRouterProvider).go(RoutePaths.account);
    await tester.pumpAndSettle();
    containerOf(tester).read(appRouterProvider).push(RoutePaths.postListing);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('post-cancel')));
    await tester.pumpAndSettle();
    expect(_where(tester), RoutePaths.account);
  });
}
