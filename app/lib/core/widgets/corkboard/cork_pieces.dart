// The small pieces every corkboard is drawn from: which paper a piece is cut from, a pushpin, a strip of tape, a
// string tied between two pins, and the sizes they share. Plain values only; the painters that draw them are in
// cork_painters.dart.
//
// They live in core, not in a feature, because two boards use them: the Service Hub (features/businesses) and the
// Bounty Board (features/bounties). Neither board may import the other's world (AGENTS.md rule 7), so the drawing
// they share sits here and imports no feature at all. (Moved out of features/businesses in SRS slice 5; the
// Service Hub looks exactly as before.)
import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

/// Which paper a piece is cut from (design spec 2.3).
enum PaperKind { white, blue, yellow }

/// A pushpin's colour: Lander blue through an ordinary card or note, flame through the pieces that head a board
/// (the masthead, a label strip, the featured card) and through a business the student bookmarked. The original
/// Goal Billboard used red pins and brass ones for these two jobs; these are the same two jobs in Lander colours.
enum PinKind { blue, flame }

/// A strip of tape's colour.
enum TapeKind { flame, white }

/// The sizes every board shares. A board's own sizes (its cards, its rows) live with its own layout.
abstract final class CorkMetrics {
  /// A board sits this far in from each side of the screen (spec 4.8: x 10 to 430), and this far under the second
  /// row of controls. Both boards use the same.
  static const double boardSideInset = 10;
  static const double boardTopGap = 12;

  /// The frame's thickness on every side.
  static const double frame = 14;

  /// The bare cork between the frame and the content.
  static const double corkPadding = 14;

  /// The outer corner of the board, and the inner corner of the frame.
  static const double outerRadius = 10;

  /// A pushpin's ball.
  static const double pinSize = 16;

  /// A piece's pin is centred, with its middle this far below the piece's top edge.
  static const double pinInset = 10;

  /// How far a string's pull point sits below its lower pin: a gentle sag.
  static const double threadSag = 8;

  /// How far along from a label's pin (0) towards a card's pin (1) the pull point of a dropping string sits.
  static const double dropReach = 0.1;

  /// The card at the top of a board that opens its form (post_card.dart): the clear band for its pin (28), the gaps (4
  /// and 16), the button (52) and the bottom padding (20); then a title of up to two lines (50) and a sentence of up to
  /// two lines (40).
  static const double postTopGap = 24;
  static const double postFixedHeight = 120;
  static const double postTextHeight = 90;
  static const double postTilt = 0.5 * math.pi / 180;
  static const double postClearBand = 28;

  static const Size tapeFlame = Size(64, 20);
  static const Size tapeWhite = Size(44, 16);
}

/// The sizes both boards share in the students' laptop frame, where a board is as wide as the room beside the rail
/// and hangs as many columns of paper as fit (on a phone a board is always two columns, or one at large text).
abstract final class CorkDeskMetrics {
  /// The narrowest a card or a note is on a laptop's board: a little wider than the phone's (about 190), so three
  /// hang across the narrowest laptop window and four or five across a wide one, none of them a poster.
  static const double columnLeast = 216;

  /// The gap between two columns on a laptop's board.
  static const double columnGap = 16;

  /// How many columns of paper fit across [contentWidth] (the cork inside its padding) at text size [textScale]:
  /// each at least [columnLeast] wide, and that much wider again as the text grows, so a note's words keep their
  /// room. Never fewer than one.
  static int columns(double contentWidth, {double textScale = 1}) {
    final double least = columnLeast * math.max(1, textScale);
    return math.max(1, ((contentWidth + columnGap) / (least + columnGap)).floor());
  }

}

/// One pushpin: where its middle is, its colour, how big its ball is, and which piece of paper it goes through.
class BoardPin {
  const BoardPin({required this.at, required this.kind, required this.piece, this.size = CorkMetrics.pinSize});

  final Offset at;
  final PinKind kind;
  final double size;

  /// The piece of paper this pin holds up (each board names its own pieces). A piece has exactly one pin, so this
  /// is unique on its board.
  final String piece;
}

/// One strip of tape: its middle, its colour, and the angle it is stuck at (in radians, Flutter's unit).
class BoardTape {
  const BoardTape({required this.centre, required this.kind, required this.angle});

  final Offset centre;
  final TapeKind kind;
  final double angle;

  Size get size => kind == TapeKind.flame ? CorkMetrics.tapeFlame : CorkMetrics.tapeWhite;
}

/// One string, tied between the pins of two DIFFERENT pieces of paper. It is drawn as a curve pulled towards
/// [control] (a quadratic Bezier curve: it starts at one pin, bends towards the pull point, and ends at the other
/// pin), so it hangs below the straight line between its pins, the way a real string sags.
class ThreadSpan {
  ThreadSpan._(this.from, this.to, this.control)
      : assert(from.piece != to.piece, 'A string ties two different pieces of paper together.');

  /// Between two pieces side by side, whose pins are at about the same height: the pull point is half way along
  /// and [CorkMetrics.threadSag] below the lower pin, so the string hangs in a shallow curve whose lowest point
  /// leans towards the lower pin, as a real one does.
  factory ThreadSpan.across(BoardPin from, BoardPin to) => ThreadSpan._(
        from,
        to,
        Offset((from.at.dx + to.at.dx) / 2, math.max(from.at.dy, to.at.dy) + CorkMetrics.threadSag),
      );

  /// From a label strip down to the card below it: the pull point sits close under the label's pin, so the
  /// string drops out of the strip almost straight down, clear of the strip's words, then swings across to the
  /// card's pin.
  factory ThreadSpan.drop(BoardPin from, BoardPin to) => ThreadSpan._(
        from,
        to,
        Offset(from.at.dx + (to.at.dx - from.at.dx) * CorkMetrics.dropReach, to.at.dy + CorkMetrics.threadSag),
      );

  final BoardPin from;
  final BoardPin to;
  final Offset control;

  /// The point [t] of the way along the string (0 at [from], 1 at [to]).
  Offset at(double t) {
    final double u = 1 - t;
    return from.at * (u * u) + control * (2 * u * t) + to.at * (t * t);
  }
}

/// Degrees to radians (the unit Flutter turns things in).
double degreesToRadians(double degrees) => degrees * math.pi / 180;

/// Where [point] ends up when everything is turned by [angle] about [centre]. Used to put a pin on a piece of paper
/// that hangs at a tilt: the pin is worked out on the straight piece, then turned with it.
Offset turnedAbout(Offset point, Offset centre, double angle) {
  final double dx = point.dx - centre.dx;
  final double dy = point.dy - centre.dy;
  final double cos = math.cos(angle);
  final double sin = math.sin(angle);
  return Offset(centre.dx + dx * cos - dy * sin, centre.dy + dx * sin + dy * cos);
}
