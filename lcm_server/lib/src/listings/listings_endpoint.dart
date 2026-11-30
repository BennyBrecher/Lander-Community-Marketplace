// The Listings endpoints of SDD table T-api: searchListings, getListing, createListing, updateMyListing,
// delistMyListing, plus listCategories. Authority: the seller edits; visibility rules apply.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../shared/guard.dart';
import '../shared/rate_limiter.dart';
import '../shared/rule_failure.dart';
import 'listing_search.dart';
import 'listings_service.dart';

class ListingsEndpoint extends Endpoint {
  static const _accounts = AccountsService();
  static const _listings = ListingsService();
  static const _search = ListingSearch();

  @override
  bool get requireLogin => true;

  /// The shared taxonomy: every category with its slug, name, parent and order. The app names a category by
  /// its slug everywhere, so a rename never breaks a link.
  Future<CategoriesResult> listCategories(Session session) => guard(
    session,
    'listCategories',
    onFailure: (outcome) => CategoriesResult(outcome: outcome, categories: []),
    body: () async {
      await _accounts.currentStudent(session);
      return CategoriesResult(
        outcome: successOutcome(),
        categories: await _listings.categories(session),
      );
    },
  );

  /// A page of available listings in the caller's college. With a query: ranked matches, titles above
  /// descriptions, and near-misses when fewer than five match. Without one: browsing, newest first.
  /// At most 60 searches a minute per student.
  Future<ListingSearchResult> searchListings(
    Session session, {
    String? query,
    List<String>? categorySlugs,
    int? minPriceCents,
    int? maxPriceCents,
    SaleFormat? saleFormat,
    ListingSort sort = ListingSort.relevance,
    String? cursor,
    int pageSize = 20,
  }) => guard(
    session,
    'searchListings',
    onFailure: (outcome) => ListingSearchResult(outcome: outcome, items: []),
    body: () async {
      final student = await _accounts.currentStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.search);
      return _search.search(
        session,
        caller: student,
        query: query,
        categorySlugs: categorySlugs,
        minPriceCents: minPriceCents,
        maxPriceCents: maxPriceCents,
        saleFormat: saleFormat,
        sort: sort,
        cursor: cursor,
        pageSize: pageSize,
      );
    },
  );

  /// One listing in full. An unlisted listing answers unavailable = true, with no details unless the caller
  /// is its seller.
  Future<ListingResult> getListing(Session session, int listingId) => guard(
    session,
    'getListing',
    onFailure: (outcome) => ListingResult(outcome: outcome),
    body: () async {
      final student = await _accounts.currentStudent(session);
      return _listings.detail(session, student, listingId);
    },
  );

  /// Posts a listing. Needs onboarding. A retry with the same request ID returns the first answer and saves
  /// nothing twice.
  Future<CreateListingResult> createListing(
    Session session,
    ListingDraft draft,
    String requestId,
  ) => guard(
    session,
    'createListing',
    requestId: requestId,
    onFailure: (outcome) => CreateListingResult(outcome: outcome),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      return _listings.create(session, student, draft, requestId);
    },
  );

  /// Changes the caller's own listing. After an auction's first bid, its price rules and deadline are fixed.
  Future<ListingResult> updateMyListing(
    Session session,
    int listingId,
    ListingDraft draft,
  ) => guard(
    session,
    'updateMyListing',
    onFailure: (outcome) => ListingResult(outcome: outcome),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      return ListingResult(
        outcome: successOutcome(),
        listing: await _listings.update(session, student, listingId, draft),
      );
    },
  );

  /// The Delete control: the listing turns unbrowsable now and is deleted 30 days later. Forbidden once an
  /// auction has an accepted bid.
  Future<ActionResult> delistMyListing(Session session, int listingId) => guard(
    session,
    'delistMyListing',
    onFailure: (outcome) => ActionResult(outcome: outcome),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      await _listings.delist(session, student, listingId);
      return ActionResult(outcome: successOutcome());
    },
  );
}
