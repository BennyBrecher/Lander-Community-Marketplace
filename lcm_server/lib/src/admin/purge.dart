// Deleting a student, a listing, a service or a Looking For post, together with everything that hangs on it
// (developer dashboard).
//
// LCM's tables point at each other with foreign keys that refuse to orphan a row: PostgreSQL will not delete
// a student who still has a listing, or a listing that still has an auction. So a delete has to walk the
// tables in order, children before parents. This file is that order, written once. The first time it was
// done on the live database it was twelve statements typed by hand; this is the same walk, covering every
// table, as one call.
//
// Every method here runs inside the caller's transaction and returns how many rows of each kind went. The
// caller commits or rolls back. A preview is the same call with a rollback at the end, so the preview and the
// real delete can never disagree, and a foreign key that this file forgot would fail the preview first.
//
// Policy, stated once:
// - A conversation is deleted for BOTH sides when either side is deleted, with its messages. A thread with
//   half its messages gone would not make sense to the student who stays.
// - The hourly clean-up (shared/housekeeper.dart) deletes a listing or a service 30 days after it was taken
//   down and KEEPS the chats about it, with their messages and the notices about those chats (keepChats; SDD
//   T-retention row 1, UC-4 step 9): each student still has what was said, under a title that reads as no longer
//   available. A developer's own Delete takes the chats too, as it always has.
// - A chat by itself goes only through [Purge.conversations]: the clean-up's door for a chat both students
//   deleted, once nothing rests on it any more (messaging/messaging_service.dart, sweepDeletedByBoth).
// - Old hefker meals go through [Purge.oldMeals], 30 days after their release time. The chats LCM opened for
//   them stay.
// - A student who has bid on someone else's auction is not deleted (see [studentsBlockedBy]): removing their
//   bids would rewrite another student's auction. Their account is closed instead.
// - An auction still stored open that has bids is never deleted, with its listing or with its seller (see
//   [listingsBlockedBy]): its bidders would never learn what became of it. Cancel it first. A closed or canceled
//   auction blocks nothing.
// - Photo rows are deleted here; the files in the photo bucket are removed by the Photos module's sweep,
//   which is not built yet. No photo row can exist until it is, so nothing is left behind today. A service's
//   poster photo goes with the service.
// - Bookmarks can point at listings and services only; a Looking For post has none to remove.
// - A deleted listing's, service's or post's meaning vector (the embedding table) goes with it, and so do the
//   match alerts (match_alert) about it; a deleted student's match alerts go with the student.
// - A student's "Already on LCM?" records (answer_check) go with the student; a deleted post's record stays with
//   its student and forgets the post.
// - Ratings: a deleted student's ratings of others stay, with the rater emptied, because the stars still count;
//   ratings about them go, and so do a deleted service's ratings. A rating names its post, chat, auction or
//   listing by id only, so deleting one of those leaves the rating alone.
// - A listing a deleted student bought stays, with "sold to" emptied; what the seller said became of it stays.
// - Hefker meals: the meals a deleted student GAVE go with them, with the chats about them and the notices that
//   name them. A meal a deleted student CLAIMED from someone else stays with its giver and forgets the claimer
//   (it is up for a claim again if its release time is still ahead); the chat about it goes, as every chat of a
//   deleted student does.
import 'package:serverpod/serverpod.dart' hide Message;

import '../generated/protocol.dart';
import '../listings/auction_words.dart';

class Purge {
  const Purge();

  /// The names [oldMeals] counts the rows of the three meal tables under: meals given, asks and trade posts.
  static const mealRowKinds = {'meals', 'meal asks', 'meal trades'};

