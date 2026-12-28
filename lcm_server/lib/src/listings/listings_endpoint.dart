// The Listings endpoints of SDD table T-api: searchListings, getListing, createListing, updateMyListing,
// delistMyListing, recommendedListings, plus listCategories and the seller's word on who bought a listing (getMySaleCandidates,
// getMyListingSale, setMyListingSale, and listMyTakenDownListings for My listings). Authority: the seller edits;
// visibility rules apply.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../recommendations/interest_strategy.dart';
import '../recommendations/recommendation_numbers.dart';
import '../recommendations/recommendation_strategy.dart';
import '../shared/guard.dart';
import '../shared/rate_limiter.dart';
import '../shared/rule_failure.dart';
import 'auction_rules.dart';
import 'listing_search.dart';
import 'listings_service.dart';

class ListingsEndpoint extends Endpoint {
  static const _accounts = AccountsService();
  static const _listings = ListingsService();
  static const _search = ListingSearch();

  /// How the recommended row is ranked. Another way of ranking replaces this one name (SDD D13).
  static const RecommendationStrategy _recommendations = InterestStrategy();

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

  /// The row "Recommended for you" on Home: listings ranked for the caller, best first. [limit] null means 8; at
  /// most 40, whatever is asked. At most 30 calls a minute per student, counted apart from the searches.
  ///
  /// The answer has no outcome. A refusal (too many calls, a closed account) and a failure both answer with no
  /// cards, and Home then works out a row of its own.
  Future<RecommendedListings> recommendedListings(
    Session session, {
    int? limit,
  }) => guard(
    session,
    'recommendedListings',
    onFailure: (_) => RecommendedListings(
      cards: [],
      personal: false,
      now: AuctionClock.now(),
    ),
    body: () async {
      final student = await _accounts.currentStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.recommended);
      return _recommendations.rank(
        session,
        caller: student,
        limit: (limit ?? recommendedRowLength).clamp(1, longestRecommendedRow),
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
        now: AuctionClock.now(),
      );
    },
  );

  /// The Delete control: the listing turns unbrowsable now and is deleted 30 days later. Forbidden once an
  /// auction has an accepted bid. With [saleOutcome] (and [buyerId] for sold_to_student) the seller also says who
  /// bought it, as [setMyListingSale] does, in the same transaction: a refused sale leaves the listing up.
  Future<ActionResult> delistMyListing(
    Session session,
    int listingId, {
    ListingSaleOutcome? saleOutcome,
    int? buyerId,
  }) => guard(
    session,
    'delistMyListing',
    onFailure: (outcome) => ActionResult(outcome: outcome),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      await _listings.delist(
        session,
        student,
        listingId,
        saleOutcome: saleOutcome,
        buyerId: buyerId,
      );
      return ActionResult(outcome: successOutcome());
    },
  );

  /// Who the caller may name as the buyer of their listing: for a plain listing, each student who chatted with
  /// them about it where both wrote, the most recent chat first; for an auction, its winner only, once it closed
  /// with one. A listing that does not exist and one that is not the caller's are refused in the same words.
  Future<SaleCandidatesResult> getMySaleCandidates(
    Session session,
    int listingId,
  ) => guard(
    session,
    'getMySaleCandidates',
    onFailure: (outcome) =>
        SaleCandidatesResult(outcome: outcome, candidates: []),
    body: () async {
      final student = await _accounts.currentStudent(session);
      final candidates = await _listings.saleCandidates(
        session,
        student,
        listingId,
      );
      final unsold = await _listings.unsoldRule(session, student, listingId);
      return SaleCandidatesResult(
        outcome: successOutcome(),
        candidates: candidates,
        unsoldAllowed: unsold?.allowed,
        unsoldFrom: unsold?.from,
      );
    },
  );

  /// The caller's own listing's sale: what they said became of it, the buyer, and whether it is locked. A
  /// listing that does not exist and one that is not the caller's are refused in the same words.
  Future<ListingSaleResult> getMyListingSale(Session session, int listingId) =>
      guard(
        session,
        'getMyListingSale',
        onFailure: (outcome) => ListingSaleResult(outcome: outcome),
        body: () async {
          final student = await _accounts.currentStudent(session);
          return ListingSaleResult(
            outcome: successOutcome(),
            sale: await _listings.sale(session, student, listingId),
          );
        },
      );

  /// The caller's own taken-down listings that still exist (a listing is deleted 30 days after it is taken
  /// down), the latest taken down first, each with when it was taken down and its sale as getMyListingSale
  /// gives it: what the caller said became of it, the buyer, and whether it is locked. My listings shows these
  /// rows so a seller can say, or correct, who bought one later.
  Future<MyTakenDownListingsResult> listMyTakenDownListings(Session session) =>
      guard(
        session,
        'listMyTakenDownListings',
        onFailure: (outcome) =>
            MyTakenDownListingsResult(outcome: outcome, listings: []),
        body: () async {
          final student = await _accounts.currentStudent(session);
          return MyTakenDownListingsResult(
            outcome: successOutcome(),
            listings: await _listings.takenDownOfSeller(session, student),
          );
        },
      );

  /// Says, or corrects, who bought the caller's listing after it was taken down: sold_to_student with [buyerId]
  /// (one of getMySaleCandidates), sold_to_someone_else, or did_not_sell. An auction takes only its winner. The
  /// named student is asked to rate the seller; a student who is no longer the buyer loses the right and their
  /// ask. Refused (forbidden) for a listing that does not exist or is not the caller's (the same words), one still
  /// up, an auction's non-winner, and a sale its buyer has rated (locked); invalid_input names buyerId for a
  /// buyer who is not on the list or missing, or given with another outcome.
  Future<ListingSaleResult> setMyListingSale(
    Session session,
    int listingId,
    ListingSaleOutcome outcome, {
    int? buyerId,
  }) => guard(
    session,
    'setMyListingSale',
    onFailure: (refused) => ListingSaleResult(outcome: refused),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      return ListingSaleResult(
        outcome: successOutcome(),
        sale: await _listings.setSale(
          session,
          student,
          listingId,
          outcome,
          buyerId,
        ),
      );
    },
  );
}
