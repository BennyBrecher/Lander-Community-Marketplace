// The Ratings module's rules: stars about a service or about a student, who may give them, who sees what, the
// owner's report, the staff decisions, the totals and the "rate this service" ask.
//
// A service's rating and a student's rating never mix: a row names exactly one of the two, and each keeps its own
// totals (service.rating_sum/count, student.rating_sum/count). Every write that moves a total locks the rated
// service's or student's row first and changes the rating row and the total in the same transaction, so two
// ratings at once queue on that lock instead of losing one of the two changes. A staff removal locks in the same
// order (the target first, the rating second), so a removal and a new rating can never wait on each other.
//
// The target lock is FOR NO KEY UPDATE, not FOR UPDATE: a new rating row's foreign keys take a light lock on the
// rater's student row, which FOR UPDATE would block. With FOR UPDATE, two students rating each other at the same
// moment would each hold the lock the other needs.
//
// A won auction the seller marks as not sold gives no right to rate: the winner's ask goes, they are told once,
// and changing it back gives the right again. The seller may mark it only once the winner has had three days
// ([RatingsService.saleAskAfter]) and has not written since the auction ended (listings_service.dart).
//
// Who wrote a rating is never shown to the rated owner or student, and their notifications carry no actor: only
// staff see the rater.
import 'package:serverpod/serverpod.dart' hide Message;

import '../accounts/accounts_service.dart';
import '../admin/admin_audit_log.dart';
import '../businesses/looking_for_matches.dart';
import '../generated/protocol.dart';
import '../notifications/notifications_service.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_service.dart';
import '../shared/cursor.dart';
import '../shared/rule_failure.dart';
import '../shared/schema_extras.dart';

/// A rating refused by one of the rating rules. It is a forbidden outcome like any other refusal, plus the rule
/// that said no, so the app can tell "chat first" from "staff removed your rating" without reading the sentence.
class RatingRefused extends RuleFailure {
  RatingRefused(this.refusal, String reason)
    : super(Outcome(code: OutcomeCode.forbidden, reason: reason));

  final RatingRefusal refusal;
}

/// What one rate call saved: the rating as it now stands and the notification to its owner or rated student. The
/// caller queues the notification's push alert after its transaction commits ([RatingsService.pushAfterCommit]).
class RatingWrite {
  const RatingWrite(this.rating, this.notification);

  final Rating rating;
  final Notification notification;
}

/// What a settle's rating came to: the rating written, or none because staff removed the requester's earlier
/// rating of that student. Neither stops the settle itself.
class SettleRating {
  const SettleRating.written(RatingWrite this.written) : removedReason = null;
  const SettleRating.notWritten({required String this.removedReason})
    : written = null;

  /// The rating as saved, with its notification; null when none was written.
  final RatingWrite? written;

  /// Staff's reason for removing the earlier rating, when no rating was written because of it.
  final String? removedReason;

  /// What to tell the requester when no rating was written; null when one was.
  String? get note => removedReason == null
      ? null
      : 'No rating written: your earlier rating of this student was removed '
            'by staff. Their reason: $removedReason';
}

/// One student a seller may name as a listing's buyer, and how the two met: [viaPostId] is null for a chat
/// about the listing itself, else the buyer's Looking For request the seller answered. [lastAt] orders the list.
typedef SaleRoute = ({
  int studentId,
  String username,
  int? viaPostId,
  DateTime lastAt,
});

class RatingsService {
  const RatingsService();

  static const _notifications = NotificationsService();
  static const _lookingForMatches = LookingForMatches();
  static const _settings = SettingsService();
  static const _audit = AdminAuditLog();

  /// The longest text a rating keeps, in characters (the database checks the same).
  static const maxBody = 300;

  /// The most rows the staff list answers with.
  static const staffPageSize = 50;

  /// The clock the ask goes by; a test replaces it.
  static DateTime Function() clock = DateTime.now;

  /// How long after a chat about a service began its customer is asked to rate it, and how far back the ask looks.
  static const askAfter = Duration(days: 1);
  static const askLookback = Duration(days: 30);

  /// How long after an auction closed its winner is asked to rate the seller, unless the seller's marking it
  /// handed over asked sooner.
  static const saleAskAfter = Duration(days: 3);

  // The refusals that name a missing target. A target that exists but is not the caller's to rate reads the same,
  // so nobody can learn which ids exist.
  static const noSuchService = 'No such service.';
  static const noSuchPurchase = 'No such purchase of yours.';
  static const noSuchListing = 'No such listing.';
  static const noSuchRequest = 'No such request of yours.';
  static const noSuchRating = 'No such rating.';
  static const noSuchRatingAboutYou = 'No such rating about you.';

  // ---------------------------------------------------------------------------------------------------------
  // Rating a service
  // ---------------------------------------------------------------------------------------------------------

  /// [rater] rates [serviceId]. Allowed when the rater finished onboarding, the service is of their college and
  /// available or unlisted, it is not theirs, and they and its owner have both written in a chat about it.
  /// Rating it again replaces the earlier stars and text; a rating staff removed cannot be changed.
  Future<RatingWrite> rateService(
    Session session, {
    required Student rater,
    required int serviceId,
    required int stars,
    String? body,
  }) async {
    _onboarded(rater);
    final text = cleanInput(stars, body);
    final written = await session.db.transaction((tx) async {
      // The row lock is the lock on this service's totals.
      final service = await Service.db.findById(
        session,
        serviceId,
        transaction: tx,
        lockMode: LockMode.forNoKeyUpdate,
      );
      if (service == null ||
          service.collegeId != rater.collegeId ||
          !_rateable(service)) {
        throw RatingRefused(RatingRefusal.not_found, noSuchService);
      }
      if (service.ownerId == rater.id) {
        throw RatingRefused(
          RatingRefusal.own_service,
          "You can't rate your own service.",
        );
      }
      await _refuseIfRemoved(session, tx, rater.id!, serviceId: serviceId);
      final chat = await _qualifyingChat(session, rater.id!, service, tx: tx);
      if (chat == null) {
        throw RatingRefused(
          RatingRefusal.chat_first,
          'You can rate a service once you and its owner have both written '
          'in a chat about it.',
        );
      }
      final saved = await _save(
        session,
        tx,
        raterId: rater.id!,
        collegeId: service.collegeId,
        serviceId: service.id,
        stars: stars,
        body: text,
        basedOnKind: RatingBasisKind.service_chat,
        basedOnId: chat,
        recipientId: service.ownerId,
        kind: NotificationKind.service_rated,
        subjectKind: NotificationSubjectKind.service,
        subjectId: service.id!,
      );
      // The "rate this service" ask is answered now, so it leaves the rater's list.
      await Notification.db.deleteWhere(
        session,
        where: (t) =>
            t.recipientId.equals(rater.id!) &
            t.kind.equals(NotificationKind.rating_ask) &
            t.subjectKind.equals(NotificationSubjectKind.service) &
            t.subjectId.equals(service.id!),
        transaction: tx,
      );
      return saved;
    });
    await pushAfterCommit(session, written);
    return written;
  }

  /// A service a customer may rate: approved and either on the hub or taken off it. One waiting for review or
  /// turned down was never public.
  static bool _rateable(Service service) =>
      service.status == ServiceStatus.available ||
      service.status == ServiceStatus.unlisted;

  /// The first chat about [service] in which [raterId] and its owner both take part and have each written at
  /// least one message, or null when there is none.
  Future<int?> _qualifyingChat(
    Session session,
    int raterId,
    Service service, {
    Transaction? tx,
  }) async {
    final rows = await session.db.unsafeQuery(
      'SELECT c.id FROM conversation c '
      "WHERE c.context_kind = 'service' AND c.context_id = @service "
      '$_bothWroteSql '
      'ORDER BY c.id LIMIT 1',
      parameters: QueryParameters.named({
        'service': service.id,
        'rater': raterId,
        'owner': service.ownerId,
      }),
      transaction: tx,
    );
    return rows.isEmpty ? null : rows.first[0] as int;
  }

  /// The chat rule, for a conversation `c`: @rater and @owner are both in it and each has written in it. A
  /// status line LCM wrote (kind status) is nobody's writing, whoever it is about.
  static const _bothWroteSql =
      'AND EXISTS (SELECT 1 FROM conversation_participant p '
      '  WHERE p.conversation_id = c.id AND p.student_id = @rater) '
      'AND EXISTS (SELECT 1 FROM conversation_participant p '
      '  WHERE p.conversation_id = c.id AND p.student_id = @owner) '
      'AND EXISTS (SELECT 1 FROM message m '
      "  WHERE m.conversation_id = c.id AND m.sender_id = @rater AND m.kind = 'text') "
      'AND EXISTS (SELECT 1 FROM message m '
      "  WHERE m.conversation_id = c.id AND m.sender_id = @owner AND m.kind = 'text')";

  // ---------------------------------------------------------------------------------------------------------
  // Rating a student
  // ---------------------------------------------------------------------------------------------------------

