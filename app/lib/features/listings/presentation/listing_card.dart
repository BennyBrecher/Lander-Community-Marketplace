// The listing card: ONE widget, FOUR shapes (spec 4.3). Each row of Home has its own shape, so the page does
// not look like the same white box repeated:
//   feature  - row 01: a big picture with the title under it
//   standard - every ordinary row, and (a little wider) the two-column grids
//   ticket   - row 03, auctions: a square picture, the countdown, and a bar showing the time left
//   shelf    - row 04, textbooks: a book cover standing on its own
//
// A card has NO box, border or shadow around it: the picture and the type are the card. Every card carries the
// save (bookmark) disc, except the post form's preview of a listing that does not exist yet. Tapping a card
// opens the listing's page, and its picture travels there.
//
// An auction's picture carries a tag naming the format and the time left, "Auction · 2h 14m" (SRS 4.1.2: a result
// shows its price or sale format). A listing its seller deleted only ever shows in bookmarks, and there its picture
// is covered by a veil reading "Item No Longer Available" (SRS 3.2).
//
// In the students' laptop frame a card is as wide as its column of the grid, and its picture grows with it, keeping
// its shape ([ListingCard.width] with [ListingCard.tileHeight]); the mouse over a card shows the pointing hand. There
// the title always takes its two lines' room, so the prices of a line of cards sit on one level, and a book cover
// stands at the start of its column, as tall as the other cards' pictures ([ListingCard.deskTileHeight]).
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart' show spokenJoin;
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/price_tag.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../data/category_catalog.dart';
import '../data/category_providers.dart';
import '../data/listing.dart';
import '../data/listing_words.dart';
import '../data/listings_providers.dart';
import 'save_disc.dart';
import 'tiles/listing_tile.dart';
import 'tiles/tile_look.dart';

enum CardShape { feature, standard, grid, ticket, shelf }

class ListingCard extends ConsumerWidget {
  const ListingCard({
    required this.listing,
    required this.shape,
    required this.source,
    this.stockIndex,
    this.showCategory = true,
    this.width,
    this.tileHeight,
    this.priceWords,
    this.showSave = true,
    super.key,
  });

  final Listing listing;
  final CardShape shape;

  /// How tall to draw the picture. Null = the shape's own height. A laptop's grid, whose cards are as wide as their
  /// column, passes [tileHeightAt] so the picture keeps its shape. (A ticket's picture is its fixed square: it
  /// takes no height.)
  final double? tileHeight;

  /// Words to show where the price goes, in grey, when there is no price yet. Only the post form's preview
  /// uses it ("Price"), so an unfinished listing is not shown as "Free".
  final String? priceWords;

  /// How wide to draw the card. Null = the shape's own width ([widthOf]). A page that stacks tickets one
  /// above the other passes the page's width here.
  final double? width;

  /// Where this card is: a row's id ("auctions") or "results". It goes into the picture's travel tag and into
  /// the card's key, because one listing can be on the screen twice.
  final String source;

  /// Which paper the picture is cut from. A row passes it so that no two neighbours match.
  final int? stockIndex;

  /// False in a row that is already all one category: the small line then gives only the condition.
  final bool showCategory;

  /// False leaves the save (bookmark) disc off. Only the post form's preview uses it: a listing that does not
  /// exist yet cannot be saved, so it must not carry a button that looks as if it could.
  final bool showSave;

  /// How wide a card of [shape] is.
  static double widthOf(CardShape shape) => switch (shape) {
    CardShape.feature => AppCards.featureWidth,
    CardShape.standard => AppCards.standardWidth,
    CardShape.grid => AppCards.gridWidth,
    CardShape.ticket => AppCards.ticketWidth,
    CardShape.shelf => AppCards.shelfWidth,
  };

