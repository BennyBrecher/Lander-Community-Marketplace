// One row of Home opened in full: what "See all" shows. A page over the tabs, with a back button (spec 4.4).
//
// Auctions are stacked as full-width tickets, because the countdown is the point of them. Every other row is a
// two-column grid.
//
// In the students' laptop frame the row's whole title is the page's title on the bar, the count sits under it, and
// the listings fill a grid of as many columns as fit (tickets three or so to a line, each as wide as its column).
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/student_desk.dart';
import '../data/category_providers.dart';
import '../data/home_feed.dart';
import '../data/listing.dart';
import '../data/listing_filters.dart';
import '../data/listings_providers.dart';
import '../data/server_listings.dart';
import '../data/server_recommendations.dart';
import 'listing_card.dart';
import 'listing_grid.dart';
import 'tiles/tile_look.dart';

/// The rows as "See all" shows them: the same rows as Home, but a recommendation row is not cut off at eight.
///
/// Server build: the first row is the server's longer one. Until it comes, and if it does not, the row holds what Home
/// shows of the server's; and with nothing of the server's at all, everything Home's own rule finds, as before.
final Provider<List<HomeRow>> fullRowsProvider = Provider<List<HomeRow>>((Ref ref) {
  final List<HomeRow> rows = ref.watch(homeRowsProvider);
  final List<Listing> all = ref.watch(browsableListingsProvider);
  final Seller student = ref.watch(currentStudentProvider);
  final List<String> history = ref.watch(viewingHistoryProvider);
  RecommendedRow? chosen;
  if (usesServer) {
    final (RecommendedRow? inFull, RecommendedRow? onHome) = ref.watch(
      serverListingsProvider.select((ServerListingsState s) => (s.recommendedInFull, s.recommended)),
    );
    chosen = shownRow(inFull, all) ?? shownRow(onHome, all);
  }
  // "No limit" is written as the number of listings there are.
  final int noLimit = all.length;
  // The major row leaves out whatever Home's first row is showing, exactly as it does on Home.
  final Set<String> inFirstRow = <String>{
    for (final HomeRow row in rows)
      if (row.kind == HomeRowKind.history)
        for (final Listing l in row.listings) l.id,
  };
  return <HomeRow>[
    for (final HomeRow row in rows)
      HomeRow(
        id: row.id,
        kind: row.kind,
        title: row.title,
        kickerWords: row.kickerWords,
        listings: switch (row.kind) {
          HomeRowKind.history when chosen != null => chosen.listings,
          HomeRowKind.history => historyRowListings(
              all,
              history,
              ownSellerId: student.id,
              catalog: ref.watch(categoryCatalogProvider),
              limit: noLimit,
            ).$1,
          HomeRowKind.major => recommendForMajor(
              all,
              student.major,
              ownSellerId: student.id,
              excludeIds: inFirstRow,
              limit: noLimit,
            ),
          _ => row.listings,
        },
      ),
  ];
});

class ListingRowScreen extends ConsumerWidget {
  const ListingRowScreen({required this.rowId, super.key});

  /// Which row: "history", "major", "auctions", "textbooks", or a top-level category's slug.
  final String rowId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Server build: the first row in full is asked for while its page is open.
    if (rowId == historyRowId) ref.watch(recommendedInFullProvider);
    final List<HomeRow> rows = ref.watch(fullRowsProvider);
    final HomeRow? row = rows.where((HomeRow r) => r.id == rowId).firstOrNull;

    if (row == null || row.listings.isEmpty) {
      return const PushedPage(
        title: 'Listings',
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: EmptyState(
              icon: AppIcons.search,
              title: 'Nothing here now',
              message: 'Everything in this row has been sold or has ended. Go back to keep browsing.',
            ),
          ),
        ],
      );
    }

    final List<Listing> listings = row.listings;
    // The tag that goes into each card's key, kept apart from the same row on Home underneath.
    final String source = 'all-${row.id}';
    final bool mixed = row.kind == HomeRowKind.history || row.kind == HomeRowKind.major;
    // In the laptop's frame the bar has room for the whole title, so the page does not print it a second time.
    final bool desk = StudentDesk.of(context);

    return PushedPage(
      title: _shortTitle(row),
      deskTitle: row.title,
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(AppSpace.gutter, desk ? 0 : AppSpace.s8, AppSpace.gutter, AppSpace.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (!desk) ...<Widget>[
                  Semantics(header: true, child: Text(row.title, style: AppType.title2)),
                  const SizedBox(height: AppSpace.s4),
                ],
                Text(
                  countWords(listings.length, 'listing', 'listings'),
                  key: const Key('row-count'),
                  style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                ),
              ],
            ),
          ),
        ),
        if (row.kind == HomeRowKind.auctions)
          _TicketStack(listings: listings, source: source, now: ref.watch(listingsNowProvider))
        else
          ListingGrid(listings: listings, source: source, showCategory: mixed),
      ],
    );
  }

  /// The words in the title pill. The pill is small, so the two long row titles are shortened there; the full
  /// title is printed at the top of the page.
  static String _shortTitle(HomeRow row) => switch (row.kind) {
        HomeRowKind.history => 'For you',
        HomeRowKind.major => 'Your major',
        HomeRowKind.auctions => 'Auctions',
        HomeRowKind.textbooks || HomeRowKind.category => row.title,
      };
}

/// Auction tickets stacked one above the other, each as wide as the page allows.
class _TicketStack extends StatelessWidget {
  const _TicketStack({required this.listings, required this.source, required this.now});

  final List<Listing> listings;
  final String source;

  /// The shared clock's reading, so the order follows the same time every countdown does.
  final DateTime now;

  /// The narrowest a ticket is in the laptop's grid: wide enough for its countdown and its line of bids.
  static const double deskTicketWidth = 320;

  @override
  Widget build(BuildContext context) {
    final List<Listing> ordered = sortListings(listings, ListingSort.endingSoon, now: now);
    final List<int> stocks = stockIndexesForRow(<String>[for (final Listing l in ordered) l.id]);
    if (StudentDesk.of(context)) {
      // The laptop: tickets side by side, each as wide as its column of the grid.
      final double height = ListingCard.heightOf(CardShape.ticket, MediaQuery.textScalerOf(context));
      return SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
        sliver: DeskSliverGrid(
          count: ordered.length,
          least: deskTicketWidth,
          lineGap: deskCardGap,
          heightFor: (_) => height,
          itemBuilder: (BuildContext context, int i, double width) => ListingCard(
            listing: ordered[i],
            shape: CardShape.ticket,
            source: source,
            stockIndex: stocks[i],
            width: width,
          ),
        ),
      );
    }
    final double width = MediaQuery.sizeOf(context).width - 2 * AppSpace.gutter;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      sliver: SliverList.separated(
        itemCount: ordered.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpace.cardGap),
        itemBuilder: (BuildContext context, int i) => ListingCard(
          listing: ordered[i],
          shape: CardShape.ticket,
          source: source,
          stockIndex: stocks[i],
          width: width,
        ),
      ),
    );
  }
}
