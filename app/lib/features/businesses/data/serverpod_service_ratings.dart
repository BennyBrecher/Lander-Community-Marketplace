// The real [ServiceRatingsApi]: a service's ratings through the generated Serverpod client (`client.ratings.
// getServiceRatings`, `rateService` and `reportRating`), and the translation between Serverpod's shapes and the app's
// own (service_ratings.dart). Server build only.
//
// SERVICES ARE NOT CONNECTED TO THE LIVE SITE YET (core/router/server_gate.dart sends /service/ Home), so nothing
// calls this today. It is written and tested now (test_server/service_ratings_test.dart, with a fake endpoint) so it
// is ready the day services connect, like serverpod_my_business.dart.
//
// A refusal to rate comes back with the rule that said no (`refusal`); the app says it in its own words for that rule
// ([rateRefusalWords]), so both builds say the same thing. A refusal with no rule named is the server's sentence.
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_outcome.dart';
import '../../../core/demo/outcome.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/serverpod_ratings_about_me.dart';
import 'service_ratings.dart';

/// The app's refusal for the server's, or null for one that never concerns a service.
RateRefusal? refusalFromApi(api.RatingRefusal? refusal) => switch (refusal) {
      null => null,
      api.RatingRefusal.not_onboarded => RateRefusal.notOnboarded,
      api.RatingRefusal.not_found => RateRefusal.notFound,
      api.RatingRefusal.own_service => RateRefusal.ownService,
      api.RatingRefusal.removed => RateRefusal.removed,
      api.RatingRefusal.chat_first => RateRefusal.chatFirst,
      // An auction's rules: a service is never refused for these.
      api.RatingRefusal.not_closed || api.RatingRefusal.self || api.RatingRefusal.canceled => null,
    };

ServiceRating serviceRatingFromApi(api.RatingView r) => ServiceRating(
      id: '${r.id}',
      stars: r.stars,
      body: r.body,
      createdAt: r.createdAt.toLocal(),
      updatedAt: r.updatedAt.toLocal(),
      reported: r.reported,
    );

ServiceRatingsPage serviceRatingsFromApi(api.ServiceRatings r) {
  final api.RatingView? mine = r.mine;
  return ServiceRatingsPage(
    serviceId: '${r.serviceId}',
    summary: RatingSummary.fromAverage(r.average, r.count),
    ratings: <ServiceRating>[for (final api.RatingView v in r.ratings) serviceRatingFromApi(v)],
    nextCursor: r.nextCursor,
    mine: mine == null ? null : serviceRatingFromApi(mine),
    mayRate: r.mayRate,
    refusal: refusalFromApi(r.refusal),
    mayReport: r.mayReport,
    removedReason: r.mineRemovedReason,
  );
}

/// The app's outcome for the server's answer to "rate this service".
Outcome rateOutcomeFromApi(api.RateResult result) {
  final Outcome outcome = outcomeFrom(result.outcome);
  final RateRefusal? refusal = refusalFromApi(result.refusal);
  if (outcome is NotAllowed && refusal != null) return NotAllowed(rateRefusalWords(refusal));
  return outcome;
}

class ServerpodServiceRatingsApi implements ServiceRatingsApi {
  /// [_ratings] is the generated client's Ratings endpoint (`client.ratings`): the only part of the client this
  /// needs, which also lets a test stand in for it.
  const ServerpodServiceRatingsApi(this._ratings);

  final api.EndpointRatings _ratings;

  @override
  Future<ServiceRatingsAnswer> load(String serviceId, {String? cursor}) async {
    final int? id = int.tryParse(serviceId);
    if (id == null) return ServiceRatingsNotLoaded(RatingsProblem(rateRefusalWords(RateRefusal.notFound)));
    final api.ServiceRatingsResult result;
    try {
      result = await _ratings.getServiceRatings(id, cursor: cursor, pageSize: serviceRatingsPageSize);
    } on Object catch (error) {
      return ServiceRatingsNotLoaded(ratingsProblemFromError(error));
    }
    final RatingsProblem? problem = ratingsProblemFromOutcome(result.outcome);
    if (problem != null) return ServiceRatingsNotLoaded(problem);
    final api.ServiceRatings? ratings = result.ratings;
    return ratings == null
        ? const ServiceRatingsNotLoaded(ratingsEmptyAnswer)
        : ServiceRatingsLoaded(serviceRatingsFromApi(ratings));
  }

  @override
  Future<Outcome> rate(String serviceId, {required int stars, String? body}) async {
    final int? id = int.tryParse(serviceId);
    if (id == null) return NotAllowed(rateRefusalWords(RateRefusal.notFound));
    try {
      return rateOutcomeFromApi(await _ratings.rateService(id, stars, body: tidyRatingText(body)));
    } on Object catch (error) {
      return ratingsOutcomeFromError(error);
    }
  }

  @override
  Future<Outcome> report(String ratingId) async {
    final int? id = int.tryParse(ratingId);
    if (id == null) return const NotAllowed(noSuchServiceRatingWords);
    try {
      return outcomeFrom((await _ratings.reportRating(id)).outcome);
    } on Object catch (error) {
      return ratingsOutcomeFromError(error);
    }
  }
}
