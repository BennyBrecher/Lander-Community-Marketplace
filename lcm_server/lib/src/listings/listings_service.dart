// The Listings module's rules: posting, reading, editing and unlisting items, the seller's word on who bought one,
// and what a chat needs to know about a listing (SDD table T-server, Listings and auctions). It owns listing, auction, bid and category.
// Search lives beside it in listing_search.dart. Bidding (placing a bid, closing, what a student sees of an
// auction) lives in auction_service.dart.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../accounts/majors_service.dart';
import '../admin/purge.dart';
import '../generated/protocol.dart';
import '../matching/embedding_store.dart';
import '../messaging/conversation_context.dart';
import '../notifications/notifications_service.dart';
import '../photos/photos_service.dart';
import '../ratings/ratings_service.dart';
import '../recommendations/recommendations_service.dart';
import '../requests/requests_service.dart';
import '../shared/guard.dart';
import '../shared/housekeeping.dart';
import '../shared/rule_failure.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_service.dart';
import '../shared/schema_extras.dart';
import 'auction_rules.dart';
import 'auction_service.dart';
import 'auction_words.dart';
import 'categories_service.dart';
import 'listing_rows.dart';

const maxTitleLength = 80;
const maxDescriptionLength = 2000;

/// By default an unlisted listing is deleted this long after it was unlisted (SDD 5.5). The value in force is
/// the Rules page's "Keeping an unlisted post" (settings/settings_registry.dart).
const unlistedRetention = Duration(days: 30);

/// What a caller of an unlisting does in its transaction: [listing] as it now is, and whether this call is what took
/// it off the board (changed false: it was off already).
typedef AfterUnlisting =
    Future<void> Function(Transaction tx, Listing listing, bool changed);

class ListingsService implements ConversationContextSource {
  const ListingsService();

  static const _accounts = AccountsService();
  static const _requests = RequestsService();
  static const _photos = PhotosService();
  static const _notifications = NotificationsService();
  static const _recommendations = RecommendationsService();
  static const _settings = SettingsService();
  static const _categories = CategoriesService();
  static const _majors = MajorsService();
  static const _ratings = RatingsService();
  static const _auctions = AuctionService();
  static const _purge = Purge();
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
      final created = await session.db.transaction((tx) async {
        await _majors.holdList(session, tx);
        final stored = await _requests.find(
          session,
          tx,
          studentId: seller.id!,
          operation: _createOperation,
          requestId: requestId,
        );
        if (stored != null) return CreateListingResult.fromJson(stored);
        // Judged after the replay lookup: a retry of a post that already went through gets its first answer, not
        // a refusal because its end time has come closer since.
        if (draft.saleFormat == SaleFormat.auction) {
          _checkAuctionRules(draft, AuctionClock.now(), checkWindow: true);
        }
        // After the replay lookup too: a major may have left the list since the first answer.
        final majors = await _majors.settleForListing(
          session,
          tx,
          checked.majors,
        );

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
            majors: majors,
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
              endsAt: wholeSecond(draft.auctionEndsAt!),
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
      // Committed: its meaning vector is made in the background, and a failure there never reaches the seller.
      final id = created.listingId;
      if (id != null) {
        EmbeddingKeeper.afterWrite(session, EmbeddingKind.listing, id);
      }
      return created;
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

    final majors = _checkMajors(draft.majors);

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
        // Whether the end time is a good one is judged in _checkAuctionRules, once the call knows whether it is
        // new.
        if (draft.auctionEndsAt == null) {
          throw RuleFailure.invalid('auctionEndsAt', endTimeRule);
        }
    }
    return _CheckedDraft(
      title: title,
      description: description,
      category: category,
      priceCents: priceCents,
      majors: majors,
    );
  }

  /// The names under "Useful for these majors", tidied: spaces around a name dropped, a name sent twice kept once, an
  /// empty name left out. Null when there is none, which is how a listing without majors is stored; [update] is what
  /// tells "none" from "not sent". Each name is held against the list of majors later, inside the transaction that
  /// saves it (accounts/majors_service.dart).
  List<String>? _checkMajors(List<String>? sent) {
    final names = {
      for (final name in sent ?? const <String>[])
        if (name.trim() case final clean when clean.isNotEmpty) clean,
    };
    for (final name in names) {
      if (name.length > maxMajorLength) {
        throw RuleFailure.invalid(
          'majors',
          'A major is at most $maxMajorLength characters.',
        );
      }
      // Characters no name has: control characters, and half of a two-part character. The column would take them as
      // JSON, but PostgreSQL cannot read them back as text, so one such listing would stop the recommended row of
      // its whole college (recommendations/interest_strategy.dart) and every rename of a major.
      if (name.runes.any((r) => r < 0x20 || (r >= 0xD800 && r <= 0xDFFF))) {
        throw RuleFailure.invalid('majors', MajorsService.pickFromTheList);
      }
    }
    return names.isEmpty ? null : names.toList();
  }

