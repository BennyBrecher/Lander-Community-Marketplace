// Which [ServiceRatingsApi] the running app uses, each service's rating for its card, the rule for how many
// ratings are enough to show an average, and how much of a service's rating students see ([ShownServiceRating]).
//
// - The DEMO build answers from the ratings it keeps in memory (demo_service_ratings.dart).
// - The SERVER build asks Serverpod (serverpod_service_ratings.dart), given the app's one Serverpod client.
// A test hands in a fake by overriding the provider, as for every other service.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/api_client.dart';
import '../../../core/backend/backend.dart';
import '../../../core/demo/outcome.dart';
import '../../auth/data/ratings.dart';
import 'business_chat.dart';
import 'demo_service_ratings.dart';
import 'server_services.dart';
import 'serverpod_service_ratings.dart';
import 'service_ratings.dart';

/// The app's one [ServiceRatingsApi]. In the server build every first page of a service's ratings that comes back
/// also updates the rating its card on the Service Hub shows ([HubFollowsRatings]).
final Provider<ServiceRatingsApi> serviceRatingsApiProvider = Provider<ServiceRatingsApi>(
  (Ref ref) => usesServer
      ? HubFollowsRatings(ServerpodServiceRatingsApi(ref.watch(apiClientProvider).ratings), ref)
      : DemoServiceRatingsApi(ref),
);

/// The server build's ratings, passed through, with one thing added: the count and average a first page of a
/// service's ratings carries become that service's rating on its card ([ServerServices.takeRating]). A student's own
/// Save is followed by such a page, so the Service Hub shows "2 ratings" at once instead of the old "1 rating" until
/// the next fetch of the hub (browser runs of 2026-12-17). The practice copy's cards read its store, so they follow
/// by themselves.
class HubFollowsRatings implements ServiceRatingsApi {
  HubFollowsRatings(this._inner, this._ref);

  final ServiceRatingsApi _inner;
  final Ref _ref;

  @override
  Future<ServiceRatingsAnswer> load(String serviceId, {String? cursor}) async {
    final ServiceRatingsAnswer answer = await _inner.load(serviceId, cursor: cursor);
    if (cursor == null && answer is ServiceRatingsLoaded && _ref.mounted) {
      _ref.read(serverServicesProvider.notifier).takeRating(serviceId, answer.page.summary);
    }
    return answer;
  }

  @override
  Future<Outcome> rate(String serviceId, {required int stars, String? body}) async {
    final Outcome outcome = await _inner.rate(serviceId, stars: stars, body: body);
    // Read the first page again, so the card follows even where no page reads it after the sheet closes.
    if (outcome.succeeded) unawaited(load(serviceId));
    return outcome;
  }

  @override
  Future<Outcome> report(String ratingId) => _inner.report(ratingId);
}

/// Changes whenever a service's ratings, or whether the student may rate one, may have changed on this phone, so a
/// page showing ratings reads them again: a rating given, reported, or decided by staff (the practice copy's store;
/// in the server build a page reads again after its own write), and a chat about a service started or answered
/// ([serviceChatProgressProvider], both builds). The last one is what keeps "To rate it, message the owner first"
/// from staying on a service's page after the student messaged the owner from it and got an answer.
final Provider<Object?> serviceRatingsChangedProvider = Provider<Object?>(
  (Ref ref) => (usesServer ? null : ref.watch(demoServiceRatingsProvider), ref.watch(serviceChatProgressProvider)),
);

/// The service [serviceId]'s own rating, for its card, or null while nobody rated it. The server
/// build reads the one the service's card (or its page) came with.
final serviceRatingSummaryProvider = Provider.family<RatingSummary?, String>((Ref ref, String serviceId) {
  if (usesServer) {
    return ref.watch(serverServicesProvider.select((ServerServicesState s) => s.records[serviceId]?.rating));
  }
  return RatingSummary.of(<int>[
    for (final DemoServiceRating r in ref.watch(demoServiceRatingsProvider))
      if (r.serviceId == serviceId && !r.removed) r.stars,
  ]);
});

/// The Rules page's "Ratings before an average shows" (the server's rule ratings.spotlight_min_ratings): the fewest
/// ratings a service needs before students see its average. 3 unless changed; 1 to 20. (The name in the code and in
/// the server's key is from the spotlight card the Service Hub had until 2026-12-23, which asked for the same number.)
const int spotlightMinRatingsDefault = 3;
const int spotlightMinRatingsLowest = 1;
const int spotlightMinRatingsHighest = 20;

