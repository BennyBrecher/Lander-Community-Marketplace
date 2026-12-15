// Which [ServiceRatingsApi] the running app uses, each service's rating for its card, and the Service Hub's spotlight
// rule.
//
// - The DEMO build answers from the ratings it keeps in memory (demo_service_ratings.dart).
// - The SERVER build asks Serverpod (serverpod_service_ratings.dart), given the app's one Serverpod client.
// A test hands in a fake by overriding the provider, as for every other service.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/api_client.dart';
import '../../../core/backend/backend.dart';
import '../../auth/data/ratings.dart';
import 'demo_service_ratings.dart';
import 'serverpod_service_ratings.dart';
import 'service_ratings.dart';

/// The app's one [ServiceRatingsApi].
final Provider<ServiceRatingsApi> serviceRatingsApiProvider = Provider<ServiceRatingsApi>(
  (Ref ref) =>
      usesServer ? ServerpodServiceRatingsApi(ref.watch(apiClientProvider).ratings) : DemoServiceRatingsApi(ref),
);

/// Changes whenever a service's ratings may have changed on this phone (a rating given, reported, or decided by
/// staff), so a page showing ratings reads them again. In the server build it never changes: a page reads again
/// after its own write.
final Provider<Object?> serviceRatingsChangedProvider =
    Provider<Object?>((Ref ref) => usesServer ? null : ref.watch(demoServiceRatingsProvider));

/// The service [serviceId]'s own rating, for its card and the spotlight, or null while nobody rated it. The server
/// build sends no rating with a service's card yet (services are not connected), so it is null there.
final serviceRatingSummaryProvider = Provider.family<RatingSummary?, String>((Ref ref, String serviceId) {
  if (usesServer) return null;
  return RatingSummary.of(<int>[
    for (final DemoServiceRating r in ref.watch(demoServiceRatingsProvider))
      if (r.serviceId == serviceId && !r.removed) r.stars,
  ]);
});

/// The Rules page's "Ratings for the spotlight" (the server's rule ratings.spotlight_min_ratings): the fewest ratings
/// a service needs before it can be the Service Hub's spotlight. 3 unless changed; 1 to 20.
const int spotlightMinRatingsDefault = 3;
const int spotlightMinRatingsLowest = 1;
const int spotlightMinRatingsHighest = 20;

/// The spotlight's rule as the Service Hub uses it. In the demo build the practice Rules page changes it (the router
/// hands the dashboard the way in); the server applies its own copy of the rule itself.
class SpotlightMinRatings extends Notifier<int> {
  @override
  int build() => spotlightMinRatingsDefault;

  void set(int value) => state = value.clamp(spotlightMinRatingsLowest, spotlightMinRatingsHighest);
}

final NotifierProvider<SpotlightMinRatings, int> spotlightMinRatingsProvider =
    NotifierProvider<SpotlightMinRatings, int>(SpotlightMinRatings.new);
