// Unit tests for the post form's rules: what is still missing, how a price is read, and the listing it makes.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/listings/data/demo_listings.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_draft.dart';
import 'package:lcm/features/listings/data/listing_photo.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/pickup_spots.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../support/test_container.dart';

void main() {
  test('a chosen photo goes onto the listing, is kept by an edit, and Remove takes it off', () {
    final ListingPhoto photo = ListingPhoto(Uint8List.fromList(<int>[1, 2, 3]), name: 'a.jpg');
    final ListingDraft draft =
        const ListingDraft(title: 'Guitar', categorySlug: 'other', priceText: '240').copyWith(photo: photo);
    final Listing listing = draft.toListing(
      id: 'new-1',
      seller: currentStudent,
      now: DateTime(2026, 9, 30),
      pickupFallback: pickupSpots.first,
      tenantId: landerCollegeId,
    );
    expect(listing.photo, photo);
    expect(listing.photoCount, 1);
    // Editing starts from the listing, photo and all; changing the title does not drop it.
    expect(ListingDraft.fromListing(listing).copyWith(title: 'Archtop guitar').photo, photo);
    expect(draft.copyWith(removePhoto: true).photo, isNull);
    // The same bytes are the same photo; a fresh copy of them is a different pick.
    expect(ListingPhoto(photo.bytes, name: 'a.jpg'), photo);
    expect(ListingPhoto(Uint8List.fromList(<int>[1, 2, 3]), name: 'a.jpg') == photo, isFalse);
  });

  test('an empty form needs a title, a category and a price, and says so in one sentence', () {
    const ListingDraft draft = ListingDraft();
    expect(draft.problems(now: testNow), isNotEmpty);
    expect(draft.missingAt(testNow), <String>['a title', 'a category', 'a price, or Free']);
    expect(draft.missingSentenceAt(testNow), 'Still needed: a title, a category and a price, or Free.');
  });

  test('each thing filled in leaves the sentence shorter, until nothing is missing', () {
    ListingDraft draft = const ListingDraft(title: 'Desk lamp');
    expect(draft.missingSentenceAt(testNow), 'Still needed: a category and a price, or Free.');
    draft = draft.copyWith(categorySlug: 'appliances');
    expect(draft.missingSentenceAt(testNow), 'Still needed: a price, or Free.');
    draft = draft.copyWith(priceText: '12');
    expect(draft.problems(now: testNow), isEmpty);
    expect(draft.missingSentenceAt(testNow), isEmpty);
  });

  test('a title of spaces is not a title', () {
    expect(const ListingDraft(title: '   ').missingAt(testNow), contains('a title'));
  });

  test('Free stands in for a price, but an auction cannot be free', () {
    const ListingDraft free = ListingDraft(title: 'Chairs', categorySlug: 'other', format: SaleFormat.free);
    expect(free.problems(now: testNow), isEmpty);
    final ListingDraft auction = free.copyWith(format: SaleFormat.auction);
    expect(auction.isFree, isFalse);
    expect(auction.missingAt(testNow), <String>['a starting bid']);
  });

  test('a price is read as whole dollars; zero, words and huge numbers are refused', () {
    int? priceOf(String text) => ListingDraft(priceText: text).price;
    expect(priceOf('12'), 12);
    expect(priceOf(' \$1200 '), 1200);
    // A comma stands between thousands, and is read past as it always was.
    expect(priceOf(' \$1,200 '), 1200);
    // A dot is not read past (decided 2026-12-27): "12.60" was read as $13, and the form's box dropped the dot as it
    // was typed, so "5.50" was posted as $550. Now it is no price.
    expect(priceOf('12.60'), isNull);
    expect(priceOf('5.50'), isNull);
    expect(priceOf('12.'), isNull);
    expect(priceOf('0'), isNull);
    expect(priceOf(''), isNull);
    expect(priceOf('twelve'), isNull);
    expect(priceOf('-5'), isNull);
    expect(priceOf('99999999'), isNull);
  });

  test('a dot in a box for dollars gets its own sentence, and the draft is not ready', () {
    const String sentence = 'Whole dollars only, no cents.';
    const ListingDraft priced = ListingDraft(title: 'Lamp', categorySlug: 'other', priceText: '5.50');
    expect(priced.problems(now: testNow), <DraftField, String>{DraftField.price: sentence});
    expect(priced.copyWith(priceText: '1,200.50').problems(now: testNow)[DraftField.price], sentence);
    // Digits alone, or with a comma between thousands: ready. An empty box keeps the sentence it always had.
    expect(priced.copyWith(priceText: '1,200').problems(now: testNow), isEmpty);
    expect(priced.copyWith(priceText: '550').problems(now: testNow), isEmpty);
    expect(
      priced.copyWith(priceText: '').problems(now: testNow)[DraftField.price],
      'Type a price in whole dollars, or choose Free.',
    );
    // Free asks for no price, so what the price box still holds is not judged.
    expect(priced.copyWith(format: SaleFormat.free).problems(now: testNow), isEmpty);

    // An auction: the starting bid and the minimum increase, each on its own.
    final ListingDraft auction = priced.copyWith(format: SaleFormat.auction, increaseText: '2.5');
    expect(auction.price, isNull);
    expect(auction.increase, isNull);
    expect(auction.problems(now: testNow), <DraftField, String>{
      DraftField.price: sentence,
      DraftField.increase: sentence,
    });
    expect(
      auction.copyWith(priceText: '5').problems(now: testNow),
      <DraftField, String>{DraftField.increase: sentence},
    );
    expect(auction.copyWith(priceText: '5', increaseText: '2').problems(now: testNow), isEmpty);
    expect(
      auction.copyWith(priceText: '', increaseText: '').problems(now: testNow),
      <DraftField, String>{
        DraftField.price: 'Type a starting bid in whole dollars.',
        DraftField.increase: 'Type a minimum bid increase between \$1 and \$1000.',
      },
    );
  });

  test('a finished draft becomes a listing by the signed-in student, posted now', () {
    const ListingDraft draft = ListingDraft(
      title: '  Organic Chemistry, 3rd ed  ',
      categorySlug: 'textbooks',
      condition: ListingCondition.likeNew,
      priceText: '40',
      course: 'chm 201',
      majors: <String>{'Biology'},
      description: ' Clean copy. ',
    );
    final Listing listing = draft.toListing(
      id: 'new-1',
      seller: currentStudent,
      now: testNow,
      pickupFallback: pickupSpots.first,
      tenantId: landerCollegeId,
    );
    expect(listing.title, 'Organic Chemistry, 3rd ed');
    expect(listing.price, 40);
    expect(listing.course, 'CHM 201');
    expect(listing.majors, <String>['Biology']);
    expect(listing.description, 'Clean copy.');
    expect(listing.seller, currentStudent);
    expect(listing.postedAt, testNow);
    expect(listing.pickupSpot, pickupSpots.first);
    expect(listing.auction, isNull);
    expect(listing.isFree, isFalse);
  });

  test('an auction draft opens at its starting bid with no bids, and closes when its length runs out', () {
    const ListingDraft draft = ListingDraft(
      title: 'Mini fridge',
      categorySlug: 'appliances',
      format: SaleFormat.auction,
      priceText: '30',
      auctionLength: AuctionLength.threeDays,
      pickupSpot: 'Lander lobby',
    );
    final Listing listing = draft.toListing(
      id: 'new-1',
      seller: currentStudent,
      now: testNow,
      pickupFallback: 'x',
      tenantId: landerCollegeId,
    );
    expect(listing.auction, isNotNull);
    expect(listing.auction!.currentBid, 30);
    expect(listing.auction!.bidCount, 0);
    expect(listing.auction!.endsAt, testNow.add(const Duration(days: 3)));
    expect(listing.currentPrice, 30);
    expect(listing.pickupSpot, 'Lander lobby');
  });

  group('posted listings (kept in memory)', () {
    test('a posted listing joins the list at the front and can be found by its id', () async {
      final ProviderContainer c = await makeContainer();
      final int before = c.read(allListingsProvider).length;
      final PostedListings posted = c.read(postedListingsProvider.notifier);
      expect(posted.nextId(), 'new-1');
      final Listing listing = const ListingDraft(
        title: 'Desk lamp',
        categorySlug: 'appliances',
        priceText: '12',
      ).toListing(
        id: posted.nextId(),
        seller: currentStudent,
        now: testNow,
        pickupFallback: 'Lander lobby',
        tenantId: landerCollegeId,
      );
      posted.add(listing);

      expect(c.read(allListingsProvider).length, before + 1);
      expect(c.read(allListingsProvider).first, listing);
      expect(c.read(listingByIdProvider('new-1')), listing);
      expect(posted.nextId(), 'new-2');
      // It shows up in search like any other listing.
      c.read(listingSearchQueryProvider.notifier).set('desk lamp');
      expect(c.read(visibleListingsProvider).map((Listing l) => l.id), contains('new-1'));
    });

    test('it is the student\'s own, so the recommendation rows leave it out', () async {
      final ProviderContainer c = await makeContainer();
      c.read(postedListingsProvider.notifier).add(
            const ListingDraft(
              title: 'Java notes',
              categorySlug: 'textbooks',
              priceText: '5',
              majors: <String>{'Computer Science'},
            ).toListing(
              id: 'new-1',
              seller: currentStudent,
              now: testNow,
              pickupFallback: 'Lander lobby',
              tenantId: landerCollegeId,
            ),
          );
      final rows = c.read(homeRowsProvider);
      expect(rows[0].listings.any((Listing l) => l.id == 'new-1'), isFalse);
      expect(rows[1].listings.any((Listing l) => l.id == 'new-1'), isFalse);
      // But it is in its category's row, where every textbook is.
      expect(rows[3].listings.first.id, 'new-1');
      expect(rows[3].kickerWords, '13 books');
    });
  });

  test('recent searches: the last five, newest first, a repeat moves to the front', () async {
    final ProviderContainer c = await makeContainer(signedIn: true);
    final RecentSearches recent = c.read(recentSearchesProvider.notifier);
    for (final String q in <String>['desk', 'lamp', '  ', 'suit', 'fridge', 'bike', 'DESK']) {
      recent.record(q);
    }
    expect(c.read(recentSearchesProvider), <String>['DESK', 'bike', 'fridge', 'suit', 'lamp']);
    recent.clear();
    expect(c.read(recentSearchesProvider), isEmpty);
  });
}
