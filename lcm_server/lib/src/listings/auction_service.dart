// Bidding: placing a bid, closing an auction, the sweep that closes the due ones, what a student may see of an
// auction, and the live event. The rules that touch no database are in auction_rules.dart and every sentence is in
// auction_words.dart. listings_service.dart imports this file; this file must not import that one.
//
// LOCKS, always taken in this order so no two writes wait for each other:
// the listing's row first, then its auction's row (both FOR UPDATE). No path locks an auction and then a listing.
// A bid takes only the auction's row; it reads the listing and the bidder's own row without a lock.
// Closing, canceling, the seller's edit, unlisting and deleting take both, so each meets a bid at the auction's row.
// Whoever comes second there waits, then reads the row again as the first one committed it.
import 'dart:io';

import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../messaging/messaging_service.dart';
import '../notifications/notifications_service.dart';
import '../recommendations/recommendations_service.dart';
import '../requests/requests_service.dart';
import '../shared/guard.dart';
import '../shared/rule_failure.dart';
import 'auction_rules.dart';
import 'auction_words.dart';

/// What the bid transaction hands to the code that runs after its commit: the answer, with the view built
/// inside the transaction; the auction's row as an accepted bid left it; the outbid notice, when one was saved;
/// and whether the bid was refused as "closed" on a row still stored open, which is then settled at once.
typedef _BidDecided = ({
  BidOutcome answer,
  Auction? updated,
  Notification? outbid,
  bool settle,
});

/// What the close transaction hands to the code that runs after its commit: the auction's row as it was closed,
/// the clock it was closed by, the "won" line when there is a winner, the winner's notice, and the notices of the
/// seller and of the students who bid and lost (all of one kind).
typedef _Closed = ({
  Auction auction,
  DateTime now,
  StatusLine? line,
  Notification? won,
  List<Notification> ended,
});

class AuctionService {
  const AuctionService();

  static const _accounts = AccountsService();
  static const _requests = RequestsService();
  static const _notifications = NotificationsService();
  static const _recommendations = RecommendationsService();
  static const _messaging = MessagingService();

  /// The name under which RequestsService keeps a bid's request ID.
  static const _bidOperation = 'placeBid';

  /// The channel an open listing page listens on for one auction's saved changes.
  static String channel(int auctionId) => 'lcm-auction-$auctionId';

