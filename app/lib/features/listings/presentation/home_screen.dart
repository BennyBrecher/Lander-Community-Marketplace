// The Home tab: the marketplace. It is the whiteboard, top to bottom (spec 4.2):
//   a filters button, a search field, and a magnifier outside the field;
//   then rows of listings that scroll sideways, numbered and titled in Benny's words:
//   01 Recommended based on history, 02 Recommended based on major, 03 Bids ending soon, 04 Textbooks,
//   then one row for every other category.
// While the day still has a meal to give or claim there is also the slim "Meals today" strip (2026-12-16). With a
// meal to show it is the FIRST thing in Home's content, above row 01, on a phone and in the laptop's layout alike: a
// meal is only useful in the minutes after it is given. With only its one line that nobody is giving, it waits among
// the rows: under the first on a phone, under the second in the laptop's layout ([_HomeScreenState._rows]).
//
// Search and filters are LIVE: every keystroke and every chip changes what is shown at once, there is nothing to
// press. While a search or a filter is on, the rows give way to one grid of everything that matches: the search
// results page (SRS 3.3), ranked best match first while words are typed. A chip for every filter that is on sits
// over the grid, and tapping one takes that filter off (SRS 4.1.2). Only listings that can be browsed show: one
// its seller deleted, or one from another college, never does.
//
// SERVICES IN THE RESULTS (SRS 3.3; slice 3): while words are typed, matching student-run services show in their own
// section above the listings. Home lives in the listings world and never imports the businesses world, so the router
// hands it [HomeScreen.serviceResults], a plain function that answers "how many services match, and the section
// that shows them" (AGENTS.md rule 7).
//
// The shell (core/router/app_shell.dart) draws the header, the tab bar and the Post button around this page.
//
// IN THE STUDENTS' LAPTOP FRAME (a laptop-width window, beside the rail) the same page is laid out for a mouse:
//   the bar:  "Home", a search box of a sensible width with the filters button beside it, and at the far end the
//             page's one solid button, "Post a listing" (the phone's round "+");
//   then:     the categories as ONE line of chips (the phone's BROWSE list, and the filters' Category chips): a click
//             narrows Home to that category, another takes it off. The ones that do not fit the line wait behind
//             "More", which opens the rest under it ([_DeskCategories]); a chip keeps its width when it is ticked,
//             so its neighbours never move;
//   then:     each row as a SECTION: its heading and one line of as many cards as fit, with "See all" for the rest.
//             Every picture card is ONE size, the grid's ([ListingCard.deskTileHeight]), in the same columns as the
//             results, a row opened in full and Bookmarks;
//   results:  the count, the filters that are on, then the LISTINGS in their grid, every card the width of Home's
//             other cards. The matching services sit beside them, in a column at the right, when the room leaves the
//             listings three columns of that width; in a narrower room they are a short strip of three side by side
//             above the listings. Either way only the first three show, whole, with "Show all" for the rest
//             ([_ServicesPeek]), so the listings are never pushed down the page.
// The recent searches drop down under the search box while it is in use and empty, where the phone gives them the
// page. The filters open as a dialog. Same searches, same filters, same rows; only the drawing differs.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show SliverConstraints;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/tab_page.dart';
import '../data/category_catalog.dart';
import '../data/category_providers.dart';
import '../data/home_feed.dart';
import '../data/listing.dart';
import '../data/listing_filters.dart';
import '../data/listings_providers.dart';
import '../data/server_listings.dart';
import '../data/server_recommendations.dart';
import '../meals/data/meals_providers.dart';
import '../meals/presentation/meals_today_row.dart';
import 'filters_sheet.dart';
import 'listing_card.dart';
import 'listing_grid.dart';
import 'search_results_parts.dart';
import 'tiles/tile_look.dart';

