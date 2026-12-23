// The students' laptop frame (lib/core/router/student_frame.dart) and the pages laid out for it, pumped at every
// width a reviewer checks them at (1024, 1200, 1280, 1360 and 1440), in the way ratings_laptop_widths_test.dart does:
//
//   - the FRAME: from 1024 wide the rail is there and the phone's tab bar is not; at 1023 it is the other way round;
//     the rail is icons only below 1200 and shows its words from there; a page opened over the tabs keeps the rail,
//     arrives without the iPhone's slide, and is reached the same by a pasted address; the rail's lines take the
//     student where the tab bar and the header's buttons did; Tab reaches every line and shows the focus ring; the
//     rail turns the board's deep blue on Services; an admin gets no students' rail;
//   - the PAGES (Home, its search results, a row opened in full, a listing's page, the post form, Bookmarks, the
//     ratings about you, the sign-in screen and the wizard): each lays out with no overflow, the words it is built
//     from are not cut, a button is as wide as its words and sits by what it acts on, and a sheet is a dialog.
//
// The words are drawn in Roboto, the browser build's font (support/real_font.dart), so "cut" is what a reader sees.
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/router/student_frame.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_layout.dart';
import 'package:lcm/core/widgets/form_parts.dart';
import 'package:lcm/core/widgets/grouped_panel.dart';
import 'package:lcm/core/widgets/section_header.dart';
import 'package:lcm/core/widgets/student_desk.dart';
import 'package:lcm/features/account/presentation/account_screen.dart';
import 'package:lcm/features/auth/data/demo_sales.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/presentation/login_screen.dart';
import 'package:lcm/features/auth/presentation/onboarding/onboarding_draft.dart';
import 'package:lcm/features/bookmarks/presentation/bookmarks_screen.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/amount_sheet.dart';
import 'package:lcm/features/listings/presentation/filters_sheet.dart';
import 'package:lcm/features/listings/presentation/home_screen.dart';
import 'package:lcm/features/listings/presentation/listing_card.dart';
import 'package:lcm/features/listings/presentation/listing_detail_screen.dart';
import 'package:lcm/features/listings/presentation/listing_row_screen.dart';
import 'package:lcm/features/listings/presentation/post_listing_screen.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/messages/presentation/chats_screen.dart';
import 'package:lcm/features/settings/presentation/settings_screen.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';

/// The widths, each in a window 900 tall.
const List<double> widths = <double>[1024, 1200, 1280, 1360, 1440];

/// The rail's stops, in the order Tab visits them: the logo (it goes Home), its lines, then
/// the grip on its edge that hides it (2026-12-22).
const List<String> railKeys = <String>[
  'student-rail-home',
  'tab-home',
  'tab-services',
  'tab-bounties',
  'tab-chats',
  'tab-bookmarks',
  'shell-notifications',
  'shell-settings',
  'shell-account',
  'student-rail-grip',
];

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// The rail of the page in front, and the phone's tab bar.
Finder rail() => find.byKey(const Key('student-rail'));
Finder tabBar() => find.byKey(const Key('shell-tab-bar'));

/// Every text under [where] that ends cut ("…" or lines left out), as "label: words". (Not a box's own grey hint,
/// which is kept in the box, unseen, once something is typed in it.)
List<String> cutIn(Finder where, String label) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines &&
            e.findAncestorWidgetOfExactType<CupertinoTextField>() == null)
          '$label: ${(e.widget as RichText).text.toPlainText()}',
    ];

/// The cut words of the frame itself and of what the page in front is built from: the rail, the bar, the section
/// headings, the panels and the form's foot. (A card's own lines are the phone's and keep the phone's rules: its
/// small line of capitals gives way to a shorter one, and a ticket's title is one line by design.)
List<String> cutOnPage() => <String>[
      ...cutIn(rail(), 'rail'),
      ...cutIn(find.byType(DeskPageBar), 'bar'),
      ...cutIn(find.byType(SectionHeader), 'heading'),
      ...cutIn(find.byType(GroupedPanel), 'panel'),
      ...cutIn(find.byType(FormSubmitBar), 'foot'),
    ];

/// Signs in as [accountId] in a window [width] wide (900 tall) and lands on Home. The clock is the widget tests'
/// own (noon, 29 September 2026), at which the demo's auctions are still running; [later] moves it to the dashboards'
/// day (2 December 2026), which the demo's ratings are dated around.
Future<void> openStudent(
  WidgetTester tester,
  double width, {
  String accountId = demoStudentId,
  bool later = false,
}) async {
  await pumpApp(tester, sessionId: accountId, clock: later ? () => dashNow : null);
  await useWindow(tester, Size(width, 900));
}

/// Goes to [address] as a pasted link or a reload would: that page alone, nothing under it.
Future<void> landOn(WidgetTester tester, String address) async {
  containerOf(tester).read(appRouterProvider).go(address);
  await tester.pumpAndSettle();
}

/// The frame as it must be in a laptop-width window: the rail at the window's left edge, as wide as that width asks
/// for, and no tab bar; and nothing thrown while laying out.
void expectFramed(WidgetTester tester, double width, {String? reason}) {
  expect(tester.takeException(), isNull, reason: reason);
  expect(rail(), findsOneWidget, reason: reason);
  expect(tabBar(), findsNothing, reason: reason);
  final Rect railBox = tester.getRect(rail());
  expect(railBox.left, 0);
  expect(railBox.width, width >= AppDesk.railWideFrom ? AppDesk.railWide : AppDesk.railNarrow, reason: reason);
  expect(railBox.height, 900);
}

