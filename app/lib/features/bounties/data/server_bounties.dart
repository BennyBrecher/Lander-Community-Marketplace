// Looking For posts in the SERVER build: fetched from Serverpod's LookingFor endpoint, and every write sent to it. The
// practice copy's posts and pretend server live in demo_bounties.dart and bounty_writes.dart; this file is their real
// counterpart, and both feed the same providers (bounties_providers.dart), so the Bounty Board, a post's page, the
// post form, the settle page and Account's section read one set of names in both builds.
//
// How the pieces fit:
// - [ServerBounties] holds every post the app has fetched, by id: a card (the board, Account) or a post's whole page
//   (getRequest, or the answer of a write). A card never wipes what only a whole page carries (the claims, who it was
//   settled with). It starts empty for each student who signs in.
// - [ServerBountyBoard] is the Bounty Board: searchRequests with the chosen chip's kind, newest first, every page up
//   to [bountiesMostPages]. It fetches when a student signs in, when the chip changes, after each write and every
//   [bountiesRefreshEvery] while LCM is open.
// - [ServerMyBounties] is Account's list: listMyRequests, every state. Each of the student's posts that has claims (or
//   was settled) is then fetched whole, once per change of its claim count, so Account and the settle page can name
//   who claimed it (the owner's own look is not a view).
// - [BountyOpening] asks getRequest ONCE PER OPENING of a post's page (the call records a view on the server, so it
//   must not run on every redraw), and says whether the post is loading, shown, gone or did not come.
// - [ServerBountyCategories] is every category of every board (listings.listCategories): the post form's picker,
//   and the names the "Already on LCM?" rows show.
// - [ServerLookingForWrites] sends post, edit, claim, settle, take down and renew, and answers with the same four
//   outcomes as the practice copy (bounty_writes.dart).
// - [ServerBountyAnswers] is the "Already on LCM?" check: findAnswers once per check, with the category picked on
//   the form (the server's matching is sharper for it); rows in the shape the suggestions sheet draws, in the order
//   the server gave them (best first, the two kinds mixed); the check's id for the post; and recordAnswerChoice for
//   what the student did.
// - "N students are looking for this" (request_matches.dart) asks findRequestsFor through [LookingForApi.requestsFor].
// - [LookingForApi] is the short list of calls this file makes. serverpod_bounties.dart fills it in with the generated
//   client; a test fills it in with a fake.
//
// What the server build does NOT do here: the practice copy's simulated claim a few seconds after posting, and its
// made-up notices to the student a post was settled with. The server raises its own notices.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/api_client.dart';
import '../../../core/backend/request_id.dart';
import '../../../core/demo/outcome.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/session.dart';
import '../../messages/data/messages_repository.dart';
import '../../messages/data/server_chat.dart';
import 'bounties_providers.dart';
import 'bounty.dart';
import 'bounty_category.dart';
import 'bounty_draft.dart';
import 'bounty_suggestions.dart';
import 'bounty_writes.dart';
import 'request_matches.dart';
import 'serverpod_bounties.dart';

/// How often the Bounty Board and Account's list are fetched again while LCM is open.
const Duration bountiesRefreshEvery = Duration(minutes: 1);

/// How many posts one page asks for (the most the server gives), and how many pages the board's fetch makes at most:
/// 200 posts, the same cap as the Service Hub and Home's listings.
const int bountiesPageSize = 50;
const int bountiesMostPages = 4;

/// What the server build says when a renewal is asked of the practice copy, which has no expiry.
const String practiceHasNoExpiryWords = 'Practice requests never run out, so there is nothing to renew.';

// ─── The shapes ───────────────────────────────────────────────────────────────

/// One page of posts, and where the next one starts; or why it did not come. The posts carry no college yet
/// (tenantId is empty): the providers file them under the signed-in student's.
@immutable
class BountiesPage {
  const BountiesPage.page(List<Bounty> this.bounties, {this.nextCursor}) : failure = null;
  const BountiesPage.failed(Failed this.failure)
      : bounties = null,
        nextCursor = null;

  final List<Bounty>? bounties;
  final String? nextCursor;
  final Failed? failure;
}