  /// The bid transaction. It takes the bidder as an argument and never reads who is signed in, so an approved
  /// agent bid can call it later (export J).
  Future<BidOutcome> placeBid(
    Session session,
    Student bidder, {
    required int auctionId,
    required int amountCents,
    required String requestId,
  }) async {
    // Checked before the transaction, and thrown: nothing refused here is stored under the request ID.
    _requests.checkRequestId(requestId);
    checkBidAmount(amountCents);
    // College staff may not bid. A developer is a full student.
    if (!bidder.usesMarketAsStudent) {
      throw RuleFailure.forbidden(biddingForStudents);
    }
    // The bid's points and the half-life are read here: no setting is read while the transaction is open.
    final rules = await _recommendations.bidRulesNow(session);

    final _BidDecided decided;
    try {
      decided = await session.db.transaction((tx) async {
        // The auction's row lock is the first statement. A second bid on the same auction waits here.
        final auction = await Auction.db.findById(
          session,
          auctionId,
          transaction: tx,
          lockMode: LockMode.forUpdate,
        );
        if (auction == null) throw RuleFailure.forbidden();
        // The listing is read without a lock: every change of its status goes through the auction's row.
        // The college comes before the replay on purpose, so a student of another college learns nothing,
        // not even that a request ID exists.
        final listing = await Listing.db.findById(
          session,
          auction.listingId,
          transaction: tx,
        );
        if (listing == null || listing.collegeId != bidder.collegeId) {
          throw RuleFailure.forbidden();
        }

        // A repeated request ID gets its first decision back. It saves, publishes and pushes nothing.
        final stored = await _requests.find(
          session,
          tx,
          studentId: bidder.id!,
          operation: _bidOperation,
          requestId: requestId,
        );
        if (stored != null) {
          return (
            answer: await _replayed(
              session,
              stored,
              bidder,
              auction,
              listing,
              amountCents: amountCents,
              tx: tx,
            ),
            updated: null,
            outbid: null,
            settle: false,
          );
        }

        // The clock is read after the lock, so the stored deadline also decides for a bid that waited.
        final now = AuctionClock.now();

        // A refusal is returned, never thrown, so nothing is rolled back and its decision can be kept.
        final refusal = bidRefusal(
          auction,
          listing,
          bidderId: bidder.id!,
          amountCents: amountCents,
          now: now,
        );
        if (refusal != null) {
          // "You already lead" is not kept: the transaction then commits having written nothing.
          if (refusal.stored) {
            await _storeDecision(
              session,
              tx,
              bidder,
              requestId: requestId,
              auctionId: auctionId,
              amountCents: amountCents,
              outcome: refusal.outcome,
            );
          }
          return (
            answer: BidOutcome(
              outcome: refusal.outcome,
              auction: await viewOf(
                session,
                auction,
                listing,
                viewerId: bidder.id!,
                now: now,
                tx: tx,
              ),
              now: now,
            ),
            updated: null,
            outbid: null,
            settle:
                refusal.outcome.code == OutcomeCode.auction_closed &&
                auction.status == AuctionStatus.open,
          );
        }

        // Accepted. The bidder's own row is read again, with no lock: a bid can wait at the auction's lock
        // while a developer closes its account, and this read sees that. Nothing has been written yet.
        final self = await Student.db.findById(
          session,
          bidder.id!,
          transaction: tx,
        );
        if (self == null || self.deletedAt != null) {
          throw RuleFailure.forbidden('This account is closed.');
        }
        final bid = await Bid.db.insertRow(
          session,
          Bid(
            auctionId: auction.id!,
            bidderId: bidder.id!,
            amountCents: amountCents,
            seq: auction.lastBidSeq + 1,
            createdAt: now,
          ),
          transaction: tx,
        );
        final updated = await Auction.db.updateRow(
          session,
          auction.copyWith(
            currentBidCents: amountCents,
            leaderId: bidder.id,
            lastBidSeq: auction.lastBidSeq + 1,
          ),
          columns: (t) => [t.currentBidCents, t.leaderId, t.lastBidSeq],
          transaction: tx,
        );
        // A bidder follows the auction automatically.
        await _notifications.followAuctionInTransaction(
          session,
          tx,
          auctionId: auction.id!,
          studentId: bidder.id!,
          source: AuctionFollowSource.bid,
        );
        // The student who led until now is told. The seller is not told of each bid.
        final previousLeaderId = auction.leaderId;
        final outbid = previousLeaderId == null
            ? null
            : await _notifications.addInTransaction(
                session,
                tx,
                recipientId: previousLeaderId,
                actorId: null,
                kind: NotificationKind.outbid,
                subjectKind: NotificationSubjectKind.auction,
                subjectId: auction.id!,
              );
        // Bidding again answers the bidder's own "outbid" notice.
        await _notifications.markSubjectRead(
          session,
          recipientId: bidder.id!,
          subjectKind: NotificationSubjectKind.auction,
          subjectId: auction.id!,
          tx: tx,
        );
        await _recommendations.addPointsWith(
          session,
          tx,
          studentId: bidder.id!,
          categoryId: listing.categoryId,
          points: rules.points,
          halfLifeSeconds: rules.halfLifeSeconds,
        );
        final outcome = successOutcome();
        await _storeDecision(
          session,
          tx,
          bidder,
          requestId: requestId,
          auctionId: auctionId,
          amountCents: amountCents,
          outcome: outcome,
          bidId: bid.id,
        );
        // The view is built from the row as this transaction left it, not from the one locked above, which
        // still holds the old price and leader. "I bid" is known, so the view runs no read for it.
        return (
          answer: BidOutcome(
            outcome: outcome,
            auction: await viewOf(
              session,
              updated,
              listing,
              viewerId: bidder.id!,
              now: now,
              tx: tx,
              iBid: true,
            ),
            now: now,
            bidId: bid.id,
          ),
          updated: updated,
          outbid: outbid,
          settle: false,
        );
      });
    } on DatabaseException {
      // Two copies of one request for the SAME auction never get here: the second waits at the row lock and is
      // answered by the replay. This is reached when one request ID is sent for two different auctions at once
      // (the unique key of the stored answers stops the second), or when PostgreSQL ended the transaction.
      final stored = await _requests.findCommitted(
        session,
        studentId: bidder.id!,
        operation: _bidOperation,
        requestId: requestId,
      );
      if (stored == null) rethrow;
      final auction = await Auction.db.findById(session, auctionId);
      final listing = auction == null
          ? null
          : await Listing.db.findById(session, auction.listingId);
      if (auction == null ||
          listing == null ||
          listing.collegeId != bidder.collegeId) {
        throw RuleFailure.forbidden();
      }
      return _replayed(
        session,
        stored,
        bidder,
        auction,
        listing,
        amountCents: amountCents,
      );
    }

    // Committed. An event always announces something saved, and nothing below can change the answer.
    final updated = decided.updated;
    if (updated != null) {
      await afterCommit(
        session,
        'placeBid: the event of auction $auctionId',
        () => publish(session, eventOf(updated, decided.answer.now)),
      );
      final outbid = decided.outbid;
      if (outbid != null) {
        await afterCommit(
          session,
          'placeBid: the outbid push of auction $auctionId',
          () => _notifications.queuePushIfWanted(session, outbid),
        );
      }
    }
    if (!decided.settle) return decided.answer;

    // Refused as closed on a row still stored open: it is settled now, so the late bidder and everyone
    // watching learn the result at once and not at the next sweep. Whether this call closed it or another
    // closer won, the auction is read again and the answer carries it as it now stands.
    try {
      await closeIfDue(session, auctionId);
      final auction = await Auction.db.findById(session, auctionId);
      final listing = auction == null
          ? null
          : await Listing.db.findById(session, auction.listingId);
      if (auction == null || listing == null) return decided.answer;
      final now = AuctionClock.now();
      return decided.answer.copyWith(
        auction: await viewOf(
          session,
          auction,
          listing,
          viewerId: bidder.id!,
          now: now,
        ),
        now: now,
      );
    } catch (error, stackTrace) {
      session.log(
        'placeBid: closing auction $auctionId failed: ${error.runtimeType}',
        level: LogLevel.error,
        stackTrace: stackTrace,
      );
      return decided.answer;
    }
  }

