// The real [RatingsAboutMeApi]: the list of the ratings about the signed-in student through the generated Serverpod
// client (`client.ratings.getRatingsAboutMe` and `reportRating`), and the translation between Serverpod's shapes and
// the app's own (ratings_about_me.dart). Server build only.
//
// The answer translation here is shared with the services' ratings (features/businesses/data/
// serverpod_service_ratings.dart), so a page of ratings says the same thing for the same trouble wherever it is.
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_outcome.dart';
import '../../../core/demo/outcome.dart';
import 'ratings.dart';
import 'ratings_about_me.dart';

/// What the app says when the server no longer accepts the sign-in.
const RatingsProblem ratingsServerSignedOut = RatingsProblem('You are signed out. Sign in again to see ratings.');

/// What the app says when the server answered "success" with nothing in it.
const RatingsProblem ratingsEmptyAnswer = RatingsProblem('LCM answered with nothing. Try again.', canRetry: true);

/// The problem for Serverpod's [answer] to a read, or null when it says success. A refusal's sentence is the
/// server's own, shown as it is.
RatingsProblem? ratingsProblemFromOutcome(api.Outcome answer) {
  final String said = (answer.reason ?? '').trim();
  return switch (outcomeFrom(answer)) {
    Succeeded() => null,
    Invalid(:final Map<String, String> problems) => RatingsProblem(problems.values.first),
    NotAllowed(:final String reason) => RatingsProblem(reason),
    final Failed failed => RatingsProblem(said.isEmpty ? failed.plainSentence : said, canRetry: true),
  };
}

/// The problem for a read that threw instead of answering.
RatingsProblem ratingsProblemFromError(Object error) => error is api.ServerpodClientUnauthorized
    ? ratingsServerSignedOut
    : RatingsProblem(failureFromError(error).plainSentence, canRetry: true);

/// The app's outcome for a write that threw instead of answering.
Outcome ratingsOutcomeFromError(Object error) =>
    error is api.ServerpodClientUnauthorized ? NotAllowed(ratingsServerSignedOut.sentence) : outcomeFromError(error);

RatingBasis basisFromApi(api.RatingBasisKind kind) => switch (kind) {
      api.RatingBasisKind.looking_for => RatingBasis.lookingFor,
      api.RatingBasisKind.auction => RatingBasis.auction,
      api.RatingBasisKind.service_chat => RatingBasis.serviceChat,
      api.RatingBasisKind.sale => RatingBasis.sale,
    };

RatingAboutMe ratingAboutMeFromApi(api.RatingAboutMe r) => RatingAboutMe(
      id: '${r.id}',
      stars: r.stars,
      body: r.body,
      createdAt: r.createdAt.toLocal(),
      updatedAt: r.updatedAt.toLocal(),
      basis: basisFromApi(r.basedOnKind),
      basisTitle: r.basedOnTitle,
      reported: r.reported,
    );

RatingsAboutMePage ratingsAboutMeFromApi(api.RatingsAboutMeResult r) => RatingsAboutMePage(
      summary: RatingSummary.fromAverage(r.average, r.count),
      items: <RatingAboutMe>[for (final api.RatingAboutMe item in r.items) ratingAboutMeFromApi(item)],
      nextCursor: r.nextCursor,
    );

class ServerpodRatingsAboutMeApi implements RatingsAboutMeApi {
  /// [_ratings] is the generated client's Ratings endpoint (`client.ratings`): the only part of the client this
  /// needs, which also lets a test stand in for it.
  const ServerpodRatingsAboutMeApi(this._ratings);

  final api.EndpointRatings _ratings;

  @override
  Future<RatingsAboutMeAnswer> load({String? cursor}) async {
    final api.RatingsAboutMeResult result;
    try {
      result = await _ratings.getRatingsAboutMe(cursor: cursor, pageSize: ratingsPageSize);
    } on Object catch (error) {
      return RatingsAboutMeNotLoaded(ratingsProblemFromError(error));
    }
    final RatingsProblem? problem = ratingsProblemFromOutcome(result.outcome);
    if (problem != null) return RatingsAboutMeNotLoaded(problem);
    return RatingsAboutMeLoaded(ratingsAboutMeFromApi(result));
  }

  @override
  Future<Outcome> report(String ratingId) async {
    final int? id = int.tryParse(ratingId);
    if (id == null) return const NotAllowed(noSuchRatingAboutYouWords);
    try {
      return outcomeFrom((await _ratings.reportRating(id)).outcome);
    } on Object catch (error) {
      return ratingsOutcomeFromError(error);
    }
  }
}
