// The SERVICE pages after the reviewer's look at them in a real browser (2026-12-15): one test for each thing found,
// each of which fails on the pages as they were. In a laptop's window (1024, 1280 and 1440 wide) unless a test says
// a phone, with the words drawn in Roboto, the browser build's font (support/real_font.dart), so "cut" and "fits"
// mean what a reader sees.
//
//   1  a service's page with its ratings open: the whole page scrolls as one, the flyer hangs from near the top and
//      never scrolls inside itself, so no rating, title or tear-off strip is cut; the sheet beside it stays put;
//   2  the sheet beside the flyer: one arrangement for every service, and "Bookmark" → "Bookmarked" moves nothing;
//   4  the service form and the request form: two changes before the next redraw both reach the draft;
//   6  an unlisted service in Bookmarks keeps its name readable, with the notice under it (laptop and 390 phone);
//   7  the two forms' previews stay put while the fields scroll;
//   8  a chip leaves the Service Hub at its top when the board it filtered shows whole;
//   10 "Business dashboard" counts the services listed under it (laptop and phone);
//   11 one word for taking a service down, "Unlist", and a question that fits the service's state;
//   13 Escape closes a service's page and a request's page (and only the dialog, when one is open over it);
//   14 the tear-off tabs show the service's whole name;
//   16 the owner on their own service, at laptop width: spoken to as "you", no bookmark, the way to the edit form;
//   18 a board with little on it hangs in its middle, and its empty note names the laptop's Bookmark button;
//   19 the name box says how full it is, and My services never leaves one letter alone on a line;
//   20 a red sentence coming or going moves no field, and Where says its hint once;
//   21 choosing a chip moves no chip, and the bar's first line is full before it breaks;
//   22 the Business Owner chip starts level with the chip above it;
//   23 a service's three facts are as wide as their words need: the price is not broken in "line-up";
//   24 a service's page opened by its address hangs on the board's wall;
//   25 the hub's Bookmarked filter does not outlive a sign-out; a card answers the mouse; "Change your rating"
//      keeps Save grey until something changed;
//   P1 on a phone and a tablet "Ratings" ends at the paper's right margin;
//   P2 on a 390 phone the TOP RATED card shows its whole price, and the pinned bookmark covers what scrolls under it.
//
// To LOOK at what a test drew, run it with LCM_LOOK_DIR set to a folder: each `look` then writes a picture there.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/bookmark_disc.dart';
import 'package:lcm/core/widgets/confirm_sheet.dart';
import 'package:lcm/core/widgets/corkboard/board_desk.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/form_parts.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/core/widgets/student_desk.dart';
import 'package:lcm/core/widgets/whole_word_text.dart';
import 'package:lcm/features/account/presentation/account_screen.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/bounties/presentation/bounty_detail.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/demo_businesses.dart';
import 'package:lcm/features/businesses/presentation/board_layout.dart';
import 'package:lcm/features/businesses/presentation/bookmarked_services_tab.dart';
import 'package:lcm/features/businesses/presentation/business_card.dart';
import 'package:lcm/features/businesses/presentation/business_flyer.dart';
import 'package:lcm/features/businesses/presentation/my_services_section.dart';
import 'package:lcm/features/businesses/presentation/service_form_screen.dart';
import 'package:lcm/features/businesses/presentation/services_screen.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

/// The three laptop windows a reviewer looks at.
const List<Size> laptops = <Size>[Size(1024, 768), Size(1280, 800), Size(1440, 900)];

/// A narrow phone and a tablet held upright: both draw the phone's pages.
const Size narrowPhone = Size(390, 844);
const Size tablet = Size(768, 1024);

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

Rect rectOf(WidgetTester tester, String key) => tester.getRect(keyed(key));

String at(Size size) => '${size.width.round()} x ${size.height.round()}';

/// Signs in as [accountId] in a laptop's window of [size], on the dashboards' day (2 December 2026).
Future<void> openDesk(WidgetTester tester, Size size, {String accountId = demoStudentId}) async {
  await pumpApp(tester, sessionId: accountId, clock: () => dashNow);
  await useWindow(tester, size);
}

/// Signs in as [accountId] on a phone [size] points across (the reference phone's notch and home bar).
Future<void> openPhone(WidgetTester tester, Size size, {String accountId = demoStudentId}) async {
  await pumpApp(tester, sessionId: accountId, clock: () => dashNow);
  tester.view.physicalSize = size * phonePixelRatio;
  await tester.pumpAndSettle();
}

/// Goes to [address] as a pasted link or a reload would: that page alone, nothing under it.
Future<void> landOn(WidgetTester tester, String address) async {
  containerOf(tester).read(appRouterProvider).go(address);
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String key) async {
  await tester.tap(keyed(key));
  await tester.pumpAndSettle();
}

/// Brings the thing with [key] into view in whatever scrolls it, then taps it.
Future<void> tapShown(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(keyed(key)), alignment: 0.5);
  await tester.pumpAndSettle();
  await tap(tester, key);
}

Future<void> typeInto(WidgetTester tester, String key, String text) async {
  await Scrollable.ensureVisible(tester.element(keyed(key)), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.enterText(find.descendant(of: keyed(key), matching: find.byType(EditableText)), text);
  await tester.pumpAndSettle();
}

/// The room beside the rail: where the page in front is drawn.
Rect roomOf(WidgetTester tester) => tester.getRect(find.byType(StudentDesk).last);

/// What scrolls the thing with [key].
ScrollPosition scrollOf(WidgetTester tester, String key) => Scrollable.of(tester.element(keyed(key))).position;

/// Every text under [where] that ends cut ("…", or lines left out), as "label: words".
List<String> cutIn(Finder where, String label) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines &&
            e.findAncestorWidgetOfExactType<CupertinoTextField>() == null)
          '$label: ${(e.widget as RichText).text.toPlainText()}',
    ];

/// The words a [Text] with [key] shows.
String wordsOf(WidgetTester tester, String key) => tester.widget<Text>(keyed(key)).data!;

/// How many lines the text with [key] is drawn on.
int linesOf(WidgetTester tester, String key) {
  final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: keyed(key), matching: find.byType(RichText), matchRoot: true).first,
  );
  return paragraph.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: paragraph.text.toPlainText().length))
      .map((TextBox b) => b.top.round())
      .toSet()
      .length;
}

/// Writes a picture of the screen to the folder named by LCM_LOOK_DIR, when a run sets it (see the top of this file).
Future<void> look(WidgetTester tester, String name) async {
  final String? folder = Platform.environment['LCM_LOOK_DIR'];
  if (folder == null || folder.isEmpty) return;
  await tester.runAsync(() async {
    final RenderView view = tester.binding.renderViews.first;
    final OffsetLayer layer = view.debugLayer! as OffsetLayer;
    // One picture point for each of the screen's points, whatever the pretend screen's pixel density.
    final double density = tester.view.devicePixelRatio;
    final ui.Image image = await layer.toImage(Offset.zero & (view.size * density), pixelRatio: 1 / density);
    final ByteData? bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$folder/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

/// For [look] only: the icons' own font, so a picture shows icons and not empty boxes.
Future<void> loadIconsForLooking() async {
  if ((Platform.environment['LCM_LOOK_DIR'] ?? '').isEmpty) return;
  final File file =
      File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (!file.existsSync()) return;
  final Uint8List bytes = file.readAsBytesSync();
  await (FontLoader('MaterialIcons')..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)))).load();
}

/// A service a test adds to the practice copy: up on the Service Hub, run by somebody else.
Business madeUp(String id, String name, {String ownerId = 'owner-made-up'}) => Business(
      id: id,
      ownerId: ownerId,
      tenantId: demoStudent.tenantId,
      name: name,
      category: BusinessCategory.tailoring,
      ownerName: 'Pinchas Rosenzweig',
      classYear: 2027,
      description: 'A service made up for a test.',
      priceNote: r'$10',
      hours: 'Sundays',
      area: 'Dorm lobby',
      vouchCount: 0,
    );