  /// How tall a card of [shape] is. The pictures are fixed; the lines of text grow with the phone's text size,
  /// so a row grows with them and nothing is cut.
  ///
  /// Each line of text is counted at its height rounded UP to a whole point, because Flutter lays a line out at a
  /// whole number of points: at 130 % a 25-point line is 32.5 by arithmetic but takes 33, so a card added up
  /// without rounding came out 0.8 short and its price overflowed (found by the SRS slice-1 tab-label test,
  /// 2026-10-25). At 100 % and 200 % every line is already whole, so nothing moves there.
  ///
  /// [tileHeight] is the picture's height when it is not the shape's own ([ListingCard.tileHeight]).
  static double heightOf(CardShape shape, TextScaler scaler, {double? tileHeight}) {
    double text(double points) => scaler.scale(points);
    double line(double points) => scaler.scale(points).ceilToDouble();
    final double tile = tileHeight ?? ownTileHeight(shape);
    return switch (shape) {
      CardShape.feature => tile + AppCards.tileToText + text(14) + 4 + 2 * line(25) + 4 + line(24),
      CardShape.standard => tile + AppCards.tileToText + text(14) + 2 + 2 * line(20) + 4 + line(22),
      CardShape.grid => tile + AppCards.tileToText + text(14) + 2 + 2 * line(20) + 4 + line(22),
      CardShape.ticket => _ticketHeight(scaler),
      CardShape.shelf => tile + AppCards.tileToText + text(14) + 2 + line(22) + line(18),
    };
  }

  /// How tall the picture of a card of [shape] is at the shape's own width.
  static double ownTileHeight(CardShape shape) => switch (shape) {
    CardShape.feature => AppCards.featureTileHeight,
    CardShape.standard => AppCards.standardTileHeight,
    CardShape.grid => AppCards.gridTileHeight,
    CardShape.ticket => AppCards.ticketHeight,
    CardShape.shelf => AppCards.shelfCoverHeight,
  };

  /// How tall the picture of a card of [shape] is when the card is [width] wide, keeping the picture's shape.
  /// (A whole number of points, so a card's parts still add up exactly.)
  static double tileHeightAt(CardShape shape, double width) =>
      (ownTileHeight(shape) * width / widthOf(shape)).floorToDouble();

  /// THE LAPTOP'S ONE CARD SIZE. How tall the picture of any card [width] wide is in the students' laptop frame:
  /// the grid card's shape, whatever the row. Home's sections, the search results, a row opened in full and
  /// Bookmarks all lay their cards out in the same columns ([ListingGrid.deskLeastWidth]) with pictures this tall,
  /// so a card is one size on every page. (A ticket is not a picture card: it keeps its own shape.)
  static double deskTileHeight(double width) => tileHeightAt(CardShape.grid, width);

  /// How wide a book cover [height] tall stands (the shelf's own shape).
  static double shelfCoverWidthAt(double height) =>
      (AppCards.shelfWidth * height / AppCards.shelfCoverHeight).floorToDouble();

  static double _ticketHeight(TextScaler scaler) {
    final double words = scaler.scale(14) + scaler.scale(28) + 4 + scaler.scale(20) + 2 + scaler.scale(18);
    final double needed = AppCards.ticketPadding + words + AppSpace.s8 + AppCards.timeBarHeight;
    return needed < AppCards.ticketHeight ? AppCards.ticketHeight : needed;
  }

  /// The picture's paper: the one the row asked for, or the one the listing's id picks.
  int get _stock => stockIndex ?? TileLook.forId(listing.id).stockIndex;

  void _open(BuildContext context) => context.push(RoutePaths.listing(listing.id, from: source, stock: _stock));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    // An auction's card goes by its countdown's own beat, so "2m" turns into "1m" the moment that is true, not at
    // the clock's next minute (listings_providers.dart, CountdownNow). Every other card goes by the shared tick.
    final DateTime now = ref.watch(nowFor(listing));
    final CategoryCatalog catalog = ref.watch(categoryCatalogProvider);
    final Auction? auction = listing.auction;
    final bool live = auction?.isLiveAt(now) ?? false;
    final Duration left = auction == null ? Duration.zero : auction.endsAt.difference(now);