  /// Why these students cannot be deleted, as one plain sentence, or null when they can.
  Future<String?> studentsBlockedBy(
    Session session,
    Transaction tx,
    Set<int> studentIds,
  ) async {
    if (studentIds.isEmpty) return null;
    final ownListings = await _ids<Listing>(
      await Listing.db.find(
        session,
        where: (t) => t.sellerId.inSet(studentIds),
        transaction: tx,
      ),
    );
    if (await listingsBlockedBy(session, tx, ownListings) != null) {
      return studentHasOpenAuction;
    }
    final ownAuctions = ownListings.isEmpty
        ? <int>{}
        : await _ids<Auction>(
            await Auction.db.find(
              session,
              where: (t) => t.listingId.inSet(ownListings),
              transaction: tx,
            ),
          );
    final foreignBids = await Bid.db.count(
      session,
      where: (t) => ownAuctions.isEmpty
          ? t.bidderId.inSet(studentIds)
          : t.bidderId.inSet(studentIds) & t.auctionId.notInSet(ownAuctions),
      transaction: tx,
    );
    if (foreignBids > 0) {
      return 'This student has bid on another student\'s auction. Deleting '
          'them would rewrite that auction, so close the account instead.';
    }
    final foreignLeads = await Auction.db.count(
      session,
      where: (t) {
        final involved =
            t.leaderId.inSet(studentIds) | t.winnerId.inSet(studentIds);
        return ownAuctions.isEmpty
            ? involved
            : involved & t.id.notInSet(ownAuctions);
      },
      transaction: tx,
    );
    if (foreignLeads > 0) {
      return 'This student is leading or has won another student\'s '
          'auction, so close the account instead.';
    }
    return null;
  }