/// The answer to "give me this post": it, or the word that it is gone (or not this student's to see), or that the
/// request did not get through. [claimedByMe] is the server's word that the signed-in student claimed it.
@immutable
class BountyAnswer {
  const BountyAnswer.found(Bounty this.bounty, {this.claimedByMe = false}) : failure = null;
  const BountyAnswer.gone()
      : bounty = null,
        failure = null,
        claimedByMe = false;
  const BountyAnswer.failed(Failed this.failure)
      : bounty = null,
        claimedByMe = false;

  final Bounty? bounty;
  final bool claimedByMe;
  final Failed? failure;
}

/// The answer to an edit, a take-down or a renewal: the outcome, and on success the post as the server now has it.
@immutable
class BountyWriteAnswer {
  const BountyWriteAnswer(this.outcome, {this.bounty});

  final Outcome outcome;
  final Bounty? bounty;
}

/// What the student did after the "Already on LCM?" sheet (the server's AnswerChoice).
enum SuggestionAction { postedAnyway, keptEditing, opened, messaged }

/// One "Already on LCM?" check: the rows to show (at most five, in the server's own order: best match first, items
/// and services mixed; the app never reorders them), and the id of the server's record of this showing, which goes
/// with the post (null when nothing was found). Or why it did not come: the form then posts without suggestions, as
/// the practice copy does when nothing matches.
@immutable
class AnswersCheck {
  const AnswersCheck(this.rows, {this.checkId}) : failure = null;
  const AnswersCheck.failed(Failed this.failure)
      : rows = const <KindedSuggestion>[],
        checkId = null;

  final List<KindedSuggestion> rows;
  final String? checkId;
  final Failed? failure;
}

/// The calls Looking For makes to Serverpod (SDD table T-api, Looking For row), plus the category list.
abstract interface class LookingForApi {
  /// listings.listCategories, every board. Null: the request did not get through.
  Future<List<BountyCategory>?> categories();

  /// searchRequests: one page of the Bounty Board, newest first, for the chip [filter].
  Future<BountiesPage> board(BountyFilter filter, {String? cursor});

  /// listMyRequests: every post of the student's, every state, newest first (one answer, no pages).
  Future<BountiesPage> mine();

  /// getRequest: one post in full. Opening another student's open post is what records a view.
  Future<BountyAnswer> detail(String id);

  /// findAnswers for a request with [title] and [details], filed under the category [categoryId] (the one picked on
  /// the form, or null), which is of the board [wants]. [categories] names the rows.
  Future<AnswersCheck> findAnswers({
    required String title,
    required String details,
    required BountyBoard? wants,
    required String? categoryId,
    required List<BountyCategory> categories,
  });

  /// recordAnswerChoice. [row] says which answer for [SuggestionAction.opened] and [SuggestionAction.messaged].
  Future<Outcome> recordChoice(String checkId, SuggestionAction action, {KindedSuggestion? row});

  /// findRequestsFor: the open requests of other students that the signed-in student's own listing or service
  /// [thing] may answer, best first, at most five. Null: it did not come, or was refused.
  Future<List<RequestMatch>?> requestsFor(AnswerableThing thing);

  /// createRequest. [requestId] lets a retry after a lost answer find the post it already made. Succeeded carries the
  /// new id.
  Future<Outcome> create(BountyDraft draft, {required String requestId, String? answerCheckId});

  /// updateMyRequest.
  Future<BountyWriteAnswer> update(String id, BountyDraft draft);

  /// claimRequest: [text] is the claim's first message. Succeeded carries the conversation's id.
  Future<Outcome> claim(String id, String text, {required String requestId});

  /// settleMyRequest. [stars] may be null when staff removed the requester's earlier rating of that student.
  Future<SettleAnswer> settle(String id, {required String claimantId, required int? stars, String? body});

  /// closeMyRequest: the owner's take-down.
  Future<BountyWriteAnswer> close(String id);

  /// renewMyRequest: back on the board for 30 days.
  Future<BountyWriteAnswer> renew(String id);
}

/// The app's one [LookingForApi]: in the server build the real one, through the app's one Serverpod client. A test
/// hands in a fake by overriding it. The practice copy never reads it.
final Provider<LookingForApi> lookingForApiProvider = Provider<LookingForApi>(
  (Ref ref) => ServerpodLookingForApi(ref.watch(apiClientProvider).lookingFor, ref.watch(apiClientProvider).listings),
);

// ─── The categories ───────────────────────────────────────────────────────────

