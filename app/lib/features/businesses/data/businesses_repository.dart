// Where businesses come from. Its own repository, separate from listings, so the two kinds of data never mix.
//
// A "repository" is the one object that knows where data lives: the practice copy's made-up list in memory (here), or
// in the server build the services fetched from Serverpod (FetchedBusinessesRepository in server_services.dart). The
// screens only know this interface, so they are the same in both builds.
import 'business.dart';
import 'demo_businesses.dart';
import 'demo_owner_businesses.dart';

abstract interface class BusinessesRepository {
  /// Every business on the corkboard.
  List<Business> all();

  /// The business with [id], or null if there is none.
  Business? byId(String id);
}

/// The demo repository: the 28 invented businesses in demo_businesses.dart, and the demo business owner's four
/// (demo_owner_businesses.dart), whose dates are measured back from [launchedAt], when the app was opened.
class DemoBusinessesRepository implements BusinessesRepository {
  DemoBusinessesRepository({required this.launchedAt});

  final DateTime launchedAt;

  late final List<Business> _all = List<Business>.unmodifiable(<Business>[
    ...demoBusinesses,
    ...demoOwnerBusinesses(launchedAt),
  ]);

  @override
  List<Business> all() => _all;

  @override
  Business? byId(String id) {
    for (final Business business in _all) {
      if (business.id == id) return business;
    }
    return null;
  }
}
