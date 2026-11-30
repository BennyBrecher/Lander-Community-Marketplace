// THE one list of listing categories. The filter chips, the demo data and the tests all read it from here.
//
// PLACEHOLDER SET, not the final taxonomy (taxonomy = the full set of labels a marketplace sorts listings into).
// It is taken from docs/research/whatsapp-chat-signal.md, section 5: the five categories that at least three real
// posts in the "LCM Market" WhatsApp group needed (textbooks 9, housing 6, clothing & shoes 4, appliances 3,
// electronics 3), plus "Other" for everything else. Benny will choose the real categories from
// docs/research/taxonomy-combined.md (Facebook Marketplace + eBay + Craigslist merged); when he does, this is the
// only file whose list changes (the demo listings will need re-filing to match).
//
// Businesses (barbers, tailors, food...) are NOT here on purpose: they live in lib/features/businesses and never mix
// with item listings.

/// One bucket a listing sits in. `label` is what people see; the enum name is what the code uses.
enum ListingCategory {
  textbooks('Textbooks'),
  housing('Housing'),
  clothing('Clothing & shoes'),
  appliances('Appliances'),
  electronics('Electronics'),
  other('Other');

  const ListingCategory(this.label);

  final String label;
}

/// The category of LCM's real taxonomy (the server's `category` table, named by its fixed "slug") that each of the
/// six placeholder buckets above posts into in the server build. The server already holds the full taxonomy of 45
/// item categories; the app still offers these six until its category picker is rebuilt on that list, so this map
/// and [categoryForServerSlug] are the bridge between the two.
const Map<ListingCategory, String> serverSlugForCategory = <ListingCategory, String>{
  ListingCategory.textbooks: 'textbooks',
  ListingCategory.housing: 'housing',
  ListingCategory.clothing: 'clothing-shoes-accessories',
  ListingCategory.appliances: 'appliances',
  ListingCategory.electronics: 'electronics',
  ListingCategory.other: 'other',
};

/// Which server categories show under each bucket: the bucket's own category and the ones filed beneath it.
const Map<ListingCategory, Set<String>> _serverSlugsOfCategory = <ListingCategory, Set<String>>{
  ListingCategory.textbooks: <String>{
    'textbooks-course-materials', 'textbooks', 'calculators-study-supplies', 'other-books', //
  },
  ListingCategory.housing: <String>{'housing', 'apartments-rooms', 'roommates'},
  ListingCategory.clothing: <String>{
    'clothing-shoes-accessories', 'shirts-sweaters-pants', 'suits-shabbos-wear', //
    'hats-bags-watches-accessories', 'shoes-sneakers', 'coats-jackets',
  },
  ListingCategory.appliances: <String>{'appliances'},
  ListingCategory.electronics: <String>{
    'electronics', 'phones', 'laptops-desktops', 'chargers-cables-accessories', 'headphones-speakers', //
    'monitors-tvs', 'computer-parts-keyboards-mice', 'smartwatches-wearables', //
    'gaming-cameras-other-electronics', 'tablets',
  },
};

/// The bucket a listing filed under the server category [slug] shows in. Anything the six buckets do not cover
/// (seforim, furniture, food, tickets, ...) shows under Other.
ListingCategory categoryForServerSlug(String slug) {
  for (final MapEntry<ListingCategory, Set<String>> bucket in _serverSlugsOfCategory.entries) {
    if (bucket.value.contains(slug)) return bucket.key;
  }
  return ListingCategory.other;
}
