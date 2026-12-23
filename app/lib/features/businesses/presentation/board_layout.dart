// ONE layout function for the corkboard: where every card, label strip, pin, thread and strip of tape goes.
//
// The board is a picture of a real pinboard, so its parts overlap on purpose (a pin sits half on a card, a thread
// runs from pin to pin, tape crosses a corner). Flutter's row-and-column layout cannot express that, so this file
// works the positions out with plain arithmetic, once, and the screen places each part exactly where it says.
// Nothing is measured after the fact, and a unit test checks the sums (board_layout_test.dart).
//
// Every number is in points, measured from the top-left corner of the BOARD (the frame's outer edge), not the
// screen. The screen puts the board 10 points in from each side.
//
// Words used here: a "seed" is a number worked out from a business's id (core/util/seed.dart), so a card's tilt
// and paper look random but never change between screens or restarts. A "clear band" is the top 28 points of a
// card, which hold no words, so the pin and the string never cross a word. "Sag" is how far a string hangs below a
// straight line between its two pins. Design spec, section 4.8.
//
// THE PIN AND STRING RULE (Benny, 2026-09-30: "the strings should be connecting other cards"). Every piece of
// paper on the board has exactly ONE pin: the masthead, each label strip, the featured card, each business card,
// and the card that says there is nothing to pin up. A string only ever ties two DIFFERENT pieces of the same
// category together:
// each label to the first card of its group, and each card to the card beside it in its row. A card with no
// neighbour in its row (the last one of an odd group, or every card when the board is one column wide) has its
// pin and no string. Strings never go from one row to the next: a pin sits at the TOP of its card, so a string
// down to the next row would have to cross the upper card's words.
//
// ON A LAPTOP (the students' laptop frame, `desk: true`) the board is as wide as the room beside the rail, so it
// hangs as many columns of cards as fit comfortably (CorkDeskMetrics, three to five) and no piece of paper is
// stretched into a poster: the masthead and the spotlight card share the top row, side by side, lined up with the
// columns under them. The pin and string rule is the same: a row's cards are tied one to the next.
//
// A laptop's board with little on it is hung in its MIDDLE, never against its left edge with bare cork to the right
// (a filter leaves it so: one category, or Bookmarked):
//   - nothing to pin up: the masthead and the card that says so share the top row, half of it each;
//   - no spotlight card: the masthead, two columns wide, hangs in the middle of the top row;
//   - one category whose cards do not fill a row: its label and its cards hang in the middle too.
// Without `desk` nothing here differs from the phone's board.
import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import '../../../core/util/seed.dart';
import '../../../core/widgets/corkboard/cork_pieces.dart';
import '../data/business.dart';

// The pins, tape, strings and paper kinds are shared with the Bounty Board, so they live in core (moved in SRS
// slice 5). Exported here so a file that lays out or tests this board still gets them from this one import.
export '../../../core/widgets/corkboard/cork_pieces.dart';

/// The names the board gives its pieces of paper, so a pin and a string can say which piece they belong to.
abstract final class BoardPiece {
  static String card(Business business) => 'card:${business.id}';
  static String label(BusinessCategory category) => 'label:${category.name}';
  static const String masthead = 'masthead';
  static const String featured = 'featured';

  /// The card that says there is nothing to pin up.
  static const String empty = 'empty';
}

/// One business card on the board, before its tilt is applied: [rect] is where it would sit if it hung straight,
/// and [tilt] turns it about its centre.
class BoardCard {
  const BoardCard({
    required this.business,
    required this.rect,
    required this.tilt,
    required this.paper,
    required this.pin,
    required this.taped,
  });

  final Business business;
  final Rect rect;
  final double tilt;
  final PaperKind paper;

  /// Where its one pushpin goes: centred, 10 below the top edge, turned with the card.
  final Offset pin;

  /// True when a strip of white tape crosses its outer top corner (one card in three).
  final bool taped;
}

