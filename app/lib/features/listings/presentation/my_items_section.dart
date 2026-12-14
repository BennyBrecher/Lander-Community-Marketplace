// The Account page's items section (SRS 4.1.4, owner management): the three numbers, "Post a listing", MY
// LISTINGS (each with its status word and an Edit button, SRS 3.2) and the usual pickup spot.
//
// It lives in the listings world and is handed to the Account page by the router, so the Account page itself
// imports neither listings nor businesses (it is a "frame"; see docs/srs-conformance-plan.md, section 2.3).
// Moved here from account_screen.dart on 2026-10-25 without changing what it shows, except that "Saved" is now
// "Bookmarks".
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/price_tag.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../data/bookmarked_listings.dart';
import '../data/category_providers.dart';
import '../data/listing.dart';
import '../data/listing_words.dart';
import '../data/listings_providers.dart';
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

class MyItemsSection extends ConsumerWidget {
  const MyItemsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Listing> mine = ref.watch(myListingsProvider);
    final int bookmarked = ref.watch(savedListingsProvider).length;
    final int viewed = ref.watch(viewingHistoryProvider).length;
    final String? pickup = ref.watch(usualPickupSpotProvider);
    final DateTime now = ref.watch(listingsNowProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  _StatPanel(key: const Key('account-stat-listings'), number: mine.length, word: 'Listings'),
                  const SizedBox(width: AppSpace.cardGap),
                  // Bookmarks are not connected to the server yet, so the server build shows no count of them.
                  if (!usesServer) ...<Widget>[
                    _StatPanel(key: const Key('account-stat-saved'), number: bookmarked, word: 'Bookmarks'),
                    const SizedBox(width: AppSpace.cardGap),
                  ],
                  _StatPanel(key: const Key('account-stat-viewed'), number: viewed, word: 'Viewed'),
                ],
              ),
              const SizedBox(height: AppSpace.s24),
              // SRS 3.2: posting starts from the '+' on Home or from this button.
              MainButton(
                key: const Key('account-post'),
                label: 'Post a listing',
                height: 52,
                onPressed: () {
                  playHaptic(ref, Haptic.selection);
                  context.push(RoutePaths.postListing);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.groupGap),
        GroupedPanel(
          label: 'My listings',
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
          dividers: true,
          children: <Widget>[
            if (mine.isEmpty)
              const _QuietRow(
                key: Key('account-no-listings'),
                text: 'Nothing posted yet. Your listings will show here.',
              )
            else
              for (final Listing listing in mine)
                _MyListingRow(
                  listing: listing,
                  now: now,
                  onOpen: () => context.push(RoutePaths.listing(listing.id, from: 'account')),
                  onEdit: () {
                    playHaptic(ref, Haptic.selection);
                    context.push(RoutePaths.editListing(listing.id));
                  },
                ),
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

/// One of the three numbers: a big figure over a word, on a white panel.
class _StatPanel extends StatelessWidget {
  const _StatPanel({required this.number, required this.word, super.key});

  final int number;
  final String word;

  @override
  Widget build(BuildContext context) {
    // MergeSemantics: a screen reader says "3 Listings" as one thing.
    return Expanded(
      child: MergeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: AppCards.statPanelHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s12),
          decoration: const ShapeDecoration(
            color: AppColors.surface,
            shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text('$number', style: AppType.title2.copyWith(fontFeatures: AppType.price.fontFeatures)),
              const SizedBox(height: AppSpace.s2),
              Text(word, maxLines: 1, style: AppType.footnote),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of the student's own listings: its small picture, title, price, a status word, and Edit.
class _MyListingRow extends ConsumerWidget {
  const _MyListingRow({required this.listing, required this.now, required this.onOpen, required this.onEdit});

  final Listing listing;
  final DateTime now;
  final VoidCallback onOpen;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Auction? auction = listing.auction;
    // The status is a WORD (spec 7): a listing that is up is Active; an auction that closed has Ended.
    final (String status, BadgeTone tone) = auction != null && !auction.isLiveAt(now)
        ? ('Ended', BadgeTone.sold)
        : ('Active', BadgeTone.active);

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
    final Widget edit =
        _EditButton(key: Key('account-edit-${listing.id}'), title: displayTitle(listing), onTap: onEdit);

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

/// "Edit" in link blue, with a 44 tap area, at the right end of a listing's row.
class _EditButton extends StatelessWidget {
  const _EditButton({required this.title, required this.onTap, super.key});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Edit $title',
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
                  const Icon(AppIcons.edit, size: AppSpace.s16, color: AppColors.brandBlueBright),
                  const SizedBox(width: AppSpace.s4),
                  Text('Edit', style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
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
