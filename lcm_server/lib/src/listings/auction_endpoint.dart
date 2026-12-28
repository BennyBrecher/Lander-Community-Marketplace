// The bidding endpoints: placing a bid (placeBid), reading one auction (getAuction) and following its price live
// (watchAuction). Authority: a signed-in student, within their own college. College staff may not bid.
// Every answer carries the server's clock ("now"), so the app counts down from it and not from the phone's.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../shared/guard.dart';
import '../shared/rate_limiter.dart';
import 'auction_rules.dart';
import 'auction_service.dart';

class AuctionEndpoint extends Endpoint {
  static const _accounts = AccountsService();
  static const _auctions = AuctionService();

  /// Every method needs a valid Keycloak token; Serverpod refuses the call before it starts otherwise.
  @override
  bool get requireLogin => true;

  /// Places the caller's bid of [amountCents] on an auction. A retry with the same request ID returns the first
  /// decision and saves nothing twice.
  Future<BidOutcome> placeBid(
    Session session,
    int auctionId,
    int amountCents,
    String requestId,
  ) => guard(
    session,
    'placeBid',
    requestId: requestId,
    onFailure: (outcome) =>
        BidOutcome(outcome: outcome, now: AuctionClock.now()),
    body: () async {
      final bidder = await _accounts.onboardedStudent(session);
      // A retry counts as an attempt.
      RateLimiter.instance.check(bidder.id!, RateLimitKind.bid);
      return _auctions.placeBid(
        session,
        bidder,
        auctionId: auctionId,
        amountCents: amountCents,
        requestId: requestId,
      );
    },
  );

  /// One auction as the caller may see it now.
  Future<AuctionResult> getAuction(Session session, int auctionId) => guard(
    session,
    'getAuction',
    onFailure: (outcome) =>
        AuctionResult(outcome: outcome, now: AuctionClock.now()),
    body: () async {
      // Reading needs no finished wizard, as getListing needs none.
      final viewer = await _accounts.currentStudent(session);
      return _auctions.get(session, viewer, auctionId);
    },
  );

  /// The live stream of one auction: first the auction as it stands, then one event for each saved change.
  Stream<AuctionEvent> watchAuction(Session session, int auctionId) async* {
    // Listen first, so a change saved while the first read runs is not lost.
    final events = session.messages.createStream<AuctionEvent>(
      AuctionService.channel(auctionId),
    );
    // The checks are getAuction's. They run once, before the first event; a refusal ends the stream.
    final first = await orFail(session, 'watchAuction', () async {
      final viewer = await _accounts.currentStudent(session);
      final result = await _auctions.get(session, viewer, auctionId);
      return _auctions.eventOfView(result.auction!, result.now);
    });
    // The auction as it stands. The app reads it as "the stream is up".
    yield first;
    yield* events;
  }
}
