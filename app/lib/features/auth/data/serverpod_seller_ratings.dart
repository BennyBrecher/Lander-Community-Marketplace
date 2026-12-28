// The real [SellerRatingsApi]: the buyer's side of a sale through the generated Serverpod client
// (`client.ratings.getListingSellerRating` and `rateListingSeller`), and the translation between Serverpod's shapes
// and the app's own (seller_ratings.dart). Server build only.
//
// A refusal to rate comes back with the rule that said no (`refusal`); the app says it in its own words for that rule
// ([sellerRateRefusalWords]), so both builds say the same thing. A refusal with no rule named is the server's sentence.
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_outcome.dart';
import '../../../core/demo/outcome.dart';
import 'ratings.dart';
import 'seller_ratings.dart';
import 'serverpod_ratings_about_me.dart';

/// The app's refusal for the server's, or null for one that never concerns a listing's seller.
SellerRateRefusal? sellerRefusalFromApi(api.RatingRefusal? refusal) => switch (refusal) {
      null => null,
      api.RatingRefusal.not_onboarded => SellerRateRefusal.notOnboarded,
      api.RatingRefusal.self => SellerRateRefusal.self,
      api.RatingRefusal.not_found => SellerRateRefusal.notBuyer,
      api.RatingRefusal.not_closed => SellerRateRefusal.notClosed,
      api.RatingRefusal.canceled => SellerRateRefusal.canceled,
      api.RatingRefusal.removed => SellerRateRefusal.removed,
      api.RatingRefusal.chat_first => SellerRateRefusal.chatFirst,
      // A service's rule: a listing's seller is never refused for it.
      api.RatingRefusal.own_service => null,
    };

SellerRatingStatus sellerRatingStatusFromApi(api.SellerRatingStatus s) {
  final api.RatingView? mine = s.mine;
  final SellerRateRefusal? refusal = sellerRefusalFromApi(s.refusal);
  return SellerRatingStatus(
    listingId: '${s.listingId}',
    sellerId: '${s.sellerId}',
    sellerName: s.sellerUsername,
    // A refusal the app does not know is still a refusal.
    mayRate: s.mayRate,
    refusal: s.mayRate ? null : (refusal ?? SellerRateRefusal.notBuyer),
    mine: mine == null ? null : MyRatingOfSeller(stars: mine.stars, body: mine.body),
    removedReason: s.mineRemovedReason,
    // Not sent by a server one release older: then it reads as a sale.
    byAuction: s.byAuction ?? false,
  );
}

/// The app's outcome for the server's answer to "rate this listing's seller". [seller] names them in a refusal.
Outcome rateSellerOutcomeFromApi(api.RateResult result, {String? seller}) {
  final Outcome outcome = outcomeFrom(result.outcome);
  final SellerRateRefusal? refusal = sellerRefusalFromApi(result.refusal);
  if (outcome is NotAllowed && refusal != null) return NotAllowed(sellerRateRefusalWords(refusal, seller: seller));
  return outcome;
}

class ServerpodSellerRatingsApi implements SellerRatingsApi {
  /// [_ratings] is the generated client's Ratings endpoint (`client.ratings`): the only part of the client this
  /// needs, which also lets a test stand in for it.
  ServerpodSellerRatingsApi(this._ratings);

  final api.EndpointRatings _ratings;

  /// The seller's name per listing, from the last status read, so a refusal to rate can name them.
  final Map<String, String> _sellerOf = <String, String>{};

  @override
  Future<SellerRatingAnswer> status(String listingId) async {
    final int? id = int.tryParse(listingId);
    if (id == null) return SellerRatingNotLoaded(RatingsProblem(sellerRateRefusalWords(SellerRateRefusal.notBuyer)));
    final api.SellerRatingStatusResult result;
    try {
      result = await _ratings.getListingSellerRating(id);
    } on Object catch (error) {
      return SellerRatingNotLoaded(ratingsProblemFromError(error));
    }
    final RatingsProblem? problem = ratingsProblemFromOutcome(result.outcome);
    if (problem != null) return SellerRatingNotLoaded(problem);
    final api.SellerRatingStatus? status = result.status;
    if (status == null) return const SellerRatingNotLoaded(ratingsEmptyAnswer);
    _sellerOf[listingId] = status.sellerUsername;
    return SellerRatingLoaded(sellerRatingStatusFromApi(status));
  }

  @override
  Future<Outcome> rate(String listingId, {required int stars, String? body}) async {
    final int? id = int.tryParse(listingId);
    if (id == null) return NotAllowed(sellerRateRefusalWords(SellerRateRefusal.notBuyer));
    try {
      return rateSellerOutcomeFromApi(
        await _ratings.rateListingSeller(id, stars, body: tidyRatingText(body)),
        seller: _sellerOf[listingId],
      );
    } on Object catch (error) {
      return ratingsOutcomeFromError(error);
    }
  }
}
