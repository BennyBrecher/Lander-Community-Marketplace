// The Account page's items section (SRS 4.1.4, owner management): the three numbers, "Post a listing", MY
// LISTINGS (each with its status word and an Edit button, SRS 3.2) and the usual pickup spot.
//
// It lives in the listings world and is handed to the Account page by the router, so the Account page itself
// imports neither listings nor businesses (it is a "frame"; see docs/srs-conformance-plan.md, section 2.3).
// Moved here from account_screen.dart on 2026-10-25 without changing what it shows, except that "Saved" became
// "Bookmarks". Since 2026-12-15 that number's word is "Bookmarked items": it counts bookmarked LISTINGS only (this
// world may not know about services, AGENTS.md rule 7), and a student with three services bookmarked and no item
// read "0 Bookmarks".
//
// Under the listings that are up, the student's deleted ones (while they still exist, 30 days) each say what the
// student recorded of its sale (rules approved by Benny): "Sold to dov.brenner", "Sold. No buyer named." or "Did not
// sell", with Change at the row's right end (where Edit is on the rows above) until the buyer rated them; then a short
// line says the buyer did, so it can no longer be changed. While nothing was said, "Did it sell?" sits where Change
// goes.
// In the server build those rows, with their sales, come from LCM (listMyTakenDownListings, held by
// server_listings.dart), fetched when this section opens, with Home's listings, after a take-down and after a sale is
// saved, so they are still there after the app starts again.
//
// IN THE STUDENTS' LAPTOP FRAME (the Account page's right-hand column) MY LISTINGS is a table, drawn with the same
// pieces as My services and My Looking For posts (core/widgets/desk_group_table.dart): one row a listing, with its
// picture and title (and, for a deleted one, who it was sold to), its price, its state as a word, the day it was
// posted (from a width the column has room for it), and at the row's end its buttons: Edit and Delete on a listing
// that is up, as a service's row has; "Did it sell?" or Change on a deleted one. "Post a listing" is a button as wide
// as its words on the table's own heading line, and the pickup spot is one quiet line under the table. Each row is
// the SAME row widget as the phone's, with the same reads, the same question and the same keys: only how it is drawn
// differs.
//
// - THE STATE of a deleted listing says what became of it, so it never disagrees with the line under the title:
//   "Sold" once the seller said it sold (the line under says to whom), "Did not sell" once they said that, and
//   "Deleted" while they have said nothing. (The phone's row keeps its "Deleted" chip over the same line.)
// - THE WHOLE ROW opens the listing, wherever it is clicked: the tint under the mouse marks one target.
// - DELETE in the row asks exactly what Delete on the edit form asks ("Delete this listing?", then "Did it sell?"),
//   and says the same sentence after: the section's `_delete`, whose words are a copy of the edit form's own
//   (post_listing_screen.dart, `_delete`; student_laptop_pages_review_test.dart compares the two, word for word).
//
// AN AUCTION (bidding, 2026-12-27). One that has ended reads "Ended". One that ended with bids can no longer be
// changed, so where the other rows have Edit its row has "Did it sell?": it asks once, takes the listing down and
// asks whether it was handed over (did_it_sell_sheet.dart, `takeDownAndAsk`). Delete on an auction with bids is not
// hidden: LCM refuses it, and its sentence shows in the question. A taken-down auction that LCM staff canceled over
// its bids reads "Canceled", not "Deleted", and is not asked whether it sold.
//
// A LISTING LCM STAFF TOOK DOWN (2026-12-28) reads "Taken down by LCM staff", not "Deleted", and is not asked whether
// it sold: its seller did not take it down. The laptop's State column widens for those words while a row has them.
// Only then, and only where the wider column would squeeze the titles (`_Table.leastTitleByStaff`), every row's buttons
// go on a line of their own under its title. With no such row the buttons are always at the rows' end.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/desk_group_table.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/price_tag.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/toast.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../data/auction_words.dart';
import '../data/bookmarked_listings.dart';
import '../data/category_providers.dart';
import '../data/listing.dart';
import '../data/listing_sales.dart';
import '../data/listing_words.dart';
import '../data/listings_providers.dart';
import '../data/server_listings.dart';
import 'did_it_sell_sheet.dart';
import 'tiles/listing_tile.dart';

/// The signed-in student's own listings that are still up, newest first. A listing they deleted leaves this list at
/// once (SRS 3.2); other students' bookmarks keep it for 30 days.
final Provider<List<Listing>> myListingsProvider = Provider<List<Listing>>((Ref ref) {
  final String me = ref.watch(currentStudentProvider).id;
  final List<Listing> mine =
      ref.watch(allListingsProvider).where((Listing l) => l.seller.id == me && l.isAvailable).toList()
        ..sort((Listing a, Listing b) => b.postedAt.compareTo(a.postedAt));
  return List<Listing>.unmodifiable(mine);
});

