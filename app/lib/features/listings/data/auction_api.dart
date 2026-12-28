// The calls the server build makes about one auction: bid, read it, and follow its live changes. The real ones are in
// serverpod_auction_api.dart; a test hands in a fake.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/api_client.dart';
import '../../../core/demo/outcome.dart';
import 'listing.dart';
import 'server_clock.dart';
import 'serverpod_auction_api.dart';

/// The answer to a bid: the outcome, and the auction as the server sees it now (null when it was not read).
@immutable
class BidAnswer {
  const BidAnswer(this.outcome, {this.auction});

  final Outcome outcome;
  final Auction? auction;

  /// True for "the price changed": the one refusal filed under `amount` (core/backend/server_outcome.dart). A bad
  /// amount is filed under the server's own field name, `amountCents`.
  bool get priceChanged => switch (outcome) {
        Invalid(:final Map<String, String> problems) => problems.containsKey('amount'),
        _ => false,
      };
}

/// What [AuctionApi.watch] ends with when the server REFUSES the student (the listing was taken down, the auction is
/// gone, or the student changed college), so trying again is no use. Any other error is a dropped connection.
class AuctionWatchRefused implements Exception {
  const AuctionWatchRefused();
}

abstract interface class AuctionApi {
  /// placeBid. A retry after a lost answer sends the same [requestId], and LCM answers it with its first decision.
  Future<BidAnswer> placeBid(String auctionId, int dollars, {required String requestId});

  /// The auction now, or null when the request did not get through or was refused.
  Future<Auction?> auction(String auctionId);

  /// The auction's live changes: first the auction as it stands, then one for each change. Each holds the public
  /// numbers only. It ends with an error when the server refuses ([AuctionWatchRefused]) or the connection drops.
  Stream<Auction> watch(String auctionId);
}

/// The app's one [AuctionApi]. Only the server build reads it.
final Provider<AuctionApi> auctionApiProvider = Provider<AuctionApi>(
  (Ref ref) => ServerpodAuctionApi(ref.watch(apiClientProvider).auction, ref.read(serverClockProvider.notifier).note),
);
