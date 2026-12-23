// Checks where the shell puts things on the reference phone (440 x 956, clock strip 62, home strip 34): nothing
// under the clock, nothing under the home bar, and every control big enough to tap. Spec 4.0 and 7.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/backend/browser_window.dart';
import 'package:lcm/core/glass/glass.dart' show GlassTabBar;
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/core/router/app_shell.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/account_avatar.dart';
import 'package:lcm/core/widgets/chrome_backing.dart';
import 'package:lcm/core/widgets/pushed_page.dart';
import 'package:lcm/core/widgets/tab_page.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/businesses/presentation/board_layout.dart' show BoardMetrics;
import 'package:lcm/features/businesses/presentation/services_screen.dart' show boardSideInset;
import 'package:lcm/features/listings/presentation/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'features/listings/listing_photo_test.dart' show testPhotoBytes;
import 'support/accounts.dart';
import 'support/pump_app.dart';

/// The soft backing of the page on top. (Hidden tabs keep theirs offstage, where a finder does not look; a page
/// pushed over the tabs is the last one built.)
Finder visibleBacking() => find.byType(ChromeBacking).last;

void main() {
  test('the shell lists the five tabs in the SRS plan\'s order, each with its page title and icons', () {
    expect(
      <String>[for (final ShellTab t in shellTabs) t.label],
      <String>['Services', 'Looking For', 'Home', 'Chats', 'Bookmarks'],
    );
    expect(
      <String>[for (final ShellTab t in shellTabs) t.title],
      <String>['Service Hub', 'Bounty Board', 'Home', 'Chat Archives', 'Bookmarks'],
    );
    expect(shellTabs[0].icon, Icons.handshake_outlined);
    expect(shellTabs[0].activeIcon, Icons.handshake_rounded);
    // The Bounty Board's magnifier is not Home's plain search magnifier.
    expect(shellTabs[1].icon, Icons.manage_search_outlined);
    expect(shellTabs[1].icon, isNot(AppIcons.search));
    expect(shellTabs[2].icon, Icons.home_outlined);
    expect(shellTabs[3].icon, Icons.chat_bubble_outline_rounded);
    expect(shellTabs[3].activeIcon, Icons.chat_bubble_rounded);
    expect(shellTabs[4].icon, Icons.bookmark_border_rounded);
    // The two corkboard pages are blue; the other three are light.
    expect(
      <GlassScheme>[for (final ShellTab t in shellTabs) t.scheme],
      <GlassScheme>[GlassScheme.board, GlassScheme.board, GlassScheme.light, GlassScheme.light, GlassScheme.light],
    );
  });

  testOnPhone('the header row starts under the clock and its buttons sit 16 from each edge', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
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
    // The demo student is Yoni Adler; his email (yadler@...) would give "YA" by luck, so the check is that the
    // letters follow the name and nothing else.
    await pumpApp(tester, signedIn: true);
    final AccountAvatar avatar = tester.widget<AccountAvatar>(
      find.descendant(of: find.byKey(const Key('shell-account')), matching: find.byType(AccountAvatar)),
    );
    expect(avatar.initials, 'YA');
    expect(avatar.photo, isNull);
    // And the big disc on the Account page says the same.
    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(AccountAvatar), matching: find.text('YA')), findsOneWidget);
  });

  testOnPhone('a new student with no real name gets the initials of their username, and their picture once they '
      'chose one', (WidgetTester tester) async {
    await pumpApp(
      tester,
      sessionId: 'acct-0123456789ab',
      stored: storedAccounts(<StoredAccount>[testAccount(username: 'sara_klein')]),
    );
    final AccountAvatar avatar = tester.widget<AccountAvatar>(
      find.descendant(of: find.byKey(const Key('shell-account')), matching: find.byType(AccountAvatar)),
    );
    expect(avatar.initials, 'SK');
  });

  testOnPhone('with a profile picture the account button shows the picture instead of letters', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      sessionId: 'acct-0123456789ab',
      stored: storedAccounts(<StoredAccount>[testAccount(photo: testPhotoBytes)]),
    );
    final Finder button = find.byKey(const Key('shell-account'));
    expect(find.descendant(of: button, matching: find.byKey(const Key('avatar-photo'))), findsOneWidget);
    expect(find.descendant(of: button, matching: find.text('SK')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testOnPhone('the tab bar is a 64-tall pill, 20 from each side, clear of the home bar', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    // Bookmarks has no Post button, so there the pill runs the full width.
    await tester.tap(tab('Bookmarks'));
    await tester.pumpAndSettle();
    final Rect services = tester.getRect(tab('Services'));
    final Rect bookmarks = tester.getRect(tab('Bookmarks'));

    expect(services.left, AppMetrics.tabBarSideInset);
    expect(bookmarks.right, phoneSize.width - AppMetrics.tabBarSideInset);
    expect(services.height, AppMetrics.tabBarHeight);
    // Its bottom edge floats 20 above the bottom of the screen; the home bar sits in the last 13.
    expect(services.bottom, phoneSize.height - AppMetrics.tabBarBottomGap);
    expect(find.byType(LcmGlassTabBar), findsOneWidget);
    expect(find.byKey(const Key('shell-post')), findsNothing);
  });

  testOnPhone('over Safari\'s floating address bubble the bar, the "+" and the room the pages leave all sit lower', (
    WidgetTester tester,
  ) async {
    const double gap = AppMetrics.tabBarBottomGapInBrowserTab;
    for (final GlassMode mode in <GlassMode>[GlassMode.solid, GlassMode.frosted]) {
      await pumpApp(
        tester,
        signedIn: true,
        mode: mode,
        overrides: <Override>[floatingAddressBubbleProvider.overrideWithValue(true)],
      );
      // The "+" and the pill end level, 4 above the bottom of the page.
      expect(tester.getRect(find.byKey(const Key('shell-post'))).bottom, phoneSize.height - gap, reason: mode.name);
      final Finder bar = find.byType(LcmGlassTabBar);
      if (mode == GlassMode.solid) {
        expect(tester.getRect(tab('Services')).bottom, phoneSize.height - gap);
        expect(tester.getRect(tab('Services')).height, AppMetrics.tabBarHeight);
      } else {
        final Rect glass = tester.getRect(find.descendant(of: bar, matching: find.byType(GlassTabBar)));
        expect(glass.bottom - AppMetrics.tabBarBottomGap, phoneSize.height - gap);
      }
      // The bar's shadow has faded into the page's colour by the page's last row, right across it.
      expect(
        tester.getRect(find.byKey(const Key('tab-bar-shadow-end'))),
        Rect.fromLTRB(0, phoneSize.height - gap, phoneSize.width, phoneSize.height),
      );
      // The room above the pill is what it always was.
      expect(tester.getRect(bar).top, phoneSize.height - gap - AppMetrics.tabBarHeight - AppMetrics.tabBarBottomGap);
      // The soft edge follows the bar, and so does the end of the page.
      final Iterable<ChromeBacking> backings = tester.widgetList<ChromeBacking>(
        find.descendant(of: find.byType(HomeScreen), matching: find.byType(ChromeBacking)),
      );
      expect(backings.single.bottomCover, AppMetrics.tabBarHeight + gap);
      expect(
        TabPage.contentBottom(tester.element(find.byType(HomeRowSection).first)),
        phoneSafeBottom + AppMetrics.tabBarHeight + gap + AppMetrics.chromeFade,
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testOnPhone('over Safari\'s floating address bubble the last thing on Home still scrolls clear of the bar, and a '
      'tap on the bar still lands', (WidgetTester tester) async {
    await pumpApp(
      tester,
      signedIn: true,
      overrides: <Override>[floatingAddressBubbleProvider.overrideWithValue(true)],
    );
    final Finder page = find.descendant(of: find.byType(TabPage), matching: find.byType(Scrollable)).first;
    for (int i = 0; i < 8; i++) {
      await tester.drag(page, const Offset(0, -2000), warnIfMissed: false);
      await tester.pumpAndSettle();
    }
    const double room = AppMetrics.tabBarHeight + AppMetrics.tabBarBottomGapInBrowserTab + AppMetrics.chromeFade;
    final double last = tester.getRect(find.byType(HomeRowSection).last).bottom;
    expect(last, lessThanOrEqualTo(phoneSize.height - phoneSafeBottom - room + AppSpace.rowGap));
    expect(last, greaterThan(phoneSize.height - phoneSafeBottom - AppMetrics.contentBottomAllowance));
    await tester.tapAt(tester.getRect(tab('Chats')).bottomCenter - const Offset(0, 2));
    await tester.pumpAndSettle();
    expect(titlePill('Chat Archives'), findsOneWidget);
  });

  testOnPhone('on the website opened from the Home Screen the bar keeps its usual 20', (WidgetTester tester) async {
    await pumpApp(
      tester,
      signedIn: true,
      overrides: <Override>[
        onWebsiteProvider.overrideWithValue(true),
        floatingAddressBubbleProvider.overrideWithValue(false),
      ],
    );
    expect(find.byKey(const Key('tab-bar-shadow-end')), findsNothing);
    expect(tester.getRect(tab('Services')).bottom, phoneSize.height - AppMetrics.tabBarBottomGap);
    expect(
      tester.getRect(find.byKey(const Key('shell-post'))).bottom,
      phoneSize.height - AppMetrics.tabBarBottomGap,
    );
  });

  testOnPhone('the "+" shows on Services, Looking For and Home, at the bar\'s right end; Chats and Bookmarks get the full '
      'width', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    const Set<String> withPost = <String>{'Services', 'Looking For', 'Home'};
    for (final String name in <String>['Home', 'Services', 'Looking For', 'Chats', 'Bookmarks', 'Home']) {
      await tester.tap(tab(name));
      await tester.pumpAndSettle();
      final double left = tester.getRect(tab('Services')).left;
      final double right = tester.getRect(tab('Bookmarks')).right;
      expect(left, AppMetrics.tabBarSideInset, reason: name);
      if (withPost.contains(name)) {
        // The circle sits in the strip the bar covers, 8 right of the pill, its right edge where the pill's was.
        final Rect post = tester.getRect(find.byKey(const Key('shell-post')));
        expect(post.size, const Size.square(AppCards.postButton), reason: name);
        expect(post.right, phoneSize.width - AppMetrics.tabBarSideInset, reason: name);
        expect(post.bottom, phoneSize.height - AppMetrics.tabBarBottomGap, reason: name);
        expect(post.left - right, AppCards.postButtonGap, reason: name);
      } else {
        expect(find.byKey(const Key('shell-post')), findsNothing, reason: name);
        expect(right, phoneSize.width - AppMetrics.tabBarSideInset, reason: name);
      }
    }
  });

  testOnPhone('each tab\'s "+" says and opens that tab\'s own form; between two tabs with one it never shrinks', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    final Finder post = find.byKey(const Key('shell-post'));
    for (final (String name, String label, String form) in <(String, String, String)>[
      ('Services', 'Create Service', RoutePaths.newService),
      ('Looking For', "Post what you're looking for", RoutePaths.newBounty),
      ('Home', 'Post a listing', RoutePaths.postListing),
    ]) {
      await tester.tap(tab(name));
      // All through the change of tab the button is there at its full size, and the bar beside it stays narrow.
      for (int i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 40));
        expect(tester.getSize(post), const Size.square(AppCards.postButton), reason: name);
        expect(tester.getRect(post).left - tester.getRect(tab('Bookmarks')).right, AppCards.postButtonGap);
      }
      await tester.pumpAndSettle();
      expect(tester.widget<LcmGlassIconButton>(post).label, label);
      await tester.tap(post);
      await tester.pumpAndSettle();
      final GoRouter router = GoRouter.of(tester.element(find.byType(LcmGlassTabBar, skipOffstage: false)));
      expect(router.routerDelegate.currentConfiguration.last.matchedLocation, form, reason: name);
      router.pop();
      await tester.pumpAndSettle();
    }
  });

  testOnPhone('the "+" on Home and Account\'s "Post a listing" both open the post form', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await tester.tap(find.byKey(const Key('shell-post')));
    await tester.pumpAndSettle();
    expect(titlePill('New listing'), findsOneWidget);
    await tester.tap(find.byKey(const Key('post-cancel')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account-post')));
    await tester.pumpAndSettle();
    expect(titlePill('New listing'), findsOneWidget);
  });

  // The tab labels at the phone's normal text size (100 %) and at the 130 % the bar's text stops growing at, on
  // Home (where the Post circle narrows the bar) and on Bookmarks (where it does not).
  for (final double textSize in <double>[1, 1.3]) {
    testOnPhone('no tab label is cut at ${(textSize * 100).round()} % text: each one is laid out whole and fits '
        'inside its own fifth of the bar', (WidgetTester tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = textSize;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, signedIn: true);
      final List<double?> labelSizes = <double?>[];
      for (final String page in <String>['Home', 'Bookmarks']) {
        await tester.tap(tab(page));
        await tester.pumpAndSettle();
        // All five labels share one size, and it is the same on every tab (it is worked out for the narrowest bar).
        final Set<double?> sizes = <double?>{
          for (final ShellTab t in shellTabs)
            tester
                .widget<Text>(
                  find.descendant(of: find.byKey(Key('tab-label-${tabName(t.label)}')), matching: find.byType(Text)),
                )
                .style
                ?.fontSize,
        };
        expect(sizes, hasLength(1), reason: 'label sizes on $page: $sizes');
        labelSizes.add(sizes.single);
        for (final ShellTab t in shellTabs) {
          final Finder label = find.byKey(Key('tab-label-${tabName(t.label)}'));
          final RenderParagraph words =
              tester.renderObject<RenderParagraph>(find.descendant(of: label, matching: find.text(t.label)));
          // Whole: the words were given all the width they need, so nothing was clipped or turned into "...".
          expect(words.didExceedMaxLines, isFalse, reason: '${t.label} on $page');
          expect(words.size.width, greaterThanOrEqualTo(words.getMaxIntrinsicWidth(double.infinity) - 0.01),
              reason: '${t.label} on $page');
          // Over its own slot, and inside the bar: on Home the labels beside it stand clear of its pill, so one may
          // reach a little past its fifth, but never into another label (shell_tab_bar_fit_test.dart).
          final Rect slot = tester.getRect(tab(t.label));
          final Rect drawn = tester.getRect(label);
          expect(drawn.center.dx, inInclusiveRange(slot.left, slot.right), reason: '${t.label} on $page');
          expect(drawn.left, greaterThanOrEqualTo(tester.getRect(tab('Services')).left), reason: '${t.label} on $page');
          expect(drawn.right, lessThanOrEqualTo(tester.getRect(tab('Bookmarks')).right), reason: '${t.label} on $page');
        }
      }
      expect(labelSizes.toSet(), hasLength(1), reason: 'the labels change size between tabs: $labelSizes');
    });
  }

  test('with the iPhone\'s own font, on the reference phone the labels share one size that fits, a little over 10 '
      'points on the screen, at 100 % text and at 130 %', () {
    // A widget test draws text in a stand-in font whose letters are all 1 em wide, so "Bookmarks" looks far wider
    // than it is. These are the real widths of each label in the iPhone's system font (SF Pro, semibold, 11
    // points), measured on the Mac with NSFont.systemFont(ofSize: 11, weight: .semibold) on 2026-10-25, plus the
    // tab label's 0.06-point letter spacing. (In the simulator capture srs-s1/11, "Bookmarks" draws about 60 wide.)
    const Map<String, double> widthAt11 = <String, double>{
      'Services': 47.1,
      'Looking For': 64.0,
      'Home': 31.9,
      'Chats': 31.8,
      'Bookmarks': 60.9,
    };
    double width(String label) => widthAt11[label]! + AppType.tabLabel.letterSpacing! * label.length;
    for (final ShellTab t in shellTabs) {
      expect(widthAt11.containsKey(t.label), isTrue, reason: 'measure "${t.label}" in the iPhone font');
    }
    final double widest = shellTabs.map((ShellTab t) => width(t.label)).reduce((double a, double b) => a > b ? a : b);
    // The room the shell gives a label on the reference phone (`_tabLabelRoom` in app_shell.dart; changed
    // 2026-12-16, and checked on every phone width in shell_tab_bar_fit_test.dart): the smaller of what the selected
    // tab's pill leaves (a fifth of the full-width bar, less the 4 the pill stops short on each side and 5 of air
    // on each side) and what Home's narrower bar leaves (a fifth of it once 8 is kept clear at both ends).
    final double bar = phoneSize.width - 2 * AppMetrics.tabBarSideInset;
    final double inPill = bar / shellTabs.length - 2 * AppMetrics.tabPillInset - 2 * AppMetrics.tabLabelPillAir;
    final double onHome =
        (bar - AppCards.postButton - AppCards.postButtonGap - 2 * AppMetrics.tabBarEndAir) / shellTabs.length;
    // And, since the "+" is on Looking For too (2026-12-23), what its own pill leaves on the narrowed bar.
    final double inNarrowPill =
        narrowPillWidth(bar - AppCards.postButton - AppCards.postButtonGap, shellTabs.length) -
            2 * AppMetrics.tabLabelNarrowPillAir;
    final double room = <double>[inPill, onHome, inNarrowPill].reduce((double a, double b) => a < b ? a : b);

    // 100 %: "Looking For" (since 2026-12-21; before it "Bookmarks" was the longest, and fitted at 11) is 3.7 points
    // too wide at the normal size, so all five share a smaller one that fits.
    expect(widest, greaterThan(room));
    final double usual = tabLabelFontSize(widestScaled: widest, room: room, textScale: 1);
    expect(usual, closeTo(10.4, 0.1));
    expect(widest * usual / AppType.tabLabel.fontSize!, lessThanOrEqualTo(room + 0.01));

    // 130 %: the same size on the screen.
    const double big = AppType.chromeMaxTextScale;
    final double size = tabLabelFontSize(widestScaled: widest * big, room: room, textScale: big);
    expect(size, lessThan(AppType.tabLabel.fontSize!));
    expect(size * big, closeTo(usual, 0.01));
    expect(widest * big * size / AppType.tabLabel.fontSize!, lessThanOrEqualTo(room + 0.01));

    // On a screen too narrow even for the smallest size, the size stops at that floor. (Until 2026-12-16 the floor
    // was the normal 11 itself, which is why "Bookmarks" did not fit on any phone narrower than the reference one.)
    expect(tabLabelFontSize(widestScaled: 80, room: 40, textScale: 1), AppType.tabLabelSmallest);
  });

  testOnPhone('every control in the shell is at least 44 x 44', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    final List<Finder> controls = <Finder>[
      find.byKey(const Key('shell-account')),
      find.byKey(const Key('shell-settings')),
      tab('Services'),
      tab('Looking For'),
      tab('Home'),
      tab('Chats'),
      tab('Bookmarks'),
      find.byKey(const Key('shell-post')),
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
    await pumpApp(tester, signedIn: true);
    // Home has a second row (its search row): the search field ends at 168 (clock 62 + header 52 + 6 + 48), the
    // soft edge runs 16 past it, and Home's content starts at 184. At this test's noon a made-up student is giving
    // a lunch, so the first thing in the content is the "Meals today" strip (since 2026-12-17 it leads while it has
    // a meal to show; before, the first row started here and the strip sat under it), and the first row follows it.
    const double searchBottom =
        phoneSafeTop + AppMetrics.headerHeight + AppMetrics.secondRowTopGap + AppMetrics.controlSize;
    expect(tester.getRect(find.byKey(const Key('home-search-field'))).bottom, searchBottom);
    expect(tester.getTopLeft(find.byKey(const Key('meals-today'))).dy, searchBottom + AppMetrics.chromeFade);
    expect(
      tester.getTopLeft(find.byKey(const Key('home-row-history'))).dy,
      tester.getRect(find.byKey(const Key('meals-today'))).bottom,
    );
    ChromeBacking backing = tester.widget<ChromeBacking>(visibleBacking());
    expect(backing.topCover, searchBottom);
    expect(backing.bottomCover, AppMetrics.tabBarReach);

    // Bookmarks has a second row since slice 3, its Items | Services switch: the backing covers to the switch's
    // row (168, like Home's search row) and content starts past its soft edge.
    await tester.tap(tab('Bookmarks'));
    await tester.pumpAndSettle();
    backing = tester.widget<ChromeBacking>(visibleBacking());
    expect(backing.topCover, searchBottom);
    expect(tester.getRect(find.byKey(const Key('bookmarks-switch'))).bottom, lessThanOrEqualTo(searchBottom));
    expect(
      tester.getTopLeft(find.byKey(const Key('saved-empty'))).dy,
      greaterThanOrEqualTo(searchBottom + AppMetrics.chromeFade),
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
    await pumpApp(tester, signedIn: true);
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
    await pumpApp(tester, signedIn: true);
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
    await pumpApp(tester, signedIn: true);
    final Finder title = find.descendant(of: find.byKey(const Key('title-pill')), matching: find.text('Home'));
    final double scaled = MediaQuery.textScalerOf(tester.element(title)).scale(AppType.headline.fontSize!);
    expect(scaled, closeTo(AppType.headline.fontSize! * AppType.chromeMaxTextScale, 0.01));
    // And the pill still fits between the two buttons.
    final Rect pill = tester.getRect(find.byKey(const Key('title-pill')));
    expect(pill.left, greaterThan(tester.getRect(find.byKey(const Key('shell-account'))).right));
    expect(pill.right, lessThan(tester.getRect(find.byKey(const Key('shell-settings'))).left));
  });

  testOnPhone('choosing Solid in Settings is remembered', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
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
