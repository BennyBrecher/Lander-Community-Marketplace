// A listing's own page. It slides in from the right over the tabs, and the picture from the card that was
// tapped travels across the screen and becomes the big picture at the top (a "hero"). Spec 4.6.
//
// Top to bottom: the picture, edge to edge under the clock, with glass buttons floating on it; a panel with the
// title and price; the auction panel (auctions only); the seller, with major, class year and whether their
// Lander account is verified; the description; the facts, with the pickup spot; a safety line. One glass
// capsule floats at the bottom holding the actions.
//
// THE TWO BUILDS. "Place bid" really places the bid (the price on this page goes up), "Message seller" sends a real
// message into a conversation about this item (SRS 3.5), and "Make offer" sends the offer as a chat message
// ("Offer: $40"); the seller is told. The practice copy keeps the bids, messages and offers in the phone's memory,
// where they are gone when the app closes. The server build sends them to LCM's server.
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
//
// AN AUCTION (bidding, 2026-12-27). The auction panel says where the student stands in one line ("You have the top
// bid.", "You were outbid.", and at the end who won), and the bid button follows it: "Place bid", "Bid again", or a
// greyed "Top bid is yours" (the leader cannot bid over their own bid). The seller of an auction that ended with a
// winner gets "Message" (the chat with the winner) and "Did it sell?" where a buyer's buttons would be. The seller of
// one that ended with no bid is told "Nobody bid. Take it down, then post it again to try once more.", and gets
// "Take it down" there: the edit form's Delete, run from here ([deleteAndAsk]). In the server build the page keeps
// the auction's live link open while it shows ([auctionLiveProvider]), so a new top bid, the end and a cancel arrive
// with no press, and says so while that link is down. The words are in data/auction_words.dart; phone
// and laptop draw the same panel and the same buttons. The countdown is redrawn at the moment its words change
// ([nowFor]), so it never shows more time than is left.
//
// WHILE THE PAGE HOLDS NO COPY of the listing (server build: it was opened from a notice, or by its address) it shows
// LCM's loading sign until the listing has been read, then the listing, or why there is none: it did not load (with
// "Try again"), it was taken down, or it is gone. It goes by the store's LAST answer about the listing
// ([listingAnswerProvider]), whoever asked, so a listing taken down while its page is open is said to be taken down.
//
// WHILE IT HOLDS ONLY A CARD'S SHORT ROW (server build: a tapped card, until the listing has been read in full) it
// says nothing the row does not know. A row has no description, no seller's name and none of an auction's rules, and
// on a slow connection a student would read the stand-ins as facts. So until the page's first read has answered,
// the description's place holds the small loading sign and the seller's panel is empty at its own height; and while
// the auction's copy is a row, the panel gives the bid count and the end time without a step or a next bid. A buyer's
// buttons are there but greyed, a greyed "Place bid" among them on a live auction: a message needs the seller's name
// and a bid the auction's own rules, which only the full read brings. WHEN THAT READ DOES NOT GET THROUGH the row
// stays, with everything it does not know still unsaid: where the description goes the page says why, in the words of
// "This listing did not load", with "Try again" beside it. (An auction's panel already says its price may be out of
// date and offers "Try again", so there the description's place has the sentence alone.) On a phone the sentence and
// its link stand over the greyed buttons of a listing that is no auction instead, where they show without a scroll.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/backend/live_link.dart';
import '../../../core/backend/server_bookmarks.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/glass/glass.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/leave_page.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart' show unbroken;
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/brand_spinner.dart';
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
import '../../../core/widgets/toast.dart' show toastGapWithoutTabBar;
import '../../auth/data/ratings.dart';
import '../../auth/data/seller_ratings.dart';
import '../../auth/presentation/seller_rating_banner.dart';
import '../../messages/presentation/message_someone.dart';
import '../data/auction_watch.dart';
import '../data/auction_words.dart';
import '../data/category_catalog.dart';
import '../data/category_providers.dart';
import '../data/listing.dart';
import '../data/listing_chat.dart';
import '../data/listing_words.dart';
import '../data/listings_providers.dart';
import '../data/server_listings.dart';
import '../data/server_saved_listings.dart';
import 'amount_sheet.dart';
import 'did_it_sell_sheet.dart';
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

  /// Server build: how many reads of the listing that this page started are still on their way, and whether one has
  /// answered. Until one has, the store's last answer about the listing is from before this page opened: the page
  /// does not go by it.
  int _loads = 0;
  bool _readOnce = false;

  /// True once the page has read the listing again because no copy is held though LCM's last answer was the listing
  /// itself (or no answer is held at all), until a copy is held again: it asks once, not for ever.
  bool _askedAgain = false;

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
      if (usesServer) unawaited(_load());
    });
  }

  /// Reads the listing in full (server build). The answer goes to the store, where this page and every other screen
  /// read it; the page only keeps count, so it can show the loading sign while it has nothing else to show.
  Future<void> _load() async {
    final String id = widget.listingId;
    final Future<ListingAnswer> answer = ref.read(serverListingsProvider.notifier).load(id);
    setState(() => _loads += 1);
    try {
      await answer;
    } finally {
      if (mounted) {
        setState(() {
          _loads -= 1;
          // A read of the listing this page showed before says nothing about the one it shows now.
          if (id == widget.listingId) _readOnce = true;
        });
      }
    }
  }

  /// The address can change to another listing while this page stays where it is (a link opened in the browser over
  /// an open listing keeps the same page). What the page knows about its reads belongs to the listing before, so it
  /// starts over for the new one, as a page opened fresh does in [initState]. Without this the new listing was never
  /// read: only a card's short row showed, with no bid button, or "This listing is gone" for one never loaded.
  @override
  void didUpdateWidget(ListingDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listingId == widget.listingId) return;
    _readOnce = false;
    _askedAgain = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_scroll.hasClients) _scroll.jumpTo(0);
      ref.read(viewingHistoryProvider.notifier).record(widget.listingId);
      if (usesServer) unawaited(_load());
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

  /// What the page says while it holds no copy of the listing, as a sliver: the loading sign, or why there is none.
  Widget _withoutCopy() {
    const Widget loading = SliverToBoxAdapter(child: _LoadingListing());
    const Widget gone = SliverToBoxAdapter(
      child: EmptyState(
        icon: AppIcons.search,
        title: 'This listing is gone',
        message: 'It may have been sold or taken down. Go back to keep browsing.',
      ),
    );
    // The practice copy fetches nothing: what it does not hold does not exist.
    if (!usesServer) return gone;
    final ListingAnswer? answer = ref.watch(listingAnswerProvider(widget.listingId));
    // A read this page started is on its way or about to start: the answer held meanwhile is the one before it.
    if (_loads > 0 || !_readOnce) return loading;
    final Failed? failure = answer?.failure;
    if (failure != null) {
      return SliverToBoxAdapter(
        child: EmptyState(
          key: const Key('detail-failed'),
          icon: AppIcons.connection,
          title: 'This listing did not load',
          message: failure.plainSentence,
          actionLabel: 'Try again',
          actionKey: const Key('detail-retry'),
          onAction: () => unawaited(_load()),
        ),
      );
    }
    if (answer != null && answer.unavailable) {
      return const SliverToBoxAdapter(
        child: EmptyState(
          key: Key('detail-unavailable-empty'),
          icon: AppIcons.unavailable,
          title: 'This listing is no longer available',
          message: 'Its seller or LCM staff took it down. Go back to keep browsing.',
        ),
      );
    }
    if ((answer != null && answer.listing == null) || _askedAgain) return gone;
    // LCM's last answer was the listing itself and something else dropped the copy, or the store started afresh and
    // holds no answer: the listing is read again, once.
    _askedAgain = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
    });
    return loading;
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
    // Server build: the auction's live link, open while this page shows and the auction's id is known. Watched here
    // and nowhere else: the provider opens the link when the full read brings the id, and closes it with the page.
    ref.watch(auctionLiveProvider(widget.listingId));
    final Listing? listing = ref.watch(listingByIdProvider(widget.listingId));
    if (listing == null) return PushedPage(title: 'Listing', slivers: <Widget>[_withoutCopy()]);
    _askedAgain = false;
    // Server build: only a card's short row of the auction is held (it carries no auction id) and this page's read of
    // the rest did not get through, so the auction's numbers are the card's. The panel says so and offers to read
    // again (not while a read is on its way).
    final Failed? failure =
        usesServer && _readOnce ? ref.watch(listingAnswerProvider(widget.listingId))?.failure : null;
    final bool stale = failure != null && listing.auction != null && listing.auction!.id == null;
    final VoidCallback? readAgain = failure == null || _loads > 0 ? null : () => unawaited(_load());
    // Server build: this page's first read has not answered yet, so what a card's short row leaves out (the
    // description, the seller's name) is not known to be missing. The practice copy holds every listing in full.
    final bool reading = usesServer && !_readOnce;
    // Why the rest of a card's short row is missing, once the read of it did not get through; null in every other case
    // (a listing already held in full keeps its words when a later read of it fails).
    final Failed? notRead = _onlyRow(listing) ? failure : null;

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
      return _DeskListing(
        listing: listing,
        stockIndex: look.stockIndex,
        requestsLine: requestsLine,
        stale: stale,
        onReadAgain: readAgain,
        reading: reading,
        notRead: notRead,
      );
    }
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    // Why the buttons are greyed stands right over them, in view without a scroll ([_whyOverBar]).
    final bool whyOver = _whyOverBar(listing, notRead, own: own);
    final double barHeight =
        AppCards.actionBarHeight + AppCards.actionBarBottomGap + (whyOver ? _whyHeight(context, notRead!) : 0);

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
                  bottomCover: listing.isAvailable ? barHeight : null,
                ),
              ),
            ),
          ],
          appBar: _FloatingButtons(listing: listing),
          // A deleted listing has nothing to act on, so it has no action bar at all.
          bottomBar: !listing.isAvailable ? null : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (whyOver)
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: AppType.chromeMaxTextScale,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
                    child: _Description(
                        listing: listing, own: own, reading: reading, notRead: notRead, onReadAgain: readAgain),
                  ),
                ),
              _ActionBar(listing: listing),
            ],
          ),
          bottomBarHeight: listing.isAvailable ? barHeight : 0,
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
                    child: _Panel(
                      listing: listing,
                      requestsLine: requestsLine,
                      stale: stale,
                      onReadAgain: readAgain,
                      reading: reading,
                      notRead: notRead,
                    ),
                  ),
                ],
              ),
            ),
            // Room under the last line, so it scrolls fully clear of the action bar and of the soft edge above it.
            // With no action bar (a deleted listing) it is the room any pushed page leaves at its end.
            SliverPadding(
              padding: EdgeInsets.only(
                bottom: listing.isAvailable
                    ? safe.bottom + barHeight + AppMetrics.chromeFade
                    : safe.bottom + AppSpace.s40,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The loading sign of a listing's page that holds no copy yet: alone, where the picture of what the page says
/// instead would be.
class _LoadingListing extends StatelessWidget {
  const _LoadingListing();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpace.s32, vertical: AppSpace.s40 + AppSpace.s24),
        child: Center(child: BrandSpinner(key: Key('detail-loading'), size: AppMetrics.spinnerPage)),
      );
}