  /// Keeps a bid's decision under its request ID, in the bid's own transaction: whole numbers and text only.
  Future<void> _storeDecision(
    Session session,
    Transaction tx,
    Student bidder, {
    required String requestId,
    required int auctionId,
    required int amountCents,
    required Outcome outcome,
    int? bidId,
  }) => _requests.store(
    session,
    tx,
    studentId: bidder.id!,
    operation: _bidOperation,
    requestId: requestId,
    result: {
      'auctionId': auctionId,
      'amountCents': amountCents,
      'code': outcome.code.name,
      'reason': outcome.reason,
      'bidId': bidId,
    },
  );

  /// The answer to a repeated request ID: the first decision, with the auction as it stands now. Refused when
  /// the ID was first used for another auction or another amount.
  Future<BidOutcome> _replayed(
    Session session,
    Map<String, dynamic> stored,
    Student bidder,
    Auction auction,
    Listing listing, {
    required int amountCents,
    Transaction? tx,
  }) async {
    if (stored['auctionId'] != auction.id ||
        stored['amountCents'] != amountCents) {
      throw RuleFailure.invalid('requestId', requestIdUsed);
    }
    final now = AuctionClock.now();
    return BidOutcome(
      outcome: Outcome(
        code: OutcomeCode.values.byName(stored['code'] as String),
        reason: stored['reason'] as String?,
      ),
      auction: await viewOf(
        session,
        auction,
        listing,
        viewerId: bidder.id!,
        now: now,
        tx: tx,
      ),
      now: now,
      bidId: stored['bidId'] as int?,
    );
  }