/// Given the words typed, how many student-run services match and the boxes that show them: all of them (the
/// section), and for the laptop the first three as rows (top) or side by side (strip). Handed in by the router,
/// built in the businesses world; a record of plain values, so Home never sees a business.
typedef ServiceResults = ({int count, Widget section, Widget top, Widget strip}) Function(
  WidgetRef ref,
  String query,
);

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({this.serviceResults, this.banner, super.key});

  /// The services part of the results, or null to show listings only.
  final ServiceResults? serviceResults;

  /// One slim line above everything Home shows, or null. The server build hands in the banner a developer sees
  /// while browsing another college ("Browsing ... (read only)"); it takes no room for anyone else. Handed in by
  /// the router, so Home knows nothing about the dashboards.
  final Widget? banner;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  // The controller holds the typed text; the focus node says whether the field has the keyboard.
  final TextEditingController _search = TextEditingController();
  final FocusNode _focus = FocusNode();
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    // Redraw when the keyboard comes or goes: the filters button turns into a back arrow while searching.
    _focus.addListener(_redraw);
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_redraw)
      ..dispose();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  /// True while the search field is in use or has text in it.
  bool get _searching => _focus.hasFocus || _search.text.isNotEmpty;

  void _typed(String text) {
    ref.read(listingSearchQueryProvider.notifier).set(text);
    _backToTop();
    setState(() {});
  }

  /// A new set of results starts at its top, not wherever the last one was scrolled to.
  void _backToTop() {
    if (_scroll.hasClients && _scroll.offset > 0) _scroll.jumpTo(0);
  }

  /// The keyboard's Search key, or the blue search button: put the keyboard away and remember the search.
  void _submit() {
    ref.read(recentSearchesProvider.notifier).record(_search.text);
    _focus.unfocus();
  }

  /// The back arrow: leave search altogether.
  void _leaveSearch() {
    playHaptic(ref, Haptic.selection);
    _search.clear();
    ref.read(listingSearchQueryProvider.notifier).clear();
    _focus.unfocus();
    _backToTop();
    setState(() {});
  }

  /// Runs a search the student did not type: a recent search tapped from the list.
  void _searchFor(String text) {
    playHaptic(ref, Haptic.selection);
    _search.text = text;
    ref.read(listingSearchQueryProvider.notifier).set(text);
    ref.read(recentSearchesProvider.notifier).record(text);
    _focus.unfocus();
    setState(() {});
  }

  void _browse(String slug) {
    playHaptic(ref, Haptic.selection);
    final ListingFiltersNotifier filters = ref.read(listingFiltersProvider.notifier);
    if (!ref.read(listingFiltersProvider).categories.contains(slug)) filters.toggleCategory(slug);
    _focus.unfocus();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // While Home is in front (its tab chosen, no page over it: then its animations run), the day's meals are asked
    // for every 20 seconds (meals/data/meals_providers.dart).
    // Server build: the first row is asked for each time Home comes to the front, and at no other time
    // (data/server_recommendations.dart).
    if (TickerMode.valuesOf(context).enabled) {
      ref.watch(mealsOnHomeProvider);
      ref.watch(recommendedOnHomeProvider);
    }
    final ListingFilters filters = ref.watch(listingFiltersProvider);
    final String query = ref.watch(listingSearchQueryProvider).trim();
    final bool narrowed = query.isNotEmpty || filters.activeCount > 0;
    // The laptop's layout (see the top of this file).
    final bool desk = StudentDesk.of(context);

    final List<Widget> slivers;
    if (narrowed) {
      slivers = _results(query, filters, desk: desk);
    } else if (_searching && !desk) {
      slivers = <Widget>[
        SliverToBoxAdapter(
          child: _SearchStart(
            recent: ref.watch(recentSearchesProvider),
            onRecent: _searchFor,
            onClearRecent: () => ref.read(recentSearchesProvider.notifier).clear(),
            categories: ref.watch(categoryCatalogProvider).offeredTopLevel,
            onBrowse: _browse,
          ),
        ),
      ];
    } else {
      final List<HomeRow> rows = ref.watch(homeRowsProvider);
      // The server build can have nothing to show yet: still fetching, the fetch failed, or nobody has posted.
      // Each says so. (The demo build's catalogue is never empty.)
      // (With no listing yet, the day's meals still show, over the words that say so.)
      slivers = usesServer && rows.isEmpty
          ? <Widget>[SliverToBoxAdapter(child: MealsTodayRow(key: _mealsRow)), ..._nothingFetched()]
          : _rows(rows, desk: desk);
    }

    // Dragging the page puts the keyboard away, so the results under it can be reached.
    return NotificationListener<UserScrollNotification>(
      onNotification: (UserScrollNotification scroll) {
        if (scroll.metrics.axis == Axis.vertical && _focus.hasFocus) _focus.unfocus();
        return false; // false = let the notification carry on to anything else that listens
      },
      child: desk ? _deskPage(filters, slivers) : _page(filters, slivers),
    );
  }

  Widget _page(ListingFilters filters, List<Widget> slivers) {
    return TabPage(
      controller: _scroll,
      secondRow: _SearchRow(
        searching: _searching,
        filterCount: filters.activeCount,
        controller: _search,
        focusNode: _focus,
        onChanged: _typed,
        onSubmitted: (_) => _submit(),
        onBack: _leaveSearch,
        onSearchButton: _searching ? _submit : _focus.requestFocus,
      ),
      slivers: <Widget>[
        if (widget.banner != null) SliverToBoxAdapter(child: widget.banner),
        ...slivers,
      ],
    );
  }

  /// The laptop's page: the search box, the filters and "Post a listing" on the bar, the categories as chips, then
  /// the sections or the results.
  Widget _deskPage(ListingFilters filters, List<Widget> slivers) {
    final CategoryCatalog catalog = ref.watch(categoryCatalogProvider);
    final ListingFiltersNotifier change = ref.read(listingFiltersProvider.notifier);
    // The page has an overlay of its own, for the list of recent searches that drops from the search box. In the
    // tab's overlay the list arrived beside the whole page, and what a screen reader reads was regrouped to fit it:
    // the browser moved the page, the box lost the keyboard as it was clicked, and nothing could be typed. Here the
    // page is an entry that is always there, so the list opens and closes beside it and nothing moves.
    return Overlay.wrap(
      child: Semantics(
        container: true,
        child: TabPage(
          controller: _scroll,
          deskMiddle: _DeskSearch(
            controller: _search,
            focusNode: _focus,
            filterCount: filters.activeCount,
            recent: ref.watch(recentSearchesProvider),
            onChanged: _typed,
            onSubmitted: (_) => _submit(),
            onClear: _leaveSearch,
            onRecent: _searchFor,
            onClearRecent: () => ref.read(recentSearchesProvider.notifier).clear(),
          ),
          deskActions: <Widget>[
            // The phone's round "+" (SRS 3.2), as the page's one solid button.
            DeskButton(
              key: const Key('shell-post'),
              label: 'Post a listing',
              icon: AppIcons.add,
              kind: DeskButtonKind.filled,
              onTap: () {
                playHaptic(ref, Haptic.selection);
                context.push(RoutePaths.postListing);
              },
            ),
          ],
          slivers: <Widget>[
            if (widget.banner != null) SliverToBoxAdapter(child: widget.banner),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 0, AppSpace.gutter, AppSpace.s16),
                child: _DeskCategories(
                  key: const Key('home-categories'),
                  categories: catalog.offeredTopLevel,
                  selected: filters.categories,
                  onToggle: (String slug) {
                    playHaptic(ref, Haptic.selection);
                    change.toggleCategory(slug);
                    _backToTop();
                  },
                ),
              ),
            ),
            ...slivers,
          ],
        ),
      ),
    );
  }

  /// The "Meals today" strip's own key (see [_rows]).
  final GlobalKey _mealsRow = GlobalKey(debugLabel: 'meals today');

  /// Server build: what Home says while it has no listing to show.
  List<Widget> _nothingFetched() {
    final ServerListingsState fetched = ref.watch(serverListingsProvider);
    final Failed? failure = fetched.failure;
    final EmptyState words;
    if (fetched.loading) {
      words = const EmptyState(
        key: Key('home-loading'),
        icon: AppIcons.homeOff,
        title: 'Loading listings…',
        message: 'Fetching what students at your college have posted.',
      );
    } else if (failure != null) {
      words = EmptyState(
        key: const Key('home-unreachable'),
        icon: AppIcons.connection,
        title: "LCM can't load listings right now",
        message: failure.sentence('Not loaded'),
        actionLabel: 'Try again',
        onAction: () {
          unawaited(ref.read(serverListingsProvider.notifier).refresh());
          unawaited(ref.read(serverListingsProvider.notifier).askRecommended());
        },
      );
    } else {
      words = const EmptyState(
        key: Key('home-empty'),
        icon: AppIcons.homeOff,
        title: 'No listings yet',
        message: 'Nobody else at your college has posted anything yet. Press + to post the first listing.',
      );
    }
    return <Widget>[TabPageCentre(hasSecondRow: true, child: words)];
  }

  /// The rows, with the "Meals today" strip (meals/presentation/meals_today_row.dart): the day's hefker meals in one
  /// slim strip. While it has a meal to show (one to claim, the student's own, the one they hold) it comes FIRST, at
  /// both sizes, so it is seen at once: a meal is gone in minutes. (Until 2026-12-17 it sat under the first row on a
  /// phone and under the second in the laptop's layout, below the fold there, and only because older tests pinned
  /// where the first rows start.) While it has only its one line that nobody is giving, it keeps those lower places,
  /// so Home's first screen is not spent on it. It takes no room at all when there is nothing to do.
  ///
  /// The strip keeps one key wherever it sits, so it is the same strip (a claim on its way, the button the keyboard
  /// is on) when a meal given or taken back moves it between its two places.
  List<Widget> _rows(List<HomeRow> rows, {required bool desk}) {
    final int mealsAt = ref.watch(mealsRowLeadsProvider) ? 0 : math.min(desk ? 2 : 1, rows.length);
    return <Widget>[
      SliverList.builder(
        itemCount: rows.length + 1,
        itemBuilder: (BuildContext context, int i) {
          if (i == mealsAt) return MealsTodayRow(key: _mealsRow);
          final int row = i < mealsAt ? i : i - 1;
          return HomeRowSection(
            key: Key('home-row-${rows[row].id}'),
            row: rows[row],
            // Rows are numbered by where they ARE on the page, so an empty row that was left out leaves no gap.
            position: row + 1,
          );
        },
      ),
    ];
  }

  List<Widget> _results(String query, ListingFilters filters, {bool desk = false}) {
    // In the server build the server answers the search a page at a time, so the results also say how much of the
    // whole answer they are (search_results_parts.dart words it). The demo build's are always the whole answer.
    final ListingResults results = ref.watch(listingResultsProvider);
    final List<Listing> found = results.listings;
    final ListingFiltersNotifier change = ref.read(listingFiltersProvider.notifier);
    final CategoryCatalog catalog = ref.watch(categoryCatalogProvider);
    // Services match words only (the filters are about items: price, category, format), so they show while words
    // are typed.
    final ({int count, Widget section, Widget top, Widget strip})? services =
        query.isEmpty ? null : widget.serviceResults?.call(ref, query);
    final int serviceCount = services?.count ?? 0;
    // On the laptop the categories that are on show as ticked chips in the line above, so this line holds the rest.
    final bool chips = desk ? filters.activeCount > filters.categories.length : filters.activeCount > 0;
    return <Widget>[
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s8, AppSpace.gutter, AppSpace.s12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Semantics(
                liveRegion: true, // VoiceOver reads the new count as the student types
                child: Text(
                  unsettledResultsLine(results, query) ?? resultsLine(found.length, query),
                  key: const Key('results-count'),
                  style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                ),
              ),
              if (chips) ...<Widget>[
                const SizedBox(height: AppSpace.s4),
                // One chip for each filter that is on. Tapping a chip takes that filter off.
                InsetChipWrap(
                  children: <Widget>[
                    if (!desk)
                      for (final String slug in filters.categories)
                        InsetChip(
                          label: catalog.nameOf(slug),
                          selected: false,
                          onRemove: true,
                          onTap: () => change.toggleCategory(slug),
                        ),
                    if (filters.hasPriceRange)
                      InsetChip(
                        key: const Key('active-price'),
                        label: priceRangeLabel(filters.minPrice, filters.maxPrice)!,
                        selected: false,
                        onRemove: true,
                        onTap: change.setPriceRange,
                      ),
                    for (final SaleFormat format in filters.formats)
                      InsetChip(
                        key: Key('active-format-${format.name}'),
                        label: format.filterLabel,
                        selected: false,
                        onRemove: true,
                        onTap: () => change.toggleFormat(format),
                      ),
                    for (final String major in filters.majors)
                      InsetChip(
                        label: major,
                        selected: false,
                        onRemove: true,
                        onTap: () => change.toggleMajor(major),
                      ),
                    for (final ListingCondition condition in filters.conditions)
                      InsetChip(
                        label: condition.label,
                        selected: false,
                        onRemove: true,
                        onTap: () => change.toggleCondition(condition),
                      ),
                    if (filters.sort != ListingSort.bestMatch)
                      InsetChip(
                        label: filters.sort.label,
                        selected: false,
                        onRemove: true,
                        onTap: () => change.setSort(ListingSort.bestMatch),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      // The phone: the services first, in their own section. The laptop shows them here only when no listing matches
      // (at a width their rows read well at); with listings they go beside the grid or in a short strip over it,
      // below ([_DeskResults]).
      if (services != null && serviceCount > 0 && (!desk || found.isEmpty))
        SliverToBoxAdapter(
          child: desk
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: AppDesk.readingWidth + 2 * AppSpace.chromeInset),
                    child: services.section,
                  ),
                )
              : services.section,
        ),
      // Server build: one quiet line when the server's search did not answer; the matches found here stay below it.
      if (usesServer) const SliverToBoxAdapter(child: SearchNotice()),
      if (found.isEmpty && results.progress.mayFill)
        // Nothing to show YET (the server is being asked, did not answer, or has another page): the line above and
        // the rows around say so, and "Nothing matches" would not be true.
        const SliverToBoxAdapter(child: SizedBox.shrink())
      else if (found.isEmpty && serviceCount == 0)
        SliverToBoxAdapter(
          child: EmptyState(
            icon: AppIcons.search,
            title: 'Nothing matches',
            message: 'Try a shorter word, or take a filter off.',
            actionLabel: 'Clear search and filters',
            onAction: () {
              change.reset();
              _leaveSearch();
            },
          ),
        )
      else if (found.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            child: Text(
              'No listings match. Try a shorter word, or take a filter off.',
              key: const Key('results-no-listings'),
              style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
            ),
          ),
        )
      else if (desk && services != null && serviceCount > 0)
        // The laptop, with services that match too: the listings first, the services beside or over them.
        _DeskResults(listings: found, count: serviceCount, services: services)
      else
        ListingGrid(listings: found, source: 'results'),
      // Server build: "Show more" while the server has another page of results, or a line saying more match than
      // LCM has loaded.
      if (usesServer) const SliverToBoxAdapter(child: SearchMoreRow()),
    ];
  }
}

