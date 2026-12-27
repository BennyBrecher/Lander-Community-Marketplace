// The app's main button and the sign-in pages' links can be used with the keyboard (2026-12-17): Tab reaches them,
// the focus ring shows around the one the keyboard is on, and Enter and Space press it. They answered taps only, so
// at 1280 by 800 the sign-in page let Tab in once and out again, and "Sign in", "Create an account" and "Is LCM up?"
// could not be pressed without a mouse.
//
//   - the sign-in page by keyboard alone, in a laptop's window and at a phone's width;
//   - the create-an-account wizard: Back, a choice row, Continue;
//   - one form's main button: the Looking For form's "Post request", on a phone-width page;
//   - a tap is as it was: it presses, and it leaves the keyboard in the box being typed in.
// (core/widgets/main_button.dart, features/auth/presentation/gate_parts.dart, core/glass/glass_button.dart,
// onboarding/onboarding_frame.dart; the ring and the keys are the desk's own, dashboard_desktop_parts.dart.)
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/auth/presentation/gate_parts.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';

import '../../support/accounts.dart';
import '../../support/dashboard_driver.dart' show testOnDesktop, useWindow;
import '../../support/pump_app.dart';
import '../../support/real_font.dart';
import '../student_laptop_frame_test.dart' show keyboardOn;

Finder _keyed(String key) => find.byKey(Key(key));

/// The focus ring drawn for the thing with [key] now, or null when none shows.
DeskFocusRing? _ring(WidgetTester tester, String key) => find
    .descendant(of: _keyed(key), matching: find.byType(CustomPaint), matchRoot: true)
    .evaluate()
    .map((Element e) => (e.widget as CustomPaint).foregroundPainter)
    .whereType<DeskFocusRing>()
    .where((DeskFocusRing ring) => ring.show)
    .firstOrNull;

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

/// Presses Tab until the keyboard is on the thing with [key] (at most [most] times). The stops passed on the way.
Future<int> _tabTo(WidgetTester tester, String key, {int most = 12}) async {
  int presses = 0;
  while (!keyboardOn(tester, key) && presses < most) {
    await _press(tester, LogicalKeyboardKey.tab);
    presses += 1;
  }
  expect(keyboardOn(tester, key), isTrue, reason: 'Tab reaches $key');
  return presses;
}

String _where(WidgetTester tester) =>
    containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.matches.last.matchedLocation;