/// The signed-in student's own listings that are taken down but still exist (30 days), the latest taken down first.
final Provider<List<Listing>> myTakenDownListingsProvider = Provider<List<Listing>>((Ref ref) {
  final String me = ref.watch(currentStudentProvider).id;
  final DateTime now = ref.watch(listingsNowProvider);
  final List<Listing> down = ref
      .watch(allListingsProvider)
      .where((Listing l) => l.seller.id == me && !l.isAvailable && !l.isPurgedAt(now))
      .toList()
    ..sort((Listing a, Listing b) => (b.removedAt ?? b.postedAt).compareTo(a.removedAt ?? a.postedAt));
  return List<Listing>.unmodifiable(down);
});

class MyItemsSection extends ConsumerStatefulWidget {
  const MyItemsSection({super.key});

  @override
  ConsumerState<MyItemsSection> createState() => _MyItemsSectionState();
}

class _MyItemsSectionState extends ConsumerState<MyItemsSection> {
  @override
  void initState() {
    super.initState();
    // Server build: the taken-down listings are fetched again each time the section opens.
    if (usesServer) {
      unawaited(Future<void>.microtask(() async {
        if (mounted) await ref.read(serverListingsProvider.notifier).refreshTakenDown();
      }));
    }
  }

  /// Delete in a row of the laptop's table: the very steps of Delete on the edit form (SRS 3.2; the form's `_delete`
  /// in post_listing_screen.dart, whose words these are a copy of). It asks once more; Delete takes the listing
  /// down; then "Did it sell?" is asked, and one sentence says what happened. Asked from the section's own place,
  /// which stays when the listing's row moves down among the deleted ones.
  Future<void> _delete(Listing listing) async {
    playHaptic(ref, Haptic.selection);
    final bool deleted = await showConfirmSheet(
      context,
      title: 'Delete this listing?',
      message: 'It leaves Home and search at once. Anyone who bookmarked it sees "Item No Longer Available" for 30 '
          'days; after that it is gone for good.',
      confirmLabel: 'Delete',
      cancelLabel: 'Keep it',
      notDone: 'Not deleted',
      onConfirm: () => ref.read(listingWritesProvider).remove(listing.id),
      confirmKey: const Key('delete-confirm'),
      cancelKey: const Key('delete-cancel'),
      asDialog: isDesktopWidth(context),
    );
    if (!deleted || !mounted) return;
    String? notAsked;
    await askDidItSell(context, listing: listing, problem: (String why) => notAsked = why);
    if (!mounted) return;
    showLcmToast(
      context,
      message: notAsked == null
          ? 'Listing deleted. Bookmarks show it as no longer available for 30 days.'
          : 'Listing deleted. $notAsked You can say who bought it under My listings.',
      bottomGap: isDesktopWidth(context) ? toastGapWithoutTabBar : null,
    );
  }

  /// "Did it sell?" on the row of an auction that ended with bids: it asks once, takes the listing down, and asks
  /// whether it was handed over. Asked from the section's own place, which stays when the row moves down among the
  /// deleted ones.
  void _didItSell(Listing listing) {
    playHaptic(ref, Haptic.selection);
    unawaited(takeDownAndAsk(context, listing));
  }

