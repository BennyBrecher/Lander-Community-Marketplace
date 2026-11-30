// Unit tests for the corkboard's layout arithmetic (board_layout.dart): the sums the spec gives, the pin and string
// rule (one pin per piece of paper; a string always ties two different pieces; never a string to nowhere), the
// clear band rule (a string never crosses a word), and what changes at a large text size. No widgets are built here.
import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/demo_businesses.dart';
import 'package:lcm/features/businesses/presentation/board_layout.dart';

/// The reference phone: a 440-wide screen, the board 10 in from each side.
const double boardWidth = 420;

/// The businesses on the Lander board: the 24 approved demo businesses. (Since slice 3 the demo data also holds one
/// service waiting for review per college and two at the made-up Sample College, which the board never shows.)
final List<Business> landerBoard = demoBusinesses
    .where((Business b) => b.tenantId == landerCollegeId && b.status == BusinessStatus.available)
    .toList(growable: false);

Business get mostVouched => landerBoard.reduce((Business a, Business b) => b.vouchCount > a.vouchCount ? b : a);

BoardLayout fullBoard({double textScale = 1}) =>
    BoardLayout.compute(businesses: landerBoard, featured: mostVouched, width: boardWidth, textScale: textScale);

/// The same boards with every card as tall as the words it holds would make it on the phone: here each card is
/// given its own height (the smallest card plus 0 to 59, by its id), so rows start under their taller card.
double variedHeight(Business b, double cardWidth) =>
    BoardMetrics.cardFixedHeight + BoardMetrics.cardTextHeight + (b.id.codeUnits.last * 7) % 60;

/// The businesses the student has pinned, on the boards that have any (by the board's name below). Every card on a
/// "Pinned" board is a pinned business; "all, two pinned" is the whole board with two of them pinned.
final Map<String, Set<String>> pinnedOnBoard = <String, Set<String>>{
  'pinned: one': <String>{landerBoard[1].id},
  'pinned: two': <String>{landerBoard[8].id, landerBoard[16].id},
  'all, two pinned': <String>{landerBoard[1].id, landerBoard[16].id},
};

/// Every board the pin and string rules are checked on: the whole board at three text sizes, with even and uneven
/// cards, without the featured card, with two businesses pinned, each category on its own (what a category chip
/// shows), and a few "Pinned" boards (none, one, two from different categories).
List<(String, BoardLayout)> boardsToCheck() {
  BoardLayout board(
    List<Business> businesses, {
    Business? featured,
    double textScale = 1,
    bool varied = false,
    String? pinnedFrom,
  }) =>
      BoardLayout.compute(
        businesses: businesses,
        featured: featured,
        width: boardWidth,
        textScale: textScale,
        cardHeight: varied ? variedHeight : null,
        pinnedIds: pinnedOnBoard[pinnedFrom] ?? const <String>{},
      );
  return <(String, BoardLayout)>[
    for (final double scale in <double>[1, 1.3, 2]) ...<(String, BoardLayout)>[
      ('all at $scale', board(landerBoard, featured: mostVouched, textScale: scale)),
      ('all at $scale, uneven cards', board(landerBoard, featured: mostVouched, textScale: scale, varied: true)),
    ],
    ('all, no featured card', board(landerBoard)),
    ('all, two pinned', board(landerBoard, featured: mostVouched, pinnedFrom: 'all, two pinned')),
    for (final BusinessCategory c in BusinessCategory.values)
      (
        'only ${c.label}',
        board(landerBoard.where((Business b) => b.category == c).toList(), featured: mostVouched, varied: true),
      ),
    ('pinned: none', board(const <Business>[])),
    ('pinned: one', board(<Business>[landerBoard[1]], featured: landerBoard[1], pinnedFrom: 'pinned: one')),
    (
      'pinned: two',
      board(
        <Business>[landerBoard[8], landerBoard[16]],
        featured: landerBoard[8],
        varied: true,
        pinnedFrom: 'pinned: two',
      ),
    ),
  ];
}

