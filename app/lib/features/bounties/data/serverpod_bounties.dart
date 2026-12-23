// The real [LookingForApi]: the Looking For calls of server_bounties.dart through the generated Serverpod client
// (`client.lookingFor.searchRequests`, `getRequest`, `listMyRequests`, `findAnswers`, `recordAnswerChoice`,
// `findRequestsFor`, `createRequest`, `updateMyRequest`, `claimRequest`, `settleMyRequest`, `closeMyRequest`,
// `renewMyRequest`, and the shared category list `client.listings.listCategories`), and the translation between
// Serverpod's shapes and the app's own. Server build only.
//
// Differences the translation bridges:
// - Ids: Serverpod's are numbers; the app's are text, so "42" stands for 42. People are named by their username.
// - Money: the server counts cents; the post form and the notes count whole dollars. 0 is "hoping for free".
// - Kind: a post's kind is its category's board. Item is an item; service AND request-only (Gigs & jobs, Rides) are
//   the Bounty Board's services, as the server's own Services chip has it.
// - Status: the server's `expired` is both a post its owner took down and one that ran out; the app shows both as
//   [BountyStatus.takenDown] (closed without settling), with [Bounty.expiresAt] saying when.
// - The form's boxes: the server names the first wrong box by ITS field name ([bountyFormField]).
// - "Already on LCM?": an answer is a listing card or a service card. Only what the suggestions sheet shows is kept
//   (a title, one line of detail, the page to open, who to message), so the Bounty Board never holds a listing or a
//   service. The answers keep the server's order: best first, the two kinds mixed.
// - "N students are looking for this": each match is a request's card, its score and whether the caller already
//   answered it. The thing asked about goes as its kind and its number.
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_outcome.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/router/route_paths.dart';
import 'bounties_providers.dart';
import 'bounty.dart';
import 'bounty_category.dart';
import 'bounty_draft.dart';
import 'bounty_suggestions.dart';
import 'bounty_writes.dart';
import 'request_matches.dart';
import 'server_bounties.dart';

/// The form's box for each field name the server names in a refusal.
const Map<String, BountyField> bountyFormField = <String, BountyField>{
  'title': BountyField.title,
  // The category picker takes the place of "an item or a service?" on the form (bounty_draft.dart).
  'categoryId': BountyField.kind,
  'details': BountyField.details,
  'budgetCents': BountyField.budget,
};

/// [outcome] with the server's field names turned into the form's, so a sentence lands under the right box. A name
/// the form does not know is kept as it is.
Outcome bountyOutcomeForForm(Outcome outcome) {
  if (outcome is! Invalid) return outcome;
  return Invalid(<String, String>{
    for (final MapEntry<String, String> problem in outcome.problems.entries)
      bountyFormField[problem.key]?.name ?? problem.key: problem.value,
  });
}

/// The app's status for the server's.
BountyStatus bountyStatusFromApi(api.LookingForStatus status) => switch (status) {
      api.LookingForStatus.open => BountyStatus.open,
      api.LookingForStatus.settled => BountyStatus.settled,
      api.LookingForStatus.expired => BountyStatus.takenDown,
    };

/// The board of a category kind.
BountyBoard bountyBoardFromApi(api.CategoryKind kind) => switch (kind) {
      api.CategoryKind.item => BountyBoard.item,
      api.CategoryKind.service => BountyBoard.service,
      api.CategoryKind.request => BountyBoard.request,
    };

api.CategoryKind _kindToApi(BountyBoard board) => switch (board) {
      BountyBoard.item => api.CategoryKind.item,
      BountyBoard.service => api.CategoryKind.service,
      BountyBoard.request => api.CategoryKind.request,
    };

/// The kind the server's search is asked for, for the chip [filter]: services include the request-only categories.
api.CategoryKind? bountyKindForFilter(BountyFilter filter) => switch (filter) {
      // The meals' chip is never asked about (server_bounties.dart): its notes are the meals', not requests.
      BountyFilter.all || BountyFilter.meals => null,
      BountyFilter.items => api.CategoryKind.item,
      BountyFilter.services => api.CategoryKind.service,
    };

