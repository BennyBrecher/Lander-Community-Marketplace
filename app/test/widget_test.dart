// Widget tests for the app frame: the login screen when nobody is signed in, the five tabs in the SRS's order with
// Home selected, each tab's own page, and pages over the tabs.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/widgets/email_text.dart';
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/pump_app.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'support/practice_sales.dart';

/// Finds the login screen by the "Sign in" title on its glass card.
Finder loginTitle() => find.byKey(const Key('sign-in-title'));

void main() {
  testOnPhone('with nobody signed in, the app opens on the login screen', (WidgetTester tester) async {
    await pumpApp(tester);
    expect(loginTitle(), findsOneWidget);
    expect(find.byType(LcmGlassTabBar), findsNothing);
  });

  testOnPhone('signed in: five tabs in the order Services, Looking For, Home, Chats, Bookmarks, with Home selected', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    final LcmGlassTabBar bar = tester.widget<LcmGlassTabBar>(find.byType(LcmGlassTabBar));
    expect(
      <String>[for (final LcmTab t in bar.tabs) t.label],
      <String>['Services', 'Looking For', 'Home', 'Chats', 'Bookmarks'],
    );
    expect(bar.selectedIndex, 2);
    expect(titlePill('Home'), findsOneWidget);
  });

  testOnPhone('each tab shows its own page under its own title, wired to its own data', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    // Home is built from the listings: the first card of its first row is the newest listing in the demo data.
    expect(find.byKey(const Key('card-history-e7')), findsOneWidget);
    // Services is the Service Hub corkboard, built from the businesses: the card that creates a service and the first business.
    await tester.tap(tab('Services'));
    await tester.pumpAndSettle();
    expect(titlePill('Service Hub'), findsOneWidget);
    expect(find.byKey(const Key('corkboard')), findsOneWidget);
    expect(find.byKey(const Key('service-post-card')), findsOneWidget);
    expect(find.byKey(const Key('business-b01')), findsOneWidget);
    // Bounties is the Bounty Board: on the board's blue wall, the Looking For notes of the student's college and the
    // card that posts one (slice 5; until then an empty board, and this test said so).
    await tester.tap(tab('Looking For'));
    await tester.pumpAndSettle();
    expect(titlePill('Bounty Board'), findsOneWidget);
    expect(find.byKey(const Key('bounty-board')), findsOneWidget);
    expect(find.byKey(const Key('bounty-post')), findsOneWidget);
    expect(find.byKey(const Key('bounty-note-lf-1')), findsOneWidget);
    // Chats is the Chat Archives: empty until slice 4 brings messaging, and it says so without a button.
    await tester.tap(tab('Chats'));
    await tester.pumpAndSettle();
    expect(titlePill('Chat Archives'), findsOneWidget);
    expect(find.text('No conversations yet'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('chats-empty')), matching: find.byType(GestureDetector)),
        findsNothing);
    // Bookmarks is built from the bookmarked ids: with none it shows its empty state.
    await tester.tap(tab('Bookmarks'));
    await tester.pumpAndSettle();
    expect(titlePill('Bookmarks'), findsOneWidget);
    expect(find.byKey(const Key('saved-empty')), findsOneWidget);
    expect(find.text('No bookmarks yet'), findsOneWidget);
  });

  testOnPhone('Account and Settings open over the tabs, and Sign out returns to the login screen', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    expect(titlePill('Account'), findsOneWidget);
    // The email is in DETAILS, further down the page.
    // (Broken after its "@" when it does not fit on one line: core/widgets/email_text.dart.)
    final Finder email = find.byWidgetPredicate((Widget w) => w is EmailText && w.email == testEmail);
    await tester.dragUntilVisible(email, find.byType(Scrollable).last, const Offset(0, -200));
    expect(email, findsOneWidget);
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
    expect(loginTitle(), findsOneWidget);
  });

  testOnPhone('a remembered account id that matches no account counts as signed out', (WidgetTester tester) async {
    await pumpApp(tester, sessionId: 'acct-000000000000');
    expect(loginTitle(), findsOneWidget);
  });

  testOnPhone('the first prototype\'s remembered email no longer signs anyone in, and is removed from the phone', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, stored: <String, Object>{retiredEmailKey: testEmail});
    expect(loginTitle(), findsOneWidget);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(retiredEmailKey), isFalse);
  });
}