    final Widget body = switch (shape) {
      CardShape.ticket => _Ticket(listing: listing, stock: _stock, source: source, now: now, left: left),
      CardShape.shelf => _Shelf(
        listing: listing,
        source: source,
        live: live,
        left: left,
        coverHeight: tileHeight ?? AppCards.shelfCoverHeight,
        // In a laptop's column the cover keeps a book's shape and stands at the start of the column; on the phone
        // the card is exactly as wide as its cover.
        coverWidth: StudentDesk.of(context) && tileHeight != null ? shelfCoverWidthAt(tileHeight!) : null,
      ),
      CardShape.feature || CardShape.standard || CardShape.grid => _Stacked(
        listing: listing,
        shape: shape,
        tileHeight: tileHeight ?? ownTileHeight(shape),
        stock: _stock,
        source: source,
        showCategory: showCategory,
        live: live,
        left: left,
        priceWords: priceWords,
        now: now,
        catalog: catalog,
      ),
    };

    return SizedBox(
      key: Key('card-$source-${listing.id}'),
      width: width ?? widthOf(shape),
      height: heightOf(shape, scaler, tileHeight: tileHeight),
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: _Pressable(label: spokenSummary(listing, now, catalog), onTap: () => _open(context), child: body),
          ),
          // The save disc is a separate layer over the card, so pressing it never presses the card.
          if (showSave) _saveDisc(),
        ],
      ),
    );
  }

  Widget _saveDisc() {
    // A 36 disc in a 44 tap area: placing the tap area 4 in puts the disc itself 8 in (spec 4.3).
    const double inset = AppCards.saveDiscInset - (AppMetrics.minTapTarget - AppCards.saveDisc) / 2;
    final SaveDisc disc = SaveDisc(
      key: Key('save-$source-${listing.id}'),
      listingId: listing.id,
      title: listing.title,
      onPicture: shape != CardShape.shelf && shape != CardShape.ticket,
    );
    return switch (shape) {
      // A ticket's picture is a small square, and a disc on it would cover the drawing. The disc sits in the
      // ticket's top-right corner instead, on the white.
      CardShape.ticket => Positioned(top: inset, right: inset, child: disc),
      // A book cover is lettered right up to its corner, so the disc sits beside the words under it.
      CardShape.shelf => Positioned(
        right: 0,
        top: (tileHeight ?? AppCards.shelfCoverHeight) + AppCards.tileToText,
        child: disc,
      ),
      CardShape.feature || CardShape.standard || CardShape.grid => Positioned(top: inset, right: inset, child: disc),
    };
  }

  /// The whole card as one sentence, for VoiceOver: a card is ONE stop, read as a sentence (spec 7). [catalog] names
  /// the listing's top-level category.
  static String spokenSummary(Listing listing, DateTime now, CategoryCatalog catalog) {
    final Auction? auction = listing.auction;
    final String price = PriceTag.format(
      listing.currentPrice.toDouble(),
      perMonth: pricedPerMonth(catalog, listing.categorySlug),
    );
    final List<String> parts = <String>[
      listing.title,
      if (!listing.isAvailable)
        'Item no longer available. ${bookmarkDaysLeftWords(listing.daysLeftInBookmarks(now))}'
      else if (auction != null)
        // Before anyone bids the price is the starting bid, not a bid: said as the ticket writes it ("Starts at $15").
        'Auction, ${auction.bidCount == 0 ? 'starts at' : 'top bid'} $price, '
            '${countdownSpoken(auction.endsAt.difference(now))}'
      else
        price,
      '${catalog.shownNameOf(listing.categorySlug)}, ${listing.condition.label}',
    ];
    // No "." added after a part that already ends a sentence (round 4 R14).
    return spokenJoin(parts, closed: true);
  }
}

/// Shrinks a little while a finger is on it (to 97 %, in 120 ms) and runs [onTap] when the finger lifts.
class _Pressable extends StatefulWidget {
  const _Pressable({required this.label, required this.onTap, required this.child});

  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    final Widget card = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      child: AnimatedScale(
        scale: _down && !still ? 0.97 : 1,
        duration: AppMotion.press,
        curve: AppMotion.pressCurve,
        // A stop for the Tab key, opened by Enter and Space, with the ring round the card while the keyboard is on
        // it (2026-12-17: cards answered taps only). Nothing shows without a keyboard.
        child: KeyboardReach(onPressed: widget.onTap, ringRadius: AppRadius.tile, child: widget.child),
      ),
    );
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      // In the laptop's frame the mouse shows the pointing hand over a card, as over anything that opens.
      child: StudentDesk.of(context) ? MouseRegion(cursor: SystemMouseCursors.click, child: card) : card,
    );
  }
}

