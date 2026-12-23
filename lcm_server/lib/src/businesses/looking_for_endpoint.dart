// The Looking For endpoints (SDD table T-api, Looking For row, with renewMyRequest from the 2026-11-23 change):
// the Bounty Board's browse and search (searchRequests), one post's page (getRequest), posting and the "Already
// on LCM?" check before it (findAnswers, recordAnswerChoice, createRequest), answering a post (claimRequest), the
// requests a just-posted listing or service may answer (findRequestsFor), and the requester's own posts
// (listMyRequests, updateMyRequest, settleMyRequest, closeMyRequest, renewMyRequest).
// Authority: a student reads the open posts of their college; only the requester changes, settles, closes or
// renews a post; only the owner of a listing or service asks who is looking for it.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../shared/guard.dart';
import '../shared/rate_limiter.dart';
import '../shared/rule_failure.dart';
import 'looking_for_answers.dart';
import 'looking_for_claims.dart';
import 'looking_for_matches.dart';
import 'looking_for_service.dart';

class LookingForEndpoint extends Endpoint {
  static const _accounts = AccountsService();
  static const _posts = LookingForService();
  static const _claims = LookingForClaims();
  static const _answers = LookingForAnswers();
  static const _matches = LookingForMatches();

  /// Every method needs a valid Keycloak token; Serverpod refuses the call before it starts otherwise.
  @override
  bool get requireLogin => true;

