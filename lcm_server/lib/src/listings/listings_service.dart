// The Listings module's rules: posting, reading, editing and unlisting items, and what a chat needs to know
// about a listing (SDD table T-server, Listings and auctions). It owns listing, auction, bid and category.
// Search lives beside it in listing_search.dart. Bidding (placeBid) is not built yet.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../messaging/conversation_context.dart';
import '../notifications/notifications_service.dart';
import '../photos/photos_service.dart';
import '../recommendations/recommendations_service.dart';
import '../requests/requests_service.dart';
import '../shared/rule_failure.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_service.dart';
import '../shared/schema_extras.dart';
import 'categories_service.dart';
import 'listing_rows.dart';

const maxTitleLength = 80;
const maxDescriptionLength = 2000;

/// By default an unlisted listing is deleted this long after it was unlisted (SDD 5.5). The value in force is
/// the Rules page's "Keeping an unlisted post" (settings/settings_registry.dart).
const unlistedRetention = Duration(days: 30);

class ListingsService implements ConversationContextSource {
  const ListingsService();

  static const _accounts = AccountsService();
  static const _requests = RequestsService();
  static const _photos = PhotosService();
  static const _notifications = NotificationsService();
  static const _recommendations = RecommendationsService();
  static const _settings = SettingsService();
  static const _categories = CategoriesService();
  static const _createOperation = 'createListing';

  /// The whole shared taxonomy, in home-page order. Retired categories are included and flagged: the app
  /// still needs their names for the posts filed under them, and offers them for nothing new.
  Future<List<CategoryView>> categories(Session session) async {
    await SchemaExtras.ensure(session);
    final rows = await Category.db.find(
      session,
      orderByList: (t) => [t.sortOrder.asc(), t.id.asc()],
    );
    final closed = CategoriesService.closedIds(rows);
    return [
      for (final row in rows)
        CategoryView(
          id: row.id!,
          parentId: row.parentId,
          kind: row.kind,
          slug: row.slug,
          name: row.name,
          sortOrder: row.sortOrder,
          freeOnly: row.freeOnly,
          retired: closed.contains(row.id),
        ),
    ];
  }

  // ---------------------------------------------------------------------------------------------------------
  // Posting
  // ---------------------------------------------------------------------------------------------------------

  /// Saves a new listing: the listing row, its auction row for an auction, and its photo links, in one
  /// transaction (SDD 5.4, Create a listing). A retry with the same request ID returns the first answer.
  Future<CreateListingResult> create(
    Session session,
    Student seller,
    ListingDraft draft,
    String requestId,
  ) async {
    _requests.checkRequestId(requestId);
    final checked = await _check(session, draft);
    await _categories.checkOffered(
      session,
      checked.category,
      field: 'categorySlug',
    );

    try {
      return await session.db.transaction((tx) async {
        final stored = await _requests.find(
          session,
          tx,
          studentId: seller.id!,
          operation: _createOperation,
          requestId: requestId,
        );
        if (stored != null) return CreateListingResult.fromJson(stored);

        final listing = await Listing.db.insertRow(
          session,
          Listing(
            collegeId: seller.collegeId,
            sellerId: seller.id!,
            categoryId: checked.category.id!,
            title: checked.title,
            description: checked.description,
            condition: draft.condition,
            saleFormat: draft.saleFormat,
            priceCents: checked.priceCents,
          ),
          transaction: tx,
        );
        if (draft.saleFormat == SaleFormat.auction) {
          await Auction.db.insertRow(
            session,
            Auction(
              listingId: listing.id!,
              startingPriceCents: draft.startingPriceCents!,
              minIncrementCents: draft.minIncrementCents!,
              endsAt: draft.auctionEndsAt!.toUtc(),
            ),
            transaction: tx,
          );
        }
        await _photos.setListingPhotos(
          session,
          tx,
          ownerId: seller.id!,
          listingId: listing.id!,
          photoIds: draft.photoIds,
        );

        final result = CreateListingResult(
          outcome: successOutcome(),
          listingId: listing.id,
        );
        await _requests.store(
          session,
          tx,
          studentId: seller.id!,
          operation: _createOperation,
          requestId: requestId,
          result: result.toJson(),
        );
        // The cover's thumbnail job is queued here, after the commit, once the image queue and worker exist.
        return result;
      });
    } on DatabaseException {
      // Two copies of the same request ran at once and the other one committed; answer with what it saved.
      final stored = await _requests.findCommitted(
        session,
        studentId: seller.id!,
        operation: _createOperation,
        requestId: requestId,
      );
      if (stored != null) return CreateListingResult.fromJson(stored);
      rethrow;
    }
  }