void main() {
  setUpAll(() async {
    await loadRealFontOnPhone();
    await loadIconsForLooking();
  });
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  group('1: a service\'s page with its ratings open', () {
    for (final Size size in laptops) {
      testOnDesktop('at ${at(size)} the whole page scrolls as one: no rating, title or strip is cut; the sheet beside '
          'the flyer stays put; the dimmed board still closes it', (WidgetTester tester) async {
        await openDesk(tester, size);
        await tap(tester, 'tab-services');
        // Calc Clinic: seven ratings.
        await openAddress(tester, RoutePaths.service('b20'));
        final Rect folded = rectOf(tester, 'flyer-paper');
        final Rect side = rectOf(tester, 'flyer-side');
        final Rect name = rectOf(tester, 'flyer-name');
        // It hangs from near the top of the room (not from the middle of it), tops level with the sheet beside it.
        expect(folded.top, lessThan(100));
        expect(side.top, closeTo(folded.top, 0.5));
        // The flyer never scrolls inside itself here: the page does.
        expect(find.descendant(of: keyed('flyer-paper'), matching: find.byType(Scrollable)), findsNothing);
        final ScrollPosition page = scrollOf(tester, 'flyer-paper');
        expect(page.pixels, 0);

        await tap(tester, 'flyer-ratings-fold');
        await look(tester, '01-ratings-open-${size.width.round()}');
        final Rect open = rectOf(tester, 'flyer-paper');
        // Opening moved nothing: the same top edge, the name and the sheet where they were, the page not scrolled.
        expect(open.top, folded.top);
        expect(rectOf(tester, 'flyer-name'), name);
        expect(rectOf(tester, 'flyer-side'), side);
        expect(page.pixels, 0);
        // Every rating, and the strip, is whole on the paper: the paper is as tall as all of it.
        final List<String> ratings = rowIds(tester, 'flyer-rating-').where((String id) => id.startsWith('rating-')).toList();
        expect(ratings, hasLength(7));
        for (final String id in ratings) {
          final Rect row = rectOf(tester, 'flyer-rating-$id');
          expect(row.top, greaterThan(open.top), reason: id);
          expect(row.bottom, lessThan(open.bottom), reason: id);
        }
        final Rect strip = rectOf(tester, 'flyer-message');
        expect(strip.bottom, closeTo(open.bottom, 0.5));
        expect(strip.top, greaterThan(rectOf(tester, 'flyer-rating-${ratings.last}').bottom));
        expect(cutIn(keyed('flyer-paper'), 'flyer'), isEmpty);
        if (size.height >= 900) {
          // A tall window: seven ratings and the strip show whole under the header row, and nothing scrolls.
          expect(open.bottom, lessThanOrEqualTo(size.height - deskGutterFor(size)));
          expect(page.maxScrollExtent, 0);
        } else {
          // Seven ratings are taller than the window: the page scrolls, to the flyer's very end and its margin.
          expect(open.bottom, greaterThan(size.height));
          expect(page.maxScrollExtent, closeTo(open.bottom + deskGutterFor(size) - size.height, 0.5));
          page.jumpTo(page.maxScrollExtent);
          await tester.pumpAndSettle();
          await look(tester, '01-ratings-end-${size.width.round()}');
          final Rect atEnd = rectOf(tester, 'flyer-paper');
          expect(atEnd.top, closeTo(open.top - page.maxScrollExtent, 0.5));
          // The strip shows whole in the window, with the page's margin under it.
          final Rect stripAtEnd = rectOf(tester, 'flyer-message');
          expect(stripAtEnd.bottom, closeTo(size.height - deskGutterFor(size), 0.5));
          expect(stripAtEnd.top, greaterThan(0));
        }
        // The sheet beside it has not moved, and its buttons still work where they are.
        expect(rectOf(tester, 'flyer-side'), side);
        await tap(tester, 'flyer-bookmark');
        expect(containerOf(tester).read(bookmarkedBusinessIdsProvider), contains('b20'));
        expect(rectOf(tester, 'flyer-side'), side);
        // Folding from there lets the page come back as far as the folded flyer needs: nothing is left cut.
        await tester.ensureVisible(keyed('flyer-ratings-fold'));
        await tester.pumpAndSettle();
        await tap(tester, 'flyer-ratings-fold');
        expect(keyed('flyer-ratings-open'), findsNothing);
        expect(page.pixels, 0);
        expect(rectOf(tester, 'flyer-paper'), folded);
        // The dimmed board beside the papers closes the page.
        final Rect room = roomOf(tester);
        await tester.tapAt(Offset(room.left + 6, size.height - 6));
        await tester.pumpAndSettle();
        expect(find.byType(BusinessFlyer), findsNothing);
        expect(find.byType(ServicesScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testOnDesktop('scrolled part of the way, the dimmed board under the papers still closes the page', (
      WidgetTester tester,
    ) async {
      await openDesk(tester, const Size(1280, 800));
      await tap(tester, 'tab-services');
      await openAddress(tester, RoutePaths.service('b20'));
      await tap(tester, 'flyer-ratings-fold');
      final ScrollPosition page = scrollOf(tester, 'flyer-paper');
      page.jumpTo(120);
      await tester.pumpAndSettle();
      // Under the sheet beside the flyer there is only the dimmed board.
      final Rect side = rectOf(tester, 'flyer-side');
      await tester.tapAt(Offset(side.center.dx, side.bottom + 80));
      await tester.pumpAndSettle();
      expect(find.byType(BusinessFlyer), findsNothing);
    });

    testOnPhone('on a phone the paper still holds its top edge and scrolls inside itself', (WidgetTester tester) async {
      await openPhone(tester, narrowPhone);
      await openAddress(tester, RoutePaths.service('b20'));
      final double top = rectOf(tester, 'flyer-paper').top;
      expect(find.descendant(of: keyed('flyer-paper-fade'), matching: find.byType(Scrollable)), findsWidgets);
      expect(keyed('flyer-page-scroll'), findsNothing);
      await tester.ensureVisible(keyed('flyer-ratings-fold'));
      await tester.pumpAndSettle();
      final double before = rectOf(tester, 'flyer-paper').top;
      await tap(tester, 'flyer-ratings-fold');
      expect(rectOf(tester, 'flyer-paper').top, before);
      expect(before, top);
      expect(tester.takeException(), isNull);
    });
  });

  group('2: the sheet beside the flyer', () {
    for (final Size size in laptops) {
      testOnDesktop('at ${at(size)} one arrangement for every service, and "Bookmark" turning into "Bookmarked" moves '
          'nothing', (WidgetTester tester) async {
        await openDesk(tester, size);
        await tap(tester, 'tab-services');
        final List<double> heights = <double>[];
        // A short name, a long one, and the longest of the demo's.
        for (final String id in <String>['b01', 'b05', 'b09']) {
          await openAddress(tester, RoutePaths.service(id));
          final Rect side = rectOf(tester, 'flyer-side');
          final Rect message = rectOf(tester, 'flyer-message-button');
          final Rect bookmark = rectOf(tester, 'flyer-bookmark');
          // Message, then the bookmark under it, both from the sheet's margin, each as wide as its words.
          expect(message.left, closeTo(side.left + BoardSidePaper.padding, 0.5), reason: id);
          expect(bookmark.left, closeTo(message.left, 0.5), reason: id);
          expect(bookmark.top, closeTo(message.bottom + BoardSideActions.lineGap, 0.5), reason: id);
          expect(bookmark.width, lessThan(160), reason: id);
          expect(message.right, lessThanOrEqualTo(side.right - BoardSidePaper.padding + 0.5), reason: id);
          await tap(tester, 'flyer-bookmark');
          await look(tester, '02-bookmarked-$id-${size.width.round()}');
          expect(find.descendant(of: keyed('flyer-bookmark'), matching: find.text('Bookmarked')), findsOneWidget);
          // Pressed: the sheet is the size it was, Message where it was, the bookmark's corner under the mouse.
          expect(rectOf(tester, 'flyer-side'), side, reason: id);
          expect(rectOf(tester, 'flyer-message-button'), message, reason: id);
          expect(rectOf(tester, 'flyer-bookmark').topLeft, bookmark.topLeft, reason: id);
          expect(rectOf(tester, 'flyer-bookmark').height, bookmark.height, reason: id);
          expect(cutIn(keyed('flyer-side'), 'side'), isEmpty, reason: id);
          heights.add(side.height);
          await tap(tester, 'flyer-bookmark');
          await tap(tester, 'flyer-close');
        }
        expect(heights.toSet(), hasLength(1), reason: 'the sheet is one height whatever the name: $heights');
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('4: two changes before the next redraw', () {
    for (final Size size in <Size>[phoneSize, const Size(1280, 800)]) {
      testWidgets('at ${size.width.round()} wide the service form keeps both', (WidgetTester tester) async {
        await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
        if (size != phoneSize) await useWindow(tester, size);
        await openAddress(tester, RoutePaths.newService);
        await tapShown(tester, 'service-submit');
        expect(keyed('service-error-price'), findsOneWidget);
        expect(keyed('service-error-hours'), findsOneWidget);
        // Both boxes as this one frame drew them: Price typed in, then Hours, with no redraw between the two.
        final FormTextBox price = tester.widget<FormTextBox>(keyed('service-price'));
        final FormTextBox hours = tester.widget<FormTextBox>(keyed('service-hours'));
        price.controller.text = r'$5 a pair';
        price.onChanged(r'$5 a pair');
        hours.controller.text = 'Fridays 9 to 12';
        hours.onChanged('Fridays 9 to 12');
        await tester.pumpAndSettle();
        // The form holds both: neither box is red, and neither is still asked for.
        expect(keyed('service-error-price'), findsNothing, reason: 'the first change was kept');
        expect(keyed('service-error-hours'), findsNothing);
        expect(tester.widget<FormTextBox>(keyed('service-price')).error, isFalse);
        expect(tester.widget<FormTextBox>(keyed('service-hours')).error, isFalse);
        if (size != phoneSize) {
          // The preview shows what the boxes show.
          expect(find.descendant(of: keyed('service-preview'), matching: find.text(r'$5 a pair')), findsOneWidget);
          expect(find.descendant(of: keyed('service-preview'), matching: find.text('Fridays 9 to 12')), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      }, variant: TargetPlatformVariant.only(size == phoneSize ? TargetPlatform.iOS : TargetPlatform.macOS));

      testWidgets('at ${size.width.round()} wide the request form keeps both', (WidgetTester tester) async {
        await pumpApp(tester, sessionId: demoStudentId, clock: () => dashNow);
        if (size != phoneSize) await useWindow(tester, size);
        await openAddress(tester, RoutePaths.newBounty);
        await tapShown(tester, 'bounty-submit');
        expect(keyed('bounty-error-title'), findsOneWidget);
        expect(keyed('bounty-error-details'), findsOneWidget);
        final FormTextBox title = tester.widget<FormTextBox>(keyed('bounty-title'));
        final FormTextBox details = tester.widget<FormTextBox>(keyed('bounty-details'));
        title.controller.text = 'Calculus textbook';
        title.onChanged('Calculus textbook');
        details.controller.text = 'For MAT 201 this semester, any edition is fine.';
        details.onChanged('For MAT 201 this semester, any edition is fine.');
        await tester.pumpAndSettle();
        expect(keyed('bounty-error-title'), findsNothing, reason: 'the first change was kept');
        expect(keyed('bounty-error-details'), findsNothing);
        if (size != phoneSize) {
          expect(find.descendant(of: keyed('bounty-preview'), matching: find.text('Calculus textbook')), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      }, variant: TargetPlatformVariant.only(size == phoneSize ? TargetPlatform.iOS : TargetPlatform.macOS));
    }
  });

  group('6: an unlisted service in Bookmarks', () {
    Future<void> check(WidgetTester tester, String label) async {
      final BookmarkedBusinessIds ids = containerOf(tester).read(bookmarkedBusinessIdsProvider.notifier);
      for (final String id in <String>['b01', 'p04']) {
        if (!ids.isBookmarked(id)) ids.toggle(id);
      }
      await tap(tester, 'tab-bookmarks');
      await tap(tester, 'bookmarks-tab-services');
      await look(tester, '06-unlisted-$label');
      final Rect poster = rectOf(tester, 'bookmarked-service-p04');
      // Its name, whole, as on any other poster.
      final Finder name = keyed('bookmarked-service-name-p04');
      expect(find.descendant(of: name, matching: find.text('Finals Week Coffee Runs')), findsOneWidget);
      expect(cutIn(keyed('bookmarked-service-p04'), 'poster'), isEmpty);
      // The notice is under the name, never on it, and runs the poster's whole width inside its margins: nothing of
      // the poster shows beside it.
      final Rect nameAt = tester.getRect(name);
      final Rect notice = rectOf(tester, 'service-unavailable-veil');
      expect(notice.top, greaterThanOrEqualTo(nameAt.bottom));
      expect(notice.overlaps(nameAt), isFalse);
      expect(notice.left, closeTo(poster.left + BookmarkedServiceCard.padding, 0.5));
      expect(notice.right, closeTo(poster.right - BookmarkedServiceCard.padding, 0.5));
      expect(notice.bottom, closeTo(poster.bottom - BookmarkedServiceCard.padding, 0.5));
      expect(find.descendant(of: keyed('service-unavailable-veil'), matching: find.text('Service No Longer Available')),
          findsOneWidget);
      expect(find.descendant(of: keyed('service-unavailable-veil'), matching: find.textContaining('Gone from bookmarks')),
          findsOneWidget);
      // What it did, cost and when is not offered any more, so it is not drawn at all (nothing to poke out).
      expect(find.textContaining('Iced coffee and bagels', skipOffstage: false), findsNothing);
      expect(find.textContaining(r'$5 a coffee', skipOffstage: false), findsNothing);
      // The bookmark is still there to take it off, clear of the name.
      final Rect disc = rectOf(tester, 'bookmarked-service-disc-p04');
      expect(poster.contains(disc.center), isTrue);
      expect(disc.overlaps(nameAt), isFalse);
      // It still opens the service's page.
      await tester.tapAt(nameAt.center);
      await tester.pumpAndSettle();
      expect(find.byType(BusinessFlyer), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    testOnDesktop('at 1024 x 768 its name stays readable; the notice is under it and hides the rest cleanly', (
      WidgetTester tester,
    ) async {
      await openDesk(tester, const Size(1024, 768), accountId: demoOwnerId);
      await check(tester, '1024');
    });

    testOnPhone('on a 390 phone its name stays readable; the notice is under it and hides the rest cleanly', (
      WidgetTester tester,
    ) async {
      await openPhone(tester, narrowPhone, accountId: demoOwnerId);
      await check(tester, '390');
    });

    testOnDesktop('in the laptop\'s grid a line with an unlisted poster is still level', (WidgetTester tester) async {
      await openDesk(tester, const Size(1280, 800), accountId: demoOwnerId);
      final BookmarkedBusinessIds ids = containerOf(tester).read(bookmarkedBusinessIdsProvider.notifier);
      for (final String id in <String>['b05', 'p04', 'b09']) {
        if (!ids.isBookmarked(id)) ids.toggle(id);
      }
      await tap(tester, 'tab-bookmarks');
      await tap(tester, 'bookmarks-tab-services');
      final Rect gone = rectOf(tester, 'bookmarked-service-p04');
      for (final String id in <String>['b05', 'b09']) {
        expect(rectOf(tester, 'bookmarked-service-$id').size, gone.size, reason: id);
        expect(rectOf(tester, 'bookmarked-service-$id').top, gone.top, reason: id);
      }
      expect(cutIn(find.byType(BookmarkedServiceCard), 'poster'), isEmpty);
    });
  });

  group('7: a form\'s preview stays put while its fields scroll', () {
    for (final Size size in <Size>[const Size(1024, 768), const Size(1280, 800)]) {
      for (final (String form, String address, String preview, String field, String account) in <(
        String,
        String,
        String,
        String,
        String
      )>[
        ('the service form', RoutePaths.newService, 'service-preview', 'service-name', demoOwnerId),
        ('the request form', RoutePaths.newBounty, 'bounty-preview', 'bounty-title', demoStudentId),
      ]) {
        testOnDesktop('at ${at(size)} $form', (WidgetTester tester) async {
          await openDesk(tester, size, accountId: account);
          await openAddress(tester, address);
          final ScrollPosition page = scrollOf(tester, field);
          expect(page.maxScrollExtent, greaterThan(0), reason: 'the form is taller than the window');
          final Rect fieldAtRest = rectOf(tester, field);
          final Rect previewAtRest = rectOf(tester, preview);
          // The page's bar ends above the scrolling window; the preview rests just under its soft edge.
          final double windowTop = tester.getRect(find.byType(CustomScrollView).last).top;
          page.jumpTo(page.maxScrollExtent);
          await tester.pumpAndSettle();
          await look(tester, '07-${preview.split('-').first}-end-${size.width.round()}');
          final Rect fieldAtEnd = rectOf(tester, field);
          final Rect previewAtEnd = rectOf(tester, preview);
          // The fields went up by the whole scroll.
          expect(fieldAtEnd.top, closeTo(fieldAtRest.top - page.maxScrollExtent, 0.5));
          // The preview went up with them at most as far as its resting place, under the bar's soft edge, and stayed
          // there: whole in the window, the same size, in the same column.
          final double travel = previewAtRest.top - previewAtEnd.top;
          expect(travel, inInclusiveRange(0, page.maxScrollExtent));
          // The service form is far taller than the window: there the preview stopped well before the fields did.
          if (preview == 'service-preview') expect(page.maxScrollExtent - travel, greaterThan(20));
          expect(previewAtEnd.top, greaterThanOrEqualTo(windowTop + AppMetrics.chromeFade - 0.5));
          expect(previewAtEnd.bottom, lessThanOrEqualTo(size.height));
          expect(previewAtEnd.left, previewAtRest.left);
          expect(previewAtEnd.size, previewAtRest.size);
          if (page.maxScrollExtent - travel > 20) {
            page.jumpTo(page.maxScrollExtent - 20);
            await tester.pumpAndSettle();
            expect(rectOf(tester, preview), previewAtEnd, reason: 'pinned: twenty points of scroll do not move it');
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('8: a chip on the Service Hub', () {
    for (final Size size in <Size>[const Size(1280, 800), const Size(1024, 768), const Size(1440, 900)]) {
      testOnDesktop('at ${at(size)} brings its group up under the bar, or leaves the page at its top: it never stops '
          'part of the way with the masthead cut', (WidgetTester tester) async {
        await openDesk(tester, size);
        await tap(tester, 'tab-services');
        final ScrollPosition page = scrollOf(tester, 'corkboard');
        final double boardTop = rectOf(tester, 'corkboard').top;
        for (final String chip in <String>['barbers', 'bookmarked', 'tutoring', 'food']) {
          await tap(tester, 'board-chip-$chip');
          await look(tester, '08-chip-$chip-${size.width.round()}');
          final Rect bar = tester.getRect(find.byType(BoardDeskChips));
          final Rect masthead = tester.getRect(find.byType(BoardMasthead));
          if (page.pixels == 0) {
            // At its top: the board where it rests, and the masthead whole under the bar.
            expect(rectOf(tester, 'corkboard').top, boardTop, reason: chip);
            expect(masthead.top, greaterThan(bar.bottom), reason: chip);
          } else {
            // Scrolled: then all the way, with the group's strip just under the bar's soft edge.
            final Rect strip = rectOf(tester, 'board-group-$chip');
            expect(strip.top, inInclusiveRange(bar.bottom, bar.bottom + 60), reason: chip);
          }
          // Never in between: the masthead is either whole under the bar or gone above it.
          expect(masthead.top > bar.bottom || masthead.bottom < bar.bottom + AppMetrics.chromeFade, isTrue,
              reason: '$chip: the masthead is cut by the bar at ${page.pixels}');
          await tap(tester, 'board-chip-all');
        }
        // A board that shows (nearly) whole from the top of the page leaves the page at its top: Tutoring, whose
        // strip is further down than the filtered page can scroll, and Bookmarked with nothing bookmarked.
        await tap(tester, 'board-chip-tutoring');
        expect(page.pixels, 0);
        await tap(tester, 'board-chip-bookmarked');
        expect(page.pixels, 0);
        await tap(tester, 'board-chip-all');
        // From further down the full board, such a chip brings the page back to its top.
        page.jumpTo(page.maxScrollExtent);
        await tester.pumpAndSettle();
        await tap(tester, 'board-chip-tutoring');
        expect(page.pixels, 0);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('10: "Business dashboard" counts what is listed under it', () {
    testOnDesktop('on a laptop: three services listed, and the unlisted one said apart', (WidgetTester tester) async {
      await openDesk(tester, const Size(1280, 800), accountId: demoOwnerId);
      await openAddress(tester, RoutePaths.account);
      await Scrollable.ensureVisible(tester.element(keyed('account-services')), alignment: 0.2);
      await tester.pumpAndSettle();
      final int rows = rowIds(
        tester,
        'account-service-',
        without: <String>['status', 'edit', 'delete', 'open', 'rating'],
      ).length;
      expect(rows, 3);
      expect(wordsOf(tester, 'account-business-dashboard-summary'), startsWith('3 services, and 1 unlisted. '));
      expect(wordsOf(tester, 'account-business-dashboard-summary'), isNot(contains('4 services')));
    });

    testOnPhone('on a phone: the same', (WidgetTester tester) async {
      await openPhone(tester, narrowPhone, accountId: demoOwnerId);
      await openAddress(tester, RoutePaths.account);
      await tester.scrollUntilVisible(
        find.byKey(const Key('account-services')),
        240,
        scrollable: find.descendant(of: find.byType(AccountScreen), matching: find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      final int rows = rowIds(
        tester,
        'account-service-',
        without: <String>['status', 'edit', 'delete', 'open', 'rating'],
      ).length;
      expect(rows, 3);
      expect(wordsOf(tester, 'account-business-dashboard-summary'), startsWith('3 services, and 1 unlisted. '));
    });
  });

  group('11: one word for taking a service down', () {
    testOnDesktop('on a laptop: "Unlist" on the row, "Unlist service" on the form, "Unlist …?" asked, "Unlist" the '
        'button; the body fits the service\'s state', (WidgetTester tester) async {
      await openDesk(tester, const Size(1280, 800), accountId: demoOwnerId);
      await openAddress(tester, RoutePaths.account);
      await Scrollable.ensureVisible(tester.element(keyed('account-services')), alignment: 0.2);
      await tester.pumpAndSettle();
      for (final String id in <String>['p01', 'p02', 'p03']) {
        expect(tester.widget<DeskButton>(keyed('account-service-delete-$id')).label, 'Unlist', reason: id);
      }
      expect(find.text('Delete'), findsNothing);
      // A service that is up: off the hub, kept in bookmarks for its days.
      await tap(tester, 'account-service-delete-p01');
      await look(tester, '11-unlist-available');
      expect(find.text('Unlist Dorm Room Haircuts?'), findsOneWidget);
      expect(tester.widget<DeskButton>(keyed('service-delete-confirm')).label, 'Unlist');
      expect(tester.widget<DeskButton>(keyed('service-delete-cancel')).label, 'Keep it');
      expect(find.text('Confirm'), findsNothing);
      final String up = unlistServiceWords(BusinessStatus.available, 30);
      expect(find.text(up), findsOneWidget);
      expect(up, contains('comes off the Service Hub'));
      expect(up, contains('Students who bookmarked it can still open it for 30 more days'));
      await tap(tester, 'service-delete-cancel');
      // One still waiting for review was never on the hub and nobody bookmarked it: the body does not say so.
      await tap(tester, 'account-service-delete-p03');
      await look(tester, '11-unlist-waiting');
      expect(find.text('Unlist Suit Pressing Before Shabbos?'), findsOneWidget);
      final String waiting = unlistServiceWords(BusinessStatus.waiting, 30);
      expect(find.text(waiting), findsOneWidget);
      expect(waiting, isNot(contains('bookmark')));
      expect(waiting, isNot(contains('off the Service Hub')));
      expect(waiting, contains('it is not on the Service Hub'));
      expect(waiting, contains('deleted for good in 30 days'));
      await tap(tester, 'service-delete-cancel');
      // One that was turned down: the same.
      final String turnedDown = unlistServiceWords(BusinessStatus.notApproved, 30);
      expect(turnedDown, isNot(contains('bookmark')));
      expect(turnedDown, contains('It is not on the Service Hub.'));
      // The form's bar says the same word, and asks the same question.
      await openAddress(tester, RoutePaths.editService('p03'));
      expect(tester.widget<DeskButton>(keyed('service-delete')).label, 'Unlist service');
      await tap(tester, 'service-delete');
      expect(find.text('Unlist Suit Pressing Before Shabbos?'), findsOneWidget);
      expect(find.text(waiting), findsOneWidget);
      // Pressed: it is unlisted, and the toast says so in the same word.
      await tap(tester, 'service-delete-confirm');
      expect(find.text('Suit Pressing Before Shabbos is unlisted. It is deleted for good in 30 days.'), findsOneWidget);
      expect(containerOf(tester).read(businessByIdProvider('p03'))!.status, BusinessStatus.unlisted);
      expect(tester.takeException(), isNull);
      await toastGone(tester);
    });

    testOnPhone('on a phone: the same words on the row, the form and the sheet', (WidgetTester tester) async {
      await openPhone(tester, narrowPhone, accountId: demoOwnerId);
      await openAddress(tester, RoutePaths.account);
      await tester.scrollUntilVisible(
        find.byKey(const Key('account-service-delete-p01')),
        240,
        scrollable: find.descendant(of: find.byType(AccountScreen), matching: find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      expect(find.descendant(of: keyed('account-service-delete-p01'), matching: find.text('Unlist')), findsOneWidget);
      await tapShown(tester, 'account-service-delete-p01');
      expect(find.text('Unlist Dorm Room Haircuts?'), findsOneWidget);
      expect(tester.widget<MainButton>(keyed('service-delete-confirm')).label, 'Unlist');
      expect(find.text(unlistServiceWords(BusinessStatus.available, 30)), findsOneWidget);
      expect(find.text('Confirm'), findsNothing);
      await tap(tester, 'service-delete-cancel');
      expect(find.byType(ConfirmSheet), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('13: Escape', () {
    testOnDesktop('closes a service\'s page, as its close button does; with a dialog open over it, only the dialog', (
      WidgetTester tester,
    ) async {
      await openDesk(tester, const Size(1280, 800));
      await tap(tester, 'tab-services');
      await openAddress(tester, RoutePaths.service('b20'));
      expect(find.byType(BusinessFlyer), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(BusinessFlyer), findsNothing);
      expect(find.byType(ServicesScreen), findsOneWidget);
      // With the message dialog open: Escape closes the dialog and leaves the page; once more closes the page.
      await openAddress(tester, RoutePaths.service('b20'));
      await tap(tester, 'flyer-message-button');
      expect(keyed('message-box'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(keyed('message-box'), findsNothing);
      expect(find.byType(BusinessFlyer), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(BusinessFlyer), findsNothing);
      // Opened by its address, with nothing under it: Escape goes to the Service Hub, as the close button does.
      await landOn(tester, RoutePaths.service('b20'));
      expect(find.byType(BusinessFlyer), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(BusinessFlyer), findsNothing);
      expect(find.byType(ServicesScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testOnDesktop('closes a request\'s page too', (WidgetTester tester) async {
      await openDesk(tester, const Size(1280, 800));
      await tap(tester, 'tab-bounties');
      await openAddress(tester, RoutePaths.bounty('lf-1'));
      expect(find.byType(BountyDetail), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(BountyDetail), findsNothing);
      // The claim dialog over it takes the key for itself.
      await openAddress(tester, RoutePaths.bounty('lf-1'));
      await tap(tester, 'bounty-claim');
      expect(keyed('message-box'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(keyed('message-box'), findsNothing);
      expect(find.byType(BountyDetail), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('14: the tear-off tabs', () {
    for (final Size size in laptops) {
      testOnDesktop('at ${at(size)} show the whole name of every service, and of one with a forty-letter name', (
        WidgetTester tester,
      ) async {
        await openDesk(tester, size);
        const String longest = 'Suit Pressing And Alterations By Pinchas'; // forty characters
        expect(longest.length, 40);
        containerOf(tester).read(serviceStoreProvider.notifier).add(madeUp('long-name', longest));
        await tap(tester, 'tab-services');
        // Every service a student of the college can message: up on the hub, of this college, run by someone else.
        final List<Business> messageable = <Business>[
          for (final Business b in demoBusinesses)
            if (b.isAvailable && b.tenantId == demoStudent.tenantId && b.ownerId != demoStudentId) b,
          madeUp('long-name', longest),
        ];
        for (final Business b in messageable) {
          await openAddress(tester, RoutePaths.service(b.id));
          final Finder tabs = find.descendant(of: keyed('flyer-message'), matching: find.byType(WholeWordText));
          final int count = tabs.evaluate().length;
          expect(count, greaterThanOrEqualTo(6), reason: b.name);
          // The name as each tab draws it: all of it, not "The…".
          final Iterable<Text> drawn =
              tester.widgetList<Text>(find.descendant(of: keyed('flyer-message'), matching: find.byType(Text)));
          final List<String> names = <String>[for (final Text t in drawn) if (t.data != 'MESSAGE') t.data!];
          expect(names, List<String>.filled(count, b.name), reason: b.name);
          expect(cutIn(keyed('flyer-message'), 'strip'), isEmpty, reason: b.name);
          // A tab is no narrower than a phone's, and its lines fit across it.
          final Rect strip = rectOf(tester, 'flyer-message');
          expect(strip.width / count, greaterThanOrEqualTo(72), reason: b.name);
          if (b.id == 'b09' || b.id == 'long-name') await look(tester, '14-tabs-${b.id}-${size.width.round()}');
          await tap(tester, 'flyer-close');
        }
        expect(tester.takeException(), isNull);
      });
    }

    testOnPhone('on a phone the strip is as it was: six tabs, 84 tall', (WidgetTester tester) async {
      await openPhone(tester, narrowPhone);
      await openAddress(tester, RoutePaths.service('b20'));
      expect(tester.getSize(keyed('flyer-message')).height, 84);
      expect(
        find.descendant(of: keyed('flyer-message'), matching: find.byType(WholeWordText)),
        findsNWidgets(6),
      );
    });
  });

  group('16: the owner on their own service', () {
    testOnDesktop('an unlisted one speaks to them as "you" and offers no bookmark; one that is up has the way to its '
        'edit form on the sheet beside it', (WidgetTester tester) async {
      await openDesk(tester, const Size(1280, 800), accountId: demoOwnerId);
      await openAddress(tester, RoutePaths.service('p04'));
      await look(tester, '16-owner-unlisted');
      final Finder status = keyed('flyer-status');
      expect(find.descendant(of: status, matching: find.text('You unlisted this service')), findsOneWidget);
      expect(find.descendant(of: status, matching: find.textContaining('Its owner')), findsNothing);
      expect(find.descendant(of: status, matching: find.textContaining('cannot be contacted')), findsNothing);
      expect(find.descendant(of: status, matching: find.textContaining('for 18 more days')), findsOneWidget);
      // No buyer's parts: no bookmark, no Message. Nothing to edit either (an unlisted service cannot be).
      expect(keyed('flyer-bookmark'), findsNothing);
      expect(keyed('flyer-message-button'), findsNothing);
      expect(keyed('flyer-edit'), findsNothing);
      await tap(tester, 'flyer-close');
      // One that is up: the sheet beside it has one thing to do, as wide as its words, and it opens the edit form.
      await openAddress(tester, RoutePaths.service('p01'));
      await look(tester, '16-owner-available');
      expect(keyed('flyer-bookmark'), findsNothing);
      final Finder edit = find.descendant(of: keyed('flyer-side'), matching: keyed('flyer-edit'));
      expect(edit, findsOneWidget);
      expect(
        tester.widget<DeskButton>(find.descendant(of: edit, matching: find.byType(DeskButton))).label,
        'Edit service',
      );
      expect(tester.getSize(edit).width, lessThan(180));
      expect(
        find.descendant(of: keyed('flyer-status'), matching: find.text('To change or unlist it, press Edit service.')),
        findsOneWidget,
      );
      await tap(tester, 'flyer-edit');
      expect(find.byType(ServiceFormScreen), findsOneWidget);
      expect(find.descendant(of: keyed('service-name'), matching: find.text('Dorm Room Haircuts')), findsOneWidget);
      await tap(tester, 'service-cancel');
      await tap(tester, 'flyer-close');
      // One that was turned down: the same button, saying what the form is for.
      await openAddress(tester, RoutePaths.service('p02'));
      expect(
        tester
            .widget<DeskButton>(find.descendant(of: keyed('flyer-edit'), matching: find.byType(DeskButton)))
            .label,
        'Edit and send again',
      );
      expect(cutIn(keyed('flyer-side'), 'side'), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testOnDesktop('another student gets Message and the bookmark, and no way to the edit form', (
      WidgetTester tester,
    ) async {
      await openDesk(tester, const Size(1280, 800));
      await openAddress(tester, RoutePaths.service('p01'));
      expect(keyed('flyer-edit'), findsNothing);
      expect(keyed('flyer-message-button'), findsOneWidget);
      expect(keyed('flyer-bookmark'), findsOneWidget);
    });

    testOnPhone('on a phone the paper keeps what it had (item 16 is the laptop\'s; the phone is left as it was)', (
      WidgetTester tester,
    ) async {
      await openPhone(tester, narrowPhone, accountId: demoOwnerId);
      await openAddress(tester, RoutePaths.service('p04'));
      expect(find.text('Service No Longer Available'), findsOneWidget);
      expect(find.text('You unlisted this service'), findsNothing);
      // The phone's paper is laid out as it was: the bookmark in its corner.
      expect(tester.widget(keyed('flyer-bookmark')), isA<BookmarkDisc>());
      await tap(tester, 'flyer-close');
      await openAddress(tester, RoutePaths.service('p01'));
      expect(find.text('Edit or unlist it from your Account page.'), findsOneWidget);
      expect(keyed('flyer-edit'), findsNothing);
    });

    testOnPhone('a student who bookmarked an unlisted service is told its owner unlisted it', (
      WidgetTester tester,
    ) async {
      await openPhone(tester, narrowPhone);
      await openAddress(tester, RoutePaths.service('p04'));
      expect(find.text('Service No Longer Available'), findsOneWidget);
      expect(find.textContaining('Its owner unlisted it, so it cannot be contacted.'), findsOneWidget);
    });
  });

  group('18: a board with little on it', () {
    for (final Size size in laptops) {
      testOnDesktop('at ${at(size)} Bookmarked with nothing bookmarked: the masthead and the note share the top row, '
          'and the note names the Bookmark button', (WidgetTester tester) async {
        await openDesk(tester, size);
        await tap(tester, 'tab-services');
        await tap(tester, 'board-chip-bookmarked');
        await look(tester, '18-empty-${size.width.round()}');
        final Rect board = rectOf(tester, 'corkboard');
        final Rect masthead = tester.getRect(find.byType(BoardMasthead));
        final Rect note = rectOf(tester, 'board-empty');
        // Side by side, level, the same size, as far from the board's left edge as from its right.
        expect(note.top, closeTo(masthead.top, 0.5));
        expect(note.left, greaterThan(masthead.right));
        expect(note.size.width, closeTo(masthead.size.width, 0.5));
        expect(note.size.height, closeTo(masthead.size.height, 0.5));
        expect(masthead.left - board.left, closeTo(board.right - note.right, 1));
        expect(note.right, greaterThan(board.center.dx + board.width / 4), reason: 'the right half is not bare cork');
        // Its words are true here: the bookmark is a button with its word, not a mark in a corner.
        expect(find.descendant(of: keyed('board-empty'), matching: find.text(Corkboard.bookmarkHereOnDeskWords)),
            findsOneWidget);
        expect(find.textContaining('tap the bookmark in its corner'), findsNothing);
        expect(cutIn(keyed('board-empty'), 'note'), isEmpty);
        expect(cutIn(find.byType(BoardMasthead), 'masthead'), isEmpty);
        expect(tester.takeException(), isNull);
      });

      testOnDesktop('at ${at(size)} one category without the spotlight: the masthead and the row of cards hang in '
          'the middle', (WidgetTester tester) async {
        await openDesk(tester, size);
        await tap(tester, 'tab-services');
        // Barbers: the top rated service is not a barber, so the masthead hangs alone.
        await tap(tester, 'board-chip-barbers');
        await look(tester, '18-barbers-${size.width.round()}');
        expect(keyed('business-featured'), findsNothing);
        final Rect board = rectOf(tester, 'corkboard');
        final Rect masthead = tester.getRect(find.byType(BoardMasthead));
        expect(masthead.center.dx, closeTo(board.center.dx, 1));
        final List<Rect> cards = <Rect>[
          for (final Element e in find.byType(BusinessPaperCard).evaluate()) tester.getRect(find.byWidget(e.widget)),
        ]..sort((Rect a, Rect b) => a.left.compareTo(b.left));
        final double content = board.width - 2 * (BoardMetrics.frame + BoardMetrics.corkPadding);
        if (cards.length < CorkDeskMetrics.columns(content)) {
          // Fewer cards than columns: the row is as far from the board's left edge as from its right.
          expect(cards.first.left - board.left, closeTo(board.right - cards.last.right, 1));
          expect(rectOf(tester, 'board-group-barbers').left, closeTo(cards.first.left, 3));
        }
        expect(cutIn(find.byType(BoardMasthead), 'masthead'), isEmpty);
        expect(tester.takeException(), isNull);
      });
    }

    testOnDesktop('the Services tab of Bookmarks, empty, names the Bookmark button too', (WidgetTester tester) async {
      await openDesk(tester, const Size(1280, 800));
      await tap(tester, 'tab-bookmarks');
      await tap(tester, 'bookmarks-tab-services');
      expect(find.text('Open a service on the Service Hub and press Bookmark to keep it here.'), findsOneWidget);
    });

    testOnPhone('on a phone both keep the words that are true there', (WidgetTester tester) async {
      await openPhone(tester, narrowPhone);
      await tester.tap(tab('Services'));
      await tester.pumpAndSettle();
      await tap(tester, 'board-chip-bookmarked');
      expect(find.text(Corkboard.bookmarkHereWords, skipOffstage: false), findsOneWidget);
    });
  });

  group('19: the name box, and a long name in My services', () {
    testOnDesktop('the box says how full it is, and says so plainly when it is full', (WidgetTester tester) async {
      await openDesk(tester, const Size(1280, 800), accountId: demoOwnerId);
      await openAddress(tester, RoutePaths.newService);
      expect(wordsOf(tester, 'service-count-name'), '0 of 40');
      expect(wordsOf(tester, 'service-count-description'), '0 of 240');
      await typeInto(tester, 'service-name', 'Shoe Shine Stand');
      expect(wordsOf(tester, 'service-count-name'), '16 of 40');
      // More than it takes: the box stops at forty, and the count stands out.
      await typeInto(tester, 'service-name', 'Suit Pressing And Alterations By Pinchas Rosenzweig');
      await look(tester, '19-name-full');
      expect(wordsOf(tester, 'service-count-name'), '40 of 40');
      final Text count = tester.widget<Text>(keyed('service-count-name'));
      expect(count.style!.color, AppColors.ink);
      expect(count.style!.fontWeight, FontWeight.w600);
      // The count is at the box's right end, on the line under it.
      final Rect box = rectOf(tester, 'service-name');
      final Rect countAt = rectOf(tester, 'service-count-name');
      expect(countAt.right, closeTo(box.right, 0.5));
      expect(countAt.top, greaterThan(box.bottom));
      // A short box says nothing until it nears its end.
      expect(keyed('service-count-price'), findsNothing);
      await typeInto(tester, 'service-price', 'x' * 52);
      expect(wordsOf(tester, 'service-count-price'), '52 of 60');
      expect(tester.takeException(), isNull);
    });

    test('a last word of one or two letters stays with the word before it', () {
      expect(serviceNameForTable('Suit Pressing Before Shabbos Service S'), 'Suit Pressing Before Shabbos Service S');
      expect(serviceNameForTable('Cuts By Me'), 'Cuts By Me');
      expect(serviceNameForTable('Dorm Room Haircuts'), 'Dorm Room Haircuts');
      expect(serviceNameForTable('Haircuts'), 'Haircuts');
    });

    for (final Size size in <Size>[const Size(1024, 768), const Size(1440, 900)]) {
      testOnDesktop('at ${at(size)} a forty-letter name ending in one letter never leaves it alone on a line', (
        WidgetTester tester,
      ) async {
        await openDesk(tester, size, accountId: demoOwnerId);
        const String name = 'Suit Pressing Before Shabbos Service A S'; // forty characters, the last a lone letter
        expect(name.length, 40);
        containerOf(tester).read(serviceStoreProvider.notifier).add(madeUp('lone', name, ownerId: demoOwnerId));
        await openAddress(tester, RoutePaths.account);
        await Scrollable.ensureVisible(tester.element(keyed('account-services')), alignment: 0.2);
        await tester.pumpAndSettle();
        await look(tester, '19-lone-letter-${size.width.round()}');
        final Finder cell = keyed('account-service-open-lone');
        // The name's words (the emblem's icon is a RichText too).
        final RenderParagraph words = tester
            .renderObjectList<RenderParagraph>(find.descendant(of: cell, matching: find.byType(RichText)))
            .firstWhere((RenderParagraph p) => p.text.toPlainText().startsWith('Suit'));
        final String drawn = words.text.toPlainText();
        expect(drawn, 'Suit Pressing Before Shabbos Service A S');
        expect(words.didExceedMaxLines, isFalse);
        // Where its lines break, laid out again as the cell lays them out: the last line holds more than the letter.
        final TextPainter painter = TextPainter(
          text: words.text,
          textDirection: TextDirection.ltr,
          textScaler: words.textScaler,
          maxLines: 2,
        )..layout(maxWidth: words.constraints.maxWidth);
        final TextRange last = painter.getLineBoundary(TextPosition(offset: drawn.length - 1));
        expect(drawn.substring(last.start, last.end).trim().length, greaterThan(2));
        painter.dispose();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('20: a red sentence coming or going', () {
    for (final Size size in <Size>[const Size(1024, 768), const Size(1280, 800)]) {
      testOnDesktop('at ${at(size)} moves no field of the service form, and Where says its hint once', (
        WidgetTester tester,
      ) async {
        await openDesk(tester, size, accountId: demoOwnerId);
        await openAddress(tester, RoutePaths.newService);
        const List<String> boxes = <String>[
          'service-name',
          'service-category-barbers',
          'service-description',
          'service-price',
          'service-hours',
          'service-area',
        ];
        // Where each box is, measured from the first: scrolling the page moves them all alike.
        List<double> places() {
          final double first = rectOf(tester, boxes.first).top;
          return <double>[for (final String key in boxes) rectOf(tester, key).top - first];
        }

        final List<double> clean = places();
        // The hint under Where stands there from the start; the panel does not say it a second time.
        expect(wordsOf(tester, 'service-hint-area'), 'A campus spot or a neighborhood, never a home address.');
        expect(find.textContaining('Where: a campus spot'), findsNothing);
        expect(keyed('service-error-area'), findsNothing);
        await tapShown(tester, 'service-submit');
        await look(tester, '20-errors-${size.width.round()}');
        // Six red sentences, and every box where it was.
        for (final String field in <String>['name', 'category', 'description', 'price', 'hours', 'area']) {
          expect(keyed('service-error-$field'), findsOneWidget, reason: field);
        }
        expect(places(), clean, reason: 'the red sentences moved a field');
        // Under Where the red sentence took the hint's place: one sentence, not two.
        expect(keyed('service-hint-area'), findsNothing);
        expect(find.textContaining('never a home address'), findsOneWidget);
        // They clear one by one, and still nothing moves.
        await typeInto(tester, 'service-name', 'Shoe Shine Stand');
        expect(keyed('service-error-name'), findsNothing);
        expect(places(), clean);
        await typeInto(tester, 'service-area', 'Dorm lobby');
        expect(keyed('service-error-area'), findsNothing);
        expect(keyed('service-hint-area'), findsOneWidget);
        expect(places(), clean);
        expect(tester.takeException(), isNull);
      });
    }

    testOnPhone('on a phone the form is as it was: the sentence under the panel, no counts', (
      WidgetTester tester,
    ) async {
      await openPhone(tester, narrowPhone, accountId: demoOwnerId);
      await openAddress(tester, RoutePaths.newService);
      expect(find.text('Where: a campus spot or a neighborhood, never a home address.', skipOffstage: false),
          findsOneWidget);
      expect(keyed('service-count-name'), findsNothing);
      expect(keyed('service-hint-area'), findsNothing);
    });
  });

  group('21: the chips of a board', () {
    for (final Size size in laptops) {
      testOnDesktop('at ${at(size)} choosing one moves no chip, and the first line is full before it breaks', (
        WidgetTester tester,
      ) async {
        await openDesk(tester, size);
        await tap(tester, 'tab-services');
        Map<String, Rect> chips() => <String, Rect>{
              for (final Element e in find.byType(BoardDeskChip).evaluate())
                (e.widget.key! as ValueKey<String>).value: tester.getRect(find.byWidget(e.widget)),
            };
        final Map<String, Rect> atRest = chips();
        for (final String chip in <String>['barbers', 'bookmarked', 'tutoring', 'all']) {
          await tap(tester, 'board-chip-$chip');
          expect(chips(), atRest, reason: 'choosing $chip moved a chip');
          expect(tester.widget<BoardDeskChip>(keyed('board-chip-$chip')).selected, isTrue);
        }
        await look(tester, '21-chips-${size.width.round()}');
        expect(cutIn(find.byType(BoardDeskChips), 'chips'), isEmpty);
        // The lines: one, or a full first line and the rest on a second.
        final List<double> tops = <double>{for (final Rect r in atRest.values) r.top}.toList()..sort();
        expect(tops.length, lessThanOrEqualTo(2));
        if (tops.length == 2) {
          final List<Rect> first = atRest.values.where((Rect r) => r.top == tops[0]).toList();
          final List<Rect> second = atRest.values.where((Rect r) => r.top == tops[1]).toList()
            ..sort((Rect a, Rect b) => a.left.compareTo(b.left));
          final double lineEnd = tester.getRect(find.byType(BoardDeskChips)).right;
          final double firstEnd = first.map((Rect r) => r.right).reduce((double a, double b) => a > b ? a : b);
          // Nothing more would have fitted on the first line: the next chip, or (kept back so that no chip is
          // alone on the second line) the two of them, would run past its end.
          expect(second.length, greaterThanOrEqualTo(2));
          final double next = second.first.width + (second.length == 2 ? BoardDeskChips.gap + second.last.width : 0);
          expect(firstEnd + BoardDeskChips.gap + next, greaterThan(lineEnd));
        }
        expect(tester.takeException(), isNull);
      });
    }

    testOnDesktop('the Bounty Board\'s chips do not move either', (WidgetTester tester) async {
      await openDesk(tester, const Size(1280, 800));
      await tap(tester, 'tab-bounties');
      List<Rect> chips() => <Rect>[
            for (final Element e in find.byType(BoardDeskChip).evaluate()) tester.getRect(find.byWidget(e.widget)),
          ];
      final List<Rect> atRest = chips();
      await tap(tester, 'bounty-chip-items');
      expect(chips(), atRest);
      await tap(tester, 'bounty-chip-all');
      expect(chips(), atRest);
    });

    test('the bar fills its first line before it breaks', () {
      expect(BoardDeskChips.firstLineCount(<double>[60, 120, 100], 400), 3);
      // Seven fit on the line; the other two go under.
      expect(BoardDeskChips.firstLineCount(<double>[60, 120, 100, 150, 150, 110, 120, 100, 140], 900), 7);
      // Eight would fit, but the ninth would be alone under them: seven and two.
      expect(BoardDeskChips.firstLineCount(<double>[60, 120, 100, 150, 150, 110, 120, 30, 140], 900), 7);
      expect(BoardDeskChips.firstLineCount(<double>[300, 300, 300], 320), isNull);
    });
  });

  group('22: the Business Owner chip', () {
    for (final Size size in laptops) {
      testOnDesktop('at ${at(size)} starts level with the chip above it, or keeps its gap beside it', (
        WidgetTester tester,
      ) async {
        await openDesk(tester, size, accountId: demoOwnerId);
        await openAddress(tester, RoutePaths.account);
        await look(tester, '22-owner-chip-${size.width.round()}');
        final Rect verified = rectOf(tester, 'account-verified');
        final Rect owner = rectOf(tester, 'account-business-owner');
        if (owner.top >= verified.bottom) {
          expect(owner.left, closeTo(verified.left, 0.5), reason: 'on its own line it starts where the other does');
        } else {
          expect(owner.left, closeTo(verified.right + BusinessOwnerChip.gap, 0.5));
        }
        expect(cutIn(keyed('account-business-owner'), 'chip'), isEmpty);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('23: a service\'s three facts', () {
    for (final Size size in laptops) {
      testOnDesktop('at ${at(size)} are as wide as their words need: none is broken to fit a column ("line-" / "up")',
          (WidgetTester tester) async {
        await openDesk(tester, size);
        await tap(tester, 'tab-services');
        int onOneLine = 0;
        final Set<String> sharedOneLine = <String>{};
        // Every service a student of the college can open: up on the hub, of this college.
        final List<Business> shown = <Business>[
          for (final Business b in demoBusinesses)
            if (b.isAvailable && b.tenantId == demoStudent.tenantId) b,
        ];
        for (final Business b in shown) {
          await openAddress(tester, RoutePaths.service(b.id));
          final Rect paper = rectOf(tester, 'flyer-paper');
          final List<Rect> facts = <Rect>[
            for (final String key in <String>['flyer-price', 'flyer-hours', 'flyer-area']) rectOf(tester, key),
          ];
          // Every fact is whole on ONE line of its own words, inside the paper's margins, clear of the others.
          for (final String key in <String>['flyer-price', 'flyer-hours', 'flyer-area']) {
            expect(linesOf(tester, key), 1, reason: '${b.name}: $key is broken over two lines');
          }
          for (final Rect fact in facts) {
            expect(fact.left, greaterThanOrEqualTo(paper.left + 24 - 0.5), reason: b.name);
            expect(fact.right, lessThanOrEqualTo(paper.right - 24 + 0.5), reason: b.name);
          }
          expect(facts[0].overlaps(facts[1]) || facts[1].overlaps(facts[2]) || facts[0].overlaps(facts[2]), isFalse,
              reason: b.name);
          if (facts[2].top == facts[0].top) {
            // Side by side: in order, tops level.
            onOneLine += 1;
            sharedOneLine.add(b.id);
            expect(facts[1].top, facts[0].top, reason: b.name);
            expect(facts[1].left, greaterThan(facts[0].right), reason: b.name);
            expect(facts[2].left, greaterThan(facts[1].right), reason: b.name);
          } else {
            // Not room for the three: the ones that do not fit start a new line at the paper's margin.
            expect(facts[2].left, closeTo(paper.left + 24, 0.5), reason: b.name);
            expect(facts[2].top, greaterThan(facts[0].bottom), reason: b.name);
          }
          if (b.id == 'b01') await look(tester, '23-facts-b01-${size.width.round()}');
          if (b.id == 'b09') await look(tester, '23-facts-b09-${size.width.round()}');
          await tap(tester, 'flyer-close');
        }
        // From 1280 wide the flyer is at its full width, and most services' three facts share one line (Fade
        // Street's, which the reviewer saw broken there, among them); the longest go on two lines, each fact whole.
        if (size.width >= 1280) expect(onOneLine, greaterThan(shown.length * 3 ~/ 4));
        if (size.width >= 1280) expect(sharedOneLine, contains('b01'));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('24: a service\'s page opened by its address', () {
    testOnDesktop('hangs on the board\'s wall, with its ratings open when the address says so; opened over the '
        'board it draws no wall of its own', (WidgetTester tester) async {
      await openDesk(tester, const Size(1280, 800), accountId: demoOwnerId);
      await landOn(tester, RoutePaths.serviceRatings('p01'));
      await look(tester, '24-by-address');
      expect(find.byType(BusinessFlyer), findsOneWidget);
      expect(keyed('flyer-ratings-open'), findsOneWidget);
      final Finder wall = keyed('flyer-wall');
      expect(wall, findsOneWidget);
      expect((tester.widget<DecoratedBox>(wall).decoration as BoxDecoration).gradient, AppBoard.wall);
      // It fills the room beside the rail, behind the papers.
      expect(tester.getRect(wall), roomOf(tester));
      // Close goes to the Service Hub; opened from there, the board itself is behind it.
      await tap(tester, 'flyer-close');
      expect(find.byType(ServicesScreen), findsOneWidget);
      await openAddress(tester, RoutePaths.service('p01'));
      expect(find.byType(BusinessFlyer), findsOneWidget);
      expect(keyed('flyer-wall'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('25: the small ones', () {
    testOnDesktop('the hub\'s Bookmarked filter does not outlive a sign-out', (WidgetTester tester) async {
      await openDesk(tester, const Size(1280, 800));
      await tap(tester, 'tab-services');
      await tap(tester, 'board-chip-bookmarked');
      final ProviderContainer c = containerOf(tester);
      expect(c.read(bookmarkedOnlyProvider), isTrue);
      c.read(sessionProvider.notifier).signOut();
      await tester.pumpAndSettle();
      expect(c.read(sessionProvider.notifier).signInAs(demoOwnerId), isTrue);
      await tester.pumpAndSettle();
      expect(c.read(bookmarkedOnlyProvider), isFalse);
      await landOn(tester, RoutePaths.services);
      expect(tester.widget<BoardDeskChip>(keyed('board-chip-all')).selected, isTrue);
      expect(tester.widget<BoardDeskChip>(keyed('board-chip-bookmarked')).selected, isFalse);
      expect(find.byType(BusinessPaperCard), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testOnDesktop('a card on the board answers the mouse', (WidgetTester tester) async {
      await openDesk(tester, const Size(1280, 800));
      await tap(tester, 'tab-services');
      double liftOf(String key) => tester
          .widget<AnimatedOpacity>(
            find.descendant(
              of: find.ancestor(of: keyed(key), matching: find.byType(MouseRegion)).first,
              matching: find.byKey(const Key('card-lift-shadow')),
            ),
          )
          .opacity;
      MouseCursor cursorOf(String key) =>
          tester.widget<MouseRegion>(find.ancestor(of: keyed(key), matching: find.byType(MouseRegion)).first).cursor;
      expect(liftOf('business-b01'), 0);
      expect(cursorOf('business-b01'), SystemMouseCursors.click);
      expect(cursorOf('business-featured'), SystemMouseCursors.click);
      final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await tester.ensureVisible(keyed('business-b01'));
      await tester.pumpAndSettle();
      final Size atRest = tester.getSize(keyed('business-b01'));
      await mouse.moveTo(tester.getCenter(keyed('business-b01')));
      await tester.pumpAndSettle();
      await look(tester, '25-card-under-mouse');
      expect(liftOf('business-b01'), 1);
      expect(liftOf('business-b02'), 0);
      // Lifted, not laid out again: the card is the size it was, and still opens the service's page.
      expect(tester.getSize(keyed('business-b01')), atRest);
      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      expect(liftOf('business-b01'), 0);
      await tap(tester, 'business-b01');
      expect(find.byType(BusinessFlyer), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testOnPhone('on a phone a card is as it was: nothing for a mouse', (WidgetTester tester) async {
      await openPhone(tester, narrowPhone);
      await tester.tap(tab('Services'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('card-lift-shadow'), skipOffstage: false), findsNothing);
    });

    testOnDesktop('"Change your rating" keeps Save grey until the stars or the words change', (
      WidgetTester tester,
    ) async {
      await openDesk(tester, const Size(1280, 800), accountId: demoOwnerId);
      await openAddress(tester, RoutePaths.service('b01'));
      await tap(tester, 'flyer-ratings-fold');
      await tap(tester, 'flyer-rate');
      // A first rating: Save as soon as a star is chosen.
      expect(deskButtonIsOn(tester, 'rate-save'), isFalse);
      await tap(tester, 'rate-star-4');
      expect(deskButtonIsOn(tester, 'rate-save'), isTrue);
      await tester.enterText(keyed('rate-text'), 'Clean fade.');
      await tester.pumpAndSettle();
      await tap(tester, 'rate-save');
      await toastGone(tester);
      // Changing it: nothing changed yet, so there is nothing to save.
      await tap(tester, 'flyer-rate-change');
      expect(wordsOf(tester, 'rate-title'), 'Change your rating of Fade Street');
      expect(deskButtonIsOn(tester, 'rate-save'), isFalse, reason: 'nothing changed');
      await tap(tester, 'rate-star-4');
      expect(deskButtonIsOn(tester, 'rate-save'), isFalse, reason: 'the same star again');
      await tap(tester, 'rate-star-5');
      expect(deskButtonIsOn(tester, 'rate-save'), isTrue);
      await tap(tester, 'rate-star-4');
      expect(deskButtonIsOn(tester, 'rate-save'), isFalse, reason: 'back to what it was');
      await tester.enterText(keyed('rate-text'), 'Clean fade, on time.');
      await tester.pumpAndSettle();
      expect(deskButtonIsOn(tester, 'rate-save'), isTrue);
      await tester.enterText(keyed('rate-text'), '  Clean fade.  ');
      await tester.pumpAndSettle();
      expect(deskButtonIsOn(tester, 'rate-save'), isFalse, reason: 'the same words, spaces aside');
      await tap(tester, 'rate-cancel');
      expect(tester.takeException(), isNull);
    });
  });

  group('P1: "Ratings" on a phone and a tablet', () {
    for (final Size size in <Size>[narrowPhone, tablet]) {
      testOnPhone('at ${size.width.round()} wide ends at the paper\'s right margin, as every line above it does', (
        WidgetTester tester,
      ) async {
        await openPhone(tester, size);
        await openAddress(tester, RoutePaths.service('b20'));
        await tester.ensureVisible(keyed('flyer-ratings-fold'));
        await tester.pumpAndSettle();
        await look(tester, 'P1-ratings-${size.width.round()}');
        final Rect paper = rectOf(tester, 'flyer-paper');
        final Rect description = rectOf(tester, 'flyer-description');
        expect(rectOf(tester, 'flyer-ratings-chevron').right, closeTo(paper.right - 24, 0.5));
        expect(rectOf(tester, 'flyer-ratings').right, closeTo(paper.right - 24, 0.5));
        expect(rectOf(tester, 'flyer-ratings').left, closeTo(description.left, 0.5));
        expect(description.left, closeTo(paper.left + 24, 0.5));
        // What it opens runs as wide.
        await tap(tester, 'flyer-ratings-fold');
        expect(rectOf(tester, 'flyer-ratings-open').right, lessThanOrEqualTo(paper.right - 24 + 0.5));
        expect(cutIn(keyed('flyer-ratings'), 'ratings'), isEmpty);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('P2: on a 390 phone', () {
    testOnPhone('the TOP RATED card shows its whole price, on a second line', (WidgetTester tester) async {
      await openPhone(tester, narrowPhone);
      await tester.tap(tab('Services'));
      await tester.pumpAndSettle();
      await look(tester, 'P2-top-rated-390');
      final Business featured = containerOf(tester).read(featuredBusinessProvider)!;
      expect(featured.priceNote, r'$30 an hour, or $15 each in a group of 3');
      final Finder price = find.descendant(of: keyed('featured-price'), matching: find.byType(Text));
      expect(tester.widget<Text>(price).data, featured.priceNote, reason: 'the price ends in "…"');
      expect(cutIn(keyed('business-featured'), 'top rated'), isEmpty);
      expect(linesOf(tester, 'featured-price'), 2);
      // The card grew by that line, so everything on it is still inside it, and the first group starts under it.
      final Rect card = rectOf(tester, 'business-featured');
      for (final Element e in find.descendant(of: keyed('business-featured'), matching: find.byType(RichText)).evaluate()) {
        final Rect words = tester.getRect(find.byWidget(e.widget));
        expect(words.bottom, lessThanOrEqualTo(card.bottom - 8), reason: (e.widget as RichText).text.toPlainText());
      }
      final List<Finder> strips = <Finder>[
        for (final BusinessCategory c in BusinessCategory.values) keyed('board-group-${c.name}'),
      ];
      final double firstStrip = strips
          .where((Finder f) => f.evaluate().isNotEmpty)
          .map((Finder f) => tester.getRect(f).top)
          .reduce((double a, double b) => a < b ? a : b);
      expect(firstStrip, greaterThan(card.bottom));
      expect(tester.takeException(), isNull);
    });

    testOnPhone('on the reference phone the card is as it was: its price on one line', (WidgetTester tester) async {
      await openPhone(tester, phoneSize);
      await tester.tap(tab('Services'));
      await tester.pumpAndSettle();
      expect(linesOf(tester, 'featured-price'), 1);
      expect(
        tester.getSize(keyed('business-featured')).height,
        BoardMetrics.featuredFixedHeight + BoardMetrics.featuredTextHeight,
      );
    });

    testOnPhone('the pinned bookmark sits on a disc of the paper\'s white, so what scrolls under it is covered', (
      WidgetTester tester,
    ) async {
      await openPhone(tester, narrowPhone);
      await openAddress(tester, RoutePaths.service('b20'));
      final Rect disc = rectOf(tester, 'flyer-bookmark');
      final Rect ground = rectOf(tester, 'flyer-bookmark-ground');
      expect(ground.center, disc.center);
      // A little larger than the bookmark's own disc (36), which is drawn inside its 44-point tap area.
      expect(ground.width, greaterThan(AppCards.saveDisc));
      expect(ground.width, lessThanOrEqualTo(disc.width));
      final DecoratedBox paint = tester.widget<DecoratedBox>(
        find.descendant(of: keyed('flyer-bookmark-ground'), matching: find.byType(DecoratedBox)),
      );
      expect((paint.decoration as ShapeDecoration).color, AppBoard.paperWhite);
      // Opened and scrolled, the ratings go up under it; it stays where it is and still takes the tap.
      await tester.ensureVisible(keyed('flyer-ratings-fold'));
      await tester.pumpAndSettle();
      await tap(tester, 'flyer-ratings-fold');
      final ScrollPosition paper = scrollOf(tester, 'flyer-ratings');
      paper.jumpTo(paper.maxScrollExtent);
      await tester.pumpAndSettle();
      await look(tester, 'P2-bookmark-over-ratings-390');
      expect(rectOf(tester, 'flyer-bookmark'), disc);
      await tester.tapAt(disc.center);
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(bookmarkedBusinessIdsProvider), contains('b20'));
      expect(tester.takeException(), isNull);
    });
  });
}

/// The margin each side of a laptop page in a window of [size].
double deskGutterFor(Size size) => size.width >= AppDesk.gutterRoomyFrom ? AppDesk.gutterRoomy : AppDesk.gutter;