/// The small line of capitals on a card: "ELECTRONICS · LIKE NEW". When that is too long for the card it is
/// NOT cut: the card shows the next shorter choice in [choices] that fits whole. Only when not even the shortest
/// fits (a long category name on a narrow card: "TEXTBOOKS & COURSE MATERIALS") does it end in "…", after a whole
/// word, so it never stops in the middle of a word at the card's edge.
class _FittedKicker extends StatelessWidget {
  const _FittedKicker({required this.choices});

  /// Longest first. The last one is used, ending in "…", when nothing fits.
  final List<String> choices;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final TextScaler scaler = MediaQuery.textScalerOf(context);
        final TextStyle style = DefaultTextStyle.of(context).style.merge(AppType.kicker);
        String shown = choices.last;
        bool whole = false;
        for (final String choice in choices) {
          final TextPainter painter = TextPainter(
            text: TextSpan(text: choice, style: style),
            textDirection: TextDirection.ltr,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final bool fits = painter.width <= constraints.maxWidth;
          painter.dispose();
          if (fits) {
            shown = choice;
            whole = true;
            break;
          }
        }
        // Nothing fits whole: the shortest choice ends after its last whole word that fits, with "…" ("TEXTBOOKS &
        // COURSE…"), never inside a word ("TEXTBOOKS & COURSE MAT…").
        if (!whole) {
          shown = WholeWordText.fit(
            shown,
            style: style,
            maxLines: 1,
            maxWidth: constraints.maxWidth,
            textScaler: scaler,
          );
        }
        return Text(
          shown,
          maxLines: 1,
          softWrap: false,
          overflow: whole ? TextOverflow.clip : TextOverflow.ellipsis,
          style: AppType.kicker,
        );
      },
    );
  }
}

/// The choices for a card's small line, longest first, in capitals. The category is the listing's top-level one, by
/// the name [catalog] gives it.
List<String> kickerChoices(Listing listing, CategoryCatalog catalog, {required bool showCategory}) {
  final String category = catalog.shownNameOf(listing.categorySlug).toUpperCase();
  final String condition = listing.condition.label.toUpperCase();
  // A room has no "condition" worth printing.
  if (pricedPerMonth(catalog, listing.categorySlug)) return <String>[category];
  if (!showCategory) return <String>[condition];
  return <String>['$category · $condition', category];
}

/// The title as a card shows it: without the course code the demo titles carry after a long dash, and with a
/// one- or two-letter last word kept on the line before it ("size M" never leaves "M" alone).
String cardTitle(Listing listing) => keepLastWordAttached(displayTitle(listing));

/// The title as a ticket shows it, on its one line: up to the first comma. "Standing fan, 16 inch,
/// oscillating" gives "Standing fan". The details are one tap away, on the listing's page.
String ticketTitle(Listing listing) => displayTitle(listing).split(', ').first;

/// The feature, standard and grid shapes: a picture, then the small line, the title and the price.
class _Stacked extends StatelessWidget {
  const _Stacked({
    required this.listing,
    required this.shape,
    required this.tileHeight,
    required this.stock,
    required this.source,
    required this.showCategory,
    required this.live,
    required this.left,
    required this.now,
    required this.catalog,
    this.priceWords,
  });

  final Listing listing;
  final CardShape shape;
  final double tileHeight;
  final int stock;
  final String source;
  final bool showCategory;
  final bool live;
  final Duration left;
  final DateTime now;
  final CategoryCatalog catalog;
  final String? priceWords;