/// Every category of every board, retired ones included. Fetched when a student signs in, when the app comes back to
/// the front, and with every fetch of the board; until the first answer the list is empty, and a fetch that fails
/// keeps the list the app has.
class ServerBountyCategories extends Notifier<List<BountyCategory>> {
  Future<void>? _fetching;

  @override
  List<BountyCategory> build() {
    final String? student = ref.watch(signedInStudentIdProvider);
    _fetching = null;
    if (student == null) return const <BountyCategory>[];
    final AppLifecycleListener lifecycle = AppLifecycleListener(onResume: () => unawaited(refresh()));
    ref.onDispose(lifecycle.dispose);
    unawaited(Future<void>.microtask(refresh));
    return const <BountyCategory>[];
  }

  /// Fetches the list again. Two reasons at the same moment make one call.
  Future<void> refresh() => _fetching ??= _fetch().whenComplete(() => _fetching = null);

  Future<void> _fetch() async {
    if (!ref.mounted || ref.read(signedInStudentIdProvider) == null) return;
    final List<BountyCategory>? rows = await ref.read(lookingForApiProvider).categories();
    if (!ref.mounted || rows == null) return;
    // An answer with no category to offer would empty the form's picker: the list held is kept.
    if (!rows.any((BountyCategory c) => !c.retired)) return;
    state = List<BountyCategory>.unmodifiable(rows);
  }
}

final NotifierProvider<ServerBountyCategories, List<BountyCategory>> serverBountyCategoriesProvider =
    NotifierProvider<ServerBountyCategories, List<BountyCategory>>(ServerBountyCategories.new);

// ─── The posts held ───────────────────────────────────────────────────────────

/// Every post the app has fetched, by id, and which of them it holds whole (from getRequest or a write's answer).
@immutable
class ServerBountiesState {
  const ServerBountiesState({this.records = const <String, Bounty>{}, this.whole = const <String>{}});

  final Map<String, Bounty> records;
  final Set<String> whole;

  @override
  bool operator ==(Object other) =>
      other is ServerBountiesState && mapEquals(other.records, records) && setEquals(other.whole, whole);

  @override
  int get hashCode => Object.hash(Object.hashAllUnordered(records.values), Object.hashAllUnordered(whole));
}

class ServerBounties extends Notifier<ServerBountiesState> {
  /// Raised each time this is built afresh (another student signed in, or nobody): an answer to a request made
  /// before that is the earlier student's, and is dropped. (A Notifier stays "mounted" when it is built again.)
  int _round = 0;

  @override
  ServerBountiesState build() {
    _round += 1;
    // The posts belong to whoever is signed in (their college's): a different student starts from nothing, and so
    // does a developer who starts or stops browsing another college.
    ref.watch(signedInStudentIdProvider);
    ref.watch(browsingCollegeNameProvider);
    return const ServerBountiesState();
  }

  LookingForApi get _api => ref.read(lookingForApiProvider);

  /// The post [id] in full: at once when it is held whole, otherwise after getRequest answers. Null when the server
  /// does not show it to this student (or the request did not get through and nothing is held).
  Future<Bounty?> whole(String id) async {
    if (!state.whole.contains(id)) await load(id);
    if (!ref.mounted) return null;
    // From the state itself: the by-id provider depends on this one, so reading it from here would be a loop.
    final Bounty? held = state.records[id];
    return held == null ? null : _inCollege(held, ref.read(bountyTenantIdProvider));
  }

  /// Fetches the post [id] in full (getRequest). A post the server no longer shows this student leaves the app's
  /// copy too.
  Future<BountyAnswer> load(String id) async {
    final int round = _round;
    final BountyAnswer answer = await _api.detail(id);
    if (!ref.mounted || round != _round) return answer;
    final Bounty? found = answer.bounty;
    if (found != null) {
      final String? me = ref.read(signedInStudentIdProvider);
      put(answer.claimedByMe && me != null ? found.copyWith(viewerClaimantId: me) : found, whole: true);
    } else if (answer.failure == null) {
      forget(id);
    }
    return answer;
  }

  /// Keeps [bounty]: [whole] when it is a post's whole page, otherwise a card.
  void put(Bounty bounty, {bool whole = false}) => hold(<Bounty>[bounty], whole: whole);