  /// The buyer of a listing rates its seller: the student the seller named as its buyer, or the winner of its
  /// closed auction, once they and the seller have both written in a chat about the listing. A plain sale is
  /// recorded as based on the listing, an auction win as based on the auction. Anyone else, and a listing that
  /// does not exist, are refused in the same words. Rating the seller again (another purchase from them, say)
  /// replaces the earlier stars and text. Answering takes away the "rate the seller" ask. Nothing rates a buyer.
  Future<RatingWrite> rateListingSeller(
    Session session, {
    required Student rater,
    required int listingId,
    required int stars,
    String? body,
  }) async {
    _onboarded(rater);
    final text = cleanInput(stars, body);
    final written = await session.db.transaction((tx) async {
      // A share lock: the seller's change of the sale (a FOR UPDATE on this row) waits for this rating to commit
      // and then finds the sale locked, and this rating waits for a change in progress and then reads it.
      final listing = await Listing.db.findById(
        session,
        listingId,
        transaction: tx,
        lockMode: LockMode.forShare,
      );
      if (listing == null || listing.collegeId != rater.collegeId) {
        throw RatingRefused(RatingRefusal.not_found, noSuchPurchase);
      }
      final basis = await _sellerRight(session, rater.id!, listing, tx: tx);
      final saved = await _rateStudent(
        session,
        tx,
        raterId: rater.id!,
        studentId: listing.sellerId,
        stars: stars,
        body: text,
        basedOnKind: basis.kind,
        basedOnId: basis.id,
      );
      await withdrawSaleAsk(session, tx, rater.id!, listing.id!);
      return saved;
    });
    await pushAfterCommit(session, written);
    return written;
  }

  /// What gives [raterId] the right to rate [listing]'s seller, or the refusal that says why not. The checks run
  /// in this order: their own listing, the auction's state (canceled, not closed), the buyer (the named student
  /// of a plain listing, the winner of an auction not marked as not sold), a rating of the seller staff removed, and the chat.
  Future<({RatingBasisKind kind, int id})> _sellerRight(
    Session session,
    int raterId,
    Listing listing, {
    Transaction? tx,
  }) async {
    if (listing.sellerId == raterId) {
      throw RatingRefused(RatingRefusal.self, 'Nobody rates themselves.');
    }
    final auction = await Auction.db.findFirstRow(
      session,
      where: (t) => t.listingId.equals(listing.id!),
      transaction: tx,
    );
    final ({RatingBasisKind kind, int id}) basis;
    if (auction != null) {
      if (auction.status == AuctionStatus.canceled) {
        throw RatingRefused(
          RatingRefusal.canceled,
          'This auction was canceled, so nobody rates its seller.',
        );
      }
      if (auction.status != AuctionStatus.closed) {
        throw RatingRefused(
          RatingRefusal.not_closed,
          'You can rate the seller once the auction has closed.',
        );
      }
      if (auction.winnerId != raterId) {
        throw RatingRefused(RatingRefusal.not_found, noSuchPurchase);
      }
      // The seller marked it as not sold: the winner bought nothing.
      if (listing.saleOutcome == ListingSaleOutcome.did_not_sell) {
        throw RatingRefused(RatingRefusal.not_found, noSuchPurchase);
      }
      basis = (kind: RatingBasisKind.auction, id: auction.id!);
    } else {
      if (listing.saleOutcome != ListingSaleOutcome.sold_to_student ||
          listing.soldToId != raterId) {
        throw RatingRefused(RatingRefusal.not_found, noSuchPurchase);
      }
      basis = (kind: RatingBasisKind.sale, id: listing.id!);
    }
    final earlier = await _ratingBy(
      session,
      raterId,
      studentId: listing.sellerId,
      tx: tx,
    );
    if (earlier?.removedAt != null) {
      throw RatingRefused(
        RatingRefusal.removed,
        'Staff removed your rating of this seller, so it cannot be changed or '
        'given again.',
      );
    }
    if (!await _listingChatExists(
          session,
          listing,
          buyerId: raterId,
          tx: tx,
        ) &&
        !await _saleRequestChatExists(
          session,
          listing,
          buyerId: raterId,
          tx: tx,
        )) {
      throw RatingRefused(
        RatingRefusal.chat_first,
        'You can rate the seller once you and they have both written in a chat '
        'about this listing.',
      );
    }
    return basis;
  }

  /// True when [buyerId] and [listing]'s seller have each written in a chat about the listing (rule 1 of a
  /// sale's rating).
  Future<bool> _listingChatExists(
    Session session,
    Listing listing, {
    required int buyerId,
    Transaction? tx,
  }) async {
    final rows = await session.db.unsafeQuery(
      'SELECT 1 FROM conversation c '
      "WHERE c.context_kind = 'listing' AND c.context_id = @listing "
      '$_bothWroteSql LIMIT 1',
      parameters: QueryParameters.named({
        'listing': listing.id,
        'rater': buyerId,
        'owner': listing.sellerId,
      }),
      transaction: tx,
    );
    return rows.isNotEmpty;
  }

  /// True when the seller named [buyerId] as the buyer of [listing] through the buyer's Looking For request
  /// ([Listing.saleViaPostId], recorded when the seller named them) and the two have each written in the chat
  /// through that request: the second way a buyer and a seller meet (saleCandidates).
  Future<bool> _saleRequestChatExists(
    Session session,
    Listing listing, {
    required int buyerId,
    Transaction? tx,
  }) async {
    final postId = listing.saleViaPostId;
    if (postId == null || listing.soldToId != buyerId) return false;
    final chats = await _requestChats(
      session,
      listing,
      buyerId: buyerId,
      postId: postId,
      tx: tx,
    );
    return chats.isNotEmpty;
  }

  /// The requester of a settled Looking For post rates the student they chose. The settle call runs this inside
  /// its own transaction [tx], after it has marked the post settled, and queues [pushAfterCommit] for a written
  /// rating after its commit. A post that is not [requester]'s is refused in the same words as one that does not
  /// exist. When staff removed the requester's earlier rating of that student, nothing is written and nothing is
  /// thrown: the answer says so, with staff's reason, and the removed rating stays removed. [stars] is needed only
  /// when a rating is written (the practice copy's settle asks for none in the removed case); the text is always
  /// checked.
  Future<SettleRating> rateSettledClaimant(
    Session session,
    Transaction tx, {
    required Student requester,
    required int postId,
    required int? stars,
    String? body,
  }) async {
    final text = cleanBody(body);
    final post = await LookingForPost.db.findById(
      session,
      postId,
      transaction: tx,
    );
    if (post == null || post.requesterId != requester.id) {
      throw RatingRefused(RatingRefusal.not_found, noSuchRequest);
    }
    final claimantId = post.settledClaimantId;
    if (post.status != LookingForStatus.settled || claimantId == null) {
      throw RatingRefused(
        RatingRefusal.not_closed,
        'You can rate the student you chose once the request is settled.',
      );
    }
    if (claimantId == requester.id) {
      throw RatingRefused(RatingRefusal.self, 'Nobody rates themselves.');
    }
    // The student's row is locked first, as every rating of them does, so a restore cannot slip in between.
    await Student.db.findById(
      session,
      claimantId,
      transaction: tx,
      lockMode: LockMode.forNoKeyUpdate,
    );
    final earlier = await _ratingBy(
      session,
      requester.id!,
      studentId: claimantId,
      tx: tx,
    );
    if (earlier != null && earlier.removedAt != null) {
      return SettleRating.notWritten(
        removedReason: earlier.removedReason ?? '',
      );
    }
    if (stars == null) {
      throw RuleFailure.invalid('stars', 'Choose 1 to 5 stars.');
    }
    cleanInput(stars, body);
    return SettleRating.written(
      await _rateStudent(
        session,
        tx,
        raterId: requester.id!,
        studentId: claimantId,
        stars: stars,
        body: text,
        basedOnKind: RatingBasisKind.looking_for,
        basedOnId: post.id!,
      ),
    );
  }

  Future<RatingWrite> _rateStudent(
    Session session,
    Transaction tx, {
    required int raterId,
    required int studentId,
    required int stars,
    required String? body,
    required RatingBasisKind basedOnKind,
    required int basedOnId,
  }) async {
    // The row lock is the lock on this student's totals.
    final rated = (await Student.db.findById(
      session,
      studentId,
      transaction: tx,
      lockMode: LockMode.forNoKeyUpdate,
    ))!;
    await _refuseIfRemoved(session, tx, raterId, studentId: studentId);
    final subject = _subjectOfBasis(basedOnKind, basedOnId);
    return _save(
      session,
      tx,
      raterId: raterId,
      collegeId: rated.collegeId,
      ratedStudentId: studentId,
      stars: stars,
      body: body,
      basedOnKind: basedOnKind,
      basedOnId: basedOnId,
      recipientId: studentId,
      kind: NotificationKind.student_rated,
      subjectKind: subject.kind,
      subjectId: subject.id,
    );
  }

  // ---------------------------------------------------------------------------------------------------------
  // The one write every rating goes through
  // ---------------------------------------------------------------------------------------------------------

  /// Checks the stars and the text, and returns the text as stored: trimmed, or null when nothing is left.
  static String? cleanInput(int stars, String? body) {
    if (stars < 1 || stars > 5) {
      throw RuleFailure.invalid('stars', 'Choose 1 to 5 stars.');
    }
    return cleanBody(body);
  }

