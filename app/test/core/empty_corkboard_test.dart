// Tests for the corkboard's prepared empty state (lib/core/widgets/corkboard/empty_corkboard.dart): the bare framed
// cork with ONE pinned note, as a whole tab with a named board (the shape the server build's "not connected yet"
// board had until both corkboard tabs were connected on 2026-12-15), and the plain "not connected" tab
// (lib/core/widgets/not_connected.dart). The server build's own routes are checked in test_server/. The last two
// tests are about the DEMO boards, which were left alone: each keeps the on-cork card it already had.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/corkboard/cork_pieces.dart';
import 'package:lcm/core/widgets/corkboard/empty_corkboard.dart';
import 'package:lcm/core/widgets/corkboard/paper_sheet.dart';
import 'package:lcm/core/widgets/empty_state.dart';
import 'package:lcm/core/widgets/not_connected.dart';
import 'package:lcm/core/widgets/tab_page.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';

import '../support/pump_app.dart';

const Key boardKey = Key('corkboard-empty');
const Key noteKey = Key('corkboard-empty-note');

/// A small phone (an iPhone SE): 375 x 667 points, with the old 20-point clock strip and no home bar.
const Size smallPhone = Size(375, 667);

/// Puts [child] on a pretend screen of [size], as the whole page. [textScale] is the phone's text-size setting.
Future<void> pumpPage(
  WidgetTester tester,
  Widget child, {
  Size size = phoneSize,
  double safeTop = phoneSafeTop,
  double safeBottom = phoneSafeBottom,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = phonePixelRatio;
  tester.view.physicalSize = size * phonePixelRatio;
  tester.view.padding = FakeViewPadding(top: safeTop * phonePixelRatio, bottom: safeBottom * phonePixelRatio);
  tester.view.viewPadding = tester.view.padding;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  // In a ProviderScope, as in the app: a tab's page asks a provider whether the browser's strips are followed.
  await tester.pumpWidget(
    ProviderScope(child: MaterialApp(home: Material(type: MaterialType.transparency, child: child))),
  );
}

/// The cork inside the board's frame, on the screen.
Rect corkOf(WidgetTester tester) => tester.getRect(find.byKey(boardKey)).deflate(CorkMetrics.frame);

/// True when [inner] lies wholly within [outer] (an edge on an edge counts).
bool within(Rect inner, Rect outer) =>
    inner.left >= outer.left - 0.01 &&
    inner.top >= outer.top - 0.01 &&
    inner.right <= outer.right + 0.01 &&
    inner.bottom <= outer.bottom + 0.01;

/// Where the words found by [words] sit on the note's paper, measured from the paper's own top-left corner. (The
/// paper hangs at a tilt, so on the SCREEN its words are turned a little; on the paper they are straight.)
Rect onPaper(WidgetTester tester, Finder words) {
  final RenderBox paper = tester.renderObject<RenderBox>(
    find.descendant(of: find.byType(PinnedNote), matching: find.byType(DecoratedBox)),
  );
  final RenderBox box = tester.renderObject<RenderBox>(words);
  return box.localToGlobal(Offset.zero, ancestor: paper) & box.size;
}

/// The size of the note's paper.
Size paperSize(WidgetTester tester) => tester.getSize(find.byType(PinnedNote));

/// How far the page under test can scroll.
double scrollRoom(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable)).position.maxScrollExtent;

