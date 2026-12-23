// The fixes from the sale ratings' laptop review (windows 1024 x 768, 1280 x 800 and 1440 x 900):
//   L2  "Delete this listing?" is a dialog in a laptop's window, as "Did it sell?" after it is;
//   L3  every toast in a laptop's window is the dashboards' toast: narrow and low; the phone's is as it was. (Updated
//       2026-12-15 to the frame's one rule, toast.dart: ONE low resting place on every page, the tab bar's offset no
//       longer applies, and the middle is the page's room beside the rail, not the window's; it is as wide as its
//       words, at most toastDeskWidth. Until then this pinned "just above the bar" and the window's middle.)
//   L4  a deleted listing's page keeps no empty band where the action bar would be, and its buyer's banner shows;
//   L5  the service page's folded ratings row ends where what it opens ends;
//   L6  "Ratings about you" says the kind of thing in the For column: Sale of “…”, Looking For post “…”;
//   L7  "Did it sell?" and both rating dialogs can be worked from the keyboard alone (the star picker too);
//   L8  "It sold" with nobody to name is recorded as "Sold. No buyer named.";
//   L9  "Did it sell?" names the listing, and is asked after the Edit page has gone;
//   L10 "Did it sell?" in My listings sits where Change goes, in the same style;
//   L11 saving a service rating does not move the page (and, since 2026-12-15, the laptop's paper does not scroll
//       inside itself at all: the page does, so it has no scrolling top to fade);
//   L12 the rating dialogs keep still while their box fills;
//   L13 "Pick a star", and "not shown with them";
//   L14 the deleted page's grey box lines up with the panels; the bell's sale ask has no full stop; a rating's last
//       two words stay together; the staff rail's count does not bite the selected pill; the bare address "/" goes
//       to the app's start.
//
// The words are drawn in Roboto (support/real_font.dart), so what is measured is what a reader sees.
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/chrome_backing.dart';
import 'package:lcm/core/widgets/confirm_sheet.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_layout.dart';
import 'package:lcm/core/widgets/star_picker.dart';
import 'package:lcm/core/widgets/toast.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/features/auth/data/demo_sales.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/auth/presentation/login_screen.dart';
import 'package:lcm/features/auth/presentation/rate_seller_sheet.dart';
import 'package:lcm/features/businesses/presentation/rate_service_sheet.dart';
import 'package:lcm/features/listings/data/listing_sales.dart';
import 'package:lcm/features/listings/presentation/did_it_sell_sheet.dart';
import 'package:lcm/features/listings/presentation/home_screen.dart';
import 'package:lcm/features/listings/presentation/post_listing_screen.dart';
import 'package:lcm/features/notifications/data/rating_notifications.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';

/// The three laptop windows the review used.
const List<Size> laptops = <Size>[Size(1024, 768), Size(1280, 800), Size(1440, 900)];

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

String wordsOf(WidgetTester tester, String key) => tester.widget<Text>(keyed(key)).data!;

/// True when the keyboard is on the thing with [key] (or on something inside it).
bool keyboardOn(WidgetTester tester, String key) {
  final BuildContext? at = FocusManager.instance.primaryFocus?.context;
  if (at is! Element) return false;
  final Element target = tester.element(keyed(key));
  if (identical(at, target)) return true;
  bool inside = false;
  at.visitAncestorElements((Element e) {
    inside = identical(e, target);
    return !inside;
  });
  return inside;
}

/// Which of [keys] the keyboard is on, or null for none of them.
String? keyboardOnOneOf(WidgetTester tester, List<String> keys) {
  for (final String key in keys) {
    if (keyboardOn(tester, key)) return key;
  }
  return null;
}

/// True when the thing with [key] draws the focus ring the buttons draw.
bool ringShows(WidgetTester tester, String key) => find
    .descendant(of: keyed(key), matching: find.byType(CustomPaint))
    .evaluate()
    .map((Element e) => (e.widget as CustomPaint).foregroundPainter)
    .whereType<DeskFocusRing>()
    .any((DeskFocusRing ring) => ring.show);

Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

