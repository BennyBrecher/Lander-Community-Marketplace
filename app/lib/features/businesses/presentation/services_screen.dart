// The Services tab, the SRS's "Service Hub": the corkboard of student-run businesses, and nothing else. No item
// listings, no "Book now" (AGENTS.md rule 7; design spec 4.8). The card at the top creates a service, as the Bounty
// Board's posts a request. (Until 2026-12-23 it showed the best-rated service. The owner took that off: a service from
// one category is of no interest to a student looking for another.) Its only data is lib/features/businesses/data, and it
// shows only the Available services of the student's own college: one waiting for review, turned down or delisted is
// never on it (SRS 3.4, 4.1.3).
//
// Top to bottom: the shell's header (drawn by app_shell.dart), a glass strip of filter chips (All, Bookmarked, one
// per category), then the board: a framed cork wall with the masthead, the card that creates a service, and every
// business pinned up under its category's label strip. Tapping a card opens its flyer (business_flyer.dart), where
// the student can bookmark it (SRS 3.3; the "Pin to my board" button until slice 3).
//
// IN THE STUDENTS' LAPTOP FRAME (core/router/student_frame.dart) the page is laid out for the room beside the rail:
// the chips are a line of their own under the page's name, every one showing at once (they wrap in a narrow window);
// the board fills the room and hangs as many columns of cards as fit, with the masthead and the card that creates a service side
// by side at its top (board_layout.dart). The same chips, the same cards, the same taps. A chip there brings its
// group up under the bar when the page can scroll that far, and otherwise leaves the page at its top (it never stops
// part of the way, with the masthead cut in half under the bar). A card answers the mouse.
//
// The server build: when the hub's services did not load, a quiet note above the board says so, with "Try again"
// ([ServicesNotLoadedNote]). A bookmark change the server refused is said in a toast (service_bookmark_trouble.dart).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/backend/server_bookmarks.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/corkboard/board_desk.dart';
import '../../../core/widgets/corkboard/cork_painters.dart';
import '../../../core/widgets/corkboard/post_card.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/fade_mask.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/tab_page.dart';
import '../data/business.dart';
import '../data/business_category_icons.dart';
import '../data/businesses_providers.dart';
import '../data/server_service_bookmarks.dart';
import '../data/server_services.dart';
import '../data/service_ratings_providers.dart';
import 'board_layout.dart';
import 'business_card.dart';
import 'business_flyer.dart';
import 'service_bookmark_trouble.dart';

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

  /// The laptop's board as it was last laid out (the board hands it over each time), so a chip can find its group
  /// on it. The phone works its own out again, as it always did.
  BoardLayout? _deskLayout;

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
      final BoardLayout? deskLayout = StudentDesk.at(context) ? _deskLayout : null;
      if (!showingAll && deskLayout != null) {
        // The laptop: the board was laid out again in this frame, with the filter on. Its group's strip goes just
        // under the bar's soft edge, when the page can scroll that far. A filtered board is often too short for
        // that: all of it, or all but its last few points, shows from the top of the page. Then the page stays at
        // (or goes back to) its top, masthead and all. (It used to go down as far as it could, some 60 points, which
        // brought nothing up and left the masthead cut in half under the chips.) A board with nothing on it has its
        // one card beside the masthead: the top again.
        final double strip = deskLayout.groups.isEmpty ? 0 : deskLayout.groups.first.labelTopLeft.dy;
        target = strip > _board.position.maxScrollExtent ? 0 : strip;
      } else if (!showingAll) {
        final BoardLayout layout = BoardLayout.compute(
          businesses: ref.read(boardBusinessesProvider),
          width: MediaQuery.sizeOf(context).width - 2 * boardSideInset,
          textScale: MediaQuery.textScalerOf(context).scale(1),
          cardHeight: (Business b, double cardWidth) => BusinessPaperCard.heightFor(
            b,
            cardWidth: cardWidth,
            context: context,
            rating: ref.read(shownServiceRatingProvider(b.id)),
          ),
          postHeight: (double width) => BoardPostCard.heightFor(context, width, createServiceCard),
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
    // A bookmark change the server refused: the mark has gone back already, and the sentence says why.
    ref.listen<BookmarkTrouble?>(
      serviceBookmarkTroubleProvider,
      (_, BookmarkTrouble? trouble) => sayServiceBookmarkTrouble(context, trouble, page: RoutePaths.services),
    );
    // The server build: why the hub's last fetch did not get through, or null. (The practice copy fetches nothing.)
    final Failed? failure =
        usesServer ? ref.watch(serverServicesProvider.select((ServerServicesState s) => s.failure)) : null;
    void tryAgain() {
      playHaptic(ref, Haptic.selection);
      unawaited(ref.read(serverServicesProvider.notifier).refresh());
    }

    // The laptop's layout (see the top of this file).
    final bool desk = StudentDesk.of(context);
    return TabPage(
      // The board scheme: this page sits on the Lander-blue wall, so its glass is blue and its labels are white.
      scheme: GlassScheme.board,
      controller: _board,
      groundsAt: _groundsAt,
      secondRow: BoardFilterStrip(onChosen: _showResult),
      // The laptop's line under the page's name: the same chips, all showing. The board brings no phone margin there.
      deskUnder: desk ? BoardFilterStrip(onChosen: _showResult) : null,
      deskInset: !desk,
      // The laptop's door to the form, where Home's is.
      deskActions: <Widget>[
        DeskButton(
          key: const Key('shell-post'),
          label: createServiceWords,
          icon: AppIcons.add,
          kind: DeskButtonKind.onBoard,
          onTap: () {
            playHaptic(ref, Haptic.selection);
            unawaited(context.push(RoutePaths.newService));
          },
        ),
      ],
      slivers: <Widget>[
        if (failure != null)
          SliverToBoxAdapter(child: ServicesNotLoadedNote(failure: failure, onRetry: tryAgain, desk: desk)),
        SliverToBoxAdapter(
          child: desk
              ? Corkboard(desk: true, onLaidOut: (BoardLayout layout) => _deskLayout = layout)
              : const Corkboard(),
        ),
      ],
    );
  }
}