void main() {
  const String message = 'The server part for student services is still being built. Nothing here would be real '
      'yet, so nothing is pinned up.';

  testOnPhone('a pinned note shows its line of capitals, its title and its message, on white paper', (
    WidgetTester tester,
  ) async {
    await pumpPage(
      tester,
      const Center(
        child: SizedBox(
          width: 300,
          child: PinnedNote(kicker: 'THE SERVICES BOARD', title: 'Not connected yet', message: message),
        ),
      ),
    );
    expect(find.text('THE SERVICES BOARD'), findsOneWidget);
    expect(find.text('Not connected yet'), findsOneWidget);
    expect(find.text(message), findsOneWidget);
    // The boards' own paper: white, with the paper's cut corners, hung at the masthead's tilt.
    final PaperSheet paper = tester.widget<PaperSheet>(find.byType(PaperSheet));
    expect(paper.colour, AppBoard.paperWhite);
    expect(paper.radius, AppRadius.paper);
    expect(paper.tilt, EmptyCorkMetrics.noteTilt);
    expect(paper.onTap, isNull, reason: 'a notice is not a button');
    // The boards' own type: the masthead's blue capitals, the empty card's title and sentence.
    expect(tester.widget<Text>(find.text('THE SERVICES BOARD')).style!.color, AppColors.brandBlue);
    expect(tester.widget<Text>(find.text('Not connected yet')).style, AppType.title3);
    expect(tester.widget<Text>(find.text(message)).style!.color, AppColors.inkSecondary);
    // The note is as wide as it is allowed and as tall as its words: the clear band for the pin above them, the
    // paper's padding under them.
    expect(paperSize(tester).width, 300);
    expect(onPaper(tester, find.text('THE SERVICES BOARD')).top, closeTo(EmptyCorkMetrics.clearBand, 0.01));
    expect(onPaper(tester, find.text(message)).bottom, closeTo(paperSize(tester).height - AppSpace.s20, 0.01));
    // Every line starts at the paper's left padding and none runs past its right padding.
    for (final String words in <String>['THE SERVICES BOARD', 'Not connected yet', message]) {
      expect(onPaper(tester, find.text(words)).left, closeTo(AppSpace.s20, 0.01));
      expect(onPaper(tester, find.text(words)).right, closeTo(300 - AppSpace.s20, 0.01));
    }
  });

  testOnPhone('a note with no line of capitals starts with its title', (WidgetTester tester) async {
    await pumpPage(
      tester,
      const Center(child: SizedBox(width: 300, child: PinnedNote(title: 'Nothing here yet', message: 'One line.'))),
    );
    expect(onPaper(tester, find.text('Nothing here yet')).top, closeTo(EmptyCorkMetrics.clearBand, 0.01));
  });

  testOnPhone('the empty board sits where a board sits, and its one note is wholly on the cork', (
    WidgetTester tester,
  ) async {
    await pumpPage(
      tester,
      const SingleChildScrollView(
        child: EmptyCorkboard(kicker: 'THE BOUNTY BOARD', title: 'Not connected yet', message: message, minHeight: 600),
      ),
    );
    final Rect board = tester.getRect(find.byKey(boardKey));
    expect(board.left, CorkMetrics.boardSideInset);
    expect(board.right, phoneSize.width - CorkMetrics.boardSideInset);
    expect(board.top, CorkMetrics.boardTopGap);
    expect(board.height, 600, reason: 'the note needs less than the least height, so the board is the least height');

    final Rect note = tester.getRect(find.byKey(noteKey));
    final Rect clearCork = corkOf(tester).deflate(CorkMetrics.corkPadding);
    expect(within(note, clearCork), isTrue, reason: 'note $note is not inside the cork $clearCork');
    expect(note.width, EmptyCorkMetrics.noteMaxWidth, reason: 'a whole-width piece of paper on the reference phone');
    expect(note.center.dx, closeTo(phoneSize.width / 2, 0.01));
    expect(note.center.dy, lessThan(board.center.dy), reason: 'pinned a little above the middle');
    expect(note.center.dy, greaterThan(board.top + board.height / 4));
    // Nothing else is pinned up: one piece of paper on the whole board.
    expect(find.byType(PaperSheet), findsOneWidget);
  });

  testOnPhone('with no height to spare the board is as tall as its note, with bare cork above and below it', (
    WidgetTester tester,
  ) async {
    await pumpPage(
      tester,
      const SingleChildScrollView(child: EmptyCorkboard(title: 'Not connected yet', message: message)),
    );
    final Rect board = tester.getRect(find.byKey(boardKey));
    final Rect note = tester.getRect(find.byKey(noteKey));
    expect(note.top, board.top + CorkMetrics.frame + EmptyCorkMetrics.topGap);
    expect(
      board.bottom,
      closeTo(note.bottom + EmptyCorkMetrics.bottomGap + CorkMetrics.corkPadding + CorkMetrics.frame, 0.01),
    );
  });

  testOnPhone('on a wide window the note stays a note in the middle of the cork', (WidgetTester tester) async {
    await pumpPage(
      tester,
      const EmptyCorkboardTab(kicker: 'THE SERVICES BOARD', title: 'Not connected yet', message: message),
      size: const Size(1440, 900),
      safeTop: 0,
      safeBottom: 0,
    );
    final Rect board = tester.getRect(find.byKey(boardKey));
    final Rect note = tester.getRect(find.byKey(noteKey));
    expect(board.width, 1440 - 2 * CorkMetrics.boardSideInset);
    expect(note.width, EmptyCorkMetrics.noteMaxWidth);
    expect(note.center.dx, closeTo(720, 0.01));
  });

  testOnPhone('as a tab, the board fills the screen between the header and the tab bar and nothing scrolls', (
    WidgetTester tester,
  ) async {
    await pumpPage(
      tester,
      const EmptyCorkboardTab(kicker: 'THE SERVICES BOARD', title: 'Not connected yet', message: message),
    );
    final BuildContext context = tester.element(find.byKey(boardKey));
    final Rect board = tester.getRect(find.byKey(boardKey));
    // From 12 under the header's soft edge (no second row of chips: there is nothing to filter) ...
    expect(board.top, TabPage.contentTop(context, hasSecondRow: false) + CorkMetrics.boardTopGap);
    // ... down to the room TabPage keeps for the tab bar, so the frame's bottom rail is on show above the bar.
    expect(board.bottom, closeTo(phoneSize.height - TabPage.contentBottom(context), 0.01));
    expect(scrollRoom(tester), 0);
    // The page is on the blue wall, like both boards.
    expect(tester.widget<TabPage>(find.byType(TabPage)).secondRow, isNull);
    final Rect note = tester.getRect(find.byKey(noteKey));
    final Rect clearCork = corkOf(tester).deflate(CorkMetrics.corkPadding);
    expect(within(note, clearCork), isTrue, reason: 'note $note is not inside the cork $clearCork');
  });

  testOnPhone('on a small phone with very large text the note grows, the board grows with it, and the page scrolls', (
    WidgetTester tester,
  ) async {
    await pumpPage(
      tester,
      const EmptyCorkboardTab(kicker: 'THE BOUNTY BOARD', title: 'Not connected yet', message: message),
      size: smallPhone,
      safeTop: 20,
      safeBottom: 0,
      textScale: 2,
    );
    // No word is cut: the sentence ends above the paper's bottom padding, and the paper is still wholly on the cork.
    final Rect note = tester.getRect(find.byKey(noteKey));
    final Rect clearCork = corkOf(tester).deflate(CorkMetrics.corkPadding);
    expect(onPaper(tester, find.text(message)).bottom, closeTo(paperSize(tester).height - AppSpace.s20, 0.01));
    expect(within(note, clearCork), isTrue, reason: 'note $note is not inside the cork $clearCork');
    expect(tester.widget<Text>(find.text(message)).maxLines, isNull);
    expect(scrollRoom(tester), greaterThan(0), reason: 'the board outgrew the screen, so the page scrolls to its end');
  });

  testOnPhone('a whole empty board tab names the board, says so in the title, and says why nothing is pinned', (
    WidgetTester tester,
  ) async {
    await pumpPage(
      tester,
      const EmptyCorkboardTab(
        kicker: 'THE BOUNTY BOARD',
        title: 'Not connected yet',
        message: 'The server part for Looking For requests is still being built. Nothing here would be real yet, so '
            'nothing is pinned up.',
      ),
    );
    expect(find.byKey(boardKey), findsOneWidget);
    expect(find.text('THE BOUNTY BOARD'), findsOneWidget);
    expect(find.text('Not connected yet'), findsOneWidget);
    expect(
      find.text('The server part for Looking For requests is still being built. Nothing here would be real yet, so '
          'nothing is pinned up.'),
      findsOneWidget,
    );
    // On the cork, never the plain page's picture-and-sentence.
    expect(find.byType(EmptyState), findsNothing);
  });

  testOnPhone('the plain not-connected tab (Bookmarks) has no cork', (WidgetTester tester) async {
    await pumpPage(
      tester,
      const NotConnectedTab(title: 'Bookmarks are not connected yet', what: 'bookmarks', icon: AppIcons.savedOff),
    );
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('Bookmarks are not connected yet'), findsOneWidget);
    expect(find.byType(EmptyCorkboard), findsNothing);
    expect(find.byType(PaperSheet), findsNothing);
  });

  // The DEMO boards were left as they were: each already pins its own white "nothing to pin up" card to its cork,
  // under its masthead, when a filter (or a college) leaves it nothing to show. These two tests keep that true.
  testOnPhone('demo Service Hub: a filter that matches nothing shows its own card, on the cork', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await tester.tap(tab('Services'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('board-chip-bookmarked')));
    await tester.pumpAndSettle();
    final Rect cork = tester.getRect(find.byKey(const Key('corkboard'))).deflate(CorkMetrics.frame);
    final Rect card = tester.getRect(find.byKey(const Key('board-empty')));
    expect(within(card, cork), isTrue, reason: 'card $card is not on the cork $cork');
    expect(find.text('Nothing bookmarked here yet'), findsOneWidget);
    // The way back the strip already offers: All.
    expect(find.byKey(const Key('board-chip-all')), findsOneWidget);
    expect(find.byType(EmptyCorkboard), findsNothing, reason: 'the whole-board empty state is not used here');
  });

  testOnPhone('demo Bounty Board: with no open request it shows its own card, on the cork', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      signedIn: true,
      // A Saturday: no meal is asked for or traded, so no meal note hangs on the board either (2026-12-20).
      now: DateTime(2026, 10, 3, 12),
      overrides: [boardBountiesProvider.overrideWithValue(const <Bounty>[])],
    );
    await tester.tap(tab('Looking For'));
    await tester.pumpAndSettle();
    final Rect cork = tester.getRect(find.byKey(const Key('bounty-board'))).deflate(CorkMetrics.frame);
    final Rect card = tester.getRect(find.byKey(const Key('bounties-empty')));
    expect(within(card, cork), isTrue, reason: 'card $card is not on the cork $cork');
    expect(find.text('Nothing on the board yet'), findsOneWidget);
    // The board's one main button is still there to post the first request.
    expect(find.byKey(const Key('bounty-post')), findsOneWidget);
    expect(find.byType(EmptyCorkboard), findsNothing, reason: 'the whole-board empty state is not used here');
  });
}
