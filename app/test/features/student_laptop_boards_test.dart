// The two corkboards and their pages in the students' laptop frame (lib/core/router/student_frame.dart), pumped at
// every width a reviewer checks them at (1024, 1200, 1280, 1360 and 1440), in the way student_laptop_frame_test.dart
// checks the frame itself:
//
//   - the Service Hub and the Bounty Board: the chips on a bar of their own (one line, or two of about the same
//     length, never a chip alone on a line); the board as wide as the room, with more columns of paper the wider it
//     is and no piece of paper a poster; the masthead beside the card that creates a service (posts a request);
//   - a service's page and a request's page: two pieces of paper side by side; the owner, Message and the bookmark
//     (who asked, the claims and the action) on the sheet beside; the ratings row as wide as the words above it,
//     folding and opening in place; nothing moving when a rating is saved or reported;
//   - the service form and the request form: the fields beside a preview of the note, the button as wide as its
//     words; "Is it already on LCM?" as a dialog; the settle page's two questions side by side;
//   - Bookmarks' Services tab as a grid; "My services" and "My Looking For posts" on Account as tables, with their
//     row actions; the Business Owner chip;
//   - the small items: the hub's "did not load" note, the service form's button sending once, the edit form waiting
//     for its service, the toast for a refused bookmark (once, on the page in front), and the paper a service's page
//     shows while it loads (what needs the server build is checked there: test_server/services_small_items_test.dart);
//   - at 1023 wide every one of these pages is the phone's.
//
// The words are drawn in Roboto, the browser build's font (support/real_font.dart), so "cut" is what a reader sees.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/bookmark_disc.dart';
import 'package:lcm/core/widgets/confirm_sheet.dart';
import 'package:lcm/core/widgets/corkboard/board_desk.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_layout.dart';
import 'package:lcm/core/widgets/desk_group_table.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/core/widgets/student_desk.dart';
import 'package:lcm/features/account/presentation/account_screen.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_draft.dart';
import 'package:lcm/features/bounties/data/bounty_writes.dart';
import 'package:lcm/features/bounties/data/simulated_claims.dart';
import 'package:lcm/features/bounties/presentation/bounty_board_layout.dart';
import 'package:lcm/features/bounties/presentation/bounty_board_screen.dart';
import 'package:lcm/features/bounties/presentation/bounty_detail.dart';
import 'package:lcm/features/bounties/presentation/bounty_note.dart';
import 'package:lcm/features/bounties/presentation/post_bounty_screen.dart';
import 'package:lcm/features/bounties/presentation/settle_bounty_screen.dart';
import 'package:lcm/features/bounties/presentation/suggestions_sheet.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/server_service_bookmarks.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/businesses/data/service_draft.dart';
import 'package:lcm/features/businesses/data/service_writes.dart';
import 'package:lcm/features/businesses/presentation/board_layout.dart';
import 'package:lcm/features/businesses/presentation/bookmarked_services_tab.dart';
import 'package:lcm/features/businesses/presentation/business_card.dart';
import 'package:lcm/features/businesses/presentation/business_dashboard_screen.dart';
import 'package:lcm/features/businesses/presentation/business_flyer.dart';
import 'package:lcm/features/businesses/presentation/rate_service_sheet.dart';
import 'package:lcm/features/businesses/presentation/service_form_screen.dart';
import 'package:lcm/features/businesses/presentation/services_screen.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';

/// The widths, each in a window 900 tall.
const List<double> widths = <double>[1024, 1200, 1280, 1360, 1440];

/// The three laptop windows a reviewer looks at.
const List<Size> laptops = <Size>[Size(1024, 768), Size(1280, 800), Size(1440, 900)];

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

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

/// Signs in as [accountId] in a window of [size] and lands on Home, on the dashboards' day (2 December 2026), which
/// the demo's ratings are dated around.
Future<void> openStudent(
  WidgetTester tester,
  Size size, {
  String accountId = demoStudentId,
  List<Override> overrides = const <Override>[],
}) async {
  await pumpApp(tester, sessionId: accountId, clock: () => dashNow, overrides: overrides);
  await useWindow(tester, size);
}

/// Goes to [address] as a pasted link or a reload would: that page alone, nothing under it.
Future<void> landOn(WidgetTester tester, String address) async {
  containerOf(tester).read(appRouterProvider).go(address);
  await tester.pumpAndSettle();
}

/// The frame as it must be in a laptop-width window: the rail, no tab bar, nothing thrown while laying out. (A
/// service's page and a request's page are see-through, so the rail of the board under them is found too: the two
/// are the same picture in the same place.)
void expectFramed(WidgetTester tester, {String? reason}) {
  expect(tester.takeException(), isNull, reason: reason);
  expect(rail(), findsWidgets, reason: reason);
  expect(tabBar(), findsNothing, reason: reason);
}

/// The room beside the rail: where the page in front is drawn.
Rect room(WidgetTester tester) => tester.getRect(find.byType(StudentDesk).last);

/// The margin each side of a laptop page's content in a window [width] wide.
double gutterAt(double width) => width >= AppDesk.gutterRoomyFrom ? AppDesk.gutterRoomy : AppDesk.gutter;

/// How many columns the things found by [papers] hang in: their different left edges.
int columnsOf(WidgetTester tester, Finder papers) =>
    <int>{for (final Element e in papers.evaluate()) tester.getRect(find.byWidget(e.widget)).left.round()}.length;

/// The lines a bar's chips sit on: how many chips share each top edge, top to bottom.
List<int> chipLines(WidgetTester tester) {
  final Map<int, int> lines = <int, int>{};
  for (final Element e in find.byType(BoardDeskChip).evaluate()) {
    final int top = tester.getRect(find.byWidget(e.widget)).top.round();
    lines[top] = (lines[top] ?? 0) + 1;
  }
  return <int>[for (final int top in lines.keys.toList()..sort()) lines[top]!];
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(keyed(key));
  await tester.pumpAndSettle();
}

/// Brings the thing with [key] to the middle of whatever scrolls it (clear of a phone's glass header) and taps it.
Future<void> tapVisible(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(keyed(key)), alignment: 0.5);
  await tester.pumpAndSettle();
  await tapKey(tester, key);
}