  /// The parts of a draft after the form rules passed.
  Future<_CheckedDraft> _check(Session session, ListingDraft draft) async {
    final title = draft.title.trim();
    if (title.isEmpty) {
      throw RuleFailure.invalid('title', 'Give the listing a title.');
    }
    if (title.length > maxTitleLength) {
      throw RuleFailure.invalid(
        'title',
        'A title is at most $maxTitleLength characters.',
      );
    }
    final description = draft.description.trim();
    if (description.length > maxDescriptionLength) {
      throw RuleFailure.invalid(
        'description',
        'A description is at most $maxDescriptionLength characters.',
      );
    }

    await SchemaExtras.ensure(session);
    final category = await Category.db.findFirstRow(
      session,
      where: (t) => t.slug.equals(draft.categorySlug),
    );
    if (category == null || category.kind != CategoryKind.item) {
      throw RuleFailure.invalid('categorySlug', 'Pick a category.');
    }
    if (category.freeOnly && draft.saleFormat != SaleFormat.free) {
      throw RuleFailure.invalid(
        'saleFormat',
        'Everything in ${category.name} is free.',
      );
    }

    int? priceCents;
    switch (draft.saleFormat) {
      case SaleFormat.fixed:
        final price = draft.priceCents;
        if (price == null || price <= 0) {
          throw RuleFailure.invalid('priceCents', 'Enter a price above zero.');
        }
        priceCents = price;
      case SaleFormat.free:
        if (draft.priceCents != null) {
          throw RuleFailure.invalid('priceCents', 'A free item has no price.');
        }
      case SaleFormat.auction:
        if (draft.priceCents != null) {
          throw RuleFailure.invalid(
            'priceCents',
            'An auction has a starting price, not a fixed price.',
          );
        }
        final starting = draft.startingPriceCents;
        if (starting == null || starting <= 0) {
          throw RuleFailure.invalid(
            'startingPriceCents',
            'Enter a starting price above zero.',
          );
        }
        final increment = draft.minIncrementCents;
        if (increment == null || increment <= 0) {
          throw RuleFailure.invalid(
            'minIncrementCents',
            'Enter a minimum increase above zero.',
          );
        }
        final endsAt = draft.auctionEndsAt;
        if (endsAt == null || !endsAt.isAfter(DateTime.now())) {
          throw RuleFailure.invalid(
            'auctionEndsAt',
            'Pick an end time in the future.',
          );
        }
    }
    return _CheckedDraft(
      title: title,
      description: description,
      category: category,
      priceCents: priceCents,
    );
  }

  // ---------------------------------------------------------------------------------------------------------
  // Reading
  // ---------------------------------------------------------------------------------------------------------

  /// One listing for its own page. Another college's listing does not exist as far as this student can tell.
  /// An unlisted listing is shown in full to its seller and veiled to everyone else.
  Future<ListingResult> detail(
    Session session,
    Student viewer,
    int listingId,
  ) async {
    final listing = await Listing.db.findById(session, listingId);
    if (listing == null || listing.collegeId != viewer.marketCollegeId) {
      throw RuleFailure.forbidden();
    }
    final isMine = listing.sellerId == viewer.id;
    if (listing.status == ListingStatus.unbrowsable && !isMine) {
      return ListingResult(outcome: successOutcome(), unavailable: true);
    }
    // A developer browsing another college leaves no trace in it: no view row, no interest points.
    if (!isMine && !viewer.isViewingAnotherCollege) {
      await _recommendations.recordView(
        session,
        studentId: viewer.id!,
        listingId: listing.id!,
        categoryId: listing.categoryId,
      );
    }
    return ListingResult(
      outcome: successOutcome(),
      listing: await _detailOf(session, viewer, listing),
      unavailable: listing.status == ListingStatus.unbrowsable,
    );
  }