/// One category's label strip (a strip from a label maker) and the count beside it.
class BoardGroup {
  const BoardGroup({
    required this.category,
    required this.count,
    required this.labelTopLeft,
    required this.labelTilt,
    required this.labelPin,
  });

  final BusinessCategory category;
  final int count;

  /// The strip's top-left corner. Its width comes from its words, so only the corner is fixed here.
  final Offset labelTopLeft;
  final double labelTilt;

  /// The strip's one pin, flame, through its left end. The string to the group's first card starts here.
  final Offset labelPin;
}

/// The one wide card at the top: the featured business.
class BoardFeatured {
  const BoardFeatured({required this.business, required this.rect, required this.tilt, required this.pin});

  final Business business;
  final Rect rect;
  final double tilt;

  /// Its one flame pin, centred, 10 below the top edge. No string: the featured card is not part of a group's
  /// row, and a string from it down to its group would have to cross its own words.
  final Offset pin;
}

/// The board's fixed sizes. Everything else is worked out from the board's width and the phone's text size.
abstract final class BoardMetrics {
  /// The frame's thickness on every side (shared with every board: CorkMetrics).
  static const double frame = CorkMetrics.frame;

  /// The bare cork between the frame and the content.
  static const double corkPadding = CorkMetrics.corkPadding;

  /// The outer corner of the board, and the inner corner of the frame.
  static const double outerRadius = CorkMetrics.outerRadius;

  /// The gap between the two columns of cards.
  static const double columnGap = 12;

  /// A card is this much taller than the text it holds: the clear band (28), the emblem (32), the gaps between
  /// the lines (34), the dotted rule (1), the least gap above the owner's name (10) and the bottom padding (14).
  static const double cardFixedHeight = 119;

  /// The text on the SMALLEST card, at the phone's normal text size: a one-line name 22, two lines of
  /// description 36, a one-line price 20, hours 16, owner 16. It grows with the phone's text-size setting.
  ///
  /// A card is never smaller than this, so the board looks even; it grows past it to show every word it holds
  /// (review round 2: cards cut "Walk-ins welcome…" while blank paper sat above the owner's name). The screen
  /// measures each card's words and hands the heights to [BoardLayout.compute].
  static const double cardTextHeight = 110;

  /// The gap between two rows of cards.
  static const double rowGap = 22;

  /// How much lower the right-hand card of a row hangs, so the row looks pinned by hand.
  static const double rightDrop = 14;

  /// The clear band: the top of every card, where no words go.
  static const double clearBand = 28;

  /// A card's pin is centred, with its middle this far below the top edge.
  static const double pinInset = CorkMetrics.pinInset;

  static const double pinSize = CorkMetrics.pinSize;

  /// The masthead: the paper at the very top that says what the board is.
  static const double mastheadTopGap = 18;
  static const double mastheadFixedHeight = 56;
  static const double mastheadTextHeight = 122;
  static const double mastheadTilt = -0.6 * math.pi / 180;

  /// The featured card's sizes (a wide card, landscape).
  static const double featuredTopGap = 24;
  static const double featuredFixedHeight = 64;
  static const double featuredTextHeight = 111;
  static const double featuredTilt = 0.5 * math.pi / 180;

  /// Bare cork above each group's label strip, the strip's height, and the gap to its first row of cards.
  static const double groupTopGap = 28;
  static const double labelHeight = 32;
  static const double labelToCards = 16;

  /// A label's pin sits this far in from the strip's left end (the strip leaves 28 of room there for it).
  static const double labelPinInset = 14;

  /// Bare cork under the last row.
  static const double bottomGap = 24;

  /// How far a string's pull point sits below its lower pin. The string's lowest point then hangs a few points
  /// below that pin: a gentle sag that stays inside the cards' clear bands.
  static const double threadSag = CorkMetrics.threadSag;

  /// How far along from a label's pin (0) towards the card's pin (1) the pull point of the label's string sits.
  /// A tenth of the way keeps the string steep where it leaves the strip, so it is below the strip's icon and
  /// words before it reaches them, even when the first card is a whole-width one (large text).
  static const double dropReach = CorkMetrics.dropReach;