Future<void> type(WidgetTester tester, String key, String text) async {
  await Scrollable.ensureVisible(tester.element(keyed(key)), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.enterText(find.descendant(of: keyed(key), matching: find.byType(EditableText)), text);
  await tester.pumpAndSettle();
}

/// The open service page: how far it has scrolled. On a phone the paper scrolls inside itself; in the laptop's frame
/// the paper never does, and the whole page scrolls as one.
double paperScrolled(WidgetTester tester) {
  final Finder paper = find.descendant(of: keyed('flyer-paper-fade'), matching: find.byType(Scrollable));
  final Finder page = find.descendant(of: keyed('flyer-page-scroll'), matching: find.byType(Scrollable), matchRoot: true);
  return tester.state<ScrollableState>((paper.evaluate().isNotEmpty ? paper : page).first).position.pixels;
}

/// Where the service page's pieces are: the flyer's top edge and sides, the sheet beside it, the ratings row, and how
/// far the page has scrolled. (The flyer's bottom edge is left out: it grows as its ratings open.)
({double top, double left, double right, Rect side, Rect row, double scrolled}) flyerPlaces(WidgetTester tester) {
  final Rect paper = tester.getRect(keyed('flyer-paper'));
  return (
    top: paper.top,
    left: paper.left,
    right: paper.right,
    side: tester.getRect(keyed('flyer-side')),
    row: tester.getRect(keyed('flyer-ratings-row')),
    scrolled: paperScrolled(tester),
  );
}

/// Brings the Account page's section with [key] into view.
Future<void> showOnAccount(WidgetTester tester, String key) async {
  if (keyed(key).evaluate().isEmpty) {
    // Not built yet (a page that builds its sections as they come near the window): scroll down to it.
    await tester.scrollUntilVisible(
      find.byKey(Key(key)),
      240,
      scrollable: find.descendant(of: find.byType(AccountScreen), matching: find.byType(Scrollable)).first,
    );
  }
  await Scrollable.ensureVisible(tester.element(keyed(key)), alignment: 0.2);
  await tester.pumpAndSettle();
}

/// Posts a request as the signed-in student and has a simulated student claim it. Returns its id.
String postClaimedRequest(WidgetTester tester) {
  final ProviderContainer c = containerOf(tester);
  // No simulated claim of its own eight seconds later: the test adds the claim itself.
  c.read(simulatedStudentsProvider.notifier).set(on: false);
  final Outcome posted = c.read(bountyWritesProvider).post(
        const BountyDraft(
          title: 'Someone to hem a suit',
          kind: BountyKind.service, categoryId: 'other-service',
          details: 'Two inches off the trousers before Shabbos.',
          budget: '15',
        ),
      );
  final String id = (posted as Succeeded).id!;
  final Bounty request = c.read(bountyByIdProvider(id))!;
  expect(c.read(bountyWritesProvider).claimAsSimulated(id, SimulatedClaims.helperFor(request)!), isTrue);
  return id;
}

/// A pretend server for the service form that answers only when the test says so, and counts what it was sent.
class _SlowWrites implements ServiceWrites {
  int created = 0;
  final Completer<Outcome> answer = Completer<Outcome>();

  @override
  Future<Outcome> create(ServiceDraft draft) {
    created += 1;
    return answer.future;
  }

  @override
  Future<Outcome> saveEdit(String id, ServiceDraft draft) => answer.future;

  @override
  Future<Outcome> delist(String id) async => const Succeeded();

  @override
  Outcome approve(String id) => const Succeeded();

  @override
  Outcome reject(String id, String reason) => const Succeeded();
}

void main() {
  setUpAll(loadRealFont);
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  group('the Service Hub', () {
    for (final double width in widths) {
      testOnDesktop('at $width wide: the chips on a bar, the board as wide as the room, the masthead beside the '
          'card that creates a service, cards in columns', (WidgetTester tester) async {
        await openStudent(tester, Size(width, 900));
        await tapKey(tester, 'tab-services');
        expectFramed(tester);
        expect(find.byType(ServicesScreen), findsOneWidget);
        expect(cutIn(find.byType(DeskPageBar), 'bar'), isEmpty);
        // The chips: every one showing, drawn for a mouse, not the phone's strip of glass.
        final int choices = 2 + containerOf(tester).read(serviceCategoriesProvider).length;
        expect(find.byType(BoardDeskChip), findsNWidgets(choices));
        expect(keyed('board-filter-strip'), findsNothing);
        expect(cutIn(find.byType(BoardDeskChips), 'chips'), isEmpty);
        final Rect chips = tester.getRect(find.byType(BoardDeskChips));
        final Rect here = room(tester);
        expect(chips.left, greaterThanOrEqualTo(here.left + gutterAt(width) - 0.5));
        expect(chips.right, lessThanOrEqualTo(here.right - gutterAt(width) + 0.5));
        // One line, or a full first line and the rest on a second: never a chip alone on a line.
        final List<int> lines = chipLines(tester);
        expect(lines.length, lessThanOrEqualTo(2), reason: '$lines');
        if (lines.length == 2) expect(lines[1], greaterThanOrEqualTo(2), reason: '$lines');
        if (lines.length == 2) expect(lines[0], greaterThanOrEqualTo(lines[1]), reason: '$lines');
        // The board fills the room between its margins.
        final Rect board = tester.getRect(keyed('corkboard'));
        expect(board.left, closeTo(here.left + gutterAt(width), 0.5));
        expect(board.right, closeTo(here.right - gutterAt(width), 0.5));
        // The masthead and the card that creates a service share the top row, half each.
        final Rect masthead = tester.getRect(find.byType(BoardMasthead));
        final Rect post = tester.getRect(keyed('service-post-card'));
        expect(post.top, closeTo(masthead.top, 0.5));
        expect(post.left, greaterThan(masthead.right));
        expect(post.width, closeTo(masthead.width, 3));
        expect(cutIn(find.byType(BoardMasthead), 'masthead'), isEmpty);
        expect(cutIn(keyed('service-post-card'), 'the card that creates a service'), isEmpty);
        // Cards: as many columns as the layout rule gives this board, none a poster.
        final double content = board.width - 2 * (BoardMetrics.frame + BoardMetrics.corkPadding);
        final int columns = CorkDeskMetrics.columns(content);
        expect(columnsOf(tester, find.byType(BusinessPaperCard)), columns);
        expect(columns, greaterThanOrEqualTo(3));
        for (final Element e in find.byType(BusinessPaperCard).evaluate()) {
          final double cardWidth = tester.getSize(find.byWidget(e.widget)).width;
          expect(cardWidth, greaterThanOrEqualTo(CorkDeskMetrics.columnLeast));
          expect(cardWidth, lessThan(320));
        }
        expect(cutIn(find.byType(CategoryLabelStrip), 'label'), isEmpty);
        // A chip filters the board and brings its group under the bar; the chosen chip says so.
        await tapKey(tester, 'board-chip-tutoring');
        expect(tester.takeException(), isNull);
        expect(tester.widget<BoardDeskChip>(keyed('board-chip-tutoring')).selected, isTrue);
        expect(tester.widget<BoardDeskChip>(keyed('board-chip-all')).selected, isFalse);
        expect(
          containerOf(tester).read(boardBusinessesProvider).every((Business b) => b.category.name == 'tutoring'),
          isTrue,
        );
        final Rect strip = tester.getRect(keyed('board-group-tutoring'));
        expect(strip.top, greaterThan(tester.getRect(find.byType(BoardDeskChips)).bottom));
        expect(strip.bottom, lessThan(900));
        // The lines of chips did not change when one was chosen.
        expect(chipLines(tester), lines);
        // Bookmarked, with nothing bookmarked: the card that says so, two columns wide at most.
        await tapKey(tester, 'board-chip-bookmarked');
        expect(tester.takeException(), isNull);
        expect(tester.getSize(keyed('board-empty')).width, lessThan(board.width * 0.75));
        expect(cutIn(keyed('board-empty'), 'empty'), isEmpty);
        await tapKey(tester, 'board-chip-all');
        // A card opens the service's page.
        await tester.ensureVisible(keyed('business-b01'));
        await tester.pumpAndSettle();
        await tapKey(tester, 'business-b01');
        expect(find.byType(BusinessFlyer), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testOnDesktop('a chip brings its group up under the bar, in a window too short to show the whole board', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, const Size(1280, 560));
      await tapKey(tester, 'tab-services');
      final double restingTop = tester.getRect(keyed('corkboard')).top;
      await tapKey(tester, 'board-chip-barbers');
      // The masthead has gone up under the bar; the group's label strip sits just under the bar's soft edge.
      final Rect chips = tester.getRect(find.byType(BoardDeskChips));
      final Rect strip = tester.getRect(keyed('board-group-barbers'));
      expect(tester.getRect(keyed('corkboard')).top, lessThan(restingTop - 100));
      expect(strip.top, inInclusiveRange(chips.bottom, chips.bottom + 60));
      // "All" goes back to the top of the board.
      await tapKey(tester, 'board-chip-all');
      expect(tester.getRect(keyed('corkboard')).top, restingTop);
      expect(tester.takeException(), isNull);
    });

    testOnDesktop('the wider the room, the more columns of cards (and of notes on the Bounty Board)', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, const Size(1024, 900));
      final List<int> cards = <int>[];
      final List<int> notes = <int>[];
      for (final double width in <double>[1024, 1280, 1440, 1700]) {
        await useWindow(tester, Size(width, 900));
        await tapKey(tester, 'tab-services');
        cards.add(columnsOf(tester, find.byType(BusinessPaperCard)));
        await tapKey(tester, 'tab-bounties');
        notes.add(columnsOf(tester, find.byType(BountyNoteCard)));
        expect(tester.takeException(), isNull, reason: '$width');
      }
      expect(cards, <int>[3, 4, 4, 5]);
      expect(notes, <int>[3, 4, 4, 5]);
    });

    testOnDesktop('at 150 % text the boards, a service\'s page and a request\'s page still lay out, with fewer '
        'columns so a card\'s words keep their room', (WidgetTester tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openStudent(tester, const Size(1280, 800));
      await tapKey(tester, 'tab-services');
      expect(tester.takeException(), isNull);
      expect(columnsOf(tester, find.byType(BusinessPaperCard)), inInclusiveRange(2, 3));
      expect(cutIn(find.byType(BoardMasthead), 'masthead'), isEmpty);
      await openAddress(tester, RoutePaths.service('b20'));
      expect(tester.takeException(), isNull);
      expect(keyed('flyer-side'), findsOneWidget);
      expect(cutIn(keyed('flyer-side'), 'side'), isEmpty);
      await tapKey(tester, 'flyer-ratings-fold');
      expect(tester.takeException(), isNull);
      await tapKey(tester, 'flyer-close');
      await tapKey(tester, 'tab-bounties');
      expect(tester.takeException(), isNull);
      expect(columnsOf(tester, find.byType(BountyNoteCard)), inInclusiveRange(2, 3));
      expect(cutIn(find.byType(BountyMasthead), 'masthead'), isEmpty);
      expect(cutIn(keyed('bounty-post-card'), 'post card'), isEmpty);
      await openAddress(tester, RoutePaths.bounty('lf-1'));
      expect(tester.takeException(), isNull);
      expect(cutIn(keyed('bounty-side'), 'side'), isEmpty);
    });

    test('the bar puts its chips on one line when they fit, and otherwise fills its first line before it breaks', () {
      // They fit.
      expect(BoardDeskChips.firstLineCount(<double>[60, 120, 100], 400), 3);
      // Too many for the line: as many as fit go on the first (the reviewer saw it break early with room left).
      expect(BoardDeskChips.firstLineCount(<double>[60, 120, 100, 150, 150, 110, 120, 100, 140], 900), 7);
      // One left over would sit alone on the second line: the first line's last chip keeps it company.
      expect(BoardDeskChips.firstLineCount(<double>[100, 100, 100, 100], 330), 2);
      // No split fits (a very narrow room): the chips simply wrap.
      expect(BoardDeskChips.firstLineCount(<double>[300, 300, 300], 320), isNull);
    });

    test('the board\'s laptop layout: columns from the width, the masthead and the card beside it level, strings only '
        'between neighbours of a row', () {
      final List<Business> businesses = <Business>[
        for (int i = 0; i < 9; i++)
          Business(
            id: 'x$i',
            ownerId: 'o$i',
            tenantId: 'lander',
            name: 'Service $i',
            category: i < 5 ? BusinessCategory.barbers : BusinessCategory.tutoring,
            ownerName: 'Owner $i',
            classYear: 2027,
            description: 'What it does.',
            priceNote: r'$10',
            hours: 'Sundays',
            area: 'Lobby',
            vouchCount: 0,
          ),
      ];
      final BoardLayout phone = BoardLayout.compute(businesses: businesses, width: 420);
      expect(phone.columns, 2);
      expect(phone.postCard.top, greaterThan(phone.masthead.bottom));
      final BoardLayout desk =
          BoardLayout.compute(businesses: businesses, width: 1000, desk: true);
      expect(desk.columns, 4);
      // The masthead over the first two columns, the card that creates a service over the other two, tops and bottoms level.
      expect(desk.masthead.left, desk.cards.first.rect.left);
      expect(desk.masthead.right, closeTo(desk.cards[1].rect.right, 0.01));
      expect(desk.postCard.left, closeTo(desk.cards[2].rect.left, 0.01));
      expect(desk.postCard.right, closeTo(desk.contentRect.right, 0.01));
      expect(desk.postCard.top, desk.masthead.top);
      expect(desk.postCard.bottom, desk.masthead.bottom);
      // Five barbers: four on the first row, the fifth alone on the second. Every piece of paper has one pin.
      final List<BoardCard> barbers = desk.cards.take(5).toList();
      expect(barbers[3].rect.left, greaterThan(barbers[2].rect.right));
      expect(barbers[4].rect.left, barbers[0].rect.left);
      expect(barbers[4].rect.top, greaterThan(barbers[0].rect.bottom));
      expect(desk.pins.map((BoardPin p) => p.piece).toSet().length, desk.pins.length);
      // A string ties a label to its first card, and a card to the next of its row: 2 labels, 3 + 3 neighbours.
      expect(desk.threads.length, 2 + 3 + 3);
      // No piece of paper reaches past the cork.
      for (final BoardCard card in desk.cards) {
        expect(card.rect.right, lessThanOrEqualTo(desk.contentRect.right + 0.01));
      }
      // With nothing to pin up the top row is the same, and the "nothing here" card is two columns wide, in the middle.
      final BoardLayout bare =
          BoardLayout.compute(businesses: const <Business>[], width: 1000, desk: true);
      expect(bare.masthead.width, closeTo(desk.masthead.width, 0.01));
      expect(bare.emptyCard!.width, closeTo(desk.masthead.width, 0.01));
      expect(bare.emptyCard!.center.dx, closeTo(500, 0.01));
    });
  });

  group('a service\'s page', () {
    for (final double width in widths) {
      testOnDesktop('at $width wide: the flyer and the sheet beside it; the ratings as wide as the words above them',
          (WidgetTester tester) async {
        await openStudent(tester, Size(width, 900));
        await tapKey(tester, 'tab-services');
        await openAddress(tester, RoutePaths.service('b20'));
        expectFramed(tester);
        final Rect here = room(tester);
        final Rect paper = tester.getRect(keyed('flyer-paper'));
        final Rect side = tester.getRect(keyed('flyer-side'));
        // Two pieces of paper side by side, tops level, in the middle of the room, inside its margins.
        expect(side.left, closeTo(paper.right + BoardPairWidths.gap, 0.5));
        expect(side.top, closeTo(paper.top, 0.5));
        expect(paper.left - here.left, closeTo(here.right - side.right, 1));
        expect(paper.left, greaterThanOrEqualTo(here.left + gutterAt(width) - 0.5));
        // The flyer at a width a column reads well at; the sheet neither squeezed nor stretched.
        expect(paper.width, lessThanOrEqualTo(AppDesk.readingWidth + 48));
        expect(paper.width, greaterThanOrEqualTo(520));
        expect(side.width, inInclusiveRange(BoardPairWidths.sideLeast, BoardPairWidths.sideMost));
        // The reviewer's finding: the ratings row runs exactly as wide as the flyer's own words, margin to margin.
        final Rect ratings = tester.getRect(keyed('flyer-ratings'));
        expect(ratings.left, closeTo(paper.left + 24, 0.5));
        expect(ratings.right, closeTo(paper.right - 24, 0.5));
        expect(ratings.width, lessThanOrEqualTo(AppDesk.readingWidth));
        expect(tester.getRect(keyed('flyer-ratings-chevron')).right, closeTo(paper.right - 24, 0.5));
        // On the sheet beside: who runs it, the stamp, Message and the bookmark.
        for (final String key in <String>['flyer-owner', 'flyer-stamp', 'flyer-message-button', 'flyer-bookmark']) {
          expect(find.descendant(of: keyed('flyer-side'), matching: keyed(key)), findsOneWidget, reason: key);
        }
        expect(find.descendant(of: keyed('flyer-paper'), matching: find.byType(BookmarkDisc)), findsNothing);
        expect(find.descendant(of: keyed('flyer-paper'), matching: find.byType(MainButton)), findsNothing);
        // Message and the bookmark are buttons as wide as their words (not as wide as the sheet), at the start of
        // the sheet's line, Message the solid one and first.
        final Rect message = tester.getRect(keyed('flyer-message-button'));
        final Rect bookmark = tester.getRect(keyed('flyer-bookmark'));
        expect(message.left, closeTo(side.left + BoardSidePaper.padding, 0.5));
        expect(message.width, lessThan(220));
        expect(bookmark.width, lessThan(160));
        expect(message.overlaps(bookmark), isFalse);
        expect(bookmark.right, lessThanOrEqualTo(side.right - BoardSidePaper.padding + 0.5));
        expect(bookmark.left > message.right || bookmark.top > message.bottom, isTrue);
        expect(
          tester
              .widget<DeskButton>(
                find.descendant(of: keyed('flyer-message-button'), matching: find.byType(DeskButton)),
              )
              .kind,
          DeskButtonKind.filled,
        );
        // The three facts across one line when it has room for them; in a narrower flyer the last goes on the next
        // line, whole, at the paper's margin (item 23 of the 2026-12-15 review: never broken to fit a column).
        final Rect price = tester.getRect(keyed('flyer-price'));
        final Rect hours = tester.getRect(keyed('flyer-hours'));
        final Rect area = tester.getRect(keyed('flyer-area'));
        expect(hours.top, closeTo(price.top, 0.5));
        expect(hours.left, greaterThan(price.right));
        if (area.top != price.top) {
          expect(area.top, greaterThan(price.bottom));
          expect(area.left, closeTo(price.left, 0.5));
        } else {
          expect(area.left, greaterThan(hours.right));
        }
        // Nothing cut on either piece.
        expect(cutIn(keyed('flyer-paper'), 'flyer'), isEmpty);
        expect(cutIn(keyed('flyer-side'), 'side'), isEmpty);
        // The ratings open in place: both pieces keep their top edge, the sheet does not move at all.
        final ({double top, double left, double right, Rect side, Rect row, double scrolled}) before =
            flyerPlaces(tester);
        await tapKey(tester, 'flyer-ratings-fold');
        expect(keyed('flyer-ratings-open'), findsOneWidget);
        expect(flyerPlaces(tester), before);
        expect(tester.getRect(keyed('flyer-ratings-open')).right, lessThanOrEqualTo(paper.right - 24 + 0.5));
        expect(cutIn(keyed('flyer-ratings'), 'ratings'), isEmpty);
        // The sentence about rating points at the Message button by name, not "above": it is beside the flyer here.
        expect(
          tester.widget<Text>(keyed('flyer-rate-chat-first')).data,
          contains('first with the Message button.'),
        );
        await tapKey(tester, 'flyer-ratings-fold');
        expect(keyed('flyer-ratings-open'), findsNothing);
        expect(flyerPlaces(tester), before);
        // The bookmark is a button with its word; pressing it bookmarks, and pressing again takes it off.
        expect(
          tester
              .widget<DeskButton>(find.descendant(of: keyed('flyer-bookmark'), matching: find.byType(DeskButton)))
              .label,
          'Bookmark',
        );
        await tapKey(tester, 'flyer-bookmark');
        expect(containerOf(tester).read(bookmarkedBusinessIdsProvider), contains('b20'));
        expect(find.descendant(of: keyed('flyer-bookmark'), matching: find.text('Bookmarked')), findsOneWidget);
        await tapKey(tester, 'flyer-bookmark');
        expect(containerOf(tester).read(bookmarkedBusinessIdsProvider), isNot(contains('b20')));
        // Message is a dialog, and so is what the tear-off strip opens.
        await tapKey(tester, 'flyer-message-button');
        expect(keyed('message-box'), findsOneWidget);
        expect(find.ancestor(of: keyed('message-box'), matching: find.byType(DashDesktop)), findsOneWidget);
        await tapKey(tester, 'message-cancel');
        expect(keyed('message-box'), findsNothing);
        await tapKey(tester, 'flyer-message');
        expect(keyed('message-box'), findsOneWidget);
        await tapKey(tester, 'message-cancel');
        expect(tester.takeException(), isNull);
        // Close leaves the page, back on the board.
        await tapKey(tester, 'flyer-close');
        expect(find.byType(BusinessFlyer), findsNothing);
        expect(find.byType(ServicesScreen), findsOneWidget);
      });
    }

    for (final Size size in laptops) {
      final String at = '${size.width.round()} x ${size.height.round()}';
      testOnDesktop('at $at nothing moves when a rating is saved', (WidgetTester tester) async {
        await openStudent(tester, size, accountId: demoOwnerId);
        await openAddress(tester, RoutePaths.service('b01'));
        await tapKey(tester, 'flyer-ratings-fold');
        // The rate button is in view without scrolling the flyer (it is the first thing the row opens).
        final ({double top, double left, double right, Rect side, Rect row, double scrolled}) before =
            flyerPlaces(tester);
        await tapKey(tester, 'flyer-rate');
        expect(find.byType(RateServiceSheet), findsOneWidget);
        expect(find.ancestor(of: find.byType(RateServiceSheet), matching: find.byType(DashDesktop)), findsOneWidget);
        await tapKey(tester, 'rate-star-4');
        await tapKey(tester, 'rate-save');
        expect(find.byType(RateServiceSheet), findsNothing);
        expect(keyed('flyer-rate-mine'), findsOneWidget);
        expect(flyerPlaces(tester), before, reason: 'saving a rating moves and scrolls nothing');
        // Still open, and it still folds and opens.
        expect(keyed('flyer-ratings-open'), findsOneWidget);
        await tapKey(tester, 'flyer-ratings-fold');
        expect(keyed('flyer-ratings-open'), findsNothing);
        expect(flyerPlaces(tester), before);
        expect(tester.takeException(), isNull);
        await toastGone(tester);
      });

      testOnDesktop('at $at nothing moves when the owner reports a rating', (WidgetTester tester) async {
        await openStudent(tester, size, accountId: demoOwnerId);
        await openAddress(tester, RoutePaths.service('p01'));
        // The owner's own page: no Message and no bookmark (a buyer's), the way to the edit form on the sheet beside.
        expect(keyed('flyer-message-button'), findsNothing);
        expect(keyed('flyer-bookmark'), findsNothing);
        expect(find.descendant(of: keyed('flyer-side'), matching: keyed('flyer-edit')), findsOneWidget);
        expect(keyed('flyer-status'), findsOneWidget);
        await tapKey(tester, 'flyer-ratings-fold');
        final String id = rowIds(tester, 'flyer-rating-report-').firstWhere((String id) => id.startsWith('rating-'));
        // Bring Report into view first (the page scrolls), then note where everything is.
        await tester.ensureVisible(keyed('flyer-rating-report-$id'));
        await tester.pumpAndSettle();
        final ({double top, double left, double right, Rect side, Rect row, double scrolled}) before =
            flyerPlaces(tester);
        final Rect line = tester.getRect(keyed('flyer-rating-$id'));
        await tapKey(tester, 'flyer-rating-report-$id');
        expect(find.byType(ConfirmSheet), findsOneWidget);
        expect(find.ancestor(of: find.byType(ConfirmSheet), matching: find.byType(DashDesktop)), findsOneWidget);
        await tapKey(tester, 'flyer-rating-report-confirm');
        expect(find.byType(ConfirmSheet), findsNothing);
        expect(keyed('flyer-rating-reported-$id'), findsOneWidget);
        expect(flyerPlaces(tester), before, reason: 'reporting a rating moves and scrolls nothing');
        expect(tester.getRect(keyed('flyer-rating-$id')), line, reason: 'the reported rating keeps its place and size');
        expect(tester.takeException(), isNull);
        await toastGone(tester);
      });
    }

    testOnDesktop('a delisted service, a service that is gone, and an admin\'s look at one', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, const Size(1280, 800), accountId: demoOwnerId);
      // The owner's delisted service: the grey box on the flyer, the bookmark (to take it off) on the sheet, and no
      // Message.
      await openAddress(tester, RoutePaths.service('p04'));
      expectFramed(tester);
      expect(keyed('flyer-status'), findsOneWidget);
      expect(keyed('flyer-message-button'), findsNothing);
      expect(keyed('flyer-message'), findsNothing);
      expect(cutIn(keyed('flyer-paper'), 'flyer'), isEmpty);
      // A service that is not there: one small paper in the middle, not a banner.
      await landOn(tester, RoutePaths.service('nope'));
      expect(keyed('flyer-gone'), findsOneWidget);
      expect(tester.getSize(keyed('flyer-gone')).width, lessThanOrEqualTo(AppDesk.dialogWidth));
      expect(tester.getRect(keyed('flyer-gone')).center.dx, closeTo(room(tester).center.dx, 1));
      expect(tester.takeException(), isNull);
    });
  });

  group('the service form', () {
    for (final double width in widths) {
      testOnDesktop('at $width wide: the fields and a preview of the card side by side, the button as wide as its '
          'words; editing has "Unlist service" on the bar, which asks in a dialog', (WidgetTester tester) async {
        await openStudent(tester, Size(width, 900), accountId: demoOwnerId);
        await openAddress(tester, RoutePaths.newService);
        expectFramed(tester);
        expect(titlePill('New service'), findsOneWidget);
        expect(cutIn(find.byType(StudentDeskPage), 'page'), isEmpty);
        final Rect name = tester.getRect(keyed('service-name'));
        final Rect preview = tester.getRect(keyed('service-preview'));
        final Rect submit = tester.getRect(keyed('service-submit'));
        // The fields no wider than a form reads well at; the preview beside them, not above.
        expect(name.width, lessThanOrEqualTo(AppDesk.readingWidth));
        expect(preview.left, greaterThan(name.right));
        expect(preview.top, lessThan(name.bottom + 200));
        expect(preview.width, inInclusiveRange(CorkDeskMetrics.columnLeast, 300));
        // The foot: the sentence, then the button at the right, as wide as its words, staying put.
        expect(tester.widget(keyed('service-submit')), isA<DeskButton>());
        expect(submit.width, lessThan(200));
        expect(tester.getRect(keyed('service-missing')).right, lessThan(submit.left));
        expect(submit.bottom, inInclusiveRange(900 - 40, 900));
        expect(keyed('service-cancel'), findsOneWidget);
        // The preview fills in as the student types.
        expect(find.descendant(of: keyed('service-preview'), matching: find.text('Your service')), findsOneWidget);
        await type(tester, 'service-name', 'Shoe Shine Stand');
        expect(find.descendant(of: keyed('service-preview'), matching: find.text('Shoe Shine Stand')), findsOneWidget);
        expect(find.descendant(of: keyed('service-preview'), matching: find.text('Your service')), findsNothing);
        // Pressed with fields missing: the red sentences, the form still laid out.
        await tapKey(tester, 'service-submit');
        expect(keyed('service-error-description'), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(cutIn(find.byType(StudentDeskPage), 'page'), isEmpty);
        // Editing: the service's own words in the preview, "Delist service" on the bar, its question a dialog.
        await tapKey(tester, 'service-cancel');
        // A name was typed: leaving asks first (core/widgets/discard_changes.dart).
        await tapKey(tester, 'discard-confirm');
        expect(find.byType(ServiceFormScreen), findsNothing);
        await openAddress(tester, RoutePaths.editService('p01'));
        expectFramed(tester);
        expect(titlePill('Edit service'), findsOneWidget);
        expect(
          find.descendant(of: keyed('service-preview'), matching: find.text('Dorm Room Haircuts')),
          findsOneWidget,
        );
        expect(tester.widget(keyed('service-delete')), isA<DeskButton>());
        expect(tester.getSize(keyed('service-delete')).width, lessThan(180));
        expect(cutIn(find.byType(StudentDeskPage), 'page'), isEmpty);
        await tapKey(tester, 'service-delete');
        expect(find.ancestor(of: find.byType(ConfirmSheet), matching: find.byType(DashDesktop)), findsOneWidget);
        await tapKey(tester, 'service-delete-cancel');
        expect(find.byType(ConfirmSheet), findsNothing);
        expect(find.byType(ServiceFormScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    for (final Size size in <Size>[phoneSize, const Size(1280, 800)]) {
      testWidgets('at ${size.width.round()} wide the button sends once: greyed out and "Sending…" until LCM answers',
          (WidgetTester tester) async {
        final _SlowWrites writes = _SlowWrites();
        await pumpApp(
          tester,
          sessionId: demoOwnerId,
          clock: () => dashNow,
          overrides: <Override>[serviceWritesProvider.overrideWithValue(writes)],
        );
        if (size != phoneSize) await useWindow(tester, size);
        await openAddress(tester, RoutePaths.newService);
        await type(tester, 'service-name', 'Shoe Shine Stand');
        await tapVisible(tester, 'service-category-barbers');
        await type(tester, 'service-description', 'Shoes shined while you wait in the lobby.');
        await type(tester, 'service-price', r'$5 a pair');
        await type(tester, 'service-hours', 'Fridays 9 to 12');
        await type(tester, 'service-area', 'Dorm lobby');
        bool on() => size == phoneSize
            ? tester.widget<MainButton>(keyed('service-submit')).onPressed != null
            : tester.widget<DeskButton>(keyed('service-submit')).onTap != null;
        String label() => size == phoneSize
            ? tester.widget<MainButton>(keyed('service-submit')).label
            : tester.widget<DeskButton>(keyed('service-submit')).label;
        expect(on(), isTrue);
        expect(label(), 'Send for review');
        // The first press sends; the answer has not come.
        await tester.tap(keyed('service-submit'));
        await tester.pump();
        expect(writes.created, 1);
        expect(on(), isFalse, reason: 'greyed out while it is sending');
        expect(label(), 'Sending…');
        // A second and a third press send nothing more.
        await tester.tap(keyed('service-submit'), warnIfMissed: false);
        await tester.pump();
        await tester.tap(keyed('service-submit'), warnIfMissed: false);
        await tester.pump();
        expect(writes.created, 1);
        // LCM answers that it did not get through: the button works again, as "Try again".
        writes.answer.complete(const Failed(FailureReason.noConnection));
        await tester.pumpAndSettle();
        expect(on(), isTrue);
        expect(label(), 'Try again');
        expect(keyed('service-failure'), findsOneWidget);
        expect(find.byType(ServiceFormScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, variant: TargetPlatformVariant.only(size == phoneSize ? TargetPlatform.iOS : TargetPlatform.macOS));
    }
  });

  group('Bookmarks, the Services tab', () {
    for (final double width in widths) {
      testOnDesktop('at $width wide: the posters in a grid, each line level; taking one off offers Undo', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, Size(width, 900));
        final BookmarkedBusinessIds ids = containerOf(tester).read(bookmarkedBusinessIdsProvider.notifier);
        for (final String id in <String>['b01', 'b05', 'b09', 'b13', 'b17']) {
          ids.toggle(id);
        }
        await tapKey(tester, 'tab-bookmarks');
        final Rect switchOnItems = tester.getRect(keyed('bookmarks-switch'));
        await tapKey(tester, 'bookmarks-tab-services');
        expectFramed(tester);
        // The switch is where the Items tab has it.
        expect(tester.getRect(keyed('bookmarks-switch')), switchOnItems);
        expect(find.text(bookmarkedServicesSummary(5)), findsOneWidget);
        final List<Rect> posters = <Rect>[
          for (final String id in <String>['b01', 'b05', 'b09', 'b13', 'b17'])
            tester.getRect(keyed('bookmarked-service-$id')),
        ];
        // Three or four across, never one poster as wide as the room; a line's posters level and of one size.
        final int columns = <int>{for (final Rect r in posters) r.left.round()}.length;
        expect(columns, inInclusiveRange(3, 4));
        expect(posters[1].top, posters[0].top);
        expect(posters[1].left, greaterThan(posters[0].right));
        for (final Rect r in posters) {
          expect(r.width, closeTo(posters[0].width, 0.01));
          expect(r.height, closeTo(posters[0].height, 0.01));
          expect(r.width, inInclusiveRange(260, 400));
        }
        expect(posters.last.top, greaterThan(posters[0].bottom));
        final Rect here = room(tester);
        expect(posters[0].left, closeTo(here.left + gutterAt(width), 0.5));
        expect(posters[columns - 1].right, closeTo(here.right - gutterAt(width), 0.5));
        // Each poster shows all its words.
        expect(cutIn(find.byType(BookmarkedServiceCard), 'poster'), isEmpty);
        // The bookmark on a poster takes it off; the toast offers it back.
        await tapKey(tester, 'bookmarked-service-disc-b05');
        expect(keyed('bookmarked-service-b05'), findsNothing);
        expect(find.text('Removed from Bookmarks'), findsOneWidget);
        await tapKey(tester, 'toast-action');
        expect(keyed('bookmarked-service-b05'), findsOneWidget);
        // A poster opens the service's page.
        await tester.tap(keyed('bookmarked-service-b01'));
        await tester.pumpAndSettle();
        expect(find.byType(BusinessFlyer), findsOneWidget);
        expect(tester.takeException(), isNull);
        await toastGone(tester);
      });
    }

    testOnDesktop('an unlisted service keeps its name, the notice where the rest was, and the bookmark', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, const Size(1280, 800), accountId: demoOwnerId);
      final BookmarkedBusinessIds ids = containerOf(tester).read(bookmarkedBusinessIdsProvider.notifier);
      for (final String id in <String>['b01', 'p04', 'b09']) {
        if (!ids.isBookmarked(id)) ids.toggle(id);
      }
      await tapKey(tester, 'tab-bookmarks');
      await tapKey(tester, 'bookmarks-tab-services');
      final Rect poster = tester.getRect(keyed('bookmarked-service-p04'));
      // Item 6 of the 2026-12-15 review: a veil over the whole poster covered the name. The notice now sits under
      // the name and fills the poster's width inside its margins.
      final Rect notice = tester.getRect(keyed('service-unavailable-veil'));
      expect(notice.top, greaterThanOrEqualTo(tester.getRect(keyed('bookmarked-service-name-p04')).bottom));
      expect(notice.left, closeTo(poster.left + BookmarkedServiceCard.padding, 0.5));
      expect(notice.right, closeTo(poster.right - BookmarkedServiceCard.padding, 0.5));
      expect(find.text('Service No Longer Available'), findsOneWidget);
      expect(cutIn(keyed('bookmarked-service-p04'), 'poster'), isEmpty);
      expect(poster.contains(tester.getCenter(keyed('bookmarked-service-disc-p04'))), isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  group('My services, on Account', () {
    for (final double width in widths) {
      testOnDesktop('at $width wide: a table of the student\'s services, with its row actions', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, Size(width, 900), accountId: demoOwnerId);
        await openAddress(tester, RoutePaths.account);
        expectFramed(tester);
        await showOnAccount(tester, 'account-services');
        final Finder section = keyed('account-services');
        // A table: a line of headings, and one row a service (the delisted one is not listed, as on the phone). The
        // rating has a column of its own where the section is wide enough, and is the row's second line where not.
        final Finder head = find.descendant(of: section, matching: find.byType(DeskGroupTableHead));
        expect(head, findsOneWidget);
        final bool rated = tester.getSize(section).width >= 700;
        for (final String heading in <String>['SERVICE', 'STATE']) {
          expect(find.descendant(of: head, matching: find.text(heading)), findsOneWidget, reason: heading);
        }
        expect(find.descendant(of: head, matching: find.text('RATING')), rated ? findsOneWidget : findsNothing);
        expect(find.descendant(of: section, matching: find.byType(DeskGroupTableRow)), findsNWidgets(3));
        expect(rowIds(tester, 'account-service-', without: <String>['status', 'edit', 'delete', 'open', 'rating']),
            <String>['p03', 'p02', 'p01']);
        expect(cutIn(section, 'services'), isEmpty);
        // Each row: its state as a word, what the state means, its own rating, Edit and Delete at its end.
        expect(find.descendant(of: keyed('account-service-status-p01'), matching: find.text('Available')),
            findsOneWidget);
        expect(find.descendant(of: keyed('account-service-p02'), matching: find.textContaining('Not approved:')),
            findsOneWidget);
        for (final (String id, Finder words) in <(String, Finder)>[
          ('p01', find.textContaining('from')),
          ('p03', find.text('No ratings yet')),
        ]) {
          final Finder rating =
              find.descendant(of: keyed('account-service-$id'), matching: keyed('account-service-rating-$id'));
          expect(rating, findsOneWidget, reason: id);
          expect(find.descendant(of: rating, matching: words), findsOneWidget, reason: id);
        }
        final Rect state = tester.getRect(keyed('account-service-status-p01'));
        final Rect rating = tester.getRect(keyed('account-service-rating-p01'));
        if (rated) {
          expect(rating.left, greaterThan(state.right));
          expect(rating.center.dy, closeTo(state.center.dy, 12));
        } else {
          expect(rating.top, greaterThanOrEqualTo(state.bottom - 0.5));
        }
        final Rect row = tester.getRect(keyed('account-service-p01'));
        final Rect edit = tester.getRect(keyed('account-service-edit-p01'));
        final Rect delete = tester.getRect(keyed('account-service-delete-p01'));
        expect(tester.widget(keyed('account-service-edit-p01')), isA<DeskButton>());
        expect(tester.widget<DeskButton>(keyed('account-service-delete-p01')).colour, AppColors.danger);
        expect(edit.right, lessThan(delete.left));
        expect(edit.left, greaterThan(state.right));
        expect(row.contains(edit.center) && row.contains(delete.center), isTrue);
        expect(delete.right, closeTo(row.right - AppDesk.tableSide, 0.5));
        expect(cutIn(keyed('account-service-edit-p01'), 'edit'), isEmpty);
        expect(cutIn(keyed('account-service-delete-p01'), 'delete'), isEmpty);
        // The section's heading line: its name, and Create Service at the line's end, as wide as its words.
        expect(find.descendant(of: section, matching: find.text('MY SERVICES')), findsOneWidget);
        expect(tester.widget(keyed('account-create-service')), isA<DeskButton>());
        final Rect create = tester.getRect(keyed('account-create-service'));
        expect(create.width, lessThan(200));
        expect(create.right, closeTo(row.right, 0.5));
        expect(create.bottom, lessThanOrEqualTo(tester.getRect(head).top));
        // The box's first row is the way to the business dashboard, with what is on it.
        // The count is of the rows listed under it; the unlisted one (only on the dashboard) is counted apart.
        expect(
          tester.widget<Text>(keyed('account-business-dashboard-summary')).data,
          contains('3 services, and 1 unlisted.'),
        );
        expect(tester.getRect(keyed('account-business-dashboard')).bottom, lessThanOrEqualTo(tester.getRect(head).top));
        // Delete asks in a dialog; "Keep it" keeps it.
        await tapKey(tester, 'account-service-delete-p01');
        expect(find.ancestor(of: find.byType(ConfirmSheet), matching: find.byType(DashDesktop)), findsOneWidget);
        await tapKey(tester, 'service-delete-cancel');
        expect(keyed('account-service-p01'), findsOneWidget);
        // Edit opens the form; the service's name opens its page; the other two open theirs.
        await tapKey(tester, 'account-service-edit-p01');
        expect(find.byType(ServiceFormScreen), findsOneWidget);
        await tapKey(tester, 'service-cancel');
        await tester.tap(
          find.descendant(of: keyed('account-service-open-p01'), matching: find.text('Dorm Room Haircuts')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(BusinessFlyer), findsOneWidget);
        await tapKey(tester, 'flyer-close');
        await tapKey(tester, 'account-create-service');
        expect(titlePill('New service'), findsOneWidget);
        await tapKey(tester, 'service-cancel');
        await tapKey(tester, 'account-business-dashboard');
        expect(find.byType(BusinessDashboardScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testOnDesktop('a student with no service: Create Service, and the one quiet sentence in the box', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, const Size(1280, 800));
      await openAddress(tester, RoutePaths.account);
      await showOnAccount(tester, 'account-services');
      expect(keyed('account-no-services'), findsOneWidget);
      expect(find.descendant(of: keyed('account-services'), matching: find.byType(DeskGroupTableHead)), findsNothing);
      expect(keyed('account-business-dashboard'), findsNothing);
      expect(tester.widget(keyed('account-create-service')), isA<DeskButton>());
      // The Business Owner chip shows only for a student who runs an approved service.
      expect(keyed('account-business-owner'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testOnDesktop('the Business Owner chip shows whole beside the student\'s name, at every width', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, const Size(1024, 900), accountId: demoOwnerId);
      await openAddress(tester, RoutePaths.account);
      for (final double width in widths) {
        await useWindow(tester, Size(width, 900));
        expect(keyed('account-business-owner'), findsOneWidget, reason: '$width');
        expect(cutIn(keyed('account-business-owner'), 'chip'), isEmpty, reason: '$width');
        expect(tester.takeException(), isNull, reason: '$width');
      }
    });
  });

  group('the Bounty Board', () {
    for (final double width in widths) {
      testOnDesktop('at $width wide: the chips on a bar, the masthead beside the card that posts a request, notes in '
          'columns', (WidgetTester tester) async {
        await openStudent(tester, Size(width, 900));
        await tapKey(tester, 'tab-bounties');
        expectFramed(tester);
        expect(find.byType(BountyBoardScreen), findsOneWidget);
        expect(cutIn(find.byType(DeskPageBar), 'bar'), isEmpty);
        // All, Items, Services and Meals (2026-12-20).
        expect(find.byType(BoardDeskChip), findsNWidgets(4));
        expect(chipLines(tester), <int>[4]);
        expect(cutIn(find.byType(BoardDeskChips), 'chips'), isEmpty);
        final Rect here = room(tester);
        final Rect board = tester.getRect(keyed('bounty-board'));
        expect(board.left, closeTo(here.left + gutterAt(width), 0.5));
        expect(board.right, closeTo(here.right - gutterAt(width), 0.5));
        // The masthead and the card that posts a request share the top row, half of it each.
        final Rect masthead = tester.getRect(find.byType(BountyMasthead));
        final Rect post = tester.getRect(keyed('bounty-post-card'));
        expect(post.top, closeTo(masthead.top, 0.5));
        expect(post.left, greaterThan(masthead.right));
        expect(post.width, closeTo(masthead.width, 0.5));
        expect(post.height, closeTo(masthead.height, 0.5));
        expect(cutIn(find.byType(BountyMasthead), 'masthead'), isEmpty);
        expect(cutIn(keyed('bounty-post-card'), 'post card'), isEmpty);
        // Its button: as wide as its words, at the start of the card's line, drawn for a mouse.
        expect(tester.widget(keyed('bounty-post')), isA<DeskButton>());
        final Rect button = tester.getRect(keyed('bounty-post'));
        expect(button.width, lessThan(300));
        expect(post.contains(button.center), isTrue);
        // Notes in as many columns as the rule gives this board, none a poster.
        final double content = board.width - 2 * (CorkMetrics.frame + CorkMetrics.corkPadding);
        final int columns = CorkDeskMetrics.columns(content);
        expect(columnsOf(tester, find.byType(BountyNoteCard)), columns);
        expect(columns, greaterThanOrEqualTo(3));
        for (final Element e in find.byType(BountyNoteCard).evaluate()) {
          expect(tester.getSize(find.byWidget(e.widget)).width, lessThan(320));
        }
        // A chip filters; the card posts; a note opens its page.
        await tapKey(tester, 'bounty-chip-items');
        expect(tester.widget<BoardDeskChip>(keyed('bounty-chip-items')).selected, isTrue);
        expect(keyed('bounty-note-lf-1'), findsNothing);
        expect(keyed('bounty-note-lf-2'), findsOneWidget);
        await tapKey(tester, 'bounty-chip-all');
        await tapKey(tester, 'bounty-post');
        expect(find.byType(PostBountyScreen), findsOneWidget);
        await tapKey(tester, 'bounty-cancel');
        await tapKey(tester, 'bounty-note-lf-1');
        expect(find.byType(BountyDetail), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    test('the board\'s laptop layout: columns from the width, the masthead and the post card half the top row '
        'each', () {
      final DateTime now = DateTime(2026, 12, 2, 12);
      final List<Bounty> bounties = <Bounty>[
        for (int i = 0; i < 6; i++)
          Bounty(
            id: 'x$i',
            ownerId: 'o$i',
            ownerName: 'Owner $i',
            tenantId: 'lander',
            kind: BountyKind.item,
            title: 'Request $i',
            details: 'Details.',
            budget: 10,
            postedAt: now,
          ),
      ];
      final BountyBoardLayout phone = BountyBoardLayout.compute(bounties: bounties, width: 420);
      expect(phone.columns, 2);
      expect(phone.postCard.top, greaterThan(phone.masthead.bottom));
      final BountyBoardLayout desk = BountyBoardLayout.compute(bounties: bounties, width: 1000, desk: true);
      expect(desk.columns, 4);
      expect(desk.postCard.top, desk.masthead.top);
      expect(desk.postCard.size, desk.masthead.size);
      expect(desk.masthead.right, closeTo(desk.notes[1].rect.right, 0.01));
      expect(desk.postCard.left, closeTo(desk.notes[2].rect.left, 0.01));
      // Six notes: four on the first row, two on the second; a string between each two neighbours of a row.
      expect(desk.notes[4].rect.left, desk.notes[0].rect.left);
      expect(desk.notes[4].rect.top, greaterThan(desk.notes[0].rect.bottom));
      expect(desk.threads.length, 3 + 1);
      expect(desk.pins.map((BoardPin p) => p.piece).toSet().length, desk.pins.length);
      final BountyBoardLayout bare = BountyBoardLayout.compute(bounties: const <Bounty>[], width: 1000, desk: true);
      expect(bare.emptyCard!.width, closeTo(desk.masthead.width, 0.01));
    });
  });

  group('a request\'s page', () {
    for (final double width in widths) {
      testOnDesktop('at $width wide: the note and the sheet beside it; Claim Bounty opens a dialog; the owner sees '
          'the claims and Settle Bounty', (WidgetTester tester) async {
        await openStudent(tester, Size(width, 900));
        await tapKey(tester, 'tab-bounties');
        await openAddress(tester, RoutePaths.bounty('lf-1'));
        expectFramed(tester);
        final Rect here = room(tester);
        final Rect note = tester.getRect(keyed('bounty-detail'));
        final Rect side = tester.getRect(keyed('bounty-side'));
        // The request on one side; who asked and the action on the other. Tops level, in the middle of the room.
        expect(side.left, closeTo(note.right + BoardPairWidths.gap, 0.5));
        expect(side.top, closeTo(note.top, 0.5));
        expect(note.left - here.left, closeTo(here.right - side.right, 1));
        expect(note.width, inInclusiveRange(480, 600));
        expect(side.width, inInclusiveRange(BoardPairWidths.sideLeast, BoardPairWidths.sideMost));
        for (final String key in <String>['bounty-detail-title', 'bounty-detail-status', 'bounty-detail-details',
          'bounty-detail-budget', 'bounty-detail-posted']) {
          expect(find.descendant(of: keyed('bounty-detail'), matching: keyed(key)), findsOneWidget, reason: key);
        }
        expect(find.descendant(of: keyed('bounty-side'), matching: find.text('ASKED BY')), findsOneWidget);
        expect(find.descendant(of: keyed('bounty-detail'), matching: find.text('ASKED BY')), findsNothing);
        expect(find.descendant(of: keyed('bounty-side'), matching: keyed('bounty-claim')), findsOneWidget);
        expect(find.descendant(of: keyed('bounty-detail'), matching: find.byType(MainButton)), findsNothing);
        // The two facts side by side on the note.
        expect(tester.getRect(keyed('bounty-detail-posted')).top,
            closeTo(tester.getRect(keyed('bounty-detail-budget')).top, 0.5));
        expect(cutIn(keyed('bounty-detail'), 'note'), isEmpty);
        expect(cutIn(keyed('bounty-side'), 'side'), isEmpty);
        // The action is a button as wide as its words, at the start of the sheet's line; it opens the claim as a
        // dialog.
        final Rect claim = tester.getRect(keyed('bounty-claim'));
        expect(claim.left, closeTo(side.left + BoardSidePaper.padding, 0.5));
        expect(claim.width, lessThan(180));
        await tapKey(tester, 'bounty-claim');
        expect(keyed('message-box'), findsOneWidget);
        expect(find.ancestor(of: keyed('message-box'), matching: find.byType(DashDesktop)), findsOneWidget);
        expect(find.text('Claim Bounty'), findsWidgets);
        await tapKey(tester, 'message-cancel');
        await tapKey(tester, 'bounty-close');
        expect(find.byType(BountyDetail), findsNothing);
        // The student's own request, claimed: the claims and Settle Bounty on the sheet beside.
        final String mine = postClaimedRequest(tester);
        await openAddress(tester, RoutePaths.bounty(mine));
        expectFramed(tester);
        expect(find.descendant(of: keyed('bounty-side'), matching: keyed('bounty-detail-claimants')), findsOneWidget);
        expect(find.descendant(of: keyed('bounty-side'), matching: keyed('bounty-settle')), findsOneWidget);
        expect(cutIn(keyed('bounty-side'), 'side'), isEmpty);
        await tapKey(tester, 'bounty-settle');
        expect(find.byType(SettleBountyScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testOnDesktop('a request with no claims yet, and one that is off the board', (WidgetTester tester) async {
      await openStudent(tester, const Size(1280, 800));
      final ProviderContainer c = containerOf(tester);
      c.read(simulatedStudentsProvider.notifier).set(on: false);
      final String id = (c.read(bountyWritesProvider).post(
            const BountyDraft(title: 'A desk lamp', kind: BountyKind.item, categoryId: 'other', details: 'Any lamp.', budget: '0'),
          ) as Succeeded)
          .id!;
      await openAddress(tester, RoutePaths.bounty(id));
      // "No claims yet" is a tinted box on the white sheet (white on white would not show).
      final Finder box = find.descendant(of: keyed('bounty-side'), matching: keyed('bounty-detail-no-claims'));
      expect(box, findsOneWidget);
      final Container drawn =
          tester.widget<Container>(find.descendant(of: box, matching: find.byType(Container)).first);
      expect((drawn.decoration! as ShapeDecoration).color, AppColors.canvas);
      await landOn(tester, RoutePaths.bounty('nope'));
      expect(keyed('bounty-gone'), findsOneWidget);
      expect(tester.getSize(keyed('bounty-gone')).width, lessThanOrEqualTo(AppDesk.dialogWidth));
      expect(tester.takeException(), isNull);
    });
  });

  group('posting a request', () {
    for (final double width in widths) {
      testOnDesktop('at $width wide: the fields beside a preview of the note; "Is it already on LCM?" is a dialog '
          'with at most five rows and its two buttons', (WidgetTester tester) async {
        await openStudent(tester, Size(width, 900));
        containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
        await tapKey(tester, 'tab-bounties');
        await tapKey(tester, 'bounty-post');
        expectFramed(tester);
        expect(titlePill('Looking for'), findsOneWidget);
        expect(cutIn(find.byType(StudentDeskPage), 'page'), isEmpty);
        final Rect title = tester.getRect(keyed('bounty-title'));
        final Rect preview = tester.getRect(keyed('bounty-preview'));
        final Rect submit = tester.getRect(keyed('bounty-submit'));
        expect(title.width, lessThanOrEqualTo(AppDesk.readingWidth));
        expect(preview.left, greaterThan(title.right));
        expect(preview.width, inInclusiveRange(CorkDeskMetrics.columnLeast, 300));
        expect(tester.widget(keyed('bounty-submit')), isA<DeskButton>());
        expect(submit.width, lessThan(160));
        expect(submit.bottom, inInclusiveRange(900 - 40, 900));
        // The preview fills in as the student types, in the board's own words. (The request was "Calculus textbook"
        // until 2026-12-17; under the strict rule no title holds both words, so nothing was suggested and no dialog
        // opened. This one's only meaningful word, "calculus", is in a listing's title and in a service's name.)
        await type(tester, 'bounty-title', 'Help with calculus');
        await tapVisible(tester, 'bounty-kind-item');
        await pickBountyCategory(tester, 'textbooks');
        await type(tester, 'bounty-details', 'For MAT 201 this semester, any edition is fine.');
        await type(tester, 'bounty-budget', '40');
        for (final String words in <String>[
          'Help with calculus',
          'ITEM',
          r'Up to $40',
          'Your request · No claims yet',
        ]) {
          expect(find.descendant(of: keyed('bounty-preview'), matching: find.text(words)), findsOneWidget,
              reason: words);
        }
        expect(cutIn(find.byType(StudentDeskPage), 'page'), isEmpty);
        // Confirm: the things already on LCM, in a dialog in the middle of the window.
        await tapKey(tester, 'bounty-submit');
        expect(find.byType(SuggestionsSheet), findsOneWidget);
        expect(find.ancestor(of: find.byType(SuggestionsSheet), matching: find.byType(DashDesktop)), findsOneWidget);
        final Rect dialog = tester.getRect(find.byType(SuggestionsSheet));
        expect(dialog.center.dx, closeTo(width / 2, 1));
        expect(dialog.width, lessThanOrEqualTo(AppDesk.dialogWidth + 2 * AppDesk.dialogPadding));
        expect(find.text('Is it already on LCM?'), findsOneWidget);
        final int rows = find
            .byWidgetPredicate((Widget w) => w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('suggestion-'))
            .evaluate()
            .length;
        expect(rows, inInclusiveRange(1, 5));
        expect(cutIn(find.byType(SuggestionsSheet), 'dialog'), isEmpty);
        // Its two buttons side by side at its foot, each as wide as its words, Post anyway the solid one at the right.
        expect(tester.widget<DeskButton>(keyed('bounty-post-anyway')).kind, DeskButtonKind.filled);
        expect(tester.widget<DeskButton>(keyed('bounty-keep-editing')).kind, DeskButtonKind.plain);
        final Rect keep = tester.getRect(keyed('bounty-keep-editing'));
        final Rect anyway = tester.getRect(keyed('bounty-post-anyway'));
        expect(keep.center.dy, closeTo(anyway.center.dy, 0.5));
        expect(keep.right, lessThan(anyway.left));
        expect(anyway.width, lessThan(200));
        // Keep editing goes back to the form with everything typed; Post anyway posts it.
        await tapKey(tester, 'bounty-keep-editing');
        expect(find.byType(SuggestionsSheet), findsNothing);
        expect(find.byType(PostBountyScreen), findsOneWidget);
        expect(find.text('Help with calculus'), findsWidgets);
        await tapKey(tester, 'bounty-submit');
        await tapKey(tester, 'bounty-post-anyway');
        expect(find.byType(PostBountyScreen), findsNothing);
        expect(find.text(bountyPostedWords), findsOneWidget);
        expect(containerOf(tester).read(myBountiesProvider).single.title, 'Help with calculus');
        expect(tester.takeException(), isNull);
        await toastGone(tester);
      });
    }
  });

  group('settling a request', () {
    for (final double width in widths) {
      testOnDesktop('at $width wide: who helped and how they did side by side, the button as wide as its words', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, Size(width, 900));
        final String id = postClaimedRequest(tester);
        final String helper = containerOf(tester).read(bountyByIdProvider(id))!.claims.single.claimantId;
        await openAddress(tester, RoutePaths.account);
        await openAddress(tester, RoutePaths.settleBounty(id));
        expectFramed(tester);
        expect(titlePill('Settle Bounty'), findsOneWidget);
        expect(cutIn(find.byType(StudentDeskPage), 'page'), isEmpty);
        // The two questions side by side: who helped on the left, the stars on the right, tops level.
        final Rect who = tester.getRect(find.text('WHO HELPED YOU?'));
        final Rect how = tester.getRect(find.text('RATE THEM'));
        expect(how.top, closeTo(who.top, 0.5));
        expect(how.left, greaterThan(tester.getRect(keyed('settle-claimant-$helper')).right));
        expect(tester.getRect(keyed('settle-form')).width, lessThanOrEqualTo(1040));
        expect(tester.getSize(keyed('settle-text')).width, lessThanOrEqualTo(AppDesk.readingWidth));
        // The foot: the sentence and the button, as wide as its words.
        expect(tester.widget(keyed('settle-submit')), isA<DeskButton>());
        final Rect submit = tester.getRect(keyed('settle-submit'));
        expect(submit.width, lessThan(180));
        expect(submit.bottom, inInclusiveRange(900 - 40, 900));
        expect(keyed('settle-cancel'), findsOneWidget);
        // Pressed with nothing chosen: each question says what it needs.
        await tapKey(tester, 'settle-submit');
        expect(keyed('settle-error-claimant'), findsOneWidget);
        expect(keyed('settle-error-stars'), findsOneWidget);
        expect(cutIn(find.byType(StudentDeskPage), 'page'), isEmpty);
        // Chosen and rated: it settles, and the page is left.
        await tapKey(tester, 'settle-claimant-$helper');
        await tapKey(tester, 'settle-star-5');
        expect(cutIn(find.byType(StudentDeskPage), 'page'), isEmpty);
        await tapKey(tester, 'settle-submit');
        expect(find.byType(SettleBountyScreen), findsNothing);
        expect(containerOf(tester).read(bountyByIdProvider(id))!.status, BountyStatus.settled);
        expect(tester.takeException(), isNull);
        await toastGone(tester);
      });
    }
  });

  group('My Looking For posts, on Account', () {
    for (final double width in widths) {
      testOnDesktop('at $width wide: a table of the student\'s requests, with the row actions that apply', (
        WidgetTester tester,
      ) async {
        await openStudent(tester, Size(width, 900));
        final ProviderContainer c = containerOf(tester);
        final String claimed = postClaimedRequest(tester);
        final String quiet = (c.read(bountyWritesProvider).post(
              const BountyDraft(title: 'A desk lamp', kind: BountyKind.item, categoryId: 'other', details: 'Any lamp.', budget: '0'),
            ) as Succeeded)
            .id!;
        await openAddress(tester, RoutePaths.account);
        expectFramed(tester);
        await showOnAccount(tester, 'account-requests');
        final Finder section = keyed('account-requests');
        final Finder head = find.descendant(of: section, matching: find.byType(DeskGroupTableHead));
        expect(head, findsOneWidget);
        for (final String heading in <String>['REQUEST', 'STATE']) {
          expect(find.descendant(of: head, matching: find.text(heading)), findsOneWidget, reason: heading);
        }
        expect(find.descendant(of: section, matching: find.byType(DeskGroupTableRow)), findsNWidgets(2));
        expect(cutIn(section, 'requests'), isEmpty);
        // A claimed request: Settle Bounty, Edit and (kept apart, in red) Take down on one line; all whole, at the
        // row's end, inside the row. (Changed by the review of 2026-12-15, item 2: Settle Bounty was on a line of its
        // own above the other two, so a claim arriving pushed them down under the pointer.)
        final Rect row = tester.getRect(keyed('account-request-$claimed'));
        final Rect state = tester.getRect(keyed('account-request-status-$claimed'));
        final Rect settle = tester.getRect(keyed('account-request-settle-$claimed'));
        final Rect edit = tester.getRect(keyed('account-request-edit-$claimed'));
        final Rect down = tester.getRect(keyed('account-request-take-down-$claimed'));
        expect(settle.right, lessThan(edit.left));
        expect(settle.center.dy, closeTo(edit.center.dy, 0.5));
        expect(edit.right, lessThan(down.left));
        // Renew stands between Edit and Take down: a request ends after 30 days (export F).
        final Rect renew = tester.getRect(keyed('account-request-renew-$claimed'));
        expect(edit.right, lessThan(renew.left));
        expect(renew.right, lessThan(down.left));
        expect(renew.center.dy, closeTo(edit.center.dy, 0.5));
        if (tester.getSize(section).width >= 760) {
          expect(settle.left, greaterThan(state.right));
          expect(edit.left, greaterThan(state.right));
          expect(down.right, closeTo(row.right - AppDesk.tableSide, 0.5));
        } else {
          // A section too narrow for a column of buttons: they are a line of their own under the request's words.
          expect(settle.top, greaterThan(tester.getRect(keyed('account-request-open-$claimed')).bottom));
          expect(settle.left, closeTo(tester.getRect(keyed('account-request-open-$claimed')).left, 60));
        }
        expect(row.contains(settle.topLeft) && row.contains(down.bottomRight), isTrue);
        for (final String key in <String>['settle', 'edit', 'renew', 'take-down']) {
          expect(tester.widget(keyed('account-request-$key-$claimed')), isA<DeskButton>(), reason: key);
          expect(cutIn(keyed('account-request-$key-$claimed'), key), isEmpty);
        }
        expect(tester.widget<DeskButton>(keyed('account-request-take-down-$claimed')).colour, AppColors.danger);
        expect(find.descendant(of: keyed('account-request-$claimed'), matching: find.textContaining('Claimed by')),
            findsOneWidget);
        // A request nobody claimed has Settle Bounty in the same place, greyed.
        expect(tester.widget<DeskButton>(keyed('account-request-settle-$quiet')).onTap, isNull);
        expect(keyed('account-request-edit-$quiet'), findsOneWidget);
        // The section's heading line: its name, and the way to post one at the line's end, as wide as its words.
        expect(find.descendant(of: section, matching: find.text('MY LOOKING FOR POSTS')), findsOneWidget);
        expect(tester.widget(keyed('account-post-request')), isA<DeskButton>());
        final Rect post = tester.getRect(keyed('account-post-request'));
        expect(post.width, lessThan(280));
        expect(post.right, closeTo(row.right, 0.5));
        // Take down asks in a dialog; confirmed, the row stays with its new state, and Renew alone.
        await tapKey(tester, 'account-request-take-down-$quiet');
        expect(find.ancestor(of: find.byType(ConfirmSheet), matching: find.byType(DashDesktop)), findsOneWidget);
        await tapKey(tester, 'bounty-take-down-confirm');
        expect(c.read(bountyByIdProvider(quiet))!.status, BountyStatus.takenDown);
        expect(keyed('account-request-edit-$quiet'), findsNothing);
        expect(keyed('account-request-renew-$quiet'), findsOneWidget);
        expect(find.descendant(of: keyed('account-request-status-$quiet'), matching: find.text('Closed')),
            findsOneWidget);
        await toastGone(tester);
        // The actions go where the phone's go.
        await tapKey(tester, 'account-request-edit-$claimed');
        expect(titlePill('Edit request'), findsOneWidget);
        await tapKey(tester, 'bounty-cancel');
        await tester.tap(
          find.descendant(of: keyed('account-request-open-$claimed'), matching: find.text('Someone to hem a suit')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(BountyDetail), findsOneWidget);
        await tapKey(tester, 'bounty-close');
        await tapKey(tester, 'account-request-settle-$claimed');
        expect(find.byType(SettleBountyScreen), findsOneWidget);
        await tapKey(tester, 'settle-cancel');
        await tapKey(tester, 'account-post-request');
        expect(titlePill('Looking for'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testOnDesktop('a student with no request: the way to post one, and the one quiet sentence in the box', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, const Size(1280, 800));
      await openAddress(tester, RoutePaths.account);
      await showOnAccount(tester, 'account-requests');
      expect(keyed('account-no-requests'), findsOneWidget);
      expect(find.descendant(of: keyed('account-requests'), matching: find.byType(DeskGroupTableHead)), findsNothing);
      expect(tester.widget(keyed('account-post-request')), isA<DeskButton>());
      expect(tester.takeException(), isNull);
    });
  });

  group('the small items', () {
    testWidgets('the hub\'s note when its services did not load: what happened, and Try again', (
      WidgetTester tester,
    ) async {
      // The note itself, as the Service Hub draws it in the server build (the practice build fetches nothing, so the
      // hub never shows it there): on a phone and in the laptop's frame.
      for (final bool desk in <bool>[false, true]) {
        int retried = 0;
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: SizedBox(
                width: desk ? 900 : 420,
                child: ServicesNotLoadedNote(
                  failure: const Failed(FailureReason.serviceDown),
                  desk: desk,
                  onRetry: () => retried += 1,
                ),
              ),
            ),
          ),
        );
        expect(find.text(ServicesNotLoadedNote.title), findsOneWidget);
        expect(find.text('LCM did not answer. Try again in a moment.'), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);
        expect(tester.widget(keyed('services-retry')), desk ? isA<DeskButton>() : isA<GestureDetector>());
        await tester.tap(keyed('services-retry'));
        await tester.pump();
        expect(retried, 1);
        expect(tester.takeException(), isNull);
      }
    });

    testOnDesktop('the practice hub shows no such note, and a service that is not there says so at once', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, const Size(1280, 800));
      await tapKey(tester, 'tab-services');
      expect(keyed('services-not-loaded'), findsNothing);
      await openAddress(tester, RoutePaths.service('nope'));
      expect(keyed('flyer-gone'), findsOneWidget);
      expect(keyed('flyer-loading'), findsNothing);
    });

    for (final Size size in <Size>[phoneSize, const Size(1280, 800)]) {
      testWidgets('at ${size.width.round()} wide the edit form waits for its service: "Loading your service…", then '
          'the form filled in, never "delisted" about one that has not arrived', (WidgetTester tester) async {
        // The service to edit answers only when the test says so, as a server's fetch would.
        final Completer<void> arrives = Completer<void>();
        await pumpApp(
          tester,
          sessionId: demoOwnerId,
          clock: () => dashNow,
          overrides: <Override>[
            serviceToEditProvider.overrideWith((Ref ref, String id) async {
              await arrives.future;
              return ref.read(businessByIdProvider(id));
            }),
          ],
        );
        if (size != phoneSize) await useWindow(tester, size);
        await openAddress(tester, RoutePaths.editService('p03'));
        expect(find.byType(ServiceFormScreen), findsOneWidget);
        expect(keyed('service-loading'), findsOneWidget);
        expect(titlePill('Edit service'), findsOneWidget);
        expect(keyed('service-not-yours'), findsNothing);
        expect(keyed('service-name'), findsNothing);
        expect(keyed('service-submit'), findsNothing);
        expect(tester.takeException(), isNull);
        // One calm line under the page's bar, at the page's own margin.
        final Rect line = tester.getRect(keyed('service-loading'));
        expect(line.top, greaterThan(tester.getRect(find.byKey(const Key('title-pill'))).bottom));
        arrives.complete();
        await tester.pumpAndSettle();
        expect(keyed('service-loading'), findsNothing);
        expect(keyed('service-not-yours'), findsNothing);
        expect(
          find.descendant(of: keyed('service-name'), matching: find.text('Suit Pressing Before Shabbos')),
          findsOneWidget,
        );
        expect(titlePill('Edit service'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, variant: TargetPlatformVariant.only(size == phoneSize ? TargetPlatform.iOS : TargetPlatform.macOS));

      testWidgets('at ${size.width.round()} wide a refused bookmark change is said once, on the page in front: the '
          'hub, a service\'s page, the Services tab of Bookmarks', (WidgetTester tester) async {
        await pumpApp(tester, sessionId: demoStudentId, clock: () => dashNow);
        if (size != phoneSize) await useWindow(tester, size);
        final ProviderContainer c = containerOf(tester);
        const String sentence = "Not bookmarked: LCM can't reach its server from this network. Try again.";
        void refuse() => c.read(serviceBookmarkTroubleProvider.notifier).report(sentence);
        // Nothing listens before a page that shows services' bookmarks is open.
        refuse();
        await tester.pump();
        expect(find.text(sentence), findsNothing);
        // The hub.
        await tapKey(tester, 'tab-services');
        refuse();
        await tester.pump();
        expect(find.text(sentence), findsOneWidget);
        await toastGone(tester);
        // A service's page, over the hub: one toast, not one from each.
        await openAddress(tester, RoutePaths.service('b01'));
        refuse();
        await tester.pump();
        expect(find.text(sentence), findsOneWidget);
        expect(keyed('toast'), findsOneWidget);
        await toastGone(tester);
        await tapKey(tester, 'flyer-close');
        // The Services tab of Bookmarks (the hub is still alive under it: still one).
        c.read(bookmarkedBusinessIdsProvider.notifier).toggle('b01');
        await tapKey(tester, 'tab-bookmarks');
        await tapKey(tester, 'bookmarks-tab-services');
        refuse();
        await tester.pump();
        expect(find.text(sentence), findsOneWidget);
        expect(keyed('toast'), findsOneWidget);
        await toastGone(tester);
        // Home is not one of the three: nothing is said there.
        await tapKey(tester, 'tab-home');
        refuse();
        await tester.pump();
        expect(find.text(sentence), findsNothing);
        expect(tester.takeException(), isNull);
      }, variant: TargetPlatformVariant.only(size == phoneSize ? TargetPlatform.iOS : TargetPlatform.macOS));
    }
  });

  group('at 1023 wide every page is the phone\'s', () {
    testOnDesktop('the two boards: the strip of glass, two columns, the masthead above the card with the button', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, const Size(1023, 900));
      expect(rail(), findsNothing);
      expect(tabBar(), findsOneWidget);
      await tester.tap(tab('Services'));
      await tester.pumpAndSettle();
      expect(find.byType(BoardDeskChips), findsNothing);
      expect(keyed('board-filter-strip'), findsOneWidget);
      expect(columnsOf(tester, find.byType(BusinessPaperCard)), 2);
      expect(
        tester.getRect(keyed('service-post-card')).top,
        greaterThan(tester.getRect(find.byType(BoardMasthead)).bottom),
      );
      expect(tester.getRect(keyed('corkboard')).left, CorkMetrics.boardSideInset);
      await tester.tap(tab('Looking For'));
      await tester.pumpAndSettle();
      expect(find.byType(BoardDeskChips), findsNothing);
      expect(columnsOf(tester, find.byType(BountyNoteCard)), 2);
      expect(tester.getRect(keyed('bounty-post-card')).top,
          greaterThan(tester.getRect(find.byType(BountyMasthead)).bottom));
      expect(tester.widget(keyed('bounty-post')), isA<MainButton>());
      expect(tester.takeException(), isNull);
    });

    testOnDesktop('a service\'s page and a request\'s page: one paper, the bookmark in its corner, Message under the '
        'facts', (WidgetTester tester) async {
      await openStudent(tester, const Size(1023, 900));
      await openAddress(tester, RoutePaths.service('b20'));
      expect(keyed('flyer-side'), findsNothing);
      expect(tester.widget(keyed('flyer-bookmark')), isA<BookmarkDisc>());
      expect(tester.widget(keyed('flyer-message-button')), isA<MainButton>());
      expect(find.descendant(of: keyed('flyer-paper'), matching: keyed('flyer-owner')), findsOneWidget);
      // The facts one under the other.
      expect(tester.getRect(keyed('flyer-hours')).top, greaterThan(tester.getRect(keyed('flyer-price')).bottom));
      await tester.ensureVisible(keyed('flyer-ratings-fold'));
      await tester.pumpAndSettle();
      await tapKey(tester, 'flyer-ratings-fold');
      expect(tester.widget<Text>(keyed('flyer-rate-chat-first')).data, contains('with the button above.'));
      await tapKey(tester, 'flyer-close');
      await openAddress(tester, RoutePaths.bounty('lf-1'));
      expect(keyed('bounty-side'), findsNothing);
      expect(find.descendant(of: keyed('bounty-detail'), matching: find.text('ASKED BY')), findsOneWidget);
      expect(tester.widget(keyed('bounty-claim')), isA<MainButton>());
      expect(tester.takeException(), isNull);
    });

    testOnDesktop('the forms and Account: no preview, the phone\'s bar and button, lists and not tables', (
      WidgetTester tester,
    ) async {
      await openStudent(tester, const Size(1023, 900), accountId: demoOwnerId);
      final String id = postClaimedRequest(tester);
      await openAddress(tester, RoutePaths.newService);
      expect(keyed('service-preview'), findsNothing);
      expect(tester.widget(keyed('service-submit')), isA<MainButton>());
      expect(find.byKey(const Key('title-pill')), findsWidgets);
      await tapKey(tester, 'service-cancel');
      await openAddress(tester, RoutePaths.newBounty);
      expect(keyed('bounty-preview'), findsNothing);
      expect(tester.widget(keyed('bounty-submit')), isA<MainButton>());
      await tapKey(tester, 'bounty-cancel');
      await openAddress(tester, RoutePaths.settleBounty(id));
      expect(tester.widget(keyed('settle-submit')), isA<MainButton>());
      // One column: the stars under the claimants.
      expect(
        tester.getRect(find.text('RATE THEM')).top,
        greaterThan(tester.getRect(find.text('WHO HELPED YOU?')).bottom),
      );
      await tapKey(tester, 'settle-cancel');
      await openAddress(tester, RoutePaths.account);
      expect(find.byType(AccountScreen), findsOneWidget);
      expect(find.byType(DeskGroupTableHead), findsNothing);
      expect(find.byType(DeskGroupTableRow), findsNothing);
      expect(keyed('account-services'), findsOneWidget);
      expect(keyed('account-requests'), findsOneWidget);
      expect(tester.widget(keyed('account-service-edit-p01')), isNot(isA<DeskButton>()));
      expect(tester.takeException(), isNull);
    });

    testOnDesktop('Bookmarks\' Services tab: the posters one under the other', (WidgetTester tester) async {
      await openStudent(tester, const Size(1023, 900));
      final BookmarkedBusinessIds ids = containerOf(tester).read(bookmarkedBusinessIdsProvider.notifier);
      ids
        ..toggle('b01')
        ..toggle('b05');
      await tester.tap(tab('Bookmarks'));
      await tester.pumpAndSettle();
      await tapKey(tester, 'bookmarks-tab-services');
      final Rect first = tester.getRect(keyed('bookmarked-service-b01'));
      final Rect second = tester.getRect(keyed('bookmarked-service-b05'));
      expect(second.left, first.left);
      expect(second.top, greaterThan(first.bottom));
      expect(first.width, greaterThan(900));
      expect(tester.takeException(), isNull);
    });
  });
}
