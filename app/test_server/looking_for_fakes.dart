// Stand-ins for the generated client's LookingFor and Listings endpoints, for the SERVER build's Bounty Board pages
// (bounty_pages_test.dart): each answers what a test tells it to and notes what it was asked, and a test can hold an
// answer back (a Completer) to see what a page says while it waits. Plus the shapes the server sends, made up.
import 'dart:async';

import 'package:lcm_client/lcm_client.dart' as api;

/// Stands where the network would be: the fake endpoints never reach it, and say so if they ever did.
class _NoNetwork implements api.EndpointCaller {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('a fake endpoint tried to reach the network: ${invocation.memberName}');
}

api.Outcome ok() => api.Outcome(code: api.OutcomeCode.success);

api.Outcome no(api.OutcomeCode code, String reason, {String? field}) =>
    api.Outcome(code: code, reason: reason, field: field);

/// When the server's times are: noon, 15 December 2026, in UTC.
final DateTime serverNow = DateTime.utc(2026, 12, 15, 12);

/// The day every open request below stays up until: 30 days on.
final DateTime upUntil = DateTime.utc(2027, 1, 14, 12);

/// A card of the request [id] by [requester] (12 is the student signed in, sara_k).
api.RequestCard requestCard(
  int id,
  String title, {
  int requester = 31,
  int budgetCents = 4000,
  int categoryId = 1,
  api.CategoryKind kind = api.CategoryKind.item,
  api.LookingForStatus status = api.LookingForStatus.open,
  int claims = 0,
  int ageHours = 1,
  DateTime? expiresAt,
}) =>
    api.RequestCard(
      id: id,
      title: title,
      details: 'Details of $title.',
      budgetCents: budgetCents,
      categoryId: categoryId,
      categoryKind: kind,
      requesterId: requester,
      requesterUsername: requester == 12 ? 'sara_k' : 'student_$requester',
      status: status,
      claimCount: claims,
      createdAt: serverNow.subtract(Duration(hours: ageHours)),
      expiresAt: expiresAt ?? upUntil,
    );

api.RequestDetail requestDetail(
  api.RequestCard card, {
  bool claimedByMe = false,
  List<api.RequestClaimView>? claims,
  int? settledWithId,
  String? settledWithUsername,
}) =>
    api.RequestDetail(
      request: card,
      isMine: card.requesterId == 12,
      claimedByMe: claimedByMe,
      claims: claims,
      settledWithId: settledWithId,
      settledWithUsername: settledWithUsername,
      settledAt: settledWithId == null ? null : serverNow,
    );

api.RequestClaimView claimView(int claimant, int conversation) => api.RequestClaimView(
      claimantId: claimant,
      claimantUsername: 'student_$claimant',
      conversationId: conversation,
      createdAt: serverNow,
    );

/// Serverpod's LookingFor endpoint. Each `on…` says what it answers; [asked] notes every call, in order.
class FakeLookingFor extends api.EndpointLookingFor {
  FakeLookingFor() : super(_NoNetwork());

  final List<String> asked = <String>[];
  final List<api.RequestDraft> drafts = <api.RequestDraft>[];
  final List<int?> checkIds = <int?>[];

  /// While set, getRequest waits for it: what a page says while it waits.
  Completer<void>? holdGet;

  /// While set, listMyRequests waits for it.
  Completer<void>? holdMine;

  /// The board: every open card here, filtered by the kind asked for, as the server does.
  List<api.RequestCard> board = <api.RequestCard>[];
  bool boardDown = false;

  /// One request's page, by id; a missing id is refused like a post that is not there.
  Map<int, api.RequestDetail> pages = <int, api.RequestDetail>{};
  List<api.RequestCard> mine = <api.RequestCard>[];
  bool mineDown = false;

  List<api.AnswerEntry> answers = <api.AnswerEntry>[];
  int? checkId = 55;

  /// The category each findAnswers call carried (null: none), in order.
  final List<int?> findCategories = <int?>[];

