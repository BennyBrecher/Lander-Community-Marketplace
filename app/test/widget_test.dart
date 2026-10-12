// Widget tests for the app frame: the sign-in gate, the three tabs in order with Home first, and pages over the tabs.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/pump_app.dart';

/// Finds the sign-in gate by the "Sign in" title on its glass card.
Finder gateTitle() => find.byKey(const Key('sign-in-title'));

void main() {
  testOnPhone('with nobody signed in, the app opens on the sign-in gate', (WidgetTester tester) async {
    await pumpApp(tester);
    expect(gateTitle(), findsOneWidget);
    expect(find.byType(LcmGlassTabBar), findsNothing);
  });

  testOnPhone('a non-Lander email is refused and the gate stays', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('sign-in-email')), 'someone@gmail.com');
    await tester.tap(find.byKey(const Key('sign-in-submit')));
    await tester.pumpAndSettle();
    expect(gateTitle(), findsOneWidget);
    // Refused: an icon AND a sentence, never colour alone (spec 7).
    expect(find.byKey(const Key('sign-in-error')), findsOneWidget);
    expect(find.textContaining('That is not a Lander address'), findsOneWidget);
  });

  testOnPhone('a Lander email is accepted, remembered, and lands on Home', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('sign-in-email')), testEmail);
    await tester.tap(find.byKey(const Key('sign-in-submit')));
    await tester.pumpAndSettle();
    expect(titlePill('Home'), findsOneWidget);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(sessionEmailKey), testEmail);
  });

  testOnPhone('signed in: three tabs in the order Services, Home, Saved, with Home selected', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, savedEmail: testEmail);
    final LcmGlassTabBar bar = tester.widget<LcmGlassTabBar>(find.byType(LcmGlassTabBar));
    expect(<String>[for (final LcmTab t in bar.tabs) t.label], <String>['Services', 'Home', 'Saved']);
    expect(bar.selectedIndex, 1);
    expect(titlePill('Home'), findsOneWidget);
  });

  testOnPhone('each tab shows its own page, wired to its own data', (WidgetTester tester) async {
    await pumpApp(tester, savedEmail: testEmail);
    // Home is built from the listings: the first card of its first row is the newest listing in the demo data.
    expect(find.byKey(const Key('card-history-e7')), findsOneWidget);
    // Services is the corkboard, built from the businesses: the featured card and the first business's card.
    await tester.tap(tab('Services'));
    await tester.pumpAndSettle();
    expect(titlePill('Services'), findsOneWidget);
    expect(find.byKey(const Key('corkboard')), findsOneWidget);
    expect(find.byKey(const Key('business-featured')), findsOneWidget);
    expect(find.byKey(const Key('business-b01')), findsOneWidget);
    // Saved is built from the saved ids: with none saved it shows its empty state.
    await tester.tap(tab('Saved'));
    await tester.pumpAndSettle();
    expect(titlePill('Saved'), findsOneWidget);
    expect(find.byKey(const Key('saved-empty')), findsOneWidget);
  });

  testOnPhone('Account and Settings open over the tabs, and Sign out returns to the gate', (WidgetTester tester) async {
    await pumpApp(tester, savedEmail: testEmail);
    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    expect(titlePill('Account'), findsOneWidget);
    // The email is in DETAILS, further down the page.
    await tester.dragUntilVisible(find.text(testEmail), find.byType(Scrollable).last, const Offset(0, -200));
    expect(find.text(testEmail), findsOneWidget);
    // Pushed OVER the shell: the tab bar is still underneath, but it is covered and cannot be tapped.
    expect(find.byType(LcmGlassTabBar).hitTestable(), findsNothing);

    await tester.tap(find.byKey(const Key('page-back')));
    await tester.pumpAndSettle();
    expect(titlePill('Home'), findsOneWidget);

    await tester.tap(find.byKey(const Key('shell-settings')));
    await tester.pumpAndSettle();
    expect(titlePill('Settings'), findsOneWidget);
    await tester.tap(find.byKey(const Key('page-back')));
    await tester.pumpAndSettle();

    // Sign out lives on Account and asks first (spec 4.11).
    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.byKey(const Key('account-sign-out')),
      find.byType(CustomScrollView).last,
      const Offset(0, -300),
    );
    // dragUntilVisible's last jump draws no frame; draw it so the tap lands on the button.
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account-sign-out')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sign-out-confirm')));
    await tester.pumpAndSettle();
    expect(gateTitle(), findsOneWidget);
  });

  testOnPhone('a remembered address that fails today\'s rule counts as signed out', (WidgetTester tester) async {
    await pumpApp(tester, savedEmail: 'someone@gmail.com');
    expect(gateTitle(), findsOneWidget);
  });
}
