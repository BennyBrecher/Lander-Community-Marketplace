// A listing's own page. It slides in from the right over the tabs, and the picture from the card that was
// tapped travels across the screen and becomes the big picture at the top (a "hero"). Spec 4.6.
//
// Top to bottom: the picture, edge to edge under the clock, with glass buttons floating on it; a panel with the
// title and price; the auction panel (auctions only); the seller, with major, class year and whether their
// Lander account is verified; the description; the facts, with the pickup spot; a safety line. One glass
// capsule floats at the bottom holding the actions.
//
// THERE IS NO BACKEND YET. "Place bid" really places the bid, in the phone's memory (the price on this page goes
// up). Since slice 4 "Message seller" sends a real (in-memory) message into a conversation about this item (SRS 3.5),
// and "Make offer" sends the offer as a chat message ("Offer: $40"); the seller is told.
//
// The student the seller named as the buyer sees a quiet banner under the seller: "You bought this. Rate <seller>."
// (features/auth/presentation/seller_rating_banner.dart); nobody else sees one. A plain listing has a buyer only
// once it is taken down, and an auction once it has closed, so only then does the page ask.
//
// A listing its seller deleted is still openable from bookmarks for 30 days (SRS 3.2), and from a chat about it. Its
// page then opens with a banner saying it is no longer available, in words for whoever is looking (its seller, a
// student who bookmarked it, its buyer, a chat partner), and has no action bar at all: no message, bid or offer (SRS
// 4.1.2, "Unavailable saved content").
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/glass/glass.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/leave_page.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/chrome_backing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/price_tag.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/rating_line.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/seller_ratings.dart';
import '../../auth/presentation/seller_rating_banner.dart';
import '../../messages/presentation/message_someone.dart';
import '../data/category_catalog.dart';
import '../data/category_providers.dart';
import '../data/listing.dart';
import '../data/listing_chat.dart';
import '../data/listing_words.dart';
import '../data/listings_providers.dart';
import '../data/server_listings.dart';
import 'amount_sheet.dart';
import 'listing_card.dart';
import 'tiles/listing_tile.dart';
import 'tiles/tile_look.dart';

class ListingDetailScreen extends ConsumerStatefulWidget {
  const ListingDetailScreen({required this.listingId, this.source, this.stockIndex, super.key});

  final String listingId;

  /// Which card was tapped, so the right picture travels here. Null when the page was opened another way.
  final String? source;

  /// The paper that card's picture was cut from, so this page's picture matches it.
  final int? stockIndex;