  /// The auction rules of a draft that passed [_check]: whole dollars within the form's limits and, with
  /// [checkWindow], an end between one hour and one week from [now], give or take [auctionWindowSlack].
  void _checkAuctionRules(
    ListingDraft draft,
    DateTime now, {
    required bool checkWindow,
  }) {
    final starting = draft.startingPriceCents!;
    if (starting % 100 != 0 || starting > maxStartingPriceCents) {
      throw RuleFailure.invalid('startingPriceCents', startingPriceRule);
    }
    final increment = draft.minIncrementCents!;
    if (increment % 100 != 0 || increment > maxMinIncrementCents) {
      throw RuleFailure.invalid('minIncrementCents', incrementRule);
    }
    if (!checkWindow) return;
    final ends = wholeSecond(draft.auctionEndsAt!);
    final earliest = now.add(shortestAuction).subtract(auctionWindowSlack);
    final latest = now.add(longestAuction).add(auctionWindowSlack);
    if (ends.isBefore(earliest) || ends.isAfter(latest)) {
      throw RuleFailure.invalid('auctionEndsAt', endTimeRule);
    }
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
    // An auction whose deadline has come is settled first, so a page opened the second it ends finds it closed
    // and the winner may rate at once.
    if (listing.saleFormat == SaleFormat.auction) {
      await _auctions.settledAuctionOf(session, listing.id!);
    }
    final isMine = listing.sellerId == viewer.id;
    // Veiled or not: a buyer rates the seller of a listing that was taken down.
    final sellerRating = await _ratings.sellerRatingStatus(
      session,
      viewer: viewer,
      listing: listing,
    );
    if (listing.status == ListingStatus.unbrowsable && !isMine) {
      return ListingResult(
        outcome: successOutcome(),
        unavailable: true,
        sellerRating: sellerRating,
        now: AuctionClock.now(),
      );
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
    // The page counts down from this clock, and the auction's view is judged by the same one.
    final now = AuctionClock.now();
    return ListingResult(
      outcome: successOutcome(),
      listing: await _detailOf(session, viewer, listing, now: now),
      unavailable: listing.status == ListingStatus.unbrowsable,
      sellerRating: sellerRating,
      now: now,
    );
  }

  /// [now] is the clock the answer carries, when the caller has read it; the auction's view is judged by it.
  Future<ListingDetail> _detailOf(
    Session session,
    Student viewer,
    Listing listing, {
    DateTime? now,
  }) async {
    final category = await Category.db.findById(session, listing.categoryId);
    final auction = await Auction.db.findFirstRow(
      session,
      where: (t) => t.listingId.equals(listing.id!),
    );
    final seller = (await _accounts.studentsById(session, {
      listing.sellerId,
    }))[listing.sellerId];
    final isMine = listing.sellerId == viewer.id;
    // Only its seller is told who took it down.
    final byStaff = isMine
        ? listing.status == ListingStatus.unbrowsable &&
              (await _notifications.takenDownByStaff(
                session,
                ownerId: listing.sellerId,
                subjectKind: NotificationSubjectKind.listing,
                subjectIds: {listing.id!},
              )).isNotEmpty
        : null;
    return ListingDetail(
      id: listing.id!,
      title: listing.title,
      description: listing.description,
      categorySlug: category?.slug ?? '',
      condition: listing.condition,
      saleFormat: listing.saleFormat,
      status: listing.status,
      priceCents: listing.priceCents,
      auction: auction == null
          ? null
          : await _auctions.viewOf(
              session,
              auction,
              listing,
              viewerId: viewer.id!,
              now: now ?? AuctionClock.now(),
            ),
      // Links to the photos need the Photos module's presigned URLs, which are not built yet.
      photoUrls: const [],
      sellerId: listing.sellerId,
      sellerUsername: seller?.username ?? '',
      sellerRatingSum: seller?.ratingSum ?? 0,
      sellerRatingCount: seller?.ratingCount ?? 0,
      isMine: isMine,
      unlistedAt: listing.unlistedAt,
      // The date the Rules page's number gave it when it was taken down, so the seller's count of days follows the
      // rule. Only a taken-down listing has one, and only its seller is sent a taken-down listing.
      deleteAfter: listing.deleteAfter,
      takenDownByStaff: byStaff,
      createdAt: listing.createdAt,
      updatedAt: listing.updatedAt,
      majors: listing.majors,
    );
  }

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
    final now = AuctionClock.now();
    return rows.map((row) => listingCardFromRow(row, now)).toList();
  }

  // ---------------------------------------------------------------------------------------------------------
  // Editing and unlisting
  // ---------------------------------------------------------------------------------------------------------