  Future<ListingDetail> _detailOf(
    Session session,
    Student viewer,
    Listing listing,
  ) async {
    final category = await Category.db.findById(session, listing.categoryId);
    final auction = await Auction.db.findFirstRow(
      session,
      where: (t) => t.listingId.equals(listing.id!),
    );
    final seller = (await _accounts.studentsById(session, {
      listing.sellerId,
    }))[listing.sellerId];
    return ListingDetail(
      id: listing.id!,
      title: listing.title,
      description: listing.description,
      categorySlug: category?.slug ?? '',
      condition: listing.condition,
      saleFormat: listing.saleFormat,
      status: listing.status,
      priceCents: listing.priceCents,
      auction: auction == null ? null : _auctionView(auction, viewer.id!),
      // Links to the photos need the Photos module's presigned URLs, which are not built yet.
      photoUrls: const [],
      sellerId: listing.sellerId,
      sellerUsername: seller?.username ?? '',
      sellerRatingSum: seller?.ratingSum ?? 0,
      sellerRatingCount: seller?.ratingCount ?? 0,
      isMine: listing.sellerId == viewer.id,
      unlistedAt: listing.unlistedAt,
      createdAt: listing.createdAt,
      updatedAt: listing.updatedAt,
    );
  }

  AuctionView _auctionView(Auction auction, int viewerId) => AuctionView(
    id: auction.id!,
    startingPriceCents: auction.startingPriceCents,
    minIncrementCents: auction.minIncrementCents,
    endsAt: auction.endsAt,
    status: auction.status,
    currentBidCents: auction.currentBidCents,
    minimumNextBidCents: auction.currentBidCents == null
        ? auction.startingPriceCents
        : auction.currentBidCents! + auction.minIncrementCents,
    bidCount: auction.lastBidSeq,
    iAmLeading: auction.leaderId == viewerId,
  );

  /// The seller's own listings, available and unlisted alike, newest first.
  Future<List<ListingCard>> cardsOfSeller(
    Session session,
    Student seller,
  ) async {
    await SchemaExtras.ensure(session);
    final rows = await session.db.unsafeQuery(
      '$listingCardSelect WHERE l.seller_id = @seller '
      'ORDER BY l.created_at DESC, l.id DESC',
      parameters: QueryParameters.named({'seller': seller.id}),
    );
    return rows.map(listingCardFromRow).toList();
  }

  // ---------------------------------------------------------------------------------------------------------
  // Editing and unlisting
  // ---------------------------------------------------------------------------------------------------------

