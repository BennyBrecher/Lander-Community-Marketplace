// The Services tab, the SRS's "Service Hub": the corkboard of student-run businesses, and nothing else. No item
// listings, no "Book now" (AGENTS.md rule 7; design spec 4.8). Since slice 5 the card at the top is the TOP RATED
// service, with its own rating (SRS 1.2: "shine a spotlight on the highest rated services"; rule 8, approved
// 2026-12-14), and none when no service has enough ratings. Its only data is lib/features/businesses/data, and it
// shows only the Available services of the student's own college: one waiting for review, turned down or delisted is
// never on it (SRS 3.4, 4.1.3).
//
// Top to bottom: the shell's header (drawn by app_shell.dart), a glass strip of filter chips (All, Bookmarked, one
// per category), then the board: a framed cork wall with the masthead, the featured business, and every
// business pinned up under its category's label strip. Tapping a card opens its flyer (business_flyer.dart), where
// the student can bookmark it (SRS 3.3; the "Pin to my board" button until slice 3).
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/corkboard/cork_painters.dart';
import '../../../core/widgets/fade_mask.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/tab_page.dart';
import '../../auth/data/ratings.dart';
import '../data/business.dart';
import '../data/business_category_icons.dart';
import '../data/businesses_providers.dart';
import '../data/service_ratings_providers.dart';
import 'board_layout.dart';
import 'business_card.dart';
import 'business_flyer.dart';

/// The board sits this far in from each side of the screen (spec 4.8: x 10 to 430). Shared with the Bounty Board.
const double boardSideInset = CorkMetrics.boardSideInset;

/// Air between the chip strip and the top of the board's frame.
const double boardTopGap = CorkMetrics.boardTopGap;

class ServicesScreen extends ConsumerStatefulWidget {
  const ServicesScreen({super.key});

  @override
  ConsumerState<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends ConsumerState<ServicesScreen> {
  /// The page's own scroll position, so a chip can walk the board to its group.
  final ScrollController _board = ScrollController();

  @override
  void dispose() {
    _board.dispose();
    super.dispose();
  }

  /// After a chip is chosen: "All" goes back to the top of the board (the masthead); a category or Bookmarked puts
  /// that group's label strip just under the chips, so the filter's result is on the screen and not left
  /// wherever the page happened to be (in the simulator the label sat hidden under the header glass).
  ///
  /// The board's height changes in the same frame as the filter, so the move waits for that frame to be laid
  /// out, then works the target out with the same arithmetic the board itself uses.
  void _showResult() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_board.hasClients) return;
      final bool showingAll = ref.read(businessCategoryFilterProvider) == null && !ref.read(bookmarkedOnlyProvider);
      double target = 0;
      if (!showingAll) {
        final BoardLayout layout = BoardLayout.compute(
          businesses: ref.read(boardBusinessesProvider),
          featured: ref.read(featuredBusinessProvider),
          width: MediaQuery.sizeOf(context).width - 2 * boardSideInset,
          textScale: MediaQuery.textScalerOf(context).scale(1),
          cardHeight: (Business b, double cardWidth) => BusinessPaperCard.heightFor(
            b,
            cardWidth: cardWidth,
            context: context,
            rating: ref.read(serviceRatingSummaryProvider(b.id)),
          ),
        );
        // Scroll offset 0 puts the page's top at the top of the screen; the board starts boardTopGap (12) into
        // the page, so an offset equal to a strip's y on the board leaves 12 of air above the strip.
        target = layout.groups.isNotEmpty ? layout.groups.first.labelTopLeft.dy : (layout.emptyCard?.top ?? 0);
      }
      final double clamped = target.clamp(0, _board.position.maxScrollExtent).toDouble();
      if (MediaQuery.disableAnimationsOf(context)) {
        _board.jumpTo(clamped);
      } else {
        _board.animateTo(clamped, duration: AppMotion.travel, curve: AppMotion.travelCurve);
      }
    });
  }

  /// The colour of the soft backing's wash under the header and over the tab bar: always the wall's Lander blue,
  /// even once the board has slid under a bar. The page around the board is blue and the header sits on that
  /// blue, so the tan cork goes under a blue band and comes out of it (Benny, 2026-09-30: keep the on-brand blue
  /// as the page's background). Until then (fix pass round 2) the wash turned cork-coloured over the board, which
  /// was right while the cork was blue too. The two side columns (the strip of wall and the frame's side rail)
  /// are washed solid in the same blue, so the white rails never streak under the bars.
  BackingGrounds _groundsAt(double _, double _) =>
      (top: AppBoard.wallTop, bottom: AppBoard.wallBottom, edges: boardSideInset + BoardMetrics.frame);

  @override
  Widget build(BuildContext context) {
    return TabPage(
      // The board scheme: this page sits on the Lander-blue wall, so its glass is blue and its labels are white.
      scheme: GlassScheme.board,
      controller: _board,
      groundsAt: _groundsAt,
      secondRow: BoardFilterStrip(onChosen: _showResult),
      slivers: const <Widget>[SliverToBoxAdapter(child: Corkboard())],
    );
  }
}

