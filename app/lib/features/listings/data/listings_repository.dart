// Where listings come from. Screens talk to the ListingsRepository interface, never to the demo data directly.
//
// A "repository" is the one object that knows where data lives. Today it is a list in memory; later an AWS version
// will fetch from the backend. Because every screen only knows the interface below, that swap will not touch them.
import 'demo_listings.dart';
import 'listing.dart';

abstract interface class ListingsRepository {
  /// Every listing, in no particular order (sorting is the filters' job).
  List<Listing> all();

  /// The listing with [id], or null if there is none.
  Listing? byId(String id);
}

/// The demo repository: the 45 invented listings, built once with times measured from [launchedAt].
class DemoListingsRepository implements ListingsRepository {
  DemoListingsRepository({required DateTime launchedAt})
      : _listings = List<Listing>.unmodifiable(buildDemoListings(launchedAt));

  final List<Listing> _listings;

  @override
  List<Listing> all() => _listings;

  @override
  Listing? byId(String id) {
    for (final Listing listing in _listings) {
      if (listing.id == id) return listing;
    }
    return null;
  }
}