  /// Changes the seller's own listing. Once an auction has an accepted bid, its starting price, minimum
  /// increase, deadline and sale format are fixed, so a seller cannot rewrite the rules under the bidders
  /// (SDD 4.5, Editing and delisting). Once an auction has ended nothing about its listing changes: it is what
  /// the winner bought. The majors follow the title: they can change with bids. A draft without majors (null, what
  /// an app from before export F sends) leaves them as they are; an empty list takes them off.
  Future<ListingDetail> update(
    Session session,
    Student seller,
    int listingId,
    ListingDraft draft,
  ) async {
    final checked = await _check(session, draft);
    // An auction whose deadline has come is settled before this call takes its own locks.
    await _auctions.settledAuctionOf(session, listingId);
    final (updated, event) = await session.db.transaction((tx) async {
      await _majors.holdList(session, tx);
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
          tx: tx,
        );
      }
      // A listing may also keep a major that left the list after it was posted.
      final majors = draft.majors == null
          ? listing.majors
          : await _majors.settleForListing(
              session,
              tx,
              checked.majors,
              saved: listing.majors,
            );
      final auction = await Auction.db.findFirstRow(
        session,
        where: (t) => t.listingId.equals(listingId),
        transaction: tx,
        lockMode: LockMode.forUpdate,
      );
      final now = AuctionClock.now();
      if (auction != null) {
        _refuseIfJustEnded(auction, now);
        if (auction.status != AuctionStatus.open) {
          throw RuleFailure.forbidden(auctionEndedNoEdit);
        }
      }
      final hasBids = auction != null && auction.lastBidSeq > 0;
      // What the auction's watchers are told once this is saved.
      AuctionEvent? event;

      if (hasBids) {
        final rulesChanged =
            draft.saleFormat != SaleFormat.auction ||
            draft.startingPriceCents != auction.startingPriceCents ||
            draft.minIncrementCents != auction.minIncrementCents ||
            wholeSecond(draft.auctionEndsAt!) != wholeSecond(auction.endsAt);
        if (rulesChanged) {
          throw RuleFailure.forbidden(
            "An auction's price rules and deadline can't change after "
            'the first bid.',
          );
        }
      } else if (draft.saleFormat == SaleFormat.auction) {
        if (auction == null && listing.saleOutcome != null) {
          throw RuleFailure.forbidden(saleAlreadyRecorded);
        }
        final endsAt = wholeSecond(draft.auctionEndsAt!);
        // A deadline that stays is not judged again, so a typo can still be fixed in the last half hour.
        _checkAuctionRules(
          draft,
          now,
          checkWindow: auction == null || endsAt != wholeSecond(auction.endsAt),
        );
        final fresh = Auction(
          listingId: listingId,
          startingPriceCents: draft.startingPriceCents!,
          minIncrementCents: draft.minIncrementCents!,
          endsAt: endsAt,
        );
        if (auction == null) {
          await Auction.db.insertRow(session, fresh, transaction: tx);
        } else {
          final changed = await Auction.db.updateRow(
            session,
            auction.copyWith(
              startingPriceCents: fresh.startingPriceCents,
              minIncrementCents: fresh.minIncrementCents,
              endsAt: fresh.endsAt,
            ),
            transaction: tx,
          );
          if (changed.startingPriceCents != auction.startingPriceCents ||
              changed.minIncrementCents != auction.minIncrementCents ||
              !changed.endsAt.isAtSameMomentAs(auction.endsAt)) {
            event = _auctions.eventOf(changed, now);
          }
        }
      } else if (auction != null) {
        // The seller changed an auction nobody bid on into a fixed-price or free listing.
        await _notifications.removeAuctionFollows(session, tx, auction.id!);
        await Auction.db.deleteRow(session, auction, transaction: tx);
        event = _auctions.eventOf(
          auction.copyWith(status: AuctionStatus.canceled),
          now,
        );
      }

      await _photos.setListingPhotos(
        session,
        tx,
        ownerId: seller.id!,
        listingId: listingId,
        photoIds: draft.photoIds,
      );
      final saved = await Listing.db.updateRow(
        session,
        listing.copyWith(
          categoryId: checked.category.id!,
          title: checked.title,
          description: checked.description,
          condition: draft.condition,
          saleFormat: draft.saleFormat,
          priceCents: checked.priceCents,
          majors: majors,
          updatedAt: DateTime.now().toUtc(),
        ),
        transaction: tx,
      );
      return (saved, event);
    });
    if (event != null) await _publish(session, event);
    EmbeddingKeeper.afterWrite(session, EmbeddingKind.listing, listingId);
    return _detailOf(session, seller, updated);
  }

  /// Refuses a change to an [auction] still stored open whose deadline has come at [now]. Its close has not run yet
  /// and needs a transaction of its own, so the caller tries again a moment later.
  void _refuseIfJustEnded(Auction auction, DateTime now) {
    if (auction.status == AuctionStatus.open && !auctionOpenAt(auction, now)) {
      throw RuleFailure.temporary(auctionJustEnded);
    }
  }

  /// Tells an auction's watchers what was just saved. After the commit only.
  Future<void> _publish(Session session, AuctionEvent event) => afterCommit(
    session,
    'Publishing auction ${event.auctionId}',
    () => _auctions.publish(session, event),
  );

  /// Queues the push of one saved notice. After the commit only.
  Future<void> _queuePush(Session session, Notification notification) =>
      afterCommit(
        session,
        'Queueing a push for notice ${notification.id}',
        () => _notifications.queuePushIfWanted(session, notification),
      );

  /// The Delete control: the listing becomes unbrowsable at once and is deleted 30 days later by default (SDD 4.4,
  /// TB3; the Rules page can change the number).
  /// An auction with an accepted bid cannot be unlisted; one without bids is canceled and its followers told.
  /// Unlisting twice is harmless. With [saleOutcome], the seller also says who bought it, in the same
  /// transaction, as [setSale] does; a refused sale leaves the listing as it was.
  Future<void> delist(
    Session session,
    Student seller,
    int listingId, {
    ListingSaleOutcome? saleOutcome,
    int? buyerId,
  }) async {
    if (saleOutcome == null && buyerId != null) {
      throw RuleFailure.invalid('saleOutcome', 'Say what became of it.');
    }
    final asks = <Notification>[];
    await _delist(
      session,
      listingId,
      seller: seller,
      inSameTransaction: saleOutcome == null
          ? null
          : (tx, listing, _) async {
              final (_, ask) = await _applySale(
                session,
                tx,
                listing,
                saleOutcome,
                buyerId,
              );
              if (ask != null) asks.add(ask);
            },
    );
    for (final ask in asks) {
      await _queuePush(session, ask);
    }
  }

  /// The dashboard's take-down: the same unlisting, by a developer instead of the seller. The auction rule
  /// is unchanged. [inSameTransaction] runs after the listing is unlisted and before the commit, so the
  /// dashboard's audit line is saved with the change or not at all; its changed is false when the listing was
  /// already off the board, so that nobody is told twice. Returns the listing as it was found.
  Future<Listing> delistAsStaff(
    Session session,
    int listingId, {
    required AfterUnlisting inSameTransaction,
  }) async {
    late Listing found;
    await _delist(
      session,
      listingId,
      inSameTransaction: (tx, listing, changed) {
        found = listing;
        return inSameTransaction(tx, listing, changed);
      },
    );
    return found;
  }

  /// The staff cancel of an auction. [onlyCollegeId] is the caller's college for college staff, null for a
  /// developer. [sellerReason] is why, for the seller's own notice and nobody else's; null when the seller is not to
  /// read it. [inSameTransaction] runs after the cancel and before the commit: the audit line goes there.
  Future<Listing> cancelAuctionAsStaff(
    Session session,
    int listingId, {
    int? onlyCollegeId,
    String? sellerReason,
    required Future<void> Function(
      Transaction tx,
      Listing listing,
      Auction auction,
    )
    inSameTransaction,
  }) async {
    final retention = await _settings.days(
      session,
      SettingKeys.unlistedRetentionDays,
    );
    // An auction whose deadline has come is ended, never canceled.
    await _auctions.settledAuctionOf(session, listingId);
    final (unlisted, event, notices) = await session.db.transaction((tx) async {
      // The listing first, then its auction: the one lock order.
      final listing = await Listing.db.findById(
        session,
        listingId,
        transaction: tx,
        lockMode: LockMode.forUpdate,
      );
      if (listing == null ||
          (onlyCollegeId != null && listing.collegeId != onlyCollegeId)) {
        throw RuleFailure.forbidden();
      }
      final auction = await Auction.db.findFirstRow(
        session,
        where: (t) => t.listingId.equals(listingId),
        transaction: tx,
        lockMode: LockMode.forUpdate,
      );
      if (auction == null) throw RuleFailure.forbidden(notAnAuction);
      final now = AuctionClock.now();
      if (listing.status != ListingStatus.available ||
          auction.status != AuctionStatus.open) {
        throw RuleFailure.forbidden(auctionAlreadyEnded);
      }
      _refuseIfJustEnded(auction, now);

      // The leader stays as history; nobody won.
      final canceled = await Auction.db.updateRow(
        session,
        auction.copyWith(status: AuctionStatus.canceled, closedAt: now),
        columns: (t) => [t.status, t.closedAt],
        transaction: tx,
      );
      // Read after both locks, so no bid slips in between and goes untold.
      final bidders = await _auctions.bidderIds(session, tx, auction.id!);
      final notices = await _notifications.notifyAuctionCanceled(
        session,
        tx,
        auctionId: auction.id!,
        sellerId: listing.sellerId,
        bidderIds: bidders,
        tellSeller: true,
        sellerReason: sellerReason,
      );
      final unlisted = await _unlist(session, tx, listing, now, retention);
      await inSameTransaction(tx, unlisted, canceled);
      return (unlisted, _auctions.eventOf(canceled, now), notices);
    });
    await _publish(session, event);
    await afterCommit(
      session,
      'Queueing the pushes of canceled auction ${event.auctionId}',
      () => _notifications.queuePushesIfWanted(session, notices),
    );
    return unlisted;
  }

  /// Takes the locked [listing] off the board at [now]; it is deleted [retention] later.
  Future<Listing> _unlist(
    Session session,
    Transaction tx,
    Listing listing,
    DateTime now,
    Duration retention,
  ) => Listing.db.updateRow(
    session,
    listing.copyWith(
      status: ListingStatus.unbrowsable,
      unlistedAt: now,
      deleteAfter: now.add(retention),
      updatedAt: now,
    ),
    transaction: tx,
  );

  /// Puts an unlisted listing back on the board (dashboard only). An auction listing is not restored: its
  /// auction is over, closed or canceled, and does not reopen.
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
      throw RuleFailure.forbidden(unlistedAuctionStays);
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
    AfterUnlisting? inSameTransaction,
  }) async {
    final retention = await _settings.days(
      session,
      SettingKeys.unlistedRetentionDays,
    );
    // An auction whose deadline has come is settled before this call takes its own locks.
    await _auctions.settledAuctionOf(session, listingId);
    final (saved, event) = await session.db.transaction((tx) async {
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
        await inSameTransaction?.call(tx, listing, false);
        return (const <Notification>[], null);
      }

      var notifications = const <Notification>[];
      AuctionEvent? event;
      final auction = await Auction.db.findFirstRow(
        session,
        where: (t) => t.listingId.equals(listingId),
        transaction: tx,
        lockMode: LockMode.forUpdate,
      );
      final now = AuctionClock.now();
      if (auction != null && auction.status == AuctionStatus.open) {
        _refuseIfJustEnded(auction, now);
        if (auction.lastBidSeq > 0) {
          throw RuleFailure.forbidden(
            seller != null ? auctionHasBidsSeller : auctionHasBidsDashboard,
          );
        }
        final canceled = await Auction.db.updateRow(
          session,
          auction.copyWith(status: AuctionStatus.canceled, closedAt: now),
          columns: (t) => [t.status, t.closedAt],
          transaction: tx,
        );
        event = _auctions.eventOf(canceled, now);
        notifications = await _notifications.notifyAuctionCanceled(
          session,
          tx,
          auctionId: auction.id!,
          sellerId: listing.sellerId,
        );
      }
      final unlisted = await _unlist(session, tx, listing, now, retention);
      await inSameTransaction?.call(tx, unlisted, true);
      return (notifications, event);
    });
    if (event != null) await _publish(session, event);
    for (final notification in saved) {
      await _queuePush(session, notification);
    }
  }

  // ---------------------------------------------------------------------------------------------------------
  // The hourly clean-up (shared/housekeeper.dart)
  // ---------------------------------------------------------------------------------------------------------

  /// Deletes for good the taken-down listings whose delete_after has come, the longest overdue first, [limit] a
  /// call at most, and returns how many went (SDD 4.4, TB3; UC-4 steps 8 and 9). Everything of a listing goes with
  /// it (admin/purge.dart) except the chats about it: those stay with their messages, under a title that reads as
  /// no longer available. A rating of its seller, the audit log and the "Already on LCM?" records name a listing
  /// by number only and are not touched. The buyer's right to rate the seller ends here, because that right is
  /// asked of the listing's row.
  ///
  /// Each listing goes in a transaction of its own, so one that fails never stops the next. The list is read
  /// without a lock, so each listing is locked and asked about again before anything of it is deleted: a developer
  /// may have pressed Put back in between. With [countOnly] every lock, check and delete still happens and is then
  /// rolled back: nothing changes, and the answer is how many would go.
  Future<int> sweepUnlisted(
    Session session, {
    bool countOnly = false,
    int limit = 50,
  }) async {
    // Without the search table's trigger the listing's search row would refuse the delete.
    await SchemaExtras.ensure(session);
    final now = DateTime.now().toUtc();
    final due = await session.db.unsafeQuery(
      "SELECT id FROM listing WHERE status = 'unbrowsable' "
      'AND delete_after IS NOT NULL AND delete_after <= @now::timestamp '
      'ORDER BY delete_after, id LIMIT @limit',
      parameters: QueryParameters.named({
        'now': Housekeeping.sqlTime(now),
        'limit': limit,
      }),
    );
    var deleted = 0;
    for (final row in due) {
      final id = row[0] as int;
      try {
        // An auction whose deadline has come is closed first, in its own transaction: only one still open with
        // bids stands in the way of a delete. Closing changes rows, so a count leaves it out; a taken-down listing
        // has no open auction anyway (taking it down canceled or refused it).
        if (!countOnly) await _auctions.settledAuctionOf(session, id);
        final went = await Housekeeping.inTransaction(
          session,
          countOnly: countOnly,
          work: (tx) async {
            final listing = await Listing.db.findById(
              session,
              id,
              transaction: tx,
              lockMode: LockMode.forUpdate,
            );
            // Asked again now that nobody else can change it: still taken down, and still past its date.
            final deleteAfter = listing?.deleteAfter;
            if (listing == null ||
                listing.status != ListingStatus.unbrowsable ||
                deleteAfter == null ||
                deleteAfter.isAfter(now)) {
              return false;
            }
            // The listing first, then its auction: the one lock order.
            if (await _purge.listingsBlockedBy(session, tx, {id}) != null) {
              return false;
            }
            await _purge.listings(session, tx, {id}, keepChats: true);
            return true;
          },
        );
        if (went) deleted++;
      } catch (error) {
        Housekeeping.rowFailed('listing', id, error);
      }
    }
    return deleted;
  }

  // ---------------------------------------------------------------------------------------------------------
  // Who bought it (the seller's word, which gives a buyer the right to rate the seller; ratings_service.dart)
  // ---------------------------------------------------------------------------------------------------------

  /// Who the seller may name as the buyer of their listing: for a plain listing, every student who chatted
  /// with them about it where both wrote; for an auction, its winner once it closed with one.
  Future<List<SaleCandidate>> saleCandidates(
    Session session,
    Student seller,
    int listingId,
  ) async {
    // A seller who opens "Did it sell?" the second their auction ends must find it closed.
    await _auctions.settledAuctionOf(session, listingId);
    final listing = await _findOwn(session, seller, listingId);
    return _ratings.saleCandidates(
      session,
      listing,
      await _auctionOf(session, listing.id!),
    );
  }

  /// For a won auction: whether "did not sell" would be accepted now, and from when. Null for anything else.
  Future<({bool allowed, DateTime? from})?> unsoldRule(
    Session session,
    Student seller,
    int listingId,
  ) async {
    final listing = await _findOwn(session, seller, listingId);
    final auction = await _auctionOf(session, listing.id!);
    if (auction == null || !_wasWon(auction)) return null;
    if (await _ratings.winnerWroteSinceClose(session, null, listing, auction)) {
      return (allowed: false, from: null);
    }
    final from = _unsoldFrom(auction);
    return (
      allowed:
          !RatingsService.clock().toUtc().isBefore(from) &&
          !await _ratings.saleRated(session, null, listing, auction),
      from: from,
    );
  }

  /// True for an auction stored closed with a winner.
  static bool _wasWon(Auction auction) =>
      auction.status == AuctionStatus.closed && auction.winnerId != null;

  /// When the seller of a won auction may first say it did not sell: the winner has had three days to answer.
  static DateTime _unsoldFrom(Auction auction) =>
      auction.closedAt!.add(RatingsService.saleAskAfter);

  /// The seller's own listing's sale as they see it.
  Future<ListingSale> sale(
    Session session,
    Student seller,
    int listingId,
  ) async {
    // Settled first, as saleCandidates.
    await _auctions.settledAuctionOf(session, listingId);
    final listing = await _findOwn(session, seller, listingId);
    return _saleView(session, null, listing);
  }

  /// The seller's own taken-down listings that still exist (their delete_after is still ahead), the latest taken
  /// down first, each with when it was taken down and its sale as [sale] gives it.
  Future<List<MyTakenDownListing>> takenDownOfSeller(
    Session session,
    Student seller,
  ) async {
    await SchemaExtras.ensure(session);
    final rows = await session.db.unsafeQuery(
      "$listingCardSelect WHERE l.seller_id = @seller AND l.status = 'unbrowsable' "
      'AND (l.delete_after IS NULL OR l.delete_after > @now) '
      'ORDER BY l.unlisted_at DESC NULLS LAST, l.id DESC',
      parameters: QueryParameters.named({
        'seller': seller.id,
        'now': DateTime.now().toUtc(),
      }),
    );
    final now = AuctionClock.now();
    final cards = rows.map((row) => listingCardFromRow(row, now)).toList();
    if (cards.isEmpty) return const [];
    final listings = {
      for (final l in await Listing.db.find(
        session,
        where: (t) => t.id.inSet(<int>{for (final c in cards) c.id}),
      ))
        l.id!: l,
    };
    // One question for all of them, by the rule the listing's own page goes by ([_detailOf]).
    final byStaff = await _notifications.takenDownByStaff(
      session,
      ownerId: seller.id!,
      subjectKind: NotificationSubjectKind.listing,
      subjectIds: listings.keys.toSet(),
    );
    return [
      for (final card in cards)
        if (listings[card.id] case final listing?)
          MyTakenDownListing(
            listing: card,
            // A taken-down listing always has unlisted_at; its last change stands in should one ever lack it.
            takenDownAt: listing.unlistedAt ?? listing.updatedAt,
            sale: await _saleView(session, null, listing),
            deleteAfter: listing.deleteAfter,
            takenDownByStaff: byStaff.contains(listing.id),
          ),
    ];
  }

  /// The seller says, or corrects, who bought a listing they already took down: a student from
  /// [saleCandidates] ([buyerId], with sold_to_student), someone else, or nobody. Taking a listing down can say
  /// it at the same time ([delist]). Once the named buyer has rated the seller for this sale it is locked.
  Future<ListingSale> setSale(
    Session session,
    Student seller,
    int listingId,
    ListingSaleOutcome outcome,
    int? buyerId,
  ) async {
    // Settled first, as saleCandidates: the sale's rules go by the auction's stored status.
    await _auctions.settledAuctionOf(session, listingId);
    final (saved, ask) = await session.db.transaction((tx) async {
      final listing = await _lockOwn(session, tx, seller, listingId);
      if (listing.status == ListingStatus.available) {
        throw RuleFailure.forbidden(
          'Take the listing down first; then say who bought it.',
        );
      }
      final (updated, ask) = await _applySale(
        session,
        tx,
        listing,
        outcome,
        buyerId,
      );
      return (await _saleView(session, tx, updated), ask);
    });
    if (ask != null) await _queuePush(session, ask);
    return saved;
  }

  /// Records [outcome] (and [buyerId]) on [listing], which the caller has locked FOR UPDATE inside [tx] and
  /// checked is the seller's. Asks the newly named buyer to rate the seller, and takes the ask away from a
  /// student who is no longer the buyer. A won auction may also be marked as not sold, once the winner has had
  /// three days and has not answered; they are told, and lose the right to rate until it is changed back. Saying
  /// the same thing again changes nothing. Returns the listing as it now is and the notice, if one was saved, for
  /// pushing after the commit.
  Future<(Listing, Notification?)> _applySale(
    Session session,
    Transaction tx,
    Listing listing,
    ListingSaleOutcome outcome,
    int? buyerId,
  ) async {
    final toStudent = outcome == ListingSaleOutcome.sold_to_student;
    if (toStudent && buyerId == null) {
      throw RuleFailure.invalid('buyerId', 'Pick who bought it.');
    }
    if (!toStudent && buyerId != null) {
      throw RuleFailure.invalid(
        'buyerId',
        'Name a buyer only when it sold to a student here.',
      );
    }
    final auction = await _auctionOf(session, listing.id!, tx: tx);
    final wonUnsold =
        auction != null &&
        outcome == ListingSaleOutcome.did_not_sell &&
        _wasWon(auction);
    if (auction != null && !toStudent && !wonUnsold) {
      throw RuleFailure.forbidden(
        'An auction is sold to its winner: the only thing to say is that you '
        'handed it over to them.',
      );
    }
    int? viaPostId;
    if (toStudent) {
      final candidates = await _ratings.saleCandidateRoutes(
        session,
        listing,
        auction,
        tx: tx,
      );
      final picked = candidates.where((c) => c.studentId == buyerId);
      viaPostId = picked.firstOrNull?.viaPostId;
      // Met through a request: the chat of that request is where this buyer rates the seller, and if both students
      // deleted it the hourly clean-up may be deleting it at this moment. Its row is locked before the sale is
      // written, so the two take turns: the clean-up then finds the sale and leaves the chat, or the chat is gone
      // and this student can no longer be named.
      final chatGone =
          viaPostId != null &&
          !await _ratings.lockRequestChat(
            session,
            tx,
            listing,
            postId: viaPostId,
            buyerId: buyerId!,
          );
      if (picked.isEmpty || chatGone) {
        if (auction != null) {
          throw RuleFailure.forbidden(
            'Only the winner of a closed auction can be named as its buyer.',
          );
        }
        throw RuleFailure.invalid(
          'buyerId',
          'Pick a student who wrote with you about this listing.',
        );
      }
    }
    if (listing.saleOutcome == outcome &&
        listing.soldToId == buyerId &&
        listing.saleViaPostId == viaPostId) {
      return (listing, null);
    }
    // The winner of an auction may rate before the seller says anything, and "handed over to the winner" un-names
    // nobody ([buyerId] is the winner here, checked above), so their rating never refuses it.
    final toWinner = auction != null && toStudent;
    if (!toWinner && await _ratings.saleRated(session, tx, listing, auction)) {
      throw RuleFailure.forbidden(
        'Your buyer has rated you for this sale, so it can no longer be '
        'changed.',
      );
    }
    if (wonUnsold) {
      if (RatingsService.clock().toUtc().isBefore(_unsoldFrom(auction))) {
        throw RuleFailure.forbidden(unsoldTooEarly);
      }
      // A message being sent now is counted, or it waits until this is saved: never both.
      await _ratings.lockWinnerChats(session, tx, listing, auction);
      if (await _ratings.winnerWroteSinceClose(session, tx, listing, auction)) {
        throw RuleFailure.forbidden(unsoldWinnerAnswered);
      }
    }
    final earlierBuyer = listing.soldToId;
    if (earlierBuyer != null && earlierBuyer != buyerId) {
      await _ratings.withdrawSaleAsk(session, tx, earlierBuyer, listing.id!);
    }
    final updated = await Listing.db.updateRow(
      session,
      listing.copyWith(
        soldToId: buyerId,
        saleOutcome: outcome,
        saleMarkedAt: DateTime.now().toUtc(),
        saleViaPostId: viaPostId,
      ),
      columns: (t) => [
        t.soldToId,
        t.saleOutcome,
        t.saleMarkedAt,
        t.saleViaPostId,
      ],
      transaction: tx,
    );
    if (wonUnsold) {
      final told = await _ratings.endWinnerRight(
        session,
        tx,
        listing: updated,
        auction: auction,
      );
      return (updated, told);
    }
    if (auction != null &&
        _wasWon(auction) &&
        listing.saleOutcome == ListingSaleOutcome.did_not_sell) {
      // Changed back: a notice saying they can no longer rate would contradict the ask below.
      await _ratings.withdrawUnsoldNotice(session, tx, auction: auction);
    }
    final ask = buyerId == null || buyerId == earlierBuyer
        ? null
        : await _ratings.askSaleBuyer(
            session,
            tx,
            listing: updated,
            auction: auction,
            buyerId: buyerId,
          );
    return (updated, ask);
  }

  Future<ListingSale> _saleView(
    Session session,
    Transaction? tx,
    Listing listing,
  ) async {
    final buyerId = listing.soldToId;
    final buyer = buyerId == null
        ? null
        : await Student.db.findById(session, buyerId, transaction: tx);
    return ListingSale(
      listingId: listing.id!,
      outcome: listing.saleOutcome,
      buyerId: buyerId,
      buyerUsername: buyer?.username,
      markedAt: listing.saleMarkedAt,
      // Nothing said yet is never locked: an auction's winner may have rated first, and the seller can still say it
      // was handed over to them.
      locked:
          listing.saleOutcome != null &&
          await _ratings.saleRated(
            session,
            tx,
            listing,
            await _auctionOf(session, listing.id!, tx: tx),
          ),
    );
  }

  Future<Auction?> _auctionOf(
    Session session,
    int listingId, {
    Transaction? tx,
  }) => Auction.db.findFirstRow(
    session,
    where: (t) => t.listingId.equals(listingId),
    transaction: tx,
  );

  /// Reads one listing and checks that the caller sells it. A listing that does not exist reads the same.
  Future<Listing> _findOwn(
    Session session,
    Student seller,
    int listingId,
  ) async {
    final listing = await Listing.db.findById(session, listingId);
    if (listing == null || listing.sellerId != seller.id) {
      throw RuleFailure.forbidden();
    }
    return listing;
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

  /// For the Chats list of [buyerId]: of the chats through Looking For requests in [chats], each named by its request
  /// and its other student, the listing that other student sold to [buyerId] through that request (the seller named
  /// them, and [Listing.saleViaPostId] is that request). Keyed by that pair, because two students can each chat with
  /// the buyer through the same request and only the one who sold counts. A chat with no such sale is left out. When
  /// one request led to several sales by the same seller, the newest listing wins. The chat then offers the buyer
  /// "rate the seller" as a chat about the listing does.
  Future<Map<({int postId, int sellerId}), int>> salesThroughRequests(
    Session session, {
    required int buyerId,
    required Set<({int postId, int sellerId})> chats,
  }) async {
    if (chats.isEmpty) return const {};
    final rows = await Listing.db.find(
      session,
      where: (t) =>
          t.soldToId.equals(buyerId) &
          t.saleOutcome.equals(ListingSaleOutcome.sold_to_student) &
          t.saleViaPostId.inSet({for (final c in chats) c.postId}),
      orderBy: (t) => t.id,
    );
    return {
      for (final row in rows)
        if (chats.contains((
          postId: row.saleViaPostId!,
          sellerId: row.sellerId,
        )))
          (postId: row.saleViaPostId!, sellerId: row.sellerId): row.id!,
    };
  }

  /// The title of each auction's listing, for the notification list. Auctions missing, or whose listing is
  /// gone, are left out.
  Future<Map<int, String>> auctionTitles(
    Session session,
    Set<int> auctionIds,
  ) async {
    if (auctionIds.isEmpty) return const {};
    final auctions = await Auction.db.find(
      session,
      where: (t) => t.id.inSet(auctionIds),
    );
    final listings = await describe(session, {
      for (final auction in auctions) auction.listingId,
    });
    return {
      for (final auction in auctions)
        if (listings[auction.listingId] != null)
          auction.id!: listings[auction.listingId]!.title,
    };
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
    required this.majors,
  });

  final String title;
  final String description;
  final Category category;
  final int? priceCents;

  /// Null when none were sent or an empty list was.
  final List<String>? majors;
}