  @override
  ConsumerState<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends ConsumerState<ListingDetailScreen> {
  final ScrollController _scroll = ScrollController();

  /// True once the picture has scrolled up past the clock. A ValueNotifier is a value that tells its
  /// listeners when it changes, so only the two things that care are redrawn, not the whole page.
  final ValueNotifier<bool> _pastPicture = ValueNotifier<bool>(false);

  /// How strongly the soft backing under the header is drawn, 0 to 1. It comes in over the last 60 points of
  /// scrolling before the panel's first line reaches the header's soft edge, so it never switches on in a jump
  /// and no line of the panel ever reaches the back button unblurred.
  final ValueNotifier<double> _topBacking = ValueNotifier<double>(0);

  /// The scroll distance over which the top backing comes in.
  static const double _backingRamp = 60;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    // Opening a listing is what "viewing history" records; Home's first row is built from it. It is done just
    // after the first frame, because a provider must not be changed while the page is still being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(viewingHistoryProvider.notifier).record(widget.listingId);
      // Server build: a row in Home's list is short (no description, no seller name), so opening a listing fetches
      // the rest, and a listing opened by its address is fetched for the first time.
      if (usesServer) unawaited(ref.read(serverListingsProvider.notifier).load(widget.listingId));
    });
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    _pastPicture.dispose();
    _topBacking.dispose();
    super.dispose();
  }

  void _onScroll() {
    final double clock = MediaQuery.paddingOf(context).top;
    _pastPicture.value = _scroll.offset > AppCards.detailTileHeight - clock - AppSpace.s40;
    // The panel's first line (24 into the panel) reaches the soft edge under the header at this scroll offset.
    final double firstLine = AppCards.detailTileHeight - AppCards.detailPanelOverlap + AppSpace.s24;
    final double full = firstLine - PushedPage.headerBottom(context) - AppMetrics.chromeFade;
    _topBacking.value = ((_scroll.offset - (full - _backingRamp)) / _backingRamp).clamp(0, 1).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final Listing? listing = ref.watch(listingByIdProvider(widget.listingId));
    if (listing == null) {
      return const PushedPage(
        title: 'Listing',
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: EmptyState(
              icon: AppIcons.search,
              title: 'This listing is gone',
              message: 'It may have been sold or taken down. Go back to keep browsing.',
            ),
          ),
        ],
      );
    }

    final TileLook look = TileLook.forId(listing.id, stockIndex: widget.stockIndex);
    final EdgeInsets safe = MediaQuery.paddingOf(context);

    return GlassSchemeScope(
      scheme: GlassScheme.light,
      child: ValueListenableBuilder<bool>(
        valueListenable: _pastPicture,
        builder: (BuildContext context, bool pastPicture, Widget? page) => GlassScaffold(
          backgroundColor: AppColors.canvas,
          // The clock and battery icons must be readable on whatever is under them: light over a dark-blue
          // picture, dark over everything else.
          // A seller's photo gets a soft shade at its top (below), so the icons are light on it too.
          statusBarStyle: (look.isDark || listing.photo != null) && !pastPicture
              ? GlassStatusBarStyle.light
              : GlassStatusBarStyle.dark,
          edgeFade: false,
          // The soft backing: at the bottom always, so the page fades out before it reaches the action bar; at
          // the top it comes in as the picture scrolls away (the picture is meant to be seen under the clock).
          bodyOverlays: <Widget>[
            Positioned.fill(
              child: ValueListenableBuilder<double>(
                valueListenable: _topBacking,
                builder: (BuildContext context, double strength, Widget? _) => ChromeBacking(
                  topCover: PushedPage.headerBottom(context),
                  topStrength: strength,
                  // A deleted listing has no action bar, so only the home bar's strip is covered: no empty band is
                  // kept where the bar would be, over what is under it.
                  bottomCover: listing.isAvailable ? AppCards.actionBarHeight + AppCards.actionBarBottomGap : null,
                ),
              ),
            ),
          ],
          appBar: _FloatingButtons(listing: listing),
          // A deleted listing has nothing to act on, so it has no action bar at all.
          bottomBar: listing.isAvailable ? _ActionBar(listing: listing) : null,
          bottomBarHeight: listing.isAvailable ? AppCards.actionBarHeight + AppCards.actionBarBottomGap : 0,
          body: page!,
        ),
        child: CustomScrollView(
          controller: _scroll,
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: Stack(
                children: <Widget>[
                  // The picture: the very same one as on the card, arriving by hero.
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: AppCards.detailTileHeight,
                    child: Hero(
                      tag: tileHeroTag(listing.id, widget.source ?? 'page'),
                      flightShuttleBuilder: tileFlightShuttle,
                      child: ListingTile(
                        key: const Key('detail-tile'),
                        listing: listing,
                        stockIndex: look.stockIndex,
                        corners: BorderRadius.zero,
                      ),
                    ),
                  ),
                  // A photo can be any colour, so a shade across its top keeps the white clock readable on it.
                  if (listing.photo != null)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: safe.top + AppMetrics.headerHeight,
                      child: const IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: <Color>[AppColors.photoShade, AppColors.shadowClear],
                            ),
                          ),
                        ),
                      ),
                    ),
                  // The panel rides up 28 over the bottom of the picture.
                  Padding(
                    padding: const EdgeInsets.only(top: AppCards.detailTileHeight - AppCards.detailPanelOverlap),
                    child: _Panel(listing: listing),
                  ),
                ],
              ),
            ),
            // Room under the last line, so it scrolls fully clear of the action bar and of the soft edge above it.
            // With no action bar (a deleted listing) it is the room any pushed page leaves at its end.
            SliverPadding(
              padding: EdgeInsets.only(
                bottom: listing.isAvailable
                    ? safe.bottom + AppCards.actionBarHeight + AppCards.actionBarBottomGap + AppMetrics.chromeFade
                    : safe.bottom + AppSpace.s40,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// How much tint the two buttons on the picture carry: `sheet`, a white frost thick enough that the button is
/// the same near-white disc on every picture. The clearest glass (`clear`, 45 % white) took on the picture's own
/// colour: over a deep-blue picture it turned a loud periwinkle, and over a yellow one a cream.
const GlassTier pictureButtonTier = GlassTier.sheet;

/// The glass buttons floating on the picture: back on the left, save on the right.
///
/// There is no share button yet. Sharing needs the phone's share sheet, which needs a package the app does not
/// have; the design rule is to leave a control out until it works (spec 8, rule 24).
class _FloatingButtons extends StatelessWidget implements PreferredSizeWidget {
  const _FloatingButtons({required this.listing});

  final Listing listing;

  @override
  Size get preferredSize => const Size.fromHeight(AppMetrics.headerHeight);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: AppMetrics.headerHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.chromeInset),
          child: Row(
            children: <Widget>[
              LcmGlassIconButton(
                key: const Key('page-back'),
                label: 'Back',
                icon: AppIcons.back,
                tier: pictureButtonTier,
                onPressed: () => leavePage(context),
              ),
              const Spacer(),
              _GlassSaveButton(listing: listing),
            ],
          ),
        ),
      ),
    );
  }
}

