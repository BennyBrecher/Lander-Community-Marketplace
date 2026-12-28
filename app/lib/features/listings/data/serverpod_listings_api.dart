// The real [ListingsApi]: the Listings calls of server_listings.dart, through the generated Serverpod client, and
// the translation between Serverpod's listing shapes and the app's own Listing (server build only).
//
// Differences the translation bridges:
// - Money: Serverpod keeps cents (SDD 5: "money is stored as integer cents"); the app's forms and cards use whole
//   dollars, so a price is multiplied by 100 on the way out and divided on the way in.
// - Ids: Serverpod's are numbers; the app's are text, so "42" stands for 42.
// - Categories: none. A listing is filed under the server's category slug as it is, and the app's category catalog
//   (category_catalog.dart) is the server's own list, fetched with [categories].
// - Majors: the names a seller ticked under "Useful for these majors", kept by the server as they are. A form always
//   sends its whole list, so an empty one clears them; the server reads a list left out (an app from before export F)
//   as "leave them as they are". An older server sends none.
// - What Serverpod's listing does not carry (pickup spot, course) is left empty, and the screens leave an empty one
//   out. Photos are not connected yet, so no listing has one and LCM draws its picture.
// - A taken-down listing's days: the server says when it will delete it (deleteAfter, set by the Rules page's
//   "Keeping an unlisted post"); the app counts [bookmarkWindow] days from Listing.removedAt. So removedAt is worked
//   back from deleteAfter ([takenDownStart]), which makes the seller's count of days left the server's own, as a
//   bookmark's already is (server_saved_listings.dart). A server one release behind sends no deleteAfter: the count
//   then starts when the listing was taken down, as before.
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_outcome.dart';
import '../../../core/demo/outcome.dart';
import '../../auth/data/ratings.dart';
import 'category_catalog.dart';
import 'home_feed.dart';
import 'listing.dart';
import 'listing_draft.dart';
import 'server_clock.dart';
import 'server_listings.dart';
import 'server_search.dart';
import 'serverpod_auction_api.dart';
import 'serverpod_listing_sales.dart';

/// How many list rows one request asks for (the most Serverpod gives), and how many requests Home's fetch makes at
/// most: 200 listings ([homeListingsLimit]). A college with more up than that is what the search is for.
const int _pageSize = 50;
const int _mostPages = homeListingsLimit ~/ _pageSize;

/// A short listing row as the server's cards have it (the search, the bookmark list): no description, the seller by
/// id only. [tenantId] is the college id the app files it under.
Listing listingFromCard(api.ListingCard card, String tenantId) => ServerpodListingsApi._fromCard(card, tenantId);

/// A listing in full as the server's own page of it has it. [tenantId] is the college id the app files it under.
Listing listingFromDetail(api.ListingDetail detail, String tenantId) =>
    ServerpodListingsApi._fromDetail(detail, tenantId);

/// One of the student's own taken-down listings as the server lists it: unbrowsable, with its days counted from
/// [takenDownStart], and marked when LCM staff took it down (an older server does not say, and it reads as before).
Listing listingFromTakenDown(api.MyTakenDownListing row, String tenantId) =>
    ServerpodListingsApi._fromCard(row.listing, tenantId).copyWith(
      status: ListingStatus.unbrowsable,
      removedAt: takenDownStart(takenDownAt: row.takenDownAt, deleteAfter: row.deleteAfter),
      takenDownByStaff: row.takenDownByStaff ?? false,
    );

/// The start of a taken-down listing's [bookmarkWindow] days: worked back from when the server deletes it; the time
/// it was taken down when the server did not say; null while it is up.
DateTime? takenDownStart({DateTime? takenDownAt, DateTime? deleteAfter}) {
  if (deleteAfter != null) return deleteAfter.toLocal().subtract(bookmarkWindow);
  return takenDownAt?.toLocal();
}

class ServerpodListingsApi implements ListingsApi {
  /// [_noteClock] is told the server's time with every answer that carries it.
  const ServerpodListingsApi(this._client, this._noteClock);

  final api.Client _client;
  final NoteServerClock _noteClock;

