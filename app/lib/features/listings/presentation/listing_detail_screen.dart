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
//
// IN THE STUDENTS' LAPTOP FRAME the page is two columns under a bar with Back and the bookmark button:
//   left:   the picture at a sensible size, then "About this item" and the facts;
//   right:  the banner of a deleted listing, the title and price, the auction panel, the actions as buttons as wide
//           as their words right under the price (the phone's floating capsule), the seller, the buyer's banner
//           and the safety line.
// The same panels, banners, words and buttons as the phone ([_DeskListing]); the message and the bid or offer open
// as dialogs. What differs for WHO IS LOOKING:
//   - the student who posted it gets, where a buyer's buttons would be, "This is your listing" and "Edit listing"
//     (the edit form holds Delete and "Did it sell?"), and none of what is only for a buyer: no Bookmark button, no
//     safety line. (The phone shows the seller the line alone, and its edit is on Account; it is left as it is.)
//   - the student who bought it gets no Bookmark button and no safety line either: there is nothing left to buy.
// And the small things two columns bring out: "Posted 2h ago" is said once (beside the title, not again in the
// facts), the message button reads "Message seller" on an auction too, and words that belong together stay on one
// line ("Class of 2029", "Jan–Jun").
//
// "STUDENTS MAY BE LOOKING FOR THIS" (2026-12-17). The student who posted an available listing gets one more line on
// its page, on a phone under the price and on a laptop under "Edit listing": how many open Looking For requests it
// may answer, which opens the list of them with a way to message each student. The line is the Bounty Board's, not
// this page's: listings know nothing of requests (AGENTS.md rule 7), so the router hands the page the line
// ([ListingDetailScreen.requestsLine]) and the page tells it only the listing's id and title. When the page opens
// straight from the post form after a NEW listing ([justPostedListingProvider]), it tells the line so, and the list
// then opens by itself once. With nobody looking the line takes no room.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/backend/server_bookmarks.dart';
import '../../../core/glass/glass.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/leave_page.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart' show unbroken;
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/chrome_backing.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/price_tag.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/rating_line.dart';
import '../../../core/widgets/student_desk.dart';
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
import '../data/server_saved_listings.dart';
import 'amount_sheet.dart';
import 'listing_card.dart';
import 'save_disc.dart';
import 'tiles/listing_tile.dart';
import 'tiles/tile_look.dart';

/// The line the seller's own listing page shows when students may be looking for the listing (see the top of this
/// file). The router hands it in; this page calls it with the listing's [id], [title] and [details] (its description),
/// with [announce] true when the listing was posted a moment ago (the line then opens its list by itself and calls
/// [onAnnounced]), and with the [padding] to keep around the line when it shows.
typedef ListingRequestsLine = Widget Function({
  required String id,
  required String title,
  required String details,
  required bool announce,
  required VoidCallback onAnnounced,
  required EdgeInsets padding,
});

/// The id of the listing that was posted a moment ago, from the moment the post form hands over to the listing's page
/// until that page has opened (it reads it once, then clears it). Null the rest of the time: a listing's page opened
/// any other way says nothing was just posted.
/// What the page says where a listing has no description: to its seller, that they added none; to anyone else, that
/// the seller did not.
String noDescriptionWords({required bool own}) =>
    own ? 'You did not add a description.' : 'The seller did not add a description.';

class JustPostedListing extends Notifier<String?> {
  @override
  String? build() => null;

  /// The post form: [id] was posted, and its page opens next.
  void posted(String id) => state = id;

  /// The listing's page has opened and read it.
  void clear() => state = null;
}

final NotifierProvider<JustPostedListing, String?> justPostedListingProvider =
    NotifierProvider<JustPostedListing, String?>(JustPostedListing.new);

class ListingDetailScreen extends ConsumerStatefulWidget {
  const ListingDetailScreen({required this.listingId, this.source, this.stockIndex, this.requestsLine, super.key});

  final String listingId;

  /// Which card was tapped, so the right picture travels here. Null when the page was opened another way.
  final String? source;

  /// The paper that card's picture was cut from, so this page's picture matches it.
  final int? stockIndex;

  /// For the student who posted the listing: the line that says students may be looking for it (the Bounty Board's;
  /// the router hands it in). Left out, the page has no such line.
  final ListingRequestsLine? requestsLine;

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

