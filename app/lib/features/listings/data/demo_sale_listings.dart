// The two practice listings of the practice sales (features/auth/data/demo_sales.dart), both already taken down: Chaim
// Weinberg's mini fridge, which he said he sold to the demo student, and the demo student's own rain jacket, which he
// said he sold to Shmuel Tessler, who rated him for it. Taken down, they are on no board and in no search; they open
// from their chats for 30 days, and the jacket shows under the demo student's My listings with its sale. Every word
// is invented. The server build never reads this file.
import '../../auth/data/demo_sales.dart';
import '../../auth/data/people.dart';
import 'demo_listings.dart';
import 'listing.dart';

/// The two practice listings, with times measured from [launchedAt] (the moment the app started).
List<Listing> buildDemoSaleListings(DateTime launchedAt) {
  final Seller chaim = Seller(
    id: demoBoughtSellerId,
    name: demoPersonById(demoBoughtSellerId)!.displayName,
    major: demoPersonById(demoBoughtSellerId)!.major,
    classYear: demoPersonById(demoBoughtSellerId)!.classYear,
    verified: true,
  );
  return <Listing>[
    Listing(
      id: demoBoughtListingId,
      title: demoBoughtListingTitle,
      price: 40,
      categorySlug: 'appliances',
      condition: ListingCondition.good,
      description: 'Fits under a dorm desk. Freezer box keeps ice cube trays. Moving out, so it has to go.',
      seller: chaim,
      pickupSpot: 'Dorm lobby, 150th St',
      postedAt: launchedAt.subtract(const Duration(days: 6)),
      photoCount: 1,
      status: ListingStatus.unbrowsable,
      removedAt: launchedAt.subtract(demoBoughtTakenDownAgo),
    ),
    Listing(
      id: demoRatedSaleListingId,
      title: demoRatedSaleListingTitle,
      price: 15,
      categorySlug: 'clothing-shoes-accessories',
      condition: ListingCondition.likeNew,
      description: 'Light, packs into its own pocket. Worn twice.',
      seller: currentStudent,
      pickupSpot: 'Lander lobby',
      postedAt: launchedAt.subtract(const Duration(days: 24)),
      photoCount: 1,
      status: ListingStatus.unbrowsable,
      removedAt: launchedAt.subtract(demoRatedSaleTakenDownAgo),
    ),
  ];
}
