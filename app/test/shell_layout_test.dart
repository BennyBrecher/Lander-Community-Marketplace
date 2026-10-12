// Checks where the shell puts things on the reference phone (440 x 956, clock strip 62, home strip 34): nothing
// under the clock, nothing under the home bar, and every control big enough to tap. Spec 4.0 and 7.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/core/router/app_shell.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/account_avatar.dart';
import 'package:lcm/core/widgets/chrome_backing.dart';
import 'package:lcm/core/widgets/pushed_page.dart';
import 'package:lcm/core/widgets/tab_page.dart';
import 'package:lcm/features/businesses/presentation/board_layout.dart' show BoardMetrics;
import 'package:lcm/features/businesses/presentation/services_screen.dart' show boardSideInset;
import 'package:lcm/features/listings/presentation/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/pump_app.dart';

/// The soft backing of the page on top. (Hidden tabs keep theirs offstage, where a finder does not look; a page
/// pushed over the tabs is the last one built.)
Finder visibleBacking() => find.byType(ChromeBacking).last;

void main() {
  test('the shell lists exactly three tabs in the whiteboard\'s order, with the whiteboard\'s icons', () {
    expect(<String>[for (final ShellTab t in shellTabs) t.label], <String>['Services', 'Home', 'Saved']);
    expect(shellTabs[0].icon, Icons.handshake_outlined);
    expect(shellTabs[0].activeIcon, Icons.handshake_rounded);
    expect(shellTabs[1].icon, Icons.home_outlined);
    expect(shellTabs[2].icon, Icons.bookmark_border_rounded);
    // Services is the blue board; the other two are light pages.
    expect(
      <GlassScheme>[for (final ShellTab t in shellTabs) t.scheme],
      <GlassScheme>[GlassScheme.board, GlassScheme.light, GlassScheme.light],
    );
  });

  testOnPhone('the header row starts under the clock and its buttons sit 16 from each edge', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, savedEmail: testEmail);
    final Rect account = tester.getRect(find.byKey(const Key('shell-account')));
    final Rect settings = tester.getRect(find.byKey(const Key('shell-settings')));
    final Rect title = tester.getRect(find.byKey(const Key('title-pill')));

    expect(account.top, greaterThanOrEqualTo(phoneSafeTop));
    expect(settings.top, greaterThanOrEqualTo(phoneSafeTop));
    expect(title.top, greaterThanOrEqualTo(phoneSafeTop));
    expect(account.bottom, lessThanOrEqualTo(phoneSafeTop + AppMetrics.headerHeight));

    expect(account.left, AppSpace.chromeInset);
    expect(settings.right, phoneSize.width - AppSpace.chromeInset);
    expect(account.size, const Size.square(AppMetrics.controlSize));
    expect(settings.size, const Size.square(AppMetrics.controlSize));

    expect(title.height, AppMetrics.titlePillHeight);
    expect(title.width, greaterThanOrEqualTo(AppMetrics.titlePillMinWidth));
    expect(title.center.dx, closeTo(phoneSize.width / 2, 0.5));
  });

  testOnPhone('the account button shows the initials of the student\'s NAME, not of the email address', (
    WidgetTester tester,
  ) async {
    // "demo@..." would give "DE" if the letters came from the email; the student is Yoni Adler.
    await pumpApp(tester, savedEmail: 'demo@student.touro.edu');
    final AccountAvatar avatar = tester.widget<AccountAvatar>(
      find.descendant(of: find.byKey(const Key('shell-account')), matching: find.byType(AccountAvatar)),
    );
    expect(avatar.initials, 'YA');
    // And the big disc on the Account page says the same.
    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(AccountAvatar), matching: find.text('YA')), findsOneWidget);
    expect(find.text('DE'), findsNothing);
  });

  testOnPhone('the tab bar is a 64-tall pill, 20 from each side, clear of the home bar', (WidgetTester tester) async {
    await pumpApp(tester, savedEmail: testEmail);
    // Saved has no Post button, so there the pill runs the full width.
    await tester.tap(tab('Saved'));
    await tester.pumpAndSettle();
    final Rect services = tester.getRect(tab('Services'));
    final Rect saved = tester.getRect(tab('Saved'));

    expect(services.left, AppMetrics.tabBarSideInset);
    expect(saved.right, phoneSize.width - AppMetrics.tabBarSideInset);
    expect(services.height, AppMetrics.tabBarHeight);
    // Its bottom edge floats 20 above the bottom of the screen; the home bar sits in the last 13.
    expect(services.bottom, phoneSize.height - AppMetrics.tabBarBottomGap);
    expect(find.byType(LcmGlassTabBar), findsOneWidget);
    expect(find.byKey(const Key('shell-post')), findsNothing);
  });

  test('the Post circle is off: it is Benny\'s decision (spec 10, question 1), so the switch defaults to off', () {
    expect(showPostButtonOnHome, isFalse);
  });

  testOnPhone('with the Post circle off, no tab has it and the tab bar is the same full width on all three tabs', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, savedEmail: testEmail);
    final List<(double, double)> spans = <(double, double)>[];
    for (final String name in <String>['Home', 'Services', 'Saved', 'Home']) {
      await tester.tap(tab(name));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('shell-post')), findsNothing, reason: name);
      spans.add((tester.getRect(tab('Services')).left, tester.getRect(tab('Saved')).right));
    }
    for (final (double left, double right) in spans) {
      expect(left, AppMetrics.tabBarSideInset);
      expect(right, phoneSize.width - AppMetrics.tabBarSideInset);
    }
  });

  testOnPhone('posting stays reachable without the Post circle: Account opens the post form', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, savedEmail: testEmail);
    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account-post')));
    await tester.pumpAndSettle();
    expect(titlePill('New listing'), findsOneWidget);
  });

  testOnPhone('every control in the shell is at least 44 x 44', (WidgetTester tester) async {
    await pumpApp(tester, savedEmail: testEmail);
    final List<Finder> controls = <Finder>[
      find.byKey(const Key('shell-account')),
      find.byKey(const Key('shell-settings')),
      tab('Services'),
      tab('Home'),
      tab('Saved'),
    ];
    for (final Finder control in controls) {
      final Size size = tester.getSize(control);
      expect(size.width, greaterThanOrEqualTo(AppMetrics.minTapTarget), reason: '$control');
      expect(size.height, greaterThanOrEqualTo(AppMetrics.minTapTarget), reason: '$control');
    }
    await tester.tap(find.byKey(const Key('shell-settings')));
    await tester.pumpAndSettle();
    final Size back = tester.getSize(find.byKey(const Key('page-back')));
    expect(back.width, greaterThanOrEqualTo(AppMetrics.minTapTarget));
    expect(back.height, greaterThanOrEqualTo(AppMetrics.minTapTarget));
  });

  testOnPhone('content starts just past the soft edge under the lowest control, and the backing covers exactly to '
      'that control', (WidgetTester tester) async {
    await pumpApp(tester, savedEmail: testEmail);
    // Home has a second row (its search row): the search field ends at 168 (clock 62 + header 52 + 6 + 48), the
    // soft edge runs 16 past it, and the first row starts at 184.
    const double searchBottom =
        phoneSafeTop + AppMetrics.headerHeight + AppMetrics.secondRowTopGap + AppMetrics.controlSize;
    expect(tester.getRect(find.byKey(const Key('home-search-field'))).bottom, searchBottom);
    expect(tester.getTopLeft(find.byKey(const Key('home-row-history'))).dy, searchBottom + AppMetrics.chromeFade);
    ChromeBacking backing = tester.widget<ChromeBacking>(visibleBacking());
    expect(backing.topCover, searchBottom);
    expect(backing.bottomCover, AppMetrics.tabBarReach);

    // Saved has no second row: the backing covers the header row (to 114) and content starts at 130.
    await tester.tap(tab('Saved'));
    await tester.pumpAndSettle();
    backing = tester.widget<ChromeBacking>(visibleBacking());
    expect(backing.topCover, phoneSafeTop + AppMetrics.headerHeight);
    expect(
      tester.getTopLeft(find.byKey(const Key('saved-empty'))).dy,
      greaterThanOrEqualTo(phoneSafeTop + AppMetrics.headerHeight + AppMetrics.chromeFade),
    );

    // Services' chip strip is its lowest control.
    await tester.tap(tab('Services'));
    await tester.pumpAndSettle();
    backing = tester.widget<ChromeBacking>(visibleBacking());
    expect(backing.topCover, searchBottom);
    expect(backing.boardAmount, 1);
    // At rest the wall is under the header, so the wash there is the wall's colour; the board's frame rails are
    // covered by solid side columns (10 of wall + the 14 rail).
    expect(backing.topGround, AppBoard.wallTop);
    expect(backing.edges, boardSideInset + BoardMetrics.frame);
    // Once the board has slid under the header, the wash stays the wall's Lander blue: the page around the board
    // is blue, so the tan cork goes under a blue header (Benny, 2026-09-30). Until the cork became real cork the
    // wash turned cork-coloured here, which was the same blue.
    final Finder board = find.descendant(of: find.byType(TabPage), matching: find.byType(Scrollable)).first;
    await tester.drag(board, const Offset(0, -400));
    await tester.pumpAndSettle();
    backing = tester.widget<ChromeBacking>(visibleBacking());
    expect(backing.topGround, AppBoard.wallTop);
    expect(backing.bottomGround, AppBoard.wallBottom);
  });

  testOnPhone('scrolling pages leave room for the bars: the last thing on Home scrolls fully clear of the tab bar '
      'and its soft edge', (WidgetTester tester) async {
    await pumpApp(tester, savedEmail: testEmail);
    final Finder page = find.descendant(of: find.byType(TabPage), matching: find.byType(Scrollable)).first;
    // Fling to the very end of the page.
    for (int i = 0; i < 8; i++) {
      await tester.drag(page, const Offset(0, -2000), warnIfMissed: false);
      await tester.pumpAndSettle();
    }
    final Finder rows = find.byType(HomeRowSection);
    final double lastBottom = tester.getRect(rows.last).bottom;
    // The last row (with its own 36 of air under it) ends above where the soft edge over the tab bar begins.
    expect(lastBottom, lessThanOrEqualTo(phoneSize.height - AppMetrics.tabBarReach - AppMetrics.chromeFade));
    expect(
      lastBottom,
      lessThanOrEqualTo(phoneSize.height - phoneSafeBottom - AppMetrics.contentBottomAllowance + AppSpace.rowGap),
    );
  });

  testOnPhone('pushed pages (Settings) reserve room too: the backing covers the header row and the last row '
      'scrolls clear of the home bar', (WidgetTester tester) async {
    await pumpApp(tester, savedEmail: testEmail);
    await tester.tap(find.byKey(const Key('shell-settings')));
    await tester.pumpAndSettle();
    final ChromeBacking backing = tester.widget<ChromeBacking>(visibleBacking());
    expect(backing.topCover, phoneSafeTop + AppMetrics.headerHeight);
    expect(backing.bottomCover, isNull); // no bottom bar: only the home bar's strip
    final Finder page = find.descendant(of: find.byType(PushedPage), matching: find.byType(Scrollable)).first;
    await tester.drag(page, const Offset(0, -3000));
    await tester.pumpAndSettle();
    final Rect last = tester.getRect(find.text('Demo data'));
    expect(last.bottom, lessThan(phoneSize.height - phoneSafeBottom - AppMetrics.chromeFade));
  });

  testOnPhone('the title pill text stops growing at 130 % when the phone\'s text size is huge', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, savedEmail: testEmail);
    final Finder title = find.descendant(of: find.byKey(const Key('title-pill')), matching: find.text('Home'));
    final double scaled = MediaQuery.textScalerOf(tester.element(title)).scale(AppType.headline.fontSize!);
    expect(scaled, closeTo(AppType.headline.fontSize! * AppType.chromeMaxTextScale, 0.01));
    // And the pill still fits between the two buttons.
    final Rect pill = tester.getRect(find.byKey(const Key('title-pill')));
    expect(pill.left, greaterThan(tester.getRect(find.byKey(const Key('shell-account'))).right));
    expect(pill.right, lessThan(tester.getRect(find.byKey(const Key('shell-settings'))).left));
  });

  testOnPhone('choosing Solid in Settings is remembered', (WidgetTester tester) async {
    await pumpApp(tester, savedEmail: testEmail);
    await tester.tap(find.byKey(const Key('shell-settings')));
    await tester.pumpAndSettle();
    expect(find.text('Glass style'), findsOneWidget);
    await tester.tap(find.text('Frosted'));
    await tester.pumpAndSettle();
    final ProviderContainer container = ProviderScope.containerOf(tester.element(find.text('Glass style')));
    expect(container.read(glassStyleChoiceProvider), GlassMode.frosted);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(glassStyleKey), 'frosted');
  });
}
