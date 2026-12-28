// Unit tests for SRS slice 2's listing rules, with no screen: the three price modes and a sentence per wrong field
// (SRS 3.2, 4.1.1); the filters (SRS 3.3: price range, categories, format, sort) and the best-match ranking; and the
// pretend server's writes (post, edit, delete, bid), each answering with an Outcome (SRS 4.4), checking the owner
// (SRS 5.2), refusing a bid someone else already beat (SRS 6.2), and keeping a deleted listing in bookmarks for 30
// days (SRS 3.2). Every college sees only its own listings (SRS 1.2).
//
// These tests never name a category: they take them from the built-in category catalog's top-level categories, so
// they keep passing whatever list category_catalog.dart holds.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/demo_listings.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_draft.dart';
import 'package:lcm/features/listings/data/listing_filters.dart';
import 'package:lcm/features/listings/data/listing_words.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/my_items_section.dart';
import 'package:lcm/features/listings/data/bookmarked_listings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/accounts.dart';
import '../../support/test_container.dart';

const Seller _someone = Seller(id: 'x', name: 'Test Seller', major: 'Biology', verified: true);

const CategoryCatalog _catalog = CategoryCatalog.builtIn;

/// The slugs of the top-level categories the catalog offers, in its order.
final List<String> _tops = <String>[for (final CatalogCategory c in _catalog.offeredTopLevel) c.slug];

/// A listing with only what a test cares about set. The category defaults to the first in the list.
Listing _item(
  String id, {
  String title = 'Thing',
  String description = 'desc',
  String? course,
  int price = 10,
  String? category,
  int hoursAgo = 1,
  Auction? auction,
  Seller seller = _someone,
}) =>
    Listing(
      id: id,
      title: title,
      price: price,
      categorySlug: category ?? _tops.first,
      condition: ListingCondition.good,
      description: description,
      seller: seller,
      pickupSpot: 'Lander lobby',
      postedAt: testNow.subtract(Duration(hours: hoursAgo)),
      photoCount: 0,
      course: course,
      auction: auction,
    );

List<String> _ids(Iterable<Listing> listings) => <String>[for (final Listing l in listings) l.id];

/// A draft every rule accepts, in [format].
ListingDraft _goodDraft(SaleFormat format) => ListingDraft(
      title: 'Desk lamp',
      categorySlug: _tops.first,
      format: format,
      priceText: format == SaleFormat.free ? '' : '20',
    );

