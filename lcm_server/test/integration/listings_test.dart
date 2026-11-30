// Listings: posting rules, request IDs, who can see what, editing and unlisting, and search (SDD TB2, TB3).
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given an onboarded seller',
    (sessionBuilder, endpoints) {
      late TestStudent seller;
      late TestStudent buyer;
      late Session session;

      setUpAll(() async {
        session = sessionBuilder.build();
        seller = await makeStudent(sessionBuilder);
        buyer = await makeStudent(sessionBuilder);
      });
      setUp(resetRateLimits);

      test('when they post a fixed-price listing then it is saved and '
          'readable with its details', () async {
        final created = await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(title: '  Organic chemistry textbook  '),
          requestId(),
        );
        expect(created.outcome.code, OutcomeCode.success);

        final read = await endpoints.listings.getListing(
          buyer.calls,
          created.listingId!,
        );
        final listing = read.listing!;
        expect(listing.title, 'Organic chemistry textbook');
        expect(listing.categorySlug, 'textbooks');
        expect(listing.priceCents, 2500);
        expect(listing.saleFormat, SaleFormat.fixed);
        expect(listing.status, ListingStatus.available);
        expect(listing.sellerUsername, seller.row.username);
        expect(listing.isMine, isFalse);
        expect(listing.auction, isNull);
        expect(read.unavailable, isFalse);
      });

      test('when the same request ID is sent twice then one listing '
          'exists and both answers name it', () async {
        final id = requestId();
        final draft = fixedDraft(title: 'Retry me once');
        final first = await endpoints.listings.createListing(
          seller.calls,
          draft,
          id,
        );
        final second = await endpoints.listings.createListing(
          seller.calls,
          draft,
          id,
        );
        expect(second.outcome.code, OutcomeCode.success);
        expect(second.listingId, first.listingId);
        expect(
          await Listing.db.count(
            session,
            where: (t) => t.title.equals('Retry me once'),
          ),
          1,
        );
      });

      test('when two copies of one request race then still one listing '
          'exists', () async {
        final id = requestId();
        final draft = fixedDraft(title: 'Racing retry');
        final answers = await Future.wait([
          endpoints.listings.createListing(seller.calls, draft, id),
          endpoints.listings.createListing(seller.calls, draft, id),
        ]);
        expect(
          answers.map((a) => a.outcome.code),
          everyElement(OutcomeCode.success),
        );
        expect(answers[0].listingId, answers[1].listingId);
        expect(
          await Listing.db.count(
            session,
            where: (t) => t.title.equals('Racing retry'),
          ),
          1,
        );
      });

      test('when an entry is wrong then the outcome names the field and '
          'nothing is saved', () async {
        Future<Outcome> post(ListingDraft draft) async =>
            (await endpoints.listings.createListing(
              seller.calls,
              draft,
              requestId(),
            )).outcome;
        final before = await Listing.db.count(session);

        expect((await post(fixedDraft(title: ' '))).field, 'title');
        expect((await post(fixedDraft(title: 'x' * 81))).field, 'title');
        expect(
          (await post(fixedDraft(description: 'y' * 2001))).field,
          'description',
        );
        expect(
          (await post(fixedDraft(categorySlug: 'no-such-category'))).field,
          'categorySlug',
        );
        // A service category cannot hold an item.
        final serviceCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.kind.equals(CategoryKind.service),
        ))!;
        expect(
          (await post(fixedDraft(categorySlug: serviceCategory.slug))).field,
          'categorySlug',
        );
        expect((await post(fixedDraft(priceCents: 0))).field, 'priceCents');
        expect(
          (await post(
            fixedDraft().copyWith(saleFormat: SaleFormat.free),
          )).field,
          'priceCents',
        );
        expect(
          (await post(
            auctionDraft().copyWith(
              auctionEndsAt: DateTime.now().toUtc().subtract(
                const Duration(minutes: 1),
              ),
            ),
          )).field,
          'auctionEndsAt',
        );
        expect(
          (await post(auctionDraft().copyWith(minIncrementCents: 0))).field,
          'minIncrementCents',
        );
        // No photo row can exist until the Photos module is built, so any photo ID is refused.
        expect(
          (await post(fixedDraft().copyWith(photoIds: [999999]))).field,
          'photoIds',
        );
        expect(
          (await endpoints.listings.createListing(
            seller.calls,
            fixedDraft(),
            '',
          )).outcome.field,
          'requestId',
        );
        expect(await Listing.db.count(session), before);
      });

      test('when the category is free-only then a priced listing is '
          'refused and a free one accepted', () async {
        final freeOnly = await Category.db.findFirstRow(
          session,
          where: (t) =>
              t.freeOnly.equals(true) & t.kind.equals(CategoryKind.item),
        );
        expect(freeOnly, isNotNull, reason: 'the taxonomy has a free-only row');
        final priced = await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(categorySlug: freeOnly!.slug),
          requestId(),
        );
        expect(priced.outcome.code, OutcomeCode.invalid_input);
        expect(priced.outcome.field, 'saleFormat');

        final free = await endpoints.listings.createListing(
          seller.calls,
          ListingDraft(
            title: 'Leftover kugel',
            description: '',
            categorySlug: freeOnly.slug,
            condition: ListingCondition.good,
            saleFormat: SaleFormat.free,
            photoIds: [],
          ),
          requestId(),
        );
        expect(free.outcome.code, OutcomeCode.success);
      });

      test('when they post an auction then its auction row is made with '
          'the starting price as the next bid', () async {
        final created = await endpoints.listings.createListing(
          seller.calls,
          auctionDraft(title: 'Auction lamp'),
          requestId(),
        );
        final read = await endpoints.listings.getListing(
          buyer.calls,
          created.listingId!,
        );
        final auction = read.listing!.auction!;
        expect(auction.status, AuctionStatus.open);
        expect(auction.currentBidCents, isNull);
        expect(auction.minimumNextBidCents, 1000);
        expect(auction.bidCount, 0);
        expect(auction.iAmLeading, isFalse);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );

  withServerpod(
    'Given listings in two colleges',
    (sessionBuilder, endpoints) {
      late TestStudent seller;
      late TestStudent buyer;
      late TestStudent outsider;
      late Session session;

      setUpAll(() async {
        session = sessionBuilder.build();
        seller = await makeStudent(sessionBuilder);
        buyer = await makeStudent(sessionBuilder);
        final sample = await otherCollege(session);
        outsider = await makeStudent(sessionBuilder, collegeId: sample.id);
      });
      setUp(resetRateLimits);

      Future<int> post(TestStudent who, ListingDraft draft) async =>
          (await endpoints.listings.createListing(
            who.calls,
            draft,
            requestId(),
          )).listingId!;

      test('when a student of another college asks for a listing then it '
          'is forbidden, and their search never shows it', () async {
        final id = await post(
          seller,
          fixedDraft(title: 'Lander only shtender'),
        );
        final read = await endpoints.listings.getListing(outsider.calls, id);
        expect(read.outcome.code, OutcomeCode.forbidden);
        expect(read.listing, isNull);

        final found = await endpoints.listings.searchListings(
          outsider.calls,
          query: 'shtender',
          sort: ListingSort.relevance,
          pageSize: 20,
        );
        expect(found.items, isEmpty);
      });

      test('when the seller unlists then it leaves search at once, others '
          'see it veiled, the seller still sees it, and it is due for '
          'deletion in 30 days', () async {
        final id = await post(seller, fixedDraft(title: 'Unlist me menorah'));
        final outcome = await endpoints.listings.delistMyListing(
          seller.calls,
          id,
        );
        expect(outcome.outcome.code, OutcomeCode.success);
        // Unlisting twice is harmless.
        expect(
          (await endpoints.listings.delistMyListing(
            seller.calls,
            id,
          )).outcome.code,
          OutcomeCode.success,
        );

        final found = await endpoints.listings.searchListings(
          buyer.calls,
          query: 'menorah',
          sort: ListingSort.relevance,
          pageSize: 20,
        );
        expect(found.items, isEmpty);

        final veiled = await endpoints.listings.getListing(buyer.calls, id);
        expect(veiled.outcome.code, OutcomeCode.success);
        expect(veiled.unavailable, isTrue);
        expect(veiled.listing, isNull);

        final own = await endpoints.listings.getListing(seller.calls, id);
        expect(own.unavailable, isTrue);
        expect(own.listing!.status, ListingStatus.unbrowsable);

        final row = (await Listing.db.findById(session, id))!;
        expect(
          row.deleteAfter!.difference(row.unlistedAt!),
          const Duration(days: 30),
        );
        final mine = await endpoints.account.listMyPosts(seller.calls);
        expect(
          mine.listings.firstWhere((c) => c.id == id).status,
          ListingStatus.unbrowsable,
        );
      });

      test('when someone else tries to edit or unlist a listing then it '
          'is forbidden and unchanged', () async {
        final id = await post(seller, fixedDraft(title: 'Not yours'));
        final edit = await endpoints.listings.updateMyListing(
          buyer.calls,
          id,
          fixedDraft(title: 'Hijacked'),
        );
        expect(edit.outcome.code, OutcomeCode.forbidden);
        final unlist = await endpoints.listings.delistMyListing(
          buyer.calls,
          id,
        );
        expect(unlist.outcome.code, OutcomeCode.forbidden);
        final row = (await Listing.db.findById(session, id))!;
        expect(row.title, 'Not yours');
        expect(row.status, ListingStatus.available);
      });

      test('when the seller edits then the new details are saved and '
          'searchable', () async {
        final id = await post(seller, fixedDraft(title: 'Old kettle'));
        final edit = await endpoints.listings.updateMyListing(
          seller.calls,
          id,
          fixedDraft(title: 'Electric samovar', priceCents: 4000),
        );
        expect(edit.outcome.code, OutcomeCode.success);
        expect(edit.listing!.title, 'Electric samovar');
        expect(edit.listing!.priceCents, 4000);

        Future<List<int>> ids(String words) async =>
            (await endpoints.listings.searchListings(
              buyer.calls,
              query: words,
              sort: ListingSort.relevance,
              pageSize: 20,
            )).items.map((c) => c.id).toList();
        expect(await ids('samovar'), contains(id));
        expect(await ids('kettle'), isNot(contains(id)));
      });

      test('when an auction has no bid then the seller can change its '
          'rules, switch its format, and unlisting cancels it', () async {
        final id = await post(seller, auctionDraft(title: 'Flexible auction'));
        final later = DateTime.now().toUtc().add(const Duration(days: 3));
        final edited = await endpoints.listings.updateMyListing(
          seller.calls,
          id,
          auctionDraft(title: 'Flexible auction').copyWith(
            startingPriceCents: 2000,
            auctionEndsAt: later,
          ),
        );
        expect(edited.outcome.code, OutcomeCode.success);
        expect(edited.listing!.auction!.startingPriceCents, 2000);

        final switched = await endpoints.listings.updateMyListing(
          seller.calls,
          id,
          fixedDraft(title: 'Flexible auction'),
        );
        expect(switched.listing!.auction, isNull);
        expect(switched.listing!.saleFormat, SaleFormat.fixed);
        expect(
          await Auction.db.count(session, where: (t) => t.listingId.equals(id)),
          0,
        );

        final second = await post(seller, auctionDraft(title: 'Cancel me'));
        await endpoints.listings.delistMyListing(seller.calls, second);
        final auction = (await Auction.db.findFirstRow(
          session,
          where: (t) => t.listingId.equals(second),
        ))!;
        expect(auction.status, AuctionStatus.canceled);
        expect(auction.closedAt, isNotNull);
      });

      test('when an auction has an accepted bid then its rules cannot '
          'change and it cannot be unlisted, but its words can', () async {
        final id = await post(seller, auctionDraft(title: 'Bid on me'));
        // placeBid is not built yet, so the accepted bid is written the way the bid transaction will write it.
        final auction = (await Auction.db.findFirstRow(
          session,
          where: (t) => t.listingId.equals(id),
        ))!;
        await Bid.db.insertRow(
          session,
          Bid(
            auctionId: auction.id!,
            bidderId: buyer.id,
            amountCents: 1000,
            seq: 1,
          ),
        );
        await Auction.db.updateRow(
          session,
          auction.copyWith(
            currentBidCents: 1000,
            leaderId: buyer.id,
            lastBidSeq: 1,
          ),
        );
        final same = ListingDraft(
          title: 'Bid on me',
          description: 'Works fine.',
          categorySlug: 'textbooks',
          condition: ListingCondition.good,
          saleFormat: SaleFormat.auction,
          startingPriceCents: auction.startingPriceCents,
          minIncrementCents: auction.minIncrementCents,
          auctionEndsAt: auction.endsAt,
          photoIds: [],
        );

        final cheaper = await endpoints.listings.updateMyListing(
          seller.calls,
          id,
          same.copyWith(startingPriceCents: 1),
        );
        expect(cheaper.outcome.code, OutcomeCode.forbidden);
        final sooner = await endpoints.listings.updateMyListing(
          seller.calls,
          id,
          same.copyWith(
            auctionEndsAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
          ),
        );
        expect(sooner.outcome.code, OutcomeCode.forbidden);
        final unlist = await endpoints.listings.delistMyListing(
          seller.calls,
          id,
        );
        expect(unlist.outcome.code, OutcomeCode.forbidden);

        final reworded = await endpoints.listings.updateMyListing(
          seller.calls,
          id,
          same.copyWith(description: 'Works fine. Bulb included.'),
        );
        expect(reworded.outcome.code, OutcomeCode.success);

        final view = await endpoints.listings.getListing(buyer.calls, id);
        expect(view.listing!.auction!.iAmLeading, isTrue);
        expect(view.listing!.auction!.minimumNextBidCents, 1100);
      });

      test('when a buyer opens a listing then the view scores once a day '
          'for its category', () async {
        final id = await post(seller, fixedDraft(title: 'Viewed twice'));
        await endpoints.listings.getListing(buyer.calls, id);
        await endpoints.listings.getListing(buyer.calls, id);
        expect(
          await ListingView.db.count(
            session,
            where: (t) => t.studentId.equals(buyer.id) & t.listingId.equals(id),
          ),
          1,
        );
        // The seller looking at their own listing scores nothing.
        await endpoints.listings.getListing(seller.calls, id);
        expect(
          await ListingView.db.count(
            session,
            where: (t) => t.studentId.equals(seller.id),
          ),
          0,
        );
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );

  withServerpod(
    'Given a marketplace with a spread of listings',
    (sessionBuilder, endpoints) {
      late TestStudent seller;
      late TestStudent buyer;
      final ids = <String, int>{};

      setUpAll(() async {
        resetRateLimits();
        seller = await makeStudent(sessionBuilder);
        buyer = await makeStudent(sessionBuilder);
        Future<void> post(String key, ListingDraft draft) async {
          ids[key] = (await endpoints.listings.createListing(
            seller.calls,
            draft,
            requestId(),
          )).listingId!;
        }

        await post(
          'gemara',
          fixedDraft(
            title: 'Gemara Bava Kamma, Artscroll',
            description: 'Full size, like new.',
            categorySlug: 'seforim',
            priceCents: 3200,
          ),
        );
        await post(
          'shelf',
          fixedDraft(
            title: 'Bookshelf, three shelves',
            description: 'Held my gemara collection all year.',
            categorySlug: 'furniture',
            priceCents: 4500,
          ),
        );
        await post(
          'phone',
          fixedDraft(
            title: 'iPhone 13 charger',
            description: 'Original cable.',
            categorySlug: 'chargers-cables-accessories',
            priceCents: 800,
          ),
        );
        await post(
          'free',
          ListingDraft(
            title: 'Free moving boxes',
            description: 'Take them all.',
            categorySlug: 'furniture',
            condition: ListingCondition.fair,
            saleFormat: SaleFormat.free,
            photoIds: [],
          ),
        );
        await post('auction', auctionDraft(title: 'Mini fridge auction'));
      });
      setUp(resetRateLimits);

      Future<ListingSearchResult> search({
        String? query,
        List<String>? categories,
        int? min,
        int? max,
        SaleFormat? format,
        ListingSort sort = ListingSort.relevance,
        String? cursor,
        int pageSize = 20,
      }) => endpoints.listings.searchListings(
        buyer.calls,
        query: query,
        categorySlugs: categories,
        minPriceCents: min,
        maxPriceCents: max,
        saleFormat: format,
        sort: sort,
        cursor: cursor,
        pageSize: pageSize,
      );

      test('when the word is in one title and another description then '
          'the title match ranks first', () async {
        final found = await search(query: 'gemara');
        expect(found.outcome.code, OutcomeCode.success);
        expect(found.items.map((c) => c.id).take(2), [
          ids['gemara'],
          ids['shelf'],
        ]);
      });

      test('when the word is misspelled then the near-miss on the title '
          'is still found (gemarah finds gemara)', () async {
        final found = await search(query: 'gemarah');
        expect(found.items.map((c) => c.id), contains(ids['gemara']));
      });

      test('when the search matches nothing alike then nothing comes '
          'back', () async {
        final found = await search(query: 'zzzqqqxxy');
        expect(found.outcome.code, OutcomeCode.success);
        expect(found.items, isEmpty);
        expect(found.nextCursor, isNull);
      });

      test('when a group category is picked then listings in its '
          'sub-categories are found', () async {
        final session = sessionBuilder.build();
        final furniture = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('furniture'),
        ))!;
        final parent = (await Category.db.findById(
          session,
          furniture.parentId!,
        ))!;
        final found = await search(categories: [parent.slug]);
        expect(
          found.items.map((c) => c.id),
          containsAll([ids['shelf'], ids['free']]),
        );
        expect(found.items.map((c) => c.id), isNot(contains(ids['gemara'])));
      });

      test('when filters narrow by price and sale format then only '
          'matching listings come back', () async {
        final cheap = await search(max: 1000);
        expect(
          cheap.items.map((c) => c.id).toSet(),
          {ids['phone'], ids['free'], ids['auction']},
        );
        final midRange = await search(min: 2000, max: 4000);
        expect(midRange.items.map((c) => c.id), [ids['gemara']]);
        final auctions = await search(format: SaleFormat.auction);
        expect(auctions.items.map((c) => c.id), [ids['auction']]);
        final backwards = await search(min: 500, max: 100);
        expect(backwards.outcome.code, OutcomeCode.invalid_input);
      });

      test(
        'when sorted by price or by newest then the order follows',
        () async {
          final up = await search(sort: ListingSort.price_low_to_high);
          expect(up.items.first.id, ids['free']);
          expect(up.items.last.id, ids['shelf']);
          final down = await search(sort: ListingSort.price_high_to_low);
          expect(down.items.first.id, ids['shelf']);
          final newest = await search(sort: ListingSort.newest);
          expect(newest.items.first.id, ids['auction']);
          expect(newest.items.last.id, ids['gemara']);
        },
      );

      test('when results span several pages then the cursor walks every '
          'listing once', () async {
        final seen = <int>[];
        String? cursor;
        var pages = 0;
        do {
          final page = await search(
            sort: ListingSort.newest,
            cursor: cursor,
            pageSize: 2,
          );
          expect(page.items.length, lessThanOrEqualTo(2));
          seen.addAll(page.items.map((c) => c.id));
          cursor = page.nextCursor;
          pages++;
        } while (cursor != null);
        expect(pages, 3);
        expect(seen.toSet(), ids.values.toSet());
        expect(seen.length, seen.toSet().length);

        final oversized = await search(pageSize: 500);
        expect(oversized.outcome.code, OutcomeCode.success);
        final garbage = await search(cursor: 'not-a-cursor');
        expect(garbage.outcome.code, OutcomeCode.invalid_input);
        expect(garbage.outcome.field, 'cursor');
      });

      test('when a student searches more than 60 times in a minute then '
          'the next search is a temporary failure', () async {
        for (var i = 0; i < 60; i++) {
          expect(
            (await search(query: 'gemara')).outcome.code,
            OutcomeCode.success,
          );
        }
        final over = await search(query: 'gemara');
        expect(over.outcome.code, OutcomeCode.temporary_failure);
        expect(
          over.outcome.reason,
          'Too many requests; try again in a minute.',
        );
      });

      test('when the taxonomy is asked for then every category comes '
          'back in home-page order', () async {
        final result = await endpoints.listings.listCategories(buyer.calls);
        expect(result.outcome.code, OutcomeCode.success);
        expect(result.categories, hasLength(56));
        final orders = result.categories.map((c) => c.sortOrder).toList();
        expect(orders, [...orders]..sort());
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
