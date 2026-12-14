// Where businesses come from. Its own repository, separate from listings, so the two kinds of data never mix.
//
// A "repository" is the one object that knows where data lives. Today it is the demo list in memory; later an
// AWS version will fetch from the backend without the screens changing, because they only know this interface.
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

/// The server build's stand-in until services have a server half: no services at all, so the demo's made-up ones
/// never reach the live app (the Services tab shows its "Not connected yet" note). businesses_providers.dart picks
/// it through the compile-time usesServer, so the compiler leaves the demo businesses out of that build.
class NotConnectedBusinessesRepository implements BusinessesRepository {
  const NotConnectedBusinessesRepository();

  @override
  List<Business> all() => const <Business>[];

  @override
  Business? byId(String id) => null;
}