/// A post as a card shows it (the board, Account). No college yet: the providers file it under the student's.
Bounty bountyFromCard(api.RequestCard card) {
  final BountyBoard board = bountyBoardFromApi(card.categoryKind);
  final BountyStatus status = bountyStatusFromApi(card.status);
  final DateTime expiresAt = card.expiresAt.toLocal();
  return Bounty(
    id: '${card.id}',
    ownerId: '${card.requesterId}',
    ownerName: card.requesterUsername,
    tenantId: '',
    kind: board.kind,
    title: card.title,
    details: card.details,
    budget: card.budgetCents ~/ 100,
    postedAt: card.createdAt.toLocal(),
    status: status,
    // Closed without settling: when it was taken down or ran out (a take-down sets its expiry to that moment).
    closedAt: status == BountyStatus.takenDown ? expiresAt : null,
    categoryId: '${card.categoryId}',
    requestOnly: board == BountyBoard.request,
    expiresAt: expiresAt,
    claimTotal: card.claimCount,
  );
}

/// A post in full, as its own page shows it. The claims come to its requester only; who it was settled with to the
/// requester and that student only. Whether the signed-in student claimed it travels beside it ([BountyAnswer]).
Bounty bountyFromDetail(api.RequestDetail detail) {
  final Bounty card = bountyFromCard(detail.request);
  final int? settledWith = detail.settledWithId;
  return Bounty(
    id: card.id,
    ownerId: card.ownerId,
    ownerName: card.ownerName,
    tenantId: card.tenantId,
    kind: card.kind,
    title: card.title,
    details: card.details,
    budget: card.budget,
    postedAt: card.postedAt,
    status: card.status,
    claims: <BountyClaim>[
      for (final api.RequestClaimView c in detail.claims ?? const <api.RequestClaimView>[])
        BountyClaim(
          claimantId: '${c.claimantId}',
          claimantName: c.claimantUsername,
          at: c.createdAt.toLocal(),
          conversationId: '${c.conversationId}',
        ),
    ],
    settledWithId: settledWith == null ? null : '$settledWith',
    settledWithName: detail.settledWithUsername,
    closedAt: detail.settledAt?.toLocal() ?? card.closedAt,
    categoryId: card.categoryId,
    requestOnly: card.requestOnly,
    expiresAt: card.expiresAt,
    claimTotal: card.claimTotal,
  );
}

/// What the post form sends: the budget in cents (null when the box is empty, so the server says what is missing).
api.RequestDraft bountyDraftToApi(BountyDraft draft) {
  final int? dollars = draft.budgetDollars;
  return api.RequestDraft(
    title: draft.title.trim(),
    categoryId: int.tryParse(draft.categoryId ?? ''),
    details: draft.details.trim(),
    budgetCents: dollars == null ? null : dollars * 100,
  );
}

/// One category of the server's list.
BountyCategory bountyCategoryFromApi(api.CategoryView c) => BountyCategory(
      id: '${c.id}',
      slug: c.slug,
      label: c.name,
      board: bountyBoardFromApi(c.kind),
      order: c.sortOrder,
      parentId: c.parentId == null ? null : '${c.parentId}',
      retired: c.retired,
    );

/// [cents] as dollars: "$40", or "$12.50" when there are cents.
String _dollars(int cents) => cents % 100 == 0 ? '\$${cents ~/ 100}' : '\$${(cents / 100).toStringAsFixed(2)}';

/// The name a listing's category shows among [categories]: its top-level category's, or the catch-all's ("other")
/// when that one is retired, as the server scores it; empty when the app does not know it.
String _listingCategoryName(String slug, List<BountyCategory> categories) {
  BountyCategory? found;
  BountyCategory? other;
  for (final BountyCategory c in categories) {
    if (c.board != BountyBoard.item) continue;
    if (c.slug == slug) found = c;
    if (c.slug == 'other' && c.topLevel) other = c;
  }
  if (found == null) return '';
  final BountyCategory top = bountyCategoryById(categories, found.parentId) ?? found;
  if (top.retired && other != null) return other.label;
  return top.label;
}