  /// Closes the auction if it is stored open and its deadline has come. True when THIS call closed it.
  /// Opens its own transaction. Never call it from inside another transaction.
  Future<bool> closeIfDue(Session session, int auctionId) async {
    // A plain read first: an auction that is not due costs no transaction and no lock.
    final auction = await Auction.db.findById(session, auctionId);
    if (auction == null ||
        auction.status != AuctionStatus.open ||
        AuctionClock.now().isBefore(auction.endsAt)) {
      return false;
    }

    final closed = await session.db.transaction<_Closed?>((tx) async {
      // The listing first, then the auction. The listing's lock is the one a new chat takes, so the "won" line
      // and a first message can never make two chats.
      final listing = await Listing.db.findById(
        session,
        auction.listingId,
        transaction: tx,
        lockMode: LockMode.forUpdate,
      );
      if (listing == null) return null;
      final locked = await Auction.db.findById(
        session,
        auctionId,
        transaction: tx,
        lockMode: LockMode.forUpdate,
      );
      if (locked == null) return null;
      // The clock is read after the lock, and the row is judged again: someone else closed it first, or the
      // seller of a bid-free auction moved its deadline. Everything below goes by the LOCKED row, never by
      // the one read above: a last bid may have been saved while this call waited.
      final now = AuctionClock.now();
      if (locked.status != AuctionStatus.open || now.isBefore(locked.endsAt)) {
        return null;
      }
      final hasWinner = locked.lastBidSeq > 0 && locked.leaderId != null;
      final winnerId = hasWinner ? locked.leaderId : null;
      // closedAt is the deadline itself, not the moment of this close: the three-day rules start on time
      // even when a close ran late.
      final saved = await Auction.db.updateRow(
        session,
        locked.copyWith(
          status: AuctionStatus.closed,
          closedAt: locked.endsAt,
          winnerId: winnerId,
        ),
        columns: (t) => [t.status, t.closedAt, t.winnerId],
        transaction: tx,
      );

      // The notices, saved with their cause. None names another student: actorId is null on every one.
      Future<Notification> tell(int recipientId, NotificationKind kind) =>
          _notifications.addInTransaction(
            session,
            tx,
            recipientId: recipientId,
            actorId: null,
            kind: kind,
            subjectKind: NotificationSubjectKind.auction,
            subjectId: auctionId,
          );
      if (winnerId == null) {
        // No bid: only the seller is told.
        final toSeller = await tell(
          listing.sellerId,
          NotificationKind.auction_closed,
        );
        return (
          auction: saved,
          now: now,
          line: null,
          won: null,
          ended: [toSeller],
        );
      }
      // The winner, the seller, and the students who bid and lost. Followers who never bid are not told.
      final won = await tell(winnerId, NotificationKind.auction_won);
      final toSeller = await tell(
        listing.sellerId,
        NotificationKind.auction_closed,
      );
      final toLosers = await _notifications.addManyInTransaction(
        session,
        tx,
        recipientIds: await bidderIds(session, tx, auctionId, except: winnerId),
        actorId: null,
        kind: NotificationKind.auction_closed,
        subjectKind: NotificationSubjectKind.auction,
        subjectId: auctionId,
      );
      // The "won" line, in the chat the seller and the winner have about the listing, or a new one. It counts
      // as unread for the seller only, because the winner's own bid caused it.
      final winner = (await _accounts.studentsById(session, {
        winnerId,
      }, tx: tx))[winnerId]!;
      final line = await _messaging.statusLineLocked(
        session,
        tx,
        contextKind: ConversationContextKind.listing,
        contextId: listing.id!,
        collegeId: listing.collegeId,
        ownerId: listing.sellerId,
        otherId: winnerId,
        causedById: winnerId,
        body: wonLine(
          winner: winner.username,
          amountCents: locked.currentBidCents!,
        ),
        at: now,
      );
      return (
        auction: saved,
        now: now,
        line: line,
        won: won,
        ended: [toSeller, ...toLosers],
      );
    });
    if (closed == null) return false;

    // Committed. Each event and push goes out on its own, and none can change the answer.
    final line = closed.line;
    if (line != null) {
      await afterCommit(
        session,
        'closeIfDue: the "won" line of auction $auctionId',
        () => _messaging.publishStatusLine(session, line),
      );
    }
    await afterCommit(
      session,
      'closeIfDue: the event of auction $auctionId',
      () => publish(session, eventOf(closed.auction, closed.now)),
    );
    // One call for each kind of notice.
    final won = closed.won;
    if (won != null) {
      await afterCommit(
        session,
        'closeIfDue: the winner\'s push of auction $auctionId',
        () => _notifications.queuePushesIfWanted(session, [won]),
      );
    }
    await afterCommit(
      session,
      'closeIfDue: the "ended" pushes of auction $auctionId',
      () => _notifications.queuePushesIfWanted(session, closed.ended),
    );
    return true;
  }