/// One entry on the filter strip. `category` is null for "All" and for "Bookmarked".
typedef _Choice = ({String label, IconData? icon, BusinessCategory? category, bool bookmarked, String key});

/// The strip of chips under the header: All · Bookmarked · one chip per category. One piece of glass, 44 tall, with
/// flat chips scrolling inside it (glass inside glass turns to mud, spec 3.4). The chosen chip is a solid white
/// pill with Lander-blue words and a tick, so the choice never depends on colour alone.
///
/// Choosing a category shows only that group on the board; Bookmarked shows only the businesses the student
/// bookmarked (the chip was "Pinned" until slice 3 made the flyer's pin the SRS bookmark);
/// All shows everything. (Spec 4.8 wrote this strip as a way to scroll to a group; the build brief asked for a
/// filter, and a filter is what it is. Either is a one-line change in [_choose].)
class BoardFilterStrip extends ConsumerStatefulWidget {
  const BoardFilterStrip({required this.onChosen, super.key});

  /// Called after a chip has changed the filters, so the page can bring the result onto the screen.
  final VoidCallback onChosen;

  @override
  ConsumerState<BoardFilterStrip> createState() => _BoardFilterStripState();
}

class _BoardFilterStripState extends ConsumerState<BoardFilterStrip> {
  static const double stripHeight = 44;
  static const double chipHeight = 36;

  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  List<_Choice> get _choices => <_Choice>[
        (label: 'All', icon: null, category: null, bookmarked: false, key: 'all'),
        (label: 'Bookmarked', icon: AppIcons.savedOn, category: null, bookmarked: true, key: 'bookmarked'),
        for (final BusinessCategory c in BusinessCategory.values)
          (label: c.label, icon: c.icon, category: c, bookmarked: false, key: c.name),
      ];

  void _choose(_Choice choice) {
    playHaptic(ref, Haptic.selection);
    final BusinessCategoryFilter category = ref.read(businessCategoryFilterProvider.notifier);
    final BookmarkedOnlyFilter bookmarkedOnly = ref.read(bookmarkedOnlyProvider.notifier);
    if (choice.category != null) {
      category.select(choice.category!);
    } else {
      category.showAll();
    }
    bookmarkedOnly.set(bookmarkedOnly: choice.bookmarked);
    widget.onChosen();
  }