/// The laptop's search: a box of a sensible width with the magnifying glass inside it and, once something is typed,
/// a small "x" that leaves the search (the phone's back arrow); beside it the filters button, which says how many
/// are on. Enter is the phone's Search key. While the box is in use and empty, the recent searches drop down under
/// it (the phone shows them on the page), each a click away, with "Clear".
class _DeskSearch extends StatefulWidget {
  const _DeskSearch({
    required this.controller,
    required this.focusNode,
    required this.filterCount,
    required this.recent,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.onRecent,
    required this.onClearRecent,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final int filterCount;
  final List<String> recent;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final ValueChanged<String> onRecent;
  final VoidCallback onClearRecent;

  /// The widest the search box grows.
  static const double boxWidth = 480;

  @override
  State<_DeskSearch> createState() => _DeskSearchState();
}

class _DeskSearchState extends State<_DeskSearch> {
  // The link ties the list of recent searches to the box, so it sits just under it wherever the box is.
  final LayerLink _link = LayerLink();
  final OverlayPortalController _recents = OverlayPortalController();

  bool get _wanted =>
      widget.focusNode.hasFocus && widget.controller.text.isEmpty && widget.recent.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_DeskSearch old) {
    super.didUpdateWidget(old);
    _sync();
  }

  /// Opens or closes the list to match [_wanted], once this frame is drawn (it may not change while building).
  void _sync() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _wanted == _recents.isShowing) return;
      _wanted ? _recents.show() : _recents.hide();
    });
  }

  @override
  Widget build(BuildContext context) {
    final int count = widget.filterCount;
    return Row(
      children: <Widget>[
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _DeskSearch.boxWidth),
            child: CompositedTransformTarget(
              link: _link,
              child: OverlayPortal(
                controller: _recents,
                overlayChildBuilder: (BuildContext context) => Align(
                  alignment: Alignment.topLeft,
                  child: CompositedTransformFollower(
                    link: _link,
                    showWhenUnlinked: false,
                    targetAnchor: Alignment.bottomLeft,
                    offset: const Offset(0, AppSpace.s4),
                    child: SizedBox(
                      width: _link.leaderSize?.width ?? _DeskSearch.boxWidth,
                      // A click in the list must not count as a click away from the box, or the list would close
                      // before the click landed.
                      child: TextFieldTapRegion(
                        child: _RecentList(
                          recent: widget.recent,
                          onRecent: widget.onRecent,
                          onClear: widget.onClearRecent,
                        ),
                      ),
                    ),
                  ),
                ),
                child: DeskTextBox(
                  key: const Key('home-search-field'),
                  controller: widget.controller,
                  focusNode: widget.focusNode,
                  placeholder: 'Search listings',
                  leading: AppIcons.search,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  trailing: widget.controller.text.isEmpty
                      ? null
                      : Padding(
                          padding: const EdgeInsets.only(right: AppSpace.s4 + AppSpace.s2),
                          child: DeskIconButton(
                            key: const Key('home-search-back'),
                            icon: AppIcons.close,
                            label: 'Close search',
                            size: AppDesk.field - AppSpace.s12,
                            onTap: widget.onClear,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.s8),
        DeskButton(
          key: const Key('home-filters'),
          label: count == 0 ? 'Filters' : 'Filters · $count',
          semantics: count == 0 ? 'Filters' : 'Filters, $count on',
          icon: AppIcons.filters,
          colour: AppColors.ink,
          onTap: () => unawaited(showFiltersSheet(context)),
        ),
      ],
    );
  }
}

/// The recent searches, dropped down under the laptop's search box: a white panel, one line per search.
class _RecentList extends StatelessWidget {
  const _RecentList({required this.recent, required this.onRecent, required this.onClear});

  final List<String> recent;
  final ValueChanged<String> onRecent;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const Key('home-recent'),
      decoration: const ShapeDecoration(
        color: AppColors.surface,
        shadows: AppShadows.lift,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.thumb)),
          side: BorderSide(color: AppColors.separator),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(left: AppSpace.s8),
              child: Row(
                children: <Widget>[
                  const Expanded(child: Text('RECENT', style: AppType.kicker)),
                  DeskButton(
                    label: 'Clear',
                    semantics: 'Clear recent searches',
                    kind: DeskButtonKind.plain,
                    height: AppDesk.rowControl,
                    // The list is there only while the box has the keyboard: a press that took it would close the
                    // list under the mouse, and the click would never land. The rows below do the same.
                    focusOnPress: false,
                    onTap: onClear,
                  ),
                ],
              ),
            ),
            for (final String search in recent)
              DeskPressable(
                key: Key('recent-$search'),
                onTap: () => onRecent(search),
                focusOnPress: false,
                semantics: search,
                ringRadius: AppRadius.tag,
                builder: (BuildContext context, DeskStates s) => Container(
                  constraints: const BoxConstraints(minHeight: AppDesk.control),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
                  decoration: ShapeDecoration(
                    color: s.hovered || s.focused ? AppColors.rowHover : AppColors.transparent,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(AppRadius.tag)),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(AppIcons.recent, size: AppSpace.s16 + AppSpace.s2, color: AppColors.inkSecondary),
                      const SizedBox(width: AppSpace.s8),
                      Expanded(
                        child: Text(search, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.subhead),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The laptop's line of category chips. ONE line: as many chips as fit, then "More", which opens the rest on the
/// lines under it ("Less" folds them away again). While it is folded, "More" counts the ticked chips it is holding
/// ("More · 1"), as the filters button counts the filters that are on.
class _DeskCategories extends StatefulWidget {
  const _DeskCategories({required this.categories, required this.selected, required this.onToggle, super.key});

  /// The top-level categories offered, in the catalog's order.
  final List<CatalogCategory> categories;

  /// The slugs of the ones that are on.
  final Set<String> selected;

  /// Called with the slug of the chip pressed.
  final ValueChanged<String> onToggle;

  @override
  State<_DeskCategories> createState() => _DeskCategoriesState();
}

class _DeskCategoriesState extends State<_DeskCategories> {
  /// True once "More" was pressed: every chip shows, on as many lines as they need.
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final List<CatalogCategory> categories = widget.categories;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints room) {
        final TextScaler scaler = MediaQuery.textScalerOf(context);
        final TextStyle style = DefaultTextStyle.of(context).style.merge(AppType.subhead);
        // A chip is as wide as its words and a fixed margin ([_DeskChip.margins]), so its width can be worked out
        // before it is drawn.
        double chipWidth(String label) {
          final TextPainter painter = TextPainter(
            text: TextSpan(text: label, style: style),
            textDirection: TextDirection.ltr,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final double width = painter.width.ceilToDouble() + _DeskChip.margins;
          painter.dispose();
          return width;
        }

        // How many chips fit on one line, leaving room for "More" when they do not all fit. ("More · 9" is the
        // widest the last chip gets.)
        final double more = chipWidth('More · ${categories.length}');
        int fit = 0;
        double used = 0;
        for (final CatalogCategory category in categories) {
          final double next = used + (fit == 0 ? 0 : AppSpace.s8) + chipWidth(category.name);
          if (next > room.maxWidth) break;
          used = next;
          fit += 1;
        }
        final bool all = fit == categories.length;
        if (!all) {
          while (fit > 1 && used + AppSpace.s8 + more > room.maxWidth) {
            fit -= 1;
            used -= chipWidth(categories[fit].name) + AppSpace.s8;
          }
        }
        final bool open = _open && !all;
        // The ticked chips the folded line is holding back.
        final int held =
            categories.skip(fit).where((CatalogCategory category) => widget.selected.contains(category.slug)).length;
        return Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: <Widget>[
            for (final CatalogCategory category in open || all ? categories : categories.take(fit))
              _DeskChip(
                key: Key('browse-${category.slug}'),
                label: category.name,
                selected: widget.selected.contains(category.slug),
                onTap: () => widget.onToggle(category.slug),
              ),
            if (!all)
              _DeskChip(
                key: const Key('home-categories-more'),
                label: open ? 'Less' : (held == 0 ? 'More' : 'More · $held'),
                spoken: open
                    ? 'Show fewer categories'
                    : (held == 0 ? 'Show more categories' : 'Show more categories, $held on'),
                selected: false,
                opens: open ? _Opens.up : _Opens.down,
                onTap: () => setState(() => _open = !_open),
              ),
          ],
        );
      },
    );
  }
}

/// Which way the small arrow at the end of the "More" chip points.
enum _Opens { down, up }

/// A chip of the laptop's category line: the filters' chip ([InsetChip]: a quiet grey pill, or a solid blue one with
/// a tick, so the choice never depends on colour alone), 36 tall with no thumb's row around it, and AS WIDE TICKED AS
/// NOT. The tick takes room the words' margins give up, so ticking a chip never moves the chips after it.
class _DeskChip extends StatelessWidget {
  const _DeskChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.spoken,
    this.opens,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// What a screen reader says, when the word alone would not say enough ("More").
  final String? spoken;

  /// For the chip that opens the rest of the line: the small arrow after its word.
  final _Opens? opens;

  /// The tick (or the arrow), the gap between it and the words, and the margin each side of the two.
  static const double _mark = AppSpace.s16;
  static const double _markGap = AppSpace.s4;
  static const double _side = AppSpace.s8 + AppSpace.s2;

  /// How much wider a chip is than its words, ticked or not.
  static const double margins = 2 * _side + _mark + _markGap;

  @override
  Widget build(BuildContext context) {
    final Color words = selected ? AppColors.white : AppColors.ink;
    final _Opens? opens = this.opens;
    // With a mark the words sit beside it; without one they sit in the middle of the same width.
    final bool marked = selected || opens != null;
    return Semantics(
      button: true,
      selected: opens == null ? selected : null,
      // A box that is ticked or not: a browser reads a button's "selected" alone as "current".
      checked: opens == null ? selected : null,
      label: spoken ?? label,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          // A stop for the Tab key, pressed by Enter and Space, with the ring while the keyboard is on it.
          child: KeyboardReach(
            onPressed: onTap,
            child: AnimatedContainer(
              duration: AppMotion.press,
              height: AppCards.insetChipHeight,
              decoration: ShapeDecoration(
                color: selected ? AppColors.brandBlue : AppColors.insetChipFill,
                shape: const StadiumBorder(),
              ),
              // The margin is not animated: the chip must be its final width from the first frame.
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: marked ? _side : margins / 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (selected) ...<Widget>[
                      Icon(AppIcons.tick, size: _mark, color: words),
                      const SizedBox(width: _markGap),
                    ],
                    Text(label, maxLines: 1, softWrap: false, style: AppType.subhead.copyWith(color: words)),
                    if (opens != null) ...<Widget>[
                      const SizedBox(width: _markGap),
                      RotatedBox(
                        quarterTurns: opens == _Opens.up ? 2 : 0,
                        child: const Icon(AppIcons.menuDown, size: _mark, color: AppColors.inkSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The laptop's results when services match as well as listings: the LISTINGS first, every card the width of
/// Home's sections' cards at this width (one card width on the page). When the room leaves them three such columns
/// and the services' column its width, the services sit in that column at their right; otherwise they are a short
/// strip of three side by side above the grid. Only the first three services show either way, whole, with "Show all"
/// ([_ServicesPeek]).
class _DeskResults extends StatelessWidget {
  const _DeskResults({required this.listings, required this.count, required this.services});

  final List<Listing> listings;

  /// How many services match, and the businesses world's ways of showing them (home_screen.dart's [ServiceResults]).
  final int count;
  final ({int count, Widget section, Widget top, Widget strip}) services;

  /// The narrowest the services' column is: a panel of [_panel] points, the margin its box brings on each side, and
  /// what brings its right edge under the right edge of every other line of the page.
  static const double _panel = 320;
  static const double _end = AppSpace.gutter - AppSpace.chromeInset;
  static const double column = _panel + 2 * AppSpace.chromeInset + _end;

  /// The fewest columns of cards the services go beside.
  static const int besideColumns = 3;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (BuildContext context, SliverConstraints room) {
        // Home's sections' card width here: as many columns of at least the grid's least as fit the whole line.
        final double whole = room.crossAxisExtent - 2 * AppSpace.gutter;
        final double card = deskColumnWidth(whole, deskColumns(whole, least: ListingGrid.deskLeastWidth));
        // How many of those fit beside the services' column.
        final int beside = ((room.crossAxisExtent - column - 2 * AppSpace.gutter + deskCardGap) / (card + deskCardGap))
            .floor();
        final Widget grid = ListingGrid(listings: listings, source: 'results', deskCardWidth: card);
        if (beside >= besideColumns) {
          final double listingsWidth = beside * card + (beside - 1) * deskCardGap + 2 * AppSpace.gutter;
          return SliverCrossAxisGroup(
            slivers: <Widget>[
              SliverConstrainedCrossAxis(maxExtent: listingsWidth, sliver: grid),
              SliverCrossAxisExpanded(
                flex: 1,
                sliver: SliverToBoxAdapter(
                  child: Padding(
                    key: const Key('results-services-beside'),
                    padding: const EdgeInsets.only(right: _end),
                    child: _ServicesPeek(count: count, short: services.top, all: services.section),
                  ),
                ),
              ),
            ],
          );
        }
        return SliverMainAxisGroup(
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: Padding(
                key: const Key('results-services-strip'),
                // The panel brings its own margin ([AppSpace.chromeInset]); the strip is given the same, so both line
                // up with the grid's cards.
                padding: const EdgeInsets.fromLTRB(_end, 0, _end, AppSpace.s20),
                child: _ServicesPeek(
                  count: count,
                  short: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.chromeInset),
                    child: services.strip,
                  ),
                  // Shown whole, the rows read best at a reading width.
                  all: Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: AppDesk.readingWidth + 2 * AppSpace.chromeInset),
                      child: services.section,
                    ),
                  ),
                ),
              ),
            ),
            grid,
          ],
        );
      },
    );
  }
}