/// The page in the students' laptop frame: two columns under a bar. See the top of this file.
class _DeskListing extends ConsumerStatefulWidget {
  const _DeskListing({
    required this.listing,
    required this.stockIndex,
    required this.requestsLine,
    required this.stale,
    required this.onReadAgain,
    required this.reading,
    required this.notRead,
  });

  final Listing listing;
  final int stockIndex;

  /// The seller's line about who may be looking for the listing, at the padding given (nothing for anyone else).
  final Widget Function(EdgeInsets padding) requestsLine;

  /// For the auction panel and the description ([_AuctionPanel.stale], [_AuctionPanel.onReadAgain]).
  final bool stale;
  final VoidCallback? onReadAgain;

  /// True in the server build until the page's first read of the listing has answered ([_Description.reading]).
  final bool reading;

  /// Why that read did not get through, while only a card's short row is held ([_Description.notRead]).
  final Failed? notRead;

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
    final DateTime now = ref.watch(nowFor(listing));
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
              _Description(
                listing: listing,
                own: own,
                reading: widget.reading,
                notRead: widget.notRead,
                onReadAgain: widget.onReadAgain,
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
          _AuctionPanel(listing: listing, now: now, stale: widget.stale, onReadAgain: widget.onReadAgain),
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
        _SellerPanel(seller: listing.seller, keepPairs: true, unnamed: _onlyRow(listing)),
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
/// message button always says who it writes to ("Message seller", on an auction too, and "Message dov.brenner" to the
/// seller whose auction dov.brenner won), and the student who posted the listing gets, under "This is your listing",
/// the way to its edit form (which also holds Delete and "Did it sell?"). When their auction ended with no bid,
/// "Take it down" stands before it, solid, as the phone's bar has it.
class _DeskActions extends ConsumerWidget {
  const _DeskActions({required this.listing});

  final Listing listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime now = ref.watch(nowFor(listing));
    final bool own = listing.seller.id == ref.watch(currentStudentProvider).id;
    final Auction? auction = listing.auction;
    final bool liveAuction = auction?.isLiveAt(now) ?? false;
    final bool canOffer = auction == null && !listing.isFree;

    void message() => unawaited(
          showMessageSheetTo(
            context,
            peerId: listing.seller.id,
            peerName: listing.seller.name,
            subject: listingChatSubject(listing),
          ),
        );
    void amount() => unawaited(showAmountSheet(context, listing: listing));
    void openChat(String chatId) => unawaited(context.push(RoutePaths.chat(chatId)));

    // [onTap] null greys the button out.
    Widget button(String key, String label, VoidCallback? onTap, {bool solid = false, IconData? icon}) => DeskButton(
          key: Key(key),
          label: label,
          icon: icon,
          kind: solid ? DeskButtonKind.filled : DeskButtonKind.soft,
          colour: solid ? AppColors.brandBlueBright : AppColors.ink,
          height: DeskButton.dialogHeight,
          onTap: onTap,
        );
    if (own) {
      // The seller of an auction that ended with a winner: the way to "Handed over" first, then the winner's chat.
      final ({String name, String chatId})? winner = _winnerOf(auction);
      // The seller of one that ended with no bid: the way to take it down, which the status line tells them to do.
      final bool nobodyBid = _sellerNobodyBid(auction, now);
      return Column(
        key: const Key('detail-action-bar'),
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Text('This is your listing', style: AppType.headline),
          const SizedBox(height: AppSpace.s12),
          Wrap(
            spacing: AppSpace.s12,
            runSpacing: AppSpace.s8,
            children: <Widget>[
              if (winner != null) ...<Widget>[
                button(
                  'detail-did-it-sell',
                  didItSellTitle,
                  () => unawaited(takeDownAndAsk(context, listing)),
                  solid: true,
                ),
                button('detail-message-winner', messageWinnerLabel(winner.name), () => openChat(winner.chatId)),
              ],
              if (nobodyBid)
                button('detail-take-down', takeDownLabel, () => _takeDown(context, ref, listing), solid: true),
              button(
                'detail-edit',
                'Edit listing',
                () => unawaited(context.push(RoutePaths.editListing(listing.id))),
                solid: winner == null && !nobodyBid,
                icon: AppIcons.edit,
              ),
            ],
          ),
        ],
      );
    }
    final ({String label, bool enabled})? bid = liveAuction ? _bidButton(auction!) : null;
    // The winner's chat with the seller holds the line that says they won: "Message seller" opens that chat.
    final String? chatId = auction?.chatId;
    // Only a card's short row is held: every button stands greyed until the listing has been read in full.
    final bool waiting = _onlyRow(listing);
    return Wrap(
      key: const Key('detail-action-bar'),
      spacing: AppSpace.s12,
      runSpacing: AppSpace.s8,
      children: <Widget>[
        if (liveAuction) ...<Widget>[
          if (bid != null)
            button('detail-bid', bid.label, bid.enabled ? amount : null, solid: true)
          else
            button(_bidWaitingKey, _placeBidLabel, null, solid: true),
          button('detail-message', 'Message seller', waiting ? null : message),
        ] else ...<Widget>[
          button(
            'detail-message',
            'Message seller',
            waiting
                ? null
                : chatId == null
                    ? message
                    : () => openChat(chatId),
            solid: true,
          ),
          if (canOffer) button('detail-offer', 'Make offer', waiting ? null : amount),
        ],
      ],
    );
  }
}