/// The save button on the listing's page: a glass button holding the same bookmark as every card. Saved = a
/// solid flame disc with a filled bookmark inside the glass.
class _GlassSaveButton extends ConsumerWidget {
  const _GlassSaveButton({required this.listing});

  final Listing listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Server build: bookmarks are not connected to the server yet (see save_disc.dart).
    if (usesServer) return const SizedBox.shrink();
    final bool saved = ref.watch(
      savedListingIdsProvider.select((Set<String> ids) => ids.contains(listing.id)),
    );
    return LcmGlassIconButton(
      key: const Key('detail-save'),
      tier: pictureButtonTier,
      label: saved ? 'Remove ${listing.title} from Bookmarks' : 'Bookmark ${listing.title}',
      onPressed: () {
        playHaptic(ref, Haptic.light);
        ref.read(savedListingIdsProvider.notifier).toggle(listing.id);
      },
      child: AnimatedContainer(
        duration: AppMotion.press,
        width: AppMetrics.avatarDisc,
        height: AppMetrics.avatarDisc,
        decoration: ShapeDecoration(
          color: saved ? AppColors.brandFlame : AppColors.transparent,
          shape: const CircleBorder(),
        ),
        child: Icon(
          saved ? AppIcons.savedOn : AppIcons.savedOff,
          size: saved ? AppMetrics.discIcon : AppMetrics.chromeIcon,
          color: saved ? AppColors.brandBlueDeep : AppColors.ink,
        ),
      ),
    );
  }
}

/// Everything under the picture.
class _Panel extends ConsumerWidget {
  const _Panel({required this.listing});

  final Listing listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime now = ref.watch(listingsNowProvider);
    final Auction? auction = listing.auction;
    final CategoryCatalog catalog = ref.watch(categoryCatalogProvider);
    final bool perMonth = pricedPerMonth(catalog, listing.categorySlug);

    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: AppColors.canvas,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.detail)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!listing.isAvailable) ...<Widget>[
            const SizedBox(height: AppSpace.s20),
            _UnavailableBanner(listing: listing, daysLeft: listing.daysLeftInBookmarks(now)),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s24, AppSpace.gutter, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        kickerChoices(listing, catalog, showCategory: true).first,
                        style: AppType.kicker,
                      ),
                    ),
                    Text(postedAgo(listing.postedAt, now), style: AppType.footnote),
                  ],
                ),
                const SizedBox(height: AppSpace.s8),
                Semantics(
                  header: true,
                  child: Text(listing.title, key: const Key('detail-title'), style: AppType.title1),
                ),
                const SizedBox(height: AppSpace.s12),
                // A Wrap, not a Row: at a huge text size "top bid" moves under the price instead of running off
                // the edge.
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: AppSpace.s8,
                  children: <Widget>[
                    PriceTag(
                      key: const Key('detail-price'),
                      amount: listing.currentPrice.toDouble(),
                      size: PriceSize.display,
                      perMonth: perMonth,
                    ),
                    if (auction != null)
                      Padding(
                        // Sits on the price's baseline, near enough: the display size's descent is 7.
                        padding: const EdgeInsets.only(bottom: AppSpace.s4 + AppSpace.s2),
                        child: Text(auction.bidCount == 0 ? 'starting bid' : 'top bid', style: AppType.subhead),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (auction != null && listing.isAvailable) ...<Widget>[
            const SizedBox(height: AppSpace.s16),
            _AuctionPanel(listing: listing, now: now),
          ],
          const SizedBox(height: AppSpace.s16),
          _SellerPanel(seller: listing.seller),
          if (_mayHaveBuyer(listing, now) && listing.seller.id != ref.watch(currentStudentProvider).id)
            SellerRatingBanner(
              listingId: listing.id,
              keyPrefix: 'detail-bought',
              // Lined up with the seller's panel above it, which keeps the panels' inset from the screen's edges.
              padding: const EdgeInsets.fromLTRB(AppSpace.chromeInset, AppSpace.s12, AppSpace.chromeInset, 0),
            ),
          const SizedBox(height: AppSpace.groupGap),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Semantics(header: true, child: const Text('ABOUT THIS ITEM', style: AppType.kicker)),
                const SizedBox(height: AppSpace.s8),
                Text(
                  listing.description.isEmpty ? 'The seller did not add a description.' : listing.description,
                  style: AppType.bodyReading,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.groupGap),
          GroupedPanel(
            label: 'The facts',
            dividers: true,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
            children: <Widget>[
              FactRow(label: 'Category', value: catalog.shownNameOf(listing.categorySlug)),
              if (!perMonth) FactRow(label: 'Condition', value: listing.condition.label),
              if (listing.course != null) FactRow(label: 'Course', value: listing.course!),
              if (listing.majors.isNotEmpty) FactRow(label: 'Useful for', value: listing.majors.join(', ')),
              // A listing from the server has no pickup spot (the design's listing table has no column for one).
              if (listing.pickupSpot.isNotEmpty)
                FactRow(
                  key: const Key('detail-pickup'),
                  label: 'Pickup spot',
                  value: listing.pickupSpot,
                  icon: AppIcons.pickup,
                ),
              FactRow(label: 'Posted', value: postedAgo(listing.postedAt, now).replaceFirst('Posted ', '')),
            ],
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s16, AppSpace.gutter, 0),
            child: Text(
              'Meet somewhere public on campus. Never pay before you have seen the item.',
              style: AppType.footnote,
            ),
          ),
        ],
      ),
    );
  }
}