  @override
  Widget build(BuildContext context) {
    final BusinessCategory? category = ref.watch(businessCategoryFilterProvider);
    final bool bookmarkedOnly = ref.watch(bookmarkedOnlyProvider);
    final List<_Choice> choices = _choices;

    return Center(
      child: LcmGlassSurface(
        tier: GlassTier.field,
        radius: lcmPillRadius,
        height: stripHeight,
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(stripHeight / 2)),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppType.chromeMaxTextScale,
            child: _EndFades(
              controller: _scroll,
              child: ListView.separated(
                key: const Key('board-filter-strip'),
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
                itemCount: choices.length,
                separatorBuilder: (_, _) => const SizedBox(width: AppSpace.s2),
                itemBuilder: (BuildContext context, int i) {
                  final _Choice choice = choices[i];
                  final bool selected =
                      choice.bookmarked ? bookmarkedOnly : !bookmarkedOnly && choice.category == category;
                  return _FilterChip(
                    key: Key('board-chip-${choice.key}'),
                    label: choice.label,
                    icon: choice.icon,
                    selected: selected,
                    height: chipHeight,
                    onTap: () => _choose(choice),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dissolves the chips at whichever end of the strip has more chips beyond it, so a chip is never sliced
/// mid-word at the strip's rounded edge, and the fade itself says "there is more this way". The last 14 points
/// at the edge are fully clear and the fade runs 36 points in from there. An end with nothing beyond it is not
/// faded, so "All" is never dimmed at rest.
class _EndFades extends StatelessWidget {
  const _EndFades({required this.controller, required this.child});

  final ScrollController controller;
  final Widget child;

  static const double clearEdge = 14;
  static const double fadeWidth = 36;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        // Before the first layout the strip has no scroll position yet; nine chips never fit, so assume more
        // to the right. After it, the position says exactly what is beyond each end.
        final bool hasPosition = controller.hasClients && controller.position.hasContentDimensions;
        final bool moreBefore = hasPosition && controller.position.extentBefore > 0.5;
        final bool moreAfter = !hasPosition || controller.position.extentAfter > 0.5;
        return FadeMask(
          axis: Axis.horizontal,
          start: moreBefore,
          end: moreAfter,
          length: fadeWidth,
          clearEdge: clearEdge,
          child: child!,
        );
      },
      child: child,
    );
  }
}

/// A flat chip inside the strip. Off: white words on the glass. On: a solid white pill, blue words, a tick.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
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
        onTap: () {
          // A chip tapped while half dissolved at the strip's end slides fully into view.
          Scrollable.ensureVisible(
            context,
            alignment: 0.5,
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppMotion.press,
            curve: AppMotion.pressCurve,
          );
          onTap();
        },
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

/// The board: worked out by [BoardLayout], drawn as a stack of positioned paper and painters.
///
/// Layers, bottom to top: the frame and the cork; the paper (masthead, featured card, cards, label strips); the
/// tape; the strings' shadows and then the strings (tied on after the paper went up, so they lie over it, but
/// only across a card's clear band and under a label's words, never over a word); the pins (a string is tied
/// round a pin, under its head).
class Corkboard extends ConsumerWidget {
  const Corkboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Business> businesses = ref.watch(boardBusinessesProvider);
    final Business? featured = ref.watch(featuredBusinessProvider);
    // A bookmarked business keeps the flame pushpin the pinned ones had (plan 2.6).
    final Set<String> pinnedIds = ref.watch(bookmarkedBusinessIdsProvider);
    // Each service's own rating, shown on its card (and so measured into the card's height).
    final Map<String, RatingSummary?> ratings = <String, RatingSummary?>{
      for (final Business b in businesses) b.id: ref.watch(serviceRatingSummaryProvider(b.id)),
    };
    final bool bookmarkedOnly = ref.watch(bookmarkedOnlyProvider);
    final double textScale = MediaQuery.textScalerOf(context).scale(1);

    return Padding(
      padding: const EdgeInsets.fromLTRB(boardSideInset, boardTopGap, boardSideInset, 0),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final BoardLayout layout = BoardLayout.compute(
            businesses: businesses,
            featured: featured,
            width: constraints.maxWidth,
            textScale: textScale,
            // Each card is as tall as its words (measured here, where the font is known).
            cardHeight: (Business b, double cardWidth) =>
                BusinessPaperCard.heightFor(b, cardWidth: cardWidth, context: context, rating: ratings[b.id]),
            // A pinned business shows it with its own pin, in flame.
            pinnedIds: pinnedIds,
          );
          void open(Business business) {
            playHaptic(ref, Haptic.light);
            showBusinessFlyer(context, business);
          }

          return SizedBox(
            key: const Key('corkboard'),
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
                BoardMasthead(rect: layout.masthead),
                if (layout.featured != null)
                  FeaturedBusinessCard(featured: layout.featured!, onTap: () => open(layout.featured!.business)),
                for (final BoardCard card in layout.cards)
                  BusinessPaperCard(
                    card: card,
                    rating: ratings[card.business.id],
                    pinned: pinnedIds.contains(card.business.id),
                    onTap: () => open(card.business),
                  ),
                if (layout.emptyCard != null)
                  EmptyBoardCard(
                    rect: layout.emptyCard!,
                    title: bookmarkedOnly ? 'Nothing bookmarked here yet' : 'Nothing pinned here yet',
                    message: bookmarkedOnly
                        ? 'Open any business and tap the bookmark in its corner to keep it here.'
                        : 'No businesses in this category yet.',
                  ),
                for (final BoardGroup group in layout.groups) CategoryLabelStrip(group: group),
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
