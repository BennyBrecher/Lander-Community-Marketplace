// Answering a Looking For post (claimRequest) and settling it with one of the students who answered
// (settleMyRequest), SDD 5.4 and 6.2.
//
// A claim is the start-conversation transaction (MessagingService.startLocked) with context looking_for, plus a
// bounty_claim row pointing at the message it sent and a bounty_claim notification to the requester. Settling
// locks the post, marks it settled with the claimant and the time, and has the Ratings module rate that student
// (RatingsService.rateSettledClaimant), all in one transaction: a second settle finds no open post and changes
// nothing.
//
// The rules and sentences are the practice copy's (app/lib/features/bounties/data/bounty_writes.dart, claim and
// settle). Notification kinds: the requester hears of a claim as bounty_claim (actor: the claimer); the student a
// post was settled with hears it as bounty_settled (actor: the requester; rows saved before export F hold
// bounty_claim, and the bell's endpoint sends each app the word it knows), plus student_rated from the Ratings
// module when a rating was written.
import 'package:serverpod/serverpod.dart' hide Message;

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../messaging/messaging_service.dart';
import '../notifications/notifications_service.dart';
import '../ratings/ratings_service.dart';
import '../recommendations/recommendations_service.dart';
import '../requests/requests_service.dart';
import '../shared/rule_failure.dart';
import '../shared/schema_extras.dart';
import 'businesses_contexts.dart';
import 'looking_for_rows.dart';
import 'looking_for_service.dart';

class LookingForClaims {
  const LookingForClaims();

  static const _requests = RequestsService();
  static const _messaging = MessagingService();
  static const _notifications = NotificationsService();
  static const _ratings = RatingsService();
  static const _recommendations = RecommendationsService();
  static const _posts = LookingForService();
  static const _claimOperation = 'claimRequest';

  // The practice copy's sentences (bounty_writes.dart).
  static const notOnYourBoard =
      "This request is not on your college's Bounty Board.";
  static const ownRequest =
      'This is your own request, so there is nobody to claim it from.';
  static String settledNoClaims(String requester) =>
      '$requester already settled this request, so it takes no more claims.';
  // The server cannot tell a post its requester took down from one that ran out (both are expired), so one
  // sentence covers both.
  static const closedNoClaims =
      'This request is no longer open, so it takes no more claims.';
  static const onlyOwnerSettles =
      'Only the student who posted this request can settle it.';
  static const alreadySettled = 'This request was already settled.';
  static const closedCannotSettle =
      'This request is closed, so it cannot be settled.';
  static const chooseHelper = 'Choose the student who helped you.';
  static const chooseStars = 'Choose how many stars to give, from 1 to 5.';

  /// What the settle answer says when staff removed the requester's earlier rating of the chosen student
  /// (settleRatingRemovedWords in bounty_writes.dart).
  static String ratingRemovedWords(String name, String? reason) {
    final why = (reason ?? '').trim();
    final said = why.isEmpty
        ? ''
        : ' Their reason: ${RegExp(r'[.!?]$').hasMatch(why) ? why : '$why.'}';
    return 'Staff removed your earlier rating of $name, so settling adds no '
        'rating.$said';
  }

  // ---------------------------------------------------------------------------------------------------------
  // Claiming
  // ---------------------------------------------------------------------------------------------------------