void main() {
  group('the three price modes (SRS 3.2, 4A to 4C)', () {
    test('Price needs a price; Free needs none; Auction needs a starting bid, an increase and an end time', () {
      expect(_goodDraft(SaleFormat.priced).problems(now: testNow), isEmpty);
      expect(_goodDraft(SaleFormat.free).problems(now: testNow), isEmpty);
      expect(_goodDraft(SaleFormat.auction).problems(now: testNow), isEmpty);

      final ListingDraft noPrice = _goodDraft(SaleFormat.priced).copyWith(priceText: '');
      expect(noPrice.problems(now: testNow), <DraftField, String>{
        DraftField.price: 'Type a price in whole dollars, or choose Free.',
      });
      final ListingDraft noBid = _goodDraft(SaleFormat.auction).copyWith(priceText: '', increaseText: '0');
      expect(noBid.problems(now: testNow), <DraftField, String>{
        DraftField.price: 'Type a starting bid in whole dollars.',
        DraftField.increase: 'Type a minimum bid increase between \$1 and \$1000.',
      });
    });

    test('each format posts as itself: a price, free (0), or an auction with its own increase and end', () {
      Listing posted(ListingDraft d) =>
          d.toListing(id: 'n', seller: _someone, now: testNow, pickupFallback: 'x', tenantId: landerCollegeId);
      expect(posted(_goodDraft(SaleFormat.priced)).format, SaleFormat.priced);
      expect(posted(_goodDraft(SaleFormat.priced)).price, 20);
      expect(posted(_goodDraft(SaleFormat.free)).format, SaleFormat.free);
      expect(posted(_goodDraft(SaleFormat.free)).currentPrice, 0);

      final Listing auction = posted(
        _goodDraft(SaleFormat.auction).copyWith(increaseText: '10').endingAfter(AuctionLength.threeDays),
      );
      expect(auction.format, SaleFormat.auction);
      expect(auction.auction!.currentBid, 20);
      expect(auction.auction!.bidCount, 0);
      expect(auction.auction!.minIncrease, 10);
      expect(auction.auction!.endsAt, testNow.add(const Duration(days: 3)));
    });

    test('an exact end time must be between 1 hour and 1 week away', () {
      ListingDraft endingIn(Duration d) => _goodDraft(SaleFormat.auction).endingAt(testNow.add(d));
      const String sentence = 'Choose an end time between 1 hour and 1 week from now.';
      expect(endingIn(const Duration(minutes: 30)).problems(now: testNow)[DraftField.endTime], sentence);
      expect(endingIn(const Duration(days: 8)).problems(now: testNow)[DraftField.endTime], sentence);
      expect(endingIn(const Duration(hours: 1)).problems(now: testNow), isEmpty);
      expect(endingIn(const Duration(days: 7)).problems(now: testNow), isEmpty);
      // Every quick choice is inside the range.
      for (final AuctionLength length in AuctionLength.values) {
        expect(_goodDraft(SaleFormat.auction).endingAfter(length).problems(now: testNow), isEmpty, reason: '$length');
      }
    });

    test('an edited auction keeps its bids, may keep an end time now under an hour away, and stays an auction', () {
      final Listing withBids = _item(
        'a',
        auction: Auction(currentBid: 55, bidCount: 6, endsAt: testNow.add(const Duration(minutes: 20)), minIncrease: 5),
      );
      final ListingDraft edit = ListingDraft.fromListing(withBids).copyWith(title: 'Mini fridge, works');
      expect(edit.problems(now: testNow, editing: withBids), isEmpty);
      final Listing saved = edit.toListing(
        id: 'a',
        seller: _someone,
        now: testNow,
        pickupFallback: 'x',
        tenantId: landerCollegeId,
        editing: withBids,
      );
      expect(saved.title, 'Mini fridge, works');
      expect(saved.auction!.currentBid, 55);
      expect(saved.auction!.bidCount, 6);
      expect(saved.auction!.endsAt, withBids.auction!.endsAt);
      expect(
        edit.copyWith(format: SaleFormat.priced).problems(now: testNow, editing: withBids)[DraftField.format],
        'This auction already has 6 bids, so it stays an auction.',
      );
    });

    test('the lowest next bid: the starting bid while nobody has bid, then the top bid plus its own increase', () {
      final DateTime end = testNow.add(const Duration(hours: 5));
      expect(nextBidFloor(_item('a', auction: Auction(currentBid: 20, bidCount: 0, endsAt: end, minIncrease: 10))), 20);
      expect(nextBidFloor(_item('a', auction: Auction(currentBid: 20, bidCount: 1, endsAt: end, minIncrease: 10))), 30);
      expect(nextBidFloor(_item('a', auction: Auction(currentBid: 95, bidCount: 9, endsAt: end))), 96);
    });

    test('M1: every auction of the practice copy still goes up in steps of \$5', () {
      final List<Listing> auctions = <Listing>[
        for (final Listing l in buildDemoListings(testNow)) if (l.auction != null) l,
      ];
      expect(_ids(auctions), <String>['t12', 'c4', 'p1', 'p3', 'e1', 'e5', 'o6']);
      for (final Listing l in auctions) {
        expect(l.auction!.minIncrease, 5, reason: l.id);
        expect(nextBidFloor(l), l.currentPrice + 5, reason: l.id);
      }
      expect(defaultBidIncrease, 1, reason: 'the form\'s own starting value is another number');
    });
  });

  group('filters and ranking (SRS 3.3)', () {
    final List<String> cats = _tops;
    final DateTime end = testNow.add(const Duration(hours: 2));
    final List<Listing> sample = <Listing>[
      _item('cheap', price: 5, category: cats.first, hoursAgo: 1),
      _item('mid', price: 30, category: cats.last, hoursAgo: 2),
      _item('dear', price: 120, category: cats.first, hoursAgo: 3),
      _item('free', price: 0, category: cats.last, hoursAgo: 4),
      _item('bid', price: 15, category: cats.first, hoursAgo: 5, auction: Auction(currentBid: 40, bidCount: 2, endsAt: end)),
    ];
    List<String> run(ListingFilters f, [String q = '']) => _ids(applyFilters(sample, f, q, now: testNow, catalog: _catalog));

    test('a price range with only a lowest, only a highest, or both (both ends count; an auction at its top bid)', () {
      expect(run(const ListingFilters(minPrice: 30)), <String>['mid', 'dear', 'bid']);
      expect(run(const ListingFilters(maxPrice: 30)), <String>['cheap', 'mid', 'free']);
      expect(run(const ListingFilters(minPrice: 10, maxPrice: 40)), <String>['mid', 'bid']);
    });

    test('each sale format, and several at once', () {
      expect(run(const ListingFilters(formats: <SaleFormat>{SaleFormat.priced})), <String>['cheap', 'mid', 'dear']);
      expect(run(const ListingFilters(formats: <SaleFormat>{SaleFormat.free})), <String>['free']);
      expect(run(const ListingFilters(formats: <SaleFormat>{SaleFormat.auction})), <String>['bid']);
      expect(run(const ListingFilters(formats: <SaleFormat>{SaleFormat.free, SaleFormat.auction})), <String>['free', 'bid']);
    });

    test('one category, or many, for whatever categories the list holds', () {
      for (final String category in cats) {
        final List<String> found = run(ListingFilters(categories: <String>{category}));
        expect(found, <String>[for (final Listing l in sample) if (l.categorySlug == category) l.id]);
      }
      expect(run(ListingFilters(categories: cats.toSet())), _ids(sample));
    });

    test('every sort order', () {
      expect(run(ListingFilters.none), <String>['cheap', 'mid', 'dear', 'free', 'bid']); // best match = newest
      expect(run(const ListingFilters(sort: ListingSort.newest)), <String>['cheap', 'mid', 'dear', 'free', 'bid']);
      expect(run(const ListingFilters(sort: ListingSort.priceLowToHigh)), <String>['free', 'cheap', 'mid', 'bid', 'dear']);
      expect(run(const ListingFilters(sort: ListingSort.priceHighToLow)), <String>['dear', 'bid', 'mid', 'cheap', 'free']);
      expect(run(const ListingFilters(sort: ListingSort.endingSoon)).first, 'bid');
    });

    test('best match ranks a word in the title above the course, the category, the description and the seller', () {
      final String category = _catalog.nameOf(cats.first).split(' ').first.toLowerCase();
      // The newest listing has the word only in its seller's name, the oldest in its title: newest first would be
      // the reverse of best match.
      final List<Listing> ranked = <Listing>[
        _item('in-seller', hoursAgo: 1, seller: const Seller(id: 's', name: 'Zebra Person', major: 'M', verified: true)),
        _item('in-description', hoursAgo: 2, description: 'comes with a zebra sticker'),
        _item('in-course', hoursAgo: 4, course: 'ZEBRA 101'),
        _item('in-title', hoursAgo: 5, title: 'Big zebra poster'),
      ];
      expect(
        _ids(applyFilters(ranked, ListingFilters.none, 'Zebra', now: testNow, catalog: _catalog)),
        <String>['in-title', 'in-course', 'in-description', 'in-seller'],
      );
      // A category name counts more than a description.
      final List<Listing> byCategory = <Listing>[
        _item('word-in-description', hoursAgo: 1, description: 'not a $category at all', category: cats.last),
        _item('in-category', hoursAgo: 9, category: cats.first),
      ];
      expect(_ids(applyFilters(byCategory, ListingFilters.none, category, now: testNow, catalog: _catalog)).first, 'in-category');
      // Every word must be found somewhere; a whole phrase in the title ranks first.
      final List<Listing> phrase = <Listing>[
        _item('apart', hoursAgo: 1, title: 'Zebra print with a quokka'),
        _item('together', hoursAgo: 9, title: 'Quokka zebra, barely used'),
        _item('one-word', hoursAgo: 1, title: 'Quokka only'),
      ];
      expect(
        _ids(applyFilters(phrase, ListingFilters.none, 'quokka zebra', now: testNow, catalog: _catalog)),
        <String>['together', 'apart'],
      );
    });

    test('searching 5,000 listings takes well under a second (SRS 5.1: results in under 4 seconds)', () {
      final List<Listing> many = <Listing>[
        for (int i = 0; i < 5000; i++)
          _item(
            'n$i',
            title: i.isEven ? 'Calculus textbook $i' : 'Desk lamp $i',
            description: 'Item number $i, good condition, pickup at the lobby.',
            category: cats[i % cats.length],
            hoursAgo: i % 300,
            price: i % 200,
          ),
      ];
      // One search first, as the app does at its first keystroke: it lower-cases each listing's words once (and the
      // test machine compiles the search code). The search timed is the next one.
      applyFilters(many, ListingFilters.none, 'calculus', now: testNow, catalog: _catalog);
      final Stopwatch watch = Stopwatch()..start();
      final List<Listing> found = applyFilters(many, const ListingFilters(maxPrice: 150), 'desk lamp', now: testNow, catalog: _catalog);
      watch.stop();
      expect(found, isNotEmpty);
      expect(watch.elapsedMilliseconds, lessThan(1000), reason: 'took ${watch.elapsedMilliseconds} ms');
    });

    test('a price range reads in words on its chip', () {
      expect(priceRangeWords(10, 50), '\$10 to \$50');
      expect(priceRangeWords(10, null), '\$10 and up');
      expect(priceRangeWords(null, 35), 'Up to \$35');
      expect(priceRangeWords(null, 0), 'Free');
      expect(priceRangeWords(null, null), isNull);
    });
  });

  group('the writes (the pretend server)', () {
    test('posting: Succeeded with the new id, and it is browsable, in the poster\'s college', () async {
      final ProviderContainer c = await makeContainer();
      final Outcome outcome = await c.read(listingWritesProvider).post(_goodDraft(SaleFormat.priced));
      expect(outcome, isA<Succeeded>());
      final String id = (outcome as Succeeded).id!;
      expect(c.read(browsableListingsProvider).map((Listing l) => l.id), contains(id));
      expect(c.read(listingByIdProvider(id))!.tenantId, landerCollegeId);
    });

    test('the tracer bullet (SRS 6.1): list an item, find it by search, unlist it, and it is no longer found', () async {
      final ProviderContainer c = await makeContainer();
      final ListingDraft draft = _goodDraft(SaleFormat.priced).copyWith(title: 'Quokka plush, giant');
      final String id = (await c.read(listingWritesProvider).post(draft) as Succeeded).id!;
      c.read(listingSearchQueryProvider.notifier).set('quokka');
      expect(_ids(c.read(visibleListingsProvider)), <String>[id]);
      expect(await c.read(listingWritesProvider).remove(id), isA<Succeeded>());
      expect(c.read(visibleListingsProvider), isEmpty);
      expect(_ids(c.read(browsableListingsProvider)), isNot(contains(id)));
    });

    test('a draft with a wrong field is Invalid, field by field, and nothing is posted', () async {
      final ProviderContainer c = await makeContainer();
      final int before = c.read(allListingsProvider).length;
      final Outcome outcome = await c.read(listingWritesProvider).post(const ListingDraft());
      expect(outcome, isA<Invalid>());
      expect((outcome as Invalid).problems.keys, <String>['title', 'category', 'price']);
      expect(c.read(allListingsProvider).length, before);
    });

    test('with no connection every write fails, nothing changes, and the sentence keeps the entries', () async {
      final ProviderContainer c = await makeContainer();
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      final ListingWrites writes = c.read(listingWritesProvider);
      final int before = c.read(allListingsProvider).length;
      for (final Outcome outcome in <Outcome>[
        await writes.post(_goodDraft(SaleFormat.priced)),
        await writes.saveEdit('e8', _goodDraft(SaleFormat.priced)),
        await writes.remove('e8'),
        await writes.bid('e1', 500, seenTopBid: 95),
      ]) {
        expect(outcome, isA<Failed>());
        expect((outcome as Failed).reason, FailureReason.noConnection);
      }
      expect(c.read(allListingsProvider).length, before);
      expect(c.read(listingByIdProvider('e8'))!.isAvailable, isTrue);
      // A network filter fails the same way, with its own reason (and sentence).
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.filtered);
      expect((await writes.post(_goodDraft(SaleFormat.priced)) as Failed).reason, FailureReason.filtered);
      // Back to normal: the same draft posts.
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      expect(await writes.post(_goodDraft(SaleFormat.priced)), isA<Succeeded>());
    });

    test('only the owner may edit or delete (SRS 5.2)', () async {
      final ProviderContainer c = await makeContainer();
      final ListingWrites writes = c.read(listingWritesProvider);
      // t1 is Dov's; the signed-in student here is the demo student, Yoni.
      expect(await writes.saveEdit('t1', _goodDraft(SaleFormat.priced)), isA<NotAllowed>());
      expect(await writes.remove('t1'), isA<NotAllowed>());
      expect(c.read(listingByIdProvider('t1'))!.isAvailable, isTrue);
      // His own e8 he may.
      expect(await writes.saveEdit('e8', _goodDraft(SaleFormat.priced)), isA<Succeeded>());
      expect(c.read(listingByIdProvider('e8'))!.title, 'Desk lamp');
    });

    test('delete: out of Home, search and My listings at once; in bookmarks for 30 days; then gone without a trace',
        () async {
      final ProviderContainer c = await makeContainer(signedIn: true, stored: <String, Object>{savedListingIdsKeyFor(demoStudentId): <String>['e8']});
      expect(await c.read(listingWritesProvider).remove('e8'), isA<Succeeded>());

      final Listing removed = c.read(listingByIdProvider('e8'))!;
      expect(removed.status, ListingStatus.unbrowsable);
      expect(removed.removedAt, testNow);
      expect(removed.daysLeftInBookmarks(testNow), 30);
      expect(_ids(c.read(browsableListingsProvider)), isNot(contains('e8')));
      expect(_ids(c.read(myListingsProvider)), isNot(contains('e8')));
      c.read(listingSearchQueryProvider.notifier).set('Logitech');
      expect(c.read(visibleListingsProvider), isEmpty);
      for (final row in c.read(homeRowsProvider)) {
        expect(_ids(row.listings), isNot(contains('e8')), reason: row.id);
      }
      // Still in bookmarks, and still openable.
      expect(_ids(c.read(savedListingsProvider)), <String>['e8']);
      // Deleting it again is refused.
      expect(await c.read(listingWritesProvider).remove('e8'), isA<NotAllowed>());

      // 31 days on (Settings → Demo controls → Jump ahead): gone from bookmarks, and nothing finds it.
      c.read(demoClockOffsetProvider.notifier).jumpAhead();
      c.invalidate(listingsNowProvider);
      expect(c.read(savedListingsProvider), isEmpty);
      expect(c.read(listingByIdProvider('e8')), isNull);
    });

    test('a bookmark whose listing is gone when the app opens is dropped, so a new post never arrives bookmarked',
        () async {
      // "new-1" was posted (in memory) and bookmarked in an earlier run; it is not in the catalogue now.
      final ProviderContainer c =
          await makeContainer(signedIn: true, stored: <String, Object>{savedListingIdsKeyFor(demoStudentId): <String>['e1', 'new-1']});
      expect(c.read(savedListingIdsProvider), <String>{'e1'});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList(savedListingIdsKeyFor(demoStudentId)), <String>['e1']);
      final String id = (await c.read(listingWritesProvider).post(_goodDraft(SaleFormat.free)) as Succeeded).id!;
      expect(id, 'new-1');
      expect(c.read(savedListingIdsProvider).contains(id), isFalse);
    });

    test('a bid raises the top bid; a bid under the floor is refused with the floor', () async {
      final ProviderContainer c = await makeContainer();
      final ListingWrites writes = c.read(listingWritesProvider);
      // e1: top bid $95, 9 bids, steps of $5.
      expect(await writes.bid('e1', 99, seenTopBid: 95), isA<Invalid>());
      expect(
        (await writes.bid('e1', 99, seenTopBid: 95) as Invalid).problems['amount'],
        'Your bid must be at least \$100.',
      );
      expect(await writes.bid('e1', 100, seenTopBid: 95), isA<Succeeded>());
      final Listing after = c.read(listingByIdProvider('e1'))!;
      expect(after.currentPrice, 100);
      expect(after.auction!.bidCount, 10);
      expect(nextBidFloor(after), 105);
    });

    test('two students at once: a bid made against a top bid someone has since beaten is refused (SRS 6.2)',
        () async {
      final ProviderContainer c = await makeContainer();
      final ListingWrites writes = c.read(listingWritesProvider);
      // The student is looking at $95 and chooses $100. Meanwhile a made-up rival bids the floor, $100.
      writes.rivalBid('e1');
      expect(c.read(listingByIdProvider('e1'))!.currentPrice, 100);
      final Outcome late = await writes.bid('e1', 100, seenTopBid: 95);
      expect(late, isA<Invalid>());
      expect(
        (late as Invalid).problems['amount'],
        'Another student bid \$100 first. Your bid must be at least \$105 now.',
      );
      expect(c.read(listingByIdProvider('e1'))!.currentPrice, 100);
      // At the new floor it goes through.
      expect(await writes.bid('e1', 105, seenTopBid: 100), isA<Succeeded>());
    });

    test('nobody bids on their own listing, on a closed auction, or on a fixed price', () async {
      final ProviderContainer c = await makeContainer();
      final ListingWrites writes = c.read(listingWritesProvider);
      final Outcome posted = await writes.post(_goodDraft(SaleFormat.auction));
      final String mine = (posted as Succeeded).id!;
      expect(await writes.bid(mine, 500, seenTopBid: 20), isA<NotAllowed>());
      expect(await writes.bid('t1', 500, seenTopBid: 45), isA<NotAllowed>()); // t1 is a fixed price
      c.read(demoClockOffsetProvider.notifier).jumpAhead(); // every demo auction has closed
      expect(await writes.bid('e1', 500, seenTopBid: 95), isA<NotAllowed>());
    });
  });

  group('colleges (SRS 1.2)', () {
    test('a Lander student never sees a Sample College listing, and a Sample College student sees only theirs',
        () async {
      final ProviderContainer lander = await makeContainer();
      expect(lander.read(browsableListingsProvider).every((Listing l) => l.tenantId == landerCollegeId), isTrue);
      expect(lander.read(browsableListingsProvider), hasLength(buildDemoListings(testNow).length));
      expect(lander.read(listingByIdProvider('x-2')), isNull);
      lander.read(listingSearchQueryProvider.notifier).set('desk lamp');
      expect(_ids(lander.read(visibleListingsProvider)), isNot(contains('x-2')));

      final ProviderContainer sample = await makeContainer(
        stored: <String, Object>{
          ...storedAccounts(<StoredAccount>[testAccount(tenantId: sampleCollege.id)]),
          sessionKey: testAccount().account.id,
        },
      );
      expect(_ids(sample.read(browsableListingsProvider)), <String>['x-1', 'x-2', 'x-3']);
      expect(sample.read(listingByIdProvider('t1')), isNull);
      // What a Sample College student posts belongs to Sample College.
      final Outcome posted = await sample.read(listingWritesProvider).post(_goodDraft(SaleFormat.free));
      expect(sample.read(listingByIdProvider((posted as Succeeded).id!))!.tenantId, sampleCollege.id);
    });
  });
}