/// Presses Tab until the keyboard is on [last] (at most [most] times), and returns every one of [keys] it was on,
/// in order.
Future<List<String>> tabThrough(WidgetTester tester, List<String> keys, String last, {int most = 12}) async {
  final List<String> visited = <String>[];
  for (int i = 0; i < most; i++) {
    await press(tester, LogicalKeyboardKey.tab);
    final String? on = keyboardOnOneOf(tester, keys);
    if (on != null && (visited.isEmpty || visited.last != on)) visited.add(on);
    if (on == last) break;
  }
  return visited;
}

/// Opens the demo student's listing [id] in the Edit page from My listings (Account), the one place it opens from,
/// and presses Delete: "Delete this listing?" opens. [openAccount] false: Account is showing already.
Future<void> askToDelete(WidgetTester tester, String id, {bool openAccount = true}) async {
  if (openAccount) await openAddress(tester, RoutePaths.account);
  await openAddress(tester, RoutePaths.editListing(id));
  await tester.ensureVisible(keyed('post-delete'));
  await tester.pumpAndSettle();
  await tester.tap(keyed('post-delete'));
  await tester.pumpAndSettle();
}

/// The open service page's paper: how far it has scrolled.
double paperScrolled(WidgetTester tester) {
  // In the students' laptop frame the paper never scrolls inside itself: the whole page does (2026-12-15).
  final Finder paper = find.descendant(of: keyed('flyer-paper-fade'), matching: find.byType(Scrollable));
  final Finder page = find.descendant(of: keyed('flyer-page-scroll'), matching: find.byType(Scrollable), matchRoot: true);
  return tester.state<ScrollableState>((paper.evaluate().isNotEmpty ? paper : page).first).position.pixels;
}

/// Opens the service b01 as the demo business owner (who may rate it) in a [size] window, with its ratings open.
Future<void> openRatableService(WidgetTester tester, Size size) async {
  await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
  await useWindow(tester, size);
  await openAddress(tester, RoutePaths.service('b01'));
  await tester.ensureVisible(keyed('flyer-ratings-fold'));
  await tester.pumpAndSettle();
  await tester.tap(keyed('flyer-ratings-fold'));
  await tester.pumpAndSettle();
}

/// The middle of the page's room, beside the students' rail: where a toast in a laptop's window centres.
double roomMiddle(WidgetTester tester, Size size) =>
    (tester.getRect(find.byKey(const Key('student-rail')).last).right + size.width) / 2;

