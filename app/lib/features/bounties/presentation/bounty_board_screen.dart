// The Bounties tab, the SRS's "Bounty Board" (SRS 2.2 and 3.7): the Looking For posts of the student's college,
// pinned to a corkboard as sticky notes, on the same blue wall as the Service Hub (SRS 2.2: hosted "on this corkboard
// environment"; the plan's section 2.2 puts the two boards side by side in the tab bar).
//
// Top to bottom: the shell's header (drawn by app_shell.dart), a glass strip of three chips (All · Items · Services),
// then the board: the masthead, the card with the board's one main button, "Post what you're looking for" (SRS 3.7:
// "an obvious indicator to press"), and a note for every open post, newest first. Tapping a note opens the post full
// screen (bounty_detail.dart), where another student can claim it and its owner can settle it.
//
// It imports neither listings nor businesses (AGENTS.md rule 7): the cork, pins, tape and paper are the shared
// drawing in core/widgets/corkboard/ (moved out of the Service Hub in slice 5 for this).
//
// IN THE STUDENTS' LAPTOP FRAME (core/router/student_frame.dart) the page is laid out for the room beside the rail,
// as the Service Hub is: the three chips are a line of their own under the page's name, drawn for a mouse; the board
// fills the room and hangs as many columns of notes as fit, with the masthead and the "post a request" card side by
// side at its top (bounty_board_layout.dart), the card's button as wide as its words. The same chips, notes and taps.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/corkboard/board_desk.dart';
import '../../../core/widgets/corkboard/cork_painters.dart';
import '../../../core/widgets/corkboard/cork_pieces.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/tab_page.dart';
import '../../auth/data/session.dart';
import '../data/bounties_providers.dart';
import '../data/bounty.dart';
import 'bounty_board_layout.dart';
import 'bounty_note.dart';

class BountyBoardScreen extends StatefulWidget {
  const BountyBoardScreen({super.key});

  @override
  State<BountyBoardScreen> createState() => _BountyBoardScreenState();
}

class _BountyBoardScreenState extends State<BountyBoardScreen> {
  /// The page's own scroll position, which the soft backing under the header follows.
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// The wash under the header and over the tab bar: always the wall's Lander blue, with the frame's side columns
  /// washed solid too, exactly as on the Service Hub.
  BackingGrounds _groundsAt(double _, double _) => (
        top: AppBoard.wallTop,
        bottom: AppBoard.wallBottom,
        edges: CorkMetrics.boardSideInset + CorkMetrics.frame,
      );

  @override
  Widget build(BuildContext context) {
    // The laptop's layout (see the top of this file).
    final bool desk = StudentDesk.of(context);
    return TabPage(
      scheme: GlassScheme.board,
      controller: _scroll,
      groundsAt: _groundsAt,
      secondRow: const BountyFilterStrip(),
      // The laptop's line under the page's name: the same chips. The board brings no phone margin there.
      deskUnder: desk ? const BountyFilterStrip() : null,
      deskInset: !desk,
      slivers: <Widget>[SliverToBoxAdapter(child: BountyCorkboard(desk: desk))],
    );
  }
}

/// The strip of chips under the header: All · Items · Services. One piece of glass, 44 tall, with flat chips inside;
/// the chosen chip is a solid white pill with blue words and a tick, so the choice never depends on colour alone (the
/// Service Hub strip's look).
class BountyFilterStrip extends ConsumerWidget {
  const BountyFilterStrip({super.key});

  static const double stripHeight = 44;
  static const double chipHeight = 36;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BountyFilter chosen = ref.watch(bountyFilterProvider);
    void choose(BountyFilter filter) {
      playHaptic(ref, Haptic.selection);
      ref.read(bountyFilterProvider.notifier).choose(filter);
    }

