// The student-facing Ratings endpoints: reading a service's ratings, rating a service, rating a listing's seller
// (a plain sale or an auction win) and reading whether one may, reading the ratings about oneself, and reporting a
// rating to staff. The staff decisions on ratings are in admin_endpoint.dart with the other staff calls.
// Authority: rules in ratings_service.dart; who wrote a rating is never in any answer here.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../listings/auction_service.dart';
import '../shared/guard.dart';
import '../shared/rule_failure.dart';
import 'ratings_service.dart';

class RatingsEndpoint extends Endpoint {
  static const _accounts = AccountsService();
  static const _ratings = RatingsService();
  static const _auctions = AuctionService();

  /// Every method needs a valid Keycloak token; Serverpod refuses the call before it starts otherwise.
  @override
  bool get requireLogin => true;

  /// A service's average, count and one page of its shown ratings (newest first; [cursor] is the nextCursor of
  /// the page before), the caller's own rating, and whether the caller may rate it and why not. Any student of
  /// the service's college may read an available or unlisted service; its owner may read it in any state, and
  /// may report a rating. A service that does not exist and one the caller may not read are refused alike.
  Future<ServiceRatingsResult> getServiceRatings(
    Session session,
    int serviceId, {
    String? cursor,
    int pageSize = 20,
  }) => guard(
    session,
    'getServiceRatings',
    onFailure: (outcome) => ServiceRatingsResult(outcome: outcome),
    body: () async {
      final viewer = await _accounts.currentStudent(session);
      return ServiceRatingsResult(
        outcome: successOutcome(),
        ratings: await _ratings.serviceRatings(
          session,
          viewer: viewer,
          serviceId: serviceId,
          cursor: cursor,
          pageSize: pageSize,
        ),
      );
    },
  );

  /// Rates a service with [stars] (1 to 5) and an optional [body] of up to 300 characters. Rating it again
  /// replaces the earlier stars and text. Refused, with the rule in refusal: not_onboarded, not_found,
  /// own_service, removed (staff removed the caller's rating of it), chat_first.
  Future<RateResult> rateService(
    Session session,
    int serviceId,
    int stars, {
    String? body,
  }) => _rate(
    session,
    'rateService',
    (rater) => _ratings.rateService(
      session,
      rater: rater,
      serviceId: serviceId,
      stars: stars,
      body: body,
    ),
  );

  /// The buyer of a listing rates its seller, as [rateService] does: the student the seller named as its buyer,
  /// or the winner of its closed auction, once the two have both written in a chat about the listing. Rating the
  /// seller again replaces the earlier rating, whatever it was based on. Refused, with the rule in refusal:
  /// not_onboarded, not_found (no such listing, or the caller is not its named buyer or its auction's winner;
  /// the two read the same), self (the caller's own listing), canceled (its auction was canceled), not_closed
  /// (its auction is still open), removed (staff removed the caller's rating of this seller), chat_first.
  Future<RateResult> rateListingSeller(
    Session session,
    int listingId,
    int stars, {
    String? body,
  }) => _rate(session, 'rateListingSeller', (rater) async {
    // An auction whose deadline has come is settled first, so its winner is not refused as not_closed.
    await _auctions.settledAuctionOf(session, listingId);
    return _ratings.rateListingSeller(
      session,
      rater: rater,
      listingId: listingId,
      stars: stars,
      body: body,
    );
  });

  /// Whether the caller may rate the seller of [listingId] now and why not, with their own rating of that
  /// seller: the chat page's read, which works for an unlisted listing too. A listing that does not exist and
  /// one of another college are refused alike.
  Future<SellerRatingStatusResult> getListingSellerRating(
    Session session,
    int listingId,
  ) => guard(
    session,
    'getListingSellerRating',
    onFailure: (outcome) => SellerRatingStatusResult(outcome: outcome),
    body: () async {
      final viewer = await _accounts.currentStudent(session);
      // Settled first, as rateListingSeller.
      await _auctions.settledAuctionOf(session, listingId);
      return SellerRatingStatusResult(
        outcome: successOutcome(),
        status: await _ratings.sellerRatingOfListing(
          session,
          viewer: viewer,
          listingId: listingId,
        ),
      );
    },
  );

  /// The caller's own average and count, and one page of the shown ratings about them, newest first, with what
  /// each was based on.
  Future<RatingsAboutMeResult> getRatingsAboutMe(
    Session session, {
    String? cursor,
    int pageSize = 20,
  }) => guard(
    session,
    'getRatingsAboutMe',
    onFailure: (outcome) =>
        RatingsAboutMeResult(outcome: outcome, count: 0, items: []),
    body: () async {
      final me = await _accounts.currentStudent(session);
      return _ratings.aboutMe(
        session,
        me: me,
        cursor: cursor,
        pageSize: pageSize,
      );
    },
  );

  /// Reports a rating of the caller's own service, or about the caller, to staff. Reporting it again changes
  /// nothing. Any other rating is refused in the same words as one that does not exist.
  Future<ActionResult> reportRating(Session session, int ratingId) => guard(
    session,
    'reportRating',
    onFailure: (outcome) => ActionResult(outcome: outcome),
    body: () async {
      final reporter = await _accounts.onboardedStudent(session);
      await _ratings.report(session, reporter: reporter, ratingId: ratingId);
      return ActionResult(outcome: successOutcome());
    },
  );

  /// Runs one rate call: a refusal by a rating rule answers with that rule as well as its outcome.
  Future<RateResult> _rate(
    Session session,
    String operation,
    Future<RatingWrite> Function(Student rater) rate,
  ) => guard(
    session,
    operation,
    onFailure: (outcome) => RateResult(outcome: outcome),
    body: () async {
      try {
        final rater = await _accounts.currentStudent(session);
        // Checked here first so it answers with its own rule; onboardedStudent then refuses a developer who is
        // browsing another college, where nothing may be written.
        if (rater.onboardingCompletedAt == null) {
          throw RatingRefused(
            RatingRefusal.not_onboarded,
            Reasons.onboardingNeeded,
          );
        }
        await _accounts.onboardedStudent(session);
        final written = await rate(rater);
        final r = written.rating;
        return RateResult(
          outcome: successOutcome(),
          rating: RatingView(
            id: r.id!,
            stars: r.stars,
            body: r.body,
            createdAt: r.createdAt,
            updatedAt: r.updatedAt,
            reported: false,
          ),
        );
      } on RatingRefused catch (refused) {
        return RateResult(outcome: refused.outcome, refusal: refused.refusal);
      }
    },
  );
}