/// The matching services on the laptop, short: [short] (the first three of them, whole) and, when more match,
/// "Show all 18 services" under them. Pressed, [all] shows in their place and the button reads "Show fewer".
///
/// The services are the businesses world's (the router hands them to Home as finished boxes, AGENTS.md rule 7).
class _ServicesPeek extends StatefulWidget {
  const _ServicesPeek({required this.count, required this.short, required this.all});

  /// How many services match.
  final int count;
  final Widget short;
  final Widget all;

  /// The most services that show before "Show all".
  static const int most = 3;

  @override
  State<_ServicesPeek> createState() => _ServicesPeekState();
}

class _ServicesPeekState extends State<_ServicesPeek> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    if (widget.count <= _ServicesPeek.most) return widget.short;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (_all) widget.all else KeyedSubtree(key: const Key('results-services-folded'), child: widget.short),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.chromeInset, AppSpace.s8, AppSpace.chromeInset, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: DeskButton(
              key: const Key('results-services-all'),
              label: _all ? 'Show fewer' : 'Show all ${widget.count} services',
              semantics: _all ? 'Show fewer services' : 'Show all ${widget.count} services',
              onTap: () => setState(() => _all = !_all),
            ),
          ),
        ),
      ],
    );
  }
}

/// The line above the results: "6 listings match “desk”", "1 listing matches", "23 listings match".
String resultsLine(int count, String query) {
  final String what = count == 1 ? '1 listing matches' : '$count listings match';
  return query.isEmpty ? what : '$what “$query”';
}

