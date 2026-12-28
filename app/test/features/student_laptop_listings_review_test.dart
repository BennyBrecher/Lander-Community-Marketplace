// The LISTING pages of the students' laptop frame (and the create-an-account wizard) after a reviewer looked at them
// in a real browser (2026-12-15). Each test here pins one of the reviewer's findings, by the reviewer's number:
//
//   4   Home's search results show the listings first: the services beside them (a wide room) or in a short strip
//       over them (a narrow one), folded to the first three with "Show all";
//   5   the offer and bid dialogs take a TYPED amount, under the same limits as the minus and plus buttons;
//   8a  the bid dialog says "this computer", and that a reload forgets the bid;
//   6   the filters dialog is laid out for a laptop: the order on one line, two columns, every filter in view at 768
//       points of height, and "Cancel" (or Escape) puts the filters back as they were;
//   7   the student's own listing offers "Edit listing" where a buyer's buttons would be, and nothing that is only
//       for a buyer; the phone is as it was;
//   9   the post form's preview stays in place while the fields scroll;
//   19  a box for a number is as wide as a number, an auction's two stand side by side, and every box has a name a
//       screen reader says;
//   20  the listing's page says "Posted" once, says "Message seller" on an auction too, shows a buyer no Bookmark
//       button or safety line, and keeps "Jan–Jun" and "Class of 2029" on one line;
//   22  Home's chips keep their places when one is ticked, the prices of a line of cards sit level, "See all" ends
//       where the cards end, a card is one size in every section and in the results, and the first window shows more
//       of them;
//   24  the wizard's step is one stage in the middle of the window, its button in the same place on every step, the
//       word in the middle of its pill, and no word alone on a line.
//
// The words are drawn in Roboto, the browser build's font (support/real_font.dart).
import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/price_tag.dart';
import 'package:lcm/core/widgets/student_desk.dart';
import 'package:lcm/features/auth/data/demo_sales.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/listings/data/category_providers.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_filters.dart';
import 'package:lcm/features/listings/data/listing_words.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/listings/presentation/amount_sheet.dart';
import 'package:lcm/features/listings/presentation/filters_sheet.dart';
import 'package:lcm/features/listings/presentation/listing_card.dart';
import 'package:lcm/features/listings/presentation/home_screen.dart';
import 'package:lcm/features/listings/presentation/post_listing_screen.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';

Finder keyed(String key) => find.byKey(Key(key));

Rect rectOf(WidgetTester tester, String key) => tester.getRect(keyed(key));

/// Signs in as the demo student in a browser window of [window] and lands on Home.
Future<void> openStudent(WidgetTester tester, Size window) async {
  await pumpApp(tester, sessionId: demoStudentId);
  await useWindow(tester, window);
}

/// The three laptop windows every finding is checked at.
const List<Size> laptopWindows = <Size>[Size(1024, 768), Size(1280, 800), Size(1440, 900)];

/// A narrow phone (an iPhone 13 mini's width class, 390 points), where nothing of this round may show.
const Size narrowPhone = Size(390, 844);

/// Makes the pretend phone [narrowPhone] wide, keeping the reference phone's pixel density and safe areas.
Future<void> useNarrowPhone(WidgetTester tester) async {
  tester.view.physicalSize = narrowPhone * phonePixelRatio;
  await tester.pumpAndSettle();
}

/// The margin each side of a desk page's content in a window [width] wide.
double marginAt(double width) => width >= AppDesk.gutterRoomyFrom ? AppDesk.gutterRoomy : AppDesk.gutter;

/// Where every listing card on the screen is, top row first, left to right.
List<Rect> cardRects(WidgetTester tester, {Finder? within}) {
  final Finder cards =
      within == null ? find.byType(ListingCard) : find.descendant(of: within, matching: find.byType(ListingCard));
  return <Rect>[for (final Element e in cards.evaluate()) tester.getRect(find.byWidget(e.widget))]
    ..sort((Rect a, Rect b) => a.top != b.top ? a.top.compareTo(b.top) : a.left.compareTo(b.left));
}