  /// Checks the text alone, and returns it as stored: trimmed, or null when nothing is left.
  static String? cleanBody(String? body) {
    final text = (body ?? '').trim();
    if (text.isEmpty) return null;
    // Counted in characters, the way the database's check counts them, not in UTF-16 units.
    if (text.runes.length > maxBody) {
      throw RuleFailure.invalid(
        'body',
        'Keep the text to $maxBody characters.',
      );
    }
    return text;
  }

  void _onboarded(Student rater) {
    if (rater.onboardingCompletedAt == null) {
      throw RatingRefused(
        RatingRefusal.not_onboarded,
        Reasons.onboardingNeeded,
      );
    }
  }

  /// Refuses when staff removed [raterId]'s rating of this target: it may be neither changed nor given again.
  Future<void> _refuseIfRemoved(
    Session session,
    Transaction tx,
    int raterId, {
    int? serviceId,
    int? studentId,
  }) async {
    final existing = await _ratingBy(
      session,
      raterId,
      serviceId: serviceId,
      studentId: studentId,
      tx: tx,
    );
    if (existing?.removedAt != null) {
      throw RatingRefused(
        RatingRefusal.removed,
        'Staff removed your rating here, so it cannot be changed or given '
        'again.',
      );
    }
  }

  Future<Rating?> _ratingBy(
    Session session,
    int raterId, {
    int? serviceId,
    int? studentId,
    Transaction? tx,
  }) => Rating.db.findFirstRow(
    session,
    where: (t) =>
        t.raterId.equals(raterId) &
        (serviceId != null
            ? t.serviceId.equals(serviceId)
            : t.ratedStudentId.equals(studentId)),
    transaction: tx,
  );

  /// Inserts the rater's rating of the target, or replaces the stars and text of their earlier one, moves the
  /// target's totals by the difference and notifies the owner or rated student. The caller holds the lock on the
  /// target's row, so no other rating of it can change between the read and the write.
  Future<RatingWrite> _save(
    Session session,
    Transaction tx, {
    required int raterId,
    required int collegeId,
    int? serviceId,
    int? ratedStudentId,
    required int stars,
    required String? body,
    required RatingBasisKind basedOnKind,
    required int basedOnId,
    required int recipientId,
    required NotificationKind kind,
    required NotificationSubjectKind subjectKind,
    required int subjectId,
  }) async {
    final existing = await _ratingBy(
      session,
      raterId,
      serviceId: serviceId,
      studentId: ratedStudentId,
      tx: tx,
    );
    final now = DateTime.now().toUtc();
    final Rating saved;
    if (existing == null) {
      saved = await Rating.db.insertRow(
        session,
        Rating(
          collegeId: collegeId,
          raterId: raterId,
          ratedStudentId: ratedStudentId,
          serviceId: serviceId,
          stars: stars,
          body: body,
          basedOnKind: basedOnKind,
          basedOnId: basedOnId,
          createdAt: now,
          updatedAt: now,
        ),
        transaction: tx,
      );
      await _moveTotals(
        session,
        tx,
        serviceId: serviceId,
        studentId: ratedStudentId,
        sum: stars,
        count: 1,
      );
    } else {
      saved = await Rating.db.updateRow(
        session,
        existing.copyWith(
          stars: stars,
          body: body,
          basedOnKind: basedOnKind,
          basedOnId: basedOnId,
          updatedAt: now,
        ),
        columns: (t) => [
          t.stars,
          t.body,
          t.basedOnKind,
          t.basedOnId,
          t.updatedAt,
        ],
        transaction: tx,
      );
      await _moveTotals(
        session,
        tx,
        serviceId: serviceId,
        studentId: ratedStudentId,
        sum: stars - existing.stars,
        count: 0,
      );
    }
    // No actor: the owner or rated student is never told who rated them.
    final notification = await _notifications.addInTransaction(
      session,
      tx,
      recipientId: recipientId,
      actorId: null,
      kind: kind,
      subjectKind: subjectKind,
      subjectId: subjectId,
    );
    return RatingWrite(saved, notification);
  }

  /// Queues the push alert of a saved rating's notification, if its recipient wants one. Call after the commit; a
  /// failure never reaches the rater.
  Future<void> pushAfterCommit(Session session, RatingWrite written) =>
      _notifications.queuePushIfWanted(session, written.notification);

  /// Adds [sum] stars and [count] ratings to the target's totals in one statement, so the change lands on the
  /// totals as they are in the database, never on a copy read earlier.
  Future<void> _moveTotals(
    Session session,
    Transaction tx, {
    int? serviceId,
    int? studentId,
    required int sum,
    required int count,
  }) async {
    if (sum == 0 && count == 0) return;
    final table = serviceId != null ? 'service' : 'student';
    await session.db.unsafeExecute(
      'UPDATE "$table" SET rating_sum = rating_sum + @sum, '
      'rating_count = rating_count + @count WHERE id = @id',
      parameters: QueryParameters.named({
        'sum': sum,
        'count': count,
        'id': serviceId ?? studentId,
      }),
      transaction: tx,
    );
  }

  /// Locks the rated service's or student's row for the rest of [tx]: the lock every change to its totals takes.
  Future<void> _lockTarget(
    Session session,
    Transaction tx,
    Rating rating,
  ) async {
    final serviceId = rating.serviceId;
    if (serviceId != null) {
      await Service.db.findById(
        session,
        serviceId,
        transaction: tx,
        lockMode: LockMode.forNoKeyUpdate,
      );
    } else {
      await Student.db.findById(
        session,
        rating.ratedStudentId!,
        transaction: tx,
        lockMode: LockMode.forNoKeyUpdate,
      );
    }
  }

  // ---------------------------------------------------------------------------------------------------------
  // Totals
  // ---------------------------------------------------------------------------------------------------------

  /// Counts the totals of one service ([serviceId]) or one student ([studentId]) again from its rating rows,
  /// removed ones left out, and stores them. The running totals should always equal this; it is here to check
  /// them and to repair them if they ever drift.
  Future<({int sum, int count})> recount(
    Session session, {
    int? serviceId,
    int? studentId,
  }) {
    if ((serviceId == null) == (studentId == null)) {
      throw ArgumentError('Name exactly one of serviceId and studentId.');
    }
    final column = serviceId != null ? 'service_id' : 'rated_student_id';
    final table = serviceId != null ? 'service' : 'student';
    final id = serviceId ?? studentId;
    return session.db.transaction((tx) async {
      await session.db.unsafeQuery(
        'SELECT id FROM "$table" WHERE id = @id FOR NO KEY UPDATE',
        parameters: QueryParameters.named({'id': id}),
        transaction: tx,
      );
      final rows = await session.db.unsafeQuery(
        'SELECT COALESCE(sum(stars), 0)::bigint, count(*) FROM rating '
        'WHERE $column = @id AND removed_at IS NULL',
        parameters: QueryParameters.named({'id': id}),
        transaction: tx,
      );
      final sum = rows.first[0] as int;
      final count = rows.first[1] as int;
      await session.db.unsafeExecute(
        'UPDATE "$table" SET rating_sum = @sum, rating_count = @count '
        'WHERE id = @id',
        parameters: QueryParameters.named({
          'sum': sum,
          'count': count,
          'id': id,
        }),
        transaction: tx,
      );
      return (sum: sum, count: count);
    });
  }

  // ---------------------------------------------------------------------------------------------------------
  // Reading
  // ---------------------------------------------------------------------------------------------------------

  /// A service's shown ratings for [viewer]: any student of the college whose marketplace they are looking at,
  /// for a service that is available or unlisted; its owner, whatever its status. Never who wrote a rating.
  Future<ServiceRatings> serviceRatings(
    Session session, {
    required Student viewer,
    required int serviceId,
    String? cursor,
    int pageSize = 20,
  }) async {
    final service = await Service.db.findById(session, serviceId);
    final owner = service != null && service.ownerId == viewer.id;
    if (service == null ||
        (!owner &&
            (service.collegeId != viewer.marketCollegeId ||
                !_rateable(service)))) {
      throw RuleFailure.forbidden(noSuchService);
    }
    final (rows, nextCursor) = await _page(
      session,
      (t) => t.serviceId.equals(serviceId),
      cursor: cursor,
      pageSize: pageSize,
    );
    final mine = await _ratingBy(session, viewer.id!, serviceId: serviceId);

    final RatingRefusal? refusal;
    if (viewer.onboardingCompletedAt == null) {
      refusal = RatingRefusal.not_onboarded;
    } else if (owner) {
      refusal = RatingRefusal.own_service;
    } else if (mine?.removedAt != null) {
      refusal = RatingRefusal.removed;
    } else if (viewer.isViewingAnotherCollege ||
        service.collegeId != viewer.collegeId ||
        await _qualifyingChat(session, viewer.id!, service) == null) {
      // A developer browsing another college cannot chat there either, so the same answer fits.
      refusal = RatingRefusal.chat_first;
    } else {
      refusal = null;
    }

    return ServiceRatings(
      serviceId: serviceId,
      average: _average(service.ratingSum, service.ratingCount),
      count: service.ratingCount,
      ratings: [for (final r in rows) _view(r, showReport: owner)],
      nextCursor: nextCursor,
      mine: mine == null || mine.removedAt != null
          ? null
          : _view(mine, showReport: false),
      mineRemovedReason: mine?.removedAt != null ? mine!.removedReason : null,
      mayRate: refusal == null,
      refusal: refusal,
      mayReport: owner,
    );
  }