/// True when [listing] can have a buyer to rate its seller: it was taken down (a seller names a buyer then), or it is
/// an auction that has closed.
bool _mayHaveBuyer(Listing listing, DateTime now) =>
    !listing.isAvailable || (listing.auction != null && !listing.auction!.isLiveAt(now));

/// Auctions only: how long is left, the bar that shows it, and what the next bid must be.
class _AuctionPanel extends StatelessWidget {
  const _AuctionPanel({required this.listing, required this.now});

  final Listing listing;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final Auction auction = listing.auction!;
    final bool live = auction.isLiveAt(now);
    final Duration left = auction.endsAt.difference(now);
    return GroupedPanel(
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(live ? 'ENDS IN' : 'AUCTION', style: AppType.kicker),
                    Text(
                      live ? countdownWords(left) : 'Ended',
                      key: const Key('detail-countdown'),
                      semanticsLabel: live ? countdownSpoken(left) : 'Ended',
                      style: AppType.countdown,
                    ),
                  ],
                ),
              ),
            ),
            if (live) const LcmBadge(label: 'Live', tone: BadgeTone.live, pulse: false),
          ],
        ),
        const SizedBox(height: AppSpace.s12),
        TimeBar(share: shareOfTimeLeft(listing, now), rounded: true),
        const SizedBox(height: AppSpace.s12),
        Text(
          live
              ? '${bidCountWords(auction.bidCount)} · next bid at least '
                  '${PriceTag.format(nextBidFloor(listing).toDouble())}'
              : '${bidCountWords(auction.bidCount)} · bidding has closed',
          key: const Key('detail-next-bid'),
          style: AppType.footnote,
        ),
        const SizedBox(height: AppSpace.s4),
        Text(
          'Bids go up by at least ${PriceTag.format(auction.minIncrease.toDouble())} · ends '
          '${endTimeWords(auction.endsAt, now)}',
          key: const Key('detail-auction-rules'),
          style: AppType.footnote,
        ),
      ],
    );
  }
}

/// Who is looking at a deleted listing's page, for what its banner says.
enum UnavailableViewer {
  /// The student who deleted it.
  seller,

  /// A student who bookmarked it and is not its named buyer.
  bookmarked,

  /// Its named buyer, who bookmarked it too.
  bookmarkedBuyer,

  /// A student who bookmarked it, while LCM has not yet said whether they are its buyer.
  bookmarkedChecking,

  /// Anyone else who can open it: its named buyer, or someone who chatted with the seller about it.
  fromChat,
}

