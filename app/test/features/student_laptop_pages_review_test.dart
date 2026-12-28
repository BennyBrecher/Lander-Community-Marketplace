// What a reviewer found on Chats, Account, Settings, Notifications and "Ratings about you" in a real browser the
// morning after their laptop layouts were built (2026-12-15), each pinned here at 1024, 1280 and 1440 wide, by
// position and by word, in the browser build's font (support/real_font.dart):
//
//   8b  at laptop width nothing calls the device a phone or speaks of a sheet, the sign-out question does not end
//       with a word alone on a line, and Haptics (which a laptop cannot do) is not offered; under 1024 every word is
//       as it was;
//   8c  Settings is two columns of cards that share the room, each switch near its label; the notifications list
//       keeps its width, with its heading line and "Mark all as read" lined up with the list;
//   14  My listings: a sold listing's state says Sold (never "Deleted" over "Sold to ..."), the whole row opens the
//       listing, and a listing's row has Edit and Delete as a service's row has, Delete asking exactly what the edit
//       form's Delete asks;
//   16  Chats: "Rate" stands right after its sentence; after a pin or an unpin no row shows its buttons under a
//       mouse that has not moved; a message from an earlier day says which day;
//   23  "Ratings about you" is drawn with the same table pieces as the Account page's tables;
//   25a a service owner's two chips line up, side by side or one under the other (the chip itself drops its gap on
//       a line of its own, in the businesses world; this pins what the Account page shows);
//   and the Account page's middle number says "Bookmarked items", at every width, because it counts items only.
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/badge.dart';
import 'package:lcm/core/widgets/confirm_sheet.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_layout.dart';
import 'package:lcm/core/widgets/desk_group_table.dart';
import 'package:lcm/core/widgets/student_desk.dart';
import 'package:lcm/core/widgets/whole_word_text.dart';
import 'package:lcm/features/account/presentation/account_screen.dart';
import 'package:lcm/features/account/presentation/ratings_about_me_screen.dart';
import 'package:lcm/features/auth/data/demo_sales.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/listings/data/demo_listings.dart' show currentStudent;
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_sales.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/did_it_sell_sheet.dart';
import 'package:lcm/features/listings/presentation/my_items_section.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/messages/presentation/conversation_screen.dart';
import 'package:lcm/features/messages/presentation/message_someone.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';
import 'package:lcm/features/settings/presentation/settings_screen.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';

/// The widths the review was made at, each in a window 900 tall.
const List<double> widths = <double>[1024, 1280, 1440];

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// The thing with [key] on the page in front (Chats keeps a second copy of its two panes under a conversation).
Finder shown(String key) => find.byKey(Key(key));

/// Every text under [where], as a reader sees it.
List<String> wordsIn(Finder where) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        (e.widget as RichText).text.toPlainText(),
    ];

/// Every text under [where] that ends cut ("…" or lines left out). (Not a box's own grey hint.)
List<String> cutIn(Finder where) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines &&
            e.findAncestorWidgetOfExactType<CupertinoTextField>() == null)
          (e.widget as RichText).text.toPlainText(),
    ];

/// A word that belongs to a phone: the device called one, or a sheet that slides up from its foot.
final RegExp phoneWord = RegExp(r"\b(phone|iphone|sheet)('s|s)?\b", caseSensitive: false);

/// The texts under [where] that hold a phone's word.
List<String> phoneWordsIn(Finder where) => wordsIn(where).where(phoneWord.hasMatch).toList();

/// The words of the last line of the text with [key], as it is drawn.
String lastLineOf(WidgetTester tester, String key) {
  final RenderParagraph drawn = tester.renderObject<RenderParagraph>(
    find.descendant(of: keyed(key), matching: find.byType(RichText)),
  );
  final String words = drawn.text.toPlainText();
  // The first letter of the last line: the one at that line's left end.
  final TextPosition start = drawn.getPositionForOffset(Offset(0, drawn.size.height - 2));
  return words.substring(start.offset).trim();
}

/// How many lines the text [words] under [where] is drawn on.
int linesOf(WidgetTester tester, Finder text) {
  final RenderParagraph drawn = tester.renderObject<RenderParagraph>(
    find.descendant(of: text, matching: find.byType(RichText), matchRoot: true).first,
  );
  return (drawn.size.height / drawn.getFullHeightForCaret(const TextPosition(offset: 0))).round();
}

/// The margin each side of a desk page's content, and the rail's width, in a window [width] wide.
double gutterAt(double width) => width >= AppDesk.gutterRoomyFrom ? AppDesk.gutterRoomy : AppDesk.gutter;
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

String addressNow(WidgetTester tester) =>
    containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.uri.path;

/// A mouse, resting at the window's corner until a test moves it.
Future<TestGesture> aMouse(WidgetTester tester) async {
  final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: const Offset(1, 1));
  addTearDown(mouse.removePointer);
  return mouse;
}

Future<void> hover(WidgetTester tester, TestGesture mouse, Finder target) async {
  await mouse.moveTo(tester.getCenter(target));
  await tester.pumpAndSettle();
}

Future<void> clickWith(WidgetTester tester, TestGesture mouse, Finder target) async {
  await hover(tester, mouse, target);
  await mouse.down(tester.getCenter(target));
  await mouse.up();
  await tester.pumpAndSettle();
}

/// A click where the mouse already is: no move at all.
Future<void> clickInPlace(WidgetTester tester, TestGesture mouse, Offset at) async {
  await mouse.down(at);
  await mouse.up();
  await tester.pumpAndSettle();
}

List<Conversation> chats(WidgetTester tester) => containerOf(tester).read(chatArchiveProvider).all;

/// The keys showing that start with [prefix].
List<String> keysStarting(String prefix) => <String>{
      for (final Element e in find.byWidgetPredicate((Widget w) => w.key is ValueKey<String>).evaluate())
        if ((e.widget.key! as ValueKey<String>).value case final String k when k.startsWith(prefix)) k,
    }.toList();

/// The white box of the [DeskGroup] whose label is [label]: the rect its rows share.
Rect boxOf(WidgetTester tester, String label) {
  final Finder group = find.ancestor(of: find.text(label.toUpperCase()), matching: find.byType(DeskGroup));
  return tester.getRect(find.descendant(of: group.first, matching: find.byType(ClipRSuperellipse)).first);
}