Future<void> tapVisible(WidgetTester tester, String key) async {
  await tester.ensureVisible(keyed(key));
  await tester.pumpAndSettle();
  await tester.tap(keyed(key));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRealFontOnPhone);
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  for (final Size size in laptops) {
    final String at = '${size.width.round()} x ${size.height.round()}';

    group('at $at', () {
      testOnDesktop('L2 L9 L3 delete asks in a dialog, leaves the Edit page, then asks "Did it sell?" naming the '
          'listing; the toast after is narrow, in the middle and low', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await useWindow(tester, size);
        await askToDelete(tester, demoShelfListingId);
        // L2: a dialog in the middle of the window, as "Did it sell?" is.
        expect(find.byType(ConfirmSheet), findsOneWidget);
        expect(find.ancestor(of: find.byType(ConfirmSheet), matching: find.byType(DashDesktop)), findsOneWidget);
        expect(tester.widget(keyed('delete-confirm')), isA<DeskButton>());
        final Rect confirm = tester.getRect(find.byType(ConfirmSheet));
        expect(confirm.center.dx, closeTo(size.width / 2, 1));
        expect(confirm.bottom, lessThan(size.height - AppSpace.s24), reason: 'not pinned to the bottom');
        await click(tester, 'delete-confirm');
        // L9: the Edit page has gone before the question, and the question names the listing.
        expect(find.byType(PostListingScreen), findsNothing);
        expect(find.text('Ready to save. The listing changes at once.'), findsNothing);
        expect(find.byType(DidItSellSheet), findsOneWidget);
        expect(find.descendant(of: keyed('sale-listing'), matching: find.text('Bookshelf, 3-tier, white')),
            findsOneWidget);
        await click(tester, rowKeys(tester).first);
        await click(tester, 'sale-save');
        // L3: the toast after it, on Account: the dashboards' toast, in the middle of the page's room.
        final Rect toast = tester.getRect(keyed('toast'));
        expect(toast.width, lessThanOrEqualTo(toastDeskWidth));
        expect(toast.center.dx, closeTo(roomMiddle(tester, size), 1));
        expect(size.height - toast.bottom, closeTo(toastDeskGap, 1));
        await toastGone(tester);
      });

      testOnDesktop('L3 a toast from any page: narrow, in the middle of the page\'s room, and low in one place, '
          'whether or not the page has a tab bar on a phone', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await useWindow(tester, size);
        final BuildContext home = tester.element(find.byType(HomeScreen));
        showLcmToast(home, message: 'Removed from Bookmarks');
        await tester.pumpAndSettle();
        Rect toast = tester.getRect(keyed('toast'));
        expect(toast.width, lessThanOrEqualTo(toastDeskWidth));
        expect(toast.center.dx, closeTo(roomMiddle(tester, size), 1));
        // Was AppMetrics.contentBottomAllowance (above a phone's tab bar) until 2026-12-15: one place now.
        expect(size.height - toast.bottom, closeTo(toastDeskGap, 1));
        await toastGone(tester);
        showLcmToast(home, message: 'Saved.', bottomGap: toastGapWithoutTabBar);
        await tester.pumpAndSettle();
        toast = tester.getRect(keyed('toast'));
        expect(toast.width, lessThanOrEqualTo(toastDeskWidth));
        expect(toast.center.dx, closeTo(roomMiddle(tester, size), 1));
        expect(size.height - toast.bottom, closeTo(toastDeskGap, 1));
        await toastGone(tester);
      });

      testOnDesktop('L4 L14 a deleted listing\'s page: no band kept for an action bar, the buyer\'s banner in view, '
          'the grey box lined up with the panels', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await useWindow(tester, size);
        await openAddress(tester, RoutePaths.listing(demoBoughtListingId));
        final ChromeBacking backing = tester.widget<ChromeBacking>(find.byType(ChromeBacking).first);
        expect(backing.bottomCover, isNull, reason: 'only the home bar\'s strip, which a laptop does not have');
        final Rect banner = tester.getRect(keyed('detail-bought'));
        expect(banner.bottom, lessThanOrEqualTo(size.height), reason: 'in view on the first look');
        // The grey box, the seller's card (inset inside its panel) and the banner share their left and right edges.
        final Rect box = tester.getRect(keyed('detail-unavailable'));
        final Rect seller = tester.getRect(keyed('detail-seller'));
        expect(box.left, seller.left + AppSpace.chromeInset);
        expect(box.right, seller.right - AppSpace.chromeInset);
        expect(banner.left, box.left);
        expect(banner.right, box.right);
        // Under the last line, the room any pushed page leaves at its end, not room for an action bar.
        final List<double> ends = <double>[
          for (final SliverPadding p
              in tester.widgetList<SliverPadding>(find.byType(SliverPadding, skipOffstage: false)))
            if (p.padding case final EdgeInsets e when e.top == 0 && e.left == 0) e.bottom,
        ];
        expect(ends, contains(AppSpace.s40));
        expect(ends, isNot(contains(AppCards.actionBarHeight + AppCards.actionBarBottomGap + AppMetrics.chromeFade)));
        expect(tester.takeException(), isNull);
      });

      testOnDesktop('L5 L11 the ratings row ends where what it opens ends; saving a rating does not move the page',
          (WidgetTester tester) async {
        await openRatableService(tester, size);
        // L11: words never scroll under the paper's top edge here. Since 2026-12-15 the laptop's flyer is as tall as
        // its words and the whole page scrolls as one (a paper scrolling inside itself cut its ratings and its tear-off
        // strip), so the paper has no scrolling top to fade. (The phone's paper still scrolls inside and fades.)
        expect(keyed('flyer-paper-fade'), findsNothing);
        expect(find.descendant(of: keyed('flyer-paper'), matching: find.byType(Scrollable)), findsNothing);
        await tapVisible(tester, 'flyer-rate');
        expect(find.byType(RateServiceSheet), findsOneWidget);
        final double before = paperScrolled(tester);
        await tester.tap(keyed('rate-star-4'));
        await tester.pumpAndSettle();
        await tester.tap(keyed('rate-save'));
        await tester.pumpAndSettle();
        expect(find.byType(RateServiceSheet), findsNothing);
        expect(paperScrolled(tester), before, reason: 'the page stays where it is');
        // L5: the folded row's chevron and "Your rating" under it share their right edge (and their left).
        final Rect row = tester.getRect(keyed('flyer-ratings-row'));
        final Rect mine = tester.getRect(keyed('flyer-rate-mine'));
        expect(row.right, mine.right);
        expect(row.left, mine.left);
        expect(tester.getRect(keyed('flyer-ratings-chevron')).right, mine.right);
        await toastGone(tester);
      });

      testOnDesktop('L6 "Ratings about you": the For column names a sale and a Looking For post',
          (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true, clock: () => dashNow);
        await useWindow(tester, size);
        await openAddress(tester, RoutePaths.myRatings);
        expect(find.descendant(of: keyed('my-ratings-table'), matching: find.text('Sale of “Rain jacket, size M”')),
            findsOneWidget);
        // The demo business owner's ratings are for Looking For posts.
        await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
        await useWindow(tester, size);
        await openAddress(tester, RoutePaths.myRatings);
        final Iterable<String> fors = find
            .byType(DeskClip)
            .evaluate()
            .map((Element e) => (e.widget as DeskClip).text)
            .where((String t) => t.contains('“'));
        expect(fors, isNotEmpty);
        expect(fors.every((String f) => f.startsWith('Looking For post “')), isTrue, reason: '$fors');
        expect(tester.takeException(), isNull);
      });

      testOnDesktop('L8 L10 "It sold" with nobody to name reads "Sold. No buyer named."; "Did it sell?" sits where '
          'Change goes', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await useWindow(tester, size);
        // A listing nobody chatted about: "It sold".
        await askToDelete(tester, 'e9');
        await click(tester, 'delete-confirm');
        await click(tester, 'sale-choice-someone-else');
        await click(tester, 'sale-save');
        await toastGone(tester);
        // The shelf: "Not now" leaves it unanswered.
        await askToDelete(tester, demoShelfListingId, openAccount: false);
        await click(tester, 'delete-confirm');
        await click(tester, 'sale-not-now');
        await toastGone(tester);
        await tester.pumpAndSettle();
        await Scrollable.ensureVisible(tester.element(keyed('account-down-$demoShelfListingId')), alignment: 0.5);
        await tester.pumpAndSettle();
        expect(wordsOf(tester, 'account-sale-e9'), soldNoBuyerWords);
        expect(soldNoBuyerWords, 'Sold. No buyer named.');
        // "Did it sell?" at the row's right end, in Change's style, centred on its row like Change.
        final Rect ask = tester.getRect(keyed('account-sale-ask-$demoShelfListingId'));
        final Rect change = tester.getRect(keyed('account-sale-change-e9'));
        expect(ask.right, change.right);
        expect(ask.height, change.height);
        final Rect askRow = tester.getRect(keyed('account-down-$demoShelfListingId'));
        expect(ask.center.dy, closeTo(askRow.center.dy, 1));
        TextStyle styleIn(String key) =>
            tester.widget<Text>(find.descendant(of: keyed(key), matching: find.byType(Text))).style!;
        final TextStyle askStyle = styleIn('account-sale-ask-$demoShelfListingId');
        final TextStyle changeStyle = styleIn('account-sale-change-e9');
        expect(askStyle, changeStyle);
        // Not left under the chip any more: it starts right of the title's column.
        expect(ask.left, greaterThan(askRow.center.dx));
        await click(tester, 'account-sale-ask-$demoShelfListingId');
        expect(find.byType(DidItSellSheet), findsOneWidget);
      });

      testOnDesktop('L12 the rating dialogs keep their title and stars still while the box fills',
          (WidgetTester tester) async {
        const String long = 'One line of words that runs on. Another line of words that runs on and on. A third line '
            'of words. A fourth line of words that runs on. A fifth line of words that runs on and on. A sixth line '
            'of words that runs on and on and on. A seventh, to be sure.';
        await openRatableService(tester, size);
        await tapVisible(tester, 'flyer-rate');
        final double serviceTop = tester.getRect(keyed('rate-title')).top;
        final double serviceStars = tester.getRect(keyed('rate-star-1')).top;
        await tester.enterText(keyed('rate-text'), long);
        await tester.pumpAndSettle();
        expect(tester.getRect(keyed('rate-title')).top, serviceTop);
        expect(tester.getRect(keyed('rate-star-1')).top, serviceStars);
        await tester.tap(keyed('rate-cancel'));
        await tester.pumpAndSettle();

        await pumpApp(tester, signedIn: true);
        await useWindow(tester, size);
        await openAddress(tester, RoutePaths.chatRateSeller(demoBoughtChatId, demoBoughtListingId));
        final double sellerTop = tester.getRect(keyed('seller-rate-title')).top;
        await tester.enterText(keyed('seller-rate-text'), long);
        await tester.pumpAndSettle();
        expect(tester.getRect(keyed('seller-rate-title')).top, sellerTop);
        expect(tester.takeException(), isNull);
      });
    });
  }

  group('L7 from the keyboard alone, at 1280 x 800', () {
    const Size size = Size(1280, 800);

    testOnDesktop('"Did it sell?": Tab goes through each choice, then "Not now" and Save; Space picks; Enter saves',
        (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await useWindow(tester, size);
      await askToDelete(tester, demoShelfListingId);
      await click(tester, 'delete-confirm');
      final List<String> choices = rowKeys(tester);
      expect(
        choices,
        hasLength(5),
        reason: 'two students who asked about it, one whose request it answers, someone else, did not sell',
      );
      final List<String> all = <String>[...choices, 'sale-not-now', 'sale-save'];
      // Save is grey until a choice is made, so Tab passes it by for now: through the choices to "Not now".
      final List<String> first = await tabThrough(tester, all, 'sale-not-now');
      expect(first, <String>[...choices, 'sale-not-now']);
      // Back to the second student, with the ring the buttons show.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      for (int i = 0; i < choices.length - 1; i++) {
        await press(tester, LogicalKeyboardKey.tab);
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(keyboardOn(tester, choices[1]), isTrue);
      expect(ringShows(tester, choices[1]), isTrue);
      await press(tester, LogicalKeyboardKey.space);
      expect(tester.widget<DeskPressable>(
        find.descendant(of: keyed(choices[1]), matching: find.byType(DeskPressable)),
      ).selected, isTrue);
      expect(tester.widget<DeskButton>(keyed('sale-save')).onTap, isNotNull);
      // Enter on a choice picks it (it does not press Save).
      await press(tester, LogicalKeyboardKey.tab);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(DidItSellSheet), findsOneWidget);
      expect(tester.widget<DeskPressable>(
        find.descendant(of: keyed(choices[2]), matching: find.byType(DeskPressable)),
      ).selected, isTrue);
      // On to Save, and Enter saves.
      final List<String> rest = await tabThrough(tester, all, 'sale-save');
      expect(rest.last, 'sale-save');
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(DidItSellSheet), findsNothing);
      await toastGone(tester);
    });

    testOnDesktop('the service rating dialog: Tab reaches the stars, the arrows move, Space and Enter pick; then the '
        'box, Cancel and Save', (WidgetTester tester) async {
      await openRatableService(tester, size);
      await tapVisible(tester, 'flyer-rate');
      await starsByKeyboard(tester, prefix: 'rate', count: () => wordsOf(tester, 'rate-stars-words'));
      final List<String> rest = await tabThrough(
        tester,
        <String>['rate-star-4', 'rate-star-5', 'rate-text', 'rate-cancel', 'rate-save'],
        'rate-save',
      );
      expect(rest, <String>['rate-star-4', 'rate-star-5', 'rate-text', 'rate-cancel', 'rate-save']);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(RateServiceSheet), findsNothing);
      expect(find.byKey(const Key('flyer-rate-mine')), findsOneWidget);
      await toastGone(tester);
    });

    testOnDesktop('the seller rating dialog: the same, from the keyboard alone', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await useWindow(tester, size);
      await openAddress(tester, RoutePaths.chatRateSeller(demoBoughtChatId, demoBoughtListingId));
      expect(find.byType(RateSellerSheet), findsOneWidget);
      await starsByKeyboard(tester, prefix: 'seller-rate', count: () => wordsOf(tester, 'seller-rate-stars-words'));
      final List<String> rest = await tabThrough(
        tester,
        <String>[
          'seller-rate-star-4',
          'seller-rate-star-5',
          'seller-rate-text',
          'seller-rate-cancel',
          'seller-rate-save',
        ],
        'seller-rate-save',
      );
      expect(rest.last, 'seller-rate-save');
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(RateSellerSheet), findsNothing);
      expect(
        wordsOf(tester, 'chat-seller-rating-words'),
        'You bought this. Your rating of Chaim Weinberg: 3 stars, ${starWords[3]}.',
      );
    });

    testWidgets('the star picker itself (the settle page\'s): Left and Right stop at 1 and 5, and a tap on a phone '
        'leaves the keyboard where it was', (WidgetTester tester) async {
      int? picked;
      Future<void> pumpPicker(Size window) async {
        // An app around it, for the keys every app has (Tab moves on).
        await tester.pumpWidget(
          WidgetsApp(
            color: AppColors.brandBlue,
            builder: (BuildContext context, Widget? _) => MediaQuery(
              data: MediaQueryData(size: window),
              // The keyboard starts in the page, before the stars, as it does on a page that has just opened.
              child: FocusScope(
                autofocus: true,
                child: Center(
                  child: StatefulBuilder(
                    builder: (BuildContext context, StateSetter set) => StarPicker(
                      stars: picked,
                      words: starWords,
                      keyPrefix: 'star',
                      onPick: (int n) => set(() => picked = n),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }

      await pumpPicker(size);
      await press(tester, LogicalKeyboardKey.tab);
      expect(keyboardOn(tester, 'star-1'), isTrue);
      await press(tester, LogicalKeyboardKey.arrowLeft);
      expect(keyboardOn(tester, 'star-1'), isTrue, reason: 'stops at 1');
      for (int i = 0; i < 6; i++) {
        await press(tester, LogicalKeyboardKey.arrowRight);
      }
      expect(keyboardOn(tester, 'star-5'), isTrue, reason: 'stops at 5');
      expect(picked, isNull, reason: 'moving does not pick');
      await press(tester, LogicalKeyboardKey.enter);
      expect(picked, 5);
      await press(tester, LogicalKeyboardKey.arrowLeft);
      await press(tester, LogicalKeyboardKey.space);
      expect(picked, 4);
      expect(ringShows(tester, 'star-4'), isTrue);
      // A phone: a tap picks without taking the keyboard from where it was.
      await pumpPicker(phoneSize);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.tap(keyed('star-2'));
      await tester.pumpAndSettle();
      expect(picked, 2);
      expect(keyboardOn(tester, 'star-2'), isFalse);
    });
  });

  group('L9 L3 on the phone', () {
    testOnPhone('"Did it sell?" names the listing and opens after the Edit page has gone; the toast is the phone\'s',
        (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await askToDelete(tester, demoShelfListingId);
      expect(find.ancestor(of: find.byType(ConfirmSheet), matching: find.byType(DashDesktop)), findsNothing);
      await tester.tap(keyed('delete-confirm'));
      await tester.pumpAndSettle();
      expect(find.byType(PostListingScreen), findsNothing);
      expect(find.descendant(of: keyed('sale-listing'), matching: find.text('Bookshelf, 3-tier, white')),
          findsOneWidget);
      await tester.tap(keyed('sale-not-now'));
      await tester.pumpAndSettle();
      final Rect toast = tester.getRect(keyed('toast'));
      expect(toast.left, AppSpace.chromeInset);
      expect(toast.right, phoneSize.width - AppSpace.chromeInset);
      expect(phoneSize.height - toast.bottom, closeTo(phoneSafeBottom + AppMetrics.contentBottomAllowance, 1));
      await toastGone(tester);
    });
  });

  group('L13 L14 words', () {
    test('L13 "Pick a star", and the service sheet says "not shown with them"', () {
      expect(rateTapAStarWords, 'Pick a star: 1 is poor, 5 is excellent.');
      expect(rateSellerTapAStarWords, 'Pick a star: 1 is poor, 5 is excellent.');
      expect(
        rateWhoSeesWords,
        'Students see the stars and your words. Your name is not shown with them. College staff can see who wrote '
        'it.',
      );
    });

    test('L14 the bell\'s sale ask ends its first line with no full stop, as the others do', () {
      expect(saleAskTitle('Chaim Weinberg', 'Mini fridge'), 'Chaim Weinberg marked “Mini fridge” as sold to you');
      for (final String title in <String>[serviceRatedTitle, studentRatedTitle, ratingRemovedTitle]) {
        expect(title.endsWith('.'), isFalse);
      }
    });

    testOnDesktop('L14 a rating\'s words keep their last two together on the service page', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoStudentId, clock: () => dashNow);
      await useWindow(tester, const Size(1024, 768));
      await openAddress(tester, RoutePaths.service('b20'));
      await tapVisible(tester, 'flyer-ratings-fold');
      expect(find.textContaining('Calc II final.', skipOffstage: false), findsOneWidget);
      expect(find.textContaining('Calc II final.', skipOffstage: false), findsNothing);
    });
  });

  testOnDesktop('L14 at 1024 the staff rail\'s count sits on a white ring at the selected pill\'s edge', (
    WidgetTester tester,
  ) async {
    await openStaffDesktop(tester, size: const Size(1024, 768));
    await go(tester, DeskSection.ratings);
    final Finder ring = find.descendant(of: keyed('dash-nav-ratings'), matching: keyed('dash-rail-count-ring'));
    expect(ring, findsOneWidget);
    expect(find.descendant(of: ring, matching: keyed('dash-nav-ratings-count')), findsOneWidget);
    final DecoratedBox box = tester.widget<DecoratedBox>(ring);
    expect((box.decoration as ShapeDecoration).color, AppColors.surface);
    final Rect pill = tester.getRect(keyed('dash-nav-ratings'));
    final Rect tag = tester.getRect(ring);
    // Further out past the pill's right edge than it was (4 points), not over its middle, and no higher than it was,
    // so it does not reach the line above; the count inside is kept clear of the blue by the ring.
    expect(tag.right, closeTo(pill.right + AppSpace.s8, 1));
    expect(tag.left, greaterThan(pill.center.dx));
    expect(tag.right, lessThanOrEqualTo(tester.getRect(keyed('dash-rail')).right));
    expect(tag.top, greaterThanOrEqualTo(pill.top + 1 - AppSpace.s4));
  });

  group('L14 the bare address "/"', () {
    Future<String> goTo(WidgetTester tester, String address) async {
      containerOf(tester).read(appRouterProvider).go(address);
      await tester.pumpAndSettle();
      expect(find.textContaining('GoException'), findsNothing);
      return containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.uri.path;
    }

    testOnPhone('signed in: Home', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await goTo(tester, RoutePaths.account);
      expect(await goTo(tester, RoutePaths.root), RoutePaths.home);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testOnPhone('signed out: the sign-in screen', (WidgetTester tester) async {
      await pumpApp(tester);
      expect(await goTo(tester, RoutePaths.root), RoutePaths.login);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testOnDesktop('college staff: their dashboard', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoStaffId, clock: () => dashNow);
      await useWindow(tester, const Size(1280, 800));
      expect(await goTo(tester, RoutePaths.root), RoutePaths.admin);
    });
  });
}

/// The keys of the open "Did it sell?"'s choices, top to bottom.
List<String> rowKeys(WidgetTester tester) => <String>[
      for (final String id in rowIds(tester, 'sale-choice-')) 'sale-choice-$id',
    ];

/// In an open rating dialog whose stars' keys start with [prefix]: Tab to the first star, Right to the fourth and
/// Space picks it, Left to the third and Enter picks that. [count] reads the stars line.
Future<void> starsByKeyboard(WidgetTester tester, {required String prefix, required String Function() count}) async {
  final List<String> stars = <String>[for (int n = 1; n <= 5; n++) '$prefix-star-$n'];
  final List<String> first = await tabThrough(tester, stars, stars.first);
  expect(first, <String>[stars.first], reason: 'the stars are the first stop');
  expect(ringShows(tester, stars.first), isTrue);
  for (int i = 0; i < 3; i++) {
    await press(tester, LogicalKeyboardKey.arrowRight);
  }
  expect(keyboardOn(tester, stars[3]), isTrue);
  expect(count(), rateTapAStarWords, reason: 'moving does not pick');
  await press(tester, LogicalKeyboardKey.space);
  expect(count(), starsInWords(4));
  await press(tester, LogicalKeyboardKey.arrowLeft);
  expect(keyboardOn(tester, stars[2]), isTrue);
  await press(tester, LogicalKeyboardKey.enter);
  expect(count(), starsInWords(3));
}
