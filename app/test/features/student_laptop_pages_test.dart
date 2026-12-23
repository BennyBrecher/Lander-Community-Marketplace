// The second group of student pages laid out for the laptop's frame (lib/core/router/student_frame.dart), pumped at
// every width a reviewer checks them at (1024, 1200, 1280, 1360 and 1440), as student_laptop_frame_test.dart does for
// the first group:
//
//   - CHATS: two panes in one card, the list and the open conversation; a click in the list goes to the
//     conversation's address and the list stays where it is; another click changes the conversation in place; a
//     pasted address shows both panes; the mouse's way to pin and delete (two buttons on the row under the mouse,
//     which the keyboard reaches too); Enter sends and Shift+Enter does not;
//   - ACCOUNT: two columns; My listings as a table with each row's actions as buttons in the row (Edit and Delete,
//     as a service's row has); "Post a listing" and "Sign out" as wide as their words; Sign out asks in a dialog;
//   - SETTINGS: two columns of cards, each switch or value at the end of its row; the lists of choices as dialogs;
//   - NOTIFICATIONS: a list of a reading width, "Mark all as read" on the list's own heading line, clear marks on
//     what is new;
//   - the BANNER: a card at the window's top right, with an "x"; and the message dialog a listing and a service open;
//   - at 1023 wide every one of them is the phone's layout, untouched.
//
// The words are drawn in Roboto, the browser build's font (support/real_font.dart), so "cut" is what a reader sees.
//
// Changed on 2026-12-15, after a reviewer looked at these pages in a browser (student_laptop_pages_review_test.dart
// pins each finding): Settings is two columns of cards and no longer one column 648 wide; "Mark all as read" moved
// from the title's line to the list's heading line; a listing's row ends with Edit and Delete, not Edit alone; and
// the day a listing was posted shows from a wider table than before, so a title keeps its room.
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/router/student_frame.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/confirm_sheet.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_layout.dart';
import 'package:lcm/core/widgets/grouped_panel.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/core/widgets/student_desk.dart';
import 'package:lcm/features/account/presentation/account_screen.dart';
import 'package:lcm/features/auth/data/demo_sales.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/listings/data/listing_sales.dart';
import 'package:lcm/features/listings/presentation/did_it_sell_sheet.dart';
import 'package:lcm/features/listings/presentation/post_listing_screen.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/messages/presentation/chats_desk.dart';
import 'package:lcm/features/messages/presentation/conversation_screen.dart';
import 'package:lcm/features/messages/presentation/swipe_actions.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/notifications/presentation/notification_banner.dart';
import 'package:lcm/features/notifications/presentation/notifications_screen.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';
import 'package:lcm/features/settings/presentation/settings_screen.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';

/// The widths, each in a window 900 tall.
const List<double> widths = <double>[1024, 1200, 1280, 1360, 1440];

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

/// The margin each side of a desk page's content in a window [width] wide.
double gutterAt(double width) => width >= AppDesk.gutterRoomyFrom ? AppDesk.gutterRoomy : AppDesk.gutter;

/// The rail's width in a window [width] wide.
double railAt(double width) => width >= AppDesk.railWideFrom ? AppDesk.railWide : AppDesk.railNarrow;

/// Signs in as [accountId] in a window [width] wide (900 tall) and lands on Home.
Future<void> openStudent(WidgetTester tester, double width, {String accountId = demoStudentId}) async {
  await pumpApp(tester, sessionId: accountId);
  await useWindow(tester, Size(width, 900));
}

/// Goes to [address] as a pasted link or a reload would.
Future<void> landOn(WidgetTester tester, String address) async {
  containerOf(tester).read(appRouterProvider).go(address);
  await tester.pumpAndSettle();
}

/// The address in the bar: what a reload would open.
String addressNow(WidgetTester tester) =>
    containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.uri.path;

/// The frame as it must be in a laptop-width window: the rail at the window's left edge, no tab bar, nothing thrown.
void expectFramed(WidgetTester tester, double width, {String? reason}) {
  expect(tester.takeException(), isNull, reason: reason);
  expect(rail(), findsOneWidget, reason: reason);
  expect(tabBar(), findsNothing, reason: reason);
  final Rect railBox = tester.getRect(rail());
  expect(railBox.left, 0);
  expect(railBox.width, railAt(width), reason: reason);
}

/// True when the keyboard is on the thing with [key] (or on something inside it).
bool keyboardOn(WidgetTester tester, String key) {
  final BuildContext? at = FocusManager.instance.primaryFocus?.context;
  if (at is! Element) return false;
  final Iterable<Element> targets = find.byKey(Key(key)).evaluate();
  if (targets.isEmpty) return false;
  final Element target = targets.first;
  if (identical(at, target)) return true;
  bool inside = false;
  at.visitAncestorElements((Element e) {
    inside = identical(e, target);
    return !inside;
  });
  return inside;
}

/// A mouse, resting at the window's corner until a test moves it.
Future<TestGesture> aMouse(WidgetTester tester) async {
  final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: const Offset(1, 1));
  addTearDown(mouse.removePointer);
  return mouse;
}

/// Moves [mouse] onto [target] and lets the page answer.
Future<void> hover(WidgetTester tester, TestGesture mouse, Finder target) async {
  await mouse.moveTo(tester.getCenter(target));
  await tester.pumpAndSettle();
}

/// Clicks [target] with [mouse].
Future<void> clickWith(WidgetTester tester, TestGesture mouse, Finder target) async {
  await hover(tester, mouse, target);
  await mouse.down(tester.getCenter(target));
  await mouse.up();
  await tester.pumpAndSettle();
}

/// The signed-in student's conversations, in the order Chat Archives shows them.
List<Conversation> chats(WidgetTester tester) => containerOf(tester).read(chatArchiveProvider).all;

/// Sends the signed-in demo student a notification, with its banner.
AppNotification notify(WidgetTester tester, {String body = 'Is it still for sale? I can come by tonight.'}) =>
    containerOf(tester).read(notificationsStoreProvider.notifier).raise(
          recipientId: demoStudentId,
          kind: NotificationKind.bookmarks,
          title: 'dov.brenner bookmarked your listing',
          body: body,
          route: RoutePaths.listing(demoShelfListingId),
        );

