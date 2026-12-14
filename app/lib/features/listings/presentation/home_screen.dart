// The Home tab: the marketplace. It is the whiteboard, top to bottom (spec 4.2):
//   a filters button, a search field, and a magnifier outside the field;
//   then rows of listings that scroll sideways, numbered and titled in Benny's words:
//   01 Recommended based on history, 02 Recommended based on major, 03 Bids ending soon, 04 Textbooks,
//   then one row for every other category.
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
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/tab_page.dart';
import '../data/category_catalog.dart';
import '../data/category_providers.dart';
import '../data/home_feed.dart';
import '../data/listing.dart';
import '../data/listing_filters.dart';
import '../data/listings_providers.dart';
import '../data/server_listings.dart';
import 'filters_sheet.dart';
import 'listing_card.dart';
import 'listing_grid.dart';
import 'search_results_parts.dart';
import 'tiles/tile_look.dart';

/// Given the words typed, how many student-run services match and the section that shows them. Handed in by the
/// router, built in the businesses world; a record of plain values, so Home never sees a business.
typedef ServiceResults = ({int count, Widget section}) Function(WidgetRef ref, String query);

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
    final ListingFilters filters = ref.watch(listingFiltersProvider);
    final String query = ref.watch(listingSearchQueryProvider).trim();
    final bool narrowed = query.isNotEmpty || filters.activeCount > 0;

    final List<Widget> slivers;
    if (narrowed) {
      slivers = _results(query, filters);
    } else if (_searching) {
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
      slivers = usesServer && rows.isEmpty ? _nothingFetched() : _rows(rows);
    }

    // Dragging the page puts the keyboard away, so the results under it can be reached.
    return NotificationListener<UserScrollNotification>(
      onNotification: (UserScrollNotification scroll) {
        if (scroll.metrics.axis == Axis.vertical && _focus.hasFocus) _focus.unfocus();
        return false; // false = let the notification carry on to anything else that listens
      },
      child: _page(filters, slivers),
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
        onAction: () => unawaited(ref.read(serverListingsProvider.notifier).refresh()),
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

  List<Widget> _rows(List<HomeRow> rows) => <Widget>[
        SliverList.builder(
          itemCount: rows.length,
          itemBuilder: (BuildContext context, int i) => HomeRowSection(
            key: Key('home-row-${rows[i].id}'),
            row: rows[i],
            // Rows are numbered by where they ARE on the page, so an empty row that was left out leaves no gap.
            position: i + 1,
          ),
        ),
      ];

  List<Widget> _results(String query, ListingFilters filters) {
    // In the server build the server answers the search a page at a time, so the results also say how much of the
    // whole answer they are (search_results_parts.dart words it). The demo build's are always the whole answer.
    final ListingResults results = ref.watch(listingResultsProvider);
    final List<Listing> found = results.listings;
    final ListingFiltersNotifier change = ref.read(listingFiltersProvider.notifier);
    final CategoryCatalog catalog = ref.watch(categoryCatalogProvider);
    // Services match words only (the filters are about items: price, category, format), so they show while words
    // are typed.
    final ({int count, Widget section})? services = query.isEmpty ? null : widget.serviceResults?.call(ref, query);
    final int serviceCount = services?.count ?? 0;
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
              if (filters.activeCount > 0) ...<Widget>[
                const SizedBox(height: AppSpace.s4),
                // One chip for each filter that is on. Tapping a chip takes that filter off.
                InsetChipWrap(
                  children: <Widget>[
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
      if (services != null && serviceCount > 0) SliverToBoxAdapter(child: services.section),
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
      else
        ListingGrid(listings: found, source: 'results'),
      // Server build: "Show more" while the server has another page of results, or a line saying more match than
      // LCM has loaded.
      if (usesServer) const SliverToBoxAdapter(child: SearchMoreRow()),
    ];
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

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.rowGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            kicker: numberedKicker(position, row.kickerWords),
            title: row.title,
            onSeeAll: () => context.push(RoutePaths.listingRow(row.id)),
            trailing: row.kind == HomeRowKind.auctions ? const _LiveChip() : null,
          ),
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
    return Padding(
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