  @override
  Future<List<Listing>?> newest({required String tenantId}) async {
    final List<Listing> found = <Listing>[];
    String? cursor;
    try {
      for (int page = 0; page < _mostPages; page += 1) {
        final Stopwatch took = Stopwatch()..start();
        final api.ListingSearchResult result = await _client.listings.searchListings(
          sort: api.ListingSort.newest,
          cursor: cursor,
          pageSize: _pageSize,
        );
        _noteClock(result.now, took: took.elapsed);
        if (result.outcome.code != api.OutcomeCode.success) {
          outcomeFrom(result.outcome); // a temporary failure is reported to the maintenance notice
          return page == 0 ? null : found;
        }
        found.addAll(<Listing>[for (final api.ListingCard card in result.items) _fromCard(card, tenantId)]);
        cursor = result.nextCursor;
        if (cursor == null) break;
      }
    } on Object catch (error) {
      failureFromError(error); // reported to the maintenance notice
      return found.isEmpty ? null : found;
    }
    return found;
  }

  @override
  Future<List<CatalogCategory>?> categories() async {
    try {
      final api.CategoriesResult result = await _client.listings.listCategories();
      if (outcomeFrom(result.outcome) is! Succeeded) return null;
      // The server names a parent by its id; the app names every category by its slug.
      final Map<int, String> slugOf = <int, String>{for (final api.CategoryView c in result.categories) c.id: c.slug};
      return <CatalogCategory>[
        for (final api.CategoryView c in result.categories)
          CatalogCategory(
            slug: c.slug,
            parentSlug: c.parentId == null ? null : slugOf[c.parentId],
            board: switch (c.kind) {
              api.CategoryKind.item => CategoryBoard.item,
              api.CategoryKind.service => CategoryBoard.service,
              api.CategoryKind.request => CategoryBoard.request,
            },
            name: c.name,
            sortOrder: c.sortOrder,
            freeOnly: c.freeOnly,
            retired: c.retired,
          ),
      ];
    } on Object catch (error) {
      failureFromError(error); // reported to the maintenance notice
      return null;
    }
  }

  @override
  Future<ListingSearchAnswer> search(
    ListingSearchRequest request, {
    String? cursor,
    required String tenantId,
  }) async {
    try {
      final api.ListingSearchResult result = await _client.listings.searchListings(
        query: request.words.isEmpty ? null : request.words,
        categorySlugs: request.categorySlugs.isEmpty ? null : request.categorySlugs,
        minPriceCents: request.minPriceCents,
        maxPriceCents: request.maxPriceCents,
        saleFormat: request.saleFormat == null ? null : _saleFormat(request.saleFormat!),
        sort: switch (request.order) {
          SearchOrder.relevance => api.ListingSort.relevance,
          SearchOrder.newest => api.ListingSort.newest,
          SearchOrder.priceLowToHigh => api.ListingSort.price_low_to_high,
          SearchOrder.priceHighToLow => api.ListingSort.price_high_to_low,
        },
        cursor: cursor,
        pageSize: searchPageSize,
      );
      return switch (outcomeFrom(result.outcome)) {
        Succeeded() => ListingSearchAnswer.page(
            <Listing>[for (final api.ListingCard card in result.items) _fromCard(card, tenantId)],
            nextCursor: result.nextCursor,
          ),
        final Failed failed => ListingSearchAnswer.failed(failed),
        // Serverpod refused the question itself (signed out, or an entry it will not take). There is no form to
        // put a sentence under, so to the search box it is a search that did not answer.
        Invalid() || NotAllowed() => const ListingSearchAnswer.failed(Failed(FailureReason.serviceDown)),
      };
    } on Object catch (error) {
      return ListingSearchAnswer.failed(failureFromError(error));
    }
  }

  @override
  Future<RecommendedRow?> recommended({required int limit, required String tenantId}) async {
    try {
      final Stopwatch took = Stopwatch()..start();
      final api.RecommendedListings row = await _client.listings.recommendedListings(limit: limit);
      _noteClock(row.now, took: took.elapsed);
      return RecommendedRow(
        listings: <Listing>[for (final api.ListingCard card in row.cards) _fromCard(card, tenantId)],
        personal: row.personal,
      );
    } on Object {
      // On purpose not reported to the maintenance notice, as every other call's failure is: a server one release
      // behind does not know this call, and its refusal would read as "blocked by this network". Home has a row of its
      // own to show, so nothing is lost and nothing is said.
      return null;
    }
  }

  @override
  Future<List<TakenDownListing>?> mineTakenDown({required String tenantId}) async {
    try {
      final api.MyTakenDownListingsResult result = await _client.listings.listMyTakenDownListings();
      if (result.outcome.code != api.OutcomeCode.success) {
        outcomeFrom(result.outcome); // a temporary failure is reported to the maintenance notice
        return null;
      }
      return <TakenDownListing>[
        for (final api.MyTakenDownListing t in result.listings)
          TakenDownListing(listing: listingFromTakenDown(t, tenantId), sale: listingSaleFromApi(t.sale)),
      ];
    } on Object catch (error) {
      failureFromError(error); // reported to the maintenance notice
      return null;
    }
  }

