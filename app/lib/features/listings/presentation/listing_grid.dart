// A two-column grid of listing cards: search results, a Home row opened with "See all", and the Saved tab.
//
// In a long grid the right-hand column sits 24 points lower than the left (spec 4.2). That small step is what
// stops a grid from looking like a spreadsheet. A grid of one line (two cards or fewer) does not step: with only
// two cards a step reads as a mistake, not a rhythm. The Saved tab turns the step off altogether.
//
// ON A PHONE NARROWER THAN THE REFERENCE ONE the two cards share the line: each is as wide as half of what the gap
// between them leaves, and its picture shrinks with it, keeping its shape ([ListingGrid.phoneCardWidth]). The card's
// own width, 194, is two cards and the 12-point gap on the 440-wide reference phone exactly, and the grid was drawn
// at that width on every phone since it was first written: two cards overflowed the line by 35 points on a 393-wide
// iPhone and by 53 on a 375-wide one, and at 430 they sat 2 points apart. From 440 up nothing changes.
//
// In the students' laptop frame it is a grid of as many columns as fit the room (four in a 1024 window, five from
// about 1440), each card as wide as its column with its picture grown to match, in straight lines: a step between
// five columns would be noise, not rhythm.
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show SliverConstraints;
import 'package:flutter/widgets.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/student_desk.dart';
import '../data/listing.dart';
import 'listing_card.dart';
import 'tiles/tile_look.dart';

/// A sliver (a piece of a scrolling page) holding [listings] two to a line.
class ListingGrid extends StatelessWidget {
  const ListingGrid({
    required this.listings,
    required this.source,
    this.showCategory = true,
    this.decorate,
    this.staggered = true,
    this.deskCardWidth,
    super.key,
  });

  /// On a laptop: every card this wide, as many as fit, rather than columns sharing the width (the results beside
  /// the services' column keep the width of Home's other cards).
  final double? deskCardWidth;

  /// True lets the right-hand column sit 24 lower than the left when the grid has more than one line.
  final bool staggered;

  final List<Listing> listings;

  /// Goes into each card's key and travel tag; see [ListingCard.source].
  final String source;

  /// Wraps each card in something of the page's own (the Saved tab fades a card out as it leaves). Null = the
  /// card as it is.
  final Widget Function(Listing listing, Widget card)? decorate;

  final bool showCategory;

  /// The narrowest a card is in the laptop's grid: a little wider than the phone's, so a title keeps to two lines.
  static const double deskLeastWidth = 200;

  /// How wide each of a phone's two cards is in a line [room] points wide: the card's own width where two of them and
  /// the gap between them fit (the 440-wide reference phone, exactly, and anything wider), and otherwise half of what
  /// the gap leaves, in whole points.
  static double phoneCardWidth(double room) =>
      math.max(0, math.min(AppCards.gridWidth, ((room - AppSpace.cardGap) / 2).floorToDouble()));

  Widget _card(Listing listing, int stock, {double? width}) {
    final Widget card = ListingCard(
      listing: listing,
      shape: CardShape.grid,
      source: source,
      stockIndex: stock,
      showCategory: showCategory,
      width: width,
      tileHeight: width == null ? null : ListingCard.tileHeightAt(CardShape.grid, width),
    );
    return decorate == null ? card : decorate!(listing, card);
  }

  @override
  Widget build(BuildContext context) {
    if (StudentDesk.of(context)) {
      final TextScaler scaler = MediaQuery.textScalerOf(context);
      final List<int> stocks = stockIndexesForRow(<String>[for (final Listing l in listings) l.id]);
      return SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
        sliver: DeskSliverGrid(
          count: listings.length,
          least: deskLeastWidth,
          width: deskCardWidth,
          heightFor: (double width) => ListingCard.heightOf(
            CardShape.grid,
            scaler,
            tileHeight: ListingCard.tileHeightAt(CardShape.grid, width),
          ),
          itemBuilder: (BuildContext context, int i, double width) => _card(listings[i], stocks[i], width: width),
        ),
      );
    }
    final int lines = (listings.length + 1) ~/ 2;
    final double step = staggered && lines > 1 ? AppCards.gridStagger : 0;
    // The room between two lines is the same with or without the step: the Saved tab's unstepped lines left only 4
    // points (7 to 9 between a price and the next picture) where search results leave the step's 24 more.
    final double lineGap = lines > 1 ? AppCards.gridStagger : 0;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    // No card is cut from the same paper as the card before it, so the two in a line never match.
    final List<int> stocks = stockIndexesForRow(<String>[for (final Listing l in listings) l.id]);

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      // The line's width is known only here, inside the page's margins.
      sliver: SliverLayoutBuilder(
        builder: (BuildContext context, SliverConstraints room) {
          // Null on a phone as wide as the reference one, or wider: the card at its own width, as it always was.
          final double shared = phoneCardWidth(room.crossAxisExtent);
          final double? width = shared < AppCards.gridWidth ? shared : null;
          final double cardHeight = ListingCard.heightOf(
            CardShape.grid,
            scaler,
            tileHeight: width == null ? null : ListingCard.tileHeightAt(CardShape.grid, width),
          );
          // A builder makes each line only when it is about to scroll into view.
          return SliverList.builder(
            itemCount: lines,
            itemBuilder: (BuildContext context, int line) {
              final int left = line * 2;
              final int right = left + 1;
              return SizedBox(
                height: cardHeight + lineGap + AppSpace.s4,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    _card(listings[left], stocks[left], width: width),
                    if (right < listings.length)
                      Padding(
                        padding: EdgeInsets.only(top: step),
                        child: _card(listings[right], stocks[right], width: width),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
