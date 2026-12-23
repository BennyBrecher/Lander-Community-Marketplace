// The Bounties tab, the SRS's "Bounty Board" (SRS 2.2 and 3.7): the Looking For posts of the student's college,
// pinned to a corkboard as sticky notes, on the same blue wall as the Service Hub (SRS 2.2: hosted "on this corkboard
// environment"; the plan's section 2.2 puts the two boards side by side in the tab bar).
//
// Top to bottom: the shell's header (drawn by app_shell.dart), a glass strip of four chips (All · Items · Services ·
// Meals),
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
//
// MEALS (2026-12-20): students' asks for a meal and their trade posts hang on the board too, as notes tagged MEAL or
// TRADE with no price. They are the meals' (features/listings/meals/), which this folder may not import: the router
// hands the board them as notes ([BountyBoardScreen.mealNotes]) and answers a tap on one ([BountyBoardScreen.
// onMealNote]: "Give my meal", "Trade", or the owner's "Delete"). The Meals chip shows them alone.
//
// The server build (features/bounties/data/server_bounties.dart): the notes are the server's open requests for the
// chip chosen. Until the first answer the card on the cork says the requests are on their way; when they did not
// load, a quiet note above the board says so, with "Try again" ([BountiesNotLoadedNote]), as on the Service Hub.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/corkboard/board_desk.dart';
import '../../../core/widgets/corkboard/cork_painters.dart';
import '../../../core/widgets/corkboard/cork_pieces.dart';
import '../../../core/widgets/corkboard/post_card.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/tab_page.dart';
import '../../auth/data/session.dart';
import '../data/bounties_providers.dart';
import '../data/bounty.dart';
import '../data/server_bounties.dart';
import 'bounty_board_layout.dart';
import 'bounty_note.dart';
import 'bounty_server_parts.dart';

/// The meals' notes for the board, as the router builds them (each a [Bounty] with its meal tag): asks and trade posts
/// that are up now. Called while the board builds, so it may watch what it reads.
typedef MealBoardNotes = List<Bounty> Function(WidgetRef ref);

/// A tap on a meals' note.
typedef MealNoteTap = void Function(BuildContext context, WidgetRef ref, Bounty note);

class BountyBoardScreen extends ConsumerStatefulWidget {
  const BountyBoardScreen({this.mealNotes, this.onMealNote, super.key});

  final MealBoardNotes? mealNotes;
  final MealNoteTap? onMealNote;

  @override
  ConsumerState<BountyBoardScreen> createState() => _BountyBoardScreenState();
}

class _BountyBoardScreenState extends ConsumerState<BountyBoardScreen> {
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
    // The server build: why the board's last fetch did not get through, or null. (The practice copy fetches nothing.)
    final Failed? failure =
        usesServer ? ref.watch(serverBountyBoardProvider.select((BountyListState s) => s.failure)) : null;
    void tryAgain() {
      playHaptic(ref, Haptic.selection);
      unawaited(ref.read(serverBountyBoardProvider.notifier).refresh());
    }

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
      // The laptop's door to the form, where Home's is.
      deskActions: <Widget>[
        DeskButton(
          key: const Key('shell-post'),
          label: postRequestWords,
          icon: AppIcons.add,
          kind: DeskButtonKind.onBoard,
          onTap: () {
            playHaptic(ref, Haptic.selection);
            unawaited(context.push(RoutePaths.newBounty));
          },
        ),
      ],
      slivers: <Widget>[
        if (failure != null)
          SliverToBoxAdapter(child: BountiesNotLoadedNote(failure: failure, onRetry: tryAgain, desk: desk)),
        SliverToBoxAdapter(
          child: BountyCorkboard(desk: desk, mealNotes: widget.mealNotes, onMealNote: widget.onMealNote),
        ),
      ],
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
          // At a large text size the four chips may be wider than the phone: the strip then scrolls sideways.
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
        BountyFilter.meals => AppIcons.lunch,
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
            // Four chips since the Meals chip came (2026-12-20): a little closer together, and a chip not chosen
            // shows its word only, so the four fit the 375-point phone.
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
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
  const BountyCorkboard({this.desk = false, this.mealNotes, this.onMealNote, super.key});

  /// True in the students' laptop frame: columns by the room's width, and no phone margin round the board.
  final bool desk;

  /// The meals' notes and what a tap on one does (the top of this file).
  final MealBoardNotes? mealNotes;
  final MealNoteTap? onMealNote;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BountyFilter filter = ref.watch(bountyFilterProvider);
    // The meals' notes first: they last only until that meal's release time.
    final List<Bounty> bounties = <Bounty>[
      for (final Bounty note in mealNotes?.call(ref) ?? const <Bounty>[])
        if (filter.lets(note)) note,
      ...ref.watch(boardBountiesProvider),
    ];
    final String? me = ref.watch(currentAccountProvider)?.id;
    final DateTime now = ref.watch(bountiesNowProvider);
    final double textScale = MediaQuery.textScalerOf(context).scale(1);
    // The server build, before its first answer: the card on the cork says the requests are on their way.
    final bool loading =
        usesServer && ref.watch(serverBountyBoardProvider.select((BountyListState s) => s.loading));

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
          final String postSentence =
              filter == BountyFilter.meals ? PostRequestCard.postMealSentence : PostRequestCard.postRequestSentence;
          final BountyBoardLayout layout = BountyBoardLayout.compute(
            bounties: bounties,
            width: constraints.maxWidth,
            textScale: textScale,
            noteHeight: (Bounty b, double noteWidth) => BountyNoteCard.heightFor(
              b,
              noteWidth: noteWidth,
              context: context,
              status: BountyNoteCard.statusWords(b, mine: b.ownerId == me),
              ago: postedAgo(b.postedAt, now),
              mine: b.ownerId == me,
            ),
            mastheadHeight: (double width) => BountyMasthead.heightFor(context, width),
            postHeight: desk ? null : (double width) => PostRequestCard.heightFor(context, width, postSentence),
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
                  sentence: postSentence,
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
                      final Bounty b = box.bounty;
                      if (b.isMealNote) {
                        onMealNote?.call(context, ref, b);
                      } else {
                        unawaited(context.push(RoutePaths.bounty(b.id)));
                      }
                    },
                  ),
                if (layout.emptyCard != null)
                  EmptyBountyCard(
                    rect: layout.emptyCard!,
                    title: loading
                        ? 'Loading requests…'
                        : switch (filter) {
                            BountyFilter.all => 'Nothing on the board yet',
                            BountyFilter.items => 'No requests for items',
                            BountyFilter.services => 'No requests for services',
                            BountyFilter.meals => 'No meals asked for or traded',
                          },
                    message: loading
                        ? "Your college's requests are on their way to the board."
                        : 'When a student at your college needs something, their note goes up here. '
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