  /// Keeps every one of [bounties], as [put] does.
  void hold(Iterable<Bounty> bounties, {bool whole = false}) {
    if (!ref.mounted) return;
    final Map<String, Bounty> records = Map<String, Bounty>.of(state.records);
    final Set<String> wholeIds = Set<String>.of(state.whole);
    bool changed = false;
    for (final Bounty b in bounties) {
      final Bounty next = _merged(records[b.id], state.whole.contains(b.id), b, whole);
      if (records[b.id] == next && (!whole || wholeIds.contains(b.id))) continue;
      records[b.id] = next;
      if (whole) wholeIds.add(b.id);
      changed = true;
    }
    if (!changed) return;
    state = ServerBountiesState(
      records: Map<String, Bounty>.unmodifiable(records),
      whole: Set<String>.unmodifiable(wholeIds),
    );
  }

  /// Notes that the signed-in student [me] claimed the post [id] (claimRequest went through): one more claim on its
  /// count the first time.
  void markClaimed(String id, String me) {
    final Bounty? held = state.records[id];
    if (!ref.mounted || held == null || held.claimedBy(me)) return;
    final Map<String, Bounty> records = Map<String, Bounty>.of(state.records);
    records[id] = held.copyWith(viewerClaimantId: me, claimTotal: held.claimCount + 1);
    state = ServerBountiesState(records: Map<String, Bounty>.unmodifiable(records), whole: state.whole);
  }

  /// Drops the post [id].
  void forget(String id) {
    if (!ref.mounted || !state.records.containsKey(id)) return;
    state = ServerBountiesState(
      records: Map<String, Bounty>.unmodifiable(<String, Bounty>{...state.records}..remove(id)),
      whole: Set<String>.unmodifiable(<String>{...state.whole}..remove(id)),
    );
  }

  /// [incoming] laid over [held]. A card's words, status and count are the newer; what only a whole page carries
  /// (the claims, who it was settled with) is kept from [held] until a whole page replaces it. The stars given are
  /// the app's own note (the server sends none back), so they stay.
  static Bounty _merged(Bounty? held, bool heldWhole, Bounty incoming, bool incomingWhole) {
    if (held == null) return incoming;
    final bool keepPage = heldWhole && !incomingWhole;
    final bool settled = incoming.status == BountyStatus.settled;
    return Bounty(
      id: incoming.id,
      ownerId: incoming.ownerId,
      ownerName: incoming.ownerName,
      tenantId: incoming.tenantId,
      kind: incoming.kind,
      title: incoming.title,
      details: incoming.details,
      budget: incoming.budget,
      postedAt: incoming.postedAt,
      status: incoming.status,
      claims: keepPage ? held.claims : incoming.claims,
      settledWithId: incoming.settledWithId ?? (keepPage && settled ? held.settledWithId : null),
      settledWithName: incoming.settledWithName ?? (keepPage && settled ? held.settledWithName : null),
      stars: incoming.stars ?? (settled ? held.stars : null),
      closedAt: incoming.closedAt ?? (keepPage ? held.closedAt : null),
      categoryId: incoming.categoryId,
      requestOnly: incoming.requestOnly,
      expiresAt: incoming.expiresAt,
      claimTotal: incoming.claimTotal,
      viewerClaimantId: incomingWhole ? incoming.viewerClaimantId : incoming.viewerClaimantId ?? held.viewerClaimantId,
    );
  }
}

final NotifierProvider<ServerBounties, ServerBountiesState> serverBountiesProvider =
    NotifierProvider<ServerBounties, ServerBountiesState>(ServerBounties.new);

/// [b] filed under the college [tenantId].
Bounty _inCollege(Bounty b, String tenantId) => b.tenantId == tenantId
    ? b
    : Bounty(
        id: b.id,
        ownerId: b.ownerId,
        ownerName: b.ownerName,
        tenantId: tenantId,
        kind: b.kind,
        title: b.title,
        details: b.details,
        budget: b.budget,
        postedAt: b.postedAt,
        status: b.status,
        claims: b.claims,
        settledWithId: b.settledWithId,
        settledWithName: b.settledWithName,
        stars: b.stars,
        closedAt: b.closedAt,
        categoryId: b.categoryId,
        requestOnly: b.requestOnly,
        expiresAt: b.expiresAt,
        claimTotal: b.claimTotal,
        viewerClaimantId: b.viewerClaimantId,
      );