/// The bid button of a live auction, for a student who is not its seller: its words, and whether it can be pressed.
/// The phone's bar and the laptop's buttons both go by it. Null: no bid button yet. That is the server build while
/// only a card's short row is held: a bid needs the auction's id and its real minimum increase, and a card has
/// neither. A greyed "Place bid" stands in its place ([_bidWaitingKey]) until the full read answers, usually within a
/// moment.
({String label, bool enabled})? _bidButton(Auction auction) {
  if (_shortRow(auction)) return null;
  // The leader cannot bid over their own top bid.
  if (auction.leading) return (label: topBidIsYoursLabel, enabled: false);
  return (label: auction.bidByMe ? bidAgainLabel : _placeBidLabel, enabled: true);
}

/// The greyed "Place bid" that stands where the bid button comes, while only a card's short row is held. A key of its
/// own: it is not the bid button.
const String _bidWaitingKey = 'detail-bid-waiting';
const String _placeBidLabel = 'Place bid';

/// Who won [auction] and the chat with them, for its seller once LCM has recorded the end; null for anyone else, and
/// while there is no winner.
({String name, String chatId})? _winnerOf(Auction? auction) {
  final String? name = auction?.winnerName;
  final String? chatId = auction?.chatId;
  if (auction == null || !auction.recorded || name == null || chatId == null) return null;
  return (name: name, chatId: chatId);
}