  /// [claimer] answers the post [postId] with [text] (BountyWrites.claim). Refused for a student of another
  /// college, the requester themselves, and a post that is settled, taken down or past its expiry. A first claim
  /// saves the message (in the claimer's earlier chat about this post if they have one, else a new one), the
  /// claim and the requester's notification. Claiming again succeeds and adds no claim and no claim notification;
  /// its text goes into the same chat as an ordinary message, as in the practice copy. Interest points come only
  /// with a new chat. A retry with the same request ID returns the first answer and saves nothing twice.
  Future<ClaimRequestResult> claim(
    Session session,
    Student claimer, {
    required int postId,
    required String text,
    required String requestId,
  }) async {
    _requests.checkRequestId(requestId);
    if (!claimer.usesMarketAsStudent) {
      throw RuleFailure.forbidden(LookingForService.studentsOnly);
    }
    final body = _messaging.validText(text);
    // Read before the transaction: no setting is read while one is open.
    final newChatRules = await _recommendations.conversationRulesNow(session);

    final ({
      ClaimRequestResult result,
      StartedConversation? started,
      Notification? claimNote,
    })
    saved;
    try {
      saved = await session.db.transaction((tx) async {
        // The lock is the one startConversation takes: two claims at once queue here.
        final post = await LookingForPost.db.findById(
          session,
          postId,
          transaction: tx,
          lockMode: LockMode.forUpdate,
        );
        if (post == null || post.collegeId != claimer.collegeId) {
          throw RuleFailure.forbidden(notOnYourBoard);
        }
        final stored = await _requests.find(
          session,
          tx,
          studentId: claimer.id!,
          operation: _claimOperation,
          requestId: requestId,
        );
        if (stored != null) {
          return (
            result: ClaimRequestResult.fromJson(stored),
            started: null,
            claimNote: null,
          );
        }
        if (post.requesterId == claimer.id) {
          throw RuleFailure.forbidden(ownRequest);
        }
        if (post.status == LookingForStatus.settled) {
          final requester = await Student.db.findById(
            session,
            post.requesterId,
            transaction: tx,
          );
          throw RuleFailure.forbidden(settledNoClaims(requester!.username));
        }
        if (!isOpenNow(post, DateTime.now().toUtc())) {
          throw RuleFailure.forbidden(closedNoClaims);
        }

        final earlier = await BountyClaim.db.findFirstRow(
          session,
          where: (t) =>
              t.postId.equals(post.id!) & t.claimantId.equals(claimer.id!),
          transaction: tx,
        );
        final started = await _messaging.startLocked(
          session,
          tx,
          claimer,
          contextKind: ConversationContextKind.looking_for,
          contextId: post.id!,
          context: LookingForContexts.contextOf(post),
          body: body,
          newChatRules: newChatRules,
        );
        Notification? claimNote;
        if (earlier == null) {
          await BountyClaim.db.insertRow(
            session,
            BountyClaim(
              postId: post.id!,
              claimantId: claimer.id!,
              messageId: started.message.id,
            ),
            transaction: tx,
          );
          claimNote = await _notifications.addInTransaction(
            session,
            tx,
            recipientId: post.requesterId,
            actorId: claimer.id,
            kind: NotificationKind.bounty_claim,
            subjectKind: NotificationSubjectKind.looking_for,
            subjectId: post.id!,
          );
        }
        final result = ClaimRequestResult(
          outcome: successOutcome(),
          postId: post.id,
          conversationId: started.conversationId,
          message: started.message,
        );
        await _requests.store(
          session,
          tx,
          studentId: claimer.id!,
          operation: _claimOperation,
          requestId: requestId,
          result: result.toJson(),
        );
        return (result: result, started: started, claimNote: claimNote);
      });
    } on DatabaseException {
      // Two copies of the same request ran at once and the other one committed; answer with what it saved.
      final stored = await _requests.findCommitted(
        session,
        studentId: claimer.id!,
        operation: _claimOperation,
        requestId: requestId,
      );
      if (stored != null) return ClaimRequestResult.fromJson(stored);
      rethrow;
    }
    // A replay publishes nothing: its first run already did.
    final started = saved.started;
    if (started != null) await _messaging.publishStarted(session, started);
    final claimNote = saved.claimNote;
    if (claimNote != null) {
      await _notifications.queuePushIfWanted(session, claimNote);
    }
    return saved.result;
  }

  // ---------------------------------------------------------------------------------------------------------
  // Settling
  // ---------------------------------------------------------------------------------------------------------