  /// [closeIfDue] for the calls that settle an auction before their own work: a close that fails is written to
  /// the session's log, type only, and the caller goes on with the row as it is.
  Future<void> _closeQuietly(Session session, int auctionId) async {
    try {
      await closeIfDue(session, auctionId);
    } catch (error) {
      session.log(
        'Auction $auctionId was not closed: ${error.runtimeType}.',
        level: LogLevel.warning,
      );
    }
  }

  /// The listing's auction, settled first if it was due. Never throws: a failed close is logged and the row is
  /// returned as it is. Null when the listing has no auction.
  Future<Auction?> settledAuctionOf(Session session, int listingId) async {
    Auction? auction;
    try {
      auction = await Auction.db.findFirstRow(
        session,
        where: (t) => t.listingId.equals(listingId),
      );
      // Not due: one read and nothing else.
      if (auction == null ||
          auction.status != AuctionStatus.open ||
          AuctionClock.now().isBefore(auction.endsAt)) {
        return auction;
      }
      await _closeQuietly(session, auction.id!);
      // Read again: this call closed it, or another closer did a moment before.
      return await Auction.db.findById(session, auction.id!) ?? auction;
    } catch (error) {
      session.log(
        'The auction of listing $listingId was not settled: '
        '${error.runtimeType}.',
        level: LogLevel.warning,
      );
      return auction;
    }
  }

  /// Settles the due auctions the student [studentId] sells or has bid on, 20 at most. Never throws.
  Future<void> settleFor(Session session, int studentId) async {
    try {
      final rows = await session.db.unsafeQuery(
        'SELECT a.id FROM auction a JOIN listing l ON l.id = a.listing_id '
        "WHERE a.status = 'open' AND a.ends_at <= @now::timestamp "
        'AND (l.seller_id = @student OR EXISTS (SELECT 1 FROM bid b '
        'WHERE b.auction_id = a.id AND b.bidder_id = @student)) '
        'ORDER BY a.ends_at, a.id LIMIT 20',
        parameters: QueryParameters.named({
          'now': auctionSqlTime(AuctionClock.now()),
          'student': studentId,
        }),
      );
      for (final row in rows) {
        await _closeQuietly(session, row[0] as int);
      }
    } catch (error) {
      session.log(
        'The due auctions of student $studentId were not read: '
        '${error.runtimeType}.',
        level: LogLevel.warning,
      );
    }
  }