  @override
  Widget build(BuildContext context) {
    final List<Listing> mine = ref.watch(myListingsProvider);
    final List<Listing> down = ref.watch(myTakenDownListingsProvider);
    final int bookmarked = ref.watch(savedListingsProvider).length;
    final int viewed = ref.watch(viewingHistoryProvider).length;
    final String? pickup = ref.watch(usualPickupSpotProvider);
    final DateTime now = ref.watch(listingsNowProvider);
    // Server build: each taken-down row's sale, as the fetch of those rows gave it.
    final Map<String, ListingSale> sales = usesServer
        ? ref.watch(serverListingsProvider.select((ServerListingsState s) => s.takenDownSales))
        : const <String, ListingSale>{};

    void post() {
      playHaptic(ref, Haptic.selection);
      context.push(RoutePaths.postListing);
    }

    // The laptop's layout. See the top of this file.
    if (StudentDesk.of(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // The numbers' boxes are set in as far as a panel sets its own box in, so they line up with the table.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.chromeInset),
            child: _StatRow(listings: mine.length, bookmarked: bookmarked, viewed: viewed),
          ),
          const SizedBox(height: AppSpace.groupGap),
          // The table's heading line: its name where a panel's label goes, and what the section is for at its end
          // (SRS 3.2: posting starts from Home or from this button).
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.chromeInset + AppSpace.s4,
              0,
              AppSpace.chromeInset,
              AppSpace.s8,
            ),
            child: Row(
              children: <Widget>[
                Expanded(child: Semantics(header: true, child: const Text('MY LISTINGS', style: AppType.kicker))),
                const SizedBox(width: AppSpace.s12),
                DeskButton(
                  key: const Key('account-post'),
                  label: 'Post a listing',
                  icon: AppIcons.add,
                  kind: DeskButtonKind.filled,
                  onTap: post,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.chromeInset),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints room) {
                // "Taken down by LCM staff" needs more room than the other states: the column widens for every row
                // while a row says it, and the day posted waits for a table that much wider.
                final bool byStaff = down.any((Listing l) => l.takenDownByStaff);
                final double state = byStaff ? _Table.stateByStaff : _Table.state;
                final List<DeskGroupColumn> columns = _Table.columns(
                  state: state,
                  dated: room.maxWidth >= _Table.datedFrom + state - _Table.state,
                );
                // "Did it sell?" beside Delete needs more room than Edit does: the column widens for every row
                // while a row has it, so the table's columns still line up.
                final double atTheEnd = mine.any((Listing l) => endedWithBids(l.auction, now))
                    ? _Table.actionsWithAsk
                    : _Table.actions;
                // Beside that wider column the titles come first: where they would be squeezed, the buttons leave the
                // rows' end for a line of their own under each title, as My Looking For posts has them.
                final bool squeezed = byStaff &&
                    _Table.titleRoom(room.maxWidth, columns: columns, actions: atTheEnd) < _Table.leastTitleByStaff;
                final double actions = squeezed ? 0 : atTheEnd;
                return ClipRSuperellipse(
                  key: const Key('account-listings-table'),
                  borderRadius: const BorderRadius.all(Radius.circular(AppRadius.panel)),
                  child: ColoredBox(
                    color: AppColors.surface,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (mine.isEmpty && down.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: AppDesk.tableSide),
                            child: _QuietRow(
                              key: Key('account-no-listings'),
                              text: 'Nothing posted yet. Your listings will show here.',
                            ),
                          )
                        else ...<Widget>[
                          DeskGroupTableHead(columns: columns, actionsWidth: actions),
                          for (final Listing listing in mine) ...<Widget>[
                            const PanelDivider(),
                            _MyListingRow(
                              listing: listing,
                              now: now,
                              columns: columns,
                              actionsWidth: actions,
                              onOpen: () => context.push(RoutePaths.listing(listing.id, from: 'account')),
                              onEdit: () {
                                playHaptic(ref, Haptic.selection);
                                context.push(RoutePaths.editListing(listing.id));
                              },
                              onDidItSell: () => _didItSell(listing),
                              onDelete: () => unawaited(_delete(listing)),
                            ),
                          ],
                          for (final Listing listing in down) ...<Widget>[
                            const PanelDivider(),
                            _TakenDownRow(
                              key: Key('account-down-${listing.id}'),
                              listing: listing,
                              sale: sales[listing.id],
                              columns: columns,
                              actionsWidth: actions,
                              onOpen: () => context.push(RoutePaths.listing(listing.id, from: 'account')),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // The usual pickup spot: one quiet line under the table (the phone's SELLING panel).
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.chromeInset + AppSpace.s4,
              AppSpace.s12,
              AppSpace.chromeInset + AppSpace.s4,
              0,
            ),
            child: MergeSemantics(
              child: Wrap(
                key: const Key('account-pickup'),
                spacing: AppSpace.s8,
                runSpacing: AppSpace.s2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  const Icon(AppIcons.pickup, size: AppSpace.s16, color: AppColors.inkSecondary),
                  const Text('Pickup spot', style: AppType.footnote),
                  Text(pickup ?? 'Not set', style: AppType.footnoteStrong),
                  if (!usesServer) const Text('The pickup spot is set in Settings.', style: AppType.footnote),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _StatRow(listings: mine.length, bookmarked: bookmarked, viewed: viewed),
              const SizedBox(height: AppSpace.s24),
              // SRS 3.2: posting starts from the '+' on Home or from this button.
              MainButton(key: const Key('account-post'), label: 'Post a listing', height: 52, onPressed: post),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.groupGap),
        GroupedPanel(
          label: 'My listings',
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
          dividers: true,
          children: <Widget>[
            if (mine.isEmpty && down.isEmpty)
              const _QuietRow(
                key: Key('account-no-listings'),
                text: 'Nothing posted yet. Your listings will show here.',
              )
            else ...<Widget>[
              for (final Listing listing in mine)
                _MyListingRow(
                  listing: listing,
                  now: now,
                  onOpen: () => context.push(RoutePaths.listing(listing.id, from: 'account')),
                  onEdit: () {
                    playHaptic(ref, Haptic.selection);
                    context.push(RoutePaths.editListing(listing.id));
                  },
                  onDidItSell: () => _didItSell(listing),
                ),
              for (final Listing listing in down)
                _TakenDownRow(
                  key: Key('account-down-${listing.id}'),
                  listing: listing,
                  sale: sales[listing.id],
                  onOpen: () => context.push(RoutePaths.listing(listing.id, from: 'account')),
                ),
            ],
          ],
        ),
        const SizedBox(height: AppSpace.groupGap),
        GroupedPanel(
          label: 'Selling',
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
          note: usesServer ? null : 'The pickup spot is set in Settings.',
          children: <Widget>[
            FactRow(
              key: const Key('account-pickup'),
              icon: AppIcons.pickup,
              label: 'Pickup spot',
              value: pickup ?? 'Not set',
            ),
          ],
        ),
      ],
    );
  }
}

/// The three numbers, side by side: the student's listings that are up, the LISTINGS they bookmarked (not the
/// services: those are the other world's, and this one may not count them, so the word says "items"), and the
/// listings they looked at.
///
/// The three boxes share one height. Where "Bookmarked items" does not fit on a line (a phone), it takes two, and
/// every box grows with it; the figures stay on one line across the three, each at the top of its box.
class _StatRow extends StatelessWidget {
  const _StatRow({required this.listings, required this.bookmarked, required this.viewed});

  final int listings;
  final int bookmarked;
  final int viewed;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // The word agrees with its figure: "1 Listing", "2 Listings".
          _StatPanel(
            key: const Key('account-stat-listings'),
            number: listings,
            word: listings == 1 ? 'Listing' : 'Listings',
          ),
          const SizedBox(width: AppSpace.cardGap),
          _StatPanel(
            key: const Key('account-stat-saved'),
            number: bookmarked,
            word: bookmarked == 1 ? 'Bookmarked item' : 'Bookmarked items',
          ),
          const SizedBox(width: AppSpace.cardGap),
          _StatPanel(key: const Key('account-stat-viewed'), number: viewed, word: 'Viewed'),
        ],
      ),
    );
  }
}