  /// The requester settles their OPEN post with [claimantId], one of the students who claimed it, giving them
  /// [stars] (1 to 5) and, if written, [body] (at most 300 characters) (BountyWrites.settle). One transaction:
  /// the post is locked, marked settled with the claimant and the time where it is still open, then the Ratings
  /// module rates that student. When staff removed the requester's earlier rating of that student, the post still
  /// settles, no stars are needed and no rating is written; the answer says so. The student is told it was
  /// settled with them. A second settle finds no open post, changes nothing and is refused.
  Future<SettleRequestResult> settle(
    Session session,
    Student requester, {
    required int postId,
    required int claimantId,
    required int? stars,
    String? body,
  }) async {
    // bounty_settled is a new word: the database's list of words is brought up to date before it is saved.
    await SchemaExtras.ensure(session);
    final done = await session.db.transaction((tx) async {
      final post = await LookingForPost.db.findById(
        session,
        postId,
        transaction: tx,
        lockMode: LockMode.forUpdate,
      );
      if (post == null || post.collegeId != requester.collegeId) {
        throw RuleFailure.forbidden(LookingForService.noLongerOnLcm);
      }
      if (post.requesterId != requester.id) {
        throw RuleFailure.forbidden(onlyOwnerSettles);
      }
      if (post.status == LookingForStatus.settled) {
        throw RuleFailure.forbidden(alreadySettled);
      }
      final now = DateTime.now().toUtc();
      if (!isOpenNow(post, now)) {
        throw RuleFailure.forbidden(closedCannotSettle);
      }

      final claimed = await BountyClaim.db.findFirstRow(
        session,
        where: (t) =>
            t.postId.equals(post.id!) & t.claimantId.equals(claimantId),
        transaction: tx,
      );
      // No rating can be added for a student whose earlier rating from this requester staff removed.
      final removed =
          await Rating.db.findFirstRow(
            session,
            where: (t) =>
                t.raterId.equals(requester.id!) &
                t.ratedStudentId.equals(claimantId) &
                t.removedAt.notEquals(null),
            transaction: tx,
          ) !=
          null;
      if (claimed == null) throw RuleFailure.invalid('claimant', chooseHelper);
      if (!removed && (stars == null || stars < 1 || stars > 5)) {
        throw RuleFailure.invalid('stars', chooseStars);
      }
      RatingsService.cleanBody(body);

      // "Where status = open": the row is locked, so this always matches; it is written this way so that a
      // settle can never land on a post that is not open.
      final marked = await LookingForPost.db.updateWhere(
        session,
        columnValues: (t) => [
          t.status(LookingForStatus.settled),
          t.settledClaimantId(claimantId),
          t.settledAt(now),
        ],
        where: (t) =>
            t.id.equals(post.id!) &
            t.status.equals(LookingForStatus.open) &
            (t.expiresAt > now),
        transaction: tx,
      );
      if (marked.isEmpty) throw RuleFailure.forbidden(alreadySettled);

      final rating = await _ratings.rateSettledClaimant(
        session,
        tx,
        requester: requester,
        postId: post.id!,
        stars: removed ? null : stars,
        body: body,
      );
      final helper = (await Student.db.findById(
        session,
        claimantId,
        transaction: tx,
      ))!;
      final settledNote = await _notifications.addInTransaction(
        session,
        tx,
        recipientId: claimantId,
        actorId: requester.id,
        kind: NotificationKind.bounty_settled,
        subjectKind: NotificationSubjectKind.looking_for,
        subjectId: post.id!,
      );
      await _posts.withdrawExpiryWarning(session, tx, post.id!);
      final detail = await _posts.detailOf(
        session,
        marked.single,
        viewer: requester,
        tx: tx,
      );
      return (
        result: SettleRequestResult(
          outcome: successOutcome(),
          request: detail,
          ratingWritten: rating.written != null,
          ratingNote: rating.written == null
              ? ratingRemovedWords(helper.username, rating.removedReason)
              : null,
        ),
        rating: rating,
        settledNote: settledNote,
      );
    });
    final written = done.rating.written;
    if (written != null) await _ratings.pushAfterCommit(session, written);
    await _notifications.queuePushIfWanted(session, done.settledNote);
    return done.result;
  }
}
