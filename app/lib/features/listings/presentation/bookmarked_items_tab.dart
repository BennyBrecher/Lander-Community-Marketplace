// The Items tab of Bookmarks (the whiteboard's "Saved Listings", renamed by the SRS on 2026-10-25; SRS 3.6): the
// listings the student bookmarked. Spec 4.10. Since slice 3 Bookmarks is a FRAME with two tabs, Items and Services
// (features/bookmarks/); this page is the Items tab, built in the listings world and handed to the frame by the
// router. It shows the frame's Items | Services switch as its second row.
//
// Top to bottom: a line that sums them up ("6 bookmarked · 2 are auctions"), a control to sort them, "Auctions you
// are watching" as stacked tickets (only when there are any), then "Everything else" as a two-column grid.
// Every bookmark disc here is filled flame, because everything here is bookmarked. Tapping one takes the listing off
// the page: its card fades, its neighbours close the gap, and a toast offers Undo for four seconds.
//
// With nothing bookmarked: a drawn bookmark, one title, one sentence, one button to Home.
//
// Businesses never appear here. This file imports nothing under features/businesses (data_boundary_test.dart).
//
// IN THE STUDENTS' LAPTOP FRAME the line under the page's name holds the Items | Services switch at its start and
// the sort at its end, each as wide as its words; then the summary, the watched auctions as tickets side by side,
// and everything else in a grid of four or five columns.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/backend/server_bookmarks.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/tab_page.dart';
import '../../../core/widgets/toast.dart';
import '../../auth/data/session.dart';
import '../data/bookmarked_listings.dart';
import '../data/listing.dart';
import '../data/listings_providers.dart';
import '../data/server_saved_listings.dart';
import 'listing_card.dart';
import 'listing_grid.dart';
import 'save_disc.dart';
import 'tiles/tile_look.dart';
import 'tiles/tile_objects.dart';
import 'tiles/tile_painter.dart';

/// Where a card sits on the page: among the tickets or in the grid.
enum _Section { auctions, others }

/// A card on its way out: kept on the page, fading, for [AppMotion.fade] after its listing was un-saved.
class _Leaving {
  const _Leaving({required this.listing, required this.section, required this.index});

  final Listing listing;
  final _Section section;

  /// Where it was, so it fades in place and its neighbours close the gap only once it has gone.
  final int index;
}

class BookmarkedItemsTab extends ConsumerStatefulWidget {
  const BookmarkedItemsTab({required this.switcher, super.key});

  /// The frame's Items | Services switch, shown as this page's second row.
  final Widget switcher;

  @override
  ConsumerState<BookmarkedItemsTab> createState() => _BookmarkedItemsTabState();
}

class _BookmarkedItemsTabState extends ConsumerState<BookmarkedItemsTab> {
  final Map<String, _Leaving> _leaving = <String, _Leaving>{};
  final Map<String, Timer> _timers = <String, Timer>{};

  // What was on the page at the last build, so a listing that leaves can be found and kept in its place.
  List<String> _lastAuctionIds = const <String>[];
  List<String> _lastOtherIds = const <String>[];

  /// Takes the current toast away, so two quick removals never stack two toasts.
  VoidCallback? _hideToast;

  /// The student whose bookmarks this page showed last. Since slice 5 each student has their own, so a sign-out
  /// empties the list: that is not a removal, and must not offer an Undo that would hand the listing to the next
  /// student (seen on the simulator).
  String? _student;

  @override
  void initState() {
    super.initState();
    // Read now, while the page first opens: a sign-out later is then seen as a change of student.
    _student = ref.read(signedInStudentIdProvider);
  }

  @override
  void dispose() {
    for (final Timer t in _timers.values) {
      t.cancel();
    }
    super.dispose();
  }

  /// Called when the set of saved ids changes. A listing that was on the page and is no longer saved starts
  /// fading, and the toast offers to put it back.
  void _onSavedIdsChanged(Set<String>? before, Set<String> after) {
    if (before == null) return;
    final String? student = ref.read(signedInStudentIdProvider);
    if (student != _student) {
      // Someone signed out or in: the list belongs to someone else now. Nothing was removed.
      _student = student;
      _hideToast?.call();
      return;
    }
    final Iterable<String> gone = before.where((String id) => !after.contains(id));
    final Map<String, Listing> byId = <String, Listing>{
      for (final Listing l in ref.read(allListingsProvider)) l.id: l,
    };
    for (final String id in gone) {
      final Listing? listing = byId[id];
      if (listing == null) continue;
      final int inAuctions = _lastAuctionIds.indexOf(id);
      final int inOthers = _lastOtherIds.indexOf(id);
      if (inAuctions < 0 && inOthers < 0) continue; // it was not on this page
      setState(() {
        _leaving[id] = _Leaving(
          listing: listing,
          section: inAuctions >= 0 ? _Section.auctions : _Section.others,
          index: inAuctions >= 0 ? inAuctions : inOthers,
        );
      });
      _timers[id]?.cancel();
      // With Reduce Motion on there is no fade: the card is simply gone at the next frame.
      final Duration fade = MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppMotion.fade;
      _timers[id] = Timer(fade, () {
        _timers.remove(id);
        if (mounted) setState(() => _leaving.remove(id));
      });
      _hideToast?.call();
      _hideToast = showLcmToast(
        context,
        message: 'Removed from Bookmarks',
        actionLabel: 'Undo',
        onAction: () => _undo(id),
      );
    }
  }

