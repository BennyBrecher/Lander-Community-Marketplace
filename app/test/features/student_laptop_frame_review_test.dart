// The students' laptop frame after a reviewer drove it in a real browser (2026-12-15). Each test here reproduces one
// of the reviewer's findings, by the reviewer's number, and failed before the fix:
//
//   1   Tab visits only what is on screen: never a control of a tab that is not showing;
//   2   the address follows every page opened over another (a card, See all, the form, Account, a service's page), a
//       reload stays on it, the browser's Back and Forward walk the pages, and so it is in a phone-sized window;
//   3   the three lines at the rail's foot switch: one never stacks on another;
//   10  the mouse wheel scrolls a page from anywhere in its room, the margins beside a narrow column included;
//   11  the rail keeps marking the place a page was opened from, and (C) has the page's own colours;
//   12  in the narrow rail a line's tooltip opens beside the rail, not over the next line;
//   15  the rail calls each tab what its page calls itself;
//   17  a toast rests in one place on every laptop page (A: dark, so it shows on white paper; B: in the middle of the
//       page's room, not of the window), and the new-message card sits where no page has a control, clear of a toast;
//   18  the back control and the title are in the same place on every page, whatever the width of its content;
//   25  the browser's tab names the page.
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/app_shell.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/router/student_frame.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/student_desk.dart';
import 'package:lcm/core/widgets/toast.dart';
import 'package:lcm/features/account/presentation/account_screen.dart';
import 'package:lcm/features/auth/data/demo_sales.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/bookmarks/presentation/bookmarks_screen.dart';
import 'package:lcm/features/businesses/presentation/business_flyer.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/home_screen.dart';
import 'package:lcm/features/listings/presentation/listing_card.dart';
import 'package:lcm/features/listings/presentation/listing_detail_screen.dart';
import 'package:lcm/features/listings/presentation/listing_row_screen.dart';
import 'package:lcm/features/listings/presentation/post_listing_screen.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/messages/presentation/conversation_screen.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/notifications/presentation/notifications_screen.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';
import 'package:lcm/features/settings/presentation/settings_screen.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// The rail of the page in front.
Finder rail() => find.byKey(const Key('student-rail'));

GoRouter routerOf(WidgetTester tester) => containerOf(tester).read(appRouterProvider);

/// What the browser's address bar shows: the address the router hands the browser for the pages now open.
String addressBar(WidgetTester tester) {
  final GoRouter router = routerOf(tester);
  return router.routeInformationParser.restoreRouteInformation(router.routerDelegate.currentConfiguration)!.uri
      .toString();
}

/// How many pages are open, one over another (the tabs count as one).
int pagesOpen(WidgetTester tester) => routerOf(tester).routerDelegate.currentConfiguration.matches.length;

/// Which spot the rail in front marks, and whether it is in the board's colours.
RailSpot? marked(WidgetTester tester) => tester.widget<StudentRail>(rail().last).selected;
double railBoard(WidgetTester tester) => tester.widget<StudentRail>(rail().last).boardAmount;

/// Signs in as the demo student in a window [width] by [height] and lands on Home.
Future<void> openStudent(WidgetTester tester, double width, {double height = 900}) async {
  await pumpApp(tester, signedIn: true);
  await useWindow(tester, Size(width, height));
}

/// Goes to [address] as a pasted link or a reload would: that page alone.
Future<void> landOn(WidgetTester tester, String address) async {
  routerOf(tester).go(address);
  await tester.pumpAndSettle();
}

Future<void> tapKeyed(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// What the browser was told about its history: one entry per message the router sent it.
class BrowserHistory {
  BrowserHistory(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.navigation, (MethodCall call) async {
      if (call.method != 'routeInformationUpdated') return null;
      final Map<Object?, Object?> said = call.arguments as Map<Object?, Object?>;
      final RouteInformation entry =
          RouteInformation(uri: Uri.parse((said['uri'] ?? said['location'])! as String), state: said['state']);
      if (said['replace'] == true && entries.isNotEmpty) {
        entries[at] = entry;
      } else {
        // A new page drops whatever was ahead, as a browser does.
        entries.removeRange(at + 1, entries.length);
        entries.add(entry);
        at = entries.length - 1;
      }
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.navigation, null),
    );
  }

  final List<RouteInformation> entries = <RouteInformation>[];
  int at = -1;

  List<String> get addresses => <String>[for (final RouteInformation e in entries) e.uri.toString()];

  /// The browser's Back (-1) or Forward (+1): the browser hands the app the entry it moved to.
  Future<void> move(WidgetTester tester, int by) async {
    at += by;
    await routerOf(tester).routeInformationProvider.didPushRouteInformation(entries[at]);
    await tester.pumpAndSettle();
  }
}