/// Every post held, by id, filed under the signed-in student's college (the server shows a student their own
/// college's posts only).
final Provider<Map<String, Bounty>> serverBountiesByIdProvider = Provider<Map<String, Bounty>>((Ref ref) {
  final Map<String, Bounty> records =
      ref.watch(serverBountiesProvider.select((ServerBountiesState s) => s.records));
  final String tenant = ref.watch(bountyTenantIdProvider);
  return Map<String, Bounty>.unmodifiable(<String, Bounty>{
    for (final Bounty b in records.values) b.id: _inCollege(b, tenant),
  });
});

// ─── The board and Account's list ─────────────────────────────────────────────

/// One fetched list of posts (the board, or Account's): their ids in the server's order, and how the last fetch went.
@immutable
class BountyListState {
  const BountyListState({
    this.ids = const <String>[],
    this.loading = false,
    this.failure,
    this.reachedLimit = false,
  });

  final List<String> ids;

  /// True until the first fetch has answered.
  final bool loading;

  /// Why the last fetch did not get through, or null.
  final Failed? failure;

  /// True when the board's fetch stopped at [bountiesMostPages] pages: the college may have more requests up.
  final bool reachedLimit;

  BountyListState failed(Failed why) => BountyListState(ids: ids, failure: why, reachedLimit: reachedLimit);

  @override
  bool operator ==(Object other) =>
      other is BountyListState &&
      listEquals(other.ids, ids) &&
      other.loading == loading &&
      other.failure == failure &&
      other.reachedLimit == reachedLimit;

  @override
  int get hashCode => Object.hash(Object.hashAll(ids), loading, failure, reachedLimit);
}

/// The ids of [found], each once, in order (the server's page marker is a place in its list, so a post added between
/// two pages can come twice).
List<String> _onceEach(Iterable<Bounty> found) {
  final Set<String> seen = <String>{};
  return List<String>.unmodifiable(<String>[
    for (final Bounty b in found)
      if (seen.add(b.id)) b.id,
  ]);
}

/// The Bounty Board as the server answers it for the chip chosen ([bountyFilterProvider]).
class ServerBountyBoard extends Notifier<BountyListState> {
  Timer? _poll;

  /// Counts the fetches started; an answer that comes after a newer fetch started (the chip changed meanwhile) is
  /// thrown away.
  int _asked = 0;

  @override
  BountyListState build() {
    ref.onDispose(() => _poll?.cancel());
    _poll?.cancel();
    // A fetch started before this start (another student, or nobody, signed in since) is not this student's.
    _asked += 1;
    final String? student = ref.watch(signedInStudentIdProvider);
    ref.watch(browsingCollegeNameProvider);
    if (student == null) return const BountyListState();
    // A new chip asks again; the posts held keep showing (filtered by the chip) until the answer comes.
    ref.listen<BountyFilter>(bountyFilterProvider, (_, _) => unawaited(refresh()));
    unawaited(Future<void>.microtask(refresh));
    _poll = Timer.periodic(bountiesRefreshEvery, (_) => unawaited(refresh()));
    return const BountyListState(loading: true);
  }

  /// Fetches the board again (every page, up to the cap), and the category list with it.
  Future<void> refresh() async {
    if (!ref.mounted) return;
    final int ask = _asked += 1;
    unawaited(ref.read(serverBountyCategoriesProvider.notifier).refresh());
    final BountyFilter filter = ref.read(bountyFilterProvider);
    // The Meals chip shows the meals' notes only (handed in by the router), never a request: nothing to ask.
    if (filter == BountyFilter.meals) {
      state = const BountyListState();
      return;
    }
    final LookingForApi api = ref.read(lookingForApiProvider);
    final List<Bounty> found = <Bounty>[];
    String? cursor;
    bool more = false;
    for (int page = 0; page < bountiesMostPages; page += 1) {
      final BountiesPage answer = await api.board(filter, cursor: cursor);
      if (!ref.mounted || ask != _asked) return;
      final List<Bounty>? bounties = answer.bounties;
      if (bounties == null) {
        if (page == 0) {
          state = state.failed(answer.failure ?? const Failed(FailureReason.serviceDown));
          return;
        }
        break;
      }
      found.addAll(bounties);
      cursor = answer.nextCursor;
      more = cursor != null;
      if (!more) break;
    }
    ref.read(serverBountiesProvider.notifier).hold(found);
    state = BountyListState(ids: _onceEach(found), reachedLimit: more);
  }
}