/// One "Already on LCM?" answer as the suggestions sheet draws it, or null for an answer with no card.
KindedSuggestion? suggestionFromAnswer(api.AnswerEntry entry, List<BountyCategory> categories) {
  switch (entry.kind) {
    case api.AnswerTargetKind.listing:
      final api.ListingCard? l = entry.listing;
      if (l == null) return null;
      final String price = switch (l.saleFormat) {
        api.SaleFormat.free => 'Free',
        api.SaleFormat.auction => 'Auction · current bid ${_dollars(l.currentBidCents ?? l.startingPriceCents ?? 0)}',
        api.SaleFormat.fixed => _dollars(l.priceCents ?? 0),
      };
      final String category = _listingCategoryName(l.categorySlug, categories);
      return (
        kind: BountyKind.item,
        match: (
          id: '${l.id}',
          title: l.title,
          detail: category.isEmpty ? price : '$category · $price',
          route: RoutePaths.listing('${l.id}'),
          score: entry.score,
          // A listing's card names its seller by id only; the sheet then says "the seller".
          ownerId: '${l.sellerId}',
          ownerName: '',
        ),
      );
    case api.AnswerTargetKind.service:
      final api.ServiceCard? s = entry.service;
      if (s == null) return null;
      final String category = bountyCategoryById(categories, '${s.categoryId}')?.label ?? '';
      final String price = (s.priceNote ?? '').trim();
      return (
        kind: BountyKind.service,
        match: (
          id: '${s.id}',
          title: s.name,
          detail: <String>[category, price].where((String w) => w.isNotEmpty).join(' · '),
          route: RoutePaths.service('${s.id}'),
          score: entry.score,
          ownerId: '${s.ownerId}',
          ownerName: s.ownerUsername,
        ),
      );
  }
}

api.AnswerChoice _choiceToApi(SuggestionAction action) => switch (action) {
      SuggestionAction.postedAnyway => api.AnswerChoice.posted_anyway,
      SuggestionAction.keptEditing => api.AnswerChoice.kept_editing,
      SuggestionAction.opened => api.AnswerChoice.opened,
      SuggestionAction.messaged => api.AnswerChoice.messaged,
    };

/// The sentence for an id the server could never have made (an app-made id): the post is not on LCM.
const NotAllowed _notOnLcm = NotAllowed('This request is no longer on LCM.');

class ServerpodLookingForApi implements LookingForApi {
  /// [_lookingFor] and [_listings] are the generated client's LookingFor and Listings endpoints (`client.lookingFor`,
  /// `client.listings`): the only parts of the client this needs, which also lets a test stand in for them.
  const ServerpodLookingForApi(this._lookingFor, this._listings);

  final api.EndpointLookingFor _lookingFor;
  final api.EndpointListings _listings;

  @override
  Future<List<BountyCategory>?> categories() async {
    try {
      final api.CategoriesResult result = await _listings.listCategories();
      if (outcomeFrom(result.outcome) is! Succeeded) return null;
      return <BountyCategory>[for (final api.CategoryView c in result.categories) bountyCategoryFromApi(c)];
    } on Object catch (error) {
      failureFromError(error); // reported to the maintenance notice
      return null;
    }
  }

  /// A list answer as a page: refused (signed out, onboarding not finished, a search it will not take) is, to the
  /// board and Account, a list that did not come.
  BountiesPage _page(api.Outcome outcome, List<api.RequestCard> items, String? nextCursor) =>
      switch (outcomeFrom(outcome)) {
        Succeeded() => BountiesPage.page(
            <Bounty>[for (final api.RequestCard card in items) bountyFromCard(card)],
            nextCursor: nextCursor,
          ),
        final Failed failed => BountiesPage.failed(failed),
        Invalid() || NotAllowed() => const BountiesPage.failed(Failed(FailureReason.serviceDown)),
      };