  /// A page of the Bounty Board: the open, unexpired posts of the caller's college, newest first, at most 50.
  /// [query]: posts whose title or details hold every word. [categoryId]: one category. [kind]: item, service
  /// (services and the request-only categories) or request (the request-only categories alone). At most 60
  /// searches a minute per student, shared with the other searches.
  Future<RequestSearchResult> searchRequests(
    Session session, {
    String? query,
    int? categoryId,
    CategoryKind? kind,
    String? cursor,
    int pageSize = 20,
  }) => guard(
    session,
    'searchRequests',
    onFailure: (outcome) => RequestSearchResult(outcome: outcome, items: []),
    body: () async {
      final student = await _accounts.currentStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.search);
      return _posts.search(
        session,
        caller: student,
        query: query,
        categoryId: categoryId,
        kind: kind,
        cursor: cursor,
        pageSize: pageSize,
      );
    },
  );

  /// One post's page. An open post opens for any onboarded student of its college; a closed one for its
  /// requester, the students who claimed it, and staff. The claims are shown to the requester only. Everyone
  /// else is refused in the same words as for a post that does not exist.
  Future<RequestResult> getRequest(Session session, int postId) => guard(
    session,
    'getRequest',
    onFailure: (outcome) => RequestResult(outcome: outcome),
    body: () async {
      final student = await _accounts.currentStudent(session);
      return RequestResult(
        outcome: successOutcome(),
        request: await _posts.detail(session, student, postId),
      );
    },
  );

  /// Every post of the caller's, in every state, newest first, with claim counts (the Account page).
  Future<MyRequestsResult> listMyRequests(Session session) => guard(
    session,
    'listMyRequests',
    onFailure: (outcome) => MyRequestsResult(outcome: outcome, items: []),
    body: () async {
      final student = await _accounts.currentStudent(session);
      return MyRequestsResult(
        outcome: successOutcome(),
        items: await _posts.mine(session, student),
      );
    },
  );

  /// The "Already on LCM?" check the app runs when a student presses post: up to five available listings and
  /// services of their college that may already answer the request, best match first. [categoryId] is the
  /// category picked on the form; it sharpens the check and may be left out, in which case [wantsKind] alone
  /// says which kind of thing is wanted. When any are shown, the answer carries the id of the record of this
  /// showing, for recordAnswerChoice and createRequest.
  Future<FindAnswersResult> findAnswers(
    Session session,
    String title,
    String details,
    CategoryKind? wantsKind, {
    int? categoryId,
  }) => guard(
    session,
    'findAnswers',
    onFailure: (outcome) => FindAnswersResult(outcome: outcome, answers: []),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.search);
      return _answers.find(
        session,
        student,
        title: title,
        details: details,
        wantsKind: wantsKind,
        categoryId: categoryId,
      );
    },
  );

  /// "N students are looking for this": the open requests of other students of the caller's college that the
  /// caller's own listing or service [id] may answer, best match first, at most five, each as its Bounty Board
  /// card with whether the caller already answered it. The app shows them right after a listing is posted and
  /// starts a chat with claimRequest. Empty while the thing is not available. Another student's thing is
  /// refused. Counts as a search for the rate limit.
  Future<RequestMatchesResult> findRequestsFor(
    Session session,
    AnswerTargetKind kind,
    int id,
  ) => guard(
    session,
    'findRequestsFor',
    onFailure: (outcome) => RequestMatchesResult(outcome: outcome, items: []),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.search);
      return RequestMatchesResult(
        outcome: successOutcome(),
        items: await _matches.forThing(session, student, kind, id),
      );
    },
  );

  /// What the student did after the "Already on LCM?" sheet: posted anyway, kept editing, or opened or messaged
  /// one of the answers shown ([targetKind] and [targetId] name it).
  Future<ActionResult> recordAnswerChoice(
    Session session,
    int checkId,
    AnswerChoice choice, {
    AnswerTargetKind? targetKind,
    int? targetId,
  }) => guard(
    session,
    'recordAnswerChoice',
    onFailure: (outcome) => ActionResult(outcome: outcome),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      await _answers.recordChoice(
        session,
        student,
        checkId: checkId,
        choice: choice,
        targetKind: targetKind,
        targetId: targetId,
      );
      return ActionResult(outcome: successOutcome());
    },
  );

  /// Posts a request on the Bounty Board of the caller's college, open for 30 days. Needs onboarding, and only
  /// a student may post (a developer counts as one; college staff do not). [answerCheckId] links the "Already on
  /// LCM?" record shown before it. A retry with the same request ID returns the first answer and saves nothing
  /// twice.
  Future<CreateRequestResult> createRequest(
    Session session,
    RequestDraft draft,
    String requestId, {
    int? answerCheckId,
  }) => guard(
    session,
    'createRequest',
    requestId: requestId,
    onFailure: (outcome) => CreateRequestResult(outcome: outcome),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      return _posts.create(
        session,
        student,
        draft,
        requestId,
        answerCheckId: answerCheckId,
      );
    },
  );

  /// Changes the caller's own open post.
  Future<RequestResult> updateMyRequest(
    Session session,
    int postId,
    RequestDraft draft,
  ) => guard(
    session,
    'updateMyRequest',
    onFailure: (outcome) => RequestResult(outcome: outcome),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      return RequestResult(
        outcome: successOutcome(),
        request: await _posts.update(session, student, postId, draft),
      );
    },
  );

  /// Answers a post: sends [text] to its requester in a chat about the post and records the claim. Claiming
  /// again sends the message into the same chat and records nothing more. At most 30 messages a minute. A retry
  /// with the same request ID returns the first answer.
  Future<ClaimRequestResult> claimRequest(
    Session session,
    int postId,
    String text,
    String requestId,
  ) => guard(
    session,
    'claimRequest',
    requestId: requestId,
    onFailure: (outcome) => ClaimRequestResult(outcome: outcome),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.message);
      return _claims.claim(
        session,
        student,
        postId: postId,
        text: text,
        requestId: requestId,
      );
    },
  );

  /// The requester settles their open post with [claimantId], one of the students who claimed it, and rates
  /// them [stars] (1 to 5) with optional [body] (at most 300 characters). Once only: a second call is refused
  /// and changes nothing. When staff removed the requester's earlier rating of that student, the post settles
  /// without a rating and [stars] may be null.
  Future<SettleRequestResult> settleMyRequest(
    Session session,
    int postId,
    int claimantId,
    int? stars, {
    String? body,
  }) => guard(
    session,
    'settleMyRequest',
    onFailure: (outcome) => SettleRequestResult(outcome: outcome),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      return _claims.settle(
        session,
        student,
        postId: postId,
        claimantId: claimantId,
        stars: stars,
        body: body,
      );
    },
  );

  /// The requester takes their own open post off the board (status expired, expiry now).
  Future<RequestResult> closeMyRequest(Session session, int postId) => guard(
    session,
    'closeMyRequest',
    onFailure: (outcome) => RequestResult(outcome: outcome),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      return RequestResult(
        outcome: successOutcome(),
        request: await _posts.close(session, student, postId),
      );
    },
  );

  /// The requester puts their own open or expired post back on the board for 30 days from now.
  Future<RequestResult> renewMyRequest(Session session, int postId) => guard(
    session,
    'renewMyRequest',
    onFailure: (outcome) => RequestResult(outcome: outcome),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      return RequestResult(
        outcome: successOutcome(),
        request: await _posts.renew(session, student, postId),
      );
    },
  );
}