  /// True when the page opened straight from the post form after this listing was posted, until the line that lists
  /// who may be looking for it has opened its list by itself (once).
  bool _justPosted = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _justPosted = ref.read(justPostedListingProvider) == widget.listingId;
    // Opening a listing is what "viewing history" records; Home's first row is built from it. It is done just
    // after the first frame, because a provider must not be changed while the page is still being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Read above; cleared here, so the next opening of this page says nothing was just posted.
      if (_justPosted) ref.read(justPostedListingProvider.notifier).clear();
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
    // Server build: a bookmark change the server refused has already been put back; say why, once (save_disc.dart).
    if (usesServer) {
      ref.listen<BookmarkTrouble?>(
        savedListingTroubleProvider,
        (_, BookmarkTrouble? trouble) => sayBookmarkTrouble(context, trouble),
      );
    }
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
    // The seller's line about who may be looking for the listing, at [padding], or nothing: only for the student who
    // posted it, while it is up, and only when the router handed the line in.
    final ListingRequestsLine? line = widget.requestsLine;
    final bool own = listing.seller.id == ref.watch(currentStudentProvider).id;
    Widget requestsLine(EdgeInsets padding) => line == null || !own || !listing.isAvailable
        ? const SizedBox.shrink()
        : line(
            id: listing.id,
            title: listing.title,
            details: listing.description,
            announce: _justPosted,
            onAnnounced: () => _justPosted = false,
            padding: padding,
          );
    // The laptop's two columns (see the top of this file).
    if (StudentDesk.of(context)) {
      return _DeskListing(listing: listing, stockIndex: look.stockIndex, requestsLine: requestsLine);
    }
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
                    child: _Panel(listing: listing, requestsLine: requestsLine),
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

/// The page in the students' laptop frame: two columns under a bar. See the top of this file.
class _DeskListing extends ConsumerStatefulWidget {
  const _DeskListing({required this.listing, required this.stockIndex, required this.requestsLine});

  final Listing listing;
  final int stockIndex;

  /// The seller's line about who may be looking for the listing, at the padding given (nothing for anyone else).
  final Widget Function(EdgeInsets padding) requestsLine;

  /// The widest the two columns grow together, and the gap between them.
  static const double width = 1120;
  static const double gap = AppSpace.s32;

  /// The picture's shape (4 to 3) and the tallest it is drawn.
  static const double pictureShape = 4 / 3;
  static const double pictureMost = 480;

  @override
  ConsumerState<_DeskListing> createState() => _DeskListingState();
}

class _DeskListingState extends ConsumerState<_DeskListing> {
  /// True when the student looking is the buyer the seller named (or the auction's winner); null until LCM has said.
  /// Only asked about a listing that can have a buyer, and never about the student's own.
  bool? _buyer;

  /// The listing [_buyer] was asked about, and whether it could have a buyer then.
  String? _askedFor;
  bool _askedWhenSold = false;

  Future<void> _askWhetherBuyer() async {
    final String id = widget.listing.id;
    final SellerRatingAnswer answer = await ref.read(sellerRatingsApiProvider).status(id);
    if (!mounted || id != widget.listing.id) return;
    setState(() => _buyer = switch (answer) {
          SellerRatingLoaded(:final SellerRatingStatus status) => status.isBuyer,
          SellerRatingNotLoaded() => false,
        });
  }