/// The row of controls under the header: filters, the search field, and the magnifier outside the field.
class _SearchRow extends StatelessWidget {
  const _SearchRow({
    required this.searching,
    required this.filterCount,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmitted,
    required this.onBack,
    required this.onSearchButton,
  });

  final bool searching;
  final int filterCount;
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onBack;
  final VoidCallback onSearchButton;

  @override
  Widget build(BuildContext context) {
    // WHY EACH END OF THE ROW SITS IN A FIXED BOX. The button at each end changes while searching (filters
    // becomes a back arrow; the glass magnifier becomes a solid blue one). When a row's children change kind,
    // Flutter throws away the neighbours it cannot match and builds new ones, and a search field built anew
    // has the focus but never opens the keyboard. A box that is always there keeps every child of the row in
    // its place, so the field in the middle is never rebuilt. (Seen in the simulator on 2026-09-29: the first
    // tap on the field showed no keyboard.)
    return Row(
      children: <Widget>[
        SizedBox.square(
          dimension: AppMetrics.controlSize,
          child: searching
              ? LcmGlassIconButton(
                  key: const Key('home-search-back'),
                  label: 'Close search',
                  icon: AppIcons.back,
                  onPressed: onBack,
                )
              : _FiltersButton(count: filterCount),
        ),
        const SizedBox(width: AppSpace.s8),
        Expanded(
          child: LcmGlassSearchField(
            key: const Key('home-search-field'),
            controller: controller,
            focusNode: focusNode,
            placeholder: 'Search listings',
            onChanged: onChanged,
            onSubmitted: onSubmitted,
          ),
        ),
        const SizedBox(width: AppSpace.s8),
        SizedBox.square(
          dimension: AppMetrics.controlSize,
          child: searching
              ? _SolidSearchButton(onPressed: onSearchButton)
              : LcmGlassIconButton(
                  key: const Key('home-search-button'),
                  label: 'Search',
                  icon: AppIcons.search,
                  onPressed: onSearchButton,
                ),
        ),
      ],
    );
  }
}