  void _undo(String id) {
    final SavedListingIds ids = ref.read(savedListingIdsProvider.notifier);
    if (ref.read(signedInStudentIdProvider) != _student) return; // a different student by now
    if (!ids.isSaved(id)) {
      playHaptic(ref, Haptic.light);
      ids.toggle(id);
    }
  }

  /// [current] with the cards that are still fading put back where they were.
  List<Listing> _withLeaving(List<Listing> current, _Section section) {
    if (_leaving.isEmpty) return current;
    final List<Listing> out = List<Listing>.of(current);
    final List<_Leaving> here = _leaving.values.where((_Leaving l) => l.section == section).toList()
      ..sort((_Leaving a, _Leaving b) => a.index.compareTo(b.index));
    for (final _Leaving leaving in here) {
      if (out.any((Listing l) => l.id == leaving.listing.id)) continue; // it came back (Undo)
      out.insert(leaving.index.clamp(0, out.length), leaving.listing);
    }
    return out;
  }

  /// A card fades to nothing while it is leaving, and cannot be tapped meanwhile.
  Widget _fading(Listing listing, Widget card) {
    final bool leaving = _leaving.containsKey(listing.id);
    return IgnorePointer(
      ignoring: leaving,
      child: AnimatedOpacity(
        opacity: leaving ? 0 : 1,
        duration: AppMotion.fade,
        curve: AppMotion.fadeCurve,
        child: card,
      ),
    );
  }