  @override
  Future<List<Listing>?> mine({required String tenantId}) async {
    try {
      final api.MyPostsResult result = await _client.account.listMyPosts();
      if (outcomeFrom(result.outcome) is! Succeeded) return null; // a temporary failure is reported, as above
      return <Listing>[for (final api.ListingCard card in result.listings) _fromCard(card, tenantId)];
    } on Object catch (error) {
      failureFromError(error); // reported to the maintenance notice
      return null;
    }
  }

  @override
  Future<ListingAnswer> detail(String id, {required String tenantId}) async {
    final int? number = int.tryParse(id);
    if (number == null) return const ListingAnswer.gone();
    try {
      final Stopwatch took = Stopwatch()..start();
      final api.ListingResult result = await _client.listings.getListing(number);
      _noteClock(result.now, took: took.elapsed);
      final api.ListingDetail? listing = result.listing;
      return switch (outcomeFrom(result.outcome)) {
        Succeeded() when listing != null => ListingAnswer.found(_fromDetail(listing, tenantId)),
        // Taken down: the server says so, and shows its details to nobody but its seller.
        Succeeded() => result.unavailable ? const ListingAnswer.unavailable() : const ListingAnswer.gone(),
        final Failed failed => ListingAnswer.failed(failed),
        // Another college's, or an id that never existed: to this student it is simply not there.
        Invalid() || NotAllowed() => const ListingAnswer.gone(),
      };
    } on Object catch (error) {
      return ListingAnswer.failed(failureFromError(error));
    }
  }