void main() {
  setUpAll(loadRealFontOnPhone);

  group('the sign-in page by keyboard alone', () {
    for (final Size window in const <Size>[Size(1280, 800), Size(1024, 768)]) {
      testOnDesktop('at ${window.width.round()} by ${window.height.round()}: Tab goes through the two boxes, '
          '"Sign in", the links and "Is LCM up?", each with the ring', (WidgetTester tester) async {
        await pumpApp(tester);
        await useWindow(tester, window);
        // Every stop of the page, in the order Tab finds them, until it comes round again.
        final List<String> stops = <String>[];
        const List<String> known = <String>[
          'login-username',
          'login-password',
          'login-submit',
          'login-create',
          'login-demo',
          'login-status',
        ];
        for (int i = 0; i < 12; i++) {
          await _press(tester, LogicalKeyboardKey.tab);
          final String on = known.firstWhere((String key) => keyboardOn(tester, key), orElse: () => 'elsewhere');
          if (stops.contains(on)) break;
          stops.add(on);
        }
        expect(stops.toSet(), known.toSet(), reason: 'every control of the page is a stop, and nothing else is');
        // The card's own controls come in reading order.
        expect(
          stops.where((String s) => s != 'login-status').toList(),
          <String>['login-username', 'login-password', 'login-submit', 'login-create', 'login-demo'],
        );
        // The ring: on the button and the links, in a colour that shows where each stands.
        await _tabTo(tester, 'login-submit');
        expect(_ring(tester, 'login-submit')?.colour, AppColors.brandBlueBright, reason: 'on the white card');
        expect(_ring(tester, 'login-create'), isNull, reason: 'one ring at a time');
        await _tabTo(tester, 'login-create');
        expect(_ring(tester, 'login-create')?.colour, AppColors.brandBlueBright);
        expect(_ring(tester, 'login-submit'), isNull);
        await _tabTo(tester, 'login-status');
        expect(_ring(tester, 'login-status')?.colour, AppColors.brandFlame, reason: 'on the blue backdrop');
        expect(tester.takeException(), isNull);
      });
    }

    testOnDesktop('Enter on "Is LCM up?" opens the status page; Space on "Create an account" opens the wizard', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await useWindow(tester, const Size(1280, 800));
      await _tabTo(tester, 'login-status');
      await _press(tester, LogicalKeyboardKey.enter);
      expect(_where(tester), RoutePaths.status);
      containerOf(tester).read(appRouterProvider).pop();
      await tester.pumpAndSettle();
      await _tabTo(tester, 'login-create');
      await _press(tester, LogicalKeyboardKey.space);
      expect(_where(tester), startsWith(RoutePaths.onboardingPrefix));
    });

    testOnDesktop('typed and signed in without a mouse: the name, Tab, the password, Tab to "Sign in", Enter', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, stored: storedAccounts(<StoredAccount>[testAccount()]));
      await useWindow(tester, const Size(1280, 800));
      await _tabTo(tester, 'login-username');
      tester.testTextInput.enterText('sara_k');
      await tester.pumpAndSettle();
      await _tabTo(tester, 'login-password');
      tester.testTextInput.enterText(testPassword);
      await tester.pumpAndSettle();
      await _tabTo(tester, 'login-submit');
      expect(_ring(tester, 'login-submit'), isNotNull);
      await _press(tester, LogicalKeyboardKey.enter);
      expect(containerOf(tester).read(currentAccountProvider)?.username, 'sara_k');
      expect(_where(tester), RoutePaths.home);
    });

    testOnPhone('at a phone\'s width too (a narrow browser window, a keyboard on an iPad)', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await _tabTo(tester, 'login-submit');
      expect(_ring(tester, 'login-submit'), isNotNull);
      await _tabTo(tester, 'login-status');
      await _press(tester, LogicalKeyboardKey.enter);
      expect(_where(tester), RoutePaths.status);
    });
  });

  group('the create-an-account wizard', () {
    testOnDesktop('Back, a choice and Continue are stops, with the flame ring on the blue backdrop', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await useWindow(tester, const Size(1280, 800));
      await tester.tap(_keyed('login-create'));
      await tester.pumpAndSettle();
      await _tabTo(tester, 'onboarding-continue', most: 30);
      expect(_ring(tester, 'onboarding-continue')?.colour, AppColors.brandFlame);
      await _tabTo(tester, 'onboarding-back', most: 30);
      expect(_ring(tester, 'onboarding-back')?.colour, AppColors.brandFlame);
      // Enter on Back leaves the wizard for the sign-in page.
      await _press(tester, LogicalKeyboardKey.enter);
      expect(_where(tester), RoutePaths.login);
    });
  });

  group('a form\'s main button', () {
    testOnPhone('the Looking For form: Tab reaches "Post request", the ring shows, and Enter posts', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      containerOf(tester).read(appRouterProvider).push(RoutePaths.newBounty);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(of: _keyed('bounty-title'), matching: find.byType(EditableText)),
        'A shofar for Elul',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(_keyed('bounty-kind-item'));
      await tester.pumpAndSettle();
      await tester.tap(_keyed('bounty-kind-item'));
      await tester.pumpAndSettle();
      await pickBountyCategory(tester, 'judaica');
      for (final (String box, String words) in <(String, String)>[
        ('bounty-details', "A ram's horn that is kosher."),
        ('bounty-budget', '40'),
      ]) {
        await tester.ensureVisible(_keyed(box));
        await tester.pumpAndSettle();
        await tester.enterText(find.descendant(of: _keyed(box), matching: find.byType(EditableText)), words);
        await tester.pumpAndSettle();
      }
      final int before = containerOf(tester).read(openBountiesProvider).length;
      await _tabTo(tester, 'bounty-submit', most: 30);
      expect(tester.widget(_keyed('bounty-submit')), isA<MainButton>());
      expect(_ring(tester, 'bounty-submit')?.colour, AppColors.brandBlueBright);
      await _press(tester, LogicalKeyboardKey.enter);
      // "Is it already on LCM?" may come first; posting anyway goes on.
      if (_keyed('suggestions-post-anyway').evaluate().isNotEmpty) {
        await tester.tap(_keyed('suggestions-post-anyway'));
        await tester.pumpAndSettle();
      }
      final List<Bounty> open = containerOf(tester).read(openBountiesProvider);
      expect(open.length, before + 1);
      expect(open.any((Bounty b) => b.title == 'A shofar for Elul'), isTrue);
    });

    testWidgets('a greyed-out main button is no stop; Space presses a button and Enter a link', (
      WidgetTester tester,
    ) async {
      int pressed = 0;
      // The three pieces alone, in a bare app (which is what gives Tab its meaning).
      await tester.pumpWidget(
        CupertinoApp(
          home: Column(
            children: <Widget>[
              const MainButton(key: Key('off'), label: 'Save', onPressed: null),
              MainButton(key: const Key('on'), label: 'Post', onPressed: () => pressed += 1),
              GateLink(key: const Key('link'), label: 'Create an account', onTap: () => pressed += 10),
            ],
          ),
        ),
      );
      await _press(tester, LogicalKeyboardKey.tab);
      expect(keyboardOn(tester, 'on'), isTrue, reason: 'the greyed one is passed over');
      await _press(tester, LogicalKeyboardKey.space);
      expect(pressed, 1);
      await _press(tester, LogicalKeyboardKey.tab);
      expect(keyboardOn(tester, 'link'), isTrue);
      await _press(tester, LogicalKeyboardKey.enter);
      expect(pressed, 11);
    });
  });

  group('a tap is as it was', () {
    testOnPhone('it presses, shows no ring, and leaves the keyboard in the box being typed in', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(_keyed('login-username'));
      await tester.pumpAndSettle();
      expect(keyboardOn(tester, 'login-username'), isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      // "Sign in" with both boxes empty: it answers (each box says what it needs), and the keyboard stays put.
      await tester.tap(_keyed('login-submit'));
      await tester.pumpAndSettle();
      expect(_keyed('login-username-error'), findsOneWidget);
      expect(keyboardOn(tester, 'login-username'), isTrue, reason: 'the tap did not take the keyboard');
      expect(tester.testTextInput.isVisible, isTrue);
      expect(_ring(tester, 'login-submit'), isNull, reason: 'a ring is for the keyboard');
      // To a screen reader it is one button, said once.
      expect(find.bySemanticsLabel('Sign in'), findsWidgets);
      expect(tester.getSemantics(_keyed('login-submit')).label, 'Sign in');
    });
  });
}