  @override
  Future<BountiesPage> board(BountyFilter filter, {String? cursor}) async {
    try {
      final api.RequestSearchResult result = await _lookingFor.searchRequests(
        kind: bountyKindForFilter(filter),
        cursor: cursor,
        pageSize: bountiesPageSize,
      );
      return _page(result.outcome, result.items, result.nextCursor);
    } on Object catch (error) {
      return BountiesPage.failed(failureFromError(error));
    }
  }

  @override
  Future<BountiesPage> mine() async {
    try {
      final api.MyRequestsResult result = await _lookingFor.listMyRequests();
      return _page(result.outcome, result.items, null);
    } on Object catch (error) {
      return BountiesPage.failed(failureFromError(error));
    }
  }

  @override
  Future<BountyAnswer> detail(String id) async {
    final int? number = int.tryParse(id);
    if (number == null) return const BountyAnswer.gone();
    try {
      final api.RequestResult result = await _lookingFor.getRequest(number);
      final api.RequestDetail? request = result.request;
      return switch (outcomeFrom(result.outcome)) {
        Succeeded() => request == null
            ? const BountyAnswer.gone()
            : BountyAnswer.found(bountyFromDetail(request), claimedByMe: request.claimedByMe),
        final Failed failed => BountyAnswer.failed(failed),
        // Another college's, closed and not theirs, or never there: to them it is not there.
        Invalid() || NotAllowed() => const BountyAnswer.gone(),
      };
    } on Object catch (error) {
      return BountyAnswer.failed(failureFromError(error));
    }
  }

  @override
  Future<AnswersCheck> findAnswers({
    required String title,
    required String details,
    required BountyBoard? wants,
    required String? categoryId,
    required List<BountyCategory> categories,
  }) async {
    try {
      final api.FindAnswersResult result = await _lookingFor.findAnswers(
        title,
        details,
        wants == null ? null : _kindToApi(wants),
        categoryId: int.tryParse(categoryId ?? ''),
      );
      final int? checkId = result.checkId;
      return switch (outcomeFrom(result.outcome)) {
        Succeeded() => AnswersCheck(
            // In the order received: the server lists them best first, whatever their kind.
            <KindedSuggestion>[
              for (final api.AnswerEntry entry in result.answers.take(maxSuggestions))
                ?suggestionFromAnswer(entry, categories),
            ],
            checkId: checkId == null ? null : '$checkId',
          ),
        final Failed failed => AnswersCheck.failed(failed),
        // A refusal (a box past its limit, a developer browsing another college): nothing to suggest.
        Invalid() || NotAllowed() => const AnswersCheck(<KindedSuggestion>[]),
      };
    } on Object catch (error) {
      return AnswersCheck.failed(failureFromError(error));
    }
  }

