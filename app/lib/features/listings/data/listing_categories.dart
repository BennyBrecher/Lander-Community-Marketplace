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
