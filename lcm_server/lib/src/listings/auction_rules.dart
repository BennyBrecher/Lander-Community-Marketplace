// The auction rules that touch no database: the clock, the limits, "is it open", the next minimum bid, the check
// of an amount and the order in which a bid is refused. It imports the row classes, the refusal class and the
// sentences only, so any module may import it.
import '../generated/protocol.dart';
import '../shared/rule_failure.dart';
import 'auction_words.dart';

/// $100,000: the listing form's own limit.
const maxStartingPriceCents = 10000000;

/// $1,000: the listing form's own limit.
const maxMinIncrementCents = 100000;

/// $1,000,000: ten times the largest starting price.
const maxBidCents = 100000000;

/// How long an auction may run, at least and at most.
const shortestAuction = Duration(hours: 1);
const longestAuction = Duration(days: 7);

/// How far outside those two an end time may fall: a phone's clock may be a little off.
const auctionWindowSlack = Duration(minutes: 5);

/// The clock every auction rule goes by. Search, matching, bookmarks and the dashboard read it too.
abstract final class AuctionClock {
  /// A test replaces it.
  static DateTime Function() clock = DateTime.now;

  /// The moment it is now, in UTC.
  static DateTime now() => clock().toUtc();
}

/// True while bids are taken: stored open AND the clock is before the deadline. At exactly the deadline it is
/// over.
bool auctionOpenAt(Auction auction, DateTime now) =>
    auction.status == AuctionStatus.open && now.isBefore(auction.endsAt);

/// The status a page is told: stored open but past the deadline reads closed.
AuctionStatus auctionStatusAt(Auction auction, DateTime now) =>
    auction.status == AuctionStatus.open && !auctionOpenAt(auction, now)
    ? AuctionStatus.closed
    : auction.status;

/// What the next bid must reach, in cents, always a whole dollar: the starting price before the first bid, then
/// the current bid plus the minimum increase, rounded up to the next dollar.
int minimumNextBidCents(Auction auction) {
  // Capped so that a hand-edited row can never make the sum wrap around.
  int capped(int cents) => cents > 2 * maxBidCents ? 2 * maxBidCents : cents;
  final current = auction.currentBidCents;
  final floor = current == null
      ? capped(auction.startingPriceCents)
      : capped(current) + capped(auction.minIncrementCents);
  return ((floor + 99) ~/ 100) * 100;
}

/// Refuses with invalid_input on field 'amountCents' unless the amount is above zero, a whole dollar and at most
/// [maxBidCents].
void checkBidAmount(int amountCents) {
  if (amountCents <= 0) throw RuleFailure.invalid('amountCents', bidAboveZero);
  if (amountCents % 100 != 0) {
    throw RuleFailure.invalid('amountCents', bidWholeDollars);
  }
  if (amountCents > maxBidCents) {
    throw RuleFailure.invalid('amountCents', bidTooLarge);
  }
}

/// Why a bid is refused, or null when it is accepted. The order is fixed: the auction is over (or its listing was
/// taken down), the bidder is the seller, the bidder already leads, the amount is too low. `stored` says whether
/// the refusal is kept under the request ID; "you already lead" is not, because it stops being true the moment
/// someone bids higher.
({Outcome outcome, bool stored})? bidRefusal(
  Auction auction,
  Listing listing, {
  required int bidderId,
  required int amountCents,
  required DateTime now,
}) {
  ({Outcome outcome, bool stored}) refused(
    OutcomeCode code,
    String reason, {
    bool stored = true,
  }) => (
    outcome: Outcome(code: code, reason: reason),
    stored: stored,
  );

  if (!auctionOpenAt(auction, now) ||
      listing.status != ListingStatus.available) {
    return refused(OutcomeCode.auction_closed, biddingClosed);
  }
  if (listing.sellerId == bidderId) {
    return refused(OutcomeCode.forbidden, ownAuction);
  }
  if (auction.leaderId == bidderId) {
    return refused(OutcomeCode.forbidden, alreadyLeading, stored: false);
  }
  if (amountCents < minimumNextBidCents(auction)) {
    return refused(OutcomeCode.price_changed, bidTooLow);
  }
  return null;
}

/// [time] in UTC with everything below the second dropped.
DateTime wholeSecond(DateTime time) {
  final utc = time.toUtc();
  return DateTime.utc(
    utc.year,
    utc.month,
    utc.day,
    utc.hour,
    utc.minute,
    utc.second,
  );
}

/// A time as SQL text in UTC with no zone, which is how Serverpod stores one; cast it with ::timestamp.
String auctionSqlTime(DateTime at) =>
    at.toUtc().toIso8601String().replaceFirst('Z', '');