  /// Whether [viewer] may rate the seller of the listing [listingId] and why not, with their own rating of that
  /// seller. Any student of the listing's college may ask, the listing unlisted or not; a listing that does not
  /// exist and one of another college are refused alike.
  Future<SellerRatingStatus> sellerRatingOfListing(
    Session session, {
    required Student viewer,
    required int listingId,
  }) async {
    final listing = await Listing.db.findById(session, listingId);
    if (listing == null || listing.collegeId != viewer.marketCollegeId) {
      throw RuleFailure.forbidden(noSuchListing);
    }
    return sellerRatingStatus(session, viewer: viewer, listing: listing);
  }

  /// Whether [viewer] may rate [listing]'s seller and why not, with their own rating of that seller (whatever it
  /// was based on). The caller has checked that [viewer] may see the listing.
  Future<SellerRatingStatus> sellerRatingStatus(
    Session session, {
    required Student viewer,
    required Listing listing,
  }) async {
    RatingRefusal? refusal;
    if (viewer.onboardingCompletedAt == null) {
      refusal = RatingRefusal.not_onboarded;
    } else if (listing.sellerId == viewer.id) {
      refusal = RatingRefusal.self;
    } else if (viewer.isViewingAnotherCollege ||
        listing.collegeId != viewer.collegeId) {
      // A developer browsing another college bought nothing there.
      refusal = RatingRefusal.not_found;
    } else {
      try {
        await _sellerRight(session, viewer.id!, listing);
      } on RatingRefused catch (refused) {
        refusal = refused.refusal;
      }
    }
    final mine = listing.sellerId == viewer.id
        ? null
        : await _ratingBy(session, viewer.id!, studentId: listing.sellerId);
    final seller = await Student.db.findById(session, listing.sellerId);
    return SellerRatingStatus(
      listingId: listing.id!,
      sellerId: listing.sellerId,
      sellerUsername: seller?.username ?? '',
      mayRate: refusal == null,
      refusal: refusal,
      mine: mine == null || mine.removedAt != null
          ? null
          : _view(mine, showReport: false),
      mineRemovedReason: mine?.removedAt != null ? mine!.removedReason : null,
      byAuction: listing.saleFormat == SaleFormat.auction,
    );
  }

  /// The shown ratings about [me], newest first, with what each was based on. Never who wrote them.
  Future<RatingsAboutMeResult> aboutMe(
    Session session, {
    required Student me,
    String? cursor,
    int pageSize = 20,
  }) async {
    final (rows, nextCursor) = await _page(
      session,
      (t) => t.ratedStudentId.equals(me.id!),
      cursor: cursor,
      pageSize: pageSize,
    );
    final titleOf = await _basisTitles(session, rows);
    return RatingsAboutMeResult(
      outcome: successOutcome(),
      average: _average(me.ratingSum, me.ratingCount),
      count: me.ratingCount,
      items: [
        for (final r in rows)
          RatingAboutMe(
            id: r.id!,
            stars: r.stars,
            body: r.body,
            createdAt: r.createdAt,
            updatedAt: r.updatedAt,
            basedOnKind: r.basedOnKind,
            basedOnId: r.basedOnId,
            basedOnTitle: titleOf(r),
            reported: r.reportedAt != null,
          ),
      ],
      nextCursor: nextCursor,
    );
  }

  /// What each of [rows] was based on, by title: the Looking For post's title, or the title of the listing sold
  /// or auctioned; null for a rating of a service and once the post or listing was deleted. Three reads at most,
  /// for any number of rows.
  Future<String? Function(Rating)> _basisTitles(
    Session session,
    List<Rating> rows,
  ) async {
    final postIds = {
      for (final r in rows)
        if (r.basedOnKind == RatingBasisKind.looking_for) r.basedOnId,
    };
    final auctionIds = {
      for (final r in rows)
        if (r.basedOnKind == RatingBasisKind.auction) r.basedOnId,
    };
    final postTitles = postIds.isEmpty
        ? const <int, String>{}
        : {
            for (final p in await LookingForPost.db.find(
              session,
              where: (t) => t.id.inSet(postIds),
            ))
              p.id!: p.title,
          };
    final auctions = auctionIds.isEmpty
        ? const <Auction>[]
        : await Auction.db.find(
            session,
            where: (t) => t.id.inSet(auctionIds),
          );
    final listingIds = <int>{
      for (final a in auctions) a.listingId,
      for (final r in rows)
        if (r.basedOnKind == RatingBasisKind.sale) r.basedOnId,
    };
    final listingTitles = listingIds.isEmpty
        ? const <int, String>{}
        : {
            for (final l in await Listing.db.find(
              session,
              where: (t) => t.id.inSet(listingIds),
            ))
              l.id!: l.title,
          };
    final auctionTitles = {
      for (final a in auctions)
        if (listingTitles[a.listingId] != null)
          a.id!: listingTitles[a.listingId]!,
    };
    return (Rating r) => switch (r.basedOnKind) {
      RatingBasisKind.looking_for => postTitles[r.basedOnId],
      RatingBasisKind.auction => auctionTitles[r.basedOnId],
      RatingBasisKind.service_chat => null,
      RatingBasisKind.sale => listingTitles[r.basedOnId],
    };
  }

  /// One page of the shown (not removed) ratings [target] picks, newest first. The cursor is the id of the last
  /// row of the page before; ids only grow, so a new rating never shifts a page.
  Future<(List<Rating>, String?)> _page(
    Session session,
    Expression Function(RatingTable t) target, {
    required String? cursor,
    required int pageSize,
  }) async {
    final size = clampPageSize(pageSize);
    final beforeId = cursor == null
        ? null
        : cursorInt(decodeCursor(cursor, parts: 1).single);
    final rows = await Rating.db.find(
      session,
      where: (t) {
        final shown = target(t) & t.removedAt.equals(null);
        return beforeId == null ? shown : shown & (t.id < beforeId);
      },
      orderBy: (t) => t.id.desc(),
      limit: size + 1,
    );
    final hasMore = rows.length > size;
    final page = hasMore ? rows.sublist(0, size) : rows;
    return (page, hasMore ? encodeCursor([page.last.id!]) : null);
  }

  static double? _average(int sum, int count) =>
      count == 0 ? null : sum / count;

  static RatingView _view(Rating r, {required bool showReport}) => RatingView(
    id: r.id!,
    stars: r.stars,
    body: r.body,
    createdAt: r.createdAt,
    updatedAt: r.updatedAt,
    reported: showReport && r.reportedAt != null,
  );

  // ---------------------------------------------------------------------------------------------------------
  // Reporting
  // ---------------------------------------------------------------------------------------------------------

  /// The owner of the rated service, or the rated student, reports a rating to staff. Reporting one already
  /// reported changes nothing. A rating about someone else, a removed one and a missing one read the same.
  Future<void> report(
    Session session, {
    required Student reporter,
    required int ratingId,
  }) async {
    final rating = await Rating.db.findById(session, ratingId);
    var about = false;
    if (rating != null && rating.removedAt == null) {
      if (rating.ratedStudentId != null) {
        about = rating.ratedStudentId == reporter.id;
      } else {
        final service = await Service.db.findById(session, rating.serviceId!);
        about = service?.ownerId == reporter.id;
      }
    }
    if (!about) throw RuleFailure.forbidden(noSuchRatingAboutYou);
    // One statement, so two reports at once keep the first one's time and reporter, and a rating staff remove in
    // this moment takes no report: its reporter would never be told of the removal.
    await session.db.unsafeExecute(
      'UPDATE rating SET reported_at = @now::timestamp, reported_by = @by '
      'WHERE id = @id AND reported_at IS NULL AND removed_at IS NULL',
      parameters: QueryParameters.named({
        'now': _sqlTime(DateTime.now().toUtc()),
        'by': reporter.id,
        'id': ratingId,
      }),
    );
  }

  // ---------------------------------------------------------------------------------------------------------
  // Staff
  // ---------------------------------------------------------------------------------------------------------