/// One of the three numbers: a big figure over a word, on a white panel.
class _StatPanel extends StatelessWidget {
  const _StatPanel({required this.number, required this.word, super.key});

  final int number;
  final String word;

  /// The room over the figure and under the word: what centres a figure and a one-line word in a box of the least
  /// height ([AppCards.statPanelHeight]), so a box whose word fits on a line looks as it always has.
  static const double _room = AppSpace.s12 + AppSpace.s2;

  @override
  Widget build(BuildContext context) {
    // MergeSemantics: a screen reader says "3 Listings" as one thing.
    return Expanded(
      child: MergeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: AppCards.statPanelHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: _room),
          decoration: const ShapeDecoration(
            color: AppColors.surface,
            shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
          ),
          // From the top, not the middle: beside a box whose word took two lines, the figures still share a line.
          child: Column(
            children: <Widget>[
              Text('$number', style: AppType.title2.copyWith(fontFeatures: AppType.price.fontFeatures)),
              const SizedBox(height: AppSpace.s2),
              Text(word, maxLines: 2, textAlign: TextAlign.center, style: AppType.footnote),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of the student's own listings: its small picture, title, price, a status word, and Edit (in the laptop's
/// table Delete too, after an upright line, as a service's row has). An auction that ended with bids has
/// "Did it sell?" where Edit is.
class _MyListingRow extends ConsumerWidget {
  const _MyListingRow({
    required this.listing,
    required this.now,
    required this.onOpen,
    required this.onEdit,
    required this.onDidItSell,
    this.onDelete,
    this.columns,
    this.actionsWidth = _Table.actions,
  });

  final Listing listing;
  final DateTime now;
  final VoidCallback onOpen;
  final VoidCallback onEdit;

  /// "Did it sell?", which stands where Edit is on an auction that ended with bids.
  final VoidCallback onDidItSell;

  /// The laptop's table: the room kept at the row's end for its buttons; 0 puts them under the row's words.
  final double actionsWidth;

  /// The laptop's table only: Delete in the row. (On the phone Delete is on the edit form.)
  final VoidCallback? onDelete;

  /// The laptop's table: the row is drawn as one of its rows. Null: the phone's row.
  final List<DeskGroupColumn>? columns;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Auction? auction = listing.auction;
    // The status is a WORD (spec 7): a listing that is up is Active; an auction that closed has Ended.
    final (String status, BadgeTone tone) = auction != null && !auction.isLiveAt(now)
        ? ('Ended', BadgeTone.sold)
        : ('Active', BadgeTone.active);
    // An auction that ended with bids can no longer be changed: its seller says what became of it.
    final bool asks = endedWithBids(auction, now);
    final String askSpoken = '$didItSellTitle ${displayTitle(listing)}';

    final List<DeskGroupColumn>? columns = this.columns;
    if (columns != null) {
      final VoidCallback? onDelete = this.onDelete;
      // The same two buttons a service's row has, drawn the same way.
      final Widget actions = DeskRowActions(
        soft: <Widget>[
          if (asks)
            DeskButton(
              key: Key('account-did-it-sell-${listing.id}'),
              label: didItSellTitle,
              semantics: askSpoken,
              height: AppDesk.rowControl,
              onTap: onDidItSell,
            )
          else
            DeskButton(
              key: Key('account-edit-${listing.id}'),
              label: 'Edit',
              semantics: 'Edit ${displayTitle(listing)}',
              height: AppDesk.rowControl,
              onTap: onEdit,
            ),
        ],
        danger: onDelete == null
            ? null
            : DeskButton(
                key: Key('account-delete-${listing.id}'),
                label: 'Delete',
                semantics: 'Delete ${displayTitle(listing)}',
                colour: AppColors.danger,
                height: AppDesk.rowControl,
                onTap: onDelete,
              ),
      );
      return DeskGroupTableRow(
        key: Key('account-listing-${listing.id}'),
        columns: columns,
        actionsWidth: actionsWidth,
        // A click anywhere on the row opens the listing, so the tint under the mouse marks one target.
        onOpen: onOpen,
        cells: <Widget>[
          _TableItem(
            listing: listing,
            spoken: '${displayTitle(listing)}, ${PriceTag.format(listing.currentPrice.toDouble())}, $status',
            onOpen: onOpen,
          ),
          PriceTag(
            amount: listing.currentPrice.toDouble(),
            size: PriceSize.small,
            perMonth: pricedPerMonth(ref.watch(categoryCatalogProvider), listing.categorySlug),
          ),
          LcmBadge(label: status, tone: tone),
          if (_Table.dated(columns)) _PostedCell(listing.postedAt),
        ],
        underInset: _Table.underInset,
        under: <Widget>[if (actionsWidth == 0) _Table.actionsLine(actions)],
        actions: actionsWidth == 0 ? null : actions,
      );
    }

    final Widget details = Semantics(
      button: true,
      label: '${displayTitle(listing)}, ${PriceTag.format(listing.currentPrice.toDouble())}, $status',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onOpen,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppCards.myListingRow),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: AppCards.myListingThumbWidth,
                  height: AppCards.myListingThumbHeight,
                  child: ListingTile(
                    listing: listing,
                    corners: const BorderRadius.all(Radius.circular(AppRadius.thumb)),
                  ),
                ),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      WholeWordText(
                        keepLastWordAttached(displayTitle(listing)),
                        maxLines: 2,
                        style: AppType.subheadStrong,
                      ),
                      const SizedBox(height: AppSpace.s4),
                      // Wrap, not Row: at large text sizes the status word drops under the price.
                      Wrap(
                        spacing: AppSpace.s8,
                        runSpacing: AppSpace.s4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          PriceTag(
                            amount: listing.currentPrice.toDouble(),
                            size: PriceSize.small,
                            perMonth: pricedPerMonth(ref.watch(categoryCatalogProvider), listing.categorySlug),
                          ),
                          LcmBadge(label: status, tone: tone),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final Widget edit = asks
        ? _EditButton(
            key: Key('account-did-it-sell-${listing.id}'),
            words: didItSellTitle,
            icon: null,
            label: askSpoken,
            onTap: onDidItSell,
          )
        : _EditButton(key: Key('account-edit-${listing.id}'), title: displayTitle(listing), onTap: onEdit);

    // At large text sizes a big "Edit" beside the words would leave the title a sliver of the row, cut to a word
    // or two. So Edit drops under them, at the same right-hand end, and the title gets the width.
    if (MediaQuery.textScalerOf(context).scale(1) > AppType.stackRowsAbove) {
      return Column(
        key: Key('account-listing-${listing.id}'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          details,
          Align(alignment: AlignmentDirectional.centerEnd, child: edit),
        ],
      );
    }
    return Row(
      key: Key('account-listing-${listing.id}'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(child: details),
        edit,
      ],
    );
  }
}

/// One of the student's taken-down listings: its small picture, title and "Deleted" (the word of the Delete button
/// that took it down; "Taken down by LCM staff" when they did), and under them the one line about its sale, read from
/// LCM ([ListingSalesApi]): what was said, with Change at the row's right end until locked; or, while nothing was said,
/// "Did it sell?" at that place (not for a listing LCM staff took down). While the line is being read, or could not be,
/// it is left out: the row is still there.
class _TakenDownRow extends ConsumerStatefulWidget {
  const _TakenDownRow({
    required this.listing,
    required this.onOpen,
    this.sale,
    this.columns,
    this.actionsWidth = _Table.actions,
    super.key,
  });

  final Listing listing;
  final VoidCallback onOpen;

  /// The laptop's table: the row is drawn as one of its rows. Null: the phone's row.
  final List<DeskGroupColumn>? columns;

  /// The laptop's table: the room kept at the row's end for its buttons; 0 puts them under the row's words.
  final double actionsWidth;

  /// The sale as the fetch of the taken-down rows gave it (server build), so the row need not read it alone. Null:
  /// the row reads it itself.
  final ListingSale? sale;

  @override
  ConsumerState<_TakenDownRow> createState() => _TakenDownRowState();
}

class _TakenDownRowState extends ConsumerState<_TakenDownRow> {
  ListingSale? _sale;

  /// Counts the reads, so an answer that arrives after a newer read began is not shown.
  int _reads = 0;

  @override
  void initState() {
    super.initState();
    final ListingSale? given = widget.sale;
    if (given != null) {
      _sale = given;
    } else {
      unawaited(_load());
    }
  }

  @override
  void didUpdateWidget(_TakenDownRow old) {
    super.didUpdateWidget(old);
    final ListingSale? given = widget.sale;
    if (given != null && given != old.sale) {
      _reads += 1; // a read begun before this answer is older than it
      _sale = given;
    }
  }

  Future<void> _load() async {
    final int read = ++_reads;
    final ListingSaleAnswer answer = await ref.read(listingSalesApiProvider).sale(widget.listing.id);
    if (!mounted || read != _reads) return;
    setState(() => _sale = answer.sale);
  }

  Future<void> _ask(ListingSale current) async {
    playHaptic(ref, Haptic.selection);
    String? why;
    final DidItSellResult result = await askDidItSell(
      context,
      listing: widget.listing,
      current: current,
      problem: (String said) => why = said,
    );
    if (!mounted) return;
    final String? toast = switch (result) {
      DidItSellResult.saved => 'Saved.',
      DidItSellResult.nothingToAsk => 'Nobody won this auction, so there is no buyer to name.',
      DidItSellResult.couldNotAsk => why,
      DidItSellResult.skipped => null,
    };
    if (toast != null) showLcmToast(context, message: toast, bottomGap: toastGapWithoutTabBar);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<Object?>(listingSalesChangedProvider, (_, _) => unawaited(_load()));
    final Listing listing = widget.listing;
    final ListingSale? sale = _sale;
    final String id = listing.id;
    // An auction LCM staff canceled over its bids: nobody won it, so there is nothing to ask its seller, and they
    // did not delete it.
    final bool canceled = staffCanceled(listing);
    // One they took down is not its seller's to answer for either.
    final bool byStaff = listing.takenDownByStaff;
    final bool notAsked = canceled || byStaff;

    final List<DeskGroupColumn>? columns = widget.columns;
    if (columns != null) {
      // The same one action, at the row's end: "Did it sell?" while nothing was said, Change after, nothing once the
      // buyer rated them.
      final bool asking = sale != null && sale.outcome == null;
      // The state says what became of it, so it never disagrees with the line under the title: "Sold", "Did not
      // sell", or "Deleted" while the seller has said nothing (or the sale is still being read).
      final String state = takenDownStateWord(sale, canceled: canceled, byStaff: byStaff);
      // That line is left out where the state has already said all of it ("Did not sell" under "Did not sell").
      final bool says = sale != null && sale.outcome != null && saleLineWords(sale) != state;
      final Widget? actions = sale == null || sale.locked || (notAsked && asking)
          ? null
          : DeskButton(
              key: Key(asking ? 'account-sale-ask-$id' : 'account-sale-change-$id'),
              label: asking ? saleLineWords(sale) : 'Change',
              semantics: asking
                  ? 'Did ${displayTitle(listing)} sell? Say who bought it.'
                  : 'Change what became of ${displayTitle(listing)}',
              height: AppDesk.rowControl,
              onTap: () => _ask(sale),
            );
      return DeskGroupTableRow(
        columns: columns,
        actionsWidth: widget.actionsWidth,
        // A click anywhere on the row opens the listing's page, as its picture and title do.
        onOpen: widget.onOpen,
        cells: <Widget>[
          _TableItem(
            listing: listing,
            spoken: '${displayTitle(listing)}, ${_inASentence(state)}. Opens it.',
            onOpen: widget.onOpen,
          ),
          PriceTag(
            amount: listing.currentPrice.toDouble(),
            size: PriceSize.small,
            perMonth: pricedPerMonth(ref.watch(categoryCatalogProvider), listing.categorySlug),
          ),
          LcmBadge(key: Key('account-down-state-$id'), label: state, tone: BadgeTone.sold),
          if (_Table.dated(columns)) _PostedCell(listing.postedAt),
        ],
        // Who it was sold to, under the title and as wide as the row has room for, so a sentence stays a line.
        underInset: _Table.underInset,
        under: <Widget>[
          if (says) Text(saleLineWords(sale), key: Key('account-sale-$id'), style: AppType.footnote),
          if (sale != null && sale.outcome != null && sale.locked)
            Text(
              saleLockedWords(sale),
              key: Key('account-sale-locked-$id'),
              style: AppType.footnote.copyWith(color: AppColors.inkSecondary),
            ),
          if (widget.actionsWidth == 0 && actions != null) _Table.actionsLine(actions),
        ],
        actions: widget.actionsWidth == 0 ? null : actions,
      );
    }

    // Change sits at the row's right end, where the rows above have Edit (under the words at large text sizes); so
    // does "Did it sell?" while nothing was said, in the same style.
    final Widget? change = sale == null || sale.locked || (notAsked && sale.outcome == null)
        ? null
        : sale.outcome == null
            ? _EditButton(
                key: Key('account-sale-ask-$id'),
                words: saleLineWords(sale),
                icon: null,
                label: 'Did ${displayTitle(listing)} sell? Say who bought it.',
                onTap: () => _ask(sale),
              )
            : _EditButton(
                key: Key('account-sale-change-$id'),
                words: 'Change',
                icon: null,
                label: 'Change what became of ${displayTitle(listing)}',
                onTap: () => _ask(sale),
              );
    final bool stacked = MediaQuery.textScalerOf(context).scale(1) > AppType.stackRowsAbove;
    final Widget row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppCards.myListingRow),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Semantics(
              button: true,
              // Spoken as its chip says it ("Sold", "Did not sell", "Deleted"), C19 of round 3.
              label: '${displayTitle(listing)}, '
                  '${_inASentence(takenDownStateWord(sale, canceled: canceled, byStaff: byStaff))}. Opens it.',
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onOpen,
                child: SizedBox(
                  width: AppCards.myListingThumbWidth,
                  height: AppCards.myListingThumbHeight,
                  child: ListingTile(
                    listing: listing,
                    corners: const BorderRadius.all(Radius.circular(AppRadius.thumb)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onOpen,
                    child: WholeWordText(
                      keepLastWordAttached(displayTitle(listing)),
                      maxLines: 2,
                      style: AppType.subheadStrong,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  // The same word as the laptop's State column ("Sold", "Did not sell", "Deleted"): P18, 2026-12-20.
                  LcmBadge(
                    key: Key('account-down-state-$id'),
                    label: takenDownStateWord(sale, canceled: canceled, byStaff: byStaff),
                    tone: BadgeTone.sold,
                  ),
                  if (sale != null && sale.outcome != null) ...<Widget>[
                    const SizedBox(height: AppSpace.s4),
                    Text(saleLineWords(sale), key: Key('account-sale-$id'), style: AppType.subhead),
                    if (sale.locked)
                      Text(
                        saleLockedWords(sale),
                        key: Key('account-sale-locked-$id'),
                        style: AppType.footnote.copyWith(color: AppColors.inkSecondary),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (change == null) return row;
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[row, Align(alignment: AlignmentDirectional.centerEnd, child: change)],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[Expanded(child: row), change],
    );
  }
}

/// "Edit" in link blue, with a 44 tap area, at the right end of a listing's row; or other [words] there ("Change" on
/// a deleted listing's row), with or without an [icon].
class _EditButton extends StatelessWidget {
  const _EditButton({
    required this.onTap,
    this.title,
    this.words = 'Edit',
    this.icon = AppIcons.edit,
    this.label,
    super.key,
  });

  /// The listing's title, for a screen reader's "Edit <title>".
  final String? title;
  final String words;
  final IconData? icon;

  /// What a screen reader is told instead of "Edit <title>".
  final String? label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final IconData? icon = this.icon;
    return Semantics(
      button: true,
      label: label ?? '$words $title',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget, minWidth: AppMetrics.minTapTarget),
          child: Center(
            widthFactor: 1,
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpace.s12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(icon, size: AppSpace.s16, color: AppColors.brandBlueBright),
                    const SizedBox(width: AppSpace.s4),
                  ],
                  Text(words, style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One quiet sentence filling a panel row (the empty "My listings").
class _QuietRow extends StatelessWidget {
  const _QuietRow({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppCards.formRow),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
        child: Text(text, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
      ),
    );
  }
}

/// The word in the State column of the laptop's table for a taken-down listing whose [sale] says what became of it:
/// "Sold" (to a student or to someone else), "Did not sell", or "Deleted" while the seller has said nothing (and
/// while the sale is not read yet). [canceled]: its auction was canceled by LCM staff while it had bids
/// (auction_words.dart, `staffCanceled`), so "Canceled" stands where "Deleted" would. [byStaff]: LCM staff took it
/// down, so its seller did not delete it.
String takenDownStateWord(ListingSale? sale, {bool canceled = false, bool byStaff = false}) => switch (sale?.outcome) {
      SaleOutcome.soldToStudent || SaleOutcome.soldToSomeoneElse => 'Sold',
      SaleOutcome.didNotSell => 'Did not sell',
      null => canceled ? canceledStateWord : (byStaff ? takenDownByStaffWord : 'Deleted'),
    };

const String takenDownByStaffWord = 'Taken down by LCM staff';

/// A state's [word] inside a sentence a screen reader says: "taken down by LCM staff".
String _inASentence(String word) => '${word[0].toLowerCase()}${word.substring(1)}';

/// The sizes and the columns of the laptop's MY LISTINGS table. The item takes the room the others leave.
abstract final class _Table {
  /// The table shows the day each listing was posted from this width up: under it that column would leave a title
  /// some hundred points, which breaks it into three or four short lines.
  static const double datedFrom = 720;

  /// The least room the titles keep while a row reads "Taken down by LCM staff": with less, the buttons go under the
  /// titles. (Without such a row this does not count: the titles then have 124 in a window 1024 wide.) In a window
  /// 1280 wide such a table leaves the titles 148, and it was looked at and judged right so on 2026-12-28: the buttons
  /// stay at the rows' end there, as on every other day.
  static const double leastTitleByStaff = 140;

  /// The picture at the start of a row.
  static const double thumbWidth = 56;
  static const double thumbHeight = 46;

  /// Where a title starts in its cell, and what is said under it.
  static const double underInset = thumbWidth + AppSpace.s12;

  static const double price = 72;

  /// As wide as "Did not sell" needs as a status word.
  static const double state = 92;

  /// As wide as "Taken down by LCM staff" needs.
  static const double stateByStaff = 164;

  /// As wide as "29 Sep 2026" needs.
  static const double posted = 84;

  /// As wide as Edit, the upright line and Delete need (My services keeps the same room for the same two).
  static const double actions = 132;

  /// As wide as "Did it sell?", the upright line and Delete need: the room every row keeps while one of them is an
  /// auction that ended with bids.
  static const double actionsWithAsk = 184;

  static List<DeskGroupColumn> columns({required double state, required bool dated}) => <DeskGroupColumn>[
        const DeskGroupColumn('Item'),
        const DeskGroupColumn('Price', width: price),
        DeskGroupColumn('State', width: state),
        if (dated) const DeskGroupColumn('Posted', width: posted),
      ];

  /// The room a title has in a table [width] wide with these [columns], and [actions] at the rows' end.
  static double titleRoom(double width, {required List<DeskGroupColumn> columns, required double actions}) =>
      columns.fold(
        width - 2 * AppDesk.tableSide - underInset - actions,
        (double room, DeskGroupColumn c) => room - (c.width ?? 0) - AppDesk.tableGap,
      );

  /// A row's buttons on a line of their own under its words.
  static Widget actionsLine(Widget actions) =>
      Padding(padding: const EdgeInsets.only(top: AppSpace.s8), child: actions);

  /// True when [columns] has the day a listing was posted.
  static bool dated(List<DeskGroupColumn> columns) => columns.length > 3;
}

/// The day a listing was posted, in the table's last column.
class _PostedCell extends StatelessWidget {
  const _PostedCell(this.posted);

  final DateTime posted;

  @override
  Widget build(BuildContext context) => Text(dateWords(posted), maxLines: 1, style: AppType.footnote);
}

/// The first cell of a row: the listing's picture and title. Both open the listing, as tapping the phone's row
/// does; the picture is the keyboard's stop for it.
class _TableItem extends StatefulWidget {
  const _TableItem({required this.listing, required this.spoken, required this.onOpen});

  final Listing listing;

  /// What a screen reader says for the picture.
  final String spoken;
  final VoidCallback onOpen;

  @override
  State<_TableItem> createState() => _TableItemState();
}

class _TableItemState extends State<_TableItem> {
  /// True while the mouse is on the picture or the title: the title is underlined, as a link is.
  bool _over = false;

  void _hover(bool over) {
    if (mounted && over != _over) setState(() => _over = over);
  }

  @override
  Widget build(BuildContext context) {
    final Listing listing = widget.listing;
    return Row(
      children: <Widget>[
        MouseRegion(
          onEnter: (_) => _hover(true),
          onExit: (_) => _hover(false),
          child: DeskPressable(
            onTap: widget.onOpen,
            semantics: widget.spoken,
            ringRadius: AppRadius.thumb,
            builder: (BuildContext context, DeskStates s) => SizedBox(
              width: _Table.thumbWidth,
              height: _Table.thumbHeight,
              child: ListingTile(
                listing: listing,
                corners: const BorderRadius.all(Radius.circular(AppRadius.thumb)),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.s12),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => _hover(true),
              onExit: (_) => _hover(false),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onOpen,
                child: WholeWordText(
                  keepLastWordAttached(displayTitle(listing)),
                  maxLines: 2,
                  style: AppType.subheadStrong.copyWith(
                    decoration: _over ? TextDecoration.underline : TextDecoration.none,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