  static const Size tapeFlame = CorkMetrics.tapeFlame;
  static const Size tapeWhite = CorkMetrics.tapeWhite;

  /// A card's tape is centred this far in from the card's outer side edge, and this far below its top edge:
  /// about half of it on the paper, half on the cork, the way tape holds a corner down.
  static const double tapeCornerInset = 12;
  static const double tapeCornerDrop = 8;

  /// The tilts a card can hang at, in degrees. Picked by seed.
  static const List<double> cardTiltsDegrees = <double>[-1.6, -0.8, -0.4, 0.6, 1.2, 1.6];

  /// Above this text size the board becomes one column, so the words on a card have room (spec 7).
  static const double oneColumnAbove = 1.3;

  /// The empty card shown when the board has nothing to pin up: 20 of padding all round and a 4 gap (44), then
  /// its title (25) and up to three lines of its sentence (60), which grow with the text size.
  static const double emptyCardFixedHeight = 44;
  static const double emptyCardTextHeight = 85;
}

/// Everything the screen needs to draw the board, worked out once.
class BoardLayout {
  const BoardLayout._({
    required this.size,
    required this.corkRect,
    required this.contentRect,
    required this.columns,
    required this.cardSize,
    required this.masthead,
    required this.featured,
    required this.groups,
    required this.cards,
    required this.pins,
    required this.tapes,
    required this.threads,
    required this.emptyCard,
  });

  /// The whole board, frame included. Its width is what was asked for; its height is what the content needs.
  final Size size;

  /// The cork inside the frame.
  final Rect corkRect;

  /// The part of the cork that holds content: the cork minus its padding.
  final Rect contentRect;

  final int columns;

  /// A card's width, and the smallest a card can be (a card with more words is taller: see [BoardCard.rect]).
  final Size cardSize;

  final Rect masthead;

  final BoardFeatured? featured;
  final List<BoardGroup> groups;
  final List<BoardCard> cards;

  /// Every pin on the board, one per piece of paper (the masthead, the featured card, each label, each card, or
  /// the card that says there is nothing to pin up).
  final List<BoardPin> pins;

  /// Every strip of tape (only ever across a card's outer top corner).
  final List<BoardTape> tapes;

  /// Every string. Each ties the pins of two different pieces of paper.
  final List<ThreadSpan> threads;

  /// The one white card shown when there is nothing to pin up (for example, Pinned with nothing pinned), or
  /// null when the board has businesses.
  final Rect? emptyCard;

  double get height => size.height;