/// What the banner on a deleted listing's page says under "Item No Longer Available", to [viewer], with [daysLeft]
/// whole days before it is gone for good. Never that it cannot be bought to the student the seller named as buyer.
String unavailableWords(UnavailableViewer viewer, int daysLeft) {
  final String days = daysLeft == 1 ? '1 more day' : '$daysLeft more days';
  return switch (viewer) {
    UnavailableViewer.seller =>
      'You deleted this listing. It is gone for good in ${daysLeft == 1 ? '1 day' : '$daysLeft days'}.',
    UnavailableViewer.bookmarked => 'The seller deleted this listing, so it cannot be messaged, bid on or bought. It '
        'stays in your bookmarks for $days, then it is gone for good.',
    UnavailableViewer.bookmarkedBuyer => 'The seller deleted this listing. It stays in your bookmarks and opens from '
        'your chat for $days, then it is gone for good.',
    UnavailableViewer.bookmarkedChecking =>
      'The seller deleted this listing. It stays in your bookmarks for $days, then it is gone for good.',
    UnavailableViewer.fromChat =>
      'The seller deleted this listing. It opens from your chat for $days, then it is gone for good.',
  };
}

/// The banner at the top of a deleted listing's page: what happened, in words, and how long the page can still be
/// opened, said to whoever is looking (the seller, a student who bookmarked it, its buyer or a chat partner). Not
/// red: nothing went wrong, the seller took it down.
class _UnavailableBanner extends ConsumerStatefulWidget {
  const _UnavailableBanner({required this.listing, required this.daysLeft});

  final Listing listing;
  final int daysLeft;

  @override
  ConsumerState<_UnavailableBanner> createState() => _UnavailableBannerState();
}

class _UnavailableBannerState extends ConsumerState<_UnavailableBanner> {
  /// True when the student looking is the buyer the seller named; null until LCM has said.
  bool? _buyer;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final SellerRatingAnswer answer = await ref.read(sellerRatingsApiProvider).status(widget.listing.id);
    if (!mounted) return;
    setState(() => _buyer = switch (answer) {
          SellerRatingLoaded(:final SellerRatingStatus status) => status.isBuyer,
          SellerRatingNotLoaded() => false,
        });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<Object?>(sellerRatingsChangedProvider, (_, _) => unawaited(_load()));
    final bool mine = widget.listing.seller.id == ref.watch(currentStudentProvider).id;
    final bool bookmarked = ref.watch(
      savedListingIdsProvider.select((Set<String> ids) => ids.contains(widget.listing.id)),
    );
    // A bookmarked page is told it cannot be bought only once LCM has said the student is not its buyer.
    final UnavailableViewer viewer = mine
        ? UnavailableViewer.seller
        : !bookmarked
            ? UnavailableViewer.fromChat
            : switch (_buyer) {
                null => UnavailableViewer.bookmarkedChecking,
                true => UnavailableViewer.bookmarkedBuyer,
                false => UnavailableViewer.bookmarked,
              };
    // Inset as the seller's panel and the buyer's banner under it are, so the three share their left and right edges.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.chromeInset),
      child: Container(
        key: const Key('detail-unavailable'),
        padding: const EdgeInsets.all(AppSpace.s16),
        decoration: const ShapeDecoration(
          color: AppColors.statusSoldFill,
          shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
        ),
        child: MergeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(AppIcons.unavailable, size: AppMetrics.discIcon, color: AppColors.ink),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(header: true, child: const Text('Item No Longer Available', style: AppType.headline)),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      unavailableWords(viewer, widget.daysLeft),
                      key: const Key('detail-unavailable-words'),
                      style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The seller: who they are, what they study, when they graduate, whether their Lander account is verified, and, since
/// slice 5, their rating from settled Looking For posts (SRS 3.7), when anyone has rated them. In the server build it
/// is the number the listing's own answer carries for the seller.
class _SellerPanel extends ConsumerWidget {
  const _SellerPanel({required this.seller});

  final Seller seller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RatingSummary? rating = seller.rating ?? ref.watch(ratingSummaryProvider(seller.id));
    return GroupedPanel(
      key: const Key('detail-seller'),
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpace.s40 + AppSpace.s8),
          child: Row(
            children: <Widget>[
              ExcludeSemantics(child: AccountAvatar(initials: initialsFromName(seller.name), size: 48)),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(seller.name, style: AppType.headline),
                    // The class year is left out when it is not known (a new account is not asked it).
                    // The major is left out too when it is not known (the server names a seller by username only).
                    if (seller.major.isNotEmpty)
                      Text(
                        seller.classYear == null ? seller.major : '${seller.major} · Class of ${seller.classYear}',
                        style: AppType.footnote,
                      ),
                    if (rating != null)
                      RatingLine(key: const Key('detail-seller-rating'), words: rating.words, spoken: rating.spoken),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              _VerifiedChip(verified: seller.verified),
            ],
          ),
        ),
      ],
    );
  }
}

