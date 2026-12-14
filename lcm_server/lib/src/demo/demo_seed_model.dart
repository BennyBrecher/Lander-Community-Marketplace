// The shape of one made-up listing of the demo college. The rows themselves are in demo_seed.dart, which a
// tool writes (tools/demo-seed/build_seed.py); this file is written by hand.

/// One listing of the demo college.
///
/// Every row is a cleaned record of a real post in a three-year student marketplace chat: what was offered, in
/// which category, for how much, and how long ago. Nothing that could name a person is kept. The seller is a
/// number that points into [demoSeedSellers], a list of invented usernames; the description is a sentence built
/// from the post's coded attributes, never the post's own words.
class DemoSeedListing {
  const DemoSeedListing({
    required this.title,
    required this.description,
    required this.categorySlug,
    required this.condition,
    required this.priceCents,
    required this.daysAgo,
    required this.seller,
  });

  /// At most 80 characters (the listing table's own limit).
  final String title;

  /// At most 2,000 characters; never empty.
  final String description;

  /// A slug from the shared taxonomy (listings/category_seed.dart), kind item.
  final String categorySlug;

  /// One of ListingCondition's names: brand_new, like_new, good, fair, worn.
  final String condition;

  /// Null means the listing is free; otherwise a fixed price in cents, above zero.
  final int? priceCents;

  /// How many days before the moment of loading the listing was posted. The newest is 0.
  final int daysAgo;

  /// An index into demoSeedSellers.
  final int seller;
}
