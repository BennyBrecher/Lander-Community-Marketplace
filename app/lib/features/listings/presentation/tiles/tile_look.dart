// HOW a listing's picture looks: which paper it is cut from, which shape sits behind the object, how far the
// object is turned. All of it is "seeded": worked out by formula from the listing's id, so it looks random but a
// listing keeps the same picture on Home, on Saved and on its own page. Spec 5.1.
import 'package:flutter/widgets.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/util/seed.dart';

/// The plain shape behind the object.
enum TileBackdrop { circle, arch, tiltedSquare }

/// How a book cover is laid out (spec 5.4).
enum CoverLayout {
  /// A coloured band across the top holds the course code.
  band,

  /// A quarter-disc in the bottom-right corner.
  corner,

  /// Two thin rules, one near the top and one near the bottom.
  rules,
}

@immutable
class TileLook {
  const TileLook({
    required this.stockIndex,
    required this.backdrop,
    required this.turnDegrees,
    required this.cover,
    required this.coverLayout,
  });

  /// The look for the listing [id].
  ///
  /// [stockIndex] forces the paper: the listing's own page passes the paper its card used, so the big picture
  /// matches the small one. [avoidStockIndex] is the paper of the card to the LEFT in a row: a card that would
  /// repeat it takes the next paper instead, so two neighbours never match.
  factory TileLook.forId(String id, {int? stockIndex, int? avoidStockIndex}) {
    final int hash = fnv1a32(id);
    int stock = stockIndex ?? hash % AppStocks.all.length;
    if (stockIndex == null && stock == avoidStockIndex) stock = (stock + 1) % AppStocks.all.length;
    final int coverSeed = hash >> 4;
    return TileLook(
      stockIndex: stock % AppStocks.all.length,
      backdrop: TileBackdrop.values[(hash ~/ 4) % TileBackdrop.values.length],
      turnDegrees: _turns[(hash ~/ 256) % _turns.length],
      cover: AppCovers.all[coverSeed % AppCovers.all.length],
      coverLayout: CoverLayout.values[(coverSeed ~/ AppCovers.all.length) % CoverLayout.values.length],
    );
  }

  static const List<double> _turns = <double>[-6, -3, 0, 3, 6];

  /// A book cover is always turned the same way, a little to the left.
  static const double coverTurnDegrees = -5;

  final int stockIndex;
  final TileBackdrop backdrop;
  final double turnDegrees;
  final CoverColours cover;
  final CoverLayout coverLayout;

  PaperStock get stock => AppStocks.all[stockIndex];

  /// True when the picture's ground is dark (the "ink" stock), so anything laid over it must be light.
  bool get isDark => identical(stock, AppStocks.ink);

  @override
  bool operator ==(Object other) =>
      other is TileLook &&
      other.stockIndex == stockIndex &&
      other.backdrop == backdrop &&
      other.turnDegrees == turnDegrees &&
      other.cover == cover &&
      other.coverLayout == coverLayout;

  @override
  int get hashCode => Object.hash(stockIndex, backdrop, turnDegrees, cover, coverLayout);
}

/// The paper each card in a row uses, left to right, with no two neighbours alike.
List<int> stockIndexesForRow(List<String> ids) {
  final List<int> stocks = <int>[];
  int? left;
  for (final String id in ids) {
    final int stock = TileLook.forId(id, avoidStockIndex: left).stockIndex;
    stocks.add(stock);
    left = stock;
  }
  return stocks;
}