  @override
  Widget build(BuildContext context) {
    final Listing listing = widget.listing;
    final int stockIndex = widget.stockIndex;
    const double pictureShape = _DeskListing.pictureShape;
    const double pictureMost = _DeskListing.pictureMost;
    final DateTime now = ref.watch(listingsNowProvider);
    final Auction? auction = listing.auction;
    final CategoryCatalog catalog = ref.watch(categoryCatalogProvider);
    final bool perMonth = pricedPerMonth(catalog, listing.categorySlug);
    final bool own = listing.seller.id == ref.watch(currentStudentProvider).id;
    // A listing has a buyer only once it is taken down or its auction has closed; then LCM is asked whether that
    // is the student looking (again when the listing changes, or a sale or rating is said elsewhere).
    final bool sold = !own && _mayHaveBuyer(listing, now);
    ref.listen<Object?>(sellerRatingsChangedProvider, (_, _) {
      if (_askedWhenSold) unawaited(_askWhetherBuyer());
    });
    if (_askedFor != listing.id || _askedWhenSold != sold) {
      _askedFor = listing.id;
      _askedWhenSold = sold;
      _buyer = sold ? null : false;
      // Asked once this build is over: nothing is read from LCM while the page is still being drawn.
      if (sold) unawaited(Future<void>.microtask(_askWhetherBuyer));
    }
    // What is only for a student who might buy it: the Bookmark button and the safety line. Not the seller's, not
    // the buyer's; and while LCM has not yet said who the buyer is, neither shows, so nothing flashes and goes.
    final bool mightBuy = !own && _buyer == false;
    // Everything that is not a panel is set in as far as a panel sets its own box in, so the picture, the words
    // and the panels share their left and right edges.
    const EdgeInsets inPanelLine = EdgeInsets.symmetric(horizontal: AppSpace.chromeInset);

    final Widget left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: inPanelLine,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints room) {
              final double tall = room.maxWidth / pictureShape;
              return SizedBox(
                height: tall > pictureMost ? pictureMost : tall,
                child: ListingTile(
                  key: const Key('detail-tile'),
                  listing: listing,
                  stockIndex: stockIndex,
                  corners: const BorderRadius.all(Radius.circular(AppRadius.feature)),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpace.groupGap),
        Padding(
          padding: inPanelLine + const EdgeInsets.symmetric(horizontal: AppSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Semantics(header: true, child: const Text('ABOUT THIS ITEM', style: AppType.kicker)),
              const SizedBox(height: AppSpace.s8),
              Text(
                listing.description.isEmpty ? noDescriptionWords(own: own) : listing.description,
                style: AppType.bodyReading,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.groupGap),
        // "Posted 2h ago" is beside the title, in view with these facts: it is not said a second time here.
        _FactsPanel(listing: listing, now: now, catalog: catalog, perMonth: perMonth, showPosted: false),
      ],
    );

    final Widget right = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (!listing.isAvailable) ...<Widget>[
          _UnavailableBanner(listing: listing, daysLeft: listing.daysLeftInBookmarks(now)),
          const SizedBox(height: AppSpace.s20),
        ],
        Padding(
          padding: inPanelLine + const EdgeInsets.symmetric(horizontal: AppSpace.s4),
          // In the narrow column a long category would run into "Posted 5h ago": a gap keeps them apart.
          child: _TitleAndPrice(
            listing: listing,
            now: now,
            catalog: catalog,
            perMonth: perMonth,
            gap: AppSpace.s12,
            keepRanges: true,
          ),
        ),
        if (auction != null && listing.isAvailable) ...<Widget>[
          const SizedBox(height: AppSpace.s16),
          _AuctionPanel(listing: listing, now: now),
        ],
        // The actions sit right under the price they act on. A deleted listing has none.
        if (listing.isAvailable) ...<Widget>[
          const SizedBox(height: AppSpace.s20),
          Padding(
            padding: inPanelLine + const EdgeInsets.symmetric(horizontal: AppSpace.s4),
            child: _DeskActions(listing: listing),
          ),
          // Under "Edit listing", for the student who posted it: who may be looking for it.
          widget.requestsLine(inPanelLine + const EdgeInsets.fromLTRB(AppSpace.s4, AppSpace.s12, AppSpace.s4, 0)),
        ],
        const SizedBox(height: AppSpace.s24),
        _SellerPanel(seller: listing.seller, keepPairs: true),
        if (sold)
          SellerRatingBanner(
            listingId: listing.id,
            keyPrefix: 'detail-bought',
            padding: const EdgeInsets.fromLTRB(AppSpace.chromeInset, AppSpace.s12, AppSpace.chromeInset, 0),
          ),
        if (mightBuy)
          Padding(
            padding: inPanelLine + const EdgeInsets.fromLTRB(AppSpace.s4, AppSpace.s16, AppSpace.s4, 0),
            child: const Text(_safetyWords, key: Key('detail-safety'), style: AppType.footnote),
          ),
      ],
    );

    return StudentDeskPage(
      title: 'Listing',
      back: true,
      maxWidth: _DeskListing.width,
      actions: <Widget>[if (mightBuy) _DeskSaveButton(listing: listing)],
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: Padding(
            // The panels set themselves in by 16; 4 more makes the page's 20.
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter - AppSpace.chromeInset),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints room) {
                // The right column: about two fifths of the room, never so narrow that a price and its buttons
                // are squeezed, never so wide that the picture is small.
                final double side = (room.maxWidth * 0.42).clamp(360.0, 440.0);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: left),
                    const SizedBox(width: _DeskListing.gap - 2 * AppSpace.chromeInset),
                    SizedBox(width: side, child: right),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// The bookmark button on the laptop's bar: the same bookmark as every card, with its word.
class _DeskSaveButton extends ConsumerWidget {
  const _DeskSaveButton({required this.listing});