  @override
  Future<Outcome> create(ListingDraft draft, {required String requestId}) async {
    try {
      final api.CreateListingResult result = await _client.listings.createListing(_toServer(draft), requestId);
      final int? id = result.listingId;
      return _forForm(outcomeFrom(result.outcome, id: id == null ? null : '$id'));
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  @override
  Future<Outcome> update(String id, ListingDraft draft) async {
    final int? number = int.tryParse(id);
    if (number == null) return const NotAllowed('This listing is no longer up, so it cannot be changed.');
    try {
      final api.ListingResult result = await _client.listings.updateMyListing(number, _toServer(draft));
      return _forForm(outcomeFrom(result.outcome, id: id));
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  @override
  Future<Outcome> delist(String id) async {
    final int? number = int.tryParse(id);
    if (number == null) return const NotAllowed('This listing was already deleted.');
    try {
      final api.ActionResult result = await _client.listings.delistMyListing(number);
      return outcomeFrom(result.outcome);
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  /// Serverpod names the entry at fault by ITS field name; the post form files sentences under its own
  /// ([DraftField]). This renames the ones that differ, so the sentence lands under the right field.
  static Outcome _forForm(Outcome outcome) {
    if (outcome is! Invalid) return outcome;
    const Map<String, DraftField> formField = <String, DraftField>{
      'title': DraftField.title,
      'categorySlug': DraftField.category,
      'saleFormat': DraftField.format,
      'priceCents': DraftField.price,
      'startingPriceCents': DraftField.price,
      'minIncrementCents': DraftField.increase,
      'auctionEndsAt': DraftField.endTime,
    };
    return Invalid(<String, String>{
      for (final MapEntry<String, String> problem in outcome.problems.entries)
        formField[problem.key]?.name ?? problem.key: problem.value,
    });
  }

  /// An auction's end time was fixed before the call, by the listings clock (ServerListingWrites): this reads no
  /// clock of its own.
  static api.ListingDraft _toServer(ListingDraft draft) {
    final bool auction = draft.format == SaleFormat.auction;
    final int? dollars = draft.price;
    final int? increase = draft.increase;
    return api.ListingDraft(
      title: draft.title.trim(),
      description: draft.description.trim(),
      categorySlug: draft.categorySlug ?? otherCategorySlug,
      condition: switch (draft.condition) {
        ListingCondition.newItem => api.ListingCondition.brand_new,
        ListingCondition.likeNew => api.ListingCondition.like_new,
        ListingCondition.good => api.ListingCondition.good,
        ListingCondition.fair => api.ListingCondition.fair,
        ListingCondition.worn => api.ListingCondition.worn,
      },
      saleFormat: _saleFormat(draft.format),
      priceCents: draft.format == SaleFormat.priced && dollars != null ? dollars * 100 : null,
      startingPriceCents: auction && dollars != null ? dollars * 100 : null,
      minIncrementCents: auction && increase != null ? increase * 100 : null,
      auctionEndsAt: auction ? draft.endsAt!.toUtc() : null,
      // Photos are not connected yet (the contract asks for an empty list until they are).
      photoIds: const <int>[],
      // Always a list, never left out: with none ticked it is empty, which takes the majors off (the top of this file).
      majors: draft.majors.toList()..sort(),
    );
  }

  /// The app's three ways of selling, in Serverpod's words. The post form and the search both send one.
  static api.SaleFormat _saleFormat(SaleFormat format) => switch (format) {
        SaleFormat.priced => api.SaleFormat.fixed,
        SaleFormat.free => api.SaleFormat.free,
        SaleFormat.auction => api.SaleFormat.auction,
      };

  static int _dollars(int? cents) => cents == null ? 0 : (cents / 100).round();

  static ListingCondition _condition(api.ListingCondition condition) => switch (condition) {
        api.ListingCondition.brand_new => ListingCondition.newItem,
        api.ListingCondition.like_new => ListingCondition.likeNew,
        api.ListingCondition.good => ListingCondition.good,
        api.ListingCondition.fair => ListingCondition.fair,
        api.ListingCondition.worn => ListingCondition.worn,
      };

  static ListingStatus _status(api.ListingStatus status) => switch (status) {
        api.ListingStatus.available => ListingStatus.available,
        api.ListingStatus.unbrowsable => ListingStatus.unbrowsable,
      };

  /// A short list row. It names its seller by id only, and carries no description: the listing's page fetches both.
  /// Of an auction it carries no id, no minimum increase and no lowest next bid either.
  static Listing _fromCard(api.ListingCard card, String tenantId) {
    final DateTime? ends = card.auctionEndsAt;
    final bool auction = card.saleFormat == api.SaleFormat.auction && ends != null;
    return Listing(
      id: '${card.id}',
      title: card.title,
      price: _dollars(auction ? card.startingPriceCents : card.priceCents),
      categorySlug: card.categorySlug,
      condition: _condition(card.condition),
      description: '',
      seller: Seller(id: '${card.sellerId}', name: '', major: '', verified: true),
      pickupSpot: '',
      postedAt: card.createdAt.toLocal(),
      photoCount: 0,
      auction: auction
          ? Auction(
              currentBid: _dollars(card.currentBidCents ?? card.startingPriceCents),
              // An older server sends no count and no status.
              bidCount: card.bidCount ?? (card.currentBidCents == null ? 0 : 1),
              endsAt: ends.toLocal(),
              state: auctionStateFromApi(card.auctionStatus ?? api.AuctionStatus.open),
            )
          : null,
      majors: card.majors ?? const <String>[],
      tenantId: tenantId,
      status: _status(card.status),
    );
  }

  static Listing _fromDetail(api.ListingDetail detail, String tenantId) {
    final api.AuctionView? auction = detail.auction;
    final bool down = detail.status == api.ListingStatus.unbrowsable;
    return Listing(
      id: '${detail.id}',
      title: detail.title,
      price: _dollars(auction?.startingPriceCents ?? detail.priceCents),
      categorySlug: detail.categorySlug,
      condition: _condition(detail.condition),
      description: detail.description,
      // Every LCM account has a verified school email: Keycloak does not let an unverified one sign in.
      seller: Seller(
        id: '${detail.sellerId}',
        name: detail.sellerUsername,
        major: '',
        verified: true,
        // The seller's own rating as a person, which the listing's answer carries.
        rating: RatingSummary.fromTotals(detail.sellerRatingSum, detail.sellerRatingCount),
      ),
      pickupSpot: '',
      postedAt: detail.createdAt.toLocal(),
      photoCount: 0,
      auction: auction == null ? null : auctionFromView(auction),
      majors: detail.majors ?? const <String>[],
      tenantId: tenantId,
      status: _status(detail.status),
      removedAt: takenDownStart(takenDownAt: detail.unlistedAt, deleteAfter: down ? detail.deleteAfter : null),
      // Sent to the seller alone, and true only while a staff take-down stands (putting it back clears it).
      takenDownByStaff: down && (detail.takenDownByStaff ?? false),
    );
  }
}