  /// Changes the seller's own listing. Once an auction has an accepted bid, its starting price, minimum
  /// increase, deadline and sale format are fixed, so a seller cannot rewrite the rules under the bidders
  /// (SDD 4.5, Editing and delisting).
  Future<ListingDetail> update(
    Session session,
    Student seller,
    int listingId,
    ListingDraft draft,
  ) async {
    final checked = await _check(session, draft);
    final updated = await session.db.transaction((tx) async {
      final listing = await _lockOwn(session, tx, seller, listingId);
      if (listing.status != ListingStatus.available) {
        throw RuleFailure.forbidden('This listing was unlisted.');
      }
      // A listing may stay in a category that was retired after it was posted; it may not move into one.
      if (checked.category.id != listing.categoryId) {
        await _categories.checkOffered(
          session,
          checked.category,
          field: 'categorySlug',
        );
      }
      final auction = await Auction.db.findFirstRow(
        session,
        where: (t) => t.listingId.equals(listingId),
        transaction: tx,
        lockMode: LockMode.forUpdate,
      );
      final hasBids = auction != null && auction.lastBidSeq > 0;

      if (hasBids) {
        final rulesChanged =
            draft.saleFormat != SaleFormat.auction ||
            draft.startingPriceCents != auction.startingPriceCents ||
            draft.minIncrementCents != auction.minIncrementCents ||
            draft.auctionEndsAt?.toUtc() != auction.endsAt.toUtc();
        if (rulesChanged) {
          throw RuleFailure.forbidden(
            "An auction's price rules and deadline can't change after "
            'the first bid.',
          );
        }
      } else if (draft.saleFormat == SaleFormat.auction) {
        final fresh = Auction(
          listingId: listingId,
          startingPriceCents: draft.startingPriceCents!,
          minIncrementCents: draft.minIncrementCents!,
          endsAt: draft.auctionEndsAt!.toUtc(),
        );
        if (auction == null) {
          await Auction.db.insertRow(session, fresh, transaction: tx);
        } else {
          await Auction.db.updateRow(
            session,
            auction.copyWith(
              startingPriceCents: fresh.startingPriceCents,
              minIncrementCents: fresh.minIncrementCents,
              endsAt: fresh.endsAt,
            ),
            transaction: tx,
          );
        }
      } else if (auction != null) {
        // The seller changed an auction nobody bid on into a fixed-price or free listing.
        await _notifications.removeAuctionFollows(session, tx, auction.id!);
        await Auction.db.deleteRow(session, auction, transaction: tx);
      }

      await _photos.setListingPhotos(
        session,
        tx,
        ownerId: seller.id!,
        listingId: listingId,
        photoIds: draft.photoIds,
      );
      return Listing.db.updateRow(
        session,
        listing.copyWith(
          categoryId: checked.category.id!,
          title: checked.title,
          description: checked.description,
          condition: draft.condition,
          saleFormat: draft.saleFormat,
          priceCents: checked.priceCents,
          updatedAt: DateTime.now().toUtc(),
        ),
        transaction: tx,
      );
    });
    return _detailOf(session, seller, updated);
  }

  /// The Delete control: the listing becomes unbrowsable at once and is deleted 30 days later by default (SDD 4.4,
  /// TB3; the Rules page can change the number).
  /// An auction with an accepted bid cannot be unlisted; one without bids is canceled and its followers told.
  /// Unlisting twice is harmless. Returns the notifications that were saved, for pushing after the commit.
  Future<void> delist(Session session, Student seller, int listingId) =>
      _delist(session, listingId, seller: seller);

  /// The dashboard's take-down: the same unlisting, by a developer instead of the seller. The auction rule
  /// is unchanged. [inSameTransaction] runs after the listing is unlisted and before the commit, so the
  /// dashboard's audit line is saved with the change or not at all. Returns the listing as it was found.
  Future<Listing> delistAsStaff(
    Session session,
    int listingId, {
    required Future<void> Function(Transaction tx, Listing listing)
    inSameTransaction,
  }) async {
    late Listing found;
    await _delist(
      session,
      listingId,
      inSameTransaction: (tx, listing) {
        found = listing;
        return inSameTransaction(tx, listing);
      },
    );
    return found;
  }

