// The real [ListingsApi]: the Listings calls of server_listings.dart, through the generated Serverpod client, and
// the translation between Serverpod's listing shapes and the app's own Listing (server build only).
//
// Differences the translation bridges:
// - Money: Serverpod keeps cents (SDD 5: "money is stored as integer cents"); the app's forms and cards use whole
//   dollars, so a price is multiplied by 100 on the way out and divided on the way in.
// - Ids: Serverpod's are numbers; the app's are text, so "42" stands for 42.
// - Categories: see listing_categories.dart ([serverSlugForCategory], [categoryForServerSlug]).
// - What Serverpod's listing does not carry (pickup spot, course, majors) is left empty, and the screens leave an
//   empty one out. Photos are not connected yet, so no listing has one and LCM draws its picture.
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_outcome.dart';
import '../../../core/demo/outcome.dart';
import 'listing.dart';
import 'listing_categories.dart';
import 'listing_draft.dart';
import 'server_listings.dart';

/// How many list rows one request asks for (the most Serverpod gives), and how many requests Home's fetch makes at
/// most: 200 listings, which is more than a campus has up at once.
const int _pageSize = 50;
const int _mostPages = 4;

class ServerpodListingsApi implements ListingsApi {
  const ServerpodListingsApi(this._client);

  final api.Client _client;

  @override
  Future<List<Listing>?> newest({required String tenantId}) async {
    final List<Listing> found = <Listing>[];
    String? cursor;
    try {
      for (int page = 0; page < _mostPages; page += 1) {
        final api.ListingSearchResult result = await _client.listings.searchListings(
          sort: api.ListingSort.newest,
          cursor: cursor,
          pageSize: _pageSize,
        );
        if (result.outcome.code != api.OutcomeCode.success) return page == 0 ? null : found;
        found.addAll(<Listing>[for (final api.ListingCard card in result.items) _fromCard(card, tenantId)]);
        cursor = result.nextCursor;
        if (cursor == null) break;
      }
    } on Object {
      return found.isEmpty ? null : found;
    }
    return found;
  }

  @override
  Future<ListingAnswer> detail(String id, {required String tenantId}) async {
    final int? number = int.tryParse(id);
    if (number == null) return const ListingAnswer.gone();
    try {
      final api.ListingResult result = await _client.listings.getListing(number);
      final api.ListingDetail? listing = result.listing;
      return switch (outcomeFrom(result.outcome)) {
        Succeeded() => listing == null ? const ListingAnswer.gone() : ListingAnswer.found(_fromDetail(listing, tenantId)),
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

  static api.ListingDraft _toServer(ListingDraft draft) {
    final bool auction = draft.format == SaleFormat.auction;
    final int? dollars = draft.price;
    final int? increase = draft.increase;
    return api.ListingDraft(
      title: draft.title.trim(),
      description: draft.description.trim(),
      categorySlug: serverSlugForCategory[draft.category] ?? serverSlugForCategory[ListingCategory.other]!,
      condition: switch (draft.condition) {
        ListingCondition.newItem => api.ListingCondition.brand_new,
        ListingCondition.likeNew => api.ListingCondition.like_new,
        ListingCondition.good => api.ListingCondition.good,
        ListingCondition.fair => api.ListingCondition.fair,
      },
      saleFormat: switch (draft.format) {
        SaleFormat.priced => api.SaleFormat.fixed,
        SaleFormat.free => api.SaleFormat.free,
        SaleFormat.auction => api.SaleFormat.auction,
      },
      priceCents: draft.format == SaleFormat.priced && dollars != null ? dollars * 100 : null,
      startingPriceCents: auction && dollars != null ? dollars * 100 : null,
      minIncrementCents: auction && increase != null ? increase * 100 : null,
      auctionEndsAt: auction ? draft.endTime(DateTime.now()).toUtc() : null,
      // Photos are not connected yet (the contract asks for an empty list until they are).
      photoIds: const <int>[],
    );
  }

  static int _dollars(int? cents) => cents == null ? 0 : (cents / 100).round();

  static ListingCondition _condition(api.ListingCondition condition) => switch (condition) {
        api.ListingCondition.brand_new => ListingCondition.newItem,
        api.ListingCondition.like_new => ListingCondition.likeNew,
        api.ListingCondition.good => ListingCondition.good,
        // The app's scale has four steps; the server's fifth, "worn", shows as the lowest of them.
        api.ListingCondition.fair || api.ListingCondition.worn => ListingCondition.fair,
      };

  static ListingStatus _status(api.ListingStatus status) => switch (status) {
        api.ListingStatus.available => ListingStatus.available,
        api.ListingStatus.unbrowsable => ListingStatus.unbrowsable,
      };

  /// A short list row. It names its seller by id only, and carries no description: the listing's page fetches both.
  static Listing _fromCard(api.ListingCard card, String tenantId) {
    final DateTime? ends = card.auctionEndsAt;
    final bool auction = card.saleFormat == api.SaleFormat.auction && ends != null;
    return Listing(
      id: '${card.id}',
      title: card.title,
      price: _dollars(auction ? card.startingPriceCents : card.priceCents),
      category: categoryForServerSlug(card.categorySlug),
      condition: _condition(card.condition),
      description: '',
      seller: Seller(id: '${card.sellerId}', name: '', major: '', verified: true),
      pickupSpot: '',
      postedAt: card.createdAt.toLocal(),
      photoCount: 0,
      auction: auction
          ? Auction(
              currentBid: _dollars(card.currentBidCents ?? card.startingPriceCents),
              bidCount: card.currentBidCents == null ? 0 : 1,
              endsAt: ends.toLocal(),
            )
          : null,
      tenantId: tenantId,
      status: _status(card.status),
    );
  }

  static Listing _fromDetail(api.ListingDetail detail, String tenantId) {
    final api.AuctionView? auction = detail.auction;
    return Listing(
      id: '${detail.id}',
      title: detail.title,
      price: _dollars(auction?.startingPriceCents ?? detail.priceCents),
      category: categoryForServerSlug(detail.categorySlug),
      condition: _condition(detail.condition),
      description: detail.description,
      // Every LCM account has a verified school email: Keycloak does not let an unverified one sign in.
      seller: Seller(id: '${detail.sellerId}', name: detail.sellerUsername, major: '', verified: true),
      pickupSpot: '',
      postedAt: detail.createdAt.toLocal(),
      photoCount: 0,
      auction: auction == null
          ? null
          : Auction(
              currentBid: _dollars(auction.currentBidCents ?? auction.startingPriceCents),
              bidCount: auction.bidCount,
              endsAt: auction.endsAt.toLocal(),
              minIncrease: _dollars(auction.minIncrementCents),
            ),
      tenantId: tenantId,
      status: _status(detail.status),
      removedAt: detail.unlistedAt?.toLocal(),
    );
  }
}