/// The pin that holds [piece].
BoardPin pinOf(BoardLayout layout, String piece) => layout.pins.singleWhere((BoardPin p) => p.piece == piece);

/// Where [point] ends up when turned by [angle] about [centre] (the same sum the board uses for a tilted card).
Offset turned(Offset point, Offset centre, double angle) {
  final Offset d = point - centre;
  return centre + Offset(d.dx * math.cos(angle) - d.dy * math.sin(angle), d.dx * math.sin(angle) + d.dy * math.cos(angle));
}

void main() {
  test('the frame, the cork and the two columns are where spec 4.8 puts them', () {
    final BoardLayout layout = fullBoard();
    expect(layout.size.width, boardWidth);
    // Cork x 24 to 416 on the screen = 14 to 406 on the board; content 364 wide, two columns of 176, 12 apart.
    expect(layout.corkRect.left, 14);
    expect(layout.corkRect.right, 406);
    expect(layout.contentRect.left, 28);
    expect(layout.contentRect.width, 364);
    expect(layout.columns, 2);
    expect(layout.cardSize.width, 176);
    expect(layout.cardSize.height, BoardMetrics.cardFixedHeight + BoardMetrics.cardTextHeight);
    // The masthead sits 18 below the cork's top and spans the content.
    expect(layout.masthead.top, 14 + 18);
    expect(layout.masthead.left, 28);
    expect(layout.masthead.width, 364);
    // The board ends 24 of bare cork, the padding and the bottom rail after the last card.
    final double lastBottom = layout.cards.map((BoardCard c) => c.rect.bottom).reduce((double a, double b) => a > b ? a : b);
    expect(layout.height, lastBottom + 24 + 14 + 14);
  });

  test('every business hangs exactly once, under its own category, in the category list order', () {
    final BoardLayout layout = fullBoard();
    expect(layout.cards.length, landerBoard.length);
    expect(layout.cards.map((BoardCard c) => c.business.id).toSet().length, landerBoard.length);
    final List<BusinessCategory> present = <BusinessCategory>{for (final Business b in landerBoard) b.category}.toList();
    expect(layout.groups.map((BoardGroup g) => g.category).toList(), present);
    for (final BoardGroup group in layout.groups) {
      expect(group.count, landerBoard.where((Business b) => b.category == group.category).length);
    }
    // Every card of a group is below that group's label and above the next group's label.
    for (int g = 0; g < layout.groups.length; g++) {
      final BoardGroup group = layout.groups[g];
      final double nextLabel = g + 1 < layout.groups.length ? layout.groups[g + 1].labelTopLeft.dy : double.infinity;
      for (final BoardCard card in layout.cards.where((BoardCard c) => c.business.category == group.category)) {
        expect(card.rect.top, greaterThan(group.labelTopLeft.dy + BoardMetrics.labelHeight));
        expect(card.rect.bottom, lessThan(nextLabel));
      }
    }
  });

  test('rows: the right-hand card hangs 14 lower, rows are one card plus 22 apart, an odd card is alone on the left', () {
    final BoardLayout layout = fullBoard();
    final List<BoardCard> barbers = layout.cards.where((BoardCard c) => c.business.category == BusinessCategory.barbers).toList();
    expect(barbers.length, 4);
    expect(barbers[0].rect.left, 28);
    expect(barbers[1].rect.left, 28 + 176 + 12);
    expect(barbers[1].rect.top - barbers[0].rect.top, BoardMetrics.rightDrop);
    expect(barbers[2].rect.top - barbers[0].rect.top, layout.cardSize.height + BoardMetrics.rowGap);
    // Book binding has three: the third is alone, on the left.
    final List<BoardCard> binding = layout.cards.where((BoardCard c) => c.business.category == BusinessCategory.bookBinding).toList();
    expect(binding.length, 3);
    expect(binding[2].rect.left, 28);
  });

  test('a card\'s pin is on its top edge, centred, 10 down, and turned with the card', () {
    final BoardLayout layout = fullBoard();
    for (final BoardCard card in layout.cards) {
      // Before the tilt the pin is at (centre x, top + 10). The card turns about its middle, so the pin swings
      // sideways by (its distance from the middle) x sin(tilt): about 3.4 points for the steepest tilt
      // (1.6 degrees) on a card whose pin sits 120 above its middle. Under 4 is the check.
      final Offset straight = Offset(card.rect.center.dx, card.rect.top + BoardMetrics.pinInset);
      expect((card.pin - straight).distance, lessThan(4));
      expect(card.tilt.abs(), lessThan(2 * 3.1416 / 180));
      expect(card.tilt, isNot(0));
    }
  });

  test('seeded looks never change: the same id gives the same tilt, paper and tape every time', () {
    final BoardLayout a = fullBoard();
    final BoardLayout b = fullBoard();
    for (int i = 0; i < a.cards.length; i++) {
      expect(a.cards[i].tilt, b.cards[i].tilt);
      expect(a.cards[i].paper, b.cards[i].paper);
      expect(a.cards[i].taped, b.cards[i].taped);
    }
    // All three papers and at least one strip of tape appear across 24 businesses.
    expect(a.cards.map((BoardCard c) => c.paper).toSet(), PaperKind.values.toSet());
    expect(a.cards.any((BoardCard c) => c.taped), isTrue);
  });

  test('each demo business keeps the tilt, paper and tape it hangs with on the iPhone today', () {
    // Written down from the board BEFORE the seed recipe moved to core/util/seed.dart (2026-09-30). If the recipe
    // ever changes, this test fails instead of the phone's corkboard quietly re-hanging every card.
    // Each entry: the tilt in degrees, the paper, and "taped" when a strip of tape crosses the card.
    const Map<String, String> hungToday = <String, String>{
      'b01': '1.2 blue', 'b02': '1.6 blue', 'b03': '-1.6 white taped', 'b04': '-0.8 white',
      'b05': '-0.4 blue', 'b06': '0.6 blue taped', 'b07': '1.2 white', 'b08': '1.6 white',
      'b09': '-1.6 white taped', 'b10': '-1.6 white', 'b11': '1.6 white', 'b12': '1.2 yellow taped',
      'b13': '0.6 blue', 'b14': '1.2 white taped', 'b15': '0.6 white', 'b16': '-0.4 yellow',
      'b17': '-0.8 blue taped', 'b18': '-0.4 white', 'b19': '-0.8 white taped', 'b20': '0.6 white',
      'b21': '1.2 white', 'b22': '-0.8 blue', 'b23': '-0.4 yellow taped', 'b24': '-0.8 white',
    };
    // A card stores its tilt in radians; turn it back into the degrees of the list it was picked from.
    String look(BoardCard c) {
      final double degrees = BoardMetrics.cardTiltsDegrees
          .firstWhere((double d) => (d * math.pi / 180 - c.tilt).abs() < 1e-9);
      return '$degrees ${c.paper.name}${c.taped ? ' taped' : ''}';
    }

    final BoardLayout layout = fullBoard();
    expect(<String, String>{for (final BoardCard c in layout.cards) c.business.id: look(c)}, hungToday);
  });

  test('never two yellow cards in one group', () {
    final BoardLayout layout = fullBoard();
    for (final BoardGroup group in layout.groups) {
      final int yellows = layout.cards
          .where((BoardCard c) => c.business.category == group.category && c.paper == PaperKind.yellow)
          .length;
      expect(yellows, lessThanOrEqualTo(1));
    }
  });

  test('every piece of paper has exactly ONE pin: blue on each card (flame when that business is pinned), flame on '
      'the masthead, each label, the featured card and the "nothing pinned" card; no tape but on a card\'s corner', () {
    for (final (String name, BoardLayout layout) in boardsToCheck()) {
      final List<String> pinned = <String>[for (final BoardPin p in layout.pins) p.piece];
      // No piece has two pins...
      expect(pinned.toSet().length, pinned.length, reason: '$name: a piece has two pins');
      // ...and every piece has one: the masthead, every card, every label, the featured card.
      expect(pinned.toSet(), <String>{
        BoardPiece.masthead,
        for (final BoardCard c in layout.cards) BoardPiece.card(c.business),
        for (final BoardGroup g in layout.groups) BoardPiece.label(g.category),
        if (layout.featured != null) BoardPiece.featured,
        if (layout.emptyCard != null) BoardPiece.empty,
      }, reason: name);
      final Set<String> pinnedCards = <String>{
        for (final String id in pinnedOnBoard[name] ?? const <String>{}) 'card:$id',
      };
      for (final BoardPin pin in layout.pins) {
        final bool blue = pin.piece.startsWith('card:') && !pinnedCards.contains(pin.piece);
        expect(pin.kind, blue ? PinKind.blue : PinKind.flame, reason: '$name: ${pin.piece}');
      }
      // The masthead's pin is at the middle of its top edge (moved a point or two by the paper's small tilt),
      // above its words (they start 20 down).
      final BoardPin masthead = pinOf(layout, BoardPiece.masthead);
      expect((masthead.at - Offset(layout.masthead.center.dx, layout.masthead.top + BoardMetrics.pinInset)).distance,
          lessThan(2), reason: name);
      expect(masthead.at.dy + BoardMetrics.pinSize / 2, lessThan(layout.masthead.top + 20), reason: name);
      // Tape only ever crosses a card's corner: one strip per taped card, none on the masthead.
      expect(layout.tapes.length, layout.cards.where((BoardCard c) => c.taped).length, reason: name);
      for (final BoardTape tape in layout.tapes) {
        expect(layout.masthead.contains(tape.centre), isFalse, reason: '$name: tape on the masthead');
      }
      // Each pin is where its piece says it is.
      for (final BoardCard card in layout.cards) {
        expect(pinOf(layout, BoardPiece.card(card.business)).at, card.pin);
      }
      for (final BoardGroup group in layout.groups) {
        expect(pinOf(layout, BoardPiece.label(group.category)).at, group.labelPin);
      }
      if (layout.featured != null) expect(pinOf(layout, BoardPiece.featured).at, layout.featured!.pin);
    }
  });

  test('every string ties two DIFFERENT pieces of paper, and both of its ends are pins on the board', () {
    for (final (String name, BoardLayout layout) in boardsToCheck()) {
      for (final ThreadSpan span in layout.threads) {
        expect(span.from.piece, isNot(span.to.piece), reason: '$name: a string starts and ends on ${span.from.piece}');
        // No string to nowhere: both ends are pins the board draws.
        expect(layout.pins, contains(span.from), reason: '$name: a loose end at ${span.from.at}');
        expect(layout.pins, contains(span.to), reason: '$name: a loose end at ${span.to.at}');
      }
    }
  });

  test('the strings mean one thing: each label is tied to its group\'s first card, and each card to the card beside '
      'it in its row, so a string only ever joins one category', () {
    for (final (String name, BoardLayout layout) in boardsToCheck()) {
      final Set<String> expected = <String>{};
      for (final BoardGroup group in layout.groups) {
        final List<BoardCard> members =
            layout.cards.where((BoardCard c) => c.business.category == group.category).toList();
        expected.add('${BoardPiece.label(group.category)} -> ${BoardPiece.card(members.first.business)}');
        for (int i = 1; i < members.length; i++) {
          // Two cards are side by side when they share a row: the second is in a column to the right of the first.
          final bool sameRow = i % layout.columns != 0;
          if (sameRow) {
            expected.add('${BoardPiece.card(members[i - 1].business)} -> ${BoardPiece.card(members[i].business)}');
          }
        }
      }
      final List<String> drawn = <String>[for (final ThreadSpan s in layout.threads) '${s.from.piece} -> ${s.to.piece}'];
      expect(drawn.toSet(), expected, reason: name);
      expect(drawn.length, expected.length, reason: '$name: a string is drawn twice');
    }
  });

  test('a group of one card has one string, label to card; the third card of three has none; an empty board and the '
      'featured card have none', () {
    final Business deli = landerBoard.firstWhere((Business b) => b.category == BusinessCategory.food);
    final BoardLayout one = BoardLayout.compute(businesses: <Business>[deli], featured: deli, width: boardWidth);
    expect(one.threads.length, 1);
    expect(one.threads.single.from.piece, BoardPiece.label(BusinessCategory.food));
    expect(one.threads.single.to.piece, BoardPiece.card(deli));
    // The featured card (here the same business) has its pin and no string.
    expect(one.threads.any((ThreadSpan s) => s.from.piece == BoardPiece.featured || s.to.piece == BoardPiece.featured),
        isFalse);

    final List<Business> binding =
        landerBoard.where((Business b) => b.category == BusinessCategory.bookBinding).toList();
    expect(binding.length, 3);
    final BoardLayout three = BoardLayout.compute(businesses: binding, featured: null, width: boardWidth);
    expect(three.threads.length, 2);
    final String third = BoardPiece.card(binding[2]);
    expect(three.threads.any((ThreadSpan s) => s.from.piece == third || s.to.piece == third), isFalse);
    expect(three.pins.where((BoardPin p) => p.piece == third).length, 1);

    final BoardLayout empty = BoardLayout.compute(businesses: const <Business>[], featured: null, width: boardWidth);
    expect(empty.threads, isEmpty);
    // Only the masthead and the card saying there is nothing to pin up, each on its own pin.
    expect(<String>{for (final BoardPin p in empty.pins) p.piece}, <String>{BoardPiece.masthead, BoardPiece.empty});
  });

  test('every string sags below its pins and never crosses a word: on a card it stays in the clear band, it passes '
      'under a label\'s icon and words, and it never touches the featured card or the masthead', () {
    // Half the string's width (2.4), so the whole string, not just its middle line, is checked.
    const double halfString = 1.2;
    for (final (String name, BoardLayout layout) in boardsToCheck()) {
      for (final ThreadSpan span in layout.threads) {
        final String which = '$name: the string ${span.from.piece} -> ${span.to.piece}';
        double lowest = -double.infinity;
        for (double t = 0; t <= 1.0001; t += 0.01) {
          final Offset at = span.at(t);
          lowest = math.max(lowest, at.dy);
          for (final BoardCard card in layout.cards) {
            // Where the point is on the card itself, as if the card hung straight.
            final Offset onCard = turned(at, card.rect.center, -card.tilt);
            if (card.rect.inflate(halfString).contains(onCard)) {
              expect(onCard.dy + halfString, lessThanOrEqualTo(card.rect.top + BoardMetrics.clearBand),
                  reason: '$which crosses words on ${card.business.name} at $at');
            }
          }
          for (final BoardGroup group in layout.groups) {
            // The strip's icon and words: from 28 in (where the icon starts) to its right end, 5 to 27 down (the
            // largest words the strip allows). Grown by 2 all round for the strip's 1-degree tilt.
            final Rect words = Rect.fromLTRB(group.labelTopLeft.dx + 28, group.labelTopLeft.dy + 5,
                    layout.contentRect.right, group.labelTopLeft.dy + 27)
                .inflate(2 + halfString);
            expect(words.contains(at), isFalse, reason: '$which crosses the ${group.category.label} strip at $at');
          }
          if (layout.featured != null) {
            final Offset onFeatured = turned(at, layout.featured!.rect.center, -layout.featured!.tilt);
            expect(layout.featured!.rect.inflate(halfString).contains(onFeatured), isFalse, reason: which);
          }
          expect(layout.masthead.inflate(halfString).contains(at), isFalse, reason: which);
        }
        // It sags: somewhere along it, it hangs lower than both of its pins.
        expect(lowest, greaterThan(math.max(span.from.at.dy, span.to.at.dy)), reason: '$which does not sag');
      }
    }
  });

  test('the featured business hangs under the masthead, full width, held by one flame pin at the middle of its top '
      'edge, with no string', () {
    final BoardLayout layout = fullBoard();
    final BoardFeatured featured = layout.featured!;
    expect(featured.business, mostVouched);
    expect(featured.rect.top, layout.masthead.bottom + BoardMetrics.featuredTopGap);
    expect(featured.rect.width, 364);
    // Turned with the card's half-degree tilt, the pin moves under a point from the straight card's top middle.
    expect((featured.pin - Offset(featured.rect.center.dx, featured.rect.top + BoardMetrics.pinInset)).distance,
        lessThan(1));
    expect(layout.pins.where((BoardPin p) => p.piece == BoardPiece.featured).single.kind, PinKind.flame);
    // The first group starts 28 of bare cork below it.
    expect(layout.groups.first.labelTopLeft.dy, featured.rect.bottom + BoardMetrics.groupTopGap);
  });

  test('without a featured business the first group follows the masthead', () {
    final BoardLayout layout = BoardLayout.compute(businesses: landerBoard, featured: null, width: boardWidth);
    expect(layout.featured, isNull);
    expect(layout.groups.first.labelTopLeft.dy, layout.masthead.bottom + BoardMetrics.groupTopGap);
  });

  test('an empty board shows one card saying so, and no groups', () {
    final BoardLayout layout = BoardLayout.compute(businesses: const <Business>[], featured: mostVouched, width: boardWidth);
    expect(layout.groups, isEmpty);
    expect(layout.cards, isEmpty);
    expect(layout.emptyCard, isNotNull);
    expect(layout.emptyCard!.top, layout.featured!.rect.bottom + BoardMetrics.groupTopGap);
    expect(layout.height, layout.emptyCard!.bottom + 24 + 14 + 14);
  });

  test('a filtered board holds only that category, and closes up: no gap where the others were', () {
    final List<Business> food = landerBoard.where((Business b) => b.category == BusinessCategory.food).toList();
    final BoardLayout layout = BoardLayout.compute(businesses: food, featured: mostVouched, width: boardWidth);
    expect(layout.groups.length, 1);
    expect(layout.groups.single.category, BusinessCategory.food);
    expect(layout.cards.length, 4);
    expect(layout.groups.single.labelTopLeft.dy, layout.featured!.rect.bottom + BoardMetrics.groupTopGap);
  });

  test('above 130 % text size the board is one column and every card grows with the text', () {
    final BoardLayout big = fullBoard(textScale: 2);
    expect(big.columns, 1);
    expect(big.cardSize.width, 364);
    expect(big.cardSize.height, BoardMetrics.cardFixedHeight + BoardMetrics.cardTextHeight * 2);
    for (final BoardCard card in big.cards) {
      expect(card.rect.left, 28);
    }
    expect(big.height, greaterThan(fullBoard().height));
    // 130 % itself still has two columns.
    expect(fullBoard(textScale: 1.3).columns, 2);
  });

  test('every pin and tape sits inside the cork', () {
    final BoardLayout layout = fullBoard();
    final Rect cork = layout.corkRect;
    for (final BoardPin pin in layout.pins) {
      expect(cork.contains(pin.at), isTrue, reason: 'pin at ${pin.at}');
    }
    for (final BoardTape tape in layout.tapes) {
      expect(cork.inflate(4).contains(tape.centre), isTrue, reason: 'tape at ${tape.centre}');
    }
  });
}
