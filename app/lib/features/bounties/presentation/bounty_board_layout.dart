// ONE layout function for the Bounty Board: where the masthead, the "post a request" card, every sticky note, its
// pin, its strip of tape and the strings between notes go. The same idea as the Service Hub's board_layout.dart (a
// picture of a real pinboard, worked out with plain arithmetic, once), using the corkboard pieces both boards share
// (core/widgets/corkboard/), so this board never imports the businesses world (AGENTS.md rule 7).
//
// Every number is in points, measured from the board's top-left corner (the frame's outer edge). A unit test checks
// the sums (bounty_board_layout_test.dart).
//
// THE PIN AND STRING RULE, as on the Service Hub: every piece of paper has exactly ONE pin; a string only ties two
// notes side by side in the same row; nothing ties the masthead or the post card. Notes are sticky yellow paper (SRS
// 2.2: "in the format of a sticky note"), turned a little by a seed from the post's id. A note's pin is blue, or
// flame when the post is the student's own.
//
// ON A LAPTOP (the students' laptop frame, `desk: true`) the board is as wide as the room beside the rail, so it
// hangs as many columns of notes as fit comfortably (CorkDeskMetrics, three to five) and nothing is stretched into
// a banner: the masthead and the "post a request" card share the top row, half of it each, and the card that says
// there is nothing to pin up is two columns wide. Without `desk` nothing here differs from the phone's board.
import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import '../../../core/util/seed.dart';
import '../../../core/widgets/corkboard/cork_pieces.dart';
import '../data/bounty.dart';

/// The names the board gives its pieces of paper, so a pin and a string can say which one they belong to.
abstract final class BountyPiece {
  static String note(Bounty bounty) => 'note:${bounty.id}';
  static const String masthead = 'masthead';
  static const String post = 'post';
  static const String empty = 'empty';
}

/// The board's own sizes. The ones every board shares (the frame, the pins, the tape) are in CorkMetrics.
abstract final class BountyBoardMetrics {
  /// The masthead: the paper at the very top that says what the board is. Its words: a kicker line, a title of up
  /// to two lines and a sentence of up to two lines (the Service Hub masthead's budget).
  static const double mastheadTopGap = 18;
  static const double mastheadFixedHeight = 56;
  static const double mastheadTextHeight = 122;
  static const double mastheadTilt = -0.6 * math.pi / 180;

  /// The "Post what you're looking for" card: the clear band for its pin (28), the gaps (4 and 16), the button (52)
  /// and the bottom padding (20); then a title of up to two lines (50) and a sentence of up to two lines (40).
  static const double postTopGap = 24;
  static const double postFixedHeight = 120;
  static const double postTextHeight = 90;
  static const double postTilt = 0.5 * math.pi / 180;

  /// Bare cork between the post card and the first row of notes.
  static const double notesTopGap = 28;

  /// The gap between the two columns, the gap between rows, and how much lower the right-hand note hangs.
  static const double columnGap = 12;
  static const double rowGap = 22;
  static const double rightDrop = 14;

  /// The clear band at the top of a note: no words, only its pin.
  static const double clearBand = 28;

  /// A note is this much taller than its words: the clear band (28), the gaps between the lines (6, 6, 10, 10, 2,
  /// 2), the dotted rule (1) and the bottom padding (14).
  static const double noteFixedHeight = 79;

  /// The words on the SMALLEST note, at the normal text size: the kicker (14), a one-line title (22), two lines of
  /// details (36), the budget (20), who asked (16) and the status (16). Grows with the phone's text size.
  static const double noteTextHeight = 124;

  /// The tilts a note can hang at, in degrees. Picked by seed.
  static const List<double> noteTiltsDegrees = <double>[-2, -1.2, -0.6, 0.8, 1.4, 2];

  /// Above this text size the board becomes one column, so a note's words have room (spec 7).
  static const double oneColumnAbove = 1.3;

  /// The white card shown when nothing is pinned up: padding (44), then its title and up to three lines.
  static const double emptyCardFixedHeight = 44;
  static const double emptyCardTextHeight = 85;

  /// Bare cork under the last row.
  static const double bottomGap = 24;

  /// A note's tape crosses its outer top corner, centred this far in and this far down.
  static const double tapeCornerInset = 12;
  static const double tapeCornerDrop = 8;
}

/// One note on the board, before its tilt is applied.
class BountyNoteBox {
  const BountyNoteBox({
    required this.bounty,
    required this.rect,
    required this.tilt,
    required this.pin,
    required this.taped,
  });