final NotifierProvider<ServerBountyBoard, BountyListState> serverBountyBoardProvider =
    NotifierProvider<ServerBountyBoard, BountyListState>(ServerBountyBoard.new);

/// Account's list: every post of the signed-in student's, every state.
class ServerMyBounties extends Notifier<BountyListState> {
  Timer? _poll;

  /// The claim count each post had when its whole page was last asked for, so a new claim asks again.
  final Map<String, int> _askedAt = <String, int>{};

  /// Raised each time this is built afresh (another student signed in, or nobody): an answer to a request made
  /// before that is the earlier student's, and is dropped. (A Notifier stays "mounted" when it is built again.)
  int _round = 0;

  @override
  BountyListState build() {
    _round += 1;
    ref.onDispose(() => _poll?.cancel());
    _poll?.cancel();
    _askedAt.clear();
    final String? student = ref.watch(signedInStudentIdProvider);
    ref.watch(browsingCollegeNameProvider);
    if (student == null) return const BountyListState();
    unawaited(Future<void>.microtask(refresh));
    _poll = Timer.periodic(bountiesRefreshEvery, (_) => unawaited(refresh()));
    return const BountyListState(loading: true);
  }

  Future<void> refresh() async {
    if (!ref.mounted) return;
    final int round = _round;
    final BountiesPage answer = await ref.read(lookingForApiProvider).mine();
    if (!ref.mounted || round != _round) return;
    final List<Bounty>? mine = answer.bounties;
    if (mine == null) {
      state = state.failed(answer.failure ?? const Failed(FailureReason.serviceDown));
      return;
    }
    final ServerBounties store = ref.read(serverBountiesProvider.notifier);
    store.hold(mine);
    state = BountyListState(ids: _onceEach(mine));
    // The names of who claimed each post, and who a settled one was settled with, come with its whole page only.
    for (final Bounty b in mine) {
      final bool wanted = b.claimCount > 0 || b.status == BountyStatus.settled;
      if (!wanted || _askedAt[b.id] == b.claimCount) continue;
      _askedAt[b.id] = b.claimCount;
      unawaited(store.load(b.id));
    }
  }
}

final NotifierProvider<ServerMyBounties, BountyListState> serverMyBountiesProvider =
    NotifierProvider<ServerMyBounties, BountyListState>(ServerMyBounties.new);

// ─── One post's page ──────────────────────────────────────────────────────────

/// Where the opening of one post's page stands.
enum BountyLookupStep {
  /// getRequest has not answered yet (the page may already show the post from a card).
  loading,

  /// The post is held whole.
  shown,

  /// The server does not show it to this student: gone, another college's, or closed and not theirs.
  gone,

  /// The request did not get through, and nothing is held: [BountyLookup.failure] says why.
  failed,
}

@immutable
class BountyLookup {
  const BountyLookup(this.step, {this.failure});

  final BountyLookupStep step;
  final Failed? failure;

  @override
  bool operator ==(Object other) => other is BountyLookup && other.step == step && other.failure == failure;

  @override
  int get hashCode => Object.hash(step, failure);
}

/// Opens the post [id]: asks the server for its whole page, once. A post's page watches it (through
/// bountyByIdProvider), so it lives as long as the page is open: a redraw asks nothing, and opening the page again
/// later asks again (the server counts that as a view, once a day per student, and never the owner's own look).
class BountyOpening extends Notifier<BountyLookup> {
  BountyOpening(this.id);

  final String id;

  @override
  BountyLookup build() {
    // Asking talks to the server, which a provider may not wait for while it is being built: so just after.
    unawaited(Future<void>.microtask(_ask));
    return const BountyLookup(BountyLookupStep.loading);
  }

  /// Asks again (the page's Try again after a failure).
  Future<void> retry() async {
    state = const BountyLookup(BountyLookupStep.loading);
    await _ask();
  }

  Future<void> _ask() async {
    if (!ref.mounted) return;
    final BountyAnswer answer = await ref.read(serverBountiesProvider.notifier).load(id);
    if (!ref.mounted) return;
    final Failed? failure = answer.failure;
    state = switch (answer) {
      BountyAnswer(bounty: Bounty()) => const BountyLookup(BountyLookupStep.shown),
      _ when failure != null => ref.read(serverBountiesByIdProvider).containsKey(id)
          ? const BountyLookup(BountyLookupStep.shown)
          : BountyLookup(BountyLookupStep.failed, failure: failure),
      _ => const BountyLookup(BountyLookupStep.gone),
    };
  }
}