void main() {
  setUpAll(loadRealFont);
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  group('at 1023 wide the phone layout is used', () {
    testOnDesktop('Chats is the phone\'s list with its swipe, and a conversation the phone\'s page', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, 1023);
      await tester.tap(find.byKey(const Key('tab-chats')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tabBar(), findsOneWidget);
      expect(rail(), findsNothing);
      expect(find.byType(ChatsDesk), findsNothing);
      expect(find.byType(SwipeActions), findsWidgets);
      final String id = chats(tester).first.id;
      await tester.tap(find.byKey(Key('chat-row-$id')));
      await tester.pumpAndSettle();
      expect(find.byType(ConversationScreen), findsOneWidget);
      expect(find.byType(ChatsDesk), findsNothing);
      // Pushed over the tab, as before: the address is still the tab's.
      expect(addressNow(tester), RoutePaths.chats);
      expect(find.byKey(const Key('page-back')), findsOneWidget);
      expect(find.byKey(const Key('chat-peer-name')), findsNothing);
      expect(tester.widget(find.byKey(const Key('chat-send'))), isNot(isA<DeskButton>()));
      // A pasted address: the phone's page, with the Chats tab under it for Back.
      await landOn(tester, RoutePaths.chat(id));
      expect(find.byType(ChatsDesk), findsNothing);
      await tester.tap(find.byKey(const Key('page-back')));
      await tester.pumpAndSettle();
      expect(find.byType(ConversationScreen), findsNothing);
      expect(addressNow(tester), RoutePaths.chats);
      expect(tester.takeException(), isNull);
    });

    testOnDesktop('Account, Settings and Notifications are the phone\'s pages', (WidgetTester tester) async {
      await openStudent(tester, 1023);
      await openAddress(tester, RoutePaths.account);
      expect(rail(), findsNothing);
      expect(keyed('account-who'), findsNothing);
      expect(keyed('account-listings-table'), findsNothing);
      expect(tester.widget(keyed('account-post')), isA<MainButton>());
      expect(find.byType(GroupedPanel), findsWidgets);
      expect(find.byType(DeskGroup), findsNothing);
      await landOn(tester, RoutePaths.settings);
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.byType(DeskGroup), findsNothing);
      expect(find.byType(GroupedPanel), findsWidgets);
      notify(tester);
      await tester.pumpAndSettle();
      // The banner: the phone's bar, as wide as the screen less its margins.
      final Rect banner = tester.getRect(find.byKey(const Key('notification-banner')));
      expect(banner.left, AppSpace.chromeInset);
      expect(banner.right, 1023 - AppSpace.chromeInset);
      expect(find.byKey(const Key('notification-banner-dismiss')), findsNothing);
      await landOn(tester, RoutePaths.notifications);
      expect(find.byType(NotificationsScreen), findsOneWidget);
      expect(find.byType(DeskGroup), findsNothing);
      expect(tester.widget(find.byKey(const Key('notifications-read-all'))), isNot(isA<DeskButton>()));
      expect(tester.takeException(), isNull);
      await tester.pump(bannerStay);
      await tester.pumpAndSettle();
    });
  });

  for (final double width in widths) {
    group('at $width wide', () {
      testOnDesktop('Chats: the list and the pane in one card; a click opens the conversation at its address and '
          'the list stays; another click changes it in place', (WidgetTester tester) async {
        await openStudent(tester, width);
        await tester.tap(find.byKey(const Key('tab-chats')));
        await tester.pumpAndSettle();
        expectFramed(tester, width);
        expect(find.byType(ChatsDesk), findsOneWidget);
        expect(titlePill('Chat Archives').hitTestable(), findsOneWidget);
        final double gutter = gutterAt(width);
        final double roomLeft = railAt(width);
        // The card: the room's margins each side, from under the bar to a margin above the window's foot.
        final Rect card = tester.getRect(find.byKey(const Key('chats-desk')));
        expect(card.left, closeTo(roomLeft + gutter, 0.5));
        expect(card.right, closeTo(width - gutter, 0.5));
        expect(card.bottom, closeTo(900 - gutter, 0.5));
        expect(card.top, lessThan(100));
        // The list down its left, then a hairline, then the pane with the rest.
        final Rect list = tester.getRect(find.byKey(const Key('chats-list')));
        final Rect pane = tester.getRect(find.byKey(const Key('chats-pane')));
        expect(list.left, card.left);
        expect(list.width, card.width >= ChatsDesk.listWideFrom ? ChatsDesk.listWide : ChatsDesk.listNarrow);
        expect(pane.left, list.right + 1);
        expect(pane.right, card.right);
        expect(pane.width, greaterThanOrEqualTo(540));
        // None open: one calm message in the middle of the pane.
        final Rect none = tester.getRect(find.byKey(const Key('chats-none-open')));
        expect(none.center.dx, closeTo(pane.center.dx, 1));
        expect(cutIn(find.byType(DeskPageBar), 'bar'), isEmpty);
        expect(cutIn(find.byKey(const Key('chats-none-open')), 'pane'), isEmpty);
        expect(cutIn(rail(), 'rail'), isEmpty);

        // A click on a row: its address in the bar, the list still on screen in the same place, its row marked.
        final List<Conversation> all = chats(tester);
        final Conversation first = all.first;
        final Conversation second = all[1];
        await tester.tap(find.byKey(Key('chat-row-${first.id}')));
        await tester.pumpAndSettle();
        expectFramed(tester, width);
        expect(addressNow(tester), RoutePaths.chat(first.id));
        expect(tester.widget<StudentRail>(rail()).selected, RailSpot.chats);
        expect(find.byType(ConversationScreen), findsOneWidget);
        expect(tester.getRect(find.byKey(const Key('chats-list'))), list);
        expect(tester.getRect(find.byKey(const Key('chats-desk'))), card);
        Finder mark() => find.byKey(const Key('chat-row-open'));
        expect(mark(), findsOneWidget);
        expect(find.descendant(of: find.byKey(Key('chat-row-${first.id}')), matching: mark()), findsOneWidget);

        // The pane: who and what about at its head, the messages, the text box and Send at its foot.
        expect(tester.widget<Text>(find.byKey(const Key('chat-peer-name'))).data, first.peerName);
        final Rect name = tester.getRect(find.byKey(const Key('chat-peer-name')));
        final Rect subject = tester.getRect(find.byKey(const Key('chat-subject')));
        expect(name.left, greaterThan(pane.left));
        expect(subject.top, greaterThanOrEqualTo(name.bottom));
        expect(subject.right, lessThanOrEqualTo(pane.right));
        final Rect box = tester.getRect(find.byKey(const Key('chat-box')));
        final Rect send = tester.getRect(find.byKey(const Key('chat-send')));
        expect(tester.widget(find.byKey(const Key('chat-send'))), isA<DeskButton>());
        expect(send.width, lessThan(140));
        expect(send.left, greaterThan(box.right));
        expect(send.right, lessThanOrEqualTo(pane.right - AppSpace.s16));
        expect(pane.bottom - send.bottom, lessThanOrEqualTo(AppSpace.s16));
        expect(box.left, greaterThanOrEqualTo(pane.left + AppSpace.s16));
        // On a laptop the box has the keyboard as soon as the conversation opens.
        expect(keyboardOn(tester, 'chat-box'), isTrue);
        // Every bubble: no wider than a line reads well at, and inside the pane.
        for (final Element e in find.byWidgetPredicate((Widget w) {
          final Key? key = w.key;
          return key is ValueKey<String> && key.value.startsWith('chat-message-');
        }).evaluate()) {
          final Rect bubble = tester.getRect(
            find.descendant(of: find.byWidget(e.widget), matching: find.byType(Container)).first,
          );
          expect(bubble.width, lessThanOrEqualTo(520.5));
          expect(bubble.width, lessThanOrEqualTo(pane.width * 0.72 + 0.5));
          expect(bubble.left, greaterThanOrEqualTo(pane.left + AppSpace.s16));
          expect(bubble.right, lessThanOrEqualTo(pane.right - AppSpace.s16));
        }
        expect(cutIn(find.byKey(const Key('chats-pane')), 'pane'), isEmpty);
        expect(cutIn(find.byType(DeskPageBar), 'bar'), isEmpty);

        // Another row: the same page shows the other conversation (no page arrives), at its own address.
        final ModalRoute<Object?> page = ModalRoute.of(tester.element(find.byType(ConversationScreen)))!;
        await tester.tap(find.byKey(Key('chat-row-${second.id}')));
        await tester.pump();
        expect(ModalRoute.of(tester.element(find.byType(ConversationScreen))), same(page));
        expect(tester.widget<Text>(find.byKey(const Key('chat-peer-name'))).data, second.peerName);
        await tester.pumpAndSettle();
        expect(addressNow(tester), RoutePaths.chat(second.id));
        expect(find.descendant(of: find.byKey(Key('chat-row-${second.id}')), matching: mark()), findsOneWidget);
        expect(mark(), findsOneWidget);
        expect(tester.getRect(find.byKey(const Key('chats-list'))), list);
        expect(keyboardOn(tester, 'chat-box'), isTrue);
        expect(containerOf(tester).read(messagesStoreProvider.notifier).viewing, second.id);

        // The rail's Chats line: back to the list alone.
        await tester.tap(find.byKey(const Key('tab-chats')));
        await tester.pumpAndSettle();
        expect(addressNow(tester), RoutePaths.chats);
        expect(find.byType(ConversationScreen), findsNothing);
        expect(find.byKey(const Key('chats-none-open')), findsOneWidget);
        expect(mark(), findsNothing);
        expect(containerOf(tester).read(messagesStoreProvider.notifier).viewing, isNull);
        expect(tester.takeException(), isNull);
      });

      testOnDesktop('a pasted conversation address shows both panes; one that is not in the archive says so beside '
          'the list', (WidgetTester tester) async {
        await openStudent(tester, width);
        // The second chat about a listing: what a chat through a Looking For request is about lies over the chats
        // (dimmed) rather than in place of them.
        final Conversation chat =
            chats(tester).where((Conversation c) => c.subject.kind != ChatSubjectKind.lookingFor).elementAt(1);
        await landOn(tester, RoutePaths.chat(chat.id));
        expectFramed(tester, width);
        expect(tester.widget<StudentRail>(rail()).selected, RailSpot.chats);
        expect(find.byType(ChatsDesk), findsOneWidget);
        expect(find.byKey(const Key('chats-list')), findsOneWidget);
        expect(find.byKey(const Key('chat-box')), findsOneWidget);
        expect(tester.widget<Text>(find.byKey(const Key('chat-peer-name'))).data, chat.peerName);
        expect(
          find.descendant(of: find.byKey(Key('chat-row-${chat.id}')), matching: find.byKey(const Key('chat-row-open'))),
          findsOneWidget,
        );
        final Rect list = tester.getRect(find.byKey(const Key('chats-list')));
        final Rect pane = tester.getRect(find.byKey(const Key('chats-pane')));
        expect(pane.left, list.right + 1);
        // What the chat is about opens it, over the conversation; Back comes back to both panes.
        await tester.tap(find.byKey(const Key('chat-subject')));
        await tester.pumpAndSettle();
        expect(find.byType(ChatsDesk), findsNothing);
        expectFramed(tester, width);
        await tester.tap(find.byKey(const Key('page-back')));
        await tester.pumpAndSettle();
        expect(find.byType(ChatsDesk), findsOneWidget);
        expect(find.byKey(const Key('chat-box')), findsOneWidget);
        // Reached by its address, the list is its way back: no back control on the bar.
        expect(find.byKey(const Key('page-back')), findsNothing);
        // An address that is no conversation of theirs.
        await landOn(tester, RoutePaths.chat('chat-nobody'));
        expectFramed(tester, width);
        expect(find.byKey(const Key('chats-list')), findsOneWidget);
        expect(find.byKey(const Key('chat-gone')), findsOneWidget);
        expect(find.byKey(const Key('chat-row-open')), findsNothing);
        expect(cutIn(find.byKey(const Key('chat-gone')), 'pane'), isEmpty);
      });

      testOnDesktop('Account: who you are in one column and your things in the other; My listings is a table with '
          'each row\'s action in the row', (WidgetTester tester) async {
        await openStudent(tester, width);
        await openAddress(tester, RoutePaths.account);
        expectFramed(tester, width);
        expect(find.byType(AccountScreen), findsOneWidget);
        expect(titlePill('Account'), findsOneWidget);
        final Rect room = tester.getRect(find.byType(StudentDeskPage));
        final Rect who = tester.getRect(keyed('account-who'));
        final Rect things = tester.getRect(keyed('account-things'));
        // Side by side, the left one a card's width, the right one with the rest.
        expect(who.top, things.top);
        expect(things.left, who.right);
        expect(who.width, inInclusiveRange(336, 368));
        expect(things.width, greaterThan(who.width * 1.5));
        expect(things.right, lessThanOrEqualTo(room.right - gutterAt(width) + AppSpace.chromeInset + 0.5));
        // Who: the disc beside the name, then the rating with the way to "Ratings about you", then the details.
        final Rect disc = tester.getRect(keyed('account-avatar'));
        final Rect name = tester.getRect(keyed('account-name'));
        expect(disc.right, lessThan(name.left));
        expect(name.right, lessThanOrEqualTo(who.right));
        final Rect ratings = tester.getRect(keyed('account-rating-open'));
        expect(tester.widget(keyed('account-rating-open')), isA<DeskButton>());
        expect(tester.widget<DeskButton>(keyed('account-rating-open')).label, 'Ratings about you');
        expect(ratings.width, lessThan(170));
        expect(ratings.left, greaterThanOrEqualTo(who.left));
        expect(ratings.right, lessThanOrEqualTo(who.right));
        for (final String key in <String>['account-college', 'account-email', 'account-verified']) {
          final Rect fact = tester.getRect(keyed(key));
          expect(fact.left, greaterThanOrEqualTo(who.left), reason: key);
          expect(fact.right, lessThanOrEqualTo(who.right), reason: key);
        }
        expect(cutIn(keyed('account-who'), 'who'), isEmpty);
        expect(cutIn(find.byType(DeskPageBar), 'bar'), isEmpty);
        expect(cutIn(rail(), 'rail'), isEmpty);

        // Things: the three numbers, then My listings as a table with "Post a listing" on its heading line.
        final Rect table = tester.getRect(keyed('account-listings-table'));
        final Rect post = tester.getRect(keyed('account-post'));
        expect(tester.widget(keyed('account-post')), isA<DeskButton>());
        expect(post.width, lessThan(180));
        expect(post.right, closeTo(table.right, 0.5));
        expect(post.bottom, lessThanOrEqualTo(table.top));
        expect(table.top - post.bottom, lessThan(20));
        expect(table.left, greaterThanOrEqualTo(things.left));
        expect(table.right, lessThanOrEqualTo(things.right));
        expect(tester.getRect(keyed('account-stat-listings')).left, closeTo(table.left, 0.5));
        expect(tester.getRect(keyed('account-stat-viewed')).right, closeTo(table.right, 0.5));
        // The headings; the day a listing was posted shows where the table has the room.
        Finder heading(String words) =>
            find.descendant(of: keyed('account-listings-table'), matching: find.text(words));
        for (final String words in <String>['ITEM', 'PRICE', 'STATE']) {
          expect(heading(words), findsOneWidget, reason: words);
        }
        expect(heading('POSTED'), table.width >= 720 ? findsOneWidget : findsNothing);
        expect(cutIn(keyed('account-listings-table'), 'table'), isEmpty);
        // Each of the student's listings: one row, its Edit and Delete buttons in the row, Delete at the row's end.
        final Rect row = tester.getRect(keyed('account-listing-$demoShelfListingId'));
        final Rect edit = tester.getRect(keyed('account-edit-$demoShelfListingId'));
        final Rect delete = tester.getRect(keyed('account-delete-$demoShelfListingId'));
        expect(tester.widget(keyed('account-edit-$demoShelfListingId')), isA<DeskButton>());
        expect(tester.widget(keyed('account-delete-$demoShelfListingId')), isA<DeskButton>());
        expect(row.left, table.left);
        expect(row.right, table.right);
        expect(edit.width, lessThan(110));
        expect(edit.right, lessThan(delete.left));
        expect(delete.right, closeTo(row.right - AppDesk.tableSide, 0.5));
        expect(edit.center.dy, closeTo(row.center.dy, 1));
        expect(row.height, lessThan(80));
        // A deleted one says what became of it, in the row.
        expect(keyed('account-down-$demoRatedSaleListingId'), findsOneWidget);
        expect(keyed('account-sale-$demoRatedSaleListingId'), findsOneWidget);
        // The pickup spot: one line under the table.
        final Rect pickup = tester.getRect(keyed('account-pickup'));
        expect(pickup.top, greaterThanOrEqualTo(table.bottom));
        expect(pickup.height, lessThan(30));

        // Edit opens the form filled in.
        await click(tester, 'account-edit-$demoShelfListingId');
        expect(find.byType(PostListingScreen), findsOneWidget);
        expect(titlePill('Edit listing'), findsOneWidget);
        await tester.tap(find.byKey(const Key('post-cancel')));
        await tester.pumpAndSettle();
        // Post a listing opens it empty.
        await click(tester, 'account-post');
        expect(titlePill('New listing'), findsOneWidget);
        await tester.tap(find.byKey(const Key('post-cancel')));
        await tester.pumpAndSettle();
        // The title opens the listing's page.
        await tester.tap(find.descendant(
          of: keyed('account-listing-$demoShelfListingId'),
          matching: find.text('Bookshelf, 3-tier, white'),
        ));
        await tester.pumpAndSettle();
        expect(titlePill('Listing'), findsOneWidget);
        await tester.tap(find.byKey(const Key('page-back')));
        await tester.pumpAndSettle();

        // Sign out: a button as wide as its words, which asks in a dialog.
        await Scrollable.ensureVisible(tester.element(keyed('account-sign-out')), alignment: 0.5);
        await tester.pumpAndSettle();
        final Rect out = tester.getRect(keyed('account-sign-out'));
        expect(tester.widget(keyed('account-sign-out')), isA<DeskButton>());
        expect(out.width, lessThan(150));
        expect(out.left, greaterThanOrEqualTo(who.left));
        expect(out.right, lessThanOrEqualTo(who.right));
        await tester.tap(keyed('account-sign-out'));
        await tester.pumpAndSettle();
        expect(find.text('Sign out of LCM?'), findsOneWidget);
        expect(find.ancestor(of: find.text('Sign out of LCM?'), matching: find.byType(DashDesktop)), findsOneWidget);
        expect(tester.widget(find.byKey(const Key('sign-out-confirm'))), isA<DeskButton>());
        expect(tester.getRect(find.text('Sign out of LCM?')).center.dx, closeTo(width / 2, 1));
        expect(tester.getRect(find.byKey(const Key('sign-out-confirm'))).width, lessThan(160));
        await tester.tap(find.byKey(const Key('sign-out-cancel')));
        await tester.pumpAndSettle();
        expect(find.text('Sign out of LCM?'), findsNothing);
        expect(find.byType(AccountScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testOnDesktop('Settings: two columns of cards, each switch or value at the end of its row; the choices open as '
          'dialogs', (WidgetTester tester) async {
        await openStudent(tester, width);
        await openAddress(tester, RoutePaths.settings);
        expectFramed(tester, width);
        expect(titlePill('Settings'), findsOneWidget);
        final Rect room = tester.getRect(find.byType(StudentDeskPage));
        // Every group is a card in one of two columns of one width, which together stand in the middle of the room.
        final List<Rect> groups = <Rect>[
          for (final Element e in find.byType(DeskGroup, skipOffstage: false).evaluate())
            tester.getRect(find.byWidget(e.widget, skipOffstage: false)),
        ];
        expect(groups.length, greaterThanOrEqualTo(4));
        final Set<double> lefts = <double>{for (final Rect group in groups) group.left};
        expect(lefts, hasLength(2));
        expect(<double>{for (final Rect group in groups) group.width}, hasLength(1));
        for (final Rect group in groups) {
          expect(group.width, lessThanOrEqualTo(AppDesk.readingWidth + 2 * AppSpace.gutter));
        }
        final double left = lefts.reduce((double a, double b) => a < b ? a : b);
        final double right = groups.map((Rect g) => g.right).reduce((double a, double b) => a > b ? a : b);
        expect((left + right) / 2, closeTo(room.center.dx, 1));
        expect(cutIn(find.byType(DeskGroup, skipOffstage: false), 'group'), isEmpty);
        expect(cutIn(find.byType(DeskPageBar), 'bar'), isEmpty);
        // The title starts where the cards start.
        final Rect title = tester.getRect(find.byKey(const Key('page-back')));
        expect(title.left, closeTo(left + AppSpace.chromeInset, AppSpace.s4 + 0.5));
        // The Glass style control sits on its row's line, not under it.
        final Rect picker = tester.getRect(find.byKey(const Key('glass-style-picker')));
        final Rect pickerLabel = tester.getRect(find.text('Glass style'));
        expect(picker.center.dy, closeTo(pickerLabel.center.dy, 2));
        expect(picker.left, greaterThan(pickerLabel.right));
        expect(picker.width, lessThanOrEqualTo(300));
        // A switch row: its switch at the row's end, the row no wider than the column; a click anywhere flips it.
        const String messages = 'settings-notify-messages';
        final Rect row = tester.getRect(find.byKey(const Key(messages)));
        final Rect toggle = tester.getRect(
          find.descendant(of: find.byKey(const Key(messages)), matching: find.byType(CupertinoSwitch)),
        );
        expect(row.width, lessThanOrEqualTo(AppDesk.readingWidth + AppSpace.s8));
        expect(toggle.right, closeTo(row.right - AppSpace.s16, 0.5));
        expect(toggle.center.dy, closeTo(row.center.dy, 1));
        bool on() => containerOf(tester).read(notificationSwitchProvider(NotificationKind.messages));
        expect(on(), isTrue);
        await tester.tapAt(row.centerLeft + const Offset(80, 0));
        await tester.pumpAndSettle();
        expect(on(), isFalse);
        // From the keyboard: Space on the row flips it back.
        Focus.of(tester.element(find.descendant(
          of: find.byKey(const Key(messages)),
          matching: find.byType(CupertinoSwitch),
        ))).requestFocus();
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(on(), isTrue);

        // The usual pickup spot: its value at the row's end; the choices are a dialog.
        await Scrollable.ensureVisible(tester.element(keyed('settings-pickup')), alignment: 0.5);
        await tester.pumpAndSettle();
        final Rect pickup = tester.getRect(keyed('settings-pickup'));
        expect(tester.getRect(find.descendant(of: keyed('settings-pickup'), matching: find.text('Choose'))).right,
            lessThan(pickup.right));
        await tester.tap(keyed('settings-pickup'));
        await tester.pumpAndSettle();
        expect(find.text('Usual pickup spot'), findsNWidgets(2));
        final Finder choice = find.byKey(const Key('pickup-Lander lobby'));
        expect(find.ancestor(of: choice, matching: find.byType(DashDesktop)), findsOneWidget);
        expect(tester.getRect(choice).center.dx, closeTo(width / 2, 1));
        expect(tester.getRect(choice).width, lessThanOrEqualTo(AppDesk.dialogWidth + 2 * AppDesk.dialogPadding));
        await tester.tap(choice);
        await tester.pumpAndSettle();
        expect(find.descendant(of: keyed('settings-pickup'), matching: find.text('Lander lobby')), findsOneWidget);
        expect(cutIn(keyed('settings-pickup'), 'pickup'), isEmpty);

        // Demo controls: "Jump ahead" is a button at the end of the clock's row; the connection's choices a dialog.
        await Scrollable.ensureVisible(tester.element(keyed('settings-demo-jump')), alignment: 0.5);
        await tester.pumpAndSettle();
        expect(tester.widget(keyed('settings-demo-jump')), isA<DeskButton>());
        final Rect jump = tester.getRect(keyed('settings-demo-jump'));
        final Rect clock = tester.getRect(keyed('settings-demo-clock'));
        expect(jump.center.dy, closeTo(clock.center.dy, 1));
        expect(jump.right, closeTo(clock.right - AppSpace.s16, 0.5));
        await tester.tap(keyed('settings-demo-connection'));
        await tester.pumpAndSettle();
        expect(find.text('Demo connection'), findsOneWidget);
        expect(
          find.ancestor(of: find.byKey(const Key('connection-none')), matching: find.byType(DashDesktop)),
          findsOneWidget,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Demo connection'), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testOnDesktop('Notifications: a list of a reading width, "Mark all as read" on the list\'s heading line, what '
          'is new marked, each row one target', (WidgetTester tester) async {
        await openStudent(tester, width);
        containerOf(tester).read(notificationsStoreProvider.notifier).raise(
              recipientId: demoStudentId,
              kind: NotificationKind.bookmarks,
              title: 'dov.brenner bookmarked your listing',
              body: 'Bookshelf, 3-tier, white',
              route: RoutePaths.listing(demoShelfListingId),
              banner: false,
            );
        await openAddress(tester, RoutePaths.notifications);
        expectFramed(tester, width);
        expect(titlePill('Notifications'), findsOneWidget);
        final Rect room = tester.getRect(find.byType(StudentDeskPage));
        final Rect group = tester.getRect(find.byType(DeskGroup));
        expect(group.width, lessThanOrEqualTo(AppDesk.readingWidth + 2 * AppSpace.gutter));
        // From the title's left edge (the review of 2026-12-15, item 4; it was in the middle of the room).
        expect(group.left + AppSpace.chromeInset, closeTo(tester.getRect(find.byKey(const Key('title-pill'))).left, 1));
        expect(group.right, lessThan(room.right));
        expect(cutIn(find.byType(DeskPageBar), 'bar'), isEmpty);
        // "Mark all as read": a button on the list's own heading line, ending where the list's box ends.
        final Rect readAll = tester.getRect(find.byKey(const Key('notifications-read-all')));
        final Rect heading = tester.getRect(find.text('NEWEST FIRST'));
        expect(tester.widget(find.byKey(const Key('notifications-read-all'))), isA<DeskButton>());
        expect(readAll.center.dy, closeTo(heading.center.dy, 2));
        expect(readAll.width, lessThan(170));
        expect(readAll.right, closeTo(group.right - AppSpace.chromeInset, 0.5));
        // The new one: a row as wide as the box, marked by a dot, bold words and "New".
        final List<AppNotification> mine = containerOf(tester).read(myNotificationsProvider);
        final AppNotification fresh = mine.firstWhere((AppNotification n) => !n.read);
        final Finder row = find.byKey(Key('notification-${fresh.id}'));
        expect(tester.widget(row), isA<DeskGroupRow>());
        expect(tester.getRect(row).width, closeTo(group.width - 2 * AppSpace.chromeInset, 0.5));
        expect(find.descendant(of: row, matching: find.byKey(const Key('notification-new-dot'))), findsOneWidget);
        expect(find.descendant(of: row, matching: find.textContaining('New · ')), findsOneWidget);
        expect(
          tester.widget<Text>(find.descendant(of: row, matching: find.text(fresh.title))).style!.fontWeight,
          FontWeight.w600,
        );
        expect(find.byKey(const Key('notification-new-dot')), findsOneWidget);
        // Mark all as read: the marks go, and so does the button.
        await tester.tap(find.byKey(const Key('notifications-read-all')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('notification-new-dot')), findsNothing);
        expect(find.byKey(const Key('notifications-read-all')), findsNothing);
        expect(find.textContaining('New · '), findsNothing);
        // A click anywhere on a row opens what it is about.
        await tester.tapAt(tester.getRect(row).centerRight - const Offset(40, 0));
        await tester.pumpAndSettle();
        expect(titlePill('Listing'), findsOneWidget);
        expectFramed(tester, width);
      });

      testOnDesktop('the banner is a card at the foot of the page\'s room, at its left margin by the rail, with an '
          '"x"; the message dialog is as tall as what it holds', (WidgetTester tester) async {
        await openStudent(tester, width);
        notify(tester);
        await tester.pumpAndSettle();
        final Rect banner = tester.getRect(find.byKey(const Key('notification-banner')));
        expect(banner.width, bannerDeskWidth);
        // Its place (notification_banner.dart, since 2026-12-15): the room's left margin, bannerDeskGap up from the
        // window's foot. It was the window's top right, bannerDeskTop down, over the page's chips and Sort.
        expect(banner.left, closeTo(tester.getRect(rail()).right + gutterAt(width), 0.5));
        expect(900 - banner.bottom, closeTo(bannerDeskGap, 0.5));
        // A small card: at its narrower width (Chat Archives' list) the title and the body take two lines each, at
        // most (104 points here; under 100 when it was 380 wide and the title took one).
        expect(banner.height, lessThan(120));
        // Clear of the page's bar and of the rail.
        expect(banner.top, greaterThan(tester.getRect(find.byType(DeskPageBar)).bottom));
        expect(banner.left, greaterThan(tester.getRect(rail()).right));
        expect(cutIn(find.byKey(const Key('notification-banner-title')), 'banner'), isEmpty);
        // The "x" puts it away.
        final Rect x = tester.getRect(find.byKey(const Key('notification-banner-dismiss')));
        expect(x.right, lessThanOrEqualTo(banner.right));
        await tester.tap(find.byKey(const Key('notification-banner-dismiss')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('notification-banner')), findsNothing);
        // A second one: a click on the card opens what it is about.
        notify(tester, body: 'Would you take 20 for it?');
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('notification-banner-title')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('notification-banner')), findsNothing);
        expect(titlePill('Listing'), findsOneWidget);

        // "Message seller" from a listing's page: a dialog in the middle of the window, nothing empty under Send.
        await landOn(tester, RoutePaths.listing('t1'));
        await tester.tap(find.byKey(const Key('detail-message')));
        await tester.pumpAndSettle();
        final Finder send = find.byKey(const Key('message-send'));
        final Rect dialog = tester.getRect(
          find.ancestor(of: send, matching: find.byType(DashDesktop)).first,
        );
        expect(dialog.center.dx, closeTo(width / 2, 1));
        expect(dialog.center.dy, closeTo(450, 1));
        expect(dialog.width, lessThanOrEqualTo(AppDesk.dialogWidth + 2 * AppDesk.dialogPadding));
        expect(dialog.bottom - tester.getRect(send).bottom, closeTo(AppDesk.dialogPadding, 0.5));
        expect(dialog.height, lessThan(360));
        expect(tester.getRect(send).width, lessThan(140));
        expect(keyboardOn(tester, 'message-box'), isTrue);
        await tester.tap(find.byKey(const Key('message-cancel')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('message-box')), findsNothing);
        expect(tester.takeException(), isNull);
      });
    });
  }

  testOnDesktop('the mouse\'s way to pin and delete: two buttons on the row under the mouse; delete asks twice, in '
      'dialogs', (WidgetTester tester) async {
    await openStudent(tester, 1280);
    // With a mouse from the start: a finger on the screen switches the hover's tints off (Flutter's own rule), until
    // a key is pressed.
    final TestGesture mouse = await aMouse(tester);
    await clickWith(tester, mouse, find.byKey(const Key('tab-chats')));
    final List<Conversation> all = chats(tester);
    final String id = all.last.id;
    Finder pin() => find.byKey(Key('chat-pin-$id'));
    Finder unpin() => find.byKey(Key('chat-unpin-$id'));
    Finder delete() => find.byKey(Key('chat-delete-$id'));
    Finder row() => find.byKey(Key('chat-row-$id'));
    // Nothing to swipe here, and no buttons until the mouse is on the row.
    expect(find.byType(SwipeActions), findsNothing);
    expect(pin(), findsNothing);
    expect(delete(), findsNothing);
    await hover(tester, mouse, row());
    expect(tester.widget(pin()), isA<DeskIconButton>());
    expect(tester.widget(delete()), isA<DeskIconButton>());
    final Rect line = tester.getRect(row());
    expect(tester.getRect(pin()).left, greaterThan(line.center.dx));
    expect(tester.getRect(delete()).right, lessThanOrEqualTo(line.right));
    expect(tester.getRect(delete()).left, greaterThan(tester.getRect(pin()).right));
    // Off the row they go again.
    await mouse.moveTo(const Offset(900, 500));
    await tester.pumpAndSettle();
    expect(pin(), findsNothing);

    // Pin: the row joins a PINNED group at the top, and its button now unpins.
    await hover(tester, mouse, row());
    await clickWith(tester, mouse, pin());
    expect(containerOf(tester).read(chatArchiveProvider).pinned.map((Conversation c) => c.id), <String>[id]);
    expect(find.byKey(const Key('chats-pinned')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('chats-pinned')), matching: row()), findsOneWidget);
    await hover(tester, mouse, row());
    expect(unpin(), findsOneWidget);
    expect(pin(), findsNothing);
    await clickWith(tester, mouse, unpin());
    expect(containerOf(tester).read(chatArchiveProvider).pinned, isEmpty);
    expect(find.byKey(const Key('chats-pinned')), findsNothing);

    // Delete, with the conversation open beside the list: asked twice, in dialogs, then the list alone.
    await mouse.moveTo(const Offset(900, 500));
    await tester.pumpAndSettle();
    await clickWith(tester, mouse, row());
    expect(addressNow(tester), RoutePaths.chat(id));
    await hover(tester, mouse, row());
    await clickWith(tester, mouse, delete());
    expect(find.byType(ConfirmSheet), findsOneWidget);
    expect(find.ancestor(of: find.byType(ConfirmSheet), matching: find.byType(DashDesktop)), findsOneWidget);
    expect(find.text('Delete this conversation?'), findsOneWidget);
    await clickWith(tester, mouse, find.byKey(const Key('chat-delete-confirm')));
    expect(find.text('Delete for good?'), findsOneWidget);
    expect(find.ancestor(of: find.byType(ConfirmSheet), matching: find.byType(DashDesktop)), findsOneWidget);
    await clickWith(tester, mouse, find.byKey(const Key('chat-delete-final')));
    expect(chats(tester).map((Conversation c) => c.id), isNot(contains(id)));
    expect(find.byKey(Key('chat-row-$id')), findsNothing);
    expect(addressNow(tester), RoutePaths.chats);
    expect(find.byType(ConversationScreen), findsNothing);
    expect(find.byKey(const Key('chats-none-open')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testOnDesktop('My listings\' table: a deleted listing\'s "Did it sell?" and Change are buttons at the row\'s end, '
      'and what became of it is said under its title', (WidgetTester tester) async {
    await openStudent(tester, 1280);
    await openAddress(tester, RoutePaths.account);
    // Delete the shelf from its Edit page, and leave the question unanswered.
    await click(tester, 'account-edit-$demoShelfListingId');
    await click(tester, 'post-delete');
    await click(tester, 'delete-confirm');
    expect(find.byType(DidItSellSheet), findsOneWidget);
    await click(tester, 'sale-not-now');
    await toastGone(tester);
    final Finder row = keyed('account-down-$demoShelfListingId');
    await Scrollable.ensureVisible(tester.element(row), alignment: 0.5);
    await tester.pumpAndSettle();
    expect(find.descendant(of: keyed('account-listings-table'), matching: row), findsOneWidget);
    Finder ask() => keyed('account-sale-ask-$demoShelfListingId');
    Finder change() => keyed('account-sale-change-$demoShelfListingId');
    expect(tester.widget(ask()), isA<DeskButton>());
    expect(tester.widget<DeskButton>(ask()).label, 'Did it sell?');
    final Rect line = tester.getRect(row);
    expect(tester.getRect(ask()).right, closeTo(line.right - AppDesk.tableSide, 0.5));
    expect(tester.getRect(ask()).center.dy, closeTo(line.center.dy, 1));
    expect(tester.getRect(ask()).width, lessThan(110));
    expect(change(), findsNothing);
    // The question is the dialog; "It sold" to nobody named.
    await click(tester, 'account-sale-ask-$demoShelfListingId');
    expect(find.byType(DidItSellSheet), findsOneWidget);
    expect(find.ancestor(of: find.byType(DidItSellSheet), matching: find.byType(DashDesktop)), findsOneWidget);
    await click(tester, 'sale-choice-someone-else');
    await click(tester, 'sale-save');
    await toastGone(tester);
    await tester.pumpAndSettle();
    // Now Change stands where "Did it sell?" stood, and the row says what became of the shelf, under its title.
    expect(ask(), findsNothing);
    expect(tester.widget(change()), isA<DeskButton>());
    final Rect after = tester.getRect(row);
    expect(tester.getRect(change()).right, closeTo(after.right - AppDesk.tableSide, 0.5));
    expect(tester.getRect(change()).center.dy, closeTo(after.center.dy, 1));
    final Finder said = keyed('account-sale-$demoShelfListingId');
    expect(tester.widget<Text>(said).data, soldNoBuyerWords);
    final Rect words = tester.getRect(said);
    final Rect title = tester.getRect(find.descendant(of: row, matching: find.text(demoShelfListingTitle)));
    expect(words.top, greaterThanOrEqualTo(title.bottom));
    expect(words.left, title.left);
    expect(words.right, lessThan(tester.getRect(change()).left));
    expect(cutIn(row, 'row'), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testOnDesktop('a screen reader hears a chat\'s row as one button with Pin and Delete as its actions', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await openStudent(tester, 1280);
    await tester.tap(find.byKey(const Key('tab-chats')));
    await tester.pumpAndSettle();
    final Conversation chat = chats(tester).first;
    final SemanticsNode node = tester.getSemantics(find.byKey(Key('chat-row-${chat.id}')));
    final SemanticsData data = node.getSemanticsData();
    expect(data.label, startsWith('${chat.peerName}. about '));
    expect(data.hasAction(SemanticsAction.customAction), isTrue);
    expect(
      data.customSemanticsActionIds!.map((int id) => CustomSemanticsAction.getAction(id)!.label),
      containsAll(<String>['Pin', 'Delete']),
    );
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testOnDesktop('the keyboard reaches a row\'s two buttons: Tab onto the row shows them, Tab again is on Pin', (
    WidgetTester tester,
  ) async {
    await openStudent(tester, 1280);
    await tester.tap(find.byKey(const Key('tab-chats')));
    await tester.pumpAndSettle();
    final String id = chats(tester).first.id;
    int presses = 0;
    while (!keyboardOn(tester, 'chat-row-$id') && presses < 12) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      presses += 1;
    }
    expect(keyboardOn(tester, 'chat-row-$id'), isTrue);
    expect(find.byKey(Key('chat-pin-$id')), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(keyboardOn(tester, 'chat-pin-$id'), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(keyboardOn(tester, 'chat-delete-$id'), isTrue);
    // Enter on Pin pins; Enter on the row opens the conversation.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(chatArchiveProvider).pinned.map((Conversation c) => c.id), <String>[id]);
    expect(find.byType(ConversationScreen), findsNothing);
    containerOf(tester).read(messagesWritesProvider).unpin(id);
    await tester.pumpAndSettle();
    while (!keyboardOn(tester, 'chat-row-$id') && presses < 30) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      presses += 1;
    }
    expect(keyboardOn(tester, 'chat-row-$id') && !keyboardOn(tester, 'chat-pin-$id'), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(addressNow(tester), RoutePaths.chat(id));
    expect(tester.takeException(), isNull);
  });

  testOnDesktop('in the laptop\'s pane Enter sends and Shift+Enter does not; the box is cleared and keeps the '
      'keyboard', (
    WidgetTester tester,
  ) async {
    await openStudent(tester, 1280);
    containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
    final Conversation chat = chats(tester).first;
    await landOn(tester, RoutePaths.chat(chat.id));
    final int before = chat.messages.length;
    int count() => containerOf(tester).read(conversationProvider(chat.id))!.messages.length;
    // Enter with nothing typed: nothing.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(count(), before);
    await tester.enterText(find.byKey(const Key('chat-box')), 'On my way');
    await tester.pumpAndSettle();
    // Shift+Enter is the box's own (a new line): nothing is sent.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(count(), before);
    expect(typedIn(tester, 'chat-box'), 'On my way');
    // Enter sends.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(count(), before + 1);
    expect(containerOf(tester).read(conversationProvider(chat.id))!.latest!.text, 'On my way');
    expect(typedIn(tester, 'chat-box'), '');
    await tester.pump(messageSendLatency);
    await tester.pumpAndSettle();
    expect(keyboardOn(tester, 'chat-box'), isTrue);
    // The Send button sends too.
    await tester.enterText(find.byKey(const Key('chat-box')), 'Two minutes');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pump();
    expect(count(), before + 2);
    await tester.pump(messageSendLatency);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testOnDesktop('coming back to Chats from another tab opens the conversation its address names again', (
    WidgetTester tester,
  ) async {
    await openStudent(tester, 1280);
    await tester.tap(find.byKey(const Key('tab-chats')));
    await tester.pumpAndSettle();
    final String id = chats(tester).first.id;
    await tester.tap(find.byKey(Key('chat-row-$id')));
    await tester.pumpAndSettle();
    expect(addressNow(tester), RoutePaths.chat(id));
    await tester.tap(find.byKey(const Key('tab-home')));
    await tester.pumpAndSettle();
    expect(addressNow(tester), RoutePaths.home);
    expect(find.byType(ConversationScreen), findsNothing);
    await tester.tap(find.byKey(const Key('tab-chats')));
    await tester.pumpAndSettle();
    expect(addressNow(tester), RoutePaths.chat(id));
    expect(find.byType(ConversationScreen), findsOneWidget);
    expect(find.byKey(const Key('chat-box')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testOnDesktop('a conversation opened over another page keeps the way back to that page on its bar', (
    WidgetTester tester,
  ) async {
    await openStudent(tester, 1280);
    final String id = chats(tester).first.id;
    await openAddress(tester, RoutePaths.notifications);
    // As a notification opens it: pushed over the page that is showing.
    await openAddress(tester, RoutePaths.chat(id));
    expectFramed(tester, 1280);
    expect(find.byType(ChatsDesk), findsOneWidget);
    expect(find.byKey(const Key('chat-box')), findsOneWidget);
    expect(find.byKey(const Key('page-back')), findsOneWidget);
    await tester.tap(find.byKey(const Key('page-back')));
    await tester.pumpAndSettle();
    expect(find.byType(ConversationScreen), findsNothing);
    expect(find.byType(NotificationsScreen), findsOneWidget);
    // From there, a click in the list goes to the other conversation's own address, and the back control is gone.
    await openAddress(tester, RoutePaths.chat(id));
    final String other = chats(tester)[1].id;
    await tester.tap(find.byKey(Key('chat-row-$other')));
    await tester.pumpAndSettle();
    expect(addressNow(tester), RoutePaths.chat(other));
    expect(find.byType(NotificationsScreen), findsNothing);
    expect(find.byKey(const Key('page-back')), findsNothing);
    expect(tester.widget<Text>(find.byKey(const Key('chat-peer-name'))).data, chats(tester)[1].peerName);
    expect(tester.takeException(), isNull);
  });

  testOnDesktop('the list keeps its place when a conversation opens over it', (WidgetTester tester) async {
    await openStudent(tester, 1280);
    await useWindow(tester, const Size(1280, 420));
    await tester.tap(find.byKey(const Key('tab-chats')));
    await tester.pumpAndSettle();
    final ScrollableState list = tester.state<ScrollableState>(
      find.descendant(of: find.byKey(const Key('chats-list')), matching: find.byType(Scrollable)).first,
    );
    expect(list.position.maxScrollExtent, greaterThan(40));
    list.position.jumpTo(40);
    await tester.pumpAndSettle();
    final String id = chats(tester)[1].id;
    final double rowTop = tester.getRect(find.byKey(Key('chat-row-$id'))).top;
    await tester.tap(find.byKey(Key('chat-row-$id')));
    await tester.pumpAndSettle();
    expect(find.byType(ConversationScreen), findsOneWidget);
    expect(tester.getRect(find.byKey(Key('chat-row-$id'))).top, rowTop);
    expect(tester.takeException(), isNull);
  });

  testOnDesktop('a service\'s Message is the same dialog', (WidgetTester tester) async {
    await openStudent(tester, 1280);
    await openAddress(tester, RoutePaths.service('b01'));
    await tester.ensureVisible(find.byKey(const Key('flyer-message-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('flyer-message-button')));
    await tester.pumpAndSettle();
    final Finder send = find.byKey(const Key('message-send'));
    final Rect dialog = tester.getRect(find.ancestor(of: send, matching: find.byType(DashDesktop)).first);
    expect(dialog.center.dx, closeTo(640, 1));
    expect(dialog.center.dy, closeTo(450, 1));
    expect(dialog.height, lessThan(360));
    expect(dialog.bottom - tester.getRect(send).bottom, closeTo(AppDesk.dialogPadding, 0.5));
    expect(tester.widget(send), isA<DeskButton>());
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('message-box')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