  final Listing listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool saved = ref.watch(
      savedListingIdsProvider.select((Set<String> ids) => ids.contains(listing.id)),
    );
    return DeskButton(
      key: const Key('detail-save'),
      label: saved ? 'Bookmarked' : 'Bookmark',
      semantics: saved ? 'Remove ${listing.title} from Bookmarks' : 'Bookmark ${listing.title}',
      icon: saved ? AppIcons.savedOn : AppIcons.savedOff,
      colour: AppColors.ink,
      onTap: () {
        playHaptic(ref, Haptic.light);
        ref.read(savedListingIdsProvider.notifier).toggle(listing.id);
      },
    );
  }
}

/// The actions in the laptop's layout: the phone's capsule as buttons as wide as their words, the solid blue one
/// first. The same rules as [_ActionBar] decide which show, with two differences the laptop's room allows: the
/// message button always says who it writes to ("Message seller", on an auction too), and the student who posted the
/// listing gets, under "This is your listing", the way to its edit form (which also holds Delete and "Did it sell?").
class _DeskActions extends ConsumerWidget {
  const _DeskActions({required this.listing});

  final Listing listing;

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

    Widget button(String key, String label, VoidCallback onTap, {bool solid = false, IconData? icon}) => DeskButton(
          key: Key(key),
          label: label,
          icon: icon,
          kind: solid ? DeskButtonKind.filled : DeskButtonKind.soft,
          colour: solid ? AppColors.brandBlueBright : AppColors.ink,
          height: DeskButton.dialogHeight,
          onTap: onTap,
        );
    if (own) {
      return Column(
        key: const Key('detail-action-bar'),
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Text('This is your listing', style: AppType.headline),
          const SizedBox(height: AppSpace.s12),
          button(
            'detail-edit',
            'Edit listing',
            () => unawaited(context.push(RoutePaths.editListing(listing.id))),
            solid: true,
            icon: AppIcons.edit,
          ),
        ],
      );
    }
    return Wrap(
      key: const Key('detail-action-bar'),
      spacing: AppSpace.s12,
      runSpacing: AppSpace.s8,
      children: <Widget>[
        if (liveAuction) ...<Widget>[
          button('detail-bid', 'Place bid', amount, solid: true),
          button('detail-message', 'Message seller', message),
        ] else ...<Widget>[
          button('detail-message', 'Message seller', message, solid: true),
          if (canOffer) button('detail-offer', 'Make offer', amount),
        ],
      ],
    );
  }
}

/// The line under everything on a listing's page.
const String _safetyWords = 'Meet somewhere public on campus. Never pay before you have seen the item.';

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
  const _Panel({required this.listing, required this.requestsLine});

  final Listing listing;

  /// The seller's line about who may be looking for the listing, at the padding given (nothing for anyone else).
  final Widget Function(EdgeInsets padding) requestsLine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime now = ref.watch(listingsNowProvider);
    final Auction? auction = listing.auction;
    final CategoryCatalog catalog = ref.watch(categoryCatalogProvider);
    final bool perMonth = pricedPerMonth(catalog, listing.categorySlug);
    final bool own = listing.seller.id == ref.watch(currentStudentProvider).id;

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
            child: _TitleAndPrice(listing: listing, now: now, catalog: catalog, perMonth: perMonth),
          ),
          if (auction != null && listing.isAvailable) ...<Widget>[
            const SizedBox(height: AppSpace.s16),
            _AuctionPanel(listing: listing, now: now),
          ],
          // Under the price, for the student who posted it: who may be looking for it.
          requestsLine(const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s8, AppSpace.gutter, 0)),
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
                  listing.description.isEmpty ? noDescriptionWords(own: own) : listing.description,
                  style: AppType.bodyReading,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.groupGap),
          _FactsPanel(listing: listing, now: now, catalog: catalog, perMonth: perMonth),
          const Padding(
            padding: EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s16, AppSpace.gutter, 0),
            child: Text(_safetyWords, style: AppType.footnote),
          ),
        ],
      ),
    );
  }
}

/// The small line (category and condition, and when it was posted), the title and the price. Shared by the phone's
/// panel and the laptop's right column.
class _TitleAndPrice extends StatelessWidget {
  const _TitleAndPrice({
    required this.listing,
    required this.now,
    required this.catalog,
    required this.perMonth,
    this.gap = 0,
    this.keepRanges = false,
  });

  final Listing listing;
  final DateTime now;
  final CategoryCatalog catalog;
  final bool perMonth;

  /// The least room between the small line and "Posted ..." at its end (the laptop's column asks for some).
  final double gap;

  /// True (the laptop's column) keeps a range written with a dash on one line of the title: "Jan–Jun" goes down to
  /// the next line whole instead of leaving "Jun" there alone.
  final bool keepRanges;