void main() {
  setUpAll(loadRealFontOnPhone);
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  // ─── 8b: a laptop is not a phone ────────────────────────────────────────────────────────────────────────────────

  for (final double width in widths) {
    group('at $width wide', () {
      testOnDesktop('8b Settings calls nothing a phone or a sheet, and does not offer Haptics', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, width);
        await openAddress(tester, RoutePaths.settings);
        expect(tester.takeException(), isNull);
        expect(phoneWordsIn(find.byType(SettingsScreen)), isEmpty);
        // The switch that can do nothing here, and its group.
        expect(keyed('settings-haptics'), findsNothing);
        expect(find.text('Haptics', skipOffstage: false), findsNothing);
        expect(find.text('FEEL', skipOffstage: false), findsNothing);
        // What the sentences say instead.
        final List<String> words = wordsIn(find.byType(SettingsScreen));
        expect(words.where((String w) => w.contains("in this device's settings")), hasLength(1));
        expect(words.where((String w) => w.contains('a small card at the bottom left of the page')), hasLength(1));
        expect(words.where((String w) => w.contains('after you press Place bid')), hasLength(1));
        expect(words.where((String w) => w.contains('Accounts stay on this device')), hasLength(1));
        // The two lists of choices are dialogs, and say nothing of a phone either.
        await click(tester, 'settings-pickup');
        expect(phoneWordsIn(find.ancestor(of: keyed('pickup-Lander lobby'), matching: find.byType(DashDesktop))),
            isEmpty);
        await tester.tap(keyed('pickup-Lander lobby'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testOnDesktop('8b the sign-out question: "on this device", and no word alone on its last line', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, width);
        await openAddress(tester, RoutePaths.account);
        expect(phoneWordsIn(find.byType(AccountScreen)), isEmpty);
        await click(tester, 'account-sign-out');
        final String words = tester.widget<Text>(keyed('sign-out-words')).data!;
        expect(words, 'To come back, sign in again. Your account and your bookmarks stay on this\u00A0device.');
        expect(phoneWord.hasMatch(words), isFalse);
        // The last line holds two words at least (the two are tied together).
        expect(lastLineOf(tester, 'sign-out-words').split(RegExp(r'\s+')).length, greaterThanOrEqualTo(2));
        expect(lastLineOf(tester, 'sign-out-words'), endsWith('this\u00A0device.'));
        await tester.tap(keyed('sign-out-cancel'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      // ─── 8c: Settings laid out for a laptop ─────────────────────────────────────────────────────────────────────

      testOnDesktop('8c Settings: two columns of cards that share the room, each switch near its label', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, width);
        await openAddress(tester, RoutePaths.settings);
        expect(tester.takeException(), isNull);
        final Rect room = tester.getRect(find.byType(StudentDeskPage));
        final Rect yours = tester.getRect(keyed('settings-column-yours'));
        final Rect build = tester.getRect(keyed('settings-column-build'));
        // Side by side, the same width, starting at the same height.
        expect(yours.top, build.top);
        expect(build.left, closeTo(yours.right, 0.5));
        expect(build.width, closeTo(yours.width, 0.5));
        // Together they use the room: the page's margins each side, up to the page's widest (then in the middle).
        final Rect first = boxOf(tester, 'Appearance');
        final Rect last = boxOf(tester, 'About LCM');
        final double margin = gutterAt(width);
        final double used = last.right - first.left;
        expect(first.left, closeTo(room.left + margin, 0.5));
        expect(last.right, closeTo(room.right - margin, 0.5));
        expect(used, greaterThan(room.width * 0.9), reason: 'the page uses its width');
        // What a student sets on the left, what the build is on the right.
        for (final String label in <String>['Appearance', 'Notifications', 'Marketplace']) {
          final Rect box = boxOf(tester, label);
          expect(box.left, first.left, reason: label);
          expect(box.right, lessThan(build.left), reason: label);
        }
        for (final String label in <String>['Demo controls', 'About LCM']) {
          final Rect box = boxOf(tester, label);
          expect(box.right, last.right, reason: label);
          expect(box.left, greaterThan(yours.right), reason: label);
        }
        expect(boxOf(tester, 'Notifications').top, greaterThan(boxOf(tester, 'Appearance').bottom));
        expect(boxOf(tester, 'About LCM').top, greaterThan(boxOf(tester, 'Demo controls').bottom));
        // A card: wide enough to read, never a long stretched row.
        final double card = first.width;
        expect(card, inInclusiveRange(420, 560));
        expect(boxOf(tester, 'Demo controls').width, closeTo(card, 0.5));
        // Every switch: at its row's end, in the row's middle, within the card; the row's words start at the icon.
        final Finder switches = find.byType(CupertinoSwitch, skipOffstage: false);
        expect(switches.evaluate().length, NotificationKind.values.length + 2);
        for (final Element e in switches.evaluate()) {
          final Finder toggle = find.byWidget(e.widget, skipOffstage: false);
          final Finder row = find.ancestor(of: toggle, matching: find.byType(DeskGroupRow)).first;
          final Rect rowBox = tester.getRect(row);
          final Rect toggleBox = tester.getRect(toggle);
          expect(rowBox.width, closeTo(card, 0.5));
          expect(toggleBox.right, closeTo(rowBox.right - AppSpace.s16, 0.5));
          expect(toggleBox.left - rowBox.left, lessThan(500), reason: 'the switch stays near its label');
        }
        // The Glass style control on its row's own line, its name on one line.
        final Rect picker = tester.getRect(keyed('glass-style-picker'));
        final Rect pickerLabel = tester.getRect(find.text('Glass style'));
        expect(picker.center.dy, closeTo(pickerLabel.center.dy, 2));
        expect(picker.left, greaterThan(pickerLabel.right));
        expect(picker.right, closeTo(first.right - AppSpace.s16, 0.5));
        expect(linesOf(tester, find.text('Glass style')), 1);
        // "Jump ahead" is a button at the end of the clock's row.
        final Rect jump = tester.getRect(keyed('settings-demo-jump'));
        final Rect clock = tester.getRect(keyed('settings-demo-clock'));
        expect(tester.widget(keyed('settings-demo-jump')), isA<DeskButton>());
        expect(jump.right, closeTo(clock.right - AppSpace.s16, 0.5));
        expect(jump.center.dy, closeTo(clock.center.dy, 1));
        // The pickup spot's value at the end of its row; the version's too.
        final Rect pickup = tester.getRect(keyed('settings-pickup'));
        final Rect choose =
            tester.getRect(find.descendant(of: keyed('settings-pickup'), matching: find.text('Choose')));
        expect(pickup.right - choose.right, inInclusiveRange(AppSpace.s16, AppSpace.s16 + AppSpace.s24));
        final Rect version = tester.getRect(keyed('settings-version'));
        final Rect number =
            tester.getRect(find.descendant(of: keyed('settings-version'), matching: find.byType(Text)).last);
        expect(version.right - number.right, closeTo(AppSpace.s16, 0.5));
        // Nothing cut anywhere on the page, no sentence in a row ends with a word alone on a line, and the first
        // card starts under the page's title (the bar is at the page's left margin on every page).
        expect(cutIn(find.byType(SettingsScreen)), isEmpty);
        final Finder texts = find.descendant(
          of: find.byType(SettingsScreen),
          matching: find.byType(RichText, skipOffstage: false),
        );
        for (final Element t in texts.evaluate()) {
          final RenderParagraph drawn = t.renderObject! as RenderParagraph;
          final String words = drawn.text.toPlainText();
          if (!words.contains(' ') || drawn.size.height < 30) continue; // one word, or one line
          final String lastLine =
              words.substring(drawn.getPositionForOffset(Offset(0, drawn.size.height - 2)).offset).trim();
          expect(lastLine.split(RegExp(r'[ \u00A0]')).length, greaterThanOrEqualTo(2), reason: words);
        }
        expect(tester.getRect(shown('page-back')).left, closeTo(first.left, 0.5));
        expect(tester.takeException(), isNull);
      });

      testOnDesktop('8c Notifications: its heading line and "Mark all as read" line up with the list', (
        WidgetTester tester,
      ) async {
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
        final Rect room = tester.getRect(find.byType(StudentDeskPage));
        final Rect box = boxOf(tester, 'Newest first');
        // One list of a width a line reads well at, from the left edge the page's title starts at (the review of
        // 2026-12-15, item 4: one left edge; it used to sit in the middle of the room, 8 points wider).
        expect(box.width, closeTo(AppDesk.readingWidth, 0.5));
        expect(box.left, closeTo(tester.getRect(find.byKey(const Key('title-pill'))).left, 0.5));
        expect(box.right, lessThan(room.right));
        // The heading starts where every box's name starts, a little in from the box's corner; the button ends
        // exactly where the box ends; the two share a line, just over the box.
        final Rect heading = tester.getRect(find.text('NEWEST FIRST'));
        final Rect readAll = tester.getRect(keyed('notifications-read-all'));
        expect(tester.widget(keyed('notifications-read-all')), isA<DeskButton>());
        expect(heading.left, closeTo(box.left + AppSpace.s4, 0.5));
        expect(readAll.right, closeTo(box.right, 0.5));
        expect(readAll.center.dy, closeTo(heading.center.dy, 0.5));
        expect(box.top - readAll.bottom, closeTo(AppSpace.s8, 0.5));
        expect(readAll.width, lessThan(150), reason: 'as wide as its words');
        // Pressing it takes the button away and leaves the list where it was: nothing jumps under the mouse.
        await tester.tap(keyed('notifications-read-all'));
        await tester.pumpAndSettle();
        expect(keyed('notifications-read-all'), findsNothing);
        expect(boxOf(tester, 'Newest first').top, box.top);
        expect(tester.getRect(find.text('NEWEST FIRST')).center.dy, closeTo(heading.center.dy, 0.5));
        expect(tester.takeException(), isNull);
      });

      // ─── 14: My listings ────────────────────────────────────────────────────────────────────────────────────────

      testOnDesktop('14 a sold listing\'s state says Sold; the whole row opens it; Edit and Delete end the row', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, width);
        await openAddress(tester, RoutePaths.account);
        // The rain jacket was sold to a student: its state says so, and the line under its title says to whom.
        const String sold = demoRatedSaleListingId;
        final Finder soldRow = keyed('account-down-$sold');
        expect(tester.widget<LcmBadge>(keyed('account-down-state-$sold')).label, 'Sold');
        expect(tester.widget<Text>(keyed('account-sale-$sold')).data, startsWith('Sold to '));
        expect(wordsIn(soldRow), isNot(contains('Deleted')));
        expect(find.descendant(of: soldRow, matching: find.byType(LcmBadge)), findsOneWidget);
        expect(cutIn(soldRow), isEmpty);
        // The state stands in the State column, on the title's line; the sale's line under the title.
        final Rect state = tester.getRect(keyed('account-down-state-$sold'));
        final Rect stateHead = tester.getRect(
          find.descendant(of: keyed('account-listings-table'), matching: find.text('STATE')),
        );
        expect(state.left, closeTo(stateHead.left, 0.5));
        final Rect jacket = tester.getRect(find.descendant(of: soldRow, matching: find.byType(WholeWordText)));
        expect(tester.getRect(keyed('account-sale-$sold')).left, closeTo(jacket.left, 0.5));
        expect(tester.getRect(keyed('account-sale-$sold')).top, greaterThanOrEqualTo(jacket.bottom));

        // A listing that is up: Edit, an upright line, then Delete in red at the row's end, as a service's row has.
        const String shelf = demoShelfListingId;
        final Rect row = tester.getRect(keyed('account-listing-$shelf'));
        final Rect edit = tester.getRect(keyed('account-edit-$shelf'));
        final Rect delete = tester.getRect(keyed('account-delete-$shelf'));
        expect(tester.widget<DeskButton>(keyed('account-edit-$shelf')).label, 'Edit');
        expect(tester.widget<DeskButton>(keyed('account-delete-$shelf')).label, 'Delete');
        expect(tester.widget<DeskButton>(keyed('account-delete-$shelf')).colour, AppColors.danger);
        expect(delete.right, closeTo(row.right - AppDesk.tableSide, 0.5));
        expect(edit.right, lessThan(delete.left));
        expect(delete.left - edit.right, closeTo(2 * AppSpace.s8 + 1, 0.5), reason: 'the upright line between them');
        expect(edit.center.dy, closeTo(row.center.dy, 1));
        expect(delete.center.dy, closeTo(row.center.dy, 1));
        expect(edit.height, AppDesk.rowControl);
        expect(delete.height, AppDesk.rowControl);
        expect(cutIn(keyed('account-listings-table')), isEmpty);

        // The whole row is the way to the listing: a click on its price, far from the title, opens it.
        final Rect priceHead = tester.getRect(
          find.descendant(of: keyed('account-listings-table'), matching: find.text('PRICE')),
        );
        await tester.tapAt(Offset(priceHead.right - 4, row.center.dy));
        await tester.pumpAndSettle();
        expect(titlePill('Listing'), findsOneWidget);
        await tester.tap(shown('page-back'));
        await tester.pumpAndSettle();
        // And its buttons still do their own thing: Edit opens the form, not the listing.
        await click(tester, 'account-edit-$shelf');
        expect(titlePill('Edit listing'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      // ─── 16: Chats ──────────────────────────────────────────────────────────────────────────────────────────────

      testOnDesktop('16 "Rate" stands right after the buyer\'s sentence, not at the far end of the pane', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, width);
        await landOn(tester, RoutePaths.chat(demoBoughtChatId));
        expect(tester.takeException(), isNull);
        final Rect pane = tester.getRect(shown('chats-pane'));
        final Rect banner = tester.getRect(shown('chat-seller-rating'));
        final Rect words = tester.getRect(shown('chat-seller-rating-words'));
        final Rect rate = tester.getRect(shown('chat-seller-rating-rate'));
        expect(tester.widget<Text>(shown('chat-seller-rating-words')).data, startsWith('You bought this. Rate '));
        // The sentence on one line, and "Rate" the banner's own small gap after its last word.
        expect(linesOf(tester, shown('chat-seller-rating-words')), 1);
        expect(rate.left - words.right, closeTo(AppSpace.s12, 0.5));
        expect(rate.center.dy, closeTo(words.center.dy, 1));
        // The banner is as wide as what it holds, against the pane's left margin, under the header.
        expect(banner.left, closeTo(pane.left + AppSpace.s20, 0.5));
        expect(banner.right, closeTo(rate.right + AppSpace.s16, 0.5));
        expect(banner.width, lessThan(pane.width - 2 * AppSpace.s20 - 100), reason: 'not the width of the pane');
        expect(banner.top, greaterThan(tester.getRect(shown('chat-peer-name')).bottom));
        // It still opens the rating.
        await tester.tap(shown('chat-seller-rating-rate'));
        await tester.pumpAndSettle();
        expect(keyed('seller-rate-cancel'), findsOneWidget);
        await tester.tap(keyed('seller-rate-cancel'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testOnDesktop('16 a message from an earlier day says which day, in the pane', (WidgetTester tester) async {
        await openStudent(tester, width);
        await landOn(tester, RoutePaths.chat(demoBoughtChatId));
        final List<String> stamps = <String>[
          for (final String key in keysStarting('chat-time-')) tester.widget<Text>(shown(key)).data!,
        ];
        expect(stamps, isNotEmpty);
        final RegExp dayAndTime = RegExp(
          r'^(Today|Yesterday|(Mon|Tue|Wed|Thu|Fri|Sat|Sun) \d{1,2} [A-Z][a-z]{2}( \d{4})?), \d{1,2}:\d{2} (AM|PM)$',
        );
        final RegExp timeAlone = RegExp(r'^\d{1,2}:\d{2} (AM|PM)$');
        // The chat's first line names the day; every line names a day or is a later time of the day named over it.
        final List<ChatMessage> messages = containerOf(tester).read(conversationProvider(demoBoughtChatId))!.messages;
        final String first = tester.widget<Text>(shown('chat-time-${messages.first.id}')).data!;
        expect(dayAndTime.hasMatch(first), isTrue, reason: first);
        expect(first.startsWith('Today'), isFalse, reason: 'the chat began days ago: $first');
        for (final String stamp in stamps) {
          expect(dayAndTime.hasMatch(stamp) || timeAlone.hasMatch(stamp), isTrue, reason: stamp);
        }
        // A day is named once: its later lines are the time alone.
        expect(stamps.where(dayAndTime.hasMatch).toSet().length, stamps.where(dayAndTime.hasMatch).length);
        expect(cutIn(shown('chats-pane')), isEmpty);
      });

      // ─── 23: one table style ────────────────────────────────────────────────────────────────────────────────────

      testOnDesktop('23 "Ratings about you" is drawn with the Account page\'s table pieces', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, width, accountId: demoOwnerId);
        await openAddress(tester, RoutePaths.myRatings);
        expect(tester.takeException(), isNull);
        final Finder table = keyed('my-ratings-table');
        // The shared line of headings and the shared rows, in a box of the Account page's kind; not the dashboards'.
        expect(find.descendant(of: table, matching: find.byType(DeskGroupTableHead)), findsOneWidget);
        expect(find.descendant(of: table, matching: find.byType(DeskGroupTableRow)), findsNWidgets(5));
        expect(find.byWidgetPredicate((Widget w) => w is DeskTable), findsNothing);
        expect(find.byType(DeskPanel), findsNothing);
        expect(find.ancestor(of: table, matching: find.byType(DeskGroup)), findsOneWidget);
        // Its name over the box in small capitals, as MY LISTINGS is; the count at the line's end.
        final Rect box = tester.getRect(table);
        final Rect name = tester.getRect(find.text(myRatingsListTitle.toUpperCase()));
        expect(tester.widget<Text>(find.text(myRatingsListTitle.toUpperCase())).style, AppType.kicker);
        expect(name.left, closeTo(box.left + AppSpace.s4, 0.5));
        expect(box.top - name.bottom, closeTo(AppSpace.s8, 0.5));
        final Rect count = tester.getRect(keyed('my-ratings-count'));
        expect(tester.widget<Text>(keyed('my-ratings-count')).data, '5 ratings');
        expect(count.right, closeTo(box.right, 0.5));
        expect(count.center.dy, closeTo(name.center.dy, 0.5));
        // The headings: the table's own style and height, the row's own margins.
        final Rect head = tester.getRect(find.descendant(of: table, matching: find.byType(DeskGroupTableHead)));
        expect(head.height, AppDesk.tableHead);
        expect(head.top, box.top);
        for (final String heading in <String>['STARS', 'FOR', 'WHAT THEY WROTE', 'DATE']) {
          final Finder words = find.descendant(of: table, matching: find.text(heading));
          expect(words, findsOneWidget, reason: heading);
          expect(tester.widget<Text>(words).style, AppType.kicker, reason: heading);
        }
        expect(tester.getRect(find.descendant(of: table, matching: find.text('STARS'))).left,
            closeTo(box.left + AppDesk.tableSide, 0.5));
        // A row: as wide as the box, the table's least height at least, its margins the table's; Report at its end.
        final String firstRow = rowIds(tester, 'my-rating-', without: <String>['report', 'reported', 'for-']).first;
        final Rect row = tester.getRect(keyed('my-rating-$firstRow'));
        expect(row.left, box.left);
        expect(row.right, box.right);
        expect(row.height, greaterThanOrEqualTo(AppDesk.tableRow));
        final Rect report = tester.getRect(keyed('my-rating-report-$firstRow'));
        expect(tester.widget(keyed('my-rating-report-$firstRow')), isA<DeskButton>());
        expect(report.right, closeTo(row.right - AppDesk.tableSide, 0.5));
        expect(report.center.dy, closeTo(row.center.dy, 1));
        // "Your rating" is a box of the same kind, and where the two stand side by side they start level.
        final Rect yours = boxOf(tester, 'Your rating');
        expect(tester.widget<Text>(find.text('YOUR RATING')).style, AppType.kicker);
        if (width >= AppDesk.gutterRoomyFrom) {
          expect(yours.top, closeTo(box.top, 0.5));
          expect(box.left - yours.right, closeTo(2 * AppSpace.chromeInset, 0.5));
        } else {
          expect(yours.left, closeTo(box.left, 0.5));
          expect(yours.right, closeTo(box.right, 0.5));
          expect(yours.bottom, lessThan(name.top));
        }
        // The boxes start and end where the page's margins are.
        final Rect room = tester.getRect(find.byType(StudentDeskPage));
        expect(yours.left, closeTo(room.left + gutterAt(width), 0.5));
        expect(box.right, closeTo(room.right - gutterAt(width), 0.5));
        expect(cutIn(find.byType(RatingsAboutMeScreen)), isEmpty);

        // The same pieces, the same sizes, as My listings on the Account page.
        await landOn(tester, RoutePaths.account);
        final Finder listings = keyed('account-listings-table');
        if (listings.evaluate().isNotEmpty &&
            find.descendant(of: listings, matching: find.byType(DeskGroupTableHead)).evaluate().isNotEmpty) {
          final Rect listingsHead =
              tester.getRect(find.descendant(of: listings, matching: find.byType(DeskGroupTableHead)));
          expect(listingsHead.height, head.height);
        }
        final Finder services = keyed('account-services');
        expect(find.descendant(of: services, matching: find.byType(DeskGroupTableHead)), findsOneWidget);
        expect(
          tester.getRect(find.descendant(of: services, matching: find.byType(DeskGroupTableHead))).height,
          head.height,
        );
        expect(tester.takeException(), isNull);
      });

      // ─── 25a: the chips line up ─────────────────────────────────────────────────────────────────────────────────

      testOnDesktop('25a a service owner\'s two chips start on the same edge', (WidgetTester tester) async {
        await openStudent(tester, width, accountId: demoOwnerId);
        await openAddress(tester, RoutePaths.account);
        final Rect verified = tester.getRect(keyed('account-verified'));
        final Rect owner = tester.getRect(keyed('account-business-owner'));
        final Rect studies = tester.getRect(keyed('account-major'));
        final Rect who = tester.getRect(keyed('account-who'));
        // The first chip starts where the column's words start.
        expect(verified.left, closeTo(studies.left, 0.5));
        if (owner.top >= verified.bottom) {
          // One under the other: the same left edge, a gap between.
          expect(owner.left, closeTo(verified.left, 0.5));
          expect(owner.top - verified.bottom, closeTo(AppSpace.s8, 0.5));
        } else {
          // Side by side: on one line, the gap between them.
          expect(owner.top, verified.top);
          expect(owner.left - verified.right, closeTo(AppSpace.s8, 0.5));
        }
        expect(owner.right, lessThanOrEqualTo(who.right - AppSpace.chromeInset - AppSpace.s20 + 0.5));
        expect(cutIn(keyed('account-who')), isEmpty);
        expect(tester.takeException(), isNull);
      });

      testOnDesktop('the Account page\'s middle number says "Bookmarked items"', (WidgetTester tester) async {
        await openStudent(tester, width);
        await openAddress(tester, RoutePaths.account);
        expect(wordsIn(keyed('account-stat-saved')).last, 'Bookmarked items');
        expect(find.descendant(of: find.byType(AccountScreen), matching: find.text('Bookmarks')), findsNothing);
        expect(cutIn(keyed('account-stat-saved')), isEmpty);
        expect(linesOf(tester, find.text('Bookmarked items')), 1);
        // The three boxes: one height, their figures on one line.
        final List<Rect> boxes = <Rect>[
          for (final String key in <String>['listings', 'saved', 'viewed']) tester.getRect(keyed('account-stat-$key')),
        ];
        expect(boxes.map((Rect b) => b.height).toSet(), hasLength(1));
        expect(boxes.first.height, AppCards.statPanelHeight);
      });
    });
  }

  testOnDesktop('8c in a very wide window a Settings card stops growing, and the two keep to the left', (
    WidgetTester tester,
  ) async {
    await openStudent(tester, 1920);
    await openAddress(tester, RoutePaths.settings);
    final Rect first = boxOf(tester, 'Appearance');
    final Rect last = boxOf(tester, 'About LCM');
    expect(first.width, 560);
    expect(last.width, 560);
    expect(last.left - first.right, 2 * AppSpace.chromeInset);
    // Still under the page's title, at the content's left edge; the room to their right stays empty.
    final Rect room = tester.getRect(find.byType(StudentDeskPage));
    expect(first.left - room.left, lessThan(room.right - last.right));
    expect(cutIn(find.byType(SettingsScreen)), isEmpty);
    expect(tester.takeException(), isNull);
  });

  // ─── 8b: under 1024 every word is the phone's ───────────────────────────────────────────────────────────────────

  testOnDesktop('8b at 1023 wide the phone\'s words stay: "this phone", Haptics, "a bid sheet"', (
    WidgetTester tester,
  ) async {
    await openStudent(tester, 1023);
    await openAddress(tester, RoutePaths.settings);
    final Finder page = find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first;
    Future<void> show(Finder target) async {
      await tester.scrollUntilVisible(target, 300, scrollable: page);
      await tester.pumpAndSettle();
    }

    expect(find.textContaining('The iPhone\'s Reduce Transparency and Increase Contrast switches force Solid.'),
        findsOneWidget);
    await show(find.textContaining('Phone notifications are not sent yet.'));
    await show(keyed('settings-haptics'));
    expect(find.text('Small taps from the phone when you choose, save or sign in'), findsOneWidget);
    await show(keyed('settings-demo-rival'));
    expect(find.textContaining('seconds after you open a bid sheet'), findsOneWidget);
    await show(keyed('settings-demo-server'));
    expect(find.textContaining('Accounts stay on this phone'), findsOneWidget);
    expect(find.textContaining('live in this phone\'s memory'), findsOneWidget);
    // The sign-out question is the phone's sheet, with the phone's words.
    await landOn(tester, RoutePaths.account);
    final Finder account = find.descendant(of: find.byType(AccountScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(keyed('account-sign-out'), 400, scrollable: account);
    await tester.pumpAndSettle();
    await tester.tap(keyed('account-sign-out'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(keyed('sign-out-words')).data,
      'To come back, sign in again. Your account and your bookmarks stay on this phone.',
    );
    expect(tester.takeException(), isNull);
  });

  testOnPhone('8b on the phone Settings keeps its words and its Haptics switch, in one column', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await openAddress(tester, RoutePaths.settings);
    final Finder page = find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first;
    Future<void> show(Finder target) async {
      await tester.scrollUntilVisible(target, 300, scrollable: page);
      await tester.pumpAndSettle();
    }

    expect(keyed('settings-column-yours'), findsNothing);
    expect(find.textContaining('The iPhone\'s Reduce Transparency and Increase Contrast switches force Solid.'),
        findsOneWidget);
    await show(keyed('settings-haptics'));
    expect(find.text('Small taps from the phone when you choose, save or sign in'), findsOneWidget);
    await show(keyed('settings-demo-server'));
    expect(find.textContaining('live in this phone\'s memory'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('8b the message dialog\'s demo line says "this device" in a laptop-width window', () {
    expect(
      demoPeerNote('nobody-simulated', 'Dov Brenner', repliesOn: true, laptop: true),
      'Demo: messages stay on this device. Sign in as Dov Brenner to read it and answer.',
    );
    expect(
      demoPeerNote('nobody-simulated', 'Dov Brenner', repliesOn: true),
      'Demo: messages stay on this phone. Sign in as Dov Brenner to read it and answer.',
    );
  });

  // ─── 14: the state's words, and Delete in the row ───────────────────────────────────────────────────────────────

  test('14 a deleted listing\'s state never disagrees with what its seller said became of it', () {
    ListingSale sale(SaleOutcome? outcome) => ListingSale(listingId: 'x', locked: false, outcome: outcome);
    expect(takenDownStateWord(null), 'Deleted');
    expect(takenDownStateWord(sale(null)), 'Deleted');
    expect(takenDownStateWord(sale(SaleOutcome.soldToStudent)), 'Sold');
    expect(takenDownStateWord(sale(SaleOutcome.soldToSomeoneElse)), 'Sold');
    expect(takenDownStateWord(sale(SaleOutcome.didNotSell)), 'Did not sell');
  });

  testOnDesktop('14 Delete in a listing\'s row asks what the edit form\'s Delete asks, then "Did it sell?"; the '
      'state follows what the seller says', (WidgetTester tester) async {
    await openStudent(tester, 1280);
    await openAddress(tester, RoutePaths.account);
    final List<String> up = keysStarting('account-delete-').map((String k) => k.substring(15)).toList();
    expect(up.length, greaterThanOrEqualTo(2), reason: 'two listings to delete, one each way');
    final String byForm = demoShelfListingId;
    final String byRow = up.firstWhere((String id) => id != byForm);

    /// The words of the question on screen, top to bottom.
    List<String> question() => wordsIn(find.byType(ConfirmSheet));

    // From the edit form.
    await click(tester, 'account-edit-$byForm');
    await click(tester, 'post-delete');
    final List<String> formAsks = question();
    expect(formAsks.first, 'Delete this listing?');
    expect(find.ancestor(of: find.byType(ConfirmSheet), matching: find.byType(DashDesktop)), findsOneWidget);
    await click(tester, 'delete-confirm');
    expect(find.byType(DidItSellSheet), findsOneWidget);
    await click(tester, 'sale-not-now');
    await tester.pump();
    final String formSays = wordsIn(keyed('toast')).join(' ');
    await toastGone(tester);

    // From the row: the same question, word for word, as a dialog; "Keep it" keeps the listing.
    await click(tester, 'account-delete-$byRow');
    expect(question(), formAsks);
    expect(find.ancestor(of: find.byType(ConfirmSheet), matching: find.byType(DashDesktop)), findsOneWidget);
    await click(tester, 'delete-cancel');
    expect(keyed('account-listing-$byRow'), findsOneWidget);
    expect(keyed('account-down-$byRow'), findsNothing);
    // Confirm: it is taken down, and "Did it sell?" is asked, as after the form's.
    await click(tester, 'account-delete-$byRow');
    await click(tester, 'delete-confirm');
    expect(find.byType(DidItSellSheet), findsOneWidget);
    expect(find.ancestor(of: find.byType(DidItSellSheet), matching: find.byType(DashDesktop)), findsOneWidget);
    await click(tester, 'sale-not-now');
    await tester.pump();
    expect(wordsIn(keyed('toast')).join(' '), formSays);
    expect(formSays, 'Listing deleted. Bookmarks show it as no longer available for 30 days.');
    await toastGone(tester);
    expect(keyed('account-listing-$byRow'), findsNothing);
    expect(keyed('account-down-$byRow'), findsOneWidget);
    expect(find.byType(AccountScreen), findsOneWidget, reason: 'the page it was asked from is still the page');

    // Nothing said yet: "Deleted", and "Did it sell?" at the row's end.
    LcmBadge state() => tester.widget<LcmBadge>(keyed('account-down-state-$byRow'));
    expect(state().label, 'Deleted');
    expect(keyed('account-sale-$byRow'), findsNothing);
    // "It did not sell": the state says it, once.
    await click(tester, 'account-sale-ask-$byRow');
    await click(tester, 'sale-choice-not-sold');
    await click(tester, 'sale-save');
    await toastGone(tester);
    await tester.pumpAndSettle();
    expect(state().label, 'Did not sell');
    expect(keyed('account-sale-$byRow'), findsNothing, reason: 'the state has said all of it');
    expect(wordsIn(keyed('account-down-$byRow')).where((String w) => w == 'Did not sell'), hasLength(1));
    expect(cutIn(keyed('account-down-$byRow')), isEmpty);
    // Changed to sold: "Sold", and under the title what the seller said.
    await click(tester, 'account-sale-change-$byRow');
    await click(tester, 'sale-choice-someone-else');
    await click(tester, 'sale-save');
    await toastGone(tester);
    await tester.pumpAndSettle();
    expect(state().label, 'Sold');
    expect(tester.widget<Text>(keyed('account-sale-$byRow')).data, soldNoBuyerWords);
    expect(tester.takeException(), isNull);
  });

  testOnDesktop('14 a listing\'s row and a service\'s row end the same way: Edit, an upright line, the red button', (
    WidgetTester tester,
  ) async {
    Rect of(String key) => tester.getRect(keyed(key));

    /// How a row ends: its Edit's size, the red button's height, the room between the two (the upright line and
    /// its margins), the margin after the red one, and how far Edit is from the middle of the row's height.
    List<double> ending({required String row, required String edit, required String red}) => <double>[
          of(edit).width,
          of(edit).height,
          of(red).height,
          of(red).left - of(edit).right,
          of(row).right - of(red).right,
          (of(edit).center.dy - of(row).center.dy).abs().roundToDouble(),
        ];

    // A listing's row, on the demo student's page.
    await openStudent(tester, 1280);
    await openAddress(tester, RoutePaths.account);
    const String l = demoShelfListingId;
    final List<double> listing =
        ending(row: 'account-listing-$l', edit: 'account-edit-$l', red: 'account-delete-$l');
    expect(tester.widget<DeskButton>(keyed('account-edit-$l')).icon, isNull);
    expect(listing.sublist(1), <double>[AppDesk.rowControl, AppDesk.rowControl, 2 * AppSpace.s8 + 1,
        AppDesk.tableSide, 0]);
    // A service's row, on the demo owner's page, in a window of the same width: the same numbers.
    await tester.pumpWidget(const SizedBox());
    await openStudent(tester, 1280, accountId: demoOwnerId);
    await openAddress(tester, RoutePaths.account);
    final String s = keysStarting('account-service-edit-').first.substring(21);
    expect(
      ending(row: 'account-service-$s', edit: 'account-service-edit-$s', red: 'account-service-delete-$s'),
      listing,
    );
    expect(tester.widget<DeskButton>(keyed('account-service-delete-$s')).colour, AppColors.danger);
    expect(tester.widget<DeskButton>(keyed('account-service-edit-$s')).icon, isNull);
  });

  // ─── Export F's look, P5: the titles keep their room beside "Taken down by LCM staff" ───────────────────────────

  /// Signs in and opens Account with "Brass desk reading lamp" among My listings: one its student deleted (its row
  /// asks "Did it sell?" where Change goes), one LCM staff took down ([byStaff]), and one that is an auction that ended
  /// with bids ([asks]: "Did it sell?" beside Delete).
  Future<void> openLamps(WidgetTester tester, {required bool byStaff, required bool asks}) async {
    await openStudent(tester, 1024);
    Listing lamp(String id, {bool deleted = false, bool byStaff = false, Auction? auction}) => Listing(
          id: id,
          title: 'Brass desk reading lamp',
          price: 20,
          categorySlug: 'other',
          condition: ListingCondition.good,
          description: 'Solid brass.',
          seller: currentStudent,
          pickupSpot: '',
          postedAt: appTestNow.subtract(const Duration(days: 3)),
          photoCount: 1,
          auction: auction,
          status: deleted ? ListingStatus.unbrowsable : ListingStatus.available,
          removedAt: deleted ? appTestNow.subtract(const Duration(days: 1)) : null,
          takenDownByStaff: byStaff,
        );
    final PostedListings posted = containerOf(tester).read(postedListingsProvider.notifier)
      ..add(lamp('new-3', deleted: true));
    if (byStaff) posted.add(lamp('new-1', deleted: true, byStaff: true));
    if (asks) {
      final DateTime ended = appTestNow.subtract(const Duration(hours: 1));
      posted.add(lamp('new-2', auction: Auction(currentBid: 30, bidCount: 2, endsAt: ended)));
    }
    await openAddress(tester, RoutePaths.account);
  }

  /// Every button of My listings is at its row's end, in the middle of its height; or, [under], under its title.
  void expectButtons(WidgetTester tester, {required bool under, required String reason}) {
    final Finder table = keyed('account-listings-table');
    for (final Element e in find.descendant(of: table, matching: find.byType(DeskGroupTableRow)).evaluate()) {
      final Finder row = find.byElementPredicate((Element other) => identical(other, e));
      final Finder buttons = find.descendant(of: row, matching: find.byType(DeskButton));
      if (buttons.evaluate().isEmpty) continue;
      final Rect box = tester.getRect(row);
      final Rect title = tester.getRect(find.descendant(of: row, matching: find.byType(WholeWordText)));
      final Rect first = tester.getRect(buttons.first);
      final Rect last = tester.getRect(buttons.last);
      if (under) {
        expect(first.left, closeTo(title.left, 0.5), reason: reason);
        expect(first.top, greaterThanOrEqualTo(title.bottom), reason: reason);
        expect(last.bottom, lessThan(box.bottom), reason: reason);
      } else {
        expect(last.right, closeTo(box.right - AppDesk.tableSide, 0.5), reason: reason);
        expect(last.center.dy, closeTo(box.center.dy, 1), reason: reason);
        expect(first.left, greaterThan(title.right), reason: reason);
      }
    }
    // Rows of both kinds were among them.
    expect(keyed('account-edit-$demoShelfListingId'), findsOneWidget, reason: reason);
    expect(keyed('account-sale-ask-new-3'), findsOneWidget, reason: reason);
  }

  for (final bool asks in <bool>[false, true]) {
    testOnDesktop('My listings\' titles keep 140 points or more beside "Taken down by LCM staff"'
        '${asks ? ' and "Did it sell?"' : ''}: the buttons go under them where they must', (WidgetTester tester) async {
      await openLamps(tester, byStaff: true, asks: asks);
      final Finder table = keyed('account-listings-table');
      final Finder titles = find.descendant(of: table, matching: find.byType(WholeWordText));
      for (final double width in <double>[1024, 1200, 1280, 1360, 1440, 1920]) {
        await useWindow(tester, Size(width, 900));
        // Each title's column: the room its cell gives it.
        for (final Element e in titles.evaluate()) {
          final Finder title = find.byElementPredicate((Element other) => identical(other, e));
          final double room = tester.getSize(find.ancestor(of: title, matching: find.byType(Align)).first).width;
          expect(room, greaterThanOrEqualTo(width == 1024 ? 180 : 140), reason: 'at $width');
        }
        // With the buttons at the rows' end a window 1280 wide leaves the titles 148 points: enough, so they stay
        // there, as the owner reviewed them, and a title of four words may take a second line.
        expectButtons(tester, under: width <= (asks ? 1360 : 1200), reason: 'at $width');
        final Finder lamp = find.descendant(of: keyed('account-down-new-1'), matching: find.byType(WholeWordText));
        expect(linesOf(tester, lamp), lessThanOrEqualTo(2), reason: 'at $width');
        // The state whole, under its heading.
        expect(cutIn(table), isEmpty, reason: 'at $width');
        final Rect state = tester.getRect(keyed('account-down-state-new-1'));
        expect(state.left, closeTo(tester.getRect(find.descendant(of: table, matching: find.text('STATE'))).left, 0.5));
      }
      expect(tester.takeException(), isNull);
    });

    testOnDesktop('with nothing taken down by staff My listings\' buttons are at the rows\' end at every width'
        '${asks ? ', beside "Did it sell?" too' : ''}', (WidgetTester tester) async {
      await openLamps(tester, byStaff: false, asks: asks);
      for (final double width in <double>[1024, 1200, 1280, 1360, 1440, 1920]) {
        await useWindow(tester, Size(width, 900));
        expectButtons(tester, under: false, reason: 'at $width');
      }
      expect(tester.takeException(), isNull);
    });
  }

  // ─── 16: nothing destructive arrives under a resting mouse ──────────────────────────────────────────────────────

  testOnDesktop('16 after a pin or an unpin the row that slides under the mouse shows no Pin and no Delete until '
      'the mouse moves; a click in the same place deletes nothing', (WidgetTester tester) async {
    await openStudent(tester, 1280);
    final TestGesture mouse = await aMouse(tester);
    await clickWith(tester, mouse, keyed('tab-chats'));
    final List<Conversation> all = chats(tester);
    expect(all.length, greaterThanOrEqualTo(3));
    final String id = all.last.id;
    Finder row(String chat) => keyed('chat-row-$chat');
    List<String> buttons() => <String>[...keysStarting('chat-pin-'), ...keysStarting('chat-unpin-'),
        ...keysStarting('chat-delete-')];
    String? rowUnder(Offset at) {
      for (final Conversation c in chats(tester)) {
        if (tester.getRect(row(c.id)).contains(at)) return c.id;
      }
      return null;
    }

    List<String> pinned() =>
        containerOf(tester).read(chatArchiveProvider).pinned.map((Conversation c) => c.id).toList();

    // Pin the last row with the mouse. The rows move; the mouse does not; no row shows a button.
    await hover(tester, mouse, row(id));
    expect(buttons(), <String>['chat-pin-$id', 'chat-delete-$id']);
    await clickWith(tester, mouse, keyed('chat-pin-$id'));
    expect(pinned(), <String>[id]);
    expect(buttons(), isEmpty);

    // On to the pinned row, at the top: a real move, so its buttons show. Unpin it.
    await hover(tester, mouse, row(id));
    expect(buttons(), <String>['chat-unpin-$id', 'chat-delete-$id']);
    final Offset rest = tester.getCenter(keyed('chat-unpin-$id'));
    await clickWith(tester, mouse, keyed('chat-unpin-$id'));
    expect(pinned(), isEmpty);
    // Another conversation's row now stands where the mouse rests, exactly where its own Pin would be...
    final String? under = rowUnder(rest);
    expect(under, isNotNull);
    expect(under, isNot(id));
    // ...and shows neither button.
    expect(buttons(), isEmpty);
    // A second click in the same place: no question, nothing pinned, nothing deleted. It opens that conversation.
    await clickInPlace(tester, mouse, rest);
    expect(find.byType(ConfirmSheet), findsNothing);
    expect(pinned(), isEmpty);
    expect(chats(tester).map((Conversation c) => c.id), all.map((Conversation c) => c.id));
    expect(addressNow(tester), RoutePaths.chat(under!));
    // The conversation's own copy of the list keeps the hold: a third click in the same place pins nothing.
    expect(buttons(), isEmpty);
    await clickInPlace(tester, mouse, rest);
    expect(pinned(), isEmpty);
    expect(find.byType(ConfirmSheet), findsNothing);
    // A tremor is not a move.
    await mouse.moveTo(rest + const Offset(2, 1));
    await tester.pumpAndSettle();
    expect(buttons(), isEmpty);
    // The mouse moves on: the row it is on shows its two buttons again.
    await mouse.moveTo(rest + const Offset(-40, 0));
    await tester.pumpAndSettle();
    expect(buttons(), <String>['chat-pin-$under', 'chat-delete-$under']);
    expect(tester.takeException(), isNull);
  });

  testOnDesktop('16 after a conversation is deleted no row shows its buttons until the mouse moves', (
    WidgetTester tester,
  ) async {
    await openStudent(tester, 1280);
    final TestGesture mouse = await aMouse(tester);
    await clickWith(tester, mouse, keyed('tab-chats'));
    final List<Conversation> all = chats(tester);
    final String id = all.first.id;
    await hover(tester, mouse, keyed('chat-row-$id'));
    await clickWith(tester, mouse, keyed('chat-delete-$id'));
    await clickWith(tester, mouse, keyed('chat-delete-confirm'));
    await clickWith(tester, mouse, keyed('chat-delete-final'));
    expect(chats(tester).map((Conversation c) => c.id), isNot(contains(id)));
    expect(keysStarting('chat-delete-'), isEmpty);
    expect(keysStarting('chat-pin-'), isEmpty);
    // Onto a row: they show.
    await hover(tester, mouse, keyed('chat-row-${chats(tester).first.id}'));
    expect(keysStarting('chat-delete-'), hasLength(1));
    expect(tester.takeException(), isNull);
  });

  // ─── 16: the day ────────────────────────────────────────────────────────────────────────────────────────────────

  test('16 the pane\'s line between messages says the day and the time', () {
    final DateTime now = DateTime(2026, 12, 2, 12);
    expect(chatDayAndTime(DateTime(2026, 12, 2, 9, 5), now), 'Today, 9:05 AM');
    expect(chatDayAndTime(DateTime(2026, 12, 2, 0, 0), now), 'Today, 12:00 AM');
    expect(chatDayAndTime(DateTime(2026, 12, 1, 23, 59), now), 'Yesterday, 11:59 PM');
    expect(chatDayAndTime(DateTime(2026, 11, 30, 2, 5), now), 'Mon 30 Nov, 2:05 AM');
    expect(chatDayAndTime(DateTime(2026, 1, 4, 14, 30), now), 'Sun 4 Jan, 2:30 PM');
    expect(chatDayAndTime(DateTime(2025, 12, 31, 18, 0), now), 'Wed 31 Dec 2025, 6:00 PM');
  });

  testOnPhone('16 on the phone the line between messages is the time alone, as it was', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await openAddress(tester, RoutePaths.chat(demoBoughtChatId));
    final List<String> stamps = <String>[
      for (final String key in keysStarting('chat-time-')) tester.widget<Text>(keyed(key)).data!,
    ];
    expect(stamps, isNotEmpty);
    for (final String stamp in stamps) {
      expect(RegExp(r'^\d{1,2}:\d{2} (AM|PM)$').hasMatch(stamp), isTrue, reason: stamp);
    }
    // And the buyer's banner is as wide as the screen has room for, its link at its end, as it was.
    final Rect banner = tester.getRect(keyed('chat-seller-rating'));
    expect(banner.left, AppSpace.gutter);
    expect(banner.right, phoneSize.width - AppSpace.gutter);
  });

  // ─── The middle number's word, on the phone too ─────────────────────────────────────────────────────────────────

  testOnPhone('on the phone the middle number says "Bookmarked items", whole, and the three figures share a line', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await openAddress(tester, RoutePaths.account);
    expect(wordsIn(keyed('account-stat-saved')).last, 'Bookmarked items');
    expect(cutIn(keyed('account-stat-saved')), isEmpty);
    final List<Rect> boxes = <Rect>[
      for (final String key in <String>['listings', 'saved', 'viewed']) tester.getRect(keyed('account-stat-$key')),
    ];
    expect(boxes.map((Rect b) => b.height).toSet(), hasLength(1), reason: 'one height, whatever a word needs');
    final List<double> figureTops = <double>[
      for (final String key in <String>['listings', 'saved', 'viewed'])
        tester.getRect(find.descendant(of: keyed('account-stat-$key'), matching: find.byType(RichText)).first).top,
    ];
    expect(figureTops.toSet(), hasLength(1), reason: 'the figures on one line');
    // The word is inside its box.
    final Rect word = tester.getRect(find.text('Bookmarked items'));
    expect(word.left, greaterThanOrEqualTo(boxes[1].left));
    expect(word.right, lessThanOrEqualTo(boxes[1].right));
    expect(word.bottom, lessThanOrEqualTo(boxes[1].bottom));
    expect(tester.takeException(), isNull);
  });
}