final bountyOpeningProvider =
    NotifierProvider.autoDispose.family<BountyOpening, BountyLookup, String>(BountyOpening.new);

// ─── Writes ───────────────────────────────────────────────────────────────────

/// The server build's writes.
class ServerLookingForWrites implements LookingForWrites {
  ServerLookingForWrites(this._ref);

  final Ref _ref;

  /// The draft (and check) last sent to createRequest and the request id it went with. Pressing post again on the
  /// SAME entries after "did not get through" sends the same id, so a post whose answer was lost is not made twice.
  BountyDraft? _lastDraft;
  String? _lastCheckId;
  String? _lastPostRequestId;

  /// The same for a claim: the post, the words and the request id.
  String? _lastClaimKey;
  String? _lastClaimRequestId;

  LookingForApi get _api => _ref.read(lookingForApiProvider);

  ServerBounties get _store => _ref.read(serverBountiesProvider.notifier);

  /// The board and Account's list read again, when something is showing them.
  void _listsChanged() {
    if (_ref.exists(serverBountyBoardProvider)) unawaited(_ref.read(serverBountyBoardProvider.notifier).refresh());
    if (_ref.exists(serverMyBountiesProvider)) unawaited(_ref.read(serverMyBountiesProvider.notifier).refresh());
  }

  static Invalid _invalid(Map<BountyField, String> problems) =>
      Invalid(<String, String>{for (final MapEntry<BountyField, String> p in problems.entries) p.key.name: p.value});

  @override
  Future<Outcome> post(BountyDraft draft, {String? answerCheckId}) async {
    // The form's own rules first, so a mistake is answered at once; Serverpod checks its rules again.
    final Map<BountyField, String> problems = draft.problems(needsCategory: true);
    if (problems.isNotEmpty) return _invalid(problems);
    final bool same = draft == _lastDraft && answerCheckId == _lastCheckId && _lastPostRequestId != null;
    final String requestId = same ? _lastPostRequestId! : newRequestId();
    _lastDraft = draft;
    _lastCheckId = answerCheckId;
    _lastPostRequestId = requestId;
    final Outcome outcome = await _api.create(draft, requestId: requestId, answerCheckId: answerCheckId);
    if (outcome is! Failed) {
      _lastDraft = null;
      _lastCheckId = null;
      _lastPostRequestId = null;
    }
    if (outcome case Succeeded(:final String id?)) {
      // Fetched in full now (the owner's own look is not a view), so its page and Account have it at once.
      await _store.load(id);
      _listsChanged();
    }
    return outcome;
  }

  @override
  Future<Outcome> saveEdit(String id, BountyDraft draft) async {
    final Map<BountyField, String> problems = draft.problems(needsCategory: true);
    if (problems.isNotEmpty) return _invalid(problems);
    final BountyWriteAnswer answer = await _api.update(id, draft);
    return _kept(id, answer);
  }

  @override
  Future<Outcome> claim(String id, {required String text}) async {
    final String words = text.trim();
    if (words.isEmpty) return const Invalid(<String, String>{messageTextField: 'Write a message first.'});
    if (words.length > messageMaxLength) {
      return const Invalid(<String, String>{messageTextField: 'Keep a message to $messageMaxLength characters.'});
    }
    final String key = '$id\n$words';
    final String requestId =
        key == _lastClaimKey && _lastClaimRequestId != null ? _lastClaimRequestId! : newRequestId();
    _lastClaimKey = key;
    _lastClaimRequestId = requestId;
    final Outcome outcome = await _api.claim(id, words, requestId: requestId);
    if (outcome is! Failed) {
      _lastClaimKey = null;
      _lastClaimRequestId = null;
    }
    if (outcome.succeeded) {
      final String? me = _ref.read(signedInStudentIdProvider);
      if (me != null) _store.markClaimed(id, me);
      // The claim's chat is new (or got a new message): Chat Archives reads its list again, so "Open chat" and the
      // Chats tab find it.
      if (_ref.exists(serverChatProvider)) unawaited(_ref.read(serverChatProvider).refreshList());
      _listsChanged();
    }
    return outcome;
  }

