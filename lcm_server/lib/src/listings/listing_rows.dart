// The one SQL shape every list of listing cards uses, and the code that turns one of its rows into a card.
// Search results, a seller's own posts and (later) category rows all read listings the same way.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';

/// Selects the columns of a card: the listing, its category's slug and, for an auction, its price and deadline.
/// A caller appends its own WHERE, ORDER BY and LIMIT. listing_search is joined so a caller can filter and rank
/// on it; every listing has exactly one row there (kept by a trigger).
const listingCardSelect = '''
SELECT l.id, l.title, c.slug, l.condition, l.sale_format, l.status, l.price_cents,
       a.starting_price_cents, a.current_bid_cents, a.ends_at, l.seller_id, l.created_at
FROM listing l
JOIN category c ON c.id = l.category_id
JOIN listing_search s ON s.listing_id = l.id
LEFT JOIN auction a ON a.listing_id = l.id
''';

/// What a listing costs right now, for price filters and price sorting: the fixed price, or an auction's
/// current bid (its starting price before any bid), or zero for a free item.
const listingPriceSql =
    'COALESCE(l.price_cents, a.current_bid_cents, a.starting_price_cents, 0)';

/// Builds a card from one row of [listingCardSelect].
ListingCard listingCardFromRow(DatabaseResultRow row) => ListingCard(
  id: row[0] as int,
  title: row[1] as String,
  categorySlug: row[2] as String,
  condition: ListingCondition.fromJson(row[3] as String),
  saleFormat: SaleFormat.fromJson(row[4] as String),
  status: ListingStatus.fromJson(row[5] as String),
  priceCents: row[6] as int?,
  startingPriceCents: row[7] as int?,
  currentBidCents: row[8] as int?,
  auctionEndsAt: (row[9] as DateTime?)?.toUtc(),
  // A link to the cover thumbnail needs the Photos module's presigned URLs, which are not built yet.
  coverThumbUrl: null,
  sellerId: row[10] as int,
  createdAt: (row[11] as DateTime).toUtc(),
);
