// Unit tests for the Bounty Board's arithmetic (bounty_board_layout.dart): one pin per piece of paper, strings only
// between two notes side by side, notes never overlapping, the student's own notes on a flame pin, one column at large
// text, and the empty card when there is nothing to pin up. The same rules the Service Hub's board_layout_test checks.
import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/widgets/corkboard/cork_pieces.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/demo_bounties.dart';
import 'package:lcm/features/bounties/presentation/bounty_board_layout.dart';

/// The six Lander demo posts, as the board hangs them.
final List<Bounty> lander =
    demoBounties(DateTime(2026, 9, 29, 12)).where((Bounty b) => b.tenantId == 'lander').toList();

void main() {
  test('one pin per piece: the masthead, the post card and every note; strings only between notes in the same row',
      () {
    final BountyBoardLayout layout = BountyBoardLayout.compute(bounties: lander, width: 420);
    final List<String> pieces = <String>[for (final BoardPin p in layout.pins) p.piece];
    expect(pieces.toSet(), hasLength(pieces.length), reason: 'never two pins on one piece');
    expect(pieces, containsAll(<String>[BountyPiece.masthead, BountyPiece.post]));
    for (final Bounty b in lander) {
      expect(pieces, contains(BountyPiece.note(b)));
    }
    // Six notes in two columns: three rows, one string each, from the left note to the right one.
    expect(layout.columns, 2);
    expect(layout.threads, hasLength(3));
    for (final ThreadSpan span in layout.threads) {
      expect(span.from.piece, startsWith('note:'));
      expect(span.to.piece, startsWith('note:'));
      expect(span.from.at.dx, lessThan(span.to.at.dx));
    }
    expect(layout.emptyCard, isNull);
  });

  test('notes never overlap, the post card sits under the masthead, and everything fits inside the cork', () {
    final BountyBoardLayout layout = BountyBoardLayout.compute(bounties: lander, width: 420);
    expect(layout.postCard.top, greaterThan(layout.masthead.bottom));
    for (int i = 0; i < layout.notes.length; i++) {
      final Rect a = layout.notes[i].rect;
      expect(a.top, greaterThan(layout.postCard.bottom));
      expect(layout.corkRect.contains(a.topLeft) && layout.corkRect.contains(a.bottomRight), isTrue);
      for (int j = i + 1; j < layout.notes.length; j++) {
        final String pair = '${layout.notes[i].bounty.id} and ${layout.notes[j].bounty.id}';
        expect(a.overlaps(layout.notes[j].rect), isFalse, reason: pair);
      }
    }
  });

  test("the student's own notes hang on a flame pin, everyone else's on a blue one", () {
    final BountyBoardLayout layout = BountyBoardLayout.compute(bounties: lander, width: 420, mineId: 's6');
    for (final BoardPin pin in layout.pins.where((BoardPin p) => p.piece.startsWith('note:'))) {
      expect(pin.kind, pin.piece == 'note:lf-3' ? PinKind.flame : PinKind.blue, reason: pin.piece);
    }
  });

  test('above 130 % text the board is one column with no strings; a note is never shorter than the smallest', () {
    final BountyBoardLayout large = BountyBoardLayout.compute(bounties: lander, width: 420, textScale: 2);
    expect(large.columns, 1);
    expect(large.threads, isEmpty);
    final BountyBoardLayout measured =
        BountyBoardLayout.compute(bounties: lander, width: 420, noteHeight: (Bounty b, double w) => 10);
    for (final BountyNoteBox box in measured.notes) {
      expect(box.rect.height, BountyBoardMetrics.noteFixedHeight + BountyBoardMetrics.noteTextHeight);
    }
  });

  test('nothing to pin up: one white card with its own pin', () {
    final BountyBoardLayout empty = BountyBoardLayout.compute(bounties: const <Bounty>[], width: 420);
    expect(empty.emptyCard, isNotNull);
    expect(<String>{for (final BoardPin p in empty.pins) p.piece},
        <String>{BountyPiece.masthead, BountyPiece.post, BountyPiece.empty});
  });
}