/// True in the server build while only a card's short row of [listing] is held: its page's read has not answered, or
/// did not get through. A row names its seller by id only, and every listing read in full has their name.
bool _onlyRow(Listing listing) => usesServer && listing.seller.name.isEmpty;

/// True on the phone when why the listing was not read, with "Try again", stands over the greyed buttons and not where
/// the description goes. An auction says it in its own panel, and a seller's bar has nothing greyed.
bool _whyOverBar(Listing listing, Failed? notRead, {required bool own}) =>
    notRead != null && listing.isAvailable && listing.auction == null && !own;

/// The height of that sentence and of the link under it. Its text stops growing where the bar's does.
double _whyHeight(BuildContext context, Failed why) {
  final TextPainter painter = TextPainter(
    text: TextSpan(text: why.plainSentence, style: DefaultTextStyle.of(context).style.merge(AppType.bodyReading)),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: AppType.chromeMaxTextScale),
  )..layout(maxWidth: MediaQuery.sizeOf(context).width - 2 * AppSpace.gutter);
  final double height = painter.height + AppMetrics.minTapTarget;
  painter.dispose();
  return height;
}

/// True in the server build while only a card's short row of [auction] is held. A row carries no auction id, no
/// minimum increase and no lowest next bid, and the app's stand-ins for them (steps of $1) are not the auction's own:
/// the page shows none of them, and no bid button, until the listing has been read in full.
bool _shortRow(Auction auction) => usesServer && auction.id == null;