  /// Ratings for staff, one page of at most [staffPageSize] from [offset]: open reports first, then the newest.
  /// Staff see their own college; a developer sees every college, or one. [filter] keeps every rating, those with
  /// an open report (reported and not removed), or the removed ones. Also says how many match in all.
  Future<({List<AdminRatingRow> rows, int total})> staffList(
    Session session, {
    required Student viewer,
    required bool developer,
    int? collegeId,
    RatingFilter? filter,
    int offset = 0,
  }) async {
    final only = developer ? collegeId : viewer.collegeId;
    Expression inScope(RatingTable t) {
      Expression e = only == null
          ? Constant.bool(true)
          : t.collegeId.equals(only);
      switch (filter ?? RatingFilter.all) {
        case RatingFilter.all:
          break;
        case RatingFilter.reported:
          e = e & t.reportedAt.notEquals(null) & t.removedAt.equals(null);
        case RatingFilter.removed:
          e = e & t.removedAt.notEquals(null);
      }
      return e;
    }

    Expression openReport(RatingTable t) =>
        t.reportedAt.notEquals(null) & t.removedAt.equals(null);
    // The list is the open reports (newest first) followed by the rest (newest first); [offset] counts into
    // that whole list, so a page may end in the reports and the next one start in the rest.
    final skip = offset < 0 ? 0 : offset;
    final reportedCount = await Rating.db.count(
      session,
      where: (t) => inScope(t) & openReport(t),
    );
    final reported = skip >= reportedCount
        ? const <Rating>[]
        : await Rating.db.find(
            session,
            where: (t) => inScope(t) & openReport(t),
            orderBy: (t) => t.id.desc(),
            offset: skip,
            limit: staffPageSize,
          );
    final rest = reported.length >= staffPageSize
        ? const <Rating>[]
        : await Rating.db.find(
            session,
            where: (t) =>
                inScope(t) &
                (t.reportedAt.equals(null) | t.removedAt.notEquals(null)),
            orderBy: (t) => t.id.desc(),
            offset: skip > reportedCount ? skip - reportedCount : 0,
            limit: staffPageSize - reported.length,
          );
    final ratings = [...reported, ...rest];
    final total = await Rating.db.count(session, where: inScope);
    if (ratings.isEmpty) return (rows: const <AdminRatingRow>[], total: total);

    final studentIds = <int>{
      for (final r in ratings) ...[
        ?r.raterId,
        ?r.ratedStudentId,
        ?r.reportedBy,
        ?r.removedBy,
      ],
    };
    final serviceIds = <int>{for (final r in ratings) ?r.serviceId};
    final usernames = {
      for (final s in await Student.db.find(
        session,
        where: (t) => t.id.inSet(studentIds),
      ))
        s.id!: s.username,
    };
    final serviceNames = serviceIds.isEmpty
        ? const <int, String>{}
        : {
            for (final s in await Service.db.find(
              session,
              where: (t) => t.id.inSet(serviceIds),
            ))
              s.id!: s.name,
          };
    final colleges = {
      for (final c in await College.db.find(session)) c.id!: c.name,
    };
    final titleOf = await _basisTitles(session, ratings);
    return (
      rows: [
        for (final r in ratings)
          AdminRatingRow(
            id: r.id!,
            collegeId: r.collegeId,
            collegeName: colleges[r.collegeId] ?? '',
            raterId: r.raterId,
            raterUsername: usernames[r.raterId],
            ratedStudentId: r.ratedStudentId,
            ratedUsername: usernames[r.ratedStudentId],
            serviceId: r.serviceId,
            serviceName: serviceNames[r.serviceId],
            stars: r.stars,
            body: r.body,
            basedOnKind: r.basedOnKind,
            basedOnId: r.basedOnId,
            basedOnTitle: titleOf(r),
            createdAt: r.createdAt,
            updatedAt: r.updatedAt,
            reportedAt: r.reportedAt,
            reportedByUsername: usernames[r.reportedBy],
            removedAt: r.removedAt,
            removedByUsername: usernames[r.removedBy],
            removedReason: r.removedReason,
          ),
      ],
      total: total,
    );
  }