/// True when the keyboard is on the thing with [key] (or on something inside it).
bool keyboardOn(WidgetTester tester, String key) {
  final BuildContext? at = FocusManager.instance.primaryFocus?.context;
  if (at is! Element) return false;
  final Element target = tester.element(find.byKey(Key(key)));
  if (identical(at, target)) return true;
  bool inside = false;
  at.visitAncestorElements((Element e) {
    inside = identical(e, target);
    return !inside;
  });
  return inside;
}

/// True when the thing with [key] draws the focus ring.
bool ringShows(WidgetTester tester, String key) => find
    .descendant(of: find.byKey(Key(key)), matching: find.byType(CustomPaint))
    .evaluate()
    .map((Element e) => (e.widget as CustomPaint).foregroundPainter)
    .whereType<DeskFocusRing>()
    .any((DeskFocusRing ring) => ring.show);

/// Which spot the rail in front marks as where you are.
RailSpot? marked(WidgetTester tester) => tester.widget<StudentRail>(rail()).selected;

void main() {
  setUpAll(loadRealFont);
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  group('the frame', () {
    testOnDesktop('at 1023 wide the phone layout is used: the tab bar, no rail', (WidgetTester tester) async {
      await openStudent(tester, 1023);
      expect(tester.takeException(), isNull);
      expect(tabBar(), findsOneWidget);
      expect(rail(), findsNothing);
      expect(find.byKey(const Key('title-pill')), findsOneWidget);
      // A page opened over the tabs is the phone's too: the iPhone's sliding route, and no rail.
      await openAddress(tester, RoutePaths.listing('t1'));
      expect(rail(), findsNothing);
      final ModalRoute<Object?> route = ModalRoute.of(tester.element(find.byType(ListingDetailScreen)))!;
      expect(route, isA<CupertinoRouteTransitionMixin<Object?>>());
      expect(find.byKey(const Key('detail-action-bar')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final double width in widths) {
      testOnDesktop('at $width wide the rail takes the place of the header and the tab bar, on every tab', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, width);
        expectFramed(tester, width);
        expect(marked(tester), RailSpot.home);
        // Its words from 1200 up; below that icons, each with its word in a tooltip.
        final bool wide = width >= AppDesk.railWideFrom;
        for (final RailSpot spot in RailSpot.values) {
          final Finder line = find.byKey(StudentRail.keyOf(spot));
          expect(line, findsOneWidget, reason: spot.label);
          expect(find.descendant(of: line, matching: find.text(spot.label)), wide ? findsOneWidget : findsNothing);
          expect(
            find.descendant(of: line, matching: find.byTooltip(spot.label, skipOffstage: false)),
            wide ? findsNothing : findsWidgets,
            reason: '${spot.label} tooltip',
          );
        }
        // The unread count on Chats is the tab bar's own.
        final int unread = containerOf(tester).read(chatsTabCountProvider);
        expect(find.byKey(const Key('rail-count-chats')), unread > 0 ? findsOneWidget : findsNothing);
        // Each tab's line shows that tab, marks itself, and names the page on its bar.
        const Map<String, (RailSpot, String)> tabs = <String, (RailSpot, String)>{
          'tab-services': (RailSpot.services, 'Service Hub'),
          'tab-bounties': (RailSpot.bounties, 'Bounty Board'),
          'tab-chats': (RailSpot.chats, 'Chat Archives'),
          'tab-bookmarks': (RailSpot.bookmarks, 'Bookmarks'),
          'tab-home': (RailSpot.home, 'Home'),
        };
        for (final MapEntry<String, (RailSpot, String)> tab in tabs.entries) {
          await tester.tap(find.byKey(Key(tab.key)));
          await tester.pumpAndSettle();
          expectFramed(tester, width, reason: tab.key);
          expect(marked(tester), tab.value.$1);
          expect(titlePill(tab.value.$2).hitTestable(), findsOneWidget, reason: tab.key);
          expect(cutIn(rail(), 'rail'), isEmpty);
          expect(cutIn(find.byType(DeskPageBar), 'bar'), isEmpty);
        }
      });
    }

    testOnDesktop('on Services and Bounties the rail turns the board\'s deep blue, its pill white', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, 1280);
      Color ground() {
        final Container box = tester.widget<Container>(find.descendant(of: rail(), matching: find.byType(Container)).first);
        return (box.decoration! as BoxDecoration).color!;
      }
      expect(ground(), AppColors.surface);
      await tester.tap(find.byKey(const Key('tab-services')));
      await tester.pumpAndSettle();
      expect(ground(), AppGlassTints.solidBoard);
      expect(tester.widget<StudentRail>(rail()).boardAmount, 1);
      await tester.tap(find.byKey(const Key('tab-home')));
      await tester.pumpAndSettle();
      expect(ground(), AppColors.surface);
    });

    testOnDesktop('a page opened over the tabs keeps the rail, fades in instead of sliding, and Back leaves it', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, 1280);
      await tester.tap(find.byKey(Key('card-history-${firstCardId(tester, 'history')}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // Part-way in: not the iPhone's sliding route, and no picture flying across.
      final ModalRoute<Object?> route = ModalRoute.of(tester.element(find.byType(ListingDetailScreen)))!;
      expect(route, isNot(isA<CupertinoRouteTransitionMixin<Object?>>()));
      expect(route.transitionDuration, AppMotion.fade);
      await tester.pumpAndSettle();
      expectFramed(tester, 1280);
      expect(marked(tester), RailSpot.home);
      expect(titlePill('Listing'), findsOneWidget);
      expect(find.byKey(const Key('page-back')), findsOneWidget);
      // Another page over it (Account, from the rail's foot): the rail again, marking Account.
      await tester.tap(find.byKey(const Key('shell-account')));
      await tester.pumpAndSettle();
      expect(find.byType(AccountScreen), findsOneWidget);
      expectFramed(tester, 1280);
      expect(marked(tester), RailSpot.account);
      // Already there: the line does nothing more.
      await tester.tap(find.byKey(const Key('shell-account')));
      await tester.pumpAndSettle();
      expect(find.byType(AccountScreen), findsOneWidget);
      // Back, twice: the listing, then Home.
      await tester.tap(find.byKey(const Key('page-back')));
      await tester.pumpAndSettle();
      expect(find.byType(ListingDetailScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('page-back')));
      await tester.pumpAndSettle();
      expect(find.byType(ListingDetailScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expectFramed(tester, 1280);
    });

    testOnDesktop('from a page opened over the tabs, a tab\'s line goes back to the tabs on that tab', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, 1280);
      await openAddress(tester, RoutePaths.account);
      await openAddress(tester, RoutePaths.settings);
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(marked(tester), RailSpot.settings);
      await tester.tap(find.byKey(const Key('tab-chats')));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsNothing);
      expect(find.byType(AccountScreen), findsNothing);
      expect(find.byType(ChatsScreen), findsOneWidget);
      expectFramed(tester, 1280);
      expect(marked(tester), RailSpot.chats);
    });

    testOnDesktop('a pasted address (or a reload) shows that page in the frame, and Back goes Home', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, 1280);
      const Map<String, RailSpot> pages = <String, RailSpot>{
        '/listing/t1': RailSpot.home,
        '/listings/row/auctions': RailSpot.home,
        '/post': RailSpot.home,
        '/account': RailSpot.account,
        '/account/ratings': RailSpot.account,
        '/settings': RailSpot.settings,
        '/notifications': RailSpot.notifications,
        '/chats/chat-1': RailSpot.chats,
        '/service/new': RailSpot.services,
        '/bounty/new': RailSpot.bounties,
      };
      for (final MapEntry<String, RailSpot> page in pages.entries) {
        await landOn(tester, page.key);
        expectFramed(tester, 1280, reason: page.key);
        expect(marked(tester), page.value, reason: page.key);
      }
      // The pages not yet laid out for the laptop sit in the frame too, at its narrowest and widest, with nothing
      // overflowing.
      for (final double width in <double>[1024, 1440]) {
        await useWindow(tester, Size(width, 900));
        for (final String address in pages.keys) {
          await landOn(tester, address);
          expectFramed(tester, width, reason: '$address at $width');
        }
      }
      await useWindow(tester, const Size(1280, 900));
      // A service's page and a Looking For post open over the dimmed board: the rail is in the board's blue.
      for (final String address in <String>['/service/b01', '/bounty/lf-1']) {
        await landOn(tester, address);
        expectFramed(tester, 1280, reason: address);
        expect(tester.widget<StudentRail>(rail()).boardAmount, 1, reason: address);
      }
      await landOn(tester, '/listing/t1');
      await tester.tap(find.byKey(const Key('page-back')));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expectFramed(tester, 1280);
    });

    testOnDesktop('Tab reaches every line of the rail, in order, with the focus ring; Enter goes there', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, 1280);
      Future<void> tab() async {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }

      // The rail comes first on every laptop page, Home too: the first Tab is on its first line. (A tab's page is a
      // page stack of its own inside the frame, which holds the keyboard when it opens, so on Home the rail had come
      // after all of Home's content: after hundreds of presses on a full Home. Browser run of 2026-12-17.)
      await tab();
      expect(keyboardOn(tester, railKeys.first), isTrue, reason: 'the first Tab is on the rail');
      final List<String> visited = <String>[];
      for (int i = 0; i < railKeys.length; i++) {
        if (i > 0) await tab();
        final String on = railKeys.firstWhere((String key) => keyboardOn(tester, key), orElse: () => 'elsewhere');
        visited.add(on);
        expect(on, isNot('elsewhere'));
        expect(ringShows(tester, on), isTrue, reason: on);
      }
      expect(visited, railKeys);
      // After the rail, the page: Home's bar first (its search box).
      await tab();
      expect(keyboardOn(tester, 'home-search-field'), isTrue, reason: 'after the rail, the page\'s bar');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tab();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(keyboardOn(tester, railKeys.last), isTrue, reason: 'Shift+Tab goes back to the rail');
      // Back up to Chats (Shift+Tab: Account, Settings, the bell, Bookmarks, Chats) and Enter.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      for (int i = 0; i < 5; i++) {
        await tab();
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(keyboardOn(tester, 'tab-chats'), isTrue);
      expect(ringShows(tester, 'tab-chats'), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(marked(tester), RailSpot.chats);
      expect(titlePill('Chat Archives').hitTestable(), findsOneWidget);
    });

    testOnDesktop('on a page opened over the tabs Tab reaches the rail too, and on the board its ring is the flame', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, 1280);
      await openAddress(tester, RoutePaths.listing('t1'));
      // The logo comes first.
      for (int i = 0; i < 2; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }
      expect(keyboardOn(tester, 'tab-home'), isTrue);
      expect(ringShows(tester, 'tab-home'), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(keyboardOn(tester, 'tab-services'), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(find.byType(ListingDetailScreen), findsNothing);
      expect(marked(tester), RailSpot.services);
      // Bright blue would not show on the board's deep blue.
      final DeskPressable line = tester.widget<DeskPressable>(find.byKey(const Key('tab-services')));
      expect(line.ringColour, AppColors.brandFlame);
    });

    testOnDesktop('an admin gets no students\' rail on the pages they share with students', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoStaffId, clock: () => dashNow);
      await useWindow(tester, const Size(1280, 900));
      await openAddress(tester, RoutePaths.settings);
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(rail(), findsNothing);
      expect(find.byType(StudentDesk), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testOnDesktop('dragging the window across the laptop width keeps the page and what was typed in it', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, 1280);
      await openAddress(tester, RoutePaths.postListing);
      await tester.enterText(find.byKey(const Key('post-title')), 'Desk lamp');
      await tester.pumpAndSettle();
      await useWindow(tester, const Size(900, 900));
      expect(rail(), findsNothing);
      expect(find.byType(PostListingScreen), findsOneWidget);
      expect(typedIn(tester, 'post-title'), 'Desk lamp');
      await useWindow(tester, const Size(1280, 900));
      expectFramed(tester, 1280);
      expect(typedIn(tester, 'post-title'), 'Desk lamp');
    });
  });

  for (final double width in widths) {
    group('at $width wide', () {
      testOnDesktop('Home: the bar, the category chips and each row as one line of cards that fit', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, width);
        expectFramed(tester, width);
        expect(cutOnPage(), isEmpty);
        final Rect room = tester.getRect(find.byType(StudentDeskPage));
        // The bar: the search box no wider than its limit, the filters beside it, Post at the far end, as wide as
        // its words. No round "+", no glass search row.
        final Rect search = tester.getRect(find.byKey(const Key('home-search-field')));
        final Rect filters = tester.getRect(find.byKey(const Key('home-filters')));
        final Rect post = tester.getRect(find.byKey(const Key('shell-post')));
        expect(search.width, lessThanOrEqualTo(480));
        expect(search.width, greaterThanOrEqualTo(280));
        expect(filters.left - search.right, 8);
        expect(post.width, lessThan(170));
        expect(tester.widget(find.byKey(const Key('shell-post'))), isA<DeskButton>());
        expect(room.right - post.right, lessThanOrEqualTo(AppDesk.gutterRoomy));
        expect(find.byKey(const Key('home-search-button')), findsNothing);
        // The chips: every category, inside the room.
        final Rect chips = tester.getRect(find.byKey(const Key('home-categories')));
        expect(chips.left, greaterThanOrEqualTo(room.left + AppDesk.gutter));
        expect(chips.right, lessThanOrEqualTo(room.right - AppDesk.gutter));
        // The first row: its cards side by side, all inside the room, evenly wide, none scrolling off the edge.
        final List<Rect> cards = <Rect>[
          for (final Element e in find
              .descendant(of: find.byKey(const Key('home-row-history')), matching: find.byType(ListingCard))
              .evaluate())
            tester.getRect(find.byWidget(e.widget)),
        ]..sort((Rect a, Rect b) => a.left.compareTo(b.left));
        expect(cards.length, greaterThanOrEqualTo(3));
        expect(cards.first.left, closeTo(room.left + (width >= AppDesk.gutterRoomyFrom ? 32 : 24), 0.5));
        expect(cards.last.right, lessThanOrEqualTo(room.right - AppDesk.gutter + 0.5));
        for (final Rect card in cards) {
          expect(card.top, cards.first.top);
          expect(card.width, closeTo(cards.first.width, 0.01));
        }
        // No wider than the frame's widest, in the middle of the room beyond it.
        expect(cards.last.right - cards.first.left, lessThanOrEqualTo(AppDesk.maxContent));
      });

      testOnDesktop('Home\'s search: the results in a grid of columns, the filters as a dialog', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, width);
        await typeIn(tester, 'home-search-field', 'desk');
        expectFramed(tester, width);
        expect(find.byKey(const Key('results-count')), findsOneWidget);
        expect(cutIn(find.byKey(const Key('results-count')), 'count'), isEmpty);
        final List<Rect> cards = <Rect>[
          for (final Element e in find.byType(ListingCard).evaluate()) tester.getRect(find.byWidget(e.widget)),
        ];
        expect(cards, isNotEmpty);
        // Four columns or five, never the phone's two.
        final Rect room = tester.getRect(find.byType(StudentDeskPage));
        final double inner = room.width - 2 * (width >= AppDesk.gutterRoomyFrom ? 32 : 24);
        final int columns = ((inner + 20) / (cards.first.width + 20)).round();
        expect(columns, inInclusiveRange(4, 6));
        expect(cards.first.width, inInclusiveRange(200, 260));
        // The small "x" in the box leaves the search (the phone's back arrow).
        await tester.tap(find.byKey(const Key('home-search-back')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('results-count')), findsNothing);
        // The filters: a dialog in the middle of the window, its button as wide as its words.
        await tester.tap(find.byKey(const Key('home-filters')));
        await tester.pumpAndSettle();
        expect(find.byType(FiltersSheet), findsOneWidget);
        expect(find.ancestor(of: find.byType(FiltersSheet), matching: find.byType(DashDesktop)), findsOneWidget);
        final Rect dialog = tester.getRect(find.byType(FiltersSheet));
        expect(dialog.center.dx, closeTo(width / 2, 1));
        // Its own width: two columns of chips (student_laptop_listings_review_test.dart checks the columns).
        expect(dialog.width, lessThanOrEqualTo(FiltersSheet.dialogWidth));
        expect(dialog.width, greaterThan(AppDesk.dialogWidth + 2 * AppDesk.dialogPadding));
        expect(tester.widget(find.byKey(const Key('filters-show'))), isA<DeskButton>());
        expect(tester.getSize(find.byKey(const Key('filters-show'))).width, lessThan(260));
        expect(tester.takeException(), isNull);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.byType(FiltersSheet), findsNothing);
      });

      testOnDesktop('a row opened in full: its whole title on the bar, a grid of cards; tickets side by side', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, width);
        await openAddress(tester, RoutePaths.listingRow('major'));
        expectFramed(tester, width);
        expect(find.byType(ListingRowScreen), findsOneWidget);
        expect(titlePill('Recommended based on major'), findsOneWidget);
        expect(cutOnPage(), isEmpty);
        final Rect first = tester.getRect(find.byType(ListingCard).first);
        expect(first.width, inInclusiveRange(200, 260));
        await openAddress(tester, RoutePaths.listingRow('auctions'));
        expectFramed(tester, width);
        expect(titlePill('Bids ending soon'), findsOneWidget);
        final List<Rect> tickets = <Rect>[
          for (final Element e in find.byType(ListingCard).evaluate()) tester.getRect(find.byWidget(e.widget)),
        ];
        expect(tickets.length, greaterThan(2));
        expect(tickets[1].top, tickets[0].top, reason: 'side by side');
        expect(tickets[0].width, inInclusiveRange(320, 460));
      });

      testOnDesktop('a listing\'s page: two columns, the actions under the price as wide as their words', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, width);
        await openAddress(tester, RoutePaths.listing('t1'));
        expectFramed(tester, width);
        expect(cutOnPage(), isEmpty);
        final Rect picture = tester.getRect(find.byKey(const Key('detail-tile')));
        final Rect title = tester.getRect(find.byKey(const Key('detail-title')));
        final Rect price = tester.getRect(find.byKey(const Key('detail-price')));
        final Rect message = tester.getRect(find.byKey(const Key('detail-message')));
        final Rect offer = tester.getRect(find.byKey(const Key('detail-offer')));
        final Rect seller = tester.getRect(find.byKey(const Key('detail-seller')));
        // The picture on the left at a sensible size, the words on the right of it.
        expect(picture.right, lessThan(title.left));
        expect(picture.width, inInclusiveRange(380, 660));
        expect(picture.height, lessThanOrEqualTo(480));
        expect(title.top, lessThan(picture.bottom));
        // The buttons: right under the price they act on, in line with it, each as wide as its words.
        expect(message.top, greaterThan(price.bottom));
        expect(message.top - price.bottom, lessThan(40));
        expect(message.left, price.left);
        expect(message.width, lessThan(200));
        expect(offer.width, lessThan(160));
        expect(offer.top, message.top);
        expect(tester.widget(find.byKey(const Key('detail-message'))), isA<DeskButton>());
        expect(seller.top, greaterThan(message.bottom));
        // No floating capsule, no glass buttons on the picture.
        expect(find.byKey(const Key('detail-save')), findsOneWidget);
        expect(tester.widget(find.byKey(const Key('detail-save'))), isA<DeskButton>());
        // The whole of it no wider than the page's two columns, from the room's left margin, where the page's title
        // starts (the review of 2026-12-15, item 4: one left edge; it used to sit in the middle of the room).
        final Rect room = tester.getRect(find.byType(StudentDeskPage));
        expect(seller.right - picture.left, lessThanOrEqualTo(1120));
        expect(picture.left - room.left, closeTo(width >= AppDesk.gutterRoomyFrom ? 32 : 24, 1.5));
        expect(picture.left, closeTo(tester.getRect(find.byKey(const Key('title-pill'))).left, 1.5));
        // "Make offer" is a dialog, with Cancel and the amount side by side.
        await tester.tap(find.byKey(const Key('detail-offer')));
        await tester.pumpAndSettle();
        expect(find.byType(AmountSheet), findsOneWidget);
        expect(find.ancestor(of: find.byType(AmountSheet), matching: find.byType(DashDesktop)), findsOneWidget);
        expect(tester.getRect(find.byType(AmountSheet)).center.dx, closeTo(width / 2, 1));
        expect(tester.widget(find.byKey(const Key('amount-confirm'))), isA<DeskButton>());
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const Key('amount-cancel')));
        await tester.pumpAndSettle();
        expect(find.byType(AmountSheet), findsNothing);
        // "Message seller" is a dialog too.
        await tester.tap(find.byKey(const Key('detail-message')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('message-box')), findsOneWidget);
        expect(tester.widget(find.byKey(const Key('message-send'))), isA<DeskButton>());
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const Key('message-cancel')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('message-box')), findsNothing);
      });

      testOnDesktop('a listing\'s page: an auction\'s panel and bid, the seller\'s own, and a deleted one', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, width);
        // An auction: the panel between the price and the buttons, "Place bid" the solid one.
        await openAddress(tester, RoutePaths.listing('p1'));
        expectFramed(tester, width);
        expect(cutOnPage(), isEmpty);
        final Rect countdown = tester.getRect(find.byKey(const Key('detail-countdown')));
        final Rect bid = tester.getRect(find.byKey(const Key('detail-bid')));
        expect(countdown.top, greaterThan(tester.getRect(find.byKey(const Key('detail-price'))).bottom));
        expect(bid.top, greaterThan(countdown.bottom));
        expect(bid.width, lessThan(160));
        expect(tester.widget<DeskButton>(find.byKey(const Key('detail-bid'))).kind, DeskButtonKind.filled);
        // The student's own listing: no buttons, the line that says so.
        await landOn(tester, RoutePaths.listing(demoShelfListingId));
        expectFramed(tester, width);
        expect(find.text('This is your listing'), findsOneWidget);
        expect(find.byKey(const Key('detail-message')), findsNothing);
        // A deleted listing the student bought: the grey box, no buttons, the buyer's banner in view.
        await landOn(tester, RoutePaths.listing(demoBoughtListingId));
        expectFramed(tester, width);
        expect(cutOnPage(), isEmpty);
        expect(find.byKey(const Key('detail-unavailable')), findsOneWidget);
        expect(find.byKey(const Key('detail-action-bar')), findsNothing);
        final Rect banner = tester.getRect(find.byKey(const Key('detail-bought')));
        expect(banner.bottom, lessThanOrEqualTo(900));
        expect(banner.left, tester.getRect(find.byKey(const Key('detail-unavailable'))).left);
      });

      testOnDesktop('the post form: the fields and the preview side by side, the button as wide as its words', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, width);
        await openAddress(tester, RoutePaths.postListing);
        expectFramed(tester, width);
        expect(titlePill('New listing'), findsOneWidget);
        expect(cutOnPage(), isEmpty);
        final Rect title = tester.getRect(find.byKey(const Key('post-title')));
        final Rect preview = tester.getRect(find.byKey(const Key('post-preview')));
        final Rect submit = tester.getRect(find.byKey(const Key('post-submit')));
        final Rect missing = tester.getRect(find.byKey(const Key('post-missing')));
        // The fields no wider than a form reads well at; the preview beside them, not above.
        expect(title.width, lessThanOrEqualTo(AppDesk.readingWidth));
        expect(preview.left, greaterThan(title.right));
        expect(preview.top, lessThan(title.bottom));
        // The foot: the sentence, then the button at the right, as wide as its words, staying put.
        expect(tester.widget(find.byKey(const Key('post-submit'))), isA<DeskButton>());
        expect(submit.width, lessThan(180));
        expect(missing.right, lessThan(submit.left));
        expect(submit.bottom, lessThanOrEqualTo(900));
        expect(submit.bottom, greaterThan(900 - 40));
        expect(tester.getSize(find.byKey(const Key('post-sale-kind'))).width, lessThanOrEqualTo(360));
        // The back control is the phone's Cancel.
        expect(find.byKey(const Key('post-cancel')), findsOneWidget);
        // Pressed with nothing filled in: the red sentences, the form still laid out.
        await tester.tap(find.byKey(const Key('post-submit')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('post-error-title')), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(cutOnPage(), isEmpty);
        // An auction's fields, and editing: "Delete listing" on the bar.
        await tester.tap(find.text('Auction'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('post-increase'), skipOffstage: false), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const Key('post-cancel')));
        await tester.pumpAndSettle();
        // Auction was chosen: leaving asks first (core/widgets/discard_changes.dart).
        await tester.tap(find.byKey(const Key('discard-confirm')));
        await tester.pumpAndSettle();
        expect(find.byType(PostListingScreen), findsNothing);
        await openAddress(tester, RoutePaths.editListing(demoShelfListingId));
        expectFramed(tester, width);
        expect(titlePill('Edit listing'), findsOneWidget);
        expect(tester.widget(find.byKey(const Key('post-delete'))), isA<DeskButton>());
        expect(tester.getSize(find.byKey(const Key('post-delete'))).width, lessThan(180));
        expect(cutOnPage(), isEmpty);
      });

      testOnDesktop('Bookmarks: the switch and the sort on one line, tickets side by side, a grid of cards', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, width);
        final SavedListingIds saved = containerOf(tester).read(savedListingIdsProvider.notifier);
        for (final String id in <String>['t1', 't12', 'c4', 'p1', 'e1', 'e2', 'h1', 'h2', 'c1']) {
          if (!saved.isSaved(id)) saved.toggle(id);
        }
        await tester.tap(find.byKey(const Key('tab-bookmarks')));
        await tester.pumpAndSettle();
        expectFramed(tester, width);
        expect(find.byType(BookmarksScreen), findsOneWidget);
        expect(cutOnPage(), isEmpty);
        expect(cutIn(find.byKey(const Key('bookmarks-switch')), 'switch'), isEmpty);
        expect(cutIn(find.byKey(const Key('saved-sort')), 'sort'), isEmpty);
        final Rect switcher = tester.getRect(find.byKey(const Key('bookmarks-switch')));
        final Rect sort = tester.getRect(find.byKey(const Key('saved-sort')));
        final Rect room = tester.getRect(find.byType(StudentDeskPage));
        // Each as wide as its words, on one line, at the two ends of the room.
        expect(tester.widget(find.byKey(const Key('bookmarks-switch'))), isA<DeskSegmented>());
        expect(switcher.width, lessThan(200));
        expect(sort.width, lessThan(280));
        expect(switcher.center.dy, closeTo(sort.center.dy, 0.5));
        expect(switcher.left - room.left, lessThanOrEqualTo(AppDesk.gutterRoomy));
        expect(room.right - sort.right, lessThanOrEqualTo(AppDesk.gutterRoomy));
        // The watched auctions side by side, then the rest in columns.
        final List<Rect> tickets = <Rect>[
          for (final Element e in find.byType(ListingCard).evaluate())
            if ((e.widget as ListingCard).shape == CardShape.ticket) tester.getRect(find.byWidget(e.widget)),
        ];
        expect(tickets.length, greaterThanOrEqualTo(2));
        expect(tickets[1].top, tickets[0].top);
        // The sort still sorts.
        await tester.tap(find.byKey(const Key('saved-sort-price')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        // The Services tab: the same switch in the same place.
        await tester.tap(find.byKey(const Key('bookmarks-tab-services')));
        await tester.pumpAndSettle();
        expectFramed(tester, width);
        expect(tester.getRect(find.byKey(const Key('bookmarks-switch'))), switcher);
        await tester.tap(find.byKey(const Key('bookmarks-tab-items')));
        await tester.pumpAndSettle();
        // With nothing bookmarked: the one message, in the middle of the room.
        for (final String id in saved.state.toList()) {
          saved.toggle(id);
        }
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('saved-empty')), findsOneWidget);
        expect(tester.getRect(find.byKey(const Key('saved-empty'))).center.dx, closeTo(room.center.dx, 1));
        expect(tester.takeException(), isNull);
        await toastGone(tester);
      });

      testOnDesktop('"Ratings about you": the frame\'s bar and margins, its table inside the room', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, width, accountId: demoOwnerId, later: true);
        await openAddress(tester, RoutePaths.myRatings);
        expectFramed(tester, width);
        expect(marked(tester), RailSpot.account);
        expect(titlePill('Ratings about you'), findsOneWidget);
        expect(cutOnPage(), isEmpty);
        final Rect room = tester.getRect(find.byType(StudentDeskPage));
        final Rect table = tester.getRect(keyed('my-ratings-table'));
        final Rect summary = tester.getRect(keyed('my-ratings-summary'));
        final double margin = width >= AppDesk.gutterRoomyFrom ? AppDesk.gutterRoomy : AppDesk.gutter;
        expect(table.right, closeTo(room.right - margin, 0.5));
        expect(summary.left, greaterThanOrEqualTo(room.left + margin));
        expect(table.left, greaterThanOrEqualTo(room.left + margin - 0.5));
      });

      testOnDesktop('the sign-in screen and the wizard: a card of a card\'s width in the middle, no rail', (
        WidgetTester tester,
      ) async {
        await pumpApp(tester);
        await useWindow(tester, Size(width, 900));
        expect(tester.takeException(), isNull);
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(rail(), findsNothing);
        final Rect card = tester.getRect(find.byKey(const Key('sign-in-card')));
        final Rect pictures = tester.getRect(find.byKey(const Key('sign-in-pictures')));
        expect(card.width, 420);
        expect(pictures.right, lessThanOrEqualTo(card.left));
        // The group in the middle of the window, the card whole on the screen.
        expect((pictures.left + card.right) / 2, closeTo(width / 2, 1));
        expect(card.top, greaterThanOrEqualTo(0));
        expect(card.bottom, lessThanOrEqualTo(900));
        expect(tester.getSize(find.byKey(const Key('login-submit'))).width, lessThanOrEqualTo(420));
        expect(cutIn(find.byKey(const Key('sign-in-card')), 'card'), isEmpty);
        // The demo accounts: a dialog.
        await tester.tap(find.byKey(const Key('login-demo')));
        await tester.pumpAndSettle();
        expect(find.byType(DashDesktop), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        // The wizard's first step: one column, Continue under the card and as wide as its word.
        await tester.tap(find.byKey(const Key('login-create')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(rail(), findsNothing);
        final Rect step = tester.getRect(find.byKey(const Key('onboarding-card')));
        final Rect go = tester.getRect(find.byKey(const Key('onboarding-continue')));
        expect(find.text('STEP 1 OF ${OnboardingStep.inOrder.length}'), findsOneWidget);
        expect(step.width, lessThanOrEqualTo(560));
        expect(step.center.dx, closeTo(width / 2, 1));
        expect(go.width, lessThan(200));
        expect(go.top, greaterThan(step.bottom));
        expect(go.top - step.bottom, lessThan(40));
        expect(go.right, closeTo(step.right, 0.5));
        expect(cutIn(find.byKey(const Key('onboarding-card')), 'step'), isEmpty);
      });
    });
  }

  testOnDesktop('Home\'s recent searches drop down under the search box while it is in use and empty', (
    WidgetTester tester,
  ) async {
    await openStudent(tester, 1280);
    await typeIn(tester, 'home-search-field', 'lamp');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-search-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-recent')), findsNothing, reason: 'not while the box is left alone');
    await tester.tap(find.byKey(const Key('home-search-field')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-recent')), findsOneWidget);
    final Rect box = tester.getRect(find.byKey(const Key('home-search-field')));
    final Rect list = tester.getRect(find.byKey(const Key('home-recent')));
    expect(list.top, closeTo(box.bottom + 4, 0.5));
    expect(list.left, box.left);
    expect(list.width, box.width);
    // The rows stay under it: Home is not swapped for a list, as it is on the phone.
    expect(find.byKey(const Key('home-row-history')), findsOneWidget);
    // A click on one runs that search.
    await tester.tap(find.byKey(const Key('recent-lamp')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-recent')), findsNothing);
    expect(find.byKey(const Key('results-count')), findsOneWidget);
    expect(typedIn(tester, 'home-search-field'), 'lamp');
    expect(tester.takeException(), isNull);
  });

  testOnDesktop('a recent search and "Clear" answer a mouse button held as long as a person holds it', (
    WidgetTester tester,
  ) async {
    // The list is there only while the box has the keyboard. A press that took the keyboard closed the list before
    // the button came up, and nothing happened.
    Future<void> click(Finder target) async {
      final TestGesture mouse = await tester.startGesture(tester.getCenter(target), kind: PointerDeviceKind.mouse);
      await tester.pump(const Duration(milliseconds: 90));
      await tester.pump(const Duration(milliseconds: 90));
      await mouse.up();
      await tester.pumpAndSettle();
      await mouse.removePointer();
    }

    await openStudent(tester, 1280);
    containerOf(tester).read(recentSearchesProvider.notifier).record('lamp');
    await tester.tap(find.byKey(const Key('home-search-field')));
    await tester.pumpAndSettle();
    await click(find.byKey(const Key('recent-lamp')));
    expect(typedIn(tester, 'home-search-field'), 'lamp');
    expect(find.byKey(const Key('results-count')), findsOneWidget);
    await tester.tap(find.byKey(const Key('home-search-back')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-search-field')));
    await tester.pumpAndSettle();
    await click(find.descendant(of: find.byKey(const Key('home-recent')), matching: find.text('Clear')));
    expect(containerOf(tester).read(recentSearchesProvider), isEmpty);
    expect(find.byKey(const Key('home-recent')), findsNothing);
  });

  testOnDesktop('the recent searches open without moving the search box in what a screen reader reads', (
    WidgetTester tester,
  ) async {
    // In a browser, a box whose place in that tree changes loses the keyboard: after one search, clicking the box
    // opened this list, the page was regrouped to fit it, and every letter typed was lost.
    final SemanticsHandle reader = tester.ensureSemantics();
    await openStudent(tester, 1280);
    containerOf(tester).read(recentSearchesProvider.notifier).record('lamp');
    await tester.pumpAndSettle();
    final Finder box = find.byKey(const Key('home-search-field'));
    List<int> place() {
      final List<int> ids = <int>[];
      SemanticsNode? node = tester.getSemantics(find.descendant(of: box, matching: find.byType(EditableText)));
      while (node != null) {
        ids.add(node.id);
        node = node.parent;
      }
      return ids;
    }

    final List<int> before = place();
    await tester.tap(box);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-recent')), findsOneWidget);
    expect(find.bySemanticsLabel('Clear recent searches'), findsOneWidget, reason: 'the list is read too');
    expect(place(), before, reason: 'the list opened');
    await typeIn(tester, 'home-search-field', 'l');
    expect(find.byKey(const Key('home-recent')), findsNothing);
    expect(place(), before, reason: 'the list closed at the first letter');
    reader.dispose();
  });

  testOnDesktop('a category chip on Home narrows it to that category, and again takes it off', (
    WidgetTester tester,
  ) async {
    await openStudent(tester, 1280);
    await tester.tap(find.byKey(const Key('browse-electronics')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('results-count')), findsOneWidget);
    expect(containerOf(tester).read(listingFiltersProvider).categories, <String>{'electronics'});
    expect(tester.widget<DeskButton>(find.byKey(const Key('home-filters'))).label, 'Filters · 1');
    await tester.tap(find.byKey(const Key('browse-electronics')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('results-count')), findsNothing);
    expect(find.byKey(const Key('home-row-history')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// The id of the first card of Home's row [rowId].
String firstCardId(WidgetTester tester, String rowId) {
  final ListingCard card = tester.widget<ListingCard>(
    find.descendant(of: find.byKey(Key('home-row-$rowId')), matching: find.byType(ListingCard)).first,
  );
  return card.listing.id;
}