  @override
  Widget build(BuildContext context) {
    final Auction? auction = listing.auction;
    return Column(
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
            if (gap > 0) SizedBox(width: gap),
            Text(postedAgo(listing.postedAt, now), key: const Key('detail-posted'), style: AppType.footnote),
          ],
        ),
        const SizedBox(height: AppSpace.s8),
        Semantics(
          header: true,
          child: keepRanges
              ? _RangesKeptTitle(listing.title)
              : Text(listing.title, key: const Key('detail-title'), style: AppType.title1),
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
    );
  }
}

/// The listing's title where a range written with a dash never ends a line in its middle. The browser's font has no
/// character that forbids a line break after a dash, so the title is measured (as [WholeWordText] measures): when
/// the words would wrap inside "Jan–Jun", the line is broken before it instead. A screen reader gets the title as
/// it was written.
class _RangesKeptTitle extends StatelessWidget {
  const _RangesKeptTitle(this.title);

  final String title;

  /// Letters or digits either side of a long dash, with whatever is joined on to them: "Jan–Jun", "9–5,".
  static final RegExp _range = RegExp(r'\S*[A-Za-z0-9][–—][A-Za-z0-9]\S*');

  /// [title] with a line break put before each range that [maxWidth] would otherwise split. A plain function so a
  /// test can check it without drawing anything.
  static String fit(String title, {required TextStyle style, required double maxWidth, required TextScaler scaler}) {
    String shown = title;
    // Each pass moves one range down; a title holds one or two at most.
    for (int pass = 0; pass < 4; pass++) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: shown, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(maxWidth: maxWidth);
      int? breakAt;
      for (final RegExpMatch range in _range.allMatches(shown)) {
        final TextRange firstLine = painter.getLineBoundary(TextPosition(offset: range.start));
        final TextRange lastLine = painter.getLineBoundary(TextPosition(offset: range.end - 1));
        // Split over two lines, and not already at the start of one (then it is simply too long for a line).
        if (firstLine != lastLine && firstLine.start < range.start) {
          breakAt = range.start;
          break;
        }
      }
      painter.dispose();
      if (breakAt == null) break;
      shown = '${shown.substring(0, breakAt).trimRight()}\n${shown.substring(breakAt)}';
    }
    return shown;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints room) {
        final String shown = room.maxWidth.isFinite && _range.hasMatch(title)
            ? fit(
                title,
                style: DefaultTextStyle.of(context).style.merge(AppType.title1),
                maxWidth: room.maxWidth,
                scaler: MediaQuery.textScalerOf(context),
              )
            : title;
        return Text(shown, key: const Key('detail-title'), semanticsLabel: title, style: AppType.title1);
      },
    );
  }
}

/// "The facts": category, condition, course, majors, pickup spot, when it was posted. Shared by the phone's panel and
/// the laptop's left column.
class _FactsPanel extends StatelessWidget {
  const _FactsPanel({
    required this.listing,
    required this.now,
    required this.catalog,
    required this.perMonth,
    this.showPosted = true,
  });

  final Listing listing;
  final DateTime now;
  final CategoryCatalog catalog;
  final bool perMonth;

  /// False leaves "Posted" out: the laptop's two columns show it beside the title, in view at the same time.
  final bool showPosted;

  @override
  Widget build(BuildContext context) {
    return GroupedPanel(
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
        if (showPosted) FactRow(label: 'Posted', value: postedAgo(listing.postedAt, now).replaceFirst('Posted ', '')),
      ],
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
  const _SellerPanel({required this.seller, this.keepPairs = false});

  final Seller seller;

  /// True (the laptop's narrow column) keeps "Class of 2029" on one line: when the major and the year do not fit
  /// together the whole of it goes down, never the year alone.
  final bool keepPairs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RatingSummary? rating = seller.rating ?? ref.watch(ratingSummaryProvider(seller.id));
    final String classOf = keepPairs ? unbroken('Class of ${seller.classYear}') : 'Class of ${seller.classYear}';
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
                        seller.classYear == null ? seller.major : '${seller.major} · $classOf',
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

/// Says in WORDS whether the seller's account was confirmed. An icon or a colour alone would not do:
/// colour is never the only signal (spec 7).
class _VerifiedChip extends StatelessWidget {
  const _VerifiedChip({required this.verified});

  final bool verified;

  @override
  Widget build(BuildContext context) {
    final Color words = verified ? AppColors.brandBlue : AppColors.statusSoldText;
    return Semantics(
      label: verified ? 'Verified student' : 'Not verified yet',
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