  /// findRequestsFor: the open requests the caller's listing or service may answer, as the server would list them
  /// (best first). [matchesDown] makes the call answer "temporary failure"; [matchesCut] makes it never get through.
  List<api.RequestMatch> matches = <api.RequestMatch>[];
  bool matchesDown = false;
  bool matchesCut = false;

  /// While set, findRequestsFor waits for it.
  Completer<void>? holdMatches;

  FutureOr<api.SettleRequestResult> Function(int id, int claimant, int? stars) onSettle =
      (int _, int _, int? _) => api.SettleRequestResult(outcome: ok(), ratingWritten: true);
  FutureOr<api.RequestResult> Function(int id) onClose = (int _) => api.RequestResult(outcome: ok());
  FutureOr<api.RequestResult> Function(int id) onRenew = (int _) => api.RequestResult(outcome: ok());

  @override
  Future<api.RequestSearchResult> searchRequests({
    String? query,
    int? categoryId,
    api.CategoryKind? kind,
    String? cursor,
    required int pageSize,
  }) async {
    asked.add('search ${kind?.name ?? '-'}');
    if (boardDown) {
      return api.RequestSearchResult(outcome: no(api.OutcomeCode.temporary_failure, 'Down'), items: <api.RequestCard>[]);
    }
    return api.RequestSearchResult(
      outcome: ok(),
      items: <api.RequestCard>[
        for (final api.RequestCard c in board)
          if (kind == null ||
              (kind == api.CategoryKind.item
                  ? c.categoryKind == api.CategoryKind.item
                  : c.categoryKind != api.CategoryKind.item))
            c,
      ],
    );
  }

  @override
  Future<api.RequestResult> getRequest(int postId) async {
    asked.add('get $postId');
    final Completer<void>? hold = holdGet;
    if (hold != null) await hold.future;
    final api.RequestDetail? page = pages[postId];
    if (page == null) {
      return api.RequestResult(outcome: no(api.OutcomeCode.forbidden, 'This request is no longer on LCM.'));
    }
    return api.RequestResult(outcome: ok(), request: page);
  }

  @override
  Future<api.MyRequestsResult> listMyRequests() async {
    asked.add('mine');
    final Completer<void>? hold = holdMine;
    if (hold != null) await hold.future;
    if (mineDown) {
      return api.MyRequestsResult(outcome: no(api.OutcomeCode.temporary_failure, 'Down'), items: <api.RequestCard>[]);
    }
    return api.MyRequestsResult(outcome: ok(), items: mine);
  }

  @override
  Future<api.FindAnswersResult> findAnswers(
    String title,
    String details,
    api.CategoryKind? wantsKind, {
    int? categoryId,
  }) async {
    asked.add('find ${wantsKind?.name ?? '-'}');
    findCategories.add(categoryId);
    return api.FindAnswersResult(outcome: ok(), answers: answers, checkId: answers.isEmpty ? null : checkId);
  }

  @override
  Future<api.RequestMatchesResult> findRequestsFor(api.AnswerTargetKind kind, int id) async {
    asked.add('requests ${kind.name} $id');
    final Completer<void>? hold = holdMatches;
    if (hold != null) await hold.future;
    if (matchesCut) throw StateError('cut');
    if (matchesDown) {
      return api.RequestMatchesResult(
        outcome: no(api.OutcomeCode.temporary_failure, 'Down'),
        items: <api.RequestMatch>[],
      );
    }
    return api.RequestMatchesResult(outcome: ok(), items: matches);
  }

  @override
  Future<api.ActionResult> recordAnswerChoice(
    int checkId,
    api.AnswerChoice choice, {
    api.AnswerTargetKind? targetKind,
    int? targetId,
  }) async {
    asked.add('record $checkId ${choice.name} ${targetKind?.name ?? '-'} ${targetId ?? '-'}');
    return api.ActionResult(outcome: ok());
  }