/// The server build's note when the Service Hub's services did not load: what happened, in a plain sentence, and
/// "Try again", which asks the server once more. White paper on the wall above the board, quiet: whatever the app
/// already holds stays pinned up under it.
class ServicesNotLoadedNote extends StatelessWidget {
  const ServicesNotLoadedNote({required this.failure, required this.onRetry, this.desk = false, super.key});

  final Failed failure;
  final VoidCallback onRetry;

  /// True in the students' laptop frame: no phone margin of its own, and a button for a mouse.
  final bool desk;

  /// The note's title.
  static const String title = 'The Service Hub did not load';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: desk
          ? const EdgeInsets.only(bottom: AppSpace.s16)
          : const EdgeInsets.fromLTRB(boardSideInset, boardTopGap, boardSideInset, 0),
      child: DecoratedBox(
        key: const Key('services-not-loaded'),
        decoration: const BoxDecoration(
          color: AppBoard.paperWhite,
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.paper)),
          boxShadow: AppShadows.paper,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s8, AppSpace.s8, AppSpace.s8),
          child: Row(
            children: <Widget>[
              const Icon(AppIcons.connection, size: AppMetrics.discIcon, color: AppColors.inkSecondary),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Semantics(liveRegion: true, child: const Text(title, style: AppType.subheadStrong)),
                        Text(failure.plainSentence, style: AppType.footnote),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              if (desk)
                DeskButton(key: const Key('services-retry'), label: 'Try again', onTap: onRetry)
              else
                Semantics(
                  button: true,
                  label: 'Try again',
                  excludeSemantics: true,
                  child: GestureDetector(
                    key: const Key('services-retry'),
                    behavior: HitTestBehavior.opaque,
                    onTap: onRetry,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppMetrics.minTapTarget,
                        minWidth: AppMetrics.minTapTarget,
                      ),
                      child: Center(
                        widthFactor: 1,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
                          child: Text(
                            'Try again',
                            style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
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
        for (final BusinessCategory c in ref.watch(serviceCategoriesProvider))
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

    // The laptop's bar: every chip at once, each drawn for a mouse. The same choices and the same keys. A category
    // shows its word alone there (nine icons in a row read as noise); Bookmarked keeps its bookmark.
    if (StudentDesk.of(context)) {
      return BoardDeskChips(
        key: const Key('board-filter-bar'),
        children: <BoardDeskChip>[
          for (final _Choice choice in choices)
            BoardDeskChip(
              key: Key('board-chip-${choice.key}'),
              label: choice.label,
              icon: choice.bookmarked ? choice.icon : null,
              selected: choice.bookmarked ? bookmarkedOnly : !bookmarkedOnly && choice.category == category,
              onTap: () => _choose(choice),
            ),
        ],
      );
    }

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
/// Layers, bottom to top: the frame and the cork; the paper (masthead, the card that creates a service, cards, label strips); the
/// tape; the strings' shadows and then the strings (tied on after the paper went up, so they lie over it, but
/// only across a card's clear band and under a label's words, never over a word); the pins (a string is tied
/// round a pin, under its head).
/// The words of the card that creates a service: the twin of the Bounty Board's "Looking for something?".
const BoardPostWords createServiceCard = (
  title: 'Offering a service?',
  sentence: 'Post what you do and what you charge. Students who need it will message you.',
  action: createServiceWords,
);

class Corkboard extends ConsumerWidget {
  const Corkboard({this.desk = false, this.onLaidOut, super.key});

  /// What the empty Bookmarked board says to do: on a phone, and in the students' laptop frame.
  static const String bookmarkHereWords = 'Open any business and tap the bookmark in its corner to keep it here.';
  static const String bookmarkHereOnDeskWords = 'Open any business and press Bookmark to keep it here.';

  /// True in the students' laptop frame: columns by the room's width, and no phone margin round the board.
  final bool desk;

  /// Handed the board's layout each time it is worked out, for a page that needs to find a group on it.
  final ValueChanged<BoardLayout>? onLaidOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Business> businesses = ref.watch(boardBusinessesProvider);
    // A bookmarked business keeps the flame pushpin the pinned ones had (plan 2.6).
    final Set<String> pinnedIds = ref.watch(bookmarkedBusinessIdsProvider);
    // Each service's own rating as students see it (its average only once it has enough ratings), shown on its card
    // (and so measured into the card's height).
    final Map<String, ShownServiceRating?> ratings = <String, ShownServiceRating?>{
      for (final Business b in businesses) b.id: ref.watch(shownServiceRatingProvider(b.id)),
    };
    final bool bookmarkedOnly = ref.watch(bookmarkedOnlyProvider);
    final double textScale = MediaQuery.textScalerOf(context).scale(1);

    return Padding(
      padding: desk ? EdgeInsets.zero : const EdgeInsets.fromLTRB(boardSideInset, boardTopGap, boardSideInset, 0),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final BoardLayout layout = BoardLayout.compute(
            businesses: businesses,
            width: constraints.maxWidth,
            textScale: textScale,
            // Each card is as tall as its words (measured here, where the font is known).
            cardHeight: (Business b, double cardWidth) =>
                BusinessPaperCard.heightFor(b, cardWidth: cardWidth, context: context, rating: ratings[b.id]),
            postHeight: desk ? null : (double width) => BoardPostCard.heightFor(context, width, createServiceCard),
            // A pinned business shows it with its own pin, in flame.
            pinnedIds: pinnedIds,
            desk: desk,
          );
          onLaidOut?.call(layout);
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
                BoardPostCard(
                  key: const Key('service-post-card'),
                  buttonKey: const Key('service-post'),
                  rect: layout.postCard,
                  words: createServiceCard,
                  desk: desk,
                  onPost: () {
                    playHaptic(ref, Haptic.medium);
                    unawaited(context.push(RoutePaths.newService));
                  },
                ),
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
                        // On a laptop the bookmark is a button with its word, on the sheet beside a business's page.
                        ? (desk ? bookmarkHereOnDeskWords : bookmarkHereWords)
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