    // The laptop's bar: the same three chips with the same keys, each drawn for a mouse.
    if (StudentDesk.of(context)) {
      return BoardDeskChips(
        key: const Key('bounty-filter-bar'),
        children: <BoardDeskChip>[
          for (final BountyFilter filter in BountyFilter.values)
            BoardDeskChip(
              key: Key('bounty-chip-${filter.name}'),
              label: filter.label,
              icon: _iconOf(filter),
              selected: filter == chosen,
              onTap: () => choose(filter),
            ),
        ],
      );
    }
    return Center(
      child: LcmGlassSurface(
        tier: GlassTier.field,
        radius: lcmPillRadius,
        height: stripHeight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: AppType.chromeMaxTextScale,
          // At a large text size on a narrow phone the chips may be wider than it: the strip then scrolls sideways.
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (final BountyFilter filter in BountyFilter.values)
                  _Chip(
                    key: Key('bounty-chip-${filter.name}'),
                    label: filter.label,
                    icon: _iconOf(filter),
                    selected: filter == chosen,
                    height: chipHeight,
                    onTap: () => choose(filter),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// A chip's small icon: none for All.
  static IconData? _iconOf(BountyFilter filter) => switch (filter) {
        BountyFilter.all => null,
        BountyFilter.items => AppIcons.items,
        BountyFilter.services => AppIcons.services,
      };
}

/// A flat chip inside the strip. Off: white words on the glass. On: a solid white pill, blue words, a tick.
class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.height,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color words = selected ? AppColors.brandBlue : AppColors.white;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppMotion.press,
            curve: AppMotion.pressCurve,
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12 + AppSpace.s2),
            decoration: ShapeDecoration(
              color: selected ? AppColors.white : AppColors.transparent,
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (selected) ...<Widget>[
                  Icon(AppIcons.tick, size: AppSpace.s16, color: words),
                  const SizedBox(width: AppSpace.s4),
                ] else if (icon != null) ...<Widget>[
                  Icon(icon, size: AppSpace.s16, color: words),
                  const SizedBox(width: AppSpace.s4 + AppSpace.s2),
                ],
                Text(label, maxLines: 1, style: AppType.subheadStrong.copyWith(color: words)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The board: worked out by [BountyBoardLayout], drawn as a stack of positioned paper and painters, in the Service
/// Hub's layers: the frame and the cork; the paper; the tape; the strings' shadows and the strings; the pins.
class BountyCorkboard extends ConsumerWidget {
  const BountyCorkboard({this.desk = false, super.key});

  /// True in the students' laptop frame: columns by the room's width, and no phone margin round the board.
  final bool desk;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Bounty> bounties = ref.watch(boardBountiesProvider);
    final BountyFilter filter = ref.watch(bountyFilterProvider);
    final String? me = ref.watch(currentAccountProvider)?.id;
    final DateTime now = ref.watch(bountiesNowProvider);
    final double textScale = MediaQuery.textScalerOf(context).scale(1);

    return Padding(
      padding: desk
          ? EdgeInsets.zero
          : const EdgeInsets.fromLTRB(
              CorkMetrics.boardSideInset,
              CorkMetrics.boardTopGap,
              CorkMetrics.boardSideInset,
              0,
            ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final BountyBoardLayout layout = BountyBoardLayout.compute(
            bounties: bounties,
            width: constraints.maxWidth,
            textScale: textScale,
            noteHeight: (Bounty b, double noteWidth) => BountyNoteCard.heightFor(
              b,
              noteWidth: noteWidth,
              context: context,
              status: BountyNoteCard.statusWords(b, mine: b.ownerId == me),
            ),
            mastheadHeight: (double width) => BountyMasthead.heightFor(context, width),
            postHeight: desk ? null : (double width) => PostRequestCard.heightFor(context, width),
            mineId: me,
            desk: desk,
          );
          return SizedBox(
            key: const Key('bounty-board'),
            height: layout.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: CustomPaint(
                      painter: BoardSurfacePainter(corkRect: layout.corkRect, corkTile: CorkTexture.tile()),
                    ),
                  ),
                ),
                BountyMasthead(rect: layout.masthead),
                PostRequestCard(
                  rect: layout.postCard,
                  desk: desk,
                  onPost: () {
                    playHaptic(ref, Haptic.medium);
                    unawaited(context.push(RoutePaths.newBounty));
                  },
                ),
                for (final BountyNoteBox box in layout.notes)
                  BountyNoteCard(
                    box: box,
                    ago: postedAgo(box.bounty.postedAt, now),
                    mine: box.bounty.ownerId == me,
                    onTap: () {
                      playHaptic(ref, Haptic.light);
                      unawaited(context.push(RoutePaths.bounty(box.bounty.id)));
                    },
                  ),
                if (layout.emptyCard != null)
                  EmptyBountyCard(
                    rect: layout.emptyCard!,
                    title: switch (filter) {
                      BountyFilter.all => 'Nothing on the board yet',
                      BountyFilter.items => 'No requests for items',
                      BountyFilter.services => 'No requests for services',
                    },
                    message: 'When a student at your college needs something, their note goes up here. '
                        'Need something yourself? Post it above.',
                  ),
                for (final BoardTape tape in layout.tapes) TapeStrip(tape: tape),
                _painterLayer(ThreadPainter(threads: layout.threads, shadow: true)),
                _painterLayer(ThreadPainter(threads: layout.threads, shadow: false)),
                _painterLayer(PinPainter(pins: layout.pins)),
              ],
            ),
          );
        },
      ),
    );
  }

  /// A painter that covers the board, takes no taps and says nothing to a screen reader.
  Widget _painterLayer(CustomPainter painter) =>
      Positioned.fill(child: IgnorePointer(child: ExcludeSemantics(child: CustomPaint(painter: painter))));
}