/// Says in WORDS whether the seller's Lander account was confirmed. An icon or a colour alone would not do:
/// colour is never the only signal (spec 7).
class _VerifiedChip extends StatelessWidget {
  const _VerifiedChip({required this.verified});

  final bool verified;

  @override
  Widget build(BuildContext context) {
    final Color words = verified ? AppColors.brandBlue : AppColors.statusSoldText;
    return Semantics(
      label: verified ? 'Verified Lander student' : 'Not verified yet',
      excludeSemantics: true,
      child: Container(
        key: const Key('detail-verified'),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s4),
        decoration: ShapeDecoration(
          color: verified ? AppColors.emblemFill : AppColors.statusSoldFill,
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (verified) ...<Widget>[
              Icon(AppIcons.verified, size: AppSpace.s16, color: words),
              const SizedBox(width: AppSpace.s4),
            ],
            Text(
              verified ? 'Verified' : 'Not verified',
              style: AppType.caption.copyWith(color: words, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

/// The capsule floating at the bottom: ONE piece of glass holding ONE solid blue button, and beside it a
/// quieter second action.
///
///   an auction still running   Message | Place bid
///   a fixed price              Make offer | Message seller
///   free, or an ended auction  Message seller
///   the student's own listing  no buttons: you cannot message or bid against yourself
class _ActionBar extends ConsumerWidget implements PreferredSizeWidget {
  const _ActionBar({required this.listing});

  final Listing listing;

  @override
  Size get preferredSize => const Size.fromHeight(AppCards.actionBarHeight + AppCards.actionBarBottomGap);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime now = ref.watch(listingsNowProvider);
    final bool own = listing.seller.id == ref.watch(currentStudentProvider).id;
    final bool liveAuction = listing.auction?.isLiveAt(now) ?? false;
    final bool canOffer = listing.auction == null && !listing.isFree;

    void message() => unawaited(
          showMessageSheetTo(
            context,
            peerId: listing.seller.id,
            peerName: listing.seller.name,
            subject: listingChatSubject(listing),
          ),
        );
    void amount() => unawaited(showAmountSheet(context, listing: listing));

    final List<Widget> actions;
    if (own) {
      actions = <Widget>[
        const Expanded(
          child: Center(child: Text('This is your listing', style: AppType.headline)),
        ),
      ];
    } else if (liveAuction) {
      actions = <Widget>[
        _QuietButton(key: const Key('detail-message'), label: 'Message', onTap: message),
        const SizedBox(width: AppCards.actionBarInnerGap),
        Expanded(
          child: MainButton(key: const Key('detail-bid'), label: 'Place bid', onPressed: amount),
        ),
      ];
    } else {
      actions = <Widget>[
        if (canOffer) ...<Widget>[
          _QuietButton(key: const Key('detail-offer'), label: 'Make offer', onTap: amount),
          const SizedBox(width: AppCards.actionBarInnerGap),
        ],
        Expanded(
          child: MainButton(key: const Key('detail-message'), label: 'Message seller', onPressed: message),
        ),
      ];
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.chromeInset,
        0,
        AppSpace.chromeInset,
        AppCards.actionBarBottomGap,
      ),
      child: LcmGlassSurface(
        key: const Key('detail-action-bar'),
        tier: GlassTier.chrome,
        radius: AppRadius.sheet,
        height: AppCards.actionBarHeight,
        padding: const EdgeInsets.all(AppCards.actionBarInnerGap),
        // Text inside chrome stops growing at 130 %, so the two buttons always fit side by side.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: AppType.chromeMaxTextScale,
          child: Row(children: actions),
        ),
      ),
    );
  }
}

/// The second action in the bar: a flat grey pill with dark words. Quiet on purpose, so the solid blue button
/// beside it stays the one thing the eye goes to.
class _QuietButton extends StatelessWidget {
  const _QuietButton({required this.label, required this.onTap, super.key});

  final String label;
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
        child: Container(
          constraints: const BoxConstraints(minHeight: AppCards.actionButton),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
          alignment: Alignment.center,
          decoration: const ShapeDecoration(color: AppColors.quietFill, shape: StadiumBorder()),
          child: Text(label, maxLines: 1, style: AppType.headline),
        ),
      ),
    );
  }
}
