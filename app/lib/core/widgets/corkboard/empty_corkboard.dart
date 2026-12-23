// The corkboard's prepared EMPTY STATE: a board with nothing pinned to it except ONE note that says why.
//
// It is the same wall, the same white frame and the same cork the Service Hub and the Bounty Board draw
// (cork_painters.dart), and the note is the boards' own paper (paper_sheet.dart): white, cut corners, a paper
// shadow, hung a little off straight on one flame pushpin, in the masthead's type (a line of capitals, a title, a
// sentence). So a board with nothing to show still looks like the board it is, and not like an error page.
//
// Three pieces, smallest first:
// - PinnedNote: the paper and its one pin.
// - EmptyCorkboard: the framed cork with that one note on it.
// - EmptyCorkboardTab: a whole tab on the blue wall, the board filling the screen between the header and the tab bar.
//
// It sits beside the other shared cork pieces and imports no feature (AGENTS.md rule 7), so it knows nothing about
// services or requests: whoever shows it hands it the words. Its first use was the server build's "not connected
// yet" note on the Services and Bounties tabs; both boards are connected now (2026-12-15), so no page shows it today.
// It is kept, with its tests (test/core/empty_corkboard_test.dart), as the prepared way for a corkboard tab to show
// a board with nothing on it. ONLY the two corkboard tabs may use it: every other page has its own plain empty state
// (core/widgets/empty_state.dart).
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../glass/lcm_glass.dart';
import '../../theme/app_tokens.dart';
import '../tab_page.dart';
import 'cork_painters.dart';
import 'cork_pieces.dart';
import 'paper_sheet.dart';

/// The empty board's own sizes. The ones every board shares (the frame, the pin, the side inset) are in CorkMetrics.
abstract final class EmptyCorkMetrics {
  /// The note is never wider than a whole-width piece of paper on the reference phone (440 wide: 364). On a wide
  /// browser window it stays a note in the middle of the cork and does not stretch into a banner.
  static const double noteMaxWidth = 364;

  /// The note hangs at the tilt of the boards' mastheads and of their own "nothing to pin up" cards.
  static const double noteTilt = -0.6 * math.pi / 180;

  /// The clear band: the top of the note, which holds no words, only its pin (28, as on every card and note).
  static const double clearBand = 28;

  /// The least bare cork above the note (a masthead's gap from the frame) and below it (every board's bottom gap).
  static const double topGap = 18;
  static const double bottomGap = 24;

  /// Where the note hangs when the board is taller than the note needs: across the middle, and a little above the
  /// middle from top to bottom (0 would be dead centre, -1 the top). A single notice pinned dead centre looks as if
  /// it has slipped; a little higher is where a hand would pin it.
  static const Alignment noteAt = Alignment(0, -0.25);
}

/// One note pinned to the cork: white paper on one flame pin, with an optional line of capitals, a title and a
/// short message. As wide as it is allowed to be and as tall as its words, so nothing on it is ever cut.
class PinnedNote extends StatelessWidget {
  const PinnedNote({required this.title, required this.message, this.kicker, super.key});

  /// The small line of capitals above the title, as on a masthead: "THE SERVICES BOARD". Left out when null.
  final String? kicker;
  final String title;

  /// One or two plain sentences.
  final String message;