  /// Server build: a bookmark change the server refused has already been put back (a removed card comes back, an
  /// Undo is taken away again), so the "Removed from Bookmarks" toast and its Undo no longer hold. Say why instead,
  /// once (save_disc.dart).
  void _onTrouble(BookmarkTrouble? _, BookmarkTrouble? trouble) {
    if (trouble == null) return;
    _hideToast?.call();
    _hideToast = sayBookmarkTrouble(context, trouble);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<Set<String>>(savedListingIdsProvider, _onSavedIdsChanged);
    if (usesServer) ref.listen<BookmarkTrouble?>(savedListingTroubleProvider, _onTrouble);
    final SavedPage page = ref.watch(savedPageProvider);
    final SavedSort sort = ref.watch(savedSortProvider);
    final List<Listing> auctions = _withLeaving(page.auctions, _Section.auctions);
    final List<Listing> others = _withLeaving(page.others, _Section.others);
    _lastAuctionIds = <String>[for (final Listing l in auctions) l.id];
    _lastOtherIds = <String>[for (final Listing l in others) l.id];

    if (auctions.isEmpty && others.isEmpty) {
      // The picture, words and button sit halfway between the header's soft edge and the tab bar's.
      return TabPage(
        secondRow: widget.switcher,
        slivers: <Widget>[
          TabPageCentre(
            hasSecondRow: true,
            child: EmptyState(
              key: const Key('saved-empty'),
              title: 'No bookmarks yet',
              message: 'Use the bookmark on any listing to keep it here.',
              picture: const _BookmarkTile(),
              actionLabel: 'Browse listings',
              onAction: () => context.go(RoutePaths.home),
            ),
          ),
        ],
      );
    }

    // The laptop's layout (see the top of this file).
    final bool desk = StudentDesk.of(context);
    void chooseSort(SavedSort next) {
      playHaptic(ref, Haptic.selection);
      ref.read(savedSortProvider.notifier).choose(next);
    }

    return TabPage(
      secondRow: widget.switcher,
      // The laptop's line under the page's name: the switch where the Services tab has it, the sort at the far end.
      deskUnder: desk
          ? SizedBox(
              height: AppMetrics.controlSize,
              child: Row(
                children: <Widget>[
                  Expanded(child: widget.switcher),
                  const SizedBox(width: AppSpace.s16),
                  Text('Sort', style: AppType.footnote.copyWith(color: AppColors.inkSecondary)),
                  const SizedBox(width: AppSpace.s8),
                  Semantics(
                    container: true,
                    label: 'Sort bookmarks',
                    child: DeskSegmented(
                      key: const Key('saved-sort'),
                      segments: <DeskSegment>[
                        for (final SavedSort choice in SavedSort.values)
                          DeskSegment(
                            key: Key('saved-sort-${choice.name}'),
                            label: choice.label,
                            selected: choice == sort,
                            onTap: () {
                              if (choice != sort) chooseSort(choice);
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : null,
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s4, AppSpace.gutter, AppSpace.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  page.summary,
                  key: const Key('saved-summary'),
                  style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                ),
                if (!desk) ...<Widget>[
                  const SizedBox(height: AppSpace.s12),
                  _SortControl(value: sort, onChanged: chooseSort),
                ],
              ],
            ),
          ),
        ),
        if (auctions.isNotEmpty) ...<Widget>[
          const SliverToBoxAdapter(
            child: SectionHeader(
              key: Key('saved-auctions'),
              kicker: 'Closing soonest first',
              title: 'Auctions you are watching',
            ),
          ),
          if (desk)
            // The laptop: tickets side by side, each as wide as its column of the grid.
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
              sliver: DeskSliverGrid(
                count: auctions.length,
                least: _deskTicketWidth,
                lineGap: deskCardGap,
                heightFor: (_) => ListingCard.heightOf(CardShape.ticket, MediaQuery.textScalerOf(context)),
                itemBuilder: (BuildContext context, int i, double width) => _fading(
                  auctions[i],
                  ListingCard(listing: auctions[i], shape: CardShape.ticket, source: 'saved-auctions', width: width),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
              sliver: SliverList.separated(
                itemCount: auctions.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpace.cardGap),
                itemBuilder: (BuildContext context, int i) => _fading(
                  auctions[i],
                  // The ticket is as wide as the page between its gutters, and its picture travels to the listing.
                  ListingCard(
                    listing: auctions[i],
                    shape: CardShape.ticket,
                    source: 'saved-auctions',
                    width: AppCards.savedTicketWidth,
                  ),
                ),
              ),
            ),
          const SliverPadding(padding: EdgeInsets.only(top: AppSpace.rowGap)),
        ],
        if (others.isNotEmpty) ...<Widget>[
          SliverToBoxAdapter(
            child: SectionHeader(
              key: const Key('saved-others'),
              kicker: _countWords(others.length),
              title: auctions.isEmpty ? 'Bookmarked listings' : 'Everything else',
            ),
          ),
          // Aligned, not stepped: the Saved grid is the student's own shelf, and it stays tidy.
          ListingGrid(listings: others, source: 'saved', decorate: _fading, staggered: false),
        ],
      ],
    );
  }

  static String _countWords(int n) => n == 1 ? '1 listing' : '$n listings';

  /// The narrowest a ticket is in the laptop's grid.
  static const double _deskTicketWidth = 320;
}

/// Recent · Ending soon · Price. Flutter's own segmented control (a row of choices with a sliding white thumb),
/// 36 tall inside a 44 tap area, as wide as the page between its margins, in line with everything under it.
/// Not glass: it sits on the page, in a list.
class _SortControl extends StatelessWidget {
  const _SortControl({required this.value, required this.onChanged});

  final SavedSort value;
  final ValueChanged<SavedSort> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Sort bookmarks',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
        // A fixed full width makes the control share it out equally between its three choices. (Center first,
        // so the 44 tap area around it does not stretch the 36-tall control itself.)
        child: Center(
          child: SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl<SavedSort>(
              key: const Key('saved-sort'),
              groupValue: value,
              backgroundColor: AppColors.surfaceSunken,
              thumbColor: AppColors.surface,
              onValueChanged: (SavedSort? next) {
                if (next != null && next != value) onChanged(next);
              },
              children: <SavedSort, Widget>{
                for (final SavedSort sort in SavedSort.values)
                  sort: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: (AppCards.segmentedHeight - 20) / 2,
                      horizontal: AppSpace.s4,
                    ),
                    child: Text(
                      sort.label,
                      key: Key('saved-sort-${sort.name}'),
                      maxLines: 1,
                      style: sort == value
                          ? AppType.subheadStrong
                          : AppType.subhead.copyWith(color: AppColors.inkSecondary),
                    ),
                  ),
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The empty state's picture: a bookmark cut from sky-blue paper, drawn the same way as every listing's tile.
class _BookmarkTile extends StatelessWidget {
  const _BookmarkTile();

  // Sky paper (the first stock), a round backdrop, the bookmark standing straight.
  static const TileLook _look = TileLook(
    stockIndex: 0,
    backdrop: TileBackdrop.circle,
    turnDegrees: 0,
    cover: CoverColours(cover: AppColors.brandBlue, text: AppColors.white, accent: AppColors.brandFlame),
    coverLayout: CoverLayout.band,
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 165,
      child: ClipRSuperellipse(
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.feature)),
        child: CustomPaint(
          painter: TilePainter(look: _look, subject: const SilhouetteSubject(AppIcons.savedOn, 'a bookmark')),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}