  final Bounty bounty;
  final Rect rect;
  final double tilt;
  final Offset pin;
  final bool taped;
}

/// Everything the screen needs to draw the board, worked out once.
class BountyBoardLayout {
  const BountyBoardLayout._({
    required this.size,
    required this.corkRect,
    required this.columns,
    required this.noteWidth,
    required this.masthead,
    required this.postCard,
    required this.notes,
    required this.pins,
    required this.tapes,
    required this.threads,
    required this.emptyCard,
  });

  final Size size;
  final Rect corkRect;
  final int columns;
  final double noteWidth;
  final Rect masthead;
  final Rect postCard;
  final List<BountyNoteBox> notes;

  /// Every pin on the board: one per piece of paper.
  final List<BoardPin> pins;
  final List<BoardTape> tapes;
  final List<ThreadSpan> threads;

  /// The one white card shown when there are no notes to pin up, or null.
  final Rect? emptyCard;

  double get height => size.height;

  /// Works the whole board out. [bounties] are the notes, in the order they hang (newest first). [width] is the
  /// board's width, frame included. [textScale] is the phone's text size. [noteHeight] says how tall a note must be to
  /// show all its words at [noteWidth] (the screen measures them); a note is never smaller than the smallest size.
  /// [postHeight] says the same of the card that posts a request, and [mastheadHeight] of the masthead, each at the
  /// width it is given.
  /// [mineId] is the signed-in student, whose own notes get a flame pin. [desk] true lays the board out for a laptop
  /// (see the top of this file).
  static BountyBoardLayout compute({
    required List<Bounty> bounties,
    required double width,
    double textScale = 1,
    double Function(Bounty bounty, double noteWidth)? noteHeight,
    double Function(double cardWidth)? postHeight,
    double Function(double cardWidth)? mastheadHeight,
    String? mineId,
    bool desk = false,
  }) {
    final double s = textScale;
    final double contentLeft = CorkMetrics.frame + CorkMetrics.corkPadding;
    final double contentWidth = width - 2 * contentLeft;
    final int columns = desk
        ? CorkDeskMetrics.columns(contentWidth, textScale: s)
        : s > BountyBoardMetrics.oneColumnAbove
            ? 1
            : 2;
    final double columnGap = desk ? CorkDeskMetrics.columnGap : BountyBoardMetrics.columnGap;
    final double noteWidth = (contentWidth - (columns - 1) * columnGap) / columns;
    // The width of [n] columns side by side, gaps included.
    double across(int n) => n * noteWidth + (n - 1) * columnGap;
    // On a laptop the masthead and the card that posts a request share the top row, half of it each: both carry a
    // sentence that needs the room (a third of a narrow board would cut it short). With four columns each lines up
    // with the two columns under it.
    final bool sideBySide = desk && columns > 1;
    final double half = (contentWidth - columnGap) / 2;
    final double mastheadTall = math.max(
      BountyBoardMetrics.mastheadFixedHeight + BountyBoardMetrics.mastheadTextHeight * s,
      mastheadHeight == null ? 0 : mastheadHeight(sideBySide ? half : contentWidth),
    );
    final double postCardHeight = math.max(
      BountyBoardMetrics.postFixedHeight + BountyBoardMetrics.postTextHeight * s,
      postHeight == null ? 0 : postHeight(sideBySide ? half : contentWidth),
    );
    // Side by side, the two are one height, so the notes under them start level.
    final double topRowHeight = math.max(mastheadTall, postCardHeight);
    final double smallestNote = BountyBoardMetrics.noteFixedHeight + BountyBoardMetrics.noteTextHeight * s;
    double heightOf(Bounty b) => math.max(smallestNote, noteHeight == null ? 0 : noteHeight(b, noteWidth));

    final List<BoardPin> pins = <BoardPin>[];
    final List<BoardTape> tapes = <BoardTape>[];
    final List<ThreadSpan> threads = <ThreadSpan>[];

    BoardPin pinAtTop(Rect rect, double tilt, PinKind kind, String piece) => BoardPin(
      at: turnedAbout(Offset(rect.center.dx, rect.top + CorkMetrics.pinInset), rect.center, tilt),
      kind: kind,
      piece: piece,
    );

    // The masthead.
    final Rect masthead = Rect.fromLTWH(
      contentLeft,
      CorkMetrics.frame + BountyBoardMetrics.mastheadTopGap,
      sideBySide ? half : contentWidth,
      sideBySide ? topRowHeight : mastheadTall,
    );
    pins.add(pinAtTop(masthead, BountyBoardMetrics.mastheadTilt, PinKind.flame, BountyPiece.masthead));

    // The card that posts a request (SRS 3.7: "an obvious indicator to press").
    final Rect postCard = sideBySide
        ? Rect.fromLTWH(masthead.right + columnGap, masthead.top, half, topRowHeight)
        : Rect.fromLTWH(contentLeft, masthead.bottom + BountyBoardMetrics.postTopGap, contentWidth, postCardHeight);
    pins.add(pinAtTop(postCard, BountyBoardMetrics.postTilt, PinKind.flame, BountyPiece.post));
    double cursor = postCard.bottom;

    // The notes, in rows of two (or one).
    final List<BountyNoteBox> notes = <BountyNoteBox>[];
    final double notesTop = cursor + BountyBoardMetrics.notesTopGap;
    double rowTop = notesTop;
    double nextRowTop = notesTop;
    BoardPin? leftNeighbour;
    for (int i = 0; i < bounties.length; i++) {
      final Bounty b = bounties[i];
      final int column = i % columns;
      final int seed = fnv1a32(b.id);
      final double tilt = degreesToRadians(
        BountyBoardMetrics.noteTiltsDegrees[seed % BountyBoardMetrics.noteTiltsDegrees.length],
      );
      if (column == 0) rowTop = nextRowTop;
      // Every second note of a row hangs a little lower (the right-hand one, on a phone's two columns).
      final double drop = column.isOdd ? BountyBoardMetrics.rightDrop : 0;
      final Rect rect = Rect.fromLTWH(
        contentLeft + column * (noteWidth + columnGap),
        rowTop + drop,
        noteWidth,
        heightOf(b),
      );
      nextRowTop = math.max(nextRowTop, rect.bottom - drop + BountyBoardMetrics.rowGap);
      final BoardPin pin = pinAtTop(
        rect,
        tilt,
        b.ownerId == mineId ? PinKind.flame : PinKind.blue,
        BountyPiece.note(b),
      );
      pins.add(pin);
      final bool taped = (seed >> 16) % 3 == 0;
      notes.add(BountyNoteBox(bounty: b, rect: rect, tilt: tilt, pin: pin.at, taped: taped));
      if (column > 0 && leftNeighbour != null) threads.add(ThreadSpan.across(leftNeighbour, pin));
      leftNeighbour = column == columns - 1 ? null : pin;
      if (taped) {
        // White tape over the note's outer top corner, inside its clear band, like a card on the Service Hub. (With
        // more columns, on a laptop: the first note's left corner, every other note's right.)
        final bool leftCorner = columns >= 2 && column == 0;
        tapes.add(
          BoardTape(
            centre: turnedAbout(
              Offset(
                leftCorner
                    ? rect.left + BountyBoardMetrics.tapeCornerInset
                    : rect.right - BountyBoardMetrics.tapeCornerInset,
                rect.top + BountyBoardMetrics.tapeCornerDrop,
              ),
              rect.center,
              tilt,
            ),
            kind: TapeKind.white,
            angle: degreesToRadians(leftCorner ? -35 : 35) + tilt,
          ),
        );
      }
      if (rect.bottom > cursor) cursor = rect.bottom;
    }

    // Nothing to pin up: one white card with a sentence on it.
    Rect? emptyCard;
    if (bounties.isEmpty) {
      emptyCard = Rect.fromLTWH(
        contentLeft,
        cursor + BountyBoardMetrics.notesTopGap,
        desk ? across(math.min(2, columns)) : contentWidth,
        BountyBoardMetrics.emptyCardFixedHeight + BountyBoardMetrics.emptyCardTextHeight * s,
      );
      pins.add(pinAtTop(emptyCard, BountyBoardMetrics.mastheadTilt, PinKind.flame, BountyPiece.empty));
      cursor = emptyCard.bottom;
    }

    final double height = cursor + BountyBoardMetrics.bottomGap + CorkMetrics.corkPadding + CorkMetrics.frame;
    final Rect corkRect = Rect.fromLTRB(
      CorkMetrics.frame,
      CorkMetrics.frame,
      width - CorkMetrics.frame,
      height - CorkMetrics.frame,
    );
    return BountyBoardLayout._(
      size: Size(width, height),
      corkRect: corkRect,
      columns: columns,
      noteWidth: noteWidth,
      masthead: masthead,
      postCard: postCard,
      notes: notes,
      pins: pins,
      tapes: tapes,
      threads: threads,
      emptyCard: emptyCard,
    );
  }
}