  /// Why these listings cannot be deleted, as one plain sentence, or null when they can. Locks the listings, then
  /// their auctions, each in id order.
  Future<String?> listingsBlockedBy(
    Session session,
    Transaction tx,
    Set<int> listingIds,
  ) async {
    if (listingIds.isEmpty) return null;
    await Listing.db.find(
      session,
      where: (t) => t.id.inSet(listingIds),
      orderBy: (t) => t.id,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    final auctions = await Auction.db.find(
      session,
      where: (t) => t.listingId.inSet(listingIds),
      orderBy: (t) => t.id,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    final open = auctions.any(
      (a) => a.status == AuctionStatus.open && a.lastBidSeq > 0,
    );
    return open ? openAuctionHasBids : null;
  }

  /// Deletes [studentIds] and everything that belongs to them. Call [studentsBlockedBy] first.
  Future<List<PurgeCount>> students(
    Session session,
    Transaction tx,
    Set<int> studentIds,
  ) async {
    final counts = _Counts();
    if (studentIds.isEmpty) return counts.list;

    // 1. What they posted: listings, services, Looking For posts. Each takes its own children with it.
    final listings = await _ids<Listing>(
      await Listing.db.find(
        session,
        where: (t) => t.sellerId.inSet(studentIds),
        transaction: tx,
      ),
    );
    await _listings(session, tx, listings, counts);

    final services = await _ids<Service>(
      await Service.db.find(
        session,
        where: (t) => t.ownerId.inSet(studentIds),
        transaction: tx,
      ),
    );
    await _services(session, tx, services, counts);

    final posts = await _ids<LookingForPost>(
      await LookingForPost.db.find(
        session,
        where: (t) => t.requesterId.inSet(studentIds),
        transaction: tx,
      ),
    );
    await _lookingForPosts(session, tx, posts, counts);

    final meals = await _ids<MealOffer>(
      await MealOffer.db.find(
        session,
        where: (t) => t.giverId.inSet(studentIds),
        transaction: tx,
      ),
    );
    await _mealOffers(session, tx, meals, counts);
    // The other half of a trade they were in went back to its owner: taken back, no longer paired. (It must not
    // turn into an open meal below.)
    await session.db.unsafeExecute(
      "UPDATE meal_offer SET status = CASE WHEN status = 'claimed' "
      "THEN 'withdrawn' ELSE status END, paired_offer_id = NULL "
      'WHERE claimer_id = ANY(@students::bigint[]) '
      'AND paired_offer_id IS NOT NULL',
      parameters: QueryParameters.named({'students': studentIds.toList()}),
      transaction: tx,
    );
    // The meals they claimed from other students forget them, and are open again unless over.
    await session.db.unsafeExecute(
      'UPDATE meal_offer SET claimer_id = NULL, claimed_at = NULL, '
      'conversation_id = NULL, '
      "status = CASE WHEN status = 'claimed' THEN 'open' ELSE status END "
      'WHERE claimer_id = ANY(@students::bigint[])',
      parameters: QueryParameters.named({'students': studentIds.toList()}),
      transaction: tx,
    );
    // Their asks and trade posts go; a post of someone else's that was paired with them is gone too, since its
    // meal went back.
    counts.add(
      'meal asks',
      await MealAsk.db.deleteWhere(
        session,
        where: (t) => t.askerId.inSet(studentIds),
        transaction: tx,
      ),
    );
    await session.db.unsafeExecute(
      'UPDATE meal_trade SET partner_id = NULL, '
      "status = CASE WHEN status = 'paired' THEN 'deleted' ELSE status END "
      'WHERE partner_id = ANY(@students::bigint[])',
      parameters: QueryParameters.named({'students': studentIds.toList()}),
      transaction: tx,
    );
    counts.add(
      'meal trades',
      await MealTrade.db.deleteWhere(
        session,
        where: (t) => t.ownerId.inSet(studentIds),
        transaction: tx,
      ),
    );

    // 2. Every conversation they took part in, for both sides.
    final conversations = (await ConversationParticipant.db.find(
      session,
      where: (t) => t.studentId.inSet(studentIds),
      transaction: tx,
    )).map((p) => p.conversationId).toSet();
    await _conversations(session, tx, conversations, counts);

    // 3. Their traces on other students' things. Each line is a table that points at student.
    counts.add(
      'bounty claims',
      await BountyClaim.db.deleteWhere(
        session,
        where: (t) => t.claimantId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'match alerts',
      await MatchAlert.db.deleteWhere(
        session,
        where: (t) => t.recipientId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'notifications',
      await Notification.db.deleteWhere(
        session,
        where: (t) =>
            t.recipientId.inSet(studentIds) | t.actorId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'ratings',
      await Rating.db.deleteWhere(
        session,
        where: (t) => t.ratedStudentId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'agent bid requests',
      await BidRequest.db.deleteWhere(
        session,
        where: (t) => t.studentId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'agent bid limits',
      await AuctionBidGrant.db.deleteWhere(
        session,
        where: (t) => t.studentId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'agent audit lines',
      await AgentAudit.db.deleteWhere(
        session,
        where: (t) => t.studentId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'agent connections',
      await AgentConnection.db.deleteWhere(
        session,
        where: (t) => t.studentId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'auction follows',
      await AuctionFollow.db.deleteWhere(
        session,
        where: (t) => t.studentId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'listing views',
      await ListingView.db.deleteWhere(
        session,
        where: (t) => t.studentId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'service views',
      await ServiceView.db.deleteWhere(
        session,
        where: (t) => t.studentId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'request views',
      await LookingForView.db.deleteWhere(
        session,
        where: (t) => t.studentId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'answer checks',
      await AnswerCheck.db.deleteWhere(
        session,
        where: (t) => t.studentId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'bookmarks',
      await Bookmark.db.deleteWhere(
        session,
        where: (t) => t.studentId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'interest scores',
      await UserCategoryInterest.db.deleteWhere(
        session,
        where: (t) => t.studentId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'request records',
      await IdempotencyRecord.db.deleteWhere(
        session,
        where: (t) => t.studentId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'notification settings',
      await NotificationSetting.db.deleteWhere(
        session,
        where: (t) => t.studentId.inSet(studentIds),
        transaction: tx,
      ),
    );
    counts.add(
      'push subscriptions',
      await PushSubscription.db.deleteWhere(
        session,
        where: (t) => t.studentId.inSet(studentIds),
        transaction: tx,
      ),
    );

    // 4. Marks they left on rows that stay: who reviewed a service, who helped with a request, who bought a
    //    listing, who last changed a rule on the Rules page, and who wrote, reported or removed a rating.
    await Service.db.updateWhere(
      session,
      columnValues: (t) => [t.reviewedBy(null)],
      where: (t) => t.reviewedBy.inSet(studentIds),
      transaction: tx,
      noReturn: true,
    );
    await LookingForPost.db.updateWhere(
      session,
      columnValues: (t) => [t.settledClaimantId(null)],
      where: (t) => t.settledClaimantId.inSet(studentIds),
      transaction: tx,
      noReturn: true,
    );
    await Listing.db.updateWhere(
      session,
      columnValues: (t) => [t.soldToId(null), t.saleViaPostId(null)],
      where: (t) => t.soldToId.inSet(studentIds),
      transaction: tx,
      noReturn: true,
    );
    await Setting.db.updateWhere(
      session,
      columnValues: (t) => [t.updatedBy(null)],
      where: (t) => t.updatedBy.inSet(studentIds),
      transaction: tx,
      noReturn: true,
    );
    await Rating.db.updateWhere(
      session,
      columnValues: (t) => [t.raterId(null)],
      where: (t) => t.raterId.inSet(studentIds),
      transaction: tx,
      noReturn: true,
    );
    await Rating.db.updateWhere(
      session,
      columnValues: (t) => [t.reportedBy(null)],
      where: (t) => t.reportedBy.inSet(studentIds),
      transaction: tx,
      noReturn: true,
    );
    await Rating.db.updateWhere(
      session,
      columnValues: (t) => [t.removedBy(null)],
      where: (t) => t.removedBy.inSet(studentIds),
      transaction: tx,
      noReturn: true,
    );

    // 5. Their photos. A profile picture is pointed at by the student row, so that pointer goes first.
    await Student.db.updateWhere(
      session,
      columnValues: (t) => [t.avatarPhotoId(null)],
      where: (t) => t.id.inSet(studentIds) & t.avatarPhotoId.notEquals(null),
      transaction: tx,
      noReturn: true,
    );
    counts.add(
      'photos',
      await Photo.db.deleteWhere(
        session,
        where: (t) => t.ownerId.inSet(studentIds),
        transaction: tx,
      ),
    );

    // 6. The students themselves, last: by now nothing points at them.
    counts.add(
      'students',
      await Student.db.deleteWhere(
        session,
        where: (t) => t.id.inSet(studentIds),
        transaction: tx,
      ),
    );
    return counts.list;
  }

  /// Deletes [listingIds] and everything that belongs to them. With [keepChats] the chats about them stay, with
  /// their messages and the notices about those chats: the hourly clean-up's delete (see the policy above).
  Future<List<PurgeCount>> listings(
    Session session,
    Transaction tx,
    Set<int> listingIds, {
    bool keepChats = false,
  }) async {
    final counts = _Counts();
    await _listings(session, tx, listingIds, counts, keepChats: keepChats);
    return counts.list;
  }

  /// Deletes [serviceIds] and everything that belongs to them. [keepChats] as for [listings].
  Future<List<PurgeCount>> services(
    Session session,
    Transaction tx,
    Set<int> serviceIds, {
    bool keepChats = false,
  }) async {
    final counts = _Counts();
    await _services(session, tx, serviceIds, counts, keepChats: keepChats);
    return counts.list;
  }

  /// Deletes the chats [conversationIds] for both students: the claims their messages made, the notices about
  /// them, their messages and memberships, then the chats. Nothing else goes: the listing, service, post or meal
  /// a chat is about is not touched. The caller decides that these chats may go, and holds the row of the thing
  /// each is about if it locks that at all; the chats' own rows are locked here ([lockConversations]).
  Future<List<PurgeCount>> conversations(
    Session session,
    Transaction tx,
    Set<int> conversationIds,
  ) async {
    final counts = _Counts();
    await _conversations(session, tx, conversationIds, counts);
    return counts.list;
  }

  /// Deletes every hefker meal, ask for a meal and trade post whose release time is before [before], whatever
  /// its status, and the notices about those meals. One moment for all three tables, because the two meals of a
  /// trade and the posts they came from share one release time and must go together.
  ///
  /// A notice names a meal by number with no link, so the notices are matched here, and only against the ids of
  /// the meal_offer rows that go. An ask and a trade post have number series of their own: matching their ids
  /// would delete the notices about other students' newer meals. The chats LCM opened for these meals stay, with
  /// their notices; the menu (meal_dish) is never touched.
  ///
  /// Of the kinds it counts, [mealRowKinds] are the rows of the three meal tables.
  Future<List<PurgeCount>> oldMeals(
    Session session,
    Transaction tx, {
    required DateTime before,
  }) async {
    final counts = _Counts();
    // Locked in id order, so the rows deleted below are these rows and no others.
    final meals = await _ids<MealOffer>(
      await MealOffer.db.find(
        session,
        where: (t) => t.releaseAt < before,
        orderBy: (t) => t.id,
        transaction: tx,
        lockMode: LockMode.forUpdate,
      ),
    );
    if (meals.isNotEmpty) {
      counts.add(
        'notifications',
        await Notification.db.deleteWhere(
          session,
          where: (t) =>
              t.subjectKind.equals(NotificationSubjectKind.meal) &
              t.subjectId.inSet(meals),
          transaction: tx,
        ),
      );
      counts.add(
        'meals',
        await MealOffer.db.deleteWhere(
          session,
          where: (t) => t.id.inSet(meals),
          transaction: tx,
        ),
      );
    }
    counts.add(
      'meal asks',
      await MealAsk.db.deleteWhere(
        session,
        where: (t) => t.releaseAt < before,
        transaction: tx,
      ),
    );
    counts.add(
      'meal trades',
      await MealTrade.db.deleteWhere(
        session,
        where: (t) => t.releaseAt < before,
        transaction: tx,
      ),
    );
    return counts.list;
  }

  /// Deletes the Looking For posts [postIds] and everything that belongs to them.
  Future<List<PurgeCount>> lookingForPosts(
    Session session,
    Transaction tx,
    Set<int> postIds,
  ) async {
    final counts = _Counts();
    await _lookingForPosts(session, tx, postIds, counts);
    return counts.list;
  }

  Future<void> _listings(
    Session session,
    Transaction tx,
    Set<int> listingIds,
    _Counts counts, {
    bool keepChats = false,
  }) async {
    if (listingIds.isEmpty) return;

    final auctions = await _ids<Auction>(
      await Auction.db.find(
        session,
        where: (t) => t.listingId.inSet(listingIds),
        transaction: tx,
      ),
    );
    if (auctions.isNotEmpty) {
      // A bid request can point at the bid it became, so requests go before bids.
      counts.add(
        'agent bid requests',
        await BidRequest.db.deleteWhere(
          session,
          where: (t) => t.auctionId.inSet(auctions),
          transaction: tx,
        ),
      );
      counts.add(
        'agent bid limits',
        await AuctionBidGrant.db.deleteWhere(
          session,
          where: (t) => t.auctionId.inSet(auctions),
          transaction: tx,
        ),
      );
      counts.add(
        'auction follows',
        await AuctionFollow.db.deleteWhere(
          session,
          where: (t) => t.auctionId.inSet(auctions),
          transaction: tx,
        ),
      );
      counts.add(
        'bids',
        await Bid.db.deleteWhere(
          session,
          where: (t) => t.auctionId.inSet(auctions),
          transaction: tx,
        ),
      );
      counts.add(
        'notifications',
        await Notification.db.deleteWhere(
          session,
          where: (t) =>
              t.subjectKind.equals(NotificationSubjectKind.auction) &
              t.subjectId.inSet(auctions),
          transaction: tx,
        ),
      );
      counts.add(
        'auctions',
        await Auction.db.deleteWhere(
          session,
          where: (t) => t.id.inSet(auctions),
          transaction: tx,
        ),
      );
    }

    // A chat names its listing by number with no link, so a kept chat holds nothing up.
    if (!keepChats) {
      final conversations = await _ids<Conversation>(
        await Conversation.db.find(
          session,
          where: (t) =>
              t.contextKind.equals(ConversationContextKind.listing) &
              t.contextId.inSet(listingIds),
          transaction: tx,
        ),
      );
      await _conversations(session, tx, conversations, counts);
    }

    counts.add(
      'listing views',
      await ListingView.db.deleteWhere(
        session,
        where: (t) => t.listingId.inSet(listingIds),
        transaction: tx,
      ),
    );
    counts.add(
      'bookmarks',
      await Bookmark.db.deleteWhere(
        session,
        where: (t) =>
            t.targetKind.equals(BookmarkTargetKind.listing) &
            t.targetId.inSet(listingIds),
        transaction: tx,
      ),
    );
    counts.add(
      'notifications',
      await Notification.db.deleteWhere(
        session,
        where: (t) =>
            t.subjectKind.equals(NotificationSubjectKind.listing) &
            t.subjectId.inSet(listingIds),
        transaction: tx,
      ),
    );
    counts.add(
      'photos',
      await Photo.db.deleteWhere(
        session,
        where: (t) => t.listingId.inSet(listingIds),
        transaction: tx,
      ),
    );
    counts.add(
      'meaning vectors',
      await Embedding.db.deleteWhere(
        session,
        where: (t) =>
            t.kind.equals(EmbeddingKind.listing) & t.targetId.inSet(listingIds),
        transaction: tx,
      ),
    );
    counts.add(
      'match alerts',
      await MatchAlert.db.deleteWhere(
        session,
        where: (t) =>
            t.targetKind.equals(AnswerTargetKind.listing) &
            t.targetId.inSet(listingIds),
        transaction: tx,
      ),
    );
    // The listing's search row goes with it: a database trigger removes it (shared/schema_extras.dart).
    counts.add(
      'listings',
      await Listing.db.deleteWhere(
        session,
        where: (t) => t.id.inSet(listingIds),
        transaction: tx,
      ),
    );
  }

  Future<void> _services(
    Session session,
    Transaction tx,
    Set<int> serviceIds,
    _Counts counts, {
    bool keepChats = false,
  }) async {
    if (serviceIds.isEmpty) return;
    // As for a listing: a kept chat names its service by number only.
    if (!keepChats) {
      final conversations = await _ids<Conversation>(
        await Conversation.db.find(
          session,
          where: (t) =>
              t.contextKind.equals(ConversationContextKind.service) &
              t.contextId.inSet(serviceIds),
          transaction: tx,
        ),
      );
      await _conversations(session, tx, conversations, counts);
    }
    counts.add(
      'service views',
      await ServiceView.db.deleteWhere(
        session,
        where: (t) => t.serviceId.inSet(serviceIds),
        transaction: tx,
      ),
    );
    counts.add(
      'bookmarks',
      await Bookmark.db.deleteWhere(
        session,
        where: (t) =>
            t.targetKind.equals(BookmarkTargetKind.service) &
            t.targetId.inSet(serviceIds),
        transaction: tx,
      ),
    );
    counts.add(
      'notifications',
      await Notification.db.deleteWhere(
        session,
        where: (t) =>
            t.subjectKind.equals(NotificationSubjectKind.service) &
            t.subjectId.inSet(serviceIds),
        transaction: tx,
      ),
    );
    counts.add(
      'ratings',
      await Rating.db.deleteWhere(
        session,
        where: (t) => t.serviceId.inSet(serviceIds),
        transaction: tx,
      ),
    );
    counts.add(
      'meaning vectors',
      await Embedding.db.deleteWhere(
        session,
        where: (t) =>
            t.kind.equals(EmbeddingKind.service) & t.targetId.inSet(serviceIds),
        transaction: tx,
      ),
    );
    counts.add(
      'match alerts',
      await MatchAlert.db.deleteWhere(
        session,
        where: (t) =>
            t.targetKind.equals(AnswerTargetKind.service) &
            t.targetId.inSet(serviceIds),
        transaction: tx,
      ),
    );
    // The poster photo is pointed at BY the service, so the service goes first and its photo after.
    final posters = <int>{
      for (final service in await Service.db.find(
        session,
        where: (t) => t.id.inSet(serviceIds) & t.posterPhotoId.notEquals(null),
        transaction: tx,
      ))
        service.posterPhotoId!,
    };
    counts.add(
      'services',
      await Service.db.deleteWhere(
        session,
        where: (t) => t.id.inSet(serviceIds),
        transaction: tx,
      ),
    );
    if (posters.isNotEmpty) {
      counts.add(
        'photos',
        await Photo.db.deleteWhere(
          session,
          where: (t) =>
              t.id.inSet(posters) &
              t.purpose.equals(PhotoPurpose.service_poster),
          transaction: tx,
        ),
      );
    }
  }

  Future<void> _lookingForPosts(
    Session session,
    Transaction tx,
    Set<int> postIds,
    _Counts counts,
  ) async {
    if (postIds.isEmpty) return;
    counts.add(
      'bounty claims',
      await BountyClaim.db.deleteWhere(
        session,
        where: (t) => t.postId.inSet(postIds),
        transaction: tx,
      ),
    );
    final conversations = await _ids<Conversation>(
      await Conversation.db.find(
        session,
        where: (t) =>
            t.contextKind.equals(ConversationContextKind.looking_for) &
            t.contextId.inSet(postIds),
        transaction: tx,
      ),
    );
    await _conversations(session, tx, conversations, counts);
    counts.add(
      'notifications',
      await Notification.db.deleteWhere(
        session,
        where: (t) =>
            t.subjectKind.equals(NotificationSubjectKind.looking_for) &
            t.subjectId.inSet(postIds),
        transaction: tx,
      ),
    );
    counts.add(
      'request views',
      await LookingForView.db.deleteWhere(
        session,
        where: (t) => t.postId.inSet(postIds),
        transaction: tx,
      ),
    );
    counts.add(
      'meaning vectors',
      await Embedding.db.deleteWhere(
        session,
        where: (t) =>
            t.kind.equals(EmbeddingKind.looking_for) &
            t.targetId.inSet(postIds),
        transaction: tx,
      ),
    );
    counts.add(
      'match alerts',
      await MatchAlert.db.deleteWhere(
        session,
        where: (t) => t.postId.inSet(postIds),
        transaction: tx,
      ),
    );
    // An "Already on LCM?" record belongs to the student who pressed post, so it stays; it only forgets the post.
    await AnswerCheck.db.updateWhere(
      session,
      columnValues: (t) => [t.postId(null)],
      where: (t) => t.postId.inSet(postIds),
      transaction: tx,
      noReturn: true,
    );
    counts.add(
      'requests',
      await LookingForPost.db.deleteWhere(
        session,
        where: (t) => t.id.inSet(postIds),
        transaction: tx,
      ),
    );
  }

  /// The hefker meals [mealIds]: the chats about them (for both sides), the notices that name them, then the
  /// meals themselves.
  Future<void> _mealOffers(
    Session session,
    Transaction tx,
    Set<int> mealIds,
    _Counts counts,
  ) async {
    if (mealIds.isEmpty) return;
    final conversations = await _ids<Conversation>(
      await Conversation.db.find(
        session,
        where: (t) =>
            t.contextKind.equals(ConversationContextKind.meal) &
            t.contextId.inSet(mealIds),
        transaction: tx,
      ),
    );
    await _conversations(session, tx, conversations, counts);
    counts.add(
      'notifications',
      await Notification.db.deleteWhere(
        session,
        where: (t) =>
            t.subjectKind.equals(NotificationSubjectKind.meal) &
            t.subjectId.inSet(mealIds),
        transaction: tx,
      ),
    );
    counts.add(
      'meals',
      await MealOffer.db.deleteWhere(
        session,
        where: (t) => t.id.inSet(mealIds),
        transaction: tx,
      ),
    );
  }

  /// Locks these chats, then their participant rows, each in id order, for the rest of [tx]: the order every write
  /// to a chat uses (LOCKS in messaging/messaging_service.dart). Whoever deletes a chat takes both before its first
  /// delete. Without the chat's lock a message could land between the delete of the messages and the delete of the
  /// chat. Without the participants' a student's read mark, which holds its participant row and then writes the
  /// chat's notices, would meet this delete coming the other way, and PostgreSQL would have to end one of the two.
  Future<void> lockConversations(
    Session session,
    Transaction tx,
    Set<int> conversationIds,
  ) async {
    if (conversationIds.isEmpty) return;
    await Conversation.db.find(
      session,
      where: (t) => t.id.inSet(conversationIds),
      orderBy: (t) => t.id,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    await ConversationParticipant.db.find(
      session,
      where: (t) => t.conversationId.inSet(conversationIds),
      orderBy: (t) => t.id,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
  }

  Future<void> _conversations(
    Session session,
    Transaction tx,
    Set<int> conversationIds,
    _Counts counts,
  ) async {
    if (conversationIds.isEmpty) return;
    // A claimed meal points at the chat its status line went into; it forgets a chat that goes.
    await MealOffer.db.updateWhere(
      session,
      columnValues: (t) => [t.conversationId(null)],
      where: (t) => t.conversationId.inSet(conversationIds),
      transaction: tx,
      noReturn: true,
    );
    // Before anything of the chats is touched, and after the meals: a meal is a thing a chat is about.
    await lockConversations(session, tx, conversationIds);
    // A bounty claim points at the message that made it. Claims are few, so they are read and matched here
    // instead of reading every message of these conversations.
    final claims = await BountyClaim.db.find(session, transaction: tx);
    if (claims.isNotEmpty) {
      final theirMessages = await _ids<Message>(
        await Message.db.find(
          session,
          where: (t) =>
              t.id.inSet(<int>{for (final c in claims) c.messageId}) &
              t.conversationId.inSet(conversationIds),
          transaction: tx,
        ),
      );
      if (theirMessages.isNotEmpty) {
        counts.add(
          'bounty claims',
          await BountyClaim.db.deleteWhere(
            session,
            where: (t) => t.messageId.inSet(theirMessages),
            transaction: tx,
          ),
        );
      }
    }
    counts.add(
      'notifications',
      await Notification.db.deleteWhere(
        session,
        where: (t) =>
            t.subjectKind.equals(NotificationSubjectKind.conversation) &
            t.subjectId.inSet(conversationIds),
        transaction: tx,
      ),
    );
    // Message rows are not read back: their text has no business in the server's memory just to be counted.
    final messages = await Message.db.count(
      session,
      where: (t) => t.conversationId.inSet(conversationIds),
      transaction: tx,
    );
    await Message.db.deleteWhere(
      session,
      where: (t) => t.conversationId.inSet(conversationIds),
      transaction: tx,
      noReturn: true,
    );
    counts.addCount('messages', messages);
    counts.add(
      'conversation memberships',
      await ConversationParticipant.db.deleteWhere(
        session,
        where: (t) => t.conversationId.inSet(conversationIds),
        transaction: tx,
      ),
    );
    counts.add(
      'conversations',
      await Conversation.db.deleteWhere(
        session,
        where: (t) => t.id.inSet(conversationIds),
        transaction: tx,
      ),
    );
  }

  Future<Set<int>> _ids<T extends TableRow<int?>>(List<T> rows) async => {
    for (final row in rows) row.id!,
  };
}

/// Adds up rows per kind, keeping the order in which each kind first appeared and leaving out zeros.
class _Counts {
  final Map<String, int> _byKind = {};

  void add(String what, List<Object?> deleted) =>
      addCount(what, deleted.length);

  void addCount(String what, int rows) {
    if (rows == 0) return;
    _byKind[what] = (_byKind[what] ?? 0) + rows;
  }

  List<PurgeCount> get list => [
    for (final entry in _byKind.entries)
      PurgeCount(what: entry.key, rows: entry.value),
  ];
}