  @override
  Widget build(BuildContext context) {
    return PaperSheet(
      colour: AppBoard.paperWhite,
      tilt: EmptyCorkMetrics.noteTilt,
      // The pin is painted on the paper, so it turns with the paper and stays on the middle of its top edge.
      child: CustomPaint(
        foregroundPainter: const _NotePinPainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, EmptyCorkMetrics.clearBand, AppSpace.s20, AppSpace.s20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (kicker != null) ...<Widget>[
                Text(kicker!, style: AppType.kicker.copyWith(color: AppColors.brandBlue)),
                const SizedBox(height: AppSpace.s8),
              ],
              Semantics(header: true, child: Text(title, style: AppType.title3)),
              const SizedBox(height: AppSpace.s4 + AppSpace.s2),
              Text(message, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The note's one pin: flame, like every piece of paper the board itself puts up (a masthead, a label, the card
/// that says there is nothing to pin up), through the middle of the clear band.
class _NotePinPainter extends CustomPainter {
  const _NotePinPainter();

  @override
  void paint(Canvas canvas, Size size) => PinPainter.paintPin(
        canvas,
        BoardPin(at: Offset(size.width / 2, CorkMetrics.pinInset), kind: PinKind.flame, piece: 'note'),
      );

  @override
  bool shouldRepaint(_NotePinPainter old) => false;
}

/// The framed cork with nothing on it but one [PinnedNote]. It sits where a board sits (10 in from each side of
/// the screen, 12 under the header's soft edge) and is as tall as the note needs, or [minHeight] if that is more.
class EmptyCorkboard extends StatelessWidget {
  const EmptyCorkboard({required this.title, required this.message, this.kicker, this.minHeight = 0, super.key});

  final String? kicker;
  final String title;
  final String message;

  /// The least height of the board, frame included. A tab passes the room left on the screen, so the board fills it.
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    // The frame and the bare cork inside it, on each side of the note: where every board's content starts.
    const double side = CorkMetrics.frame + CorkMetrics.corkPadding;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CorkMetrics.boardSideInset,
        CorkMetrics.boardTopGap,
        CorkMetrics.boardSideInset,
        0,
      ),
      child: ConstrainedBox(
        key: const Key('corkboard-empty'),
        constraints: BoxConstraints(minHeight: minHeight),
        child: CustomPaint(
          painter: _FramedCorkPainter(corkTile: CorkTexture.tile()),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              side,
              CorkMetrics.frame + EmptyCorkMetrics.topGap,
              side,
              CorkMetrics.frame + CorkMetrics.corkPadding + EmptyCorkMetrics.bottomGap,
            ),
            // Align is exactly as tall as the note when the board has no height to spare, and places the note
            // by [EmptyCorkMetrics.noteAt] when it has.
            child: Align(
              alignment: EmptyCorkMetrics.noteAt,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: EmptyCorkMetrics.noteMaxWidth),
                child: PinnedNote(
                  key: const Key('corkboard-empty-note'),
                  kicker: kicker,
                  title: title,
                  message: message,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The boards' own surface (shadow on the wall, white frame, cork), for a board whose height is only known once
/// its note has been laid out: the cork is whatever the frame leaves of the size it is given.
class _FramedCorkPainter extends CustomPainter {
  const _FramedCorkPainter({required this.corkTile});

  final ui.Image? corkTile;

  @override
  void paint(Canvas canvas, Size size) => BoardSurfacePainter(
        corkRect: (Offset.zero & size).deflate(CorkMetrics.frame),
        corkTile: corkTile,
      ).paint(canvas, size);

  @override
  bool shouldRepaint(_FramedCorkPainter old) => old.corkTile != corkTile;
}

/// A whole corkboard TAB with nothing to show: the blue wall, and an [EmptyCorkboard] that fills the screen from
/// under the header to above the tab bar, so the whole frame is on show at once and there is nothing to scroll.
/// (With very large text the note can need more room than that; then the board grows and the page scrolls.)
///
/// It has no second row of chips: chips filter what is on a board, and nothing is.
class EmptyCorkboardTab extends StatelessWidget {
  const EmptyCorkboardTab({required this.title, required this.message, this.kicker, super.key});

  final String? kicker;
  final String title;
  final String message;

  /// The wash under the header and over the tab bar: the wall's blue, with the frame's side columns washed solid
  /// too, exactly as on the Service Hub and the Bounty Board. It matters only once the board has grown past the
  /// screen and slides under a bar.
  static BackingGrounds _wall(double _, double _) => (
        top: AppBoard.wallTop,
        bottom: AppBoard.wallBottom,
        edges: CorkMetrics.boardSideInset + CorkMetrics.frame,
      );

  @override
  Widget build(BuildContext context) {
    // The room TabPage leaves between its space for the header and its space for the tab bar.
    final double room = MediaQuery.sizeOf(context).height -
        TabPage.contentTop(context, hasSecondRow: false) -
        TabPage.contentBottom(context);
    return TabPage(
      // The board scheme: this page sits on the Lander-blue wall, so its glass is blue and its labels are white.
      scheme: GlassScheme.board,
      groundsAt: _wall,
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: EmptyCorkboard(
            kicker: kicker,
            title: title,
            message: message,
            minHeight: math.max(0, room - CorkMetrics.boardTopGap),
          ),
        ),
      ],
    );
  }
}