/// The id of the first card of Home's row [rowId].
String firstCardId(WidgetTester tester, String rowId) => tester
    .widget<ListingCard>(
      find.descendant(of: find.byKey(Key('home-row-$rowId')), matching: find.byType(ListingCard)).first,
    )
    .listing
    .id;

/// True when the keyboard is on something a person cannot see: under a tab that is not showing.
bool keyboardIsOffScreen() {
  final BuildContext? at = FocusManager.instance.primaryFocus?.context;
  if (at is! Element) return false;
  bool hidden = false;
  at.visitAncestorElements((Element e) {
    final Widget w = e.widget;
    if (w is Offstage && w.offstage) hidden = true;
    return !hidden;
  });
  return hidden;
}

/// A mouse wheel turned [by] points with the pointer at [where].
Future<void> wheel(WidgetTester tester, Offset where, {double by = 120}) async {
  final TestPointer mouse = TestPointer(71, PointerDeviceKind.mouse);
  await tester.sendEventToBinding(mouse.hover(where));
  await tester.sendEventToBinding(mouse.scroll(Offset(0, by)));
  await tester.pumpAndSettle();
}

/// How far the page in front is scrolled: its own up-and-down scrolling area (not a strip of chips, which scrolls
/// sideways).
double scrolled(WidgetTester tester) => tester
    .stateList<ScrollableState>(
      find.descendant(of: find.byType(StudentDeskPage).last, matching: find.byType(Scrollable)),
    )
    .firstWhere((ScrollableState s) => s.axisDirection == AxisDirection.down)
    .position
    .pixels;

/// A notification for the demo student, which raises the card.
void notify(WidgetTester tester) => containerOf(tester).read(notificationsStoreProvider.notifier).raise(
      recipientId: demoStudentId,
      kind: NotificationKind.bookmarks,
      title: 'dov.brenner bookmarked your listing',
      body: 'Is it still for sale? I can come by tonight.',
      route: RoutePaths.listing(demoShelfListingId),
    );

/// The words the browser's tab shows: the app's innermost [Title].
String browserTab(WidgetTester tester) => tester.widgetList<Title>(find.byType(Title)).last.title;

