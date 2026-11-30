// A two-column grid of listing cards: search results, a Home row opened with "See all", and the Saved tab.
//
// In a long grid the right-hand column sits 24 points lower than the left (spec 4.2). That small step is what
// stops a grid from looking like a spreadsheet. A grid of one line (two cards or fewer) does not step: with only
// two cards a step reads as a mistake, not a rhythm. The Saved tab turns the step off altogether.
import 'package:flutter/widgets.dart';

import '../../../core/theme/app_tokens.dart';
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
    super.key,
  });

  /// True lets the right-hand column sit 24 lower than the left when the grid has more than one line.
  final bool staggered;

  final List<Listing> listings;

  /// Goes into each card's key and travel tag; see [ListingCard.source].
  final String source;

  /// Wraps each card in something of the page's own (the Saved tab fades a card out as it leaves). Null = the
  /// card as it is.
  final Widget Function(Listing listing, Widget card)? decorate;

  final bool showCategory;

  Widget _card(Listing listing, int stock) {
    final Widget card = ListingCard(
      listing: listing,
      shape: CardShape.grid,
      source: source,
      stockIndex: stock,
      showCategory: showCategory,
    );
    return decorate == null ? card : decorate!(listing, card);
  }

  @override
  Widget build(BuildContext context) {
    final int lines = (listings.length + 1) ~/ 2;
    final double step = staggered && lines > 1 ? AppCards.gridStagger : 0;
    final double cardHeight = ListingCard.heightOf(CardShape.grid, MediaQuery.textScalerOf(context));
    // No card is cut from the same paper as the card before it, so the two in a line never match.
    final List<int> stocks = stockIndexesForRow(<String>[for (final Listing l in listings) l.id]);

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      // A builder makes each line only when it is about to scroll into view.
      sliver: SliverList.builder(
        itemCount: lines,
        itemBuilder: (BuildContext context, int line) {
          final int left = line * 2;
          final int right = left + 1;
          return SizedBox(
            height: cardHeight + step + AppSpace.s4,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                _card(listings[left], stocks[left]),
                if (right < listings.length)
                  Padding(
                    padding: EdgeInsets.only(top: step),
                    child: _card(listings[right], stocks[right]),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
