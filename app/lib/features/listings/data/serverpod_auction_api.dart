// The real [AuctionApi]: the auction calls of the generated Serverpod client, and the translation between Serverpod's
// auction shapes and the app's own Auction (server build only). Serverpod keeps cents; the app shows whole dollars.
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_outcome.dart';
import '../../../core/demo/outcome.dart';
import 'auction_api.dart';
import 'listing.dart';
import 'server_clock.dart';

/// An auction as the server tells this student about it: the full copy. A field an older server does not send
/// means "not known", and keeps the app's default.
Auction auctionFromView(api.AuctionView v) => Auction(
      id: '${v.id}',
      currentBid: _dollars(v.currentBidCents ?? v.startingPriceCents),
      bidCount: v.bidCount,
      endsAt: v.endsAt.toLocal(),
      minIncrease: _dollars(v.minIncrementCents),
      floor: _dollarsUp(v.minimumNextBidCents),
      state: auctionStateFromApi(v.status),
      recorded: v.closedAt != null || v.status == api.AuctionStatus.canceled,
      leading: v.iAmLeading,
      bidByMe: v.iBid ?? false,
      wonByMe: v.iWon ?? false,
      winnerName: v.winnerUsername,
      chatId: v.conversationId == null ? null : '${v.conversationId}',
    );

/// An auction's public numbers after a saved change. It never says the result is recorded, even when it carries
/// closedAt: who won comes only with a full copy (auction_merge.dart).
Auction auctionFromEvent(api.AuctionEvent e) => Auction(
      id: '${e.auctionId}',
      currentBid: _dollars(e.currentBidCents ?? e.startingPriceCents),
      bidCount: e.bidCount,
      endsAt: e.endsAt.toLocal(),
      minIncrease: _dollars(e.minIncrementCents),
      floor: _dollarsUp(e.minimumNextBidCents),
      state: auctionStateFromApi(e.status),
    );

AuctionState auctionStateFromApi(api.AuctionStatus status) => switch (status) {
      api.AuctionStatus.open => AuctionState.open,
      api.AuctionStatus.closed => AuctionState.ended,
      api.AuctionStatus.canceled => AuctionState.canceled,
    };

int _dollars(int cents) => (cents / 100).round();

/// The lowest bid in whole dollars, rounded up: a dollar less would be refused.
int _dollarsUp(int cents) => (cents + 99) ~/ 100;

/// What the app says for an auction id that is not a number: it is not one of LCM's auctions.
const NotAllowed _notHere = NotAllowed("You can't do that here.");

class ServerpodAuctionApi implements AuctionApi {
  /// [_auction] is the generated client's Auction endpoint (`client.auction`): the only part of the client this
  /// needs. [_noteClock] is told the server's time with every answer.
  const ServerpodAuctionApi(this._auction, this._noteClock);

  final api.EndpointAuction _auction;
  final NoteServerClock _noteClock;

  @override
  Future<BidAnswer> placeBid(String auctionId, int dollars, {required String requestId}) async {
    final int? id = int.tryParse(auctionId);
    if (id == null) return const BidAnswer(_notHere);
    try {
      final Stopwatch took = Stopwatch()..start();
      final api.BidOutcome result = await _auction.placeBid(id, dollars * 100, requestId);
      _noteClock(result.now, took: took.elapsed);
      final api.AuctionView? view = result.auction;
      return BidAnswer(outcomeFrom(result.outcome), auction: view == null ? null : auctionFromView(view));
    } on Object catch (error) {
      return BidAnswer(outcomeFromError(error));
    }
  }

  @override
  Future<Auction?> auction(String auctionId) async {
    final int? id = int.tryParse(auctionId);
    if (id == null) return null;
    try {
      final Stopwatch took = Stopwatch()..start();
      final api.AuctionResult result = await _auction.getAuction(id);
      _noteClock(result.now, took: took.elapsed);
      final api.AuctionView? view = result.auction;
      // (outcomeFrom reports a temporary failure to the maintenance notice.)
      return outcomeFrom(result.outcome) is Succeeded && view != null ? auctionFromView(view) : null;
    } on Object catch (error) {
      failureFromError(error); // reported to the maintenance notice
      return null;
    }
  }

  @override
  Stream<Auction> watch(String auctionId) {
    final int? id = int.tryParse(auctionId);
    if (id == null) return Stream<Auction>.error(const AuctionWatchRefused());
    return _auction.watchAuction(id).map((api.AuctionEvent event) {
      _noteClock(event.now, took: Duration.zero);
      return auctionFromEvent(event);
    }).handleError(
      (Object _) => throw const AuctionWatchRefused(),
      test: (Object? error) => error is api.LcmFailure && error.code == api.OutcomeCode.forbidden,
    );
  }
}