  /// Works the whole board out.
  ///
  /// [businesses] are the ones the board shows, in the order they should hang (they are grouped by category
  /// here, in the category list's order; an empty category is left out). [featured] hangs at the top under the
  /// masthead, whether or not it is also in the list. [width] is the board's width, frame included (420 on the
  /// reference phone). [textScale] is the phone's text-size setting, 1 for normal.
  ///
  /// [cardHeight] says how tall a business's card must be to show all its words at [cardWidth] (the screen
  /// measures them, because only it knows the font). A card is that tall, or the smallest card size
  /// ([cardSize]) if that is more. Left out, every card is the smallest size.
  ///
  /// [pinnedIds] are the businesses the student pinned. Their card's one pin is flame instead of blue: that pin
  /// is how the board shows it (review round 3: a separate pushpin badge on the card read as a second pin).
  ///
  /// [featuredHeight] says how tall the featured card must be at [cardWidth] to show its words (the screen measures
  /// them: a long price takes a second line). The card is that tall, or its usual height if that is more.
  ///
  /// [desk] true lays the board out for a laptop (see the top of this file): columns by width, the masthead and the
  /// spotlight card side by side, and a board with little on it hung in its middle.
  static BoardLayout compute({
    required List<Business> businesses,
    required Business? featured,
    required double width,
    double textScale = 1,
    double Function(Business business, double cardWidth)? cardHeight,
    double Function(Business featured, double cardWidth)? featuredHeight,
    Set<String> pinnedIds = const <String>{},
    bool desk = false,
  }) {
    final double s = textScale;
    final double corkLeft = BoardMetrics.frame;
    final double contentLeft = BoardMetrics.frame + BoardMetrics.corkPadding;
    final double contentWidth = width - 2 * contentLeft;
    final int columns = desk
        ? CorkDeskMetrics.columns(contentWidth, textScale: s)
        : s > BoardMetrics.oneColumnAbove
            ? 1
            : 2;
    final double columnGap = desk ? CorkDeskMetrics.columnGap : BoardMetrics.columnGap;
    final double cardWidth = (contentWidth - (columns - 1) * columnGap) / columns;
    // The width of [n] columns side by side, gaps included.
    double across(int n) => n * cardWidth + (n - 1) * columnGap;
    // On a laptop the masthead shares the top row with the spotlight card, each lined up with the columns under it;
    // alone, it is two columns wide, never the whole board.
    final int mastheadColumns = !desk || columns == 1
        ? columns
        : featured == null
            ? math.min(2, columns)
            : CorkDeskMetrics.mastheadColumns(columns);
    final double mastheadHeight = BoardMetrics.mastheadFixedHeight + BoardMetrics.mastheadTextHeight * s;
    final bool sideBySide = desk && columns > 1 && featured != null;
    // The featured card's width is known before its height: beside the masthead on a laptop, the whole row otherwise.
    final double featuredWidth = sideBySide ? across(columns - mastheadColumns) : contentWidth;
    final double featuredTall = math.max(
      BoardMetrics.featuredFixedHeight + BoardMetrics.featuredTextHeight * s,
      featured == null || featuredHeight == null ? 0 : featuredHeight(featured, featuredWidth),
    );
    // A laptop's board with nothing to pin up: the masthead and the card that says so, half the top row each.
    final bool emptyBeside = desk && columns > 1 && featured == null && businesses.isEmpty;
    final double halfRow = (contentWidth - columnGap) / 2;
    final double emptyHeight = BoardMetrics.emptyCardFixedHeight + BoardMetrics.emptyCardTextHeight * s;
    final double smallestCard = BoardMetrics.cardFixedHeight + BoardMetrics.cardTextHeight * s;
    double heightOf(Business business) =>
        math.max(smallestCard, cardHeight == null ? 0 : cardHeight(business, cardWidth));

    final List<BoardPin> pins = <BoardPin>[];
    final List<BoardTape> tapes = <BoardTape>[];
    final List<ThreadSpan> threads = <ThreadSpan>[];

    // The masthead, held like every other piece of paper by ONE pin, flame, at the middle of its top edge, in the
    // 20 points above its words. (It had two strips of tape until review round 3: two of anything on one piece of
    // paper is what Benny asked to be rid of.)
    final double mastheadTop = BoardMetrics.frame + BoardMetrics.mastheadTopGap;
    final double mastheadWidth = !desk
        ? contentWidth
        : emptyBeside
            ? halfRow
            : across(mastheadColumns);
    final Rect masthead = Rect.fromLTWH(
      // Alone on a laptop's top row (no spotlight beside it), it hangs in the middle of the row.
      contentLeft + (desk && !sideBySide && !emptyBeside ? (contentWidth - mastheadWidth) / 2 : 0),
      mastheadTop,
      mastheadWidth,
      // Side by side, the two are one height, so the row under them starts level.
      sideBySide
          ? math.max(mastheadHeight, featuredTall)
          : emptyBeside
              ? math.max(mastheadHeight, emptyHeight)
              : mastheadHeight,
    );
    pins.add(
      BoardPin(
        at: _turned(Offset(masthead.center.dx, masthead.top + BoardMetrics.pinInset), masthead.center,
            BoardMetrics.mastheadTilt),
        kind: PinKind.flame,
        piece: BoardPiece.masthead,
      ),
    );
    double cursor = masthead.bottom;

    // The featured card: one wide card under the masthead, held by one pin at the middle of its top edge.
    BoardFeatured? featuredCard;
    if (featured != null) {
      final Rect rect = sideBySide
          ? Rect.fromLTWH(masthead.right + columnGap, masthead.top, featuredWidth, masthead.height)
          : Rect.fromLTWH(contentLeft, cursor + BoardMetrics.featuredTopGap, featuredWidth, featuredTall);
      final Offset pin =
          _turned(Offset(rect.center.dx, rect.top + BoardMetrics.pinInset), rect.center, BoardMetrics.featuredTilt);
      featuredCard = BoardFeatured(business: featured, rect: rect, tilt: BoardMetrics.featuredTilt, pin: pin);
      pins.add(BoardPin(at: pin, kind: PinKind.flame, piece: BoardPiece.featured));
      // No tape on the featured card: tape on its bottom corner sat on the owner's name in the simulator.
      cursor = rect.bottom;
    }

    // The groups: one per category that has a business, in the category list's order.
    final List<BoardGroup> groups = <BoardGroup>[];
    final List<BoardCard> cards = <BoardCard>[];
    int groupIndex = 0;
    final List<BusinessCategory> categories = categoriesOf(businesses);
    // A laptop's board with one category whose cards do not fill a row: the label and the cards hang in the middle.
    final double groupLeft = contentLeft +
        (desk && categories.length == 1 && businesses.length < columns
            ? (contentWidth - across(businesses.length)) / 2
            : 0);
    for (final BusinessCategory category in categories) {
      final List<Business> members = businesses.where((Business b) => b.category == category).toList();
      if (members.isEmpty) continue;

      final double labelTop = cursor + BoardMetrics.groupTopGap;
      final BoardPin labelPin = BoardPin(
        at: Offset(groupLeft + BoardMetrics.labelPinInset, labelTop + BoardMetrics.labelHeight / 2),
        kind: PinKind.flame,
        piece: BoardPiece.label(category),
      );
      groups.add(
        BoardGroup(
          category: category,
          count: members.length,
          labelTopLeft: Offset(groupLeft, labelTop),
          labelTilt: _degrees(groupIndex.isEven ? -1 : 1),
          labelPin: labelPin.at,
        ),
      );
      pins.add(labelPin);
      groupIndex++;

      final double cardsTop = labelTop + BoardMetrics.labelHeight + BoardMetrics.labelToCards;
      bool yellowUsed = false;
      double groupBottom = cardsTop;
      // Where the current row of cards starts. Cards in a row can differ in height, so the next row starts
      // under whichever of them reaches lower (keeping the right-hand card's drop).
      double rowTop = cardsTop;
      double nextRowTop = cardsTop;
      // The pin of the card before this one in the same row, if there is one.
      BoardPin? leftNeighbour;
      for (int i = 0; i < members.length; i++) {
        final Business business = members[i];
        final int column = i % columns;
        final int seed = fnv1a32(business.id);
        final double tilt = _degrees(BoardMetrics.cardTiltsDegrees[seed % BoardMetrics.cardTiltsDegrees.length]);

        // Paper: white 6 in 10, pale blue 3 in 10, sticky yellow 1 in 10, and never two yellows in a group.
        final int paperRoll = (seed >> 8) % 10;
        PaperKind paper = paperRoll < 6
            ? PaperKind.white
            : paperRoll < 9
                ? PaperKind.blue
                : PaperKind.yellow;
        if (paper == PaperKind.yellow) {
          if (yellowUsed) paper = PaperKind.white;
          yellowUsed = true;
        }

        if (column == 0) rowTop = nextRowTop;
        // Every second card of a row hangs a little lower (the right-hand one, on a phone's two columns).
        final double drop = column.isOdd ? BoardMetrics.rightDrop : 0;
        final Rect rect = Rect.fromLTWH(
          groupLeft + column * (cardWidth + columnGap),
          rowTop + drop,
          cardWidth,
          heightOf(business),
        );
        // The next row starts a row gap under this card (measured without the drop, which every row repeats), or
        // lower if another card of this row reaches further.
        nextRowTop = math.max(nextRowTop, rect.bottom - drop + BoardMetrics.rowGap);
        final Offset pin = _turned(Offset(rect.center.dx, rect.top + BoardMetrics.pinInset), rect.center, tilt);
        final bool taped = (seed >> 16) % 3 == 0;
        cards.add(BoardCard(business: business, rect: rect, tilt: tilt, paper: paper, pin: pin, taped: taped));
        final BoardPin cardPin = BoardPin(
          at: pin,
          kind: pinnedIds.contains(business.id) ? PinKind.flame : PinKind.blue,
          piece: BoardPiece.card(business),
        );
        pins.add(cardPin);

        // The strings: the label to the group's first card, and each card to the card beside it in its row.
        if (i == 0) threads.add(ThreadSpan.drop(labelPin, cardPin));
        if (column > 0 && leftNeighbour != null) threads.add(ThreadSpan.across(leftNeighbour, cardPin));
        leftNeighbour = column == columns - 1 ? null : cardPin;

        if (taped) {
          // The tape crosses the card's OUTER top corner: the top-left of a left-hand card, the top-right of a
          // right-hand one. That corner is inside the clear band, so the tape never covers a word (on a bottom
          // corner it sat on long owners' names). The strings run between the cards' middles, away from it. (With
          // more columns, on a laptop: the first card's left corner, every other card's right.)
          final bool leftCorner = columns >= 2 && column == 0;
          tapes.add(
            BoardTape(
              centre: _turned(
                Offset(leftCorner ? rect.left + BoardMetrics.tapeCornerInset : rect.right - BoardMetrics.tapeCornerInset,
                    rect.top + BoardMetrics.tapeCornerDrop),
                rect.center,
                tilt,
              ),
              kind: TapeKind.white,
              angle: _degrees(leftCorner ? -35 : 35) + tilt,
            ),
          );
        }
        if (rect.bottom > groupBottom) groupBottom = rect.bottom;
      }
      cursor = groupBottom;
    }

    // Nothing to pin up: one white card with a sentence on it, under the masthead (beside it on a laptop).
    Rect? emptyCard;
    if (groups.isEmpty) {
      emptyCard = emptyBeside
          ? Rect.fromLTWH(masthead.right + columnGap, masthead.top, halfRow, masthead.height)
          : Rect.fromLTWH(
              contentLeft,
              cursor + BoardMetrics.groupTopGap,
              desk ? across(math.min(2, columns)) : contentWidth,
              emptyHeight,
            );
      // Its one pin, flame like the other notes from the board itself, in the 20 points above its words.
      pins.add(
        BoardPin(
          at: _turned(Offset(emptyCard.center.dx, emptyCard.top + BoardMetrics.pinInset), emptyCard.center,
              BoardMetrics.mastheadTilt),
          kind: PinKind.flame,
          piece: BoardPiece.empty,
        ),
      );
      cursor = emptyCard.bottom;
    }

    final double height = cursor + BoardMetrics.bottomGap + BoardMetrics.corkPadding + BoardMetrics.frame;
    final Rect corkRect = Rect.fromLTRB(corkLeft, corkLeft, width - corkLeft, height - corkLeft);
    return BoardLayout._(
      size: Size(width, height),
      corkRect: corkRect,
      contentRect: corkRect.deflate(BoardMetrics.corkPadding),
      columns: columns,
      cardSize: Size(cardWidth, smallestCard),
      masthead: masthead,
      featured: featuredCard,
      groups: groups,
      cards: cards,
      pins: pins,
      tapes: tapes,
      threads: threads,
      emptyCard: emptyCard,
    );
  }
}

/// Degrees to radians, and a point turned with its piece of paper: the shared helpers in cork_pieces.dart.
double _degrees(double degrees) => degreesToRadians(degrees);

Offset _turned(Offset point, Offset centre, double angle) => turnedAbout(point, centre, angle);