  @override
  Future<api.CreateRequestResult> createRequest(api.RequestDraft draft, String requestId, {int? answerCheckId}) async {
    asked.add('create');
    drafts.add(draft);
    checkIds.add(answerCheckId);
    pages[90] = requestDetail(
      requestCard(90, draft.title, requester: 12, budgetCents: draft.budgetCents ?? 0, categoryId: draft.categoryId!),
    );
    return api.CreateRequestResult(outcome: ok(), postId: 90);
  }

  @override
  Future<api.RequestResult> updateMyRequest(int postId, api.RequestDraft draft) async {
    asked.add('update $postId');
    drafts.add(draft);
    final api.RequestDetail page = requestDetail(
      requestCard(postId, draft.title, requester: 12, budgetCents: draft.budgetCents!, categoryId: draft.categoryId!),
    );
    pages[postId] = page;
    return api.RequestResult(outcome: ok(), request: page);
  }

  @override
  Future<api.ClaimRequestResult> claimRequest(int postId, String text, String requestId) async {
    asked.add('claim $postId $text');
    return api.ClaimRequestResult(outcome: ok(), postId: postId, conversationId: 501);
  }

  @override
  Future<api.SettleRequestResult> settleMyRequest(int postId, int claimantId, int? stars, {String? body}) async {
    asked.add('settle $postId $claimantId ${stars ?? '-'}');
    return onSettle(postId, claimantId, stars);
  }

  @override
  Future<api.RequestResult> closeMyRequest(int postId) async {
    asked.add('close $postId');
    return onClose(postId);
  }

  @override
  Future<api.RequestResult> renewMyRequest(int postId) async {
    asked.add('renew $postId');
    return onRenew(postId);
  }
}

/// Serverpod's Listings endpoint, for its one shared call: the category list.
class FakeBountyCategories extends api.EndpointListings {
  FakeBountyCategories() : super(_NoNetwork());

  @override
  Future<api.CategoriesResult> listCategories() async => api.CategoriesResult(
        outcome: ok(),
        categories: <api.CategoryView>[
          _category(1, api.CategoryKind.item, 'electronics', 'Electronics', 1),
          _category(3, api.CategoryKind.item, 'phones', 'Phones', 1, parentId: 1),
          _category(2, api.CategoryKind.item, 'books', 'Books', 2),
          _category(21, api.CategoryKind.service, 'tutoring-lessons', 'Tutoring & lessons', 1205),
          _category(40, api.CategoryKind.request, 'rides', 'Rides', 1302),
        ],
      );
}

api.CategoryView _category(int id, api.CategoryKind kind, String slug, String name, int order, {int? parentId}) =>
    api.CategoryView(
      id: id,
      parentId: parentId,
      kind: kind,
      slug: slug,
      name: name,
      sortOrder: order,
      freeOnly: false,
    );

/// One request a listing of the caller's may answer, as findRequestsFor lists it.
api.RequestMatch requestMatch(api.RequestCard card, {int score = 31, bool claimedByMe = false}) =>
    api.RequestMatch(request: card, score: score, claimedByMe: claimedByMe);

/// An "Already on LCM?" answer: a service, run by student [owner].
api.AnswerEntry serviceAnswer(int id, String name, {int owner = 32, int score = 208}) => api.AnswerEntry(
      kind: api.AnswerTargetKind.service,
      service: api.ServiceCard(
        id: id,
        name: name,
        categoryId: 21,
        description: 'What $name does.',
        priceNote: r'$20',
        ownerId: owner,
        ownerUsername: 'student_$owner',
        ratingCount: 0,
        status: api.ServiceStatus.available,
        createdAt: serverNow,
      ),
      score: score,
    );

/// An "Already on LCM?" answer: a listing for sale.
api.AnswerEntry listingAnswer(int id, String title) => api.AnswerEntry(
      kind: api.AnswerTargetKind.listing,
      listing: api.ListingCard(
        id: id,
        title: title,
        categorySlug: 'phones',
        condition: api.ListingCondition.good,
        saleFormat: api.SaleFormat.fixed,
        status: api.ListingStatus.available,
        priceCents: 4000,
        sellerId: 31,
        createdAt: serverNow,
      ),
      score: 216,
    );