  /// The timer's work: closes every due auction, oldest deadline first, [limit] at most. Returns the ids it
  /// closed. [closeOne] is for tests only.
  Future<List<int>> sweep(
    Session session, {
    int limit = 50,
    Future<bool> Function(Session session, int auctionId)? closeOne,
  }) async {
    final rows = await session.db.unsafeQuery(
      "SELECT id FROM auction WHERE status = 'open' "
      'AND ends_at <= @now::timestamp ORDER BY ends_at, id LIMIT @limit',
      parameters: QueryParameters.named({
        'now': auctionSqlTime(AuctionClock.now()),
        'limit': limit,
      }),
    );
    final closed = <int>[];
    for (final row in rows) {
      final id = row[0] as int;
      // One auction that fails never stops the next. The line names the id and the error's type, never its
      // text: a database error can quote the values of the failed statement.
      try {
        if (await (closeOne ?? closeIfDue)(session, id)) closed.add(id);
      } catch (error) {
        stderr.writeln(
          'LCM auction closer: auction $id was not closed: '
          '${error.runtimeType}.',
        );
      }
    }
    return closed;
  }

  /// The auction as [viewer] may see it, with the server's clock.
  Future<AuctionResult> get(
    Session session,
    Student viewer,
    int auctionId,
  ) async {
    // Settled first, so a page opened the second an auction ends finds it closed. A failed close is logged
    // and the auction is shown as it is stored.
    try {
      await closeIfDue(session, auctionId);
    } catch (error, stackTrace) {
      session.log(
        'getAuction: closing auction $auctionId failed: ${error.runtimeType}',
        level: LogLevel.error,
        stackTrace: stackTrace,
      );
    }
    // The same words for every refusal: a missing auction, another college's, and one whose listing was taken
    // down unless the caller is its seller.
    final auction = await Auction.db.findById(session, auctionId);
    final listing = auction == null
        ? null
        : await Listing.db.findById(session, auction.listingId);
    if (auction == null ||
        listing == null ||
        listing.collegeId != viewer.marketCollegeId ||
        (listing.status == ListingStatus.unbrowsable &&
            listing.sellerId != viewer.id)) {
      throw RuleFailure.forbidden();
    }
    final now = AuctionClock.now();
    return AuctionResult(
      outcome: successOutcome(),
      auction: await viewOf(
        session,
        auction,
        listing,
        viewerId: viewer.id!,
        now: now,
      ),
      now: now,
    );
  }

  /// The one builder of a student's view of an auction. [iBid]: pass it when it is already known.
  Future<AuctionView> viewOf(
    Session session,
    Auction auction,
    Listing listing, {
    required int viewerId,
    required DateTime now,
    Transaction? tx,
    bool? iBid,
  }) async {
    final status = auctionStatusAt(auction, now);
    final isMine = listing.sellerId == viewerId;
    final winnerId = auction.status == AuctionStatus.closed
        ? auction.winnerId
        : null;
    return AuctionView(
      id: auction.id!,
      startingPriceCents: auction.startingPriceCents,
      minIncrementCents: auction.minIncrementCents,
      endsAt: auction.endsAt,
      // Stored open but past the deadline reads closed.
      status: status,
      currentBidCents: auction.currentBidCents,
      minimumNextBidCents: minimumNextBidCents(auction),
      bidCount: auction.lastBidSeq,
      iAmLeading: status == AuctionStatus.open && auction.leaderId == viewerId,
      listingId: listing.id,
      isMine: isMine,
      // The seller cannot bid, so no read is run for them.
      iBid: isMine
          ? false
          : iBid ??
                await Bid.db.findFirstRow(
                      session,
                      where: (t) =>
                          t.auctionId.equals(auction.id!) &
                          t.bidderId.equals(viewerId),
                      transaction: tx,
                    ) !=
                    null,
      iWon: winnerId != null && winnerId == viewerId,
      closedAt: auction.status == AuctionStatus.open ? null : auction.closedAt,
      // Bidders never see each other's names. The seller sees the winner's name at the end.
      winnerUsername: isMine && winnerId != null
          ? (await _accounts.studentsById(session, {
              winnerId,
            }, tx: tx))[winnerId]?.username
          : null,
      // The chat the "won" line was written into: for the seller and the winner only.
      conversationId: winnerId != null && (isMine || winnerId == viewerId)
          ? await _messaging.chatAbout(
              session,
              kind: ConversationContextKind.listing,
              contextId: listing.id!,
              studentId: winnerId,
              tx: tx,
            )
          : null,
    );
  }