  @override
  Future<Outcome> recordChoice(String checkId, SuggestionAction action, {KindedSuggestion? row}) async {
    final int? check = int.tryParse(checkId);
    if (check == null) return const NotAllowed('No such check of yours.');
    final bool pointsAtOne = action == SuggestionAction.opened || action == SuggestionAction.messaged;
    try {
      final api.ActionResult result = await _lookingFor.recordAnswerChoice(
        check,
        _choiceToApi(action),
        targetKind: !pointsAtOne || row == null
            ? null
            : row.kind == BountyKind.item
                ? api.AnswerTargetKind.listing
                : api.AnswerTargetKind.service,
        targetId: !pointsAtOne || row == null ? null : int.tryParse(row.match.id),
      );
      return outcomeFrom(result.outcome);
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  @override
  Future<List<RequestMatch>?> requestsFor(AnswerableThing thing) async {
    final int? number = int.tryParse(thing.id);
    if (number == null) return null;
    try {
      final api.RequestMatchesResult result = await _lookingFor.findRequestsFor(
        thing.kind == BountyKind.item ? api.AnswerTargetKind.listing : api.AnswerTargetKind.service,
        number,
      );
      if (outcomeFrom(result.outcome) is! Succeeded) return null;
      return <RequestMatch>[
        for (final api.RequestMatch match in result.items.take(maxRequestMatches))
          RequestMatch(request: bountyFromCard(match.request), score: match.score, claimedByMe: match.claimedByMe),
      ];
    } on Object catch (error) {
      failureFromError(error); // reported to the maintenance notice
      return null;
    }
  }

  @override
  Future<Outcome> create(BountyDraft draft, {required String requestId, String? answerCheckId}) async {
    try {
      final api.CreateRequestResult result = await _lookingFor.createRequest(
        bountyDraftToApi(draft),
        requestId,
        answerCheckId: int.tryParse(answerCheckId ?? ''),
      );
      final int? id = result.postId;
      return bountyOutcomeForForm(outcomeFrom(result.outcome, id: id == null ? null : '$id'));
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  /// The answer of a write that returns the post as it now stands.
  BountyWriteAnswer _written(String id, api.RequestResult result) {
    final api.RequestDetail? request = result.request;
    return BountyWriteAnswer(
      bountyOutcomeForForm(outcomeFrom(result.outcome, id: id)),
      bounty: request == null ? null : bountyFromDetail(request),
    );
  }

  @override
  Future<BountyWriteAnswer> update(String id, BountyDraft draft) async {
    final int? number = int.tryParse(id);
    if (number == null) return const BountyWriteAnswer(_notOnLcm);
    try {
      return _written(id, await _lookingFor.updateMyRequest(number, bountyDraftToApi(draft)));
    } on Object catch (error) {
      return BountyWriteAnswer(failureFromError(error));
    }
  }

  @override
  Future<Outcome> claim(String id, String text, {required String requestId}) async {
    final int? number = int.tryParse(id);
    if (number == null) return _notOnLcm;
    try {
      final api.ClaimRequestResult result = await _lookingFor.claimRequest(number, text, requestId);
      final int? conversation = result.conversationId;
      return outcomeFrom(result.outcome, id: conversation == null ? null : '$conversation');
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  @override
  Future<SettleAnswer> settle(String id, {required String claimantId, required int? stars, String? body}) async {
    final int? number = int.tryParse(id);
    if (number == null) return const SettleAnswer(_notOnLcm);
    final int? claimant = int.tryParse(claimantId);
    if (claimant == null) {
      return const SettleAnswer(Invalid(<String, String>{settleClaimantField: 'Choose the student who helped you.'}));
    }
    try {
      final api.SettleRequestResult result = await _lookingFor.settleMyRequest(number, claimant, stars, body: body);
      final api.RequestDetail? request = result.request;
      return SettleAnswer(
        outcomeFrom(result.outcome, id: id),
        ratingWritten: result.ratingWritten ?? false,
        ratingNote: result.ratingNote,
        bounty: request == null ? null : bountyFromDetail(request),
      );
    } on Object catch (error) {
      return SettleAnswer(failureFromError(error));
    }
  }

  @override
  Future<BountyWriteAnswer> close(String id) async {
    final int? number = int.tryParse(id);
    if (number == null) return const BountyWriteAnswer(_notOnLcm);
    try {
      return _written(id, await _lookingFor.closeMyRequest(number));
    } on Object catch (error) {
      return BountyWriteAnswer(failureFromError(error));
    }
  }

  @override
  Future<BountyWriteAnswer> renew(String id) async {
    final int? number = int.tryParse(id);
    if (number == null) return const BountyWriteAnswer(_notOnLcm);
    try {
      return _written(id, await _lookingFor.renewMyRequest(number));
    } on Object catch (error) {
      return BountyWriteAnswer(failureFromError(error));
    }
  }
}
