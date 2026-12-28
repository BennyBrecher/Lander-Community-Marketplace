// The one SQL shape every list of listing cards uses, and the code that turns one of its rows into a card.
// Search results, a seller's own posts and (later) category rows all read listings the same way.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';

/// Selects the columns of a card: the listing, its category's slug, for an auction its price, deadline, number of
/// bids and stored status, and the majors it is marked as useful for. looking_for_answers.dart and
/// recommendations/interest_strategy.dart add their own columns after these ([listingCardColumnCount]). A caller appends its own WHERE, ORDER BY and LIMIT. listing_search is joined so a caller can filter and rank
/// on it; every listing has exactly one row there (kept by a trigger).
const listingCardSelect = '''
SELECT l.id, l.title, c.slug, l.condition, l.sale_format, l.status, l.price_cents,
       a.starting_price_cents, a.current_bid_cents, a.ends_at, l.seller_id, l.created_at,
       a.last_bid_seq, a.status, l.majors
FROM listing l
JOIN category c ON c.id = l.category_id
JOIN listing_search s ON s.listing_id = l.id
LEFT JOIN auction a ON a.listing_id = l.id
''';

/// How many columns [listingCardSelect] has, so a query that adds its own after them knows where they start.
const listingCardColumnCount = 15;

/// Leaves out auctions that no longer take bids. For a query that joins `auction a`, as every
/// [listingCardSelect] query does. Its @now is auctionSqlTime(AuctionClock.now()); a query that does not use
/// @now must not be handed it, because the driver refuses a value the SQL does not name.
const listingAuctionLiveSql =
    "(a.id IS NULL OR (a.status = 'open' AND a.ends_at > @now::timestamp))";

/// The same rule for a query that has only `listing l`.
const listingAuctionLiveNoJoinSql =
    "NOT EXISTS (SELECT 1 FROM auction x WHERE x.listing_id = l.id "
    "AND (x.status <> 'open' OR x.ends_at <= @now::timestamp))";

/// What a listing costs right now, for price filters and price sorting: the fixed price, or an auction's
/// current bid (its starting price before any bid), or zero for a free item.
const listingPriceSql =
    'COALESCE(l.price_cents, a.current_bid_cents, a.starting_price_cents, 0)';

/// Builds a card from one row of [listingCardSelect], as it stands at [now].
ListingCard listingCardFromRow(
  DatabaseResultRow row,
  DateTime now,
) => ListingCard(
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
  bidCount: row[12] as int?,
  auctionStatus: _statusAt(row[13] as String?, row[9] as DateTime?, now),
  // A json column: the driver hands over the list it holds, already read.
  majors: (row[14] as List?)?.cast<String>().toList(),
);

/// What a card says of its auction, by the rule of auctionStatusAt: stored open but past the deadline reads
/// closed. Null for a listing with no auction.
AuctionStatus? _statusAt(String? stored, DateTime? endsAt, DateTime now) {
  if (stored == null) return null;
  final status = AuctionStatus.fromJson(stored);
  return status == AuctionStatus.open && !endsAt!.toUtc().isAfter(now)
      ? AuctionStatus.closed
      : status;
}