/// True for the seller's own auction that LCM recorded as ended with no bid. It is asked of the status line's own
/// words, so "Take it down" shows exactly when the page reads "Nobody bid. Take it down, then post it again to try
/// once more." and in no other state. [now] is the listings clock's.
bool _sellerNobodyBid(Auction? auction, DateTime now) =>
    auction != null && auctionStatusWords(mine: true, auction: auction, now: now) == sellerNobodyBidWords;

/// "Take it down", for the seller of an auction that ended with no bid: Delete, the very steps and words the edit
/// form of that auction runs (did_it_sell_sheet.dart). The page stays, on the listing as it then is: taken down, with
/// the banner of a deleted listing and no buttons. A listing's page has no tab bar, so on a phone the last sentence
/// floats low.
void _takeDown(BuildContext context, WidgetRef ref, Listing listing) {
  playHaptic(ref, Haptic.selection);
  unawaited(deleteAndAsk(context, listing, phoneToastGap: toastGapWithoutTabBar));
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
  const _Panel({
    required this.listing,
    required this.requestsLine,
    required this.stale,
    required this.onReadAgain,
    required this.reading,
    required this.notRead,
  });

  final Listing listing;

  /// The seller's line about who may be looking for the listing, at the padding given (nothing for anyone else).
  final Widget Function(EdgeInsets padding) requestsLine;

  /// For the auction panel and the description ([_AuctionPanel.stale], [_AuctionPanel.onReadAgain]).
  final bool stale;
  final VoidCallback? onReadAgain;

  /// True in the server build until the page's first read of the listing has answered ([_Description.reading]).
  final bool reading;

  /// Why that read did not get through, while only a card's short row is held ([_Description.notRead]).
  final Failed? notRead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime now = ref.watch(nowFor(listing));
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
            _AuctionPanel(listing: listing, now: now, stale: stale, onReadAgain: onReadAgain),
          ],
          // Under the price, for the student who posted it: who may be looking for it.
          requestsLine(const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s8, AppSpace.gutter, 0)),
          const SizedBox(height: AppSpace.s16),
          _SellerPanel(seller: listing.seller, unnamed: _onlyRow(listing)),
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
              children: _whyOverBar(listing, notRead, own: own) ? const <Widget>[] : <Widget>[
                Semantics(header: true, child: const Text('ABOUT THIS ITEM', style: AppType.kicker)),
                const SizedBox(height: AppSpace.s8),
                _Description(
                  listing: listing,
                  own: own,
                  reading: reading,
                  notRead: notRead,
                  onReadAgain: onReadAgain,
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

/// What stands under "ABOUT THIS ITEM": the description, or the sentence that there is none. Shared by the phone's
/// panel and the laptop's left column.
class _Description extends StatelessWidget {
  const _Description({
    required this.listing,
    required this.own,
    required this.reading,
    required this.notRead,
    required this.onReadAgain,
  });

  final Listing listing;

  /// True when the student looking posted it: the sentence is then about them.
  final bool own;

  /// True in the server build until the page's first read of the listing has answered. A card's short row has no
  /// description, so an empty one is not yet known to be empty: LCM's small loading sign stands here until then, not
  /// "The seller did not add a description.", which would be false of a listing that has one.
  final bool reading;

  /// Why the listing could not be read in full, while only a card's short row of it is held; null otherwise. Whether
  /// it has a description is then still not known: the failure's own sentence stands here, and "Try again".
  final Failed? notRead;

  /// Reads the listing again, for that "Try again". Null greys it out: a read is on its way.
  final VoidCallback? onReadAgain;

  @override
  Widget build(BuildContext context) {
    if (reading && listing.description.isEmpty) return const BrandSpinner(key: Key('detail-description-loading'));
    final Failed? failure = notRead;
    if (failure != null) {
      final Widget why =
          Text(failure.plainSentence, key: const Key('detail-description-failed'), style: AppType.bodyReading);
      // An auction that is up has its own line about this in its panel, with a "Try again": one link is enough.
      if (listing.auction != null && listing.isAvailable) return why;
      // A Wrap, not a Row: the link goes under the sentence when the line is full.
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpace.s12,
        children: <Widget>[
          why,
          _QuietLink(key: const Key('detail-description-retry'), label: 'Try again', onTap: onReadAgain),
        ],
      );
    }
    return Text(
      listing.description.isEmpty ? noDescriptionWords(own: own) : listing.description,
      style: AppType.bodyReading,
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

/// Auctions only: how long is left, the bar that shows it, where the student stands, and what the next bid must be.
/// The one panel both layouts draw.
class _AuctionPanel extends ConsumerWidget {
  const _AuctionPanel({required this.listing, required this.now, required this.stale, required this.onReadAgain});

  final Listing listing;
  final DateTime now;

  /// True when the numbers here may be out of date (the page says when, where it builds this): the panel says so.
  final bool stale;

  /// Reads the listing again, for the "Try again" beside that sentence. Null greys it out: a read is on its way.
  final VoidCallback? onReadAgain;

  /// The colour of the line that says where the student stands. The words say it; the colour only lets a glance tell
  /// "ahead" from "behind" (colour is never the only signal, spec 7).
  static Color _statusColour(Auction auction, {required bool mine, required bool live}) {
    if (mine || auction.state == AuctionState.canceled) return AppColors.ink;
    if (live) return auction.leading ? AppColors.success : AppColors.danger;
    return auction.recorded && auction.wonByMe ? AppColors.success : AppColors.ink;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Auction auction = listing.auction!;
    final bool live = auction.isLiveAt(now);
    final Duration left = auction.endsAt.difference(now);
    final bool mine = listing.seller.id == ref.watch(currentStudentProvider).id;
    final String? status = auctionStatusWords(mine: mine, auction: auction, now: now);
    final LiveTrouble? linkTrouble = ref.watch(auctionLinkTroubleProvider(listing.id));
    // Server build: only a card's short row is held, so the step and the lowest next bid are not known yet.
    final bool short = _shortRow(auction);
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
        if (status != null) ...<Widget>[
          // Read out when it changes: being outbid arrives with no press.
          Semantics(
            liveRegion: true,
            child: Text(
              status,
              key: const Key('detail-auction-status'),
              style: AppType.subheadStrong.copyWith(color: _statusColour(auction, mine: mine, live: live)),
            ),
          ),
          const SizedBox(height: AppSpace.s4),
        ],
        if (linkTrouble != null) ...<Widget>[
          Text(
            switch (linkTrouble) {
              LiveTrouble.reconnecting => reconnectingWords,
              LiveTrouble.unavailable => liveUnavailableWords,
            },
            key: const Key('detail-auction-reconnecting'),
            style: AppType.footnote,
          ),
          const SizedBox(height: AppSpace.s4),
        ],
        if (stale)
          // A Wrap, not a Row: at a large text size "Try again" goes under the sentence.
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.s12,
            children: <Widget>[
              const Text(staleWords, key: Key('detail-stale'), style: AppType.footnoteStrong),
              _QuietLink(key: const Key('detail-stale-retry'), label: 'Try again', onTap: onReadAgain),
            ],
          ),
        Text(
          live
              // A card's short row does not know the lowest next bid: the count alone, until the full read answers.
              ? (short
                  ? bidCountWords(auction.bidCount)
                  : '${bidCountWords(auction.bidCount)} · next bid at least '
                      '${PriceTag.format(nextBidFloor(listing).toDouble())}')
              // Not "No bids yet": once bidding has closed, none is coming.
              : '${auction.bidCount == 0 ? 'No bids' : bidCountWords(auction.bidCount)} · bidding has closed',
          key: const Key('detail-next-bid'),
          style: AppType.footnote,
        ),
        const SizedBox(height: AppSpace.s4),
        Text(
          auctionRulesWords(
            // Nor does a short row know the step.
            step: short ? null : PriceTag.format(auction.minIncrease.toDouble()),
            // "Ended" once it is over: a notice in the bell opens this page long after the end time.
            over: auction.state == AuctionState.ended || !auction.endsAt.isAfter(now),
            end: auction.endsAt,
            now: now,
          ),
          key: const Key('detail-auction-rules'),
          style: AppType.footnote,
        ),
      ],
    );
  }
}

/// A quiet action inside a panel: its words in the bright blue, as tall as a finger needs, and a stop for the Tab key.
class _QuietLink extends StatelessWidget {
  const _QuietLink({required this.label, required this.onTap, super.key});

  final String label;

  /// Null greys it out.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: KeyboardReach(
        onPressed: onTap,
        ringRadius: AppRadius.thumb,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
            child: Align(
              widthFactor: 1,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                style: AppType.subheadStrong.copyWith(
                  color: onTap == null ? AppColors.inkSecondary : AppColors.brandBlueBright,
                ),
              ),
            ),
          ),
        ),
      ),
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
/// [byStaff]: LCM staff took it down, not its seller, who is the only one told so (export F; the notice that brings
/// them here says the same). [whoKnown] false: the page holds only a card's short row, which does not say who took
/// the listing down, so its seller is told how long it stays and nothing about who.
String unavailableWords(UnavailableViewer viewer, int daysLeft, {bool byStaff = false, bool whoKnown = true}) {
  final String days = daysLeft == 1 ? '1 more day' : '$daysLeft more days';
  final String goneIn = 'It is gone for good in ${daysLeft == 1 ? '1 day' : '$daysLeft days'}.';
  return switch (viewer) {
    UnavailableViewer.seller when !whoKnown => goneIn,
    UnavailableViewer.seller when byStaff => 'LCM staff took this listing down. $goneIn',
    UnavailableViewer.seller => 'You deleted this listing. $goneIn',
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
/// red: nothing went wrong, the seller took it down. (To the seller of an auction that was canceled while it had bids
/// it says LCM staff canceled it: a seller cannot take such an auction down themselves. To the seller of any other
/// listing LCM staff took down it says that, and never "You deleted this listing".)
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
    // Server build: a card's short row (it names no seller) is all the page holds until the listing's own read
    // answers, and only that read says whether LCM staff took the listing down. Until then the seller is not told
    // "You deleted this listing", which would be false of one staff took down; and it stays unsaid if the read fails.
    final bool whoKnown = !usesServer || widget.listing.seller.name.isNotEmpty;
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
                      // The seller did not delete an auction that was canceled over its bids: LCM staff did (or
                      // their account was closed), and the notice that brings them here says so.
                      mine && staffCanceled(widget.listing)
                          ? staffCanceledWords(widget.daysLeft)
                          : unavailableWords(
                              viewer,
                              widget.daysLeft,
                              byStaff: widget.listing.takenDownByStaff,
                              whoKnown: whoKnown,
                            ),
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
  const _SellerPanel({required this.seller, required this.unnamed, this.keepPairs = false});

  final Seller seller;

  /// True in the server build while only a card's short row of the listing is held ([_onlyRow]): it names nobody. So
  /// until the listing has been read in full, and still when that read did not get through, the seller is not shown at
  /// all: the panel stands empty at the height its one row has, and the page does not jump when the name comes.
  final bool unnamed;

  /// True (the laptop's narrow column) keeps "Class of 2029" on one line: when the major and the year do not fit
  /// together the whole of it goes down, never the year alone.
  final bool keepPairs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const BoxConstraints rowHeight = BoxConstraints(minHeight: AppSpace.s40 + AppSpace.s8);
    if (unnamed) {
      return GroupedPanel(
        key: const Key('detail-seller'),
        children: <Widget>[
          ConstrainedBox(
            constraints: rowHeight,
            child: const SizedBox(key: Key('detail-seller-loading'), width: double.infinity),
          ),
        ],
      );
    }
    final RatingSummary? rating = seller.rating ?? ref.watch(ratingSummaryProvider(seller.id));
    final String classOf = keepPairs ? unbroken('Class of ${seller.classYear}') : 'Class of ${seller.classYear}';
    return GroupedPanel(
      key: const Key('detail-seller'),
      children: <Widget>[
        ConstrainedBox(
          constraints: rowHeight,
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
///   an auction still running   Message | Place bid   ("Bid again" once outbid; a greyed "Top bid is yours" while the
///                              student leads)
///   a fixed price              Make offer | Message seller
///   free, or an ended auction  Message seller   (to the auction's winner it opens the chat that says they won)
///   any of these, until the listing was read in full (server build)   the same buttons greyed: see [_onlyRow]
///   the student's own listing  no buttons: you cannot message or bid against yourself
///   the student's own auction, ended with a winner   Message | Did it sell?   (the winner's chat; taking it down)
///   the student's own auction, ended with no bid     Take it down   (the edit form's Delete, see [_takeDown])
class _ActionBar extends ConsumerWidget implements PreferredSizeWidget {
  const _ActionBar({required this.listing});

  final Listing listing;

  @override
  Size get preferredSize => const Size.fromHeight(AppCards.actionBarHeight + AppCards.actionBarBottomGap);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime now = ref.watch(nowFor(listing));
    final bool own = listing.seller.id == ref.watch(currentStudentProvider).id;
    final Auction? auction = listing.auction;
    final bool liveAuction = auction?.isLiveAt(now) ?? false;
    final bool canOffer = auction == null && !listing.isFree;

    void message() => unawaited(
          showMessageSheetTo(
            context,
            peerId: listing.seller.id,
            peerName: listing.seller.name,
            subject: listingChatSubject(listing),
          ),
        );
    void amount() => unawaited(showAmountSheet(context, listing: listing));
    void openChat(String chatId) => unawaited(context.push(RoutePaths.chat(chatId)));

    // Only a card's short row is held: every button stands greyed until the listing has been read in full.
    final bool waiting = _onlyRow(listing);
    final List<Widget> actions;
    if (own) {
      final ({String name, String chatId})? winner = _winnerOf(auction);
      actions = winner == null
          ? <Widget>[
              // Ended with no bid: the one thing left to do, which the status line names.
              if (_sellerNobodyBid(auction, now))
                Expanded(
                  child: MainButton(
                    key: const Key('detail-take-down'),
                    label: takeDownLabel,
                    onPressed: () => _takeDown(context, ref, listing),
                  ),
                )
              else
                const Expanded(
                  child: Center(child: Text('This is your listing', style: AppType.headline)),
                ),
            ]
          : <Widget>[
              _QuietButton(
                key: const Key('detail-message-winner'),
                label: 'Message',
                spoken: messageWinnerLabel(winner.name),
                onTap: () => openChat(winner.chatId),
              ),
              const SizedBox(width: AppCards.actionBarInnerGap),
              Expanded(
                child: MainButton(
                  key: const Key('detail-did-it-sell'),
                  label: didItSellTitle,
                  onPressed: () => unawaited(takeDownAndAsk(context, listing)),
                ),
              ),
            ];
    } else if (liveAuction) {
      final ({String label, bool enabled})? bid = _bidButton(auction!);
      actions = <Widget>[
        _QuietButton(key: const Key('detail-message'), label: 'Message', onTap: waiting ? null : message),
        const SizedBox(width: AppCards.actionBarInnerGap),
        Expanded(
          child: bid == null
              ? const MainButton(key: Key(_bidWaitingKey), label: _placeBidLabel, onPressed: null)
              : MainButton(
                  key: const Key('detail-bid'),
                  label: bid.label,
                  onPressed: bid.enabled ? amount : null,
                ),
        ),
      ];
    } else {
      // The winner's chat with the seller holds the line that says they won: "Message seller" opens that chat.
      final String? chatId = auction?.chatId;
      actions = <Widget>[
        if (canOffer) ...<Widget>[
          _QuietButton(key: const Key('detail-offer'), label: 'Make offer', onTap: waiting ? null : amount),
          const SizedBox(width: AppCards.actionBarInnerGap),
        ],
        Expanded(
          child: MainButton(
            key: const Key('detail-message'),
            label: 'Message seller',
            onPressed: waiting
                ? null
                : chatId == null
                    ? message
                    : () => openChat(chatId),
          ),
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
  const _QuietButton({required this.label, required this.onTap, this.spoken, super.key});

  final String label;

  /// Null greys it out: the words go quiet and it does nothing.
  final VoidCallback? onTap;

  /// What a screen reader calls it, when the word alone would not say enough ("Message dov.brenner").
  final String? spoken;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: spoken ?? label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppCards.actionButton),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            color: onTap == null ? AppColors.disabledFill : AppColors.quietFill,
            shape: const StadiumBorder(),
          ),
          child: Text(
            label,
            maxLines: 1,
            style: onTap == null ? AppType.headline.copyWith(color: AppColors.inkSecondary) : AppType.headline,
          ),
        ),
      ),
    );
  }
}