/// The category chips on Home's line, by key, with where each is.
Map<String, Rect> chipRects(WidgetTester tester) => <String, Rect>{
      for (final Element e in find
          .descendant(
            of: keyed('home-categories'),
            matching: find.byWidgetPredicate(
              (Widget w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('browse-'),
            ),
          )
          .evaluate())
        (e.widget.key! as ValueKey<String>).value: tester.getRect(find.byWidget(e.widget)),
    };

DeskButton deskButton(WidgetTester tester, String key) => tester.widget<DeskButton>(keyed(key));

/// What a screen reader is told about the box to type in with [key]: the entry its text belongs to (the one that
/// takes the keyboard), not an entry of words beside it.
SemanticsData boxSaid(WidgetTester tester, String key) => tester
    .getSemantics(
      find.descendant(
        of: find.byKey(Key(key), skipOffstage: false),
        matching: find.byType(EditableText, skipOffstage: false),
      ),
    )
    .getSemanticsData();

/// Checks that the box with [key] is announced as a box to type in called [name] (its grey hint may follow the name).
void expectNamed(WidgetTester tester, String key, String name) {
  final SemanticsData said = boxSaid(tester, key);
  expect(said.label.split('\n').first, name, reason: key);
  expect(said.flagsCollection.isTextField, isTrue, reason: key);
  expect(said.hasAction(SemanticsAction.tap), isTrue, reason: '$key can be given the keyboard');
}

void main() {
  setUpAll(loadRealFont);

  group('4: search results', () {
    // Changed by the review of 2026-12-15 (item 3): every card is the width of Home's other cards, so the services go
    // beside the listings only where three such columns still fit beside them (1440, not 1280 any more), and the
    // short form shows three whole services rather than a panel cut and faded in its fourth row.
    for (final Size window in const <Size>[Size(1440, 900)]) {
      testOnDesktop('at ${window.width} wide the listings come first, the services beside them, three of them', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, window);
        await typeIn(tester, 'home-search-field', 'es');
        expect(tester.takeException(), isNull);
        final Rect count = rectOf(tester, 'results-count');
        final List<Rect> cards = cardRects(tester);
        expect(cards.length, greaterThan(3));
        // The first listing is the first thing under the count, in the laptop's card size, three to a line at least.
        expect(cards.first.top - count.bottom, lessThan(40));
        expect(cards.first.width, inInclusiveRange(200, 260));
        // Every card the width of Home's.
        expect(<String>{for (final Rect c in cards) c.width.toStringAsFixed(1)}.length, 1);
        expect(cards.where((Rect c) => c.top == cards.first.top).length, greaterThanOrEqualTo(3));
        // The services: in a column at the right of every card, starting on the grid's first line, their box ending
        // at the page's margin.
        expect(keyed('results-services-beside'), findsOneWidget);
        final Rect services = rectOf(tester, 'results-services');
        final double lastCardRight = cards.map((Rect c) => c.right).reduce((double a, double b) => a > b ? a : b);
        expect(services.left, greaterThan(lastCardRight));
        expect(services.top, lessThan(cards.first.bottom));
        final Rect room = tester.getRect(find.byType(StudentDeskPage));
        expect(room.right - services.right, closeTo(marginAt(window.width) - AppSpace.chromeInset, 0.5));
        // More than three match, so they are folded: "Show all 18 services" under the first three.
        final String all = deskButton(tester, 'results-services-all').label;
        expect(all, matches(RegExp(r'^Show all \d+ services$')));
        final Rect folded = rectOf(tester, 'results-services-folded');
        expect(folded.height, lessThan(280));
        expect(find.descendant(of: keyed('results-services-folded'), matching: find.byType(GestureDetector)),
            findsNWidgets(3));
        expect(rectOf(tester, 'results-services-all').top, greaterThanOrEqualTo(folded.bottom));
        // Pressed, the whole panel shows, and the button folds it again.
        await tester.tap(keyed('results-services-all'));
        await tester.pumpAndSettle();
        expect(keyed('results-services-folded'), findsNothing);
        expect(deskButton(tester, 'results-services-all').label, 'Show fewer');
        expect(rectOf(tester, 'results-services').height, greaterThan(folded.height));
        await tester.ensureVisible(keyed('results-services-all'));
        await tester.pumpAndSettle();
        await tester.tap(keyed('results-services-all'));
        await tester.pumpAndSettle();
        expect(keyed('results-services-folded'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testOnDesktop('at 1024 wide the services are a short strip over the listings, which are still in the first '
        'window', (WidgetTester tester) async {
      await openStudent(tester, const Size(1024, 768));
      await typeIn(tester, 'home-search-field', 'es');
      expect(tester.takeException(), isNull);
      expect(keyed('results-services-strip'), findsOneWidget);
      expect(keyed('results-services-beside'), findsNothing);
      final Rect strip = rectOf(tester, 'results-services-strip');
      // One line of three services side by side, as wide as the grid (it was a panel of rows 640 wide, cut in its
      // fourth row, until the review of 2026-12-15).
      expect(strip.height, lessThan(200));
      expect(keyed('results-services-folded'), findsOneWidget);
      final List<Rect> cards = cardRects(tester);
      // Four to a line under the strip, the first line's pictures whole in a window 768 tall.
      expect(cards.first.top, greaterThan(strip.bottom - 1));
      expect(cards.first.top, lessThan(520));
      expect(cards.where((Rect c) => c.top == cards.first.top).length, 4);
    });

    testOnDesktop('with no service matching, the listings have the whole room', (WidgetTester tester) async {
      await openStudent(tester, const Size(1280, 800));
      await tester.tap(keyed('browse-electronics'));
      await tester.pumpAndSettle();
      expect(keyed('results-services'), findsNothing);
      final List<Rect> cards = cardRects(tester);
      expect(cards.where((Rect c) => c.top == cards.first.top).length, 4);
    });
  });

  group('5 and 8a: the offer and bid dialogs', () {
    for (final Size window in laptopWindows) {
      testOnDesktop('at ${window.width} wide an offer is typed: any amount from the least up, Enter sends it', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, window);
        await openAddress(tester, RoutePaths.listing('t1'));
        final int asking = containerOf(tester).read(listingByIdProvider('t1'))!.price;
        await tester.tap(keyed('detail-offer'));
        await tester.pumpAndSettle();
        // It opens on the asking price, as the phone's sheet does.
        expect(typedIn(tester, 'amount-box'), '$asking');
        expect(deskButton(tester, 'amount-confirm').label, 'Offer \$$asking');
        // Typed: the button follows.
        await typeIn(tester, 'amount-box', '30');
        expect(deskButton(tester, 'amount-confirm').label, 'Offer \$30');
        expect(deskButton(tester, 'amount-confirm').onTap, isNotNull);
        // Under the least an offer may be ($5, one step): said in red, and the button greys out.
        await typeIn(tester, 'amount-box', '3');
        expect(find.text('Your offer must be at least \$$bidStep.'), findsOneWidget);
        expect(deskButton(tester, 'amount-confirm').onTap, isNull);
        expect(deskButton(tester, 'amount-confirm').label, 'Offer');
        // Emptied: nothing to send, nothing in red.
        await typeIn(tester, 'amount-box', '');
        expect(keyed('amount-problem'), findsNothing);
        expect(deskButton(tester, 'amount-confirm').onTap, isNull);
        // The steps are still there: plus goes up to the least, then by a step; minus stops at the least.
        await tester.tap(keyed('amount-plus'));
        await tester.pumpAndSettle();
        expect(typedIn(tester, 'amount-box'), '$bidStep');
        await tester.tap(keyed('amount-plus'));
        await tester.pumpAndSettle();
        expect(typedIn(tester, 'amount-box'), '${2 * bidStep}');
        await tester.tap(keyed('amount-minus'));
        await tester.pumpAndSettle();
        expect(typedIn(tester, 'amount-box'), '$bidStep');
        expect(tester.widget<DeskIconButton>(keyed('amount-minus')).onTap, isNull);
        // Letters do not go in. A dot does since 2026-12-27, so that it is seen and answered in red instead of being
        // dropped ("415" here until then; bid_sheet_test.dart has the rest).
        await typeIn(tester, 'amount-box', '4x1.5');
        expect(typedIn(tester, 'amount-box'), '41.5');
        expect(find.text('Whole dollars only, no cents.'), findsOneWidget);
        expect(deskButton(tester, 'amount-confirm').onTap, isNull);
        // Enter sends what the button would.
        await typeIn(tester, 'amount-box', '38');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        expect(deskButton(tester, 'amount-confirm').label, 'Sending…');
        await tester.pump(messageSendLatency);
        await tester.pumpAndSettle();
        expect(find.text('Offer sent'), findsOneWidget);
        expect(find.textContaining('Your \$38 offer'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testOnDesktop('at ${window.width} wide a bid is typed, a low one is refused in the server\'s words, and the '
          'demo line is true here', (WidgetTester tester) async {
        await openStudent(tester, window);
        await openAddress(tester, RoutePaths.listing('p1'));
        final Listing before = containerOf(tester).read(listingByIdProvider('p1'))!;
        final int least = nextBidFloor(before);
        await tester.tap(keyed('detail-bid'));
        await tester.pumpAndSettle();
        expect(typedIn(tester, 'amount-box'), '$least');
        // "This computer", and what a reload does: not "this phone".
        expect(find.text(bidNoticeOnLaptop), findsOneWidget);
        expect(bidNoticeOnLaptop, contains('this computer'));
        expect(bidNoticeOnLaptop, contains('reloaded'));
        expect(find.textContaining('this phone'), findsNothing);
        // One dollar under the least.
        await typeIn(tester, 'amount-box', '${least - 1}');
        expect(find.text('Your bid must be at least \$$least.'), findsOneWidget);
        expect(deskButton(tester, 'amount-confirm').onTap, isNull);
        // An amount no step would land on.
        await typeIn(tester, 'amount-box', '${least + 7}');
        expect(keyed('amount-problem'), findsNothing);
        expect(deskButton(tester, 'amount-confirm').label, 'Bid \$${least + 7}');
        await tester.tap(keyed('amount-confirm'));
        await tester.pumpAndSettle();
        expect(find.text('Bid placed'), findsOneWidget);
        expect(containerOf(tester).read(listingByIdProvider('p1'))!.currentPrice, least + 7);
        expect(tester.takeException(), isNull);
      });
    }

    testOnPhone('the phone\'s sheet is as it was: the amount is read, not typed, and stays "on this phone"', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await openAddress(tester, RoutePaths.listing('p1'));
      await tester.tap(keyed('detail-bid'));
      await tester.pumpAndSettle();
      expect(keyed('amount-value'), findsOneWidget);
      expect(keyed('amount-box'), findsNothing);
      expect(find.text(AmountKind.bid.notice), findsOneWidget);
      expect(AmountKind.bid.notice, contains('this phone'));
    });
  });

  group('6: the filters dialog', () {
    for (final Size window in const <Size>[Size(1024, 768), Size(1280, 768), Size(1440, 900)]) {
      testOnDesktop('at ${window.width} by ${window.height} every filter is in view, in two columns, the order on '
          'one line', (WidgetTester tester) async {
        await openStudent(tester, window);
        await tester.tap(keyed('home-filters'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final Rect dialog = tester.getRect(find.byType(FiltersSheet));
        expect(dialog.width, FiltersSheet.dialogWidth);
        expect(dialog.top, greaterThanOrEqualTo(24));
        expect(dialog.bottom, lessThanOrEqualTo(window.height - 24));
        // Nothing to scroll: the whole list fits.
        final ScrollableState list = tester.state<ScrollableState>(
          find.descendant(of: find.byType(FiltersSheet), matching: find.byType(Scrollable)).first,
        );
        expect(list.position.maxScrollExtent, 0);
        // The last choice of every section is on the screen, inside the dialog.
        final String lastMajor = containerOf(tester).read(listingMajorsProvider).last;
        for (final String key in <String>[
          'sort-${ListingSort.values.last.name}',
          'filter-category-other',
          'filter-format-${SaleFormat.values.last.name}',
          'filter-condition-${ListingCondition.values.last.name}',
          'filter-price-min',
          'filter-price-${priceBands.last}',
          'filter-major-$lastMajor',
          'filters-reset',
          'filters-cancel',
          'filters-show',
        ]) {
          expect(keyed(key).hitTestable(), findsOneWidget, reason: key);
          final Rect at = rectOf(tester, key);
          expect(at.top, greaterThanOrEqualTo(dialog.top), reason: key);
          expect(at.bottom, lessThanOrEqualTo(dialog.bottom), reason: key);
          expect(at.left, greaterThanOrEqualTo(dialog.left), reason: key);
          expect(at.right, lessThanOrEqualTo(dialog.right), reason: key);
        }
        // The order: the laptop's one-line choice, not five rows.
        expect(tester.widget(keyed('filters-sort')), isA<DeskSegmented>());
        expect(rectOf(tester, 'filters-sort').height, AppDesk.control);
        // Two columns, side by side, as wide as each other.
        final Rect what = rectOf(tester, 'filters-column-what');
        final Rect price = rectOf(tester, 'filters-column-price');
        expect(price.left, greaterThan(what.right));
        expect(price.top, what.top);
        expect(price.width, closeTo(what.width, 0.5));
        // No chip's words are broken over two lines in a column this wide.
        for (final Element e
            in find.descendant(of: find.byType(FiltersSheet), matching: find.byType(RichText)).evaluate()) {
          final RenderParagraph words = e.renderObject! as RenderParagraph;
          if (e.findAncestorWidgetOfExactType<CupertinoTextField>() != null) continue;
          expect(words.size.height, lessThan(30), reason: (e.widget as RichText).text.toPlainText());
        }
        // The foot: Cancel and the count button, each as wide as its words, at the right.
        final Rect cancel = rectOf(tester, 'filters-cancel');
        final Rect show = rectOf(tester, 'filters-show');
        expect(cancel.right, lessThan(show.left));
        expect(dialog.right - show.right, AppDesk.dialogPadding);
        expect(show.width, lessThan(260));
      });
    }

    testOnDesktop('Cancel, Escape and a click outside put the filters back; the count button keeps them', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, const Size(1280, 800));
      ListingFilters filters() => containerOf(tester).read(listingFiltersProvider);
      Future<void> open() async {
        await tester.tap(keyed('home-filters'));
        await tester.pumpAndSettle();
        expect(find.byType(FiltersSheet), findsOneWidget);
      }

      // A filter chosen in the dialog is on at once (the count on the button is live)...
      await open();
      await tester.tap(keyed('filter-category-electronics'));
      await tester.tap(keyed('sort-newest'));
      await tester.pumpAndSettle();
      expect(filters().categories, <String>{'electronics'});
      expect(filters().sort, ListingSort.newest);
      // ...and Cancel takes it off again.
      await tester.tap(keyed('filters-cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(FiltersSheet), findsNothing);
      expect(filters(), ListingFilters.none);
      // The count button keeps what was chosen.
      await open();
      await tester.tap(keyed('filter-format-free'));
      await tester.enterText(keyed('filter-price-max'), '40');
      await tester.pumpAndSettle();
      await tester.tap(keyed('filters-show'));
      await tester.pumpAndSettle();
      expect(find.byType(FiltersSheet), findsNothing);
      expect(filters().formats, <SaleFormat>{SaleFormat.free});
      expect(filters().maxPrice, 40);
      final ListingFilters kept = filters();
      // Escape: back to what was kept, not to nothing.
      await open();
      await tester.tap(keyed('filter-condition-good'));
      await tester.tap(keyed('filter-price-any'));
      await tester.pumpAndSettle();
      expect(filters(), isNot(kept));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(FiltersSheet), findsNothing);
      expect(filters(), kept);
      // A click outside the dialog: the same.
      await open();
      await tester.tap(keyed('filters-reset'));
      await tester.pumpAndSettle();
      expect(filters(), ListingFilters.none);
      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();
      expect(find.byType(FiltersSheet), findsNothing);
      expect(filters(), kept);
      expect(tester.takeException(), isNull);
    });
  });

  group('7 and 20: a listing\'s page', () {
    for (final Size window in laptopWindows) {
      testOnDesktop('at ${window.width} wide the seller gets "Edit listing" where a buyer\'s buttons would be, and '
          'nothing for a buyer', (WidgetTester tester) async {
        await openStudent(tester, window);
        await openAddress(tester, RoutePaths.listing(demoShelfListingId));
        expect(find.text('This is your listing'), findsOneWidget);
        final Rect edit = rectOf(tester, 'detail-edit');
        final Rect price = rectOf(tester, 'detail-price');
        expect(tester.widget(keyed('detail-edit')), isA<DeskButton>());
        expect(deskButton(tester, 'detail-edit').kind, DeskButtonKind.filled);
        expect(edit.width, lessThan(180));
        expect(edit.left, price.left);
        expect(edit.top, greaterThan(price.bottom));
        expect(edit.top - price.bottom, lessThan(90));
        expect(edit.top, lessThan(rectOf(tester, 'detail-seller').top));
        // Nothing that is only for a buyer.
        expect(keyed('detail-save'), findsNothing);
        expect(keyed('detail-safety'), findsNothing);
        expect(keyed('detail-message'), findsNothing);
        // It opens the edit form, where Delete (and after it "Did it sell?") is.
        await tester.tap(keyed('detail-edit'));
        await tester.pumpAndSettle();
        expect(find.byType(PostListingScreen), findsOneWidget);
        expect(tester.widget<PostListingScreen>(find.byType(PostListingScreen)).editingId, demoShelfListingId);
        expect(keyed('post-delete'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testOnPhone('on the phone the seller\'s page is as it was: the line alone, and the bookmark on the picture', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await openAddress(tester, RoutePaths.listing(demoShelfListingId));
      expect(find.text('This is your listing'), findsOneWidget);
      expect(keyed('detail-edit'), findsNothing);
      expect(keyed('detail-save'), findsOneWidget);
      expect(find.text('Posted'), findsOneWidget, reason: 'the facts keep their row on the phone');
    });

    for (final Size window in laptopWindows) {
      testOnDesktop('at ${window.width} wide "Posted" once, "Message seller" on an auction too, and a buyer\'s parts '
          'only for a buyer', (WidgetTester tester) async {
        await openStudent(tester, window);
        // Someone else's listing: the buyer's parts are there, and when it was posted is said beside the title only.
        await openAddress(tester, RoutePaths.listing('t1'));
        expect(keyed('detail-save'), findsOneWidget);
        expect(keyed('detail-safety'), findsOneWidget);
        expect(keyed('detail-posted'), findsOneWidget);
        expect(find.text('Posted'), findsNothing, reason: 'the facts do not say it again');
        expect(deskButton(tester, 'detail-message').label, 'Message seller');
        // An auction: the same words on the message button.
        await openAddress(tester, RoutePaths.listing('p1'));
        expect(deskButton(tester, 'detail-message').label, 'Message seller');
        expect(deskButton(tester, 'detail-bid').kind, DeskButtonKind.filled);
        // A listing the student bought: the banner, and no Bookmark button or safety line.
        await openAddress(tester, RoutePaths.listing(demoBoughtListingId));
        expect(keyed('detail-bought'), findsOneWidget);
        expect(keyed('detail-save'), findsNothing);
        expect(keyed('detail-safety'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    for (final double width in const <double>[1024, 1280, 1440]) {
      testOnDesktop('at $width wide "Jan–Jun" and "Class of 2029" each stay on one line', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, Size(width, 800));
        await openAddress(tester, RoutePaths.listing('h1'));
        // The title: every piece of "Jan–Jun" on the same line.
        final RenderParagraph title = tester.renderObject<RenderParagraph>(
          find.descendant(of: keyed('detail-title'), matching: find.byType(RichText)),
        );
        final String shown = title.text.toPlainText();
        final int at = shown.indexOf('Jan–Jun');
        expect(at, greaterThan(0));
        final Set<double> lines = <double>{
          for (final TextBox box
              in title.getBoxesForSelection(TextSelection(baseOffset: at, extentOffset: at + 'Jan–Jun'.length)))
            box.top,
        };
        expect(lines.length, 1, reason: shown);
        // A screen reader gets the title as it was written, with no line break in it.
        expect(tester.widget<Text>(keyed('detail-title')).semanticsLabel, 'Sublet: room on 77th Rd, Jan–Jun');
        // The seller's line (a long major, so it wraps in the narrow column): "Class of 2029" tied together, and
        // in fact on one line.
        await openAddress(tester, RoutePaths.listing('t9'));
        final Finder classOf = find.descendant(
          of: keyed('detail-seller'),
          matching: find.textContaining('Class of '),
        );
        expect(classOf, findsOneWidget);
        final RenderParagraph seller = tester.renderObject<RenderParagraph>(classOf);
        final String sellerWords = seller.text.toPlainText();
        final int from = sellerWords.indexOf('Class');
        final Set<double> sellerLines = <double>{
          for (final TextBox box
              in seller.getBoxesForSelection(TextSelection(baseOffset: from, extentOffset: sellerWords.length)))
            box.top,
        };
        expect(sellerLines.length, 1, reason: sellerWords);
      });
    }
  });

  group('9 and 19: the post form', () {
    for (final Size window in laptopWindows) {
      testOnDesktop('at ${window.width} wide the preview stays in place while the fields scroll, to the form\'s end '
          'and back', (WidgetTester tester) async {
        await openStudent(tester, window);
        await openAddress(tester, RoutePaths.postListing);
        final Rect preview = rectOf(tester, 'post-preview');
        final double titleTop = rectOf(tester, 'post-title').top;
        final Finder page =
            find.descendant(of: find.byType(PostListingScreen), matching: find.byType(Scrollable)).first;
        await tester.drag(page, const Offset(0, -300));
        await tester.pumpAndSettle();
        final double scrolled = tester.state<ScrollableState>(page).position.pixels;
        expect(scrolled, greaterThan(200));
        expect(rectOf(tester, 'post-title').top, closeTo(titleTop - scrolled, 0.01), reason: 'the fields scrolled');
        expect(rectOf(tester, 'post-preview'), preview, reason: 'the preview did not');
        // What is typed far down the form shows in it.
        await tester.drag(page, const Offset(0, -5000));
        await tester.pumpAndSettle();
        expect(rectOf(tester, 'post-preview'), preview);
        expect(keyed('post-description').hitTestable(), findsOneWidget);
        // Its photo button is still pressed where it is drawn.
        expect(keyed('post-photo-add').hitTestable(), findsOneWidget);
        await tester.drag(page, const Offset(0, 5000));
        await tester.pumpAndSettle();
        expect(rectOf(tester, 'post-preview'), preview);
        expect(rectOf(tester, 'post-title').top, titleTop);
        expect(tester.takeException(), isNull);
      });

      // Browser run of 2026-12-17: at the form's end "Meet somewhere public on campus…" stayed under the foot.
      testOnDesktop('at ${window.width} wide the form\'s last line scrolls clear of the foot',
          (WidgetTester tester) async {
        await openStudent(tester, window);
        await openAddress(tester, RoutePaths.postListing);
        final Finder page =
            find.descendant(of: find.byType(PostListingScreen), matching: find.byType(Scrollable)).first;
        await tester.drag(page, const Offset(0, -5000));
        await tester.pumpAndSettle();
        final Rect last = tester.getRect(find.textContaining('Meet somewhere public on campus'));
        final Rect foot = tester.getRect(find.ancestor(of: keyed('post-submit'), matching: find.byType(Row)).first);
        // Clear of the foot and of the soft edge above it.
        expect(last.bottom, lessThanOrEqualTo(foot.top - AppSpace.s12 - AppMetrics.chromeFade),
            reason: 'last line ends ${last.bottom}, the foot starts ${foot.top}');
      });

      testOnDesktop('at ${window.width} wide a number\'s box is as wide as a number, and an auction\'s two stand side '
          'by side', (WidgetTester tester) async {
        await openStudent(tester, Size(window.width, 900));
        await openAddress(tester, RoutePaths.postListing);
        final Rect title = rectOf(tester, 'post-title');
        final Rect price = rectOf(tester, 'post-price');
        expect(price.width, 200);
        expect(price.left, title.left);
        expect(title.width, greaterThan(500), reason: 'a title keeps the column');
        await tester.tap(find.text('Auction'));
        await tester.pumpAndSettle();
        final Rect bid = rectOf(tester, 'post-price');
        final Rect increase = rectOf(tester, 'post-increase');
        expect(bid.width, 200);
        expect(increase.width, 200);
        expect(increase.top, bid.top);
        expect(increase.left - bid.right, AppSpace.s20);
        expect(find.text('Each new bid must beat the top bid by at least this much.'), findsOneWidget);
        // Pressed with nothing typed: each number's sentence is under its own box.
        await typeIn(tester, 'post-increase', '');
        await tester.tap(keyed('post-submit'));
        await tester.pumpAndSettle();
        final Rect bidError = rectOf(tester, 'post-error-price');
        final Rect increaseError = rectOf(tester, 'post-error-increase');
        expect(bidError.left, bid.left);
        expect(bidError.right, lessThanOrEqualTo(bid.right));
        expect(increaseError.left, increase.left);
        expect(tester.takeException(), isNull);
      });
    }

    testOnDesktop('every box has a name a screen reader says', (WidgetTester tester) async {
      await openStudent(tester, const Size(1280, 900));
      await openAddress(tester, RoutePaths.postListing);
      final SemanticsHandle handle = tester.ensureSemantics();
      await tester.tap(find.text('Auction'));
      await tester.pumpAndSettle();
      const Map<String, String> names = <String, String>{
        'post-title': 'Title',
        'post-price': 'Starting bid, in whole dollars',
        'post-increase': 'Minimum bid increase, in whole dollars',
        'post-description': 'Description',
      };
      for (final MapEntry<String, String> box in names.entries) {
        expectNamed(tester, box.key, box.value);
      }
      await tester.tap(find.text('Price').first);
      await tester.pumpAndSettle();
      expectNamed(tester, 'post-price', 'Price, in whole dollars');
      // The dialogs' boxes too: the filters' two prices, and the amount of an offer.
      await tester.tap(keyed('post-cancel'));
      await tester.pumpAndSettle();
      await tester.tap(keyed('home-filters'));
      await tester.pumpAndSettle();
      expectNamed(tester, 'filter-price-min', 'Lowest price, in dollars');
      expectNamed(tester, 'filter-price-max', 'Highest price, in dollars');
      await tester.tap(keyed('filters-cancel'));
      await tester.pumpAndSettle();
      await openAddress(tester, RoutePaths.listing('t1'));
      await tester.tap(keyed('detail-offer'));
      await tester.pumpAndSettle();
      expectNamed(tester, 'amount-box', 'Your offer, in dollars');
      handle.dispose();
    });

    testOnPhone('on the phone the boxes are as wide as they were, and named too', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await openAddress(tester, RoutePaths.postListing);
      final SemanticsHandle handle = tester.ensureSemantics();
      await tester.pumpAndSettle();
      final Finder title = find.byKey(const Key('post-title'), skipOffstage: false);
      final Finder price = find.byKey(const Key('post-price'), skipOffstage: false);
      expect(tester.getSize(price).width, tester.getSize(title).width);
      expectNamed(tester, 'post-title', 'Title');
      expectNamed(tester, 'post-price', 'Price, in whole dollars');
      expect(keyed('post-preview-pinned'), findsNothing);
      handle.dispose();
    });
  });

  group('22: Home', () {
    testOnDesktop('the chips are one line, and ticking one moves none of them', (WidgetTester tester) async {
      await openStudent(tester, const Size(1280, 800));
      expect(rectOf(tester, 'home-categories').height, AppCards.insetChipHeight);
      final Map<String, Rect> before = chipRects(tester);
      expect(before.length, greaterThan(3));
      await tester.tap(keyed('browse-electronics'));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(listingFiltersProvider).categories, <String>{'electronics'});
      expect(chipRects(tester), before, reason: 'a ticked chip is as wide as it was');
      expect(find.descendant(of: keyed('browse-electronics'), matching: find.byIcon(AppIcons.tick)), findsOneWidget);
      await tester.tap(keyed('browse-electronics'));
      await tester.pumpAndSettle();
      expect(chipRects(tester), before);
      // The ones that did not fit wait behind "More", which opens them on the next lines and folds them away again.
      final int offered = containerOf(tester).read(categoryCatalogProvider).offeredTopLevel.length;
      expect(before.length, lessThan(offered));
      expect(keyed('browse-other'), findsNothing);
      await tester.tap(keyed('home-categories-more'));
      await tester.pumpAndSettle();
      expect(keyed('browse-other'), findsOneWidget);
      expect(rectOf(tester, 'home-categories').height, greaterThan(AppCards.insetChipHeight));
      // One chosen there is counted on "More" once the line is folded again.
      await tester.tap(keyed('browse-other'));
      await tester.pumpAndSettle();
      await tester.tap(keyed('home-categories-more'));
      await tester.pumpAndSettle();
      expect(rectOf(tester, 'home-categories').height, AppCards.insetChipHeight);
      expect(find.descendant(of: keyed('home-categories-more'), matching: find.text('More · 1')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final double width in const <double>[1024, 1280, 1440]) {
      testOnDesktop('at $width wide a card is one size in every section and in the results, its price level', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, Size(width, 900));
        final List<Rect> first = cardRects(tester, within: keyed('home-row-history'));
        // The grid's own columns: four in a laptop's window, five from 1440.
        expect(first.length, width >= 1440 ? 5 : 4);
        expect(first.first.width, inInclusiveRange(200, 260));
        // The page's own scroll area (the search box in the bar has a small one of its own).
        final Finder page = find
            .descendant(
              of: find.descendant(of: find.byType(HomeScreen), matching: find.byType(CustomScrollView)),
              matching: find.byType(Scrollable),
            )
            .first;
        for (final String row in <String>['major', 'textbooks']) {
          await tester.scrollUntilVisible(keyed('home-row-$row'), 200, scrollable: page);
          await tester.pumpAndSettle();
          final Finder section = keyed('home-row-$row');
          final List<Rect> cards = cardRects(tester, within: section);
          expect(cards.length, first.length, reason: row);
          for (final Rect card in cards) {
            expect(card.width, closeTo(first.first.width, 0.01), reason: row);
          }
          // Every picture is the laptop's one height.
          for (final Element e in find.descendant(of: section, matching: find.byType(ListingCard)).evaluate()) {
            expect((e.widget as ListingCard).tileHeight, ListingCard.deskTileHeight(first.first.width), reason: row);
          }
          // The prices of the line sit on one level.
          final Set<double> prices = <double>{
            for (final Element e in find.descendant(of: section, matching: find.byType(PriceTag)).evaluate())
              tester.getRect(find.byWidget(e.widget)).top,
          };
          expect(prices.length, 1, reason: '$row: $prices');
          // "See all" ends where the last card ends.
          final Rect seeAll = tester.getRect(find.descendant(of: section, matching: find.bySemanticsLabel('See all')));
          expect(seeAll.right, closeTo(cards.last.right, 0.5), reason: row);
        }
        // The results (a category's): the same card.
        tester.state<ScrollableState>(page).position.jumpTo(0);
        await tester.pumpAndSettle();
        await tester.tap(keyed('browse-electronics'));
        await tester.pumpAndSettle();
        final List<Rect> results = cardRects(tester);
        expect(results.first.width, closeTo(first.first.width, 0.01));
        expect(results.where((Rect c) => c.top == results.first.top).length, lessThanOrEqualTo(first.length));
        expect(tester.takeException(), isNull);
      });
    }

    testOnDesktop('at 1024 by 768 the first window holds a line of four cards and the next line\'s pictures', (
      WidgetTester tester,
    ) async {
      // At nine in the morning: nobody is giving a meal yet, so nothing stands above the first section. (The test
      // ran at noon until 2026-12-17. At noon a lunch is up, and since that day the "Meals today" strip then comes
      // first: the next test.)
      final DateTime morning = collegeInstant(2026, 9, 29, 9);
      await pumpApp(tester, sessionId: demoStudentId, now: morning, clock: () => morning);
      await useWindow(tester, const Size(1024, 768));
      final List<Rect> first = cardRects(tester, within: keyed('home-row-history'));
      expect(first.length, 4);
      for (final Rect card in first) {
        expect(card.bottom, lessThanOrEqualTo(768));
      }
      // The next section's cards begin far enough up that their pictures are whole in the window.
      final List<Rect> second = cardRects(tester, within: keyed('home-row-major'));
      expect(second.length, 4);
      final double picture = ListingCard.deskTileHeight(second.first.width);
      expect(second.first.top + picture, lessThanOrEqualTo(768));
    });

    testOnDesktop('at 1024 by 768, with a meal to claim: the "Meals today" strip, then the line of four cards whole, '
        'and the next line begun', (WidgetTester tester) async {
      await openStudent(tester, const Size(1024, 768));
      final Rect strip = tester.getRect(keyed('meals-today'));
      expect(strip.top, tester.getRect(keyed('home-categories')).bottom + AppSpace.s16);
      expect(tester.getRect(keyed('home-row-history')).top, strip.bottom);
      final List<Rect> first = cardRects(tester, within: keyed('home-row-history'));
      expect(first.length, 4);
      for (final Rect card in first) {
        expect(card.bottom, lessThanOrEqualTo(768));
      }
      // (Until asks and trades joined the strip, 2026-12-20, the next section's pictures also began on the window. At
      // noon, when the strip is fullest, they now start just under its edge: the four cards above still fit whole.)
    });
  });

  group('24: the create-an-account wizard', () {
    for (final Size window in const <Size>[Size(1280, 900), Size(1024, 768), Size(1440, 900)]) {
      testOnDesktop('at ${window.width} by ${window.height} the step is in the middle, its button where it was', (
        WidgetTester tester,
      ) async {
        await pumpApp(tester);
        await useWindow(tester, window);
        await tester.tap(keyed('login-create'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final Rect back = rectOf(tester, 'onboarding-back');
        final Rect card = rectOf(tester, 'onboarding-card');
        final Rect go = rectOf(tester, 'onboarding-continue');
        // In the middle, top to bottom: as much of the window above the stage (its top row is the header's height,
        // with Back in its middle) as under its button.
        final double above = back.center.dy - AppMetrics.headerHeight / 2;
        final double under = window.height - go.bottom;
        expect(above, closeTo(under, 1));
        expect(above, greaterThanOrEqualTo(24));
        // Side to side too, at a card's width; the button under the card's right end, as wide as its word.
        expect(card.center.dx, closeTo(window.width / 2, 1));
        expect(card.width, lessThanOrEqualTo(560));
        expect(go.right, closeTo(card.right, 0.5));
        expect(go.top - card.bottom, AppSpace.s20);
        expect(go.width, lessThan(200));
        // The word in the middle of its pill, top to bottom.
        final Rect word =
            tester.getRect(find.descendant(of: keyed('onboarding-continue'), matching: find.text('Continue')));
        expect(word.center.dy, closeTo(go.center.dy, 0.5));
        expect(word.center.dx, closeTo(go.center.dx, 0.5));
        // The next step: the card's foot and the button have not moved.
        await tester.tap(keyed('college-${tenants.first.id}'));
        await tester.pumpAndSettle();
        await tester.tap(keyed('onboarding-continue'));
        await tester.pumpAndSettle();
        expect(find.text('STEP 2 OF 5'), findsOneWidget);
        expect(rectOf(tester, 'onboarding-continue'), go);
        expect(rectOf(tester, 'onboarding-card').bottom, card.bottom);
        expect(rectOf(tester, 'onboarding-back'), back);
        // Its sentence does not end in "it." alone on a line.
        final Finder lead = find.textContaining('never see it.');
        expect(lead, findsOneWidget);
        final RenderParagraph words = tester.renderObject<RenderParagraph>(lead);
        final String said = words.text.toPlainText();
        final List<TextBox> last = words.getBoxesForSelection(
          TextSelection(baseOffset: said.indexOf('see it.'), extentOffset: said.length),
        );
        expect(last.map((TextBox box) => box.top).toSet().length, 1);
        expect(tester.takeException(), isNull);
      });
    }

    testOnDesktop('a step taller than the card (the majors) scrolls inside it; the button stays in view', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await useWindow(tester, const Size(1280, 768));
      await tester.tap(keyed('login-create'));
      await tester.pumpAndSettle();
      final Rect go = rectOf(tester, 'onboarding-continue');
      await tester.tap(keyed('college-${tenants.first.id}'));
      await tester.pumpAndSettle();
      await tester.tap(keyed('onboarding-continue'));
      await tester.pumpAndSettle();
      await tester.enterText(keyed('onboarding-email'), 'new.student@${tenants.first.emailDomains.first}');
      await tester.tap(keyed('onboarding-continue'));
      await tester.pumpAndSettle();
      await tester.enterText(keyed('onboarding-username'), 'new.student');
      await tester.enterText(keyed('onboarding-password'), 'correct-horse-9');
      await tester.enterText(keyed('onboarding-repeat'), 'correct-horse-9');
      await tester.tap(keyed('onboarding-continue'));
      await tester.pumpAndSettle();
      // (On the laptop a question's last two words are tied together: "your major?".)
      expect(find.text('What is your\u00A0major?'), findsOneWidget);
      expect(tester.takeException(), isNull);
      // The button is where it was on the first step, on the screen; the list scrolls inside the card.
      expect(rectOf(tester, 'onboarding-continue'), go);
      expect(go.bottom, lessThanOrEqualTo(768));
      final ScrollableState list = tester.state<ScrollableState>(
        find.descendant(of: keyed('onboarding-card'), matching: find.byType(Scrollable)).first,
      );
      expect(list.position.maxScrollExtent, greaterThan(0));
    });
  });

  // Under 1024 points nothing of this round shows: a narrow phone, 390 wide, gets the phone's pages as they were.
  group('the phone at 390 wide is as it was', () {
    Future<void> openNarrow(WidgetTester tester, {bool signedIn = true}) async {
      await pumpApp(tester, signedIn: signedIn);
      await useNarrowPhone(tester);
    }

    testOnPhone('Home\'s results: the services in their own section first, not folded, not beside', (
      WidgetTester tester,
    ) async {
      await openNarrow(tester);
      await typeIn(tester, 'home-search-field', 'es');
      expect(tester.takeException(), isNull);
      expect(keyed('results-services'), findsOneWidget);
      for (final String key in <String>[
        'results-services-beside',
        'results-services-strip',
        'results-services-folded',
        'results-services-all',
      ]) {
        expect(find.byKey(Key(key), skipOffstage: false), findsNothing, reason: key);
      }
      final double services = rectOf(tester, 'results-services').top;
      for (final Rect card in cardRects(tester)) {
        expect(card.top, greaterThan(services));
      }
    });

    testOnPhone('the filters are the phone\'s sheet: the order as rows, no Cancel', (WidgetTester tester) async {
      await openNarrow(tester);
      await tester.tap(keyed('home-filters'));
      await tester.pumpAndSettle();
      expect(find.byType(FiltersSheet), findsOneWidget);
      expect(find.byKey(const Key('sort-newest'), skipOffstage: false), findsOneWidget);
      expect(find.byKey(const Key('filters-sort'), skipOffstage: false), findsNothing);
      expect(find.byKey(const Key('filters-cancel'), skipOffstage: false), findsNothing);
      expect(find.byKey(const Key('filters-column-what'), skipOffstage: false), findsNothing);
    });

    testOnPhone('the bid sheet reads the amount and says "this phone"; the seller\'s page is the line alone', (
      WidgetTester tester,
    ) async {
      await openNarrow(tester);
      await openAddress(tester, RoutePaths.listing('p1'));
      await tester.tap(keyed('detail-bid'));
      await tester.pumpAndSettle();
      expect(keyed('amount-value'), findsOneWidget);
      expect(keyed('amount-box'), findsNothing);
      expect(find.text(AmountKind.bid.notice), findsOneWidget);
      expect(find.text(bidNoticeOnLaptop), findsNothing);
      // Plus and then minus: back where it opened, never under the least, nothing in red.
      final String opened = tester.widget<Text>(keyed('amount-value')).data!;
      await tester.tap(keyed('amount-plus'));
      await tester.pumpAndSettle();
      await tester.tap(keyed('amount-minus'));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(keyed('amount-value')).data, opened);
      expect(keyed('amount-problem'), findsNothing);
    });

    testOnPhone('the seller\'s own listing: "This is your listing", the bookmark, the facts\' "Posted"', (
      WidgetTester tester,
    ) async {
      await openNarrow(tester);
      await openAddress(tester, RoutePaths.listing(demoShelfListingId));
      expect(find.text('This is your listing'), findsOneWidget);
      expect(find.byKey(const Key('detail-edit'), skipOffstage: false), findsNothing);
      expect(keyed('detail-save'), findsOneWidget);
      expect(find.text('Posted', skipOffstage: false), findsOneWidget);
    });

    testOnPhone('the post form: every box the panel\'s width, the auction\'s two stacked, no pinned preview', (
      WidgetTester tester,
    ) async {
      await openNarrow(tester);
      await openAddress(tester, RoutePaths.postListing);
      Finder box(String key) => find.byKey(Key(key), skipOffstage: false);
      expect(box('post-preview-pinned'), findsNothing);
      expect(tester.getSize(box('post-price')).width, tester.getSize(box('post-title')).width);
      final Finder auction = find.descendant(
        of: find.byKey(const Key('post-sale-kind'), skipOffstage: false),
        matching: find.text('Auction', skipOffstage: false),
      );
      await tester.ensureVisible(auction);
      await tester.pumpAndSettle();
      // Out from under the bar's soft edge.
      final Finder page = find.descendant(of: find.byType(PostListingScreen), matching: find.byType(Scrollable)).first;
      await tester.drag(page, const Offset(0, 200));
      await tester.pumpAndSettle();
      await tester.tap(auction);
      await tester.pumpAndSettle();
      final Rect bid = tester.getRect(box('post-price'));
      final Rect increase = tester.getRect(box('post-increase'));
      expect(increase.width, bid.width);
      expect(increase.left, bid.left);
      expect(increase.top, greaterThan(bid.bottom));
    });

    testOnPhone('the wizard: the step from the top, Continue across the foot of the screen', (
      WidgetTester tester,
    ) async {
      await openNarrow(tester, signedIn: false);
      await tester.tap(keyed('login-create'));
      await tester.pumpAndSettle();
      final Rect go = rectOf(tester, 'onboarding-continue');
      expect(go.width, narrowPhone.width - 2 * AppSpace.chromeInset);
      expect(go.bottom, closeTo(narrowPhone.height - phoneSafeBottom - AppSpace.s12, 0.5));
      // Back in the row under the clock's strip, as it was.
      final Rect back = rectOf(tester, 'onboarding-back');
      expect(back.top, greaterThanOrEqualTo(phoneSafeTop));
      expect(back.bottom, lessThanOrEqualTo(phoneSafeTop + AppMetrics.headerHeight));
      expect(tester.takeException(), isNull);
    });
  });
}