  /// The views of several auctions at once, by auction id.
  Future<Map<int, AuctionView>> viewsById(
    Session session,
    Set<int> auctionIds, {
    required int viewerId,
    required DateTime now,
  }) async {
    if (auctionIds.isEmpty) return {};
    final auctions = await Auction.db.find(
      session,
      where: (t) => t.id.inSet(auctionIds),
    );
    if (auctions.isEmpty) return {};
    // Typed here: a set written inside inSet's own brackets is taken for a set of nullable ids and refused.
    final listingIds = <int>{for (final auction in auctions) auction.listingId};
    final listings = {
      for (final listing in await Listing.db.find(
        session,
        where: (t) => t.id.inSet(listingIds),
      ))
        listing.id!: listing,
    };
    // An auction that is gone has no entry. No refusal is applied: the one caller is the bell, whose rows are
    // the reader's own.
    final views = <int, AuctionView>{};
    for (final auction in auctions) {
      final listing = listings[auction.listingId];
      if (listing == null) continue;
      views[auction.id!] = await viewOf(
        session,
        auction,
        listing,
        viewerId: viewerId,
        now: now,
      );
    }
    return views;
  }

  /// The auction's public numbers, as [publish] sends them.
  AuctionEvent eventOf(Auction auction, DateTime now) => AuctionEvent(
    auctionId: auction.id!,
    listingId: auction.listingId,
    status: auctionStatusAt(auction, now),
    startingPriceCents: auction.startingPriceCents,
    minIncrementCents: auction.minIncrementCents,
    currentBidCents: auction.currentBidCents,
    minimumNextBidCents: minimumNextBidCents(auction),
    bidCount: auction.lastBidSeq,
    endsAt: auction.endsAt,
    closedAt: auction.status == AuctionStatus.open ? null : auction.closedAt,
    now: now,
  );

  /// The same event, from a view that was already built.
  AuctionEvent eventOfView(AuctionView view, DateTime now) => AuctionEvent(
    auctionId: view.id,
    listingId: view.listingId!,
    status: view.status,
    startingPriceCents: view.startingPriceCents,
    minIncrementCents: view.minIncrementCents,
    currentBidCents: view.currentBidCents,
    minimumNextBidCents: view.minimumNextBidCents,
    bidCount: view.bidCount,
    endsAt: view.endsAt,
    closedAt: view.closedAt,
    now: now,
  );

  /// The only place that posts to an auction's channel. Call it after the commit.
  Future<void> publish(Session session, AuctionEvent event) =>
      session.messages.postMessage(channel(event.auctionId), event);

  /// The distinct students with an accepted bid on the auction, without [except].
  Future<Set<int>> bidderIds(
    Session session,
    Transaction tx,
    int auctionId, {
    int? except,
  }) async {
    final rows = await session.db.unsafeQuery(
      'SELECT DISTINCT bidder_id FROM bid WHERE auction_id = @auction',
      parameters: QueryParameters.named({'auction': auctionId}),
      transaction: tx,
    );
    return {
      for (final row in rows)
        if (row[0] != except) row[0] as int,
    };
  }
}