  @override
  Widget build(BuildContext context) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool feature = shape == CardShape.feature;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          height: tileHeight,
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: Hero(
                  tag: tileHeroTag(listing.id, source),
                  flightShuttleBuilder: tileFlightShuttle,
                  child: ListingTile(
                    listing: listing,
                    stockIndex: stock,
                    corners: BorderRadius.circular(feature ? AppRadius.feature : AppRadius.tile),
                  ),
                ),
              ),
              if (listing.auction != null && listing.isAvailable)
                Positioned(
                  left: AppSpace.s8,
                  bottom: AppSpace.s8,
                  child: LcmBadge(label: auctionTagWords(live ? left : Duration.zero), tone: BadgeTone.timed),
                ),
              if (!listing.isAvailable)
                Positioned.fill(
                  child: UnavailableVeil(
                    daysLeft: listing.daysLeftInBookmarks(now),
                    corners: BorderRadius.circular(feature ? AppRadius.feature : AppRadius.tile),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppCards.tileToText),
        SizedBox(
          height: scaler.scale(14),
          child: _FittedKicker(choices: kickerChoices(listing, catalog, showCategory: showCategory)),
        ),
        SizedBox(height: feature ? 4 : 2),
        // The title takes one line or two; the price follows straight after it. (The card keeps room for two
        // lines, so every card in a row is the same height.) In the laptop's frame the title always takes the two
        // lines' room, so the prices of a line of cards sit on one level.
        if (StudentDesk.of(context))
          SizedBox(
            height: 2 * scaler.scale(feature ? 25 : 20).ceilToDouble(),
            child: Align(
              alignment: Alignment.topLeft,
              child: WholeWordText(
                cardTitle(listing),
                maxLines: 2,
                style: feature ? AppType.title3 : AppType.subheadStrong,
              ),
            ),
          )
        else
          WholeWordText(cardTitle(listing), maxLines: 2, style: feature ? AppType.title3 : AppType.subheadStrong),
        const SizedBox(height: 4),
        if (priceWords != null)
          Text(
            priceWords!,
            maxLines: 1,
            style: (feature ? AppType.price : AppType.priceSmall).copyWith(color: AppColors.inkSecondary),
          )
        else
          PriceTag(
            amount: listing.currentPrice.toDouble(),
            size: feature ? PriceSize.regular : PriceSize.small,
            perMonth: pricedPerMonth(catalog, listing.categorySlug),
          ),
      ],
    );
  }
}

/// The ticket: an auction. The countdown is the biggest thing on it, because time is the point.
class _Ticket extends StatelessWidget {
  const _Ticket({
    required this.listing,
    required this.stock,
    required this.source,
    required this.now,
    required this.left,
  });

  final Listing listing;
  final int stock;
  final String source;
  final DateTime now;
  final Duration left;

  @override
  Widget build(BuildContext context) {
    final Auction auction = listing.auction!;
    final bool live = auction.isLiveAt(now);
    final String bids = auction.bidCount == 0
        ? 'Starts at ${PriceTag.format(listing.currentPrice.toDouble())} · ${bidCountWords(0)}'
        : 'Top bid ${PriceTag.format(listing.currentPrice.toDouble())} · ${bidCountWords(auction.bidCount)}';

    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: AppColors.surface,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel)),
          side: BorderSide(color: AppColors.separator),
        ),
      ),
      child: ClipRSuperellipse(
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.panel)),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SizedBox(
                    width: AppCards.ticketHeight,
                    child: Hero(
                      tag: tileHeroTag(listing.id, source),
                      flightShuttleBuilder: tileFlightShuttle,
                      child: ListingTile(listing: listing, stockIndex: stock, corners: BorderRadius.zero),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      // The save disc sits in the top-right corner. The two short lines beside it (the
                      // small capitals and the countdown) never reach that far; the lines below it are
                      // free to use the ticket's whole width.
                      padding: const EdgeInsets.fromLTRB(
                        AppCards.ticketPadding,
                        AppCards.ticketPadding,
                        AppCards.ticketPadding,
                        AppCards.timeBarHeight,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(live ? 'ENDS IN' : 'AUCTION', style: AppType.kicker),
                          Text(live ? countdownWords(left) : 'Ended', maxLines: 1, style: AppType.countdown),
                          const SizedBox(height: 4),
                          WholeWordText(ticketTitle(listing), maxLines: 1, style: AppType.subheadStrong),
                          const SizedBox(height: 2),
                          Text(bids, maxLines: 1, softWrap: false, style: AppType.footnote),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(left: 0, right: 0, bottom: 0, child: TimeBar(share: shareOfTimeLeft(listing, now))),
          ],
        ),
      ),
    );
  }
}