  /// Puts an unlisted listing back on the board (dashboard only). An auction listing is not restored: its
  /// auction was canceled when it was unlisted, and a canceled auction does not reopen.
  Future<Listing> restoreAsStaff(
    Session session,
    int listingId, {
    required Future<void> Function(Transaction tx, Listing listing)
    inSameTransaction,
  }) => session.db.transaction((tx) async {
    final listing = await Listing.db.findById(
      session,
      listingId,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    if (listing == null) throw RuleFailure.forbidden();
    if (listing.status == ListingStatus.available) return listing;
    if (listing.saleFormat == SaleFormat.auction) {
      throw RuleFailure.forbidden(
        'An unlisted auction cannot be restored: its auction was canceled. '
        'The seller can post it again.',
      );
    }
    final restored = await Listing.db.updateRow(
      session,
      listing.copyWith(
        status: ListingStatus.available,
        unlistedAt: null,
        deleteAfter: null,
        updatedAt: DateTime.now().toUtc(),
      ),
      columns: (t) => [t.status, t.unlistedAt, t.deleteAfter, t.updatedAt],
      transaction: tx,
    );
    await inSameTransaction(tx, restored);
    return restored;
  });

  /// Unlists one listing. With [seller], only their own (the student's Delete); without, any (the dashboard).
  Future<void> _delist(
    Session session,
    int listingId, {
    Student? seller,
    Future<void> Function(Transaction tx, Listing listing)? inSameTransaction,
  }) async {
    final retention = await _settings.days(
      session,
      SettingKeys.unlistedRetentionDays,
    );
    final saved = await session.db.transaction((tx) async {
      final Listing listing;
      if (seller != null) {
        listing = await _lockOwn(session, tx, seller, listingId);
      } else {
        final found = await Listing.db.findById(
          session,
          listingId,
          transaction: tx,
          lockMode: LockMode.forUpdate,
        );
        if (found == null) throw RuleFailure.forbidden();
        listing = found;
      }
      if (listing.status == ListingStatus.unbrowsable) {
        await inSameTransaction?.call(tx, listing);
        return const <Notification>[];
      }

      var notifications = const <Notification>[];
      final auction = await Auction.db.findFirstRow(
        session,
        where: (t) => t.listingId.equals(listingId),
        transaction: tx,
        lockMode: LockMode.forUpdate,
      );
      final now = DateTime.now().toUtc();
      if (auction != null && auction.status == AuctionStatus.open) {
        if (auction.lastBidSeq > 0) {
          throw RuleFailure.forbidden(
            "An auction with a bid can't be unlisted.",
          );
        }
        await Auction.db.updateRow(
          session,
          auction.copyWith(status: AuctionStatus.canceled, closedAt: now),
          transaction: tx,
        );
        notifications = await _notifications.notifyAuctionCanceled(
          session,
          tx,
          auctionId: auction.id!,
          sellerId: listing.sellerId,
        );
      }
      final unlisted = await Listing.db.updateRow(
        session,
        listing.copyWith(
          status: ListingStatus.unbrowsable,
          unlistedAt: now,
          deleteAfter: now.add(retention),
          updatedAt: now,
        ),
        transaction: tx,
      );
      await inSameTransaction?.call(tx, unlisted);
      return notifications;
    });
    for (final notification in saved) {
      await _notifications.queuePushIfWanted(session, notification);
    }
  }

  /// Locks one listing for the rest of the transaction and checks that the caller sells it.
  Future<Listing> _lockOwn(
    Session session,
    Transaction tx,
    Student seller,
    int listingId,
  ) async {
    final listing = await Listing.db.findById(
      session,
      listingId,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    if (listing == null || listing.sellerId != seller.id) {
      throw RuleFailure.forbidden();
    }
    return listing;
  }

  // ---------------------------------------------------------------------------------------------------------
  // What a chat needs to know about a listing (ConversationContextSource)
  // ---------------------------------------------------------------------------------------------------------

  @override
  Future<ConversationContext?> lock(
    Session session,
    Transaction tx,
    int id,
  ) async {
    final listing = await Listing.db.findById(
      session,
      id,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    return listing == null ? null : _contextOf(listing);
  }

  @override
  Future<Map<int, ConversationContext>> describe(
    Session session,
    Set<int> ids,
  ) async {
    if (ids.isEmpty) return const {};
    final rows = await Listing.db.find(session, where: (t) => t.id.inSet(ids));
    return {for (final row in rows) row.id!: _contextOf(row)};
  }

  ConversationContext _contextOf(Listing listing) => ConversationContext(
    ownerId: listing.sellerId,
    collegeId: listing.collegeId,
    available: listing.status == ListingStatus.available,
    title: listing.title,
    interestCategoryId: listing.categoryId,
  );
}

class _CheckedDraft {
  const _CheckedDraft({
    required this.title,
    required this.description,
    required this.category,
    required this.priceCents,
  });

  final String title;
  final String description;
  final Category category;
  final int? priceCents;
}