  /// Staff remove a rating: it stays in the table, marked removed with [reason] (3 to 300 characters), is no
  /// longer shown or counted, and its rater is told, with the reason. So is the student who reported it, if anyone
  /// did: not who wrote it, and not the reason. The rater cannot rate that target again until it is restored.
  Future<void> remove(
    Session session, {
    required Student actor,
    required bool developer,
    required int ratingId,
    required String? reason,
  }) => _decide(
    session,
    actor: actor,
    developer: developer,
    ratingId: ratingId,
    (tx, rating) async {
      if (rating.removedAt != null) {
        throw RuleFailure.forbidden('This rating was already removed.');
      }
      final note = _removeReason(reason);
      await Rating.db.updateRow(
        session,
        rating.copyWith(
          removedAt: DateTime.now().toUtc(),
          removedBy: actor.id,
          removedReason: note,
        ),
        columns: (t) => [t.removedAt, t.removedBy, t.removedReason],
        transaction: tx,
      );
      await _moveTotals(
        session,
        tx,
        serviceId: rating.serviceId,
        studentId: rating.ratedStudentId,
        sum: -rating.stars,
        count: -1,
      );
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'rating.remove',
        targetKind: 'rating',
        targetId: rating.id,
        collegeId: rating.collegeId,
        detail:
            'Removed a ${rating.stars}-star rating of '
            '${await _targetWords(session, tx, rating)}: $note',
      );
      final raterId = rating.raterId;
      final subject = _subjectOf(rating);
      return [
        if (raterId != null)
          await _notifications.addInTransaction(
            session,
            tx,
            recipientId: raterId,
            actorId: actor.id,
            kind: NotificationKind.rating_removed,
            subjectKind: subject.kind,
            subjectId: subject.id,
            // For the writer alone: the reporter's notice, below, never has it.
            staffReason: note,
          ),
        ?await _tellReporter(
          session,
          tx,
          rating,
          actor,
          NotificationKind.rating_report_removed,
        ),
      ];
    },
  );

  /// Staff put a removed rating back as it was: shown and counted again, with the stars and text it had, and its
  /// writer is no longer told that it was removed. Its report is decided with that, the other way: the report is
  /// cleared, the student who made it is no longer told that the rating was removed, and is told that it was kept.
  Future<void> restore(
    Session session, {
    required Student actor,
    required bool developer,
    required int ratingId,
  }) => _decide(
    session,
    actor: actor,
    developer: developer,
    ratingId: ratingId,
    (tx, rating) async {
      if (rating.removedAt == null) {
        throw RuleFailure.forbidden('This rating is not removed.');
      }
      await Rating.db.updateRow(
        session,
        rating.copyWith(
          removedAt: null,
          removedBy: null,
          removedReason: null,
          reportedAt: null,
          reportedBy: null,
        ),
        columns: (t) => [
          t.removedAt,
          t.removedBy,
          t.removedReason,
          t.reportedAt,
          t.reportedBy,
        ],
        transaction: tx,
      );
      await _moveTotals(
        session,
        tx,
        serviceId: rating.serviceId,
        studentId: rating.ratedStudentId,
        sum: rating.stars,
        count: 1,
      );
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'rating.restore',
        targetKind: 'rating',
        targetId: rating.id,
        collegeId: rating.collegeId,
        detail:
            'Restored a ${rating.stars}-star rating of '
            '${await _targetWords(session, tx, rating)}.',
      );
      await _withdrawRemovalNotice(
        session,
        tx,
        rating,
        recipientId: rating.raterId,
        kind: NotificationKind.rating_removed,
      );
      // A reporter who removed the rating themselves was not told (see _tellReporter): nothing to take back.
      if (rating.reportedBy != rating.removedBy) {
        await _withdrawRemovalNotice(
          session,
          tx,
          rating,
          recipientId: rating.reportedBy,
          kind: NotificationKind.rating_report_removed,
        );
      }
      return [
        ?await _tellReporter(
          session,
          tx,
          rating,
          actor,
          NotificationKind.rating_report_kept,
        ),
      ];
    },
  );

  /// Staff keep a reported rating as it is: the report is cleared, the rating stays shown, and the student who
  /// reported it is told.
  Future<void> keep(
    Session session, {
    required Student actor,
    required bool developer,
    required int ratingId,
  }) => _decide(
    session,
    actor: actor,
    developer: developer,
    ratingId: ratingId,
    (tx, rating) async {
      if (rating.reportedAt == null || rating.removedAt != null) {
        throw RuleFailure.forbidden('This rating has no open report.');
      }
      await Rating.db.updateRow(
        session,
        rating.copyWith(reportedAt: null, reportedBy: null),
        columns: (t) => [t.reportedAt, t.reportedBy],
        transaction: tx,
      );
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'rating.keep',
        targetKind: 'rating',
        targetId: rating.id,
        collegeId: rating.collegeId,
        detail:
            'Kept a reported ${rating.stars}-star rating of '
            '${await _targetWords(session, tx, rating)}.',
      );
      return [
        ?await _tellReporter(
          session,
          tx,
          rating,
          actor,
          NotificationKind.rating_report_kept,
        ),
      ];
    },
  );

  /// Tells the student who reported [rating] what [actor] decided ([kind]), inside the decision's own transaction.
  /// [rating] is the row as it was read under the lock: two of the decisions clear the reporter. Nobody is told when
  /// nobody reported it, when the reporter's account is gone, or when the reporter is [actor], who just did it. The
  /// notice names neither the staff member, nor who wrote the rating, nor staff's written reason.
  Future<Notification?> _tellReporter(
    Session session,
    Transaction tx,
    Rating rating,
    Student actor,
    NotificationKind kind,
  ) async {
    final reporterId = rating.reportedBy;
    if (reporterId == null || reporterId == actor.id) return null;
    final subject = _subjectOf(rating);
    return _notifications.addInTransaction(
      session,
      tx,
      recipientId: reporterId,
      actorId: null,
      kind: kind,
      subjectKind: subject.kind,
      subjectId: subject.id,
    );
  }

  /// How long after a rating's removed_at the notices of that removal were made, at the very most: they are saved in
  /// the removal's own transaction, milliseconds later.
  static const _removalNoticeWithin = Duration(minutes: 1);

  /// Takes back the notice of [kind] that told [recipientId], the writer or the reporter of the removed [rating],
  /// that it was removed. A notice names what the rating is about and not the rating, and one student may have
  /// reported two ratings of one service, so at most one notice goes: the first one made since this rating was
  /// removed, and only if it was made with the removal. A later one is about another rating, and a rating removed
  /// before reporters were told has none of its own. [rating] is the row as it was before it was put back.
  Future<void> _withdrawRemovalNotice(
    Session session,
    Transaction tx,
    Rating rating, {
    required int? recipientId,
    required NotificationKind kind,
  }) async {
    final removedAt = rating.removedAt;
    if (recipientId == null || removedAt == null) return;
    final subject = _subjectOf(rating);
    final notice = await Notification.db.findFirstRow(
      session,
      where: (t) =>
          t.recipientId.equals(recipientId) &
          t.kind.equals(kind) &
          t.subjectKind.equals(subject.kind) &
          t.subjectId.equals(subject.id) &
          (t.createdAt >= removedAt) &
          (t.createdAt < removedAt.add(_removalNoticeWithin)),
      orderBy: (t) => t.id,
      transaction: tx,
    );
    if (notice == null) return;
    await Notification.db.deleteWhere(
      session,
      where: (t) => t.id.equals(notice.id!),
      transaction: tx,
      noReturn: true,
    );
  }

  /// Runs one staff decision on a rating in a transaction: finds it (staff only in their own college), locks its
  /// target and then the rating itself, and hands [decide] the rating as it is under those locks. A rating deleted
  /// with its service during the wait is answered like one that never existed. [decide] returns the notices it saved,
  /// to one person or two; the push of each is queued after the commit.
  Future<void> _decide(
    Session session,
    Future<List<Notification>> Function(Transaction tx, Rating rating) decide, {
    required Student actor,
    required bool developer,
    required int ratingId,
  }) async {
    // The two kinds about a report are new words: the database's list is brought up to date before one is saved.
    await SchemaExtras.ensure(session);
    final saved = await session.db.transaction((tx) async {
      final found = await Rating.db.findById(
        session,
        ratingId,
        transaction: tx,
      );
      if (found == null || (!developer && found.collegeId != actor.collegeId)) {
        throw RuleFailure.forbidden(noSuchRating);
      }
      await _lockTarget(session, tx, found);
      final rating = await Rating.db.findById(
        session,
        ratingId,
        transaction: tx,
        lockMode: LockMode.forUpdate,
      );
      if (rating == null) throw RuleFailure.forbidden(noSuchRating);
      return decide(tx, rating);
    });
    for (final notification in saved) {
      await _notifications.queuePushIfWanted(session, notification);
    }
  }

  /// The reason for removing a rating, tidied, or a refusal naming the field. The rater reads it.
  String _removeReason(String? reason) {
    final clean = (reason ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.length < 3 || clean.length > 300) {
      throw RuleFailure.invalid(
        'reason',
        'Say in 3 to 300 characters why the rating is removed. Its writer '
            'will be told it was removed.',
      );
    }
    return clean;
  }

  /// What a rating is about, for the audit log: the service by name or the student by username, never the text.
  Future<String> _targetWords(
    Session session,
    Transaction tx,
    Rating rating,
  ) async {
    if (rating.serviceId != null) {
      final service = await Service.db.findById(
        session,
        rating.serviceId!,
        transaction: tx,
      );
      return 'the service "${service?.name ?? rating.serviceId}"';
    }
    final student = await Student.db.findById(
      session,
      rating.ratedStudentId!,
      transaction: tx,
    );
    return 'the student ${student?.username ?? rating.ratedStudentId}';
  }

  /// What a notice about [rating] points at: the service, or for a rating of a person what it was based on.
  static ({NotificationSubjectKind kind, int id}) _subjectOf(Rating rating) {
    final serviceId = rating.serviceId;
    return serviceId != null
        ? (kind: NotificationSubjectKind.service, id: serviceId)
        : _subjectOfBasis(rating.basedOnKind, rating.basedOnId);
  }

  /// What a notification about a student's rating opens: the Looking For post, the auction or the listing it
  /// was based on.
  static ({NotificationSubjectKind kind, int id}) _subjectOfBasis(
    RatingBasisKind kind,
    int id,
  ) => (
    kind: switch (kind) {
      RatingBasisKind.looking_for => NotificationSubjectKind.looking_for,
      RatingBasisKind.auction => NotificationSubjectKind.auction,
      RatingBasisKind.service_chat => NotificationSubjectKind.conversation,
      RatingBasisKind.sale => NotificationSubjectKind.listing,
    },
    id: id,
  );

  // ---------------------------------------------------------------------------------------------------------
  // When an average shows
  // ---------------------------------------------------------------------------------------------------------

  /// The Rules page's "Ratings before an average shows" as it stands now: the fewest ratings a service needs before
  /// students see its average. The Service Hub's answers and a service's page carry it, so the app hides an average
  /// by the same rule. (Its name, like its key, is from when the hub still picked a best-rated service.)
  Future<int> spotlightMinRatings(Session session) =>
      _settings.wholeNumber(session, SettingKeys.spotlightMinRatings);

  // ---------------------------------------------------------------------------------------------------------
  // A listing's sale: who may be named as its buyer, whether the sale is locked, and the buyer's ask
  // ---------------------------------------------------------------------------------------------------------

  /// Who [listing]'s seller may name as its buyer. A plain listing: every student who chatted with the seller
  /// about it, where both wrote, and every student whose Looking For request this listing answers and with whom
  /// the seller chatted through that request, where both wrote; each student once, the most recent chat first.
  /// An auction ([auction]): its winner only, once it closed with one.
  Future<List<SaleCandidate>> saleCandidates(
    Session session,
    Listing listing,
    Auction? auction, {
    Transaction? tx,
  }) async => [
    for (final c in await saleCandidateRoutes(
      session,
      listing,
      auction,
      tx: tx,
    ))
      SaleCandidate(studentId: c.studentId, username: c.username),
  ];

  /// [saleCandidates], each with the way the two met: [SaleRoute.viaPostId] is null for a chat about the listing
  /// itself (preferred when a student came both ways), else the buyer's request the seller answered.
  Future<List<SaleRoute>> saleCandidateRoutes(
    Session session,
    Listing listing,
    Auction? auction, {
    Transaction? tx,
  }) async {
    if (auction != null) {
      final winnerId = auction.winnerId;
      if (auction.status != AuctionStatus.closed || winnerId == null) {
        return const [];
      }
      final winner = await Student.db.findById(
        session,
        winnerId,
        transaction: tx,
      );
      return [
        if (winner != null && winnerId != listing.sellerId)
          (
            studentId: winnerId,
            username: winner.username,
            viaPostId: null,
            lastAt: DateTime.utc(0),
          ),
      ];
    }
    final byListing = await session.db.unsafeQuery(
      'SELECT s.id, s.username, max(c.last_message_at) FROM conversation c '
      'JOIN conversation_participant p ON p.conversation_id = c.id '
      'JOIN student s ON s.id = p.student_id '
      "WHERE c.context_kind = 'listing' AND c.context_id = @listing "
      'AND s.id <> @owner '
      '${_bothWroteBy('s.id', '@owner')} '
      'GROUP BY s.id, s.username',
      parameters: QueryParameters.named({
        'listing': listing.id,
        'owner': listing.sellerId,
      }),
      transaction: tx,
    );
    // The second way two students meet: the buyer asked on the Bounty Board, LCM showed the seller that this
    // listing answers it, and the seller messaged them from the request. That chat belongs to the request.
    final byRequest = await _requestChats(session, listing, tx: tx);
    final matching = await _lookingForMatches.matchingAmong(
      session,
      listing.id!,
      {for (final r in byRequest) r.postId},
      tx: tx,
    );
    final routes = <int, SaleRoute>{};
    for (final row in byListing) {
      final id = row[0] as int;
      routes[id] = (
        studentId: id,
        username: row[1] as String,
        viaPostId: null,
        lastAt: (row[2] as DateTime).toUtc(),
      );
    }
    for (final r in byRequest) {
      if (!matching.contains(r.postId)) continue;
      final known = routes[r.studentId];
      if (known != null && known.viaPostId == null) {
        // Came both ways: listed once, by the listing's own chat, at the latest of the two.
        if (r.lastAt.isAfter(known.lastAt)) {
          routes[r.studentId] = (
            studentId: known.studentId,
            username: known.username,
            viaPostId: null,
            lastAt: r.lastAt,
          );
        }
        continue;
      }
      if (known == null || r.lastAt.isAfter(known.lastAt)) {
        routes[r.studentId] = (
          studentId: r.studentId,
          username: r.username,
          viaPostId: r.postId,
          lastAt: r.lastAt,
        );
      }
    }
    final list = routes.values.toList()
      ..sort((a, b) {
        final byTime = b.lastAt.compareTo(a.lastAt);
        return byTime != 0 ? byTime : a.studentId.compareTo(b.studentId);
      });
    return list;
  }

  /// The chats through a Looking For request of another student's, between that requester and [listing]'s
  /// seller, where both wrote: one row per request, with its latest message. Only the requester counts as the
  /// buyer; [buyerId] narrows it to one student, [postId] to one request.
  Future<List<({int studentId, String username, int postId, DateTime lastAt})>>
  _requestChats(
    Session session,
    Listing listing, {
    int? buyerId,
    int? postId,
    Transaction? tx,
  }) async {
    final rows = await session.db.unsafeQuery(
      'SELECT s.id, s.username, lp.id, max(c.last_message_at) '
      'FROM conversation c '
      "JOIN looking_for_post lp ON c.context_kind = 'looking_for' "
      'AND lp.id = c.context_id '
      'JOIN student s ON s.id = lp.requester_id '
      'WHERE lp.college_id = @college AND s.id <> @owner '
      '${buyerId == null ? '' : 'AND s.id = @buyer '}'
      '${postId == null ? '' : 'AND lp.id = @post '}'
      '${_bothWroteBy('s.id', '@owner')} '
      'GROUP BY s.id, s.username, lp.id',
      parameters: QueryParameters.named({
        'college': listing.collegeId,
        'owner': listing.sellerId,
        'buyer': ?buyerId,
        'post': ?postId,
      }),
      transaction: tx,
    );
    return [
      for (final row in rows)
        (
          studentId: row[0] as int,
          username: row[1] as String,
          postId: row[2] as int,
          lastAt: (row[3] as DateTime).toUtc(),
        ),
    ];
  }

  /// The chat rule for a conversation `c` with SQL expressions for the buyer and the seller: both are in it and
  /// each has written in it (a status line LCM wrote is nobody's writing).
  static String _bothWroteBy(String buyer, String seller) =>
      'AND EXISTS (SELECT 1 FROM conversation_participant bp '
      '  WHERE bp.conversation_id = c.id AND bp.student_id = $buyer) '
      'AND EXISTS (SELECT 1 FROM conversation_participant sp '
      '  WHERE sp.conversation_id = c.id AND sp.student_id = $seller) '
      'AND EXISTS (SELECT 1 FROM message bm '
      "  WHERE bm.conversation_id = c.id AND bm.sender_id = $buyer AND bm.kind = 'text') "
      'AND EXISTS (SELECT 1 FROM message sm '
      "  WHERE sm.conversation_id = c.id AND sm.sender_id = $seller AND sm.kind = 'text')";

  /// True once the buyer has rated the seller for this sale: a rating based on [listing] (a plain sale) or on
  /// [auction] exists, removed or not. The seller can then no longer change who bought it or what became of it,
  /// so a rating cannot be erased by un-naming its writer. An auction's winner may rate before the seller has said
  /// anything; the seller can then still say it was handed over to them.
  Future<bool> saleRated(
    Session session,
    Transaction? tx,
    Listing listing,
    Auction? auction,
  ) async {
    final kind = auction != null
        ? RatingBasisKind.auction
        : RatingBasisKind.sale;
    final id = auction != null ? auction.id! : listing.id!;
    return await Rating.db.count(
          session,
          where: (t) =>
              t.ratedStudentId.equals(listing.sellerId) &
              t.basedOnKind.equals(kind) &
              t.basedOnId.equals(id),
          transaction: tx,
        ) >
        0;
  }

  /// Asks [buyerId] to rate [listing]'s seller, inside the seller's transaction [tx] that just named them (a
  /// plain listing) or marked the auction handed over to them ([auction]). Returns the notification, for pushing
  /// after the commit, or null when none was due: staff removed the buyer's rating of this seller, they already
  /// hold an unanswered ask about this listing, or, for an auction, no chat where both wrote exists yet, they
  /// already rated the seller for it, or they were asked about it before.
  Future<Notification?> askSaleBuyer(
    Session session,
    Transaction tx, {
    required Listing listing,
    required Auction? auction,
    required int buyerId,
  }) async {
    // The same lock as [createDueAsks], so a read of the buyer's notifications at this moment cannot ask twice.
    await _lockAsksOf(session, tx, buyerId);
    final earlier = await _ratingBy(
      session,
      buyerId,
      studentId: listing.sellerId,
      tx: tx,
    );
    if (earlier?.removedAt != null) return null;
    final asked = await Notification.db.count(
      session,
      where: (t) =>
          t.recipientId.equals(buyerId) &
          t.kind.equals(NotificationKind.rating_ask) &
          t.subjectKind.equals(NotificationSubjectKind.listing) &
          t.subjectId.equals(listing.id!),
      transaction: tx,
    );
    if (asked > 0) return null;
    if (auction != null &&
        (await saleRated(session, tx, listing, auction) ||
            !await _listingChatExists(
              session,
              listing,
              buyerId: buyerId,
              tx: tx,
            ))) {
      return null;
    }
    return _notifications.addInTransaction(
      session,
      tx,
      recipientId: buyerId,
      actorId: null,
      kind: NotificationKind.rating_ask,
      subjectKind: NotificationSubjectKind.listing,
      subjectId: listing.id!,
    );
  }

  /// Removes [studentId]'s unanswered "rate the seller" ask about [listingId]: they rated, or the seller named
  /// someone else.
  Future<void> withdrawSaleAsk(
    Session session,
    Transaction tx,
    int studentId,
    int listingId,
  ) async {
    await Notification.db.deleteWhere(
      session,
      where: (t) =>
          t.recipientId.equals(studentId) &
          t.kind.equals(NotificationKind.rating_ask) &
          t.subjectKind.equals(NotificationSubjectKind.listing) &
          t.subjectId.equals(listingId),
      transaction: tx,
    );
  }

  /// Locks the chat through the Looking For request [postId] between [buyerId] and [listing]'s seller for the
  /// rest of [tx], and says whether there is one. A buyer met through a request rates the seller in that chat, so
  /// the seller's "sold to" and the hourly clean-up's delete of a chat both students deleted take turns at its row
  /// (messaging_service.dart, sweepDeletedByBoth). Either the clean-up waits, and once the sale is saved finds the
  /// chat held by it; or this waits, finds the chat gone and answers false. The caller holds the listing's row
  /// and takes the chat after it, as [lockWinnerChats] does. FOR KEY SHARE, the lightest lock a delete waits for:
  /// a message being sent in the chat does not wait for it.
  Future<bool> lockRequestChat(
    Session session,
    Transaction tx,
    Listing listing, {
    required int postId,
    required int buyerId,
  }) async {
    final rows = await session.db.unsafeQuery(
      'SELECT c.id FROM conversation c '
      "WHERE c.context_kind = 'looking_for' AND c.context_id = @post "
      'AND EXISTS (SELECT 1 FROM conversation_participant bp '
      '  WHERE bp.conversation_id = c.id AND bp.student_id = @buyer) '
      'AND EXISTS (SELECT 1 FROM conversation_participant sp '
      '  WHERE sp.conversation_id = c.id AND sp.student_id = @seller) '
      'ORDER BY c.id FOR KEY SHARE OF c',
      parameters: QueryParameters.named({
        'post': postId,
        'buyer': buyerId,
        'seller': listing.sellerId,
      }),
      transaction: tx,
    );
    return rows.isNotEmpty;
  }

  /// Locks the winner's chats about [listing] for the rest of [tx], so that a message of theirs and the seller's
  /// "did not sell" take turns: every message updates its chat's row (messaging_service.dart, _save). The caller
  /// holds the listing's row, as everyone does who starts a chat about it. FOR NO KEY UPDATE, the lock that update
  /// takes itself. Read [winnerWroteSinceClose] after this, never before.
  Future<void> lockWinnerChats(
    Session session,
    Transaction tx,
    Listing listing,
    Auction auction,
  ) async {
    await session.db.unsafeQuery(
      'SELECT c.id FROM conversation c '
      "WHERE c.context_kind = 'listing' AND c.context_id = @listing "
      'AND EXISTS (SELECT 1 FROM conversation_participant p '
      '  WHERE p.conversation_id = c.id AND p.student_id = @winner) '
      'ORDER BY c.id FOR NO KEY UPDATE OF c',
      parameters: QueryParameters.named({
        'listing': listing.id,
        'winner': auction.winnerId,
      }),
      transaction: tx,
    );
  }

  /// True when the auction's winner has sent a message of their own in a chat about the listing since the auction
  /// ended (at or after auction.closedAt).
  Future<bool> winnerWroteSinceClose(
    Session session,
    Transaction? tx,
    Listing listing,
    Auction auction,
  ) async {
    final winnerId = auction.winnerId;
    final closedAt = auction.closedAt;
    if (winnerId == null || closedAt == null) return false;
    // Text only: the "won" line LCM wrote is of kind status and is nobody's answer.
    final rows = await session.db.unsafeQuery(
      'SELECT 1 FROM conversation c JOIN message m ON m.conversation_id = c.id '
      "WHERE c.context_kind = 'listing' AND c.context_id = @listing "
      "AND m.sender_id = @winner AND m.kind = 'text' "
      'AND m.created_at >= @closed::timestamp LIMIT 1',
      parameters: QueryParameters.named({
        'listing': listing.id,
        'winner': winnerId,
        'closed': _sqlTime(closedAt),
      }),
      transaction: tx,
    );
    return rows.isNotEmpty;
  }

  /// Ends the winner's right to rate for an auction marked unsold: removes their unanswered ask and tells them
  /// once. Returns the notice when one was saved.
  Future<Notification?> endWinnerRight(
    Session session,
    Transaction tx, {
    required Listing listing,
    required Auction auction,
  }) async {
    final winnerId = auction.winnerId!;
    // The lock createDueAsks takes, so the winner reading their bell now cannot add an ask back.
    await _lockAsksOf(session, tx, winnerId);
    await withdrawSaleAsk(session, tx, winnerId, listing.id!);
    final told = await Notification.db.findFirstRow(
      session,
      where: (t) => _unsoldNoticeOf(t, winnerId, auction.id!),
      transaction: tx,
    );
    if (told != null) return null;
    return _notifications.addInTransaction(
      session,
      tx,
      recipientId: winnerId,
      actorId: null,
      kind: NotificationKind.auction_closed,
      subjectKind: NotificationSubjectKind.auction,
      subjectId: auction.id!,
    );
  }

  /// The winner's "marked as not sold" notice. A winner is told of the end itself with auction_won, so the only
  /// auction_closed notice they can have about an auction they won is this one.
  static Expression _unsoldNoticeOf(
    NotificationTable t,
    int winnerId,
    int auctionId,
  ) =>
      t.recipientId.equals(winnerId) &
      t.kind.equals(NotificationKind.auction_closed) &
      t.subjectKind.equals(NotificationSubjectKind.auction) &
      t.subjectId.equals(auctionId);

  /// The other way round, for an auction the seller changes back from "not sold": removes the winner's "marked as
  /// not sold" notice, as [withdrawSaleAsk] removes an ask.
  Future<void> withdrawUnsoldNotice(
    Session session,
    Transaction tx, {
    required Auction auction,
  }) async {
    final winnerId = auction.winnerId;
    if (winnerId == null) return;
    await Notification.db.deleteWhere(
      session,
      where: (t) => _unsoldNoticeOf(t, winnerId, auction.id!),
      transaction: tx,
    );
  }

  /// The chat each "rate the seller" ask of [buyerId] opens, by listing id: of the listings [listingIds], a chat in
  /// which [buyerId] and its seller have both written (the chat a rating of the seller needs). A sale the seller
  /// recorded as made through the buyer's Looking For request ([Listing.saleViaPostId]) opens that request's chat
  /// between the two; any other sale opens the newest chat about the listing itself. A listing with no such chat
  /// is left out. The app opens it with the rating sheet up.
  Future<Map<int, int>> saleAskChats(
    Session session, {
    required int buyerId,
    required Set<int> listingIds,
  }) async {
    if (listingIds.isEmpty) return const {};
    final rows = await session.db.unsafeQuery(
      'SELECT DISTINCT ON (l.id) l.id, c.id FROM listing l '
      'JOIN conversation c ON '
      "(c.context_kind = 'listing' AND c.context_id = l.id) OR "
      "(c.context_kind = 'looking_for' AND c.context_id = l.sale_via_post_id "
      ' AND l.sold_to_id = @buyer '
      ' AND EXISTS (SELECT 1 FROM looking_for_post lp '
      '   WHERE lp.id = l.sale_via_post_id AND lp.requester_id = @buyer)) '
      'WHERE l.id = ANY(@listings::bigint[]) '
      '${_bothWroteBy('@buyer', 'l.seller_id')} '
      "ORDER BY l.id, (c.context_kind = 'looking_for') DESC, "
      'c.last_message_at DESC, c.id DESC',
      parameters: QueryParameters.named({
        'listings': listingIds.toList(),
        'buyer': buyerId,
      }),
    );
    return {for (final r in rows) r[0] as int: r[1] as int};
  }

  /// The lock that makes the asks of one student take turns. The two-number form of the lock: its numbers never
  /// meet the one-number locks the server takes elsewhere.
  Future<void> _lockAsksOf(Session session, Transaction tx, int studentId) =>
      session.db.unsafeExecute(
        'SELECT pg_advisory_xact_lock(4117202, '
        '(@student::bigint % 2147483647)::int)',
        parameters: QueryParameters.named({'student': studentId}),
        transaction: tx,
      );

  // ---------------------------------------------------------------------------------------------------------
  // The ask
  // ---------------------------------------------------------------------------------------------------------

  /// Creates the "rate this service" notifications now due to [student]: one per service, a day after a chat
  /// about it began in which both they and its owner wrote, when they have not rated it and were never asked
  /// about it. Only chats begun in the last 30 days are looked at. Also the "rate the seller" asks of auctions
  /// [student] won: one per auction, three days after it closed, once a chat about its listing exists where both
  /// they and the seller wrote, when they have not rated the seller for it and were never asked about it (the
  /// seller's marking it handed over asks sooner, [askSaleBuyer]). There is no scheduler, so this runs when the
  /// student reads their notifications; a lock per student makes two reads at once take turns, so the second
  /// finds the first one's notifications and adds none.
  Future<void> createDueAsks(Session session, Student student) async {
    if (student.onboardingCompletedAt == null) return;
    final now = clock().toUtc();
    final asked = await session.db.transaction((tx) async {
      await _lockAsksOf(session, tx, student.id!);
      final dueSales = await session.db.unsafeQuery(
        _dueSaleAsksSql,
        parameters: QueryParameters.named({
          'me': student.id,
          'closedBy': _sqlTime(now.subtract(saleAskAfter)),
        }),
        transaction: tx,
      );
      final due = await session.db.unsafeQuery(
        _dueAsksSql,
        parameters: QueryParameters.named({
          'me': student.id,
          'college': student.collegeId,
          'from': _sqlTime(now.subtract(askLookback)),
          'until': _sqlTime(now.subtract(askAfter)),
        }),
        transaction: tx,
      );
      return [
        for (final row in due)
          await _notifications.addInTransaction(
            session,
            tx,
            recipientId: student.id!,
            actorId: null,
            kind: NotificationKind.rating_ask,
            subjectKind: NotificationSubjectKind.service,
            subjectId: row[0] as int,
          ),
        for (final row in dueSales)
          await _notifications.addInTransaction(
            session,
            tx,
            recipientId: student.id!,
            actorId: null,
            kind: NotificationKind.rating_ask,
            subjectKind: NotificationSubjectKind.listing,
            subjectId: row[0] as int,
          ),
      ];
    });
    for (final notification in asked) {
      await _notifications.queuePushIfWanted(session, notification);
    }
  }

  /// The services @me is due to be asked about: of @me's college, approved, not @me's own, with a chat begun
  /// between @from and @until in which @me and the owner both wrote, not rated by @me (a removed rating counts as
  /// rated) and never asked about before.
  static const _dueAsksSql =
      'SELECT DISTINCT s.id FROM conversation c '
      'JOIN service s ON s.id = c.context_id '
      "WHERE c.context_kind = 'service' "
      'AND c.created_at >= @from::timestamp AND c.created_at <= @until::timestamp '
      'AND s.college_id = @college AND s.owner_id <> @me '
      "AND s.status IN ('available', 'unlisted') "
      'AND EXISTS (SELECT 1 FROM conversation_participant p '
      '  WHERE p.conversation_id = c.id AND p.student_id = @me) '
      'AND EXISTS (SELECT 1 FROM conversation_participant p '
      '  WHERE p.conversation_id = c.id AND p.student_id = s.owner_id) '
      'AND EXISTS (SELECT 1 FROM message m '
      "  WHERE m.conversation_id = c.id AND m.sender_id = @me AND m.kind = 'text') "
      'AND EXISTS (SELECT 1 FROM message m '
      "  WHERE m.conversation_id = c.id AND m.sender_id = s.owner_id AND m.kind = 'text') "
      'AND NOT EXISTS (SELECT 1 FROM rating r '
      '  WHERE r.rater_id = @me AND r.service_id = s.id) '
      'AND NOT EXISTS (SELECT 1 FROM notification n '
      "  WHERE n.recipient_id = @me AND n.kind = 'rating_ask' "
      "  AND n.subject_kind = 'service' AND n.subject_id = s.id) "
      'ORDER BY s.id';

  /// The listings of the auctions @me won that are due an ask: closed at or before @closedBy, not @me's own, not
  /// marked by the seller as not sold, with
  /// a chat about the listing where @me and the seller both wrote, not rated by @me for this auction, no rating
  /// of the seller by @me that staff removed, and never asked about before.
  static final _dueSaleAsksSql =
      'SELECT l.id FROM auction a '
      'JOIN listing l ON l.id = a.listing_id '
      "WHERE a.status = 'closed' AND a.winner_id = @me "
      'AND a.closed_at <= @closedBy::timestamp '
      'AND l.seller_id <> @me '
      "AND l.sale_outcome IS DISTINCT FROM 'did_not_sell' "
      'AND EXISTS (SELECT 1 FROM conversation c '
      "  WHERE c.context_kind = 'listing' AND c.context_id = l.id "
      '  ${_bothWroteBy('@me', 'l.seller_id')}) '
      'AND NOT EXISTS (SELECT 1 FROM rating r '
      '  WHERE r.rater_id = @me AND r.rated_student_id = l.seller_id '
      '  AND (r.removed_at IS NOT NULL '
      "    OR (r.based_on_kind = 'auction' AND r.based_on_id = a.id))) "
      'AND NOT EXISTS (SELECT 1 FROM notification n '
      "  WHERE n.recipient_id = @me AND n.kind = 'rating_ask' "
      "  AND n.subject_kind = 'listing' AND n.subject_id = l.id) "
      'ORDER BY l.id';

  /// A time as SQL text in UTC with no zone, the way Serverpod stores timestamps.
  static String _sqlTime(DateTime time) =>
      time.toUtc().toIso8601String().replaceFirst('Z', '');
}
