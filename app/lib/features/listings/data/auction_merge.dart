// The one rule for "which copy of an auction is right" (server build). The app holds one copy of an auction and is
// handed others from three kinds of source, which do not arrive in the order they were made. No UI, no network.
import 'listing.dart';

/// Where a copy of an auction came from. A full copy is the server's answer about this student (getListing,
/// getAuction, a bid's answer). An event has the public numbers. A card has fewer.
enum AuctionSource { full, event, card }

/// The copy to keep, of the one the app holds and one that just arrived.
Auction fresher(Auction held, Auction incoming, {required AuctionSource from}) {
  // The seller made a new auction on the same listing.
  if (held.id != null && incoming.id != null && held.id != incoming.id) return incoming;
  final String? id = held.id ?? incoming.id;
  if (_isOlder(incoming, held)) {
    // Only what can never stop being true is taken from an older copy. This is a bid's own answer arriving after
    // the event of a later bid: the page keeps the later numbers, and knows the student bid.
    return held.copyWith(id: id, bidByMe: held.bidByMe || incoming.bidByMe);
  }
  if (from == AuctionSource.full) return incoming;
  final bool card = from == AuctionSource.card;
  return Auction(
    currentBid: incoming.currentBid,
    bidCount: incoming.bidCount,
    endsAt: incoming.endsAt,
    state: incoming.state,
    id: id,
    // A card knows neither the minimum increase nor the lowest next bid. With no floor, nextBidFloor works it out
    // from the increase the app already knew.
    minIncrease: card ? held.minIncrease : incoming.minIncrease,
    floor: card ? null : incoming.floor,
    // A higher count means someone else bid: the leader cannot have.
    leading: held.leading && incoming.state == AuctionState.open && incoming.bidCount <= held.bidCount,
    bidByMe: held.bidByMe,
    // The result comes only from a full copy, so an event that says "ended" does not record it.
    recorded: held.recorded,
    wonByMe: held.wonByMe,
    winnerName: held.winnerName,
    chatId: held.chatId,
  );
}

/// True when [incoming] was made before [held]: a copy that is not open is newer than an open one, and otherwise
/// the higher number of bids is newer. With the same number of bids, a copy that has LCM's stored result is newer
/// than one that has not: a read sent before the close was stored can arrive after the one that brought the
/// result, and must not put the page back to "LCM is recording the result." Otherwise the two are the same age.
bool _isOlder(Auction incoming, Auction held) {
  final bool incomingOpen = incoming.state == AuctionState.open;
  final bool heldOpen = held.state == AuctionState.open;
  if (incomingOpen != heldOpen) return incomingOpen;
  if (incoming.bidCount != held.bidCount) return incoming.bidCount < held.bidCount;
  return held.recorded && !incoming.recorded;
}

/// The rule, for the two places that hold a full copy of a listing beside a short row of it: the store
/// (server_listings.dart) and the search results (server_search.dart).
extension FresherAuction on Listing {
  /// This copy, with its auction's numbers from the short [row] of the same listing where the row's are newer.
  Listing withFresherRow(Listing row) {
    final Auction? held = auction;
    final Auction? incoming = row.auction;
    if (held == null || incoming == null) return this;
    return copyWith(auction: fresher(held, incoming, from: AuctionSource.card));
  }

  /// This short row, after a full copy of its auction reached the app. A row fetched BEFORE that copy says the same
  /// number of bids, and would otherwise count as the same age and bring the older price or end time back (the
  /// seller of an auction without bids changed them).
  Listing learning(Auction full) {
    final Auction? held = auction;
    return held == null ? this : copyWith(auction: fresher(held, full, from: AuctionSource.full));
  }
}
