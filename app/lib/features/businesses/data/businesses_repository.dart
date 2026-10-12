// Where businesses come from. Its own repository, separate from listings, so the two kinds of data never mix.
//
// A "repository" is the one object that knows where data lives. Today it is the demo list in memory; later an
// AWS version will fetch from the backend without the screens changing, because they only know this interface.
import 'business.dart';
import 'demo_businesses.dart';

abstract interface class BusinessesRepository {
  /// Every business on the corkboard.
  List<Business> all();

  /// The business with [id], or null if there is none.
  Business? byId(String id);
}

/// The demo repository: the 24 invented businesses in demo_businesses.dart.
class DemoBusinessesRepository implements BusinessesRepository {
  const DemoBusinessesRepository();

  @override
  List<Business> all() => demoBusinesses;

  @override
  Business? byId(String id) {
    for (final Business business in demoBusinesses) {
      if (business.id == id) return business;
    }
    return null;
  }
}