void main() {
  setUpAll(loadRealFont);
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  testOnDesktop('1 Tab never lands on a control of a tab that is not showing, and Enter opens nothing there', (
    WidgetTester tester,
  ) async {
    await openStudent(tester, 1280);
    // Chats, once; then Home from the rail, and the keyboard.
    await tapKeyed(tester, 'tab-chats');
    await tapKeyed(tester, 'tab-home');
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(keyboardIsOffScreen(), isFalse, reason: 'the first Tab after Home');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(ConversationScreen), findsNothing);
    expect(addressBar(tester), isNot(startsWith('/chats')));
    // All the way round, twice: every stop is on the page showing or on the rail.
    await landOn(tester, RoutePaths.home);
    for (final String tab in <String>['tab-bookmarks', 'tab-services', 'tab-chats', 'tab-home']) {
      await tapKeyed(tester, tab);
      for (int i = 0; i < 60; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(keyboardIsOffScreen(), isFalse, reason: 'Tab $i on $tab');
      }
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  group('2 the address follows the page', () {
    testOnDesktop('every page opened over another shows its own address, and Back shows the one under it', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, 1280);
      expect(addressBar(tester), RoutePaths.home);
      // A card.
      final String card = firstCardId(tester, 'history');
      await tapKeyed(tester, 'card-history-$card');
      expect(find.byType(ListingDetailScreen), findsOneWidget);
      expect(Uri.parse(addressBar(tester)).path, '/listing/$card');
      await tapKeyed(tester, 'page-back');
      expect(addressBar(tester), RoutePaths.home);
      // Post a listing.
      await tapKeyed(tester, 'shell-post');
      expect(addressBar(tester), RoutePaths.postListing);
      await tapKeyed(tester, 'post-cancel');
      expect(addressBar(tester), RoutePaths.home);
      // The rail's foot.
      await tapKeyed(tester, 'shell-account');
      expect(addressBar(tester), RoutePaths.account);
      // Edit, from Account.
      await click(tester, 'account-edit-$demoShelfListingId');
      expect(addressBar(tester), RoutePaths.editListing(demoShelfListingId));
      await tapKeyed(tester, 'post-cancel');
      expect(addressBar(tester), RoutePaths.account);
      await tapKeyed(tester, 'shell-settings');
      expect(addressBar(tester), RoutePaths.settings);
      await tapKeyed(tester, 'shell-notifications');
      expect(addressBar(tester), RoutePaths.notifications);
      // A listing opened from Bookmarks.
      final SavedListingIds saved = containerOf(tester).read(savedListingIdsProvider.notifier);
      if (!saved.isSaved('t1')) saved.toggle('t1');
      await tapKeyed(tester, 'tab-bookmarks');
      expect(addressBar(tester), RoutePaths.bookmarks);
      await tapKeyed(tester, 'card-saved-t1');
      expect(Uri.parse(addressBar(tester)).path, '/listing/t1');
      // Account from the rail, over it; then a service's page and its form, pushed as the pages push them.
      await tapKeyed(tester, 'shell-account');
      expect(addressBar(tester), RoutePaths.account);
      const String service = 'b01';
      await openAddress(tester, RoutePaths.service(service));
      expect(addressBar(tester), RoutePaths.service(service));
      await openAddress(tester, RoutePaths.editService(service));
      expect(addressBar(tester), RoutePaths.editService(service));
      await openAddress(tester, RoutePaths.newBounty);
      expect(addressBar(tester), RoutePaths.newBounty);
      expect(tester.takeException(), isNull);
    });

    testOnDesktop('a reload stays on the page, and its Back goes somewhere sensible', (WidgetTester tester) async {
      await openStudent(tester, 1280);
      final String card = firstCardId(tester, 'history');
      await tapKeyed(tester, 'card-history-$card');
      final String address = addressBar(tester);
      // A reload starts the app again at the address in the bar: that page, alone.
      await landOn(tester, address);
      expect(find.byType(ListingDetailScreen), findsOneWidget);
      expect(addressBar(tester), address);
      await tapKeyed(tester, 'page-back');
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(addressBar(tester), RoutePaths.home);
      // The pages that belong to another part of LCM go back to that part.
      const Map<String, String> backs = <String, String>{
        '/account/ratings': RoutePaths.account,
        '/settings': RoutePaths.home,
        '/listings/row/auctions': RoutePaths.home,
      };
      for (final MapEntry<String, String> page in backs.entries) {
        await landOn(tester, page.key);
        expect(addressBar(tester), page.key);
        await tapKeyed(tester, 'page-back');
        expect(addressBar(tester), page.value, reason: 'Back from ${page.key}');
      }
      expect(tester.takeException(), isNull);
    });

    testOnDesktop('the browser\'s Back and Forward walk the pages', (WidgetTester tester) async {
      final BrowserHistory browser = BrowserHistory(tester);
      await openStudent(tester, 1280);
      final String card = firstCardId(tester, 'history');
      await tapKeyed(tester, 'card-history-$card');
      await tapKeyed(tester, 'shell-account');
      expect(browser.addresses.map((String a) => Uri.parse(a).path), <String>['/home', '/listing/$card', '/account']);
      await browser.move(tester, -1);
      expect(find.byType(AccountScreen), findsNothing);
      expect(find.byType(ListingDetailScreen), findsOneWidget);
      expect(Uri.parse(addressBar(tester)).path, '/listing/$card');
      await browser.move(tester, -1);
      expect(find.byType(ListingDetailScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(addressBar(tester), RoutePaths.home);
      await browser.move(tester, 1);
      expect(find.byType(ListingDetailScreen), findsOneWidget);
      await browser.move(tester, 1);
      expect(find.byType(AccountScreen), findsOneWidget);
      expect(addressBar(tester), RoutePaths.account);
      // The page's own Back still goes to the page under it.
      await tapKeyed(tester, 'page-back');
      expect(find.byType(ListingDetailScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testOnPhone('in a phone-sized window too: the address follows, a reload stays, Back and Forward walk', (
      WidgetTester tester,
    ) async {
      final BrowserHistory browser = BrowserHistory(tester);
      await pumpApp(tester, signedIn: true);
      await tester.tap(find.byKey(const Key('shell-account')));
      await tester.pumpAndSettle();
      expect(addressBar(tester), RoutePaths.account);
      // The phone's page and its slide are as they were.
      expect(rail(), findsNothing);
      expect(
        ModalRoute.of(tester.element(find.byType(AccountScreen))),
        isA<CupertinoRouteTransitionMixin<Object?>>(),
      );
      await tester.tap(find.byKey(const Key('page-back')));
      await tester.pumpAndSettle();
      expect(addressBar(tester), RoutePaths.home);
      final String card = firstCardId(tester, 'history');
      await tester.tap(find.byKey(Key('card-history-$card')));
      await tester.pumpAndSettle();
      expect(Uri.parse(addressBar(tester)).path, '/listing/$card');
      await browser.move(tester, -1);
      expect(find.byType(ListingDetailScreen), findsNothing);
      expect(addressBar(tester), RoutePaths.home);
      await browser.move(tester, 1);
      expect(find.byType(ListingDetailScreen), findsOneWidget);
      final String address = addressBar(tester);
      await landOn(tester, address);
      expect(find.byType(ListingDetailScreen), findsOneWidget);
      expect(addressBar(tester), address);
      expect(tester.takeException(), isNull);
    });
  });

  testOnDesktop('3 the rail\'s foot switches: Notifications, Settings and Account never stack on one another', (
    WidgetTester tester,
  ) async {
    final BrowserHistory browser = BrowserHistory(tester);
    await openStudent(tester, 1280);
    const List<String> lines = <String>['shell-notifications', 'shell-settings', 'shell-notifications', 'shell-settings'];
    for (final String line in lines) {
      await tapKeyed(tester, line);
      expect(pagesOpen(tester), 2, reason: 'after $line: the tabs and one page');
    }
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.byType(NotificationsScreen), findsNothing);
    expect(marked(tester), RailSpot.settings);
    expect(addressBar(tester), RoutePaths.settings);
    // The browser was told of ONE page over Home, changed in place: its Back goes to Home too.
    expect(browser.addresses, <String>[RoutePaths.home, RoutePaths.settings]);
    // The account disc is the third of the same kind.
    await tapKeyed(tester, 'shell-account');
    expect(pagesOpen(tester), 2);
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(find.byType(SettingsScreen), findsNothing);
    expect(marked(tester), RailSpot.account);
    // One Back, and it is Home.
    await tapKeyed(tester, 'page-back');
    expect(pagesOpen(tester), 1);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(addressBar(tester), RoutePaths.home);
    // Over a page that is not the rail's own (a listing) the first one opens over it, and the next replaces that.
    await tapKeyed(tester, 'card-history-${firstCardId(tester, 'history')}');
    await tapKeyed(tester, 'shell-notifications');
    expect(pagesOpen(tester), 3);
    await tapKeyed(tester, 'shell-settings');
    expect(pagesOpen(tester), 3);
    // A page opened FROM one of them goes with it: Account, Edit, then Settings leaves Settings over the listing.
    await tapKeyed(tester, 'shell-account');
    await click(tester, 'account-edit-$demoShelfListingId');
    expect(pagesOpen(tester), 4);
    await tapKeyed(tester, 'shell-settings');
    expect(pagesOpen(tester), 3);
    expect(find.byType(PostListingScreen), findsNothing);
    expect(find.byType(SettingsScreen), findsOneWidget);
    await tapKeyed(tester, 'page-back');
    expect(find.byType(ListingDetailScreen), findsOneWidget);
    // Opened by its address alone, one still switches to another.
    await landOn(tester, RoutePaths.settings);
    await tapKeyed(tester, 'shell-notifications');
    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(find.byType(SettingsScreen), findsNothing);
    expect(addressBar(tester), RoutePaths.notifications);
    expect(tester.takeException(), isNull);
  });

  testOnDesktop('10 the mouse wheel scrolls from anywhere in the page\'s room, its margins included', (
    WidgetTester tester,
  ) async {
    // A short window, so every page has something to scroll.
    await openStudent(tester, 1440, height: 420);
    for (final String address in <String>[
      RoutePaths.settings,
      RoutePaths.postListing,
      RoutePaths.listing('t1'),
      RoutePaths.account,
      RoutePaths.home,
    ]) {
      // Opened over Home, as a click opens it (Home itself is the tab).
      await landOn(tester, RoutePaths.home);
      if (address != RoutePaths.home) await openAddress(tester, address);
      final Rect room = tester.getRect(find.byType(StudentDeskPage).last);
      for (final (String, double) at in <(String, double)>[
        ('left margin', room.left + 4),
        ('left margin, by the content', room.left + 28),
        ('right margin', room.right - 14),
        ('middle', room.center.dx),
      ]) {
        final double before = scrolled(tester);
        await wheel(tester, Offset(at.$2, 300));
        expect(scrolled(tester), greaterThan(before), reason: '$address, pointer in the ${at.$1}');
        await wheel(tester, Offset(at.$2, 300), by: -120);
        expect(scrolled(tester), before, reason: '$address, back up from the ${at.$1}');
      }
    }
    expect(tester.takeException(), isNull);
  });

  group('11 the rail marks where a page was opened from', () {
    testOnDesktop('a card from Bookmarks, an item from a chat, Edit from Account', (WidgetTester tester) async {
      await openStudent(tester, 1280);
      final SavedListingIds saved = containerOf(tester).read(savedListingIdsProvider.notifier);
      if (!saved.isSaved('t1')) saved.toggle('t1');
      await tapKeyed(tester, 'tab-bookmarks');
      await tapKeyed(tester, 'card-saved-t1');
      expect(find.byType(ListingDetailScreen), findsOneWidget);
      expect(marked(tester), RailSpot.bookmarks);
      // Still Bookmarks while it leaves.
      await tester.tap(find.byKey(const Key('page-back')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      for (final StudentRail each in tester.widgetList<StudentRail>(rail())) {
        expect(each.selected, RailSpot.bookmarks);
      }
      await tester.pumpAndSettle();
      // A conversation is Chats' own page; the listing its item link opens keeps Chats.
      final Conversation chat = containerOf(tester).read(chatArchiveProvider).all.first;
      await tapKeyed(tester, 'tab-chats');
      await tapKeyed(tester, 'chat-row-${chat.id}');
      expect(marked(tester), RailSpot.chats);
      await openAddress(tester, RoutePaths.listing('t1'));
      expect(marked(tester), RailSpot.chats);
      // Account is the rail's own; Edit, opened from it, keeps Account.
      await tapKeyed(tester, 'tab-home');
      await tapKeyed(tester, 'shell-account');
      expect(marked(tester), RailSpot.account);
      await click(tester, 'account-edit-$demoShelfListingId');
      expect(find.byType(PostListingScreen), findsOneWidget);
      expect(marked(tester), RailSpot.account);
      // A row opened in full from Home, and a card from it: Home.
      await tapKeyed(tester, 'tab-home');
      await openAddress(tester, RoutePaths.listingRow('major'));
      expect(find.byType(ListingRowScreen), findsOneWidget);
      expect(marked(tester), RailSpot.home);
      expect(tester.takeException(), isNull);
    });

    // Changed by the last review (2026-12-15, item 1): each page has its own colours, so a white page (a form,
    // Settings) opened over the board has a white rail; only a page that lies over another (a service's page, a
    // Looking For post) takes the colours of the page under it.
    testOnDesktop('C the rail has the page\'s own colours; a service\'s page takes those of the page under it', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, 1280);
      const String service = 'b01';
      // A service's page opened from Bookmarks: the rail stays white, on Bookmarks.
      await tapKeyed(tester, 'tab-bookmarks');
      expect(find.byType(BookmarksScreen), findsOneWidget);
      await openAddress(tester, RoutePaths.service(service));
      expect(find.byType(BusinessFlyer), findsOneWidget);
      for (final StudentRail each in tester.widgetList<StudentRail>(rail())) {
        expect(each.boardAmount, 0);
        expect(each.selected, RailSpot.bookmarks);
      }
      await routerOf(tester).routerDelegate.popRoute();
      await tester.pumpAndSettle();
      // From the Service Hub: the board's blue, on Services; the form opened from the page is a white page.
      await tapKeyed(tester, 'tab-services');
      await openAddress(tester, RoutePaths.service(service));
      expect(railBoard(tester), 1);
      expect(marked(tester), RailSpot.services);
      await openAddress(tester, RoutePaths.editService(service));
      expect(railBoard(tester), 0);
      expect(marked(tester), RailSpot.services);
      // The rail's own pages over the board are white pages too; the mark moves to them.
      await tapKeyed(tester, 'shell-settings');
      expect(railBoard(tester), 0);
      expect(marked(tester), RailSpot.settings);
      // A Looking For post from Home: white, on Home.
      await tapKeyed(tester, 'tab-home');
      await openAddress(tester, RoutePaths.bounty('lf-1'));
      expect(railBoard(tester), 0);
      expect(marked(tester), RailSpot.home);
      // Opened by its address alone, a service's page is the board's.
      await landOn(tester, RoutePaths.service(service));
      expect(railBoard(tester), 1);
      expect(marked(tester), RailSpot.services);
      expect(tester.takeException(), isNull);
    });
  });

  testOnDesktop('12 in the narrow rail a tooltip opens to the right of the rail, level with its line', (
    WidgetTester tester,
  ) async {
    await openStudent(tester, 1100);
    final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(600, 500));
    addTearDown(mouse.removePointer);
    final Rect railBox = tester.getRect(rail());
    for (final String key in <String>['tab-home', 'tab-chats', 'shell-settings', 'shell-account']) {
      await mouse.moveTo(tester.getCenter(find.byKey(Key(key))));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      final RailSpot spot = RailSpot.values.firstWhere((RailSpot s) => StudentRail.keyOf(s) == Key(key));
      // The narrow rail draws no words on a line, so the words under the line are its tooltip's.
      final Finder tip = find.descendant(of: find.byKey(Key(key)), matching: find.text(spot.label));
      expect(tip, findsOneWidget, reason: key);
      final Rect words = tester.getRect(tip);
      final Rect line = tester.getRect(find.byKey(Key(key)));
      expect(words.left, greaterThan(railBox.right), reason: '$key: beside the rail, not over it');
      expect(words.center.dy, closeTo(line.center.dy, 2), reason: '$key: level with its line');
      expect(words.bottom, lessThanOrEqualTo(900));
      await mouse.moveTo(const Offset(600, 500));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  testOnDesktop('15 the rail calls each tab what its page calls itself', (WidgetTester tester) async {
    await openStudent(tester, 1280);
    for (int i = 0; i < shellTabs.length; i++) {
      final RailSpot spot = shellTabSpots[i];
      // One exception, Benny's (2026-12-20): the Bounty Board's line says "Looking For"; its page keeps its name.
      expect(spot.label, spot == RailSpot.bounties ? 'Looking For' : shellTabs[i].title);
      await tapKeyed(tester, StudentRail.keyOf(spot).toString().replaceAll(RegExp(r"[\[\]<>']"), ''));
      expect(find.descendant(of: find.byKey(StudentRail.keyOf(spot)), matching: find.text(spot.label)),
          findsOneWidget);
      expect(titlePill(shellTabs[i].title).hitTestable(), findsOneWidget);
    }
    // Nothing cut in the rail at the narrowest width that shows its words, with a count on Chats.
    await useWindow(tester, const Size(1200, 900));
    expect(find.descendant(of: rail(), matching: find.text('Chat Archives')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('17 toasts and the new-message card', () {
    for (final double width in <double>[1100, 1280, 1440]) {
      testOnDesktop('at $width wide a toast rests in one place on every page: low, in the middle of the page\'s '
          'room, dark', (WidgetTester tester) async {
        await openStudent(tester, width);
        final Rect railBox = tester.getRect(rail());
        final double middle = (railBox.right + width) / 2;
        final List<Rect> places = <Rect>[];
        // Bookmarks (a tab, whose toast used to float above a tab bar that is not there), Home, a pushed page.
        for (final String address in <String>[RoutePaths.bookmarks, RoutePaths.home, RoutePaths.settings]) {
          await landOn(tester, address);
          showLcmToast(tester.element(find.byType(StudentDeskPage).last), message: 'Removed from Bookmarks');
          await tester.pumpAndSettle();
          final Rect toast = tester.getRect(keyed('toast'));
          expect(900 - toast.bottom, closeTo(toastDeskGap, 1), reason: address);
          expect(toast.center.dx, closeTo(middle, 1), reason: address);
          expect(toast.width, lessThanOrEqualTo(toastDeskWidth));
          places.add(toast);
          await toastGone(tester);
        }
        expect(places.toSet().length, 1, reason: 'one resting place');
        // With a page's own gap asked for, as the pushed pages ask: the same place.
        showLcmToast(
          tester.element(find.byType(StudentDeskPage).last),
          message: 'Removed from Bookmarks',
          bottomGap: toastGapWithoutTabBar,
        );
        await tester.pumpAndSettle();
        expect(tester.getRect(keyed('toast')), places.first);
        // Dark, with white words: it shows on a white paper and on the page colour alike.
        final Container pill = tester.widget<Container>(keyed('toast'));
        expect((pill.decoration! as ShapeDecoration).color, AppColors.ink);
        expect(
          tester
              .widget<Text>(find.descendant(of: keyed('toast'), matching: find.text('Removed from Bookmarks')))
              .style!
              .color,
          AppColors.white,
        );
        await toastGone(tester);
        expect(tester.takeException(), isNull);
      });

      testOnDesktop('at $width wide the new-message card sits at the foot of the page\'s room, beside the rail, clear '
          'of every bar, and above a toast', (WidgetTester tester) async {
        await openStudent(tester, width);
        notify(tester);
        await tester.pumpAndSettle();
        final Rect railBox = tester.getRect(rail());
        Rect card() => tester.getRect(find.byKey(const Key('notification-banner')));
        expect(card().left, greaterThan(railBox.right));
        expect(card().left - railBox.right, lessThanOrEqualTo(AppDesk.gutterRoomy));
        expect(900 - card().bottom, closeTo(toastDeskGap, 1));
        // Clear of the page's bar, its line of chips, and Post.
        expect(card().top, greaterThan(tester.getRect(keyed('home-categories')).bottom));
        expect(card().top, greaterThan(tester.getRect(find.byType(DeskPageBar)).bottom));
        expect(card().overlaps(tester.getRect(keyed('shell-post'))), isFalse);
        // A toast arrives: the card stands above it.
        showLcmToast(tester.element(find.byType(HomeScreen)), message: 'Removed from Bookmarks');
        await tester.pumpAndSettle();
        final Rect toast = tester.getRect(keyed('toast'));
        expect(card().overlaps(toast), isFalse);
        expect(card().bottom, lessThanOrEqualTo(toast.top));
        // The toast goes (four seconds; the card stays five): the card is back down on its own line.
        await tester.pump(const Duration(milliseconds: 4300));
        await tester.pumpAndSettle();
        expect(keyed('toast'), findsNothing);
        expect(900 - card().bottom, closeTo(toastDeskGap, 1), reason: 'back down once the toast has gone');
        await tester.tap(find.byKey(const Key('notification-banner-dismiss')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('notification-banner')), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });

  for (final double width in <double>[1024, 1280, 1440]) {
    testOnDesktop('18 at $width wide the back control and the title are in one place on every page', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, width);
      final double edge = tester.getRect(rail()).right + (width >= AppDesk.gutterRoomyFrom ? 32 : 24);
      // A tab's page: its name at the room's margin.
      for (final String address in <String>[RoutePaths.home, RoutePaths.chats, RoutePaths.bookmarks]) {
        await landOn(tester, address);
        expect(tester.getRect(find.byKey(const Key('title-pill')).hitTestable()).left, closeTo(edge, 0.5),
            reason: address);
      }
      // A page opened over another: the back control (or the form's Cancel) at the margin, on a line of its own
      // above the title, which starts at the margin too (the review of 2026-12-15, item 4: one left edge; the title
      // used to come after the back control).
      final Set<double> titles = <double>{};
      for (final String address in <String>[
        RoutePaths.account,
        RoutePaths.listing('t1'),
        RoutePaths.listingRow('major'),
        RoutePaths.settings,
        RoutePaths.notifications,
        RoutePaths.myRatings,
      ]) {
        await landOn(tester, address);
        expect(tester.getRect(find.byKey(const Key('page-back'))).left, closeTo(edge, 0.5), reason: address);
        expect(tester.getRect(find.byKey(const Key('page-back'))).bottom,
            lessThanOrEqualTo(tester.getRect(find.byKey(const Key('title-pill'))).top), reason: address);
        titles.add(tester.getRect(find.byKey(const Key('title-pill'))).left);
      }
      expect(titles, <double>{edge}, reason: 'the titles: $titles');
      for (final String address in <String>[RoutePaths.postListing, RoutePaths.newService, RoutePaths.newBounty]) {
        await landOn(tester, address);
        expect(tester.getRect(find.byType(DeskPageBar)).left, closeTo(edge, 0.5), reason: address);
      }
      // The content under the bar is still kept to its own width, but from the same left edge (item 4 of the review
      // of 2026-12-15; it used to sit in the middle of the room): the notifications list, a column of a reading
      // width, starts where the title does and ends early on the right, and so does the bar.
      await landOn(tester, RoutePaths.notifications);
      final Rect room = tester.getRect(find.byType(StudentDeskPage));
      final Rect group = tester.getRect(find.byType(DeskGroup).first);
      expect(group.left + AppSpace.chromeInset, closeTo(edge, 0.5));
      expect(group.width, lessThan(room.width - 200));
      expect(tester.getRect(find.byType(DeskPageBar)).right, closeTo(group.right - AppSpace.chromeInset, 0.5));
      expect(tester.takeException(), isNull);
    });
  }

  testOnDesktop('25 the browser\'s tab names the page', (WidgetTester tester) async {
    await openStudent(tester, 1280);
    expect(browserTab(tester), 'Home · LCM');
    await tapKeyed(tester, 'tab-chats');
    expect(browserTab(tester), 'Chat Archives · LCM');
    await tapKeyed(tester, 'tab-services');
    expect(browserTab(tester), 'Service Hub · LCM');
    await tapKeyed(tester, 'tab-home');
    final String card = firstCardId(tester, 'history');
    final String title = containerOf(tester).read(listingByIdProvider(card))!.title;
    await tapKeyed(tester, 'card-history-$card');
    expect(browserTab(tester), contains(' · LCM'));
    expect(browserTab(tester), isNot('Home · LCM'));
    expect(title, contains(browserTab(tester).replaceAll(' · LCM', '')));
    await tapKeyed(tester, 'shell-settings');
    expect(browserTab(tester), 'Settings · LCM');
    await tapKeyed(tester, 'shell-account');
    expect(browserTab(tester), 'Account · LCM');
    // Back to the page under it: its name again, though nothing on that page was built again.
    await tapKeyed(tester, 'page-back');
    expect(browserTab(tester), isNot('Account · LCM'));
    await tapKeyed(tester, 'page-back');
    expect(browserTab(tester), 'Home · LCM');
    expect(tester.takeException(), isNull);
  });

  testOnPhone('25 on a phone the name is the page\'s too, and signed out it is the sign-in screen\'s', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    expect(browserTab(tester), 'Sign in · LCM');
  });
}