/// The filters button, with a small blue badge counting the filters that are on. It opens the filters sheet.
class _FiltersButton extends StatelessWidget {
  const _FiltersButton({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        LcmGlassIconButton(
          key: const Key('home-filters'),
          label: count == 0 ? 'Filters' : 'Filters, $count on',
          icon: AppIcons.filters,
          onPressed: () => unawaited(showFiltersSheet(context)),
        ),
        if (count > 0)
          Positioned(
            top: -AppSpace.s2,
            right: -AppSpace.s2,
            // The badge is decoration for the eye; a screen reader hears the count in the button's name.
            child: ExcludeSemantics(
              child: IgnorePointer(
                child: Container(
                  key: const Key('home-filters-count'),
                  constraints: const BoxConstraints(minWidth: AppSpace.s20, minHeight: AppSpace.s20),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
                  alignment: Alignment.center,
                  decoration: const ShapeDecoration(color: AppColors.brandBlue, shape: StadiumBorder()),
                  child: Text(
                    '$count',
                    textScaler: TextScaler.noScaling,
                    style: AppType.tabLabel.copyWith(color: AppColors.white, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The search button while searching: a SOLID Lander-blue disc with a white icon. A plain widget, not glass,
/// because solid blue marks what you are doing right now (spec 2.4).
class _SolidSearchButton extends StatelessWidget {
  const _SolidSearchButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Search',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('home-search-button'),
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: const SizedBox.square(
          dimension: AppMetrics.controlSize,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: AppColors.brandBlue,
              shape: CircleBorder(),
              shadows: AppShadows.button,
            ),
            child: Icon(AppIcons.search, size: AppMetrics.chromeIcon, color: AppColors.white),
          ),
        ),
      ),
    );
  }
}

/// One row of Home: its header, then a rail of cards that scrolls sideways.
class HomeRowSection extends StatelessWidget {
  const HomeRowSection({required this.row, required this.position, super.key});

  final HomeRow row;
  final int position;

  /// The shape a row's cards take in a laptop's section. ONE picture card, the grid's, for every row whose phone
  /// shape is only a size (feature, standard), so a card is the same size in every section and on the results; a
  /// book keeps its cover and an auction its ticket, because there the shape is the point.
  static CardShape deskShapeFor(HomeRowKind kind) => switch (shapeFor(kind)) {
        CardShape.feature || CardShape.standard || CardShape.grid => CardShape.grid,
        CardShape.ticket => CardShape.ticket,
        CardShape.shelf => CardShape.shelf,
      };

  /// The narrowest a card of [shape] is in a laptop's section: the grid's own least for every picture card (so
  /// Home's sections and the grids share their columns), and a ticket's for a ticket.
  static double deskLeastWidth(CardShape shape) =>
      shape == CardShape.ticket ? deskTicketLeastWidth : ListingGrid.deskLeastWidth;

  /// The narrowest an auction's ticket is in its section on Home: wide enough for its countdown and its line of bids.
  static const double deskTicketLeastWidth = 280;

  /// The card shape each kind of row uses (spec 4.2).
  static CardShape shapeFor(HomeRowKind kind) => switch (kind) {
        HomeRowKind.history => CardShape.feature,
        HomeRowKind.auctions => CardShape.ticket,
        HomeRowKind.textbooks => CardShape.shelf,
        HomeRowKind.major || HomeRowKind.category => CardShape.standard,
      };

  @override
  Widget build(BuildContext context) {
    final CardShape shape = shapeFor(row.kind);
    final List<Listing> listings = row.listings;
    // No two neighbours in a row are cut from the same paper.
    final List<int> stocks = stockIndexesForRow(<String>[for (final Listing l in listings) l.id]);
    // The small line on a card names the category only in a row that mixes categories.
    final bool mixed = row.kind == HomeRowKind.history || row.kind == HomeRowKind.major;
    final Widget header = SectionHeader(
      kicker: numberedKicker(position, row.kickerWords),
      title: row.title,
      onSeeAll: () => context.push(RoutePaths.listingRow(row.id)),
      trailing: row.kind == HomeRowKind.auctions ? const _LiveChip() : null,
    );

    // The laptop's section: the same heading, then ONE line of as many cards as fit the room, each as wide as its
    // column. Nothing scrolls sideways under a mouse; "See all" opens the rest.
    if (StudentDesk.of(context)) {
      final TextScaler scaler = MediaQuery.textScalerOf(context);
      final CardShape shape = deskShapeFor(row.kind);
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.rowGap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // The header keeps 12 at its right for a thumb; the cards under it end at the page's margin. Set in by
            // the difference, "See all" ends exactly where the last card does.
            Padding(padding: const EdgeInsets.only(right: AppSpace.gutter - AppSpace.s12), child: header),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints room) {
                  final int columns = deskColumns(room.maxWidth, least: deskLeastWidth(shape));
                  final double width = deskColumnWidth(room.maxWidth, columns);
                  // Every picture is the one height the laptop's cards have at this width.
                  final double? tile = shape == CardShape.ticket ? null : ListingCard.deskTileHeight(width);
                  return SizedBox(
                    height: ListingCard.heightOf(shape, scaler, tileHeight: tile),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        for (int i = 0; i < columns && i < listings.length; i++) ...<Widget>[
                          if (i > 0) const SizedBox(width: deskCardGap),
                          ListingCard(
                            listing: listings[i],
                            shape: shape,
                            source: row.id,
                            stockIndex: stocks[i],
                            showCategory: mixed,
                            width: width,
                            tileHeight: tile,
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.rowGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          header,
          SizedBox(
            height: ListingCard.heightOf(shape, MediaQuery.textScalerOf(context)),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              // Cards start in line with the row's title, and run off the right edge so a slice of the next
              // card shows: that slice is what says "this row scrolls".
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
              itemCount: listings.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpace.cardGap),
              itemBuilder: (BuildContext context, int i) => ListingCard(
                listing: listings[i],
                shape: shape,
                source: row.id,
                stockIndex: stocks[i],
                showCategory: mixed,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The "Live" chip beside "Bids ending soon". Its dot breathes four times when the row comes onto the screen,
/// then holds still.
///
/// Why it stops: anything that never stops moving makes the phone redraw the WHOLE screen, glass included,
/// sixty times a second. Measured in the simulator, a dot that breathed for ever kept the app at about 100 % of
/// a processor core; held still it rests under 1 %. Four breaths say "this is live" without that cost.
class _LiveChip extends StatefulWidget {
  const _LiveChip();

  @override
  State<_LiveChip> createState() => _LiveChipState();
}

class _LiveChipState extends State<_LiveChip> {
  /// Four breaths of 1.6 seconds each.
  static const Duration _breathing = Duration(milliseconds: 6400);

  bool _pulse = true;
  Timer? _rest;

  @override
  void initState() {
    super.initState();
    _rest = Timer(_breathing, () {
      if (mounted) setState(() => _pulse = false);
    });
  }

  @override
  void dispose() {
    _rest?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LcmBadge(label: 'Live', tone: BadgeTone.live, pulse: _pulse);
}

/// What Home shows when the search field is in use and still empty: the last few searches, and the categories.
class _SearchStart extends StatelessWidget {
  const _SearchStart({
    required this.recent,
    required this.onRecent,
    required this.onClearRecent,
    required this.categories,
    required this.onBrowse,
  });

  final List<String> recent;
  final ValueChanged<String> onRecent;
  final VoidCallback onClearRecent;

  /// The top-level categories offered, in the catalog's order.
  final List<CatalogCategory> categories;

  /// Called with the slug of the category tapped.
  final ValueChanged<String> onBrowse;

  @override
  Widget build(BuildContext context) {
    // This list counts as part of the search box. In a phone's browser a finger put down anywhere else takes the
    // keyboard from the box, and the list goes with it, so without this it was gone before a tap on it could land.
    return TextFieldTapRegion(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s8, AppSpace.gutter, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (recent.isNotEmpty) ...<Widget>[
              Row(
                children: <Widget>[
                  const Expanded(child: Text('RECENT', style: AppType.kicker)),
                  Semantics(
                    button: true,
                    label: 'Clear recent searches',
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onClearRecent,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget, minWidth: 72),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            'Clear',
                            style: AppType.footnoteStrong.copyWith(color: AppColors.brandBlueBright),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              for (final String search in recent)
                _StartRow(
                  key: Key('recent-$search'),
                  icon: AppIcons.recent,
                  label: search,
                  onTap: () => onRecent(search),
                ),
              const SizedBox(height: AppSpace.s24),
            ],
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpace.s4),
              child: Text('BROWSE', style: AppType.kicker),
            ),
            for (final CatalogCategory category in categories)
              _StartRow(
                key: Key('browse-${category.slug}'),
                label: category.name,
                onTap: () => onBrowse(category.slug),
              ),
          ],
        ),
      ),
    );
  }
}

/// One line of the search start list, 48 tall, with a chevron on the right.
class _StartRow extends StatelessWidget {
  const _StartRow({required this.label, required this.onTap, this.icon, super.key});

  final String label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.separator))),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppCards.sortRow),
            child: Row(
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: AppMetrics.discIcon, color: AppColors.inkSecondary),
                  const SizedBox(width: AppSpace.s12),
                ],
                Expanded(child: Text(label, style: AppType.body)),
                const Icon(AppIcons.chevron, size: AppMetrics.discIcon, color: AppColors.inkSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