/// That rule as the student app uses it. In the demo build the practice Rules page changes it (the router
/// hands the dashboard the way in). In the server build the server's
/// answers about services (the hub, its search, a service's page) say the rule's current value, which
/// [takeSpotlightMinRatings] copies here, so the averages students see follow the same rule.
class SpotlightMinRatings extends Notifier<int> {
  @override
  int build() => spotlightMinRatingsDefault;

  void set(int value) => state = value.clamp(spotlightMinRatingsLowest, spotlightMinRatingsHighest);
}

final NotifierProvider<SpotlightMinRatings, int> spotlightMinRatingsProvider =
    NotifierProvider<SpotlightMinRatings, int>(SpotlightMinRatings.new);

/// Takes the rule's value a server answer carried ([value]), clamped as [SpotlightMinRatings.set] does. Null (an
/// older server, or a refused call) keeps the value the app has.
void takeSpotlightMinRatings(Ref ref, int? value) {
  if (value != null && ref.mounted) ref.read(spotlightMinRatingsProvider.notifier).set(value);
}

/// "1 rating", "2 ratings": how many ratings a service has, with no average.
String serviceRatingCountWords(int count) => '$count ${count == 1 ? 'rating' : 'ratings'}';

/// "An average shows once a service has 3 ratings.": why a service's average is not shown yet, with [least] the rule.
String averageShowsFromWords(int least) => 'An average shows once a service has ${serviceRatingCountWords(least)}.';

/// A service's rating as STUDENTS see it (rule approved by Benny 2026-12-16: "hide average until 3rd"). The average
/// shows only once the service has at least [least] ratings
/// ([spotlightMinRatingsProvider]); below that only how many ("2 ratings"), and each
/// rating can still be read on the service's page. Its owner's own views (the business dashboard, "My services") and
/// the staff and developer dashboards show the true average at any count, so they do not use this.
@immutable
class ShownServiceRating {
  const ShownServiceRating(this.summary, {required this.least});

  /// The service's true rating.
  final RatingSummary summary;

  /// The fewest ratings that show the average.
  final int least;

  /// True when there are enough ratings to show the average.
  bool get showsAverage => summary.count >= least;

  /// What the screen says: "4.6 from 5 students", or "2 ratings" while there are too few.
  String get words => showsAverage ? summary.words : serviceRatingCountWords(summary.count);

  /// The same on a Service Hub card on a phone, where a line is short (about 98 points on the narrowest iPhone):
  /// "4.6 · 5 ratings", or "2 ratings" while there are too few. The count is said the same way at every count, and
  /// the average stands in front of it once it may show. (On a card "4.6 from 5 students" needs about 115 points,
  /// so it ended in "…" on every iPhone narrower than 430: found 2026-12-16.) VoiceOver still hears [spoken].
  String get cardWords => showsAverage
      ? '${summary.averageWords} · ${serviceRatingCountWords(summary.count)}'
      : serviceRatingCountWords(summary.count);

  /// The quiet line inside a service's opened Ratings part while it has some ratings but too few for its average:
  /// "An average shows once a service has 3 ratings.", the number from the rule. Null when it says nothing (the
  /// average shows). Never on a card, the Hub or Bookmarks (Benny, 2026-12-20: "dont make it too in the face").
  String? get whyNoAverage => showsAverage ? null : averageShowsFromWords(least);

  /// What VoiceOver says: "Rated 4.6 out of 5 by 5 students", or "2 ratings, too few for an average yet".
  String get spoken =>
      showsAverage ? summary.spoken : '${serviceRatingCountWords(summary.count)}, too few for an average yet';

  /// [summary] as students see it, with [least] the rule; null while nobody rated the service.
  static ShownServiceRating? of(RatingSummary? summary, {required int least}) =>
      summary == null ? null : ShownServiceRating(summary, least: least);

  @override
  bool operator ==(Object other) => other is ShownServiceRating && other.summary == summary && other.least == least;

  @override
  int get hashCode => Object.hash(summary, least);

  @override
  String toString() => 'ShownServiceRating($words)';
}

/// The service [serviceId]'s rating as students see it on its card ([ShownServiceRating]), or null while nobody rated
/// it.
final shownServiceRatingProvider = Provider.family<ShownServiceRating?, String>(
  (Ref ref, String serviceId) => ShownServiceRating.of(
    ref.watch(serviceRatingSummaryProvider(serviceId)),
    least: ref.watch(spotlightMinRatingsProvider),
  ),
);