/// The bar along the bottom of an auction: a dark track with a flame-yellow fill as long as the share of time
/// that is left. Flame means "time is running out" everywhere in LCM (spec 1, principle 3).
class TimeBar extends StatelessWidget {
  const TimeBar({required this.share, this.rounded = false, super.key});

  /// From 1 (just posted) down to 0 (ended).
  final double share;

  /// True gives the bar round ends (on the listing's page, where it stands alone).
  final bool rounded;

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    final BorderRadius ends = rounded ? BorderRadius.circular(AppCards.timeBarHeight / 2) : BorderRadius.zero;
    return ExcludeSemantics(
      child: SizedBox(
        height: AppCards.timeBarHeight,
        child: DecoratedBox(
          decoration: BoxDecoration(color: AppColors.brandBlueDeep, borderRadius: ends),
          // When the clock ticks, the fill slides to its new length over 600 ms (spec 6).
          child: AnimatedFractionallySizedBox(
            duration: still ? Duration.zero : const Duration(milliseconds: 600),
            curve: AppMotion.moveCurve,
            alignment: Alignment.centerLeft,
            widthFactor: share.clamp(0.0, 1.0),
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(color: AppColors.brandFlame, borderRadius: ends),
            ),
          ),
        ),
      ),
    );
  }
}

/// The shelf: a textbook's cover standing on its own, with its course code, price and condition under it.
class _Shelf extends StatelessWidget {
  const _Shelf({
    required this.listing,
    required this.source,
    required this.live,
    required this.left,
    required this.coverHeight,
    this.coverWidth,
  });

  final Listing listing;
  final String source;
  final bool live;
  final Duration left;
  final double coverHeight;

  /// How wide the cover stands, at the start of the card. Null = as wide as the card.
  final double? coverWidth;

  @override
  Widget build(BuildContext context) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final String course = (listing.course ?? '').trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          height: coverHeight,
          width: coverWidth,
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: Hero(
                  tag: tileHeroTag(listing.id, source),
                  flightShuttleBuilder: tileFlightShuttle,
                  child: StandingCover(listing: listing),
                ),
              ),
              if (listing.auction != null)
                Positioned(
                  left: AppSpace.s8,
                  bottom: AppSpace.s8,
                  child: LcmBadge(label: auctionTagWords(live ? left : Duration.zero), tone: BadgeTone.timed),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppCards.tileToText),
        // Room is left on the right for the save disc, which sits beside these lines.
        Padding(
          padding: const EdgeInsets.only(right: AppMetrics.minTapTarget),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                height: scaler.scale(14),
                // A sefer (a Jewish religious book) has no course code; the line says what it is instead.
                child: _FittedKicker(choices: <String>[if (course.isEmpty) 'SEFARIM' else course.toUpperCase()]),
              ),
              const SizedBox(height: 2),
              PriceTag(amount: listing.currentPrice.toDouble()),
              Text(listing.condition.label, maxLines: 1, style: AppType.footnote),
            ],
          ),
        ),
      ],
    );
  }
}

/// The veil over the picture of a bookmarked listing its seller deleted (SRS 3.2): the picture shows only faintly
/// under it, and on it, large, "Item No Longer Available", with how many days the bookmark has left. It shrinks
/// its words to fit rather than spill out of the picture at large text sizes.
class UnavailableVeil extends StatelessWidget {
  const UnavailableVeil({required this.daysLeft, required this.corners, super.key});

  final int daysLeft;
  final BorderRadius corners;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: corners,
        child: ColoredBox(
          key: const Key('unavailable-veil'),
          color: AppColors.unavailableVeil,
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s12),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ConstrainedBox(
                  // As wide as the narrowest picture's inside, so the words wrap the same on every card.
                  constraints: const BoxConstraints(maxWidth: AppCards.standardWidth - 2 * AppSpace.s12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(AppIcons.unavailable, size: AppMetrics.discIcon, color: AppColors.ink),
                      const SizedBox(height: AppSpace.s4),
                      const Text('Item No Longer Available', textAlign: TextAlign.center, style: AppType.headline),
                      const SizedBox(height: AppSpace.s4),
                      Text(
                        bookmarkDaysLeftWords(daysLeft),
                        textAlign: TextAlign.center,
                        style: AppType.footnote,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
