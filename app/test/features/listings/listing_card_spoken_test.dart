// What a screen reader says for an auction's card. Before anyone bids the price on the card is the starting bid, so
// the card says "starts at $15" (the ticket's own words, "Starts at $15"), not "top bid $15".
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/category_providers.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/presentation/listing_card.dart';

import '../../support/test_container.dart';

Listing _lot(Auction auction) => Listing(
      id: 'lot',
      title: 'Oak desk',
      price: 15,
      categorySlug: 'other',
      condition: ListingCondition.good,
      description: 'Solid oak.',
      seller: const Seller(id: 'covy', name: 'Covy Stuhl', major: 'Finance', classYear: 2027, verified: true),
      pickupSpot: 'Lander lobby',
      postedAt: testNow.subtract(const Duration(hours: 3)),
      photoCount: 1,
      auction: auction,
    );

void main() {
  test('an auction nobody has bid on is spoken as "starts at"; one with a bid as "top bid"', () async {
    final ProviderContainer c = await makeContainer();
    final CategoryCatalog catalog = c.read(categoryCatalogProvider);
    final DateTime end = testNow.add(const Duration(hours: 2, minutes: 14));

    final String noBids =
        ListingCard.spokenSummary(_lot(Auction(currentBid: 15, bidCount: 0, endsAt: end)), testNow, catalog);
    expect(noBids, contains('Auction, starts at \$15, 2 hours 14 minutes left'));
    expect(noBids, isNot(contains('top bid')));
    expect(noBids, startsWith('Oak desk. '));

    final String oneBid =
        ListingCard.spokenSummary(_lot(Auction(currentBid: 20, bidCount: 1, endsAt: end)), testNow, catalog);
    expect(oneBid, contains('Auction, top bid \$20, 2 hours 14 minutes left'));
    expect(oneBid, isNot(contains('starts at')));
  });
}