  @override
  Future<SettleAnswer> settle(String id, {required String? claimantId, required int? stars, String? body}) async {
    // The page's own rules first. Whether stars are needed is the server's to say: not when staff removed the
    // requester's earlier rating of that student.
    final Map<String, String> problems = <String, String>{
      if (claimantId == null) settleClaimantField: 'Choose the student who helped you.',
      if (stars != null && (stars < lowestStars || stars > highestStars))
        settleStarsField: 'Choose how many stars to give, from 1 to 5.',
      if (ratingTextLength(body ?? '') > ratingTextMax) settleTextField: ratingTextTooLongWords,
    };
    if (problems.isNotEmpty) return SettleAnswer(Invalid(problems));
    final String? text = tidyRatingText(body);
    final SettleAnswer answer = await _api.settle(id, claimantId: claimantId!, stars: stars, body: text);
    final Bounty? settled = answer.bounty;
    if (answer.outcome.succeeded && settled != null) {
      // The server does not send the stars back; the app keeps the ones it just gave, for the post's page.
      _store.put(answer.ratingWritten ? settled.copyWith(stars: stars) : settled, whole: true);
      _listsChanged();
    }
    return answer;
  }

  @override
  Future<Outcome> takeDown(String id) async => _kept(id, await _api.close(id));

  @override
  Future<Outcome> renew(String id) async => _kept(id, await _api.renew(id));

  /// Keeps the post a write answered with, reads the lists again, and answers with the outcome.
  Outcome _kept(String id, BountyWriteAnswer answer) {
    if (!answer.outcome.succeeded) return answer.outcome;
    final Bounty? bounty = answer.bounty;
    if (bounty != null) _store.put(bounty, whole: true);
    _listsChanged();
    return Succeeded(id: id);
  }
}

// ─── "Already on LCM?" ────────────────────────────────────────────────────────

/// The server build's "Already on LCM?" check (SRS 2.2). The practice copy's two finders search the phone's own
/// listings and services by their words; here the server searches its own by what they mean, and keeps a record of
/// each showing.
class ServerBountyAnswers {
  ServerBountyAnswers(this._ref);

  final Ref _ref;

  Future<AnswersCheck>? _asking;
  BountyDraft? _askingFor;

  LookingForApi get _api => _ref.read(lookingForApiProvider);

  /// Asks findAnswers about [draft], once: a second press while the first is on its way gets the same answer.
  Future<AnswersCheck> check(BountyDraft draft) {
    final Future<AnswersCheck>? asking = _asking;
    if (asking != null && draft == _askingFor) return asking;
    _askingFor = draft;
    final Future<AnswersCheck> next = _ask(draft);
    _asking = next;
    unawaited(next.whenComplete(() {
      if (identical(_asking, next)) {
        _asking = null;
        _askingFor = null;
      }
    }));
    return next;
  }

  Future<AnswersCheck> _ask(BountyDraft draft) async {
    final ServerBountyCategories names = _ref.read(serverBountyCategoriesProvider.notifier);
    // The rows name each answer's category: the list is fetched first when the app has none yet.
    if (_ref.read(serverBountyCategoriesProvider).isEmpty) await names.refresh();
    final List<BountyCategory> categories = _ref.read(serverBountyCategoriesProvider);
    final BountyBoard? wants = bountyCategoryById(categories, draft.categoryId)?.board ??
        switch (draft.kind) {
          BountyKind.item => BountyBoard.item,
          BountyKind.service => BountyBoard.service,
          null => null,
        };
    return _api.findAnswers(
      title: draft.title.trim(),
      details: draft.details.trim(),
      wants: wants,
      // The category picked on the form: the server gives a head start to things filed under it.
      categoryId: draft.categoryId,
      categories: categories,
    );
  }

  /// Stores what the student did after the sheet of the check [checkId]: [row] names the answer opened or messaged.
  /// Nothing is shown when it does not get through; the answer says so for a test.
  Future<Outcome> record(String checkId, SuggestionAction action, {KindedSuggestion? row}) =>
      _api.recordChoice(checkId, action, row: row);
}

final Provider<ServerBountyAnswers> bountyAnswersProvider = Provider<ServerBountyAnswers>(ServerBountyAnswers.new);
