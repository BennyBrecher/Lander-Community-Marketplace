// The SERVER build's Looking For data (features/bounties/data/server_bounties.dart and serverpod_bounties.dart),
// against stand-ins for the generated client's LookingFor and Listings endpoints: the Bounty Board paged to the cap
// with the chips' kinds, one post's page asked for once per opening (closed ones of mine and ones I claimed included),
// Account's list in every state, the categories for the form, the writes with their request ids and the server's
// field names (the zero budget, expiry and renewal, a claim that returns its conversation, settling with and without
// stars), the "Already on LCM?" check and its record, and the practice copy's pretend claims kept out.
// Run with the command in README.md.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override, ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_category.dart';
import 'package:lcm/features/bounties/data/bounty_draft.dart';
import 'package:lcm/features/bounties/data/bounty_suggestions.dart';
import 'package:lcm/features/bounties/data/bounty_writes.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/bounties/data/serverpod_bounties.dart';
import 'package:lcm/features/bounties/data/simulated_claims.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm_client/lcm_client.dart' as api;

/// Stands where the network would be: the fake endpoints never reach it, and say so if they ever did.
class _NoNetwork implements api.EndpointCaller {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('a fake endpoint tried to reach the network: ${invocation.memberName}');
}

api.Outcome _ok() => api.Outcome(code: api.OutcomeCode.success);

api.Outcome _no(api.OutcomeCode code, String reason, {String? field}) =>
    api.Outcome(code: code, reason: reason, field: field);

final DateTime _utc = DateTime.utc(2026, 12, 15, 12);

/// A card of the post [id] by [requester] (12 is the student signed in).
api.RequestCard _card(
  int id,
  String title, {
  int requester = 31,
  int budgetCents = 4000,
  int categoryId = 1,
  api.CategoryKind kind = api.CategoryKind.item,
  api.LookingForStatus status = api.LookingForStatus.open,
  int claims = 0,
  int ageHours = 0,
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
      requesterUsername: 'student_$requester',
      status: status,
      claimCount: claims,
      createdAt: _utc.subtract(Duration(hours: ageHours)),
      expiresAt: expiresAt ?? _utc.add(const Duration(days: 30)),
    );

api.RequestDetail _detail(
  api.RequestCard card, {
  bool claimedByMe = false,
  List<api.RequestClaimView>? claims,
  int? settledWithId,
  String? settledWithUsername,
  DateTime? settledAt,
}) =>
    api.RequestDetail(
      request: card,
      isMine: card.requesterId == 12,
      claimedByMe: claimedByMe,
      claims: claims,
      settledWithId: settledWithId,
      settledWithUsername: settledWithUsername,
      settledAt: settledAt,
    );

api.RequestClaimView _claimView(int claimant, int conversation) => api.RequestClaimView(
      claimantId: claimant,
      claimantUsername: 'student_$claimant',
      conversationId: conversation,
      createdAt: _utc,
    );

/// Serverpod's LookingFor endpoint, answering what a test tells it to and noting what it was asked.
class _FakeLookingFor extends api.EndpointLookingFor {
  _FakeLookingFor() : super(_NoNetwork());

  final List<String> asked = <String>[];
  final List<api.RequestDraft> drafts = <api.RequestDraft>[];
  final List<String> requestIds = <String>[];
  final List<int?> checkIds = <int?>[];

  FutureOr<api.RequestSearchResult> Function(api.CategoryKind? kind, String? cursor) onSearch =
      (api.CategoryKind? _, String? _) => api.RequestSearchResult(outcome: _ok(), items: <api.RequestCard>[]);
  FutureOr<api.RequestResult> Function(int id) onGet =
      (int _) => api.RequestResult(outcome: _no(api.OutcomeCode.forbidden, 'This request is no longer on LCM.'));
  FutureOr<api.MyRequestsResult> Function() onMine =
      () => api.MyRequestsResult(outcome: _ok(), items: <api.RequestCard>[]);
  FutureOr<api.FindAnswersResult> Function(String title, String details, api.CategoryKind? wants) onFind =
      (String _, String _, api.CategoryKind? _) => api.FindAnswersResult(outcome: _ok(), answers: <api.AnswerEntry>[]);
  FutureOr<api.ActionResult> Function() onRecord = () => api.ActionResult(outcome: _ok());
  FutureOr<api.CreateRequestResult> Function() onCreate =
      () => api.CreateRequestResult(outcome: _ok(), postId: 90);
  FutureOr<api.RequestResult> Function(int id, api.RequestDraft draft) onUpdate =
      (int id, api.RequestDraft d) => api.RequestResult(outcome: _ok());
  FutureOr<api.ClaimRequestResult> Function(int id, String text) onClaim =
      (int id, String _) => api.ClaimRequestResult(outcome: _ok(), postId: id, conversationId: 501);
  FutureOr<api.SettleRequestResult> Function(int id, int claimant, int? stars) onSettle =
      (int _, int _, int? _) => api.SettleRequestResult(outcome: _ok(), ratingWritten: true);
  FutureOr<api.RequestResult> Function(int id) onClose = (int _) => api.RequestResult(outcome: _ok());
  FutureOr<api.RequestResult> Function(int id) onRenew = (int _) => api.RequestResult(outcome: _ok());

  @override
  Future<api.RequestSearchResult> searchRequests({
    String? query,
    int? categoryId,
    api.CategoryKind? kind,
    String? cursor,
    required int pageSize,
  }) async {
    asked.add('search ${kind?.name ?? '-'} ${cursor ?? '-'} $pageSize');
    return onSearch(kind, cursor);
  }

  @override
  Future<api.RequestResult> getRequest(int postId) async {
    asked.add('get $postId');
    return onGet(postId);
  }

  @override
  Future<api.MyRequestsResult> listMyRequests() async {
    asked.add('mine');
    return onMine();
  }

  @override
  Future<api.FindAnswersResult> findAnswers(
    String title,
    String details,
    api.CategoryKind? wantsKind, {
    int? categoryId,
  }) async {
    asked.add('find ${wantsKind?.name ?? '-'}');
    return onFind(title, details, wantsKind);
  }

  @override
  Future<api.ActionResult> recordAnswerChoice(
    int checkId,
    api.AnswerChoice choice, {
    api.AnswerTargetKind? targetKind,
    int? targetId,
  }) async {
    asked.add('record $checkId ${choice.name} ${targetKind?.name ?? '-'} ${targetId ?? '-'}');
    return onRecord();
  }

  @override
  Future<api.CreateRequestResult> createRequest(api.RequestDraft draft, String requestId, {int? answerCheckId}) async {
    asked.add('create');
    drafts.add(draft);
    requestIds.add(requestId);
    checkIds.add(answerCheckId);
    return onCreate();
  }

  @override
  Future<api.RequestResult> updateMyRequest(int postId, api.RequestDraft draft) async {
    asked.add('update $postId');
    drafts.add(draft);
    return onUpdate(postId, draft);
  }

  @override
  Future<api.ClaimRequestResult> claimRequest(int postId, String text, String requestId) async {
    asked.add('claim $postId $text');
    requestIds.add(requestId);
    return onClaim(postId, text);
  }

  @override
  Future<api.SettleRequestResult> settleMyRequest(int postId, int claimantId, int? stars, {String? body}) async {
    asked.add('settle $postId $claimantId ${stars ?? '-'} ${body ?? '-'}');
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
class _FakeCategories extends api.EndpointListings {
  _FakeCategories() : super(_NoNetwork());

  List<api.CategoryView> rows = _categories();
  bool down = false;
  int asked = 0;

  @override
  Future<api.CategoriesResult> listCategories() async {
    asked += 1;
    if (down) {
      return api.CategoriesResult(
        outcome: _no(api.OutcomeCode.temporary_failure, 'Down'),
        categories: <api.CategoryView>[],
      );
    }
    return api.CategoriesResult(outcome: _ok(), categories: rows);
  }
}

api.CategoryView _category(int id, api.CategoryKind kind, String slug, String name, int order,
        {int? parentId, bool retired = false}) =>
    api.CategoryView(
      id: id,
      parentId: parentId,
      kind: kind,
      slug: slug,
      name: name,
      sortOrder: order,
      freeOnly: false,
      retired: retired,
    );

/// Every board's categories, given out of order, with one child, one retired and the item board's catch-all.
List<api.CategoryView> _categories() => <api.CategoryView>[
      _category(21, api.CategoryKind.service, 'tutoring-lessons', 'Tutoring & lessons', 1205),
      _category(40, api.CategoryKind.request, 'rides', 'Rides', 1302),
      _category(2, api.CategoryKind.item, 'books', 'Books', 2),
      _category(1, api.CategoryKind.item, 'electronics', 'Electronics', 1),
      _category(3, api.CategoryKind.item, 'phones', 'Phones', 1, parentId: 1),
      _category(4, api.CategoryKind.item, 'dorm', 'Dorm', 3, retired: true),
      _category(9, api.CategoryKind.item, 'other', 'Other', 99),
      _category(41, api.CategoryKind.request, 'gigs-jobs', 'Gigs & jobs', 1301),
    ];

/// The student signed in: id 12, of college-1. A made-up name.
const Account _me = Account(
  id: '12',
  username: 'student_a',
  tenantId: 'college-1',
  email: 'student.a@example.test',
  major: '',
);

/// A messages store that starts with nothing and never asks the server.
class _Held extends MessagesStore {
  @override
  List<Conversation> build() => const <Conversation>[];
}

/// A container of the server build with the fakes plugged in and the student signed in. Disposed when the test ends.
ProviderContainer _container(_FakeLookingFor lookingFor, [_FakeCategories? categories]) {
  final ProviderContainer c = ProviderContainer(
    overrides: <Override>[
      wallClockProvider.overrideWithValue(() => _utc.toLocal()),
      demoClockProvider.overrideWithValue(() => _utc.toLocal()),
      currentAccountProvider.overrideWithValue(_me),
      browsingCollegeNameProvider.overrideWithValue(null),
      lookingForApiProvider.overrideWithValue(ServerpodLookingForApi(lookingFor, categories ?? _FakeCategories())),
      messagesStoreProvider.overrideWith(_Held.new),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

/// Lets everything already queued run (the fetches start just after a provider is built).
Future<void> _settle() async {
  for (int i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// Keeps [provider] alive the way a screen watching it would, and lets its first fetches answer.
Future<ProviderSubscription<T>> _watch<T>(ProviderContainer c, ProviderListenable<T> provider) async {
  final ProviderSubscription<T> sub = c.listen<T>(provider, (_, _) {});
  await _settle();
  return sub;
}

List<String> _ids(List<Bounty> list) => <String>[for (final Bounty b in list) b.id];

/// A ready request, filed under Electronics (id 1).
const BountyDraft _fridge = BountyDraft(
  title: 'Mini fridge for my dorm room',
  details: 'Anything that fits under a desk, working and clean.',
  budget: '50',
  categoryId: '1',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue);
  });

  group('the Bounty Board', () {
    test('pages through to the end, newest first as the server sent it, every card translated', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onSearch = (api.CategoryKind? kind, String? cursor) => switch (cursor) {
            null => api.RequestSearchResult(
                outcome: _ok(),
                items: <api.RequestCard>[
                  _card(7, 'Mini fridge', claims: 2),
                  _card(6, 'Ride to Newark', budgetCents: 0, categoryId: 40, kind: api.CategoryKind.request,
                      ageHours: 3),
                ],
                nextCursor: 'p2',
              ),
            _ => api.RequestSearchResult(
                outcome: _ok(),
                items: <api.RequestCard>[_card(5, 'Calc tutor', categoryId: 21, kind: api.CategoryKind.service)],
              ),
          };
      final ProviderContainer c = _container(lf);
      await _watch(c, boardBountiesProvider);
      expect(lf.asked.where((String a) => a.startsWith('search')),
          <String>['search - - $bountiesPageSize', 'search - p2 $bountiesPageSize']);
      expect(_ids(c.read(boardBountiesProvider)), <String>['7', '6', '5'], reason: 'the server\'s order, kept');

      final Bounty fridge = c.read(boardBountiesProvider).first;
      expect(fridge.ownerId, '31');
      expect(fridge.ownerName, 'student_31');
      expect(fridge.tenantId, _me.tenantId, reason: 'filed under the signed-in student\'s college');
      expect(fridge.kind, BountyKind.item);
      expect(fridge.budget, 40, reason: '4000 cents are \$40');
      expect(fridge.budgetWords, r'Up to $40');
      expect(fridge.claimWords, '2 claims', reason: 'the card\'s count, though the names are the requester\'s only');
      expect(fridge.claims, isEmpty);
      expect(fridge.categoryId, '1');
      expect(fridge.expiresAt, _utc.add(const Duration(days: 30)).toLocal());
      expect(fridge.canRenew, isTrue);
      expect(fridge.postedAt, _utc.toLocal());

      final Bounty ride = c.read(boardBountiesProvider)[1];
      expect(ride.budgetWords, 'Hoping for free', reason: 'a budget of 0 cents');
      expect(ride.kind, BountyKind.service, reason: 'a request-only category is on the Services chip');
      expect(ride.requestOnly, isTrue);
      expect(c.read(serverBountyBoardProvider).reachedLimit, isFalse);
    });

    test('stops at the cap, like the Service Hub, and says the college may have more', () async {
      int page = 0;
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onSearch = (api.CategoryKind? kind, String? cursor) {
        page += 1;
        return api.RequestSearchResult(
          outcome: _ok(),
          items: <api.RequestCard>[_card(page, 'Request $page')],
          nextCursor: 'p${page + 1}',
        );
      };
      final ProviderContainer c = _container(lf);
      await _watch(c, boardBountiesProvider);
      expect(lf.asked.where((String a) => a.startsWith('search')), hasLength(bountiesMostPages));
      expect(c.read(serverBountyBoardProvider).reachedLimit, isTrue);
      expect(c.read(boardBountiesProvider), hasLength(bountiesMostPages));
    });

    test('each chip asks the server for its kind; services include the request-only categories', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onSearch = (api.CategoryKind? kind, String? cursor) => api.RequestSearchResult(
            outcome: _ok(),
            items: <api.RequestCard>[
              if (kind != api.CategoryKind.service) _card(7, 'Mini fridge'),
              if (kind != api.CategoryKind.item) _card(6, 'Ride', categoryId: 40, kind: api.CategoryKind.request),
            ],
          );
      final ProviderContainer c = _container(lf);
      await _watch(c, boardBountiesProvider);
      expect(_ids(c.read(boardBountiesProvider)), <String>['7', '6']);

      c.read(bountyFilterProvider.notifier).choose(BountyFilter.services);
      // At once, before the server answers, the chip filters what is held.
      expect(_ids(c.read(boardBountiesProvider)), <String>['6']);
      await _settle();
      c.read(bountyFilterProvider.notifier).choose(BountyFilter.items);
      await _settle();
      expect(_ids(c.read(boardBountiesProvider)), <String>['7']);
      expect(lf.asked.where((String a) => a.startsWith('search')).toList(), <String>[
        'search - - $bountiesPageSize',
        'search service - $bountiesPageSize',
        'search item - $bountiesPageSize',
      ]);
      expect(bountyKindForFilter(BountyFilter.all), isNull);
    });

    test('a board that does not load says why and shows nothing made up', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onSearch = (api.CategoryKind? kind, String? cursor) => api.RequestSearchResult(
            outcome: _no(api.OutcomeCode.temporary_failure, 'Down'),
            items: <api.RequestCard>[],
          );
      final ProviderContainer c = _container(lf);
      await _watch(c, boardBountiesProvider);
      expect(c.read(serverBountyBoardProvider).failure, isA<Failed>());
      expect(c.read(serverBountyBoardProvider).loading, isFalse);
      expect(c.read(boardBountiesProvider), isEmpty);
      expect(c.exists(bountyStoreProvider), isFalse, reason: 'the practice copy\'s requests were never read');
    });

    test('a refused search (signed out, onboarding not finished) is a board that did not come', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onSearch = (api.CategoryKind? kind, String? cursor) => api.RequestSearchResult(
            outcome: _no(api.OutcomeCode.forbidden, 'Finish setting up your account first.'),
            items: <api.RequestCard>[],
          );
      final ProviderContainer c = _container(lf);
      await _watch(c, boardBountiesProvider);
      expect(c.read(serverBountyBoardProvider).failure, isA<Failed>());
    });
  });

  group('one request\'s page', () {
    test('getRequest once per opening: a redraw asks nothing, closing and opening again asks again', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onGet = (int id) => api.RequestResult(outcome: _ok(), request: _detail(_card(id, 'Mini fridge')));
      final ProviderContainer c = _container(lf);
      final ProviderSubscription<Bounty?> page = await _watch(c, bountyByIdProvider('7'));
      expect(page.read()!.title, 'Mini fridge');
      expect(c.read(bountyOpeningProvider('7')).step, BountyLookupStep.shown);
      c.read(bountyByIdProvider('7'));
      await _settle();
      expect(lf.asked.where((String a) => a.startsWith('get')), <String>['get 7']);
      page.close();
      await _settle();
      await _watch(c, bountyByIdProvider('7'));
      expect(lf.asked.where((String a) => a.startsWith('get')), <String>['get 7', 'get 7']);
    });

    test('the requester sees who claimed it, each with the chat their claim opened', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onGet = (int id) => api.RequestResult(
            outcome: _ok(),
            request: _detail(_card(id, 'Mini fridge', requester: 12, claims: 2),
                claims: <api.RequestClaimView>[_claimView(31, 501), _claimView(32, 502)]),
          );
      final ProviderContainer c = _container(lf);
      final Bounty mine = (await _watch(c, bountyByIdProvider('8'))).read()!;
      expect(mine.ownerId, _me.id);
      expect(<String>[for (final BountyClaim cl in mine.claims) cl.claimantName], <String>['student_31', 'student_32']);
      expect(mine.claims.first.conversationId, '501');
      expect(mine.claims.first.claimantId, '31');
      expect(mine.claimWords, '2 claims');
      expect(mine.claimedBy('32'), isTrue);
    });

    test('a closed post of mine and a closed post I claimed open; a closed one of someone else\'s is gone', () async {
      final DateTime settledAt = _utc.subtract(const Duration(hours: 2));
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onGet = (int id) => switch (id) {
            // Mine, settled with student 31.
            1 => api.RequestResult(
                outcome: _ok(),
                request: _detail(_card(1, 'Desk lamp', requester: 12, status: api.LookingForStatus.settled, claims: 1),
                    claims: <api.RequestClaimView>[_claimView(31, 501)],
                    settledWithId: 31,
                    settledWithUsername: 'student_31',
                    settledAt: settledAt),
              ),
            // Someone else's, run out, and I claimed it.
            2 => api.RequestResult(
                outcome: _ok(),
                request: _detail(
                    _card(2, 'Calc notes', status: api.LookingForStatus.expired, expiresAt: settledAt, claims: 3),
                    claimedByMe: true),
              ),
            _ => api.RequestResult(outcome: _no(api.OutcomeCode.forbidden, 'This request is no longer on LCM.')),
          };
      final ProviderContainer c = _container(lf);
      final Bounty settled = (await _watch(c, bountyByIdProvider('1'))).read()!;
      expect(settled.status, BountyStatus.settled);
      expect(settled.settledWithId, '31');
      expect(settled.settledWithName, 'student_31');
      expect(settled.closedAt, settledAt.toLocal());
      expect(settled.canRenew, isFalse, reason: 'a settled post is never renewed');
      expect(settled.stars, isNull, reason: 'the server does not send the stars back');

      final Bounty claimed = (await _watch(c, bountyByIdProvider('2'))).read()!;
      expect(claimed.status, BountyStatus.takenDown, reason: 'expired: taken down or run out');
      expect(claimed.closedAt, settledAt.toLocal());
      expect(claimed.claimedBy(_me.id), isTrue, reason: 'the server said I claimed it');
      expect(claimed.claims, isEmpty, reason: 'the names are the requester\'s only');
      expect(claimed.claimWords, '3 claims');

      expect((await _watch(c, bountyByIdProvider('3'))).read(), isNull);
      expect(c.read(bountyOpeningProvider('3')).step, BountyLookupStep.gone);
    });

    test('a page that did not come says why, and Try again asks again', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onGet = (int id) => api.RequestResult(outcome: _no(api.OutcomeCode.temporary_failure, 'Down'));
      final ProviderContainer c = _container(lf);
      final ProviderSubscription<Bounty?> page = await _watch(c, bountyByIdProvider('7'));
      expect(page.read(), isNull);
      final BountyLookup lookup = c.read(bountyOpeningProvider('7'));
      expect(lookup.step, BountyLookupStep.failed);
      expect(lookup.failure!.reason, FailureReason.serviceDown);
      lf.onGet = (int id) => api.RequestResult(outcome: _ok(), request: _detail(_card(id, 'Mini fridge')));
      await c.read(bountyOpeningProvider('7').notifier).retry();
      expect(page.read()!.title, 'Mini fridge');
      expect(lf.asked.where((String a) => a.startsWith('get')), hasLength(2));
    });

    test('a card from the board never wipes the claims a whole page brought', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onGet = (int id) => api.RequestResult(
            outcome: _ok(),
            request: _detail(_card(id, 'Mini fridge', requester: 12, claims: 1),
                claims: <api.RequestClaimView>[_claimView(31, 501)]),
          );
      lf.onSearch = (api.CategoryKind? kind, String? cursor) => api.RequestSearchResult(
            outcome: _ok(),
            items: <api.RequestCard>[_card(8, 'Mini fridge, edited', requester: 12, claims: 1)],
          );
      final ProviderContainer c = _container(lf);
      await _watch(c, bountyByIdProvider('8'));
      await _watch(c, boardBountiesProvider);
      final Bounty held = c.read(serverBountiesByIdProvider)['8']!;
      expect(held.title, 'Mini fridge, edited', reason: 'the card\'s words are the newer');
      expect(held.claims.single.claimantName, 'student_31');
    });

    test('the edit form waits for the whole page when the app holds only a card', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onGet = (int id) =>
          api.RequestResult(outcome: _ok(), request: _detail(_card(id, 'Mini fridge', requester: 12)));
      final ProviderContainer c = _container(lf);
      final Bounty? b = await c.read(bountyToEditProvider('9').future);
      expect(b!.title, 'Mini fridge');
      expect(BountyDraft.fromBounty(b).categoryId, '1');
      expect(BountyDraft.fromBounty(b).budget, '40');
      expect(lf.asked, <String>['get 9']);
    });
  });

  group('my requests (Account)', () {
    test('every state, open ones first; the ones with claims or settled are fetched whole, once', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onMine = () => api.MyRequestsResult(outcome: _ok(), items: <api.RequestCard>[
            _card(3, 'Ride', requester: 12, status: api.LookingForStatus.expired),
            _card(2, 'Lamp', requester: 12, status: api.LookingForStatus.settled, claims: 1, ageHours: 1),
            _card(1, 'Fridge', requester: 12, claims: 2, ageHours: 2),
          ]);
      lf.onGet = (int id) => api.RequestResult(
            outcome: _ok(),
            request: _detail(_card(id, id == 1 ? 'Fridge' : 'Lamp', requester: 12, claims: id == 1 ? 2 : 1,
                status: id == 1 ? api.LookingForStatus.open : api.LookingForStatus.settled,
                ageHours: id == 1 ? 2 : 1),
                claims: <api.RequestClaimView>[_claimView(31, 501), if (id == 1) _claimView(32, 502)],
                settledWithId: id == 2 ? 31 : null,
                settledWithUsername: id == 2 ? 'student_31' : null),
          );
      final ProviderContainer c = _container(lf);
      await _watch(c, myBountiesProvider);
      expect(_ids(c.read(myBountiesProvider)), <String>['1', '3', '2'], reason: 'open first, then newest first');
      expect(c.read(myBountiesProvider)[1].status, BountyStatus.takenDown);
      expect(c.read(myBountiesProvider)[1].canRenew, isTrue);
      expect(lf.asked.where((String a) => a.startsWith('get')).toSet(), <String>{'get 1', 'get 2'});
      expect(c.read(myBountiesProvider).first.claims, hasLength(2));
      expect(c.read(myBountiesProvider).last.settledWithName, 'student_31');

      await c.read(serverMyBountiesProvider.notifier).refresh();
      await _settle();
      expect(lf.asked.where((String a) => a.startsWith('get')), hasLength(2), reason: 'no new claim, no new fetch');
      expect(c.exists(bountyStoreProvider), isFalse);
    });

    test('a list that does not load says why', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onMine = () => api.MyRequestsResult(outcome: _no(api.OutcomeCode.temporary_failure, 'Down'), items: []);
      final ProviderContainer c = _container(lf);
      await _watch(c, myBountiesProvider);
      expect(c.read(serverMyBountiesProvider).failure, isA<Failed>());
      expect(c.read(myBountiesProvider), isEmpty);
    });
  });

  group('categories for the form', () {
    test('every open category of every board, by board, a child after its parent; retired ones left out', () async {
      final _FakeCategories categories = _FakeCategories();
      final ProviderContainer c = _container(_FakeLookingFor(), categories);
      await _watch(c, bountyCategoriesProvider);
      expect(<String>[for (final BountyCategory b in c.read(bountyCategoriesProvider)) b.label], <String>[
        'Electronics',
        'Phones',
        'Books',
        'Other',
        'Tutoring & lessons',
        'Gigs & jobs',
        'Rides',
      ]);
      final BountyCategory rides = c.read(bountyCategoriesProvider).last;
      expect(rides.id, '40');
      expect(rides.board, BountyBoard.request);
      expect(rides.kind, BountyKind.service);
      // A retired category keeps its name for an old post.
      expect(c.read(bountyCategoryLabelProvider('4')), 'Dorm');
      expect(c.read(bountyCategoryLabelProvider('77')), isNull);
    });

    test('a list that does not come keeps the one held', () async {
      final _FakeCategories categories = _FakeCategories();
      final ProviderContainer c = _container(_FakeLookingFor(), categories);
      await _watch(c, bountyCategoriesProvider);
      categories.down = true;
      await c.read(serverBountyCategoriesProvider.notifier).refresh();
      expect(c.read(bountyCategoriesProvider), hasLength(7));
    });
  });

  group('posting and editing', () {
    test('a draft with no category is refused at once under the category box, and nothing is sent', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      final ProviderContainer c = _container(lf);
      final Outcome o = await c.read(lookingForWritesProvider).post(const BountyDraft(
            title: 'Mini fridge',
            kind: BountyKind.item,
            details: 'Small.',
            budget: '50',
          ));
      expect((o as Invalid).problems, <String, String>{
        BountyField.kind.name: 'Choose what kind of thing you are looking for.',
      });
      expect(lf.asked, isEmpty);
      expect(const BountyDraft().missingSentence(),
          "Still needed: what you need, a category, details and the most you'd pay.");
    });

    test('the budget goes in cents (0 for free), the check\'s id goes with it, and the new post is fetched', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onGet = (int id) =>
          api.RequestResult(outcome: _ok(), request: _detail(_card(id, 'Mini fridge', requester: 12)));
      final ProviderContainer c = _container(lf);
      final Outcome posted = await c.read(lookingForWritesProvider).post(_fridge, answerCheckId: '55');
      expect((posted as Succeeded).id, '90');
      expect(lf.drafts.single.budgetCents, 5000);
      expect(lf.drafts.single.categoryId, 1);
      expect(lf.drafts.single.title, _fridge.title);
      expect(lf.checkIds.single, 55);
      expect(lf.asked, <String>['create', 'get 90']);
      expect(c.read(serverBountiesByIdProvider)['90']!.ownerId, _me.id);

      await c.read(lookingForWritesProvider).post(_fridge.copyWith(budget: '0'));
      expect(lf.drafts.last.budgetCents, 0, reason: 'hoping for free');
      expect(lf.checkIds.last, isNull);
    });

    test('a post whose answer was lost is sent again with the same request id; a new one gets a new id', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onCreate = () => api.CreateRequestResult(outcome: _no(api.OutcomeCode.temporary_failure, 'Down'));
      final ProviderContainer c = _container(lf);
      final LookingForWrites writes = c.read(lookingForWritesProvider);
      expect(await writes.post(_fridge), isA<Failed>());
      lf.onCreate = () => api.CreateRequestResult(outcome: _ok(), postId: 91);
      expect(await writes.post(_fridge), isA<Succeeded>());
      expect(lf.requestIds[0], lf.requestIds[1], reason: 'the retry is the same request');
      await writes.post(_fridge);
      expect(lf.requestIds[2], isNot(lf.requestIds[1]), reason: 'a new post after a success');
      lf.onCreate = () => api.CreateRequestResult(outcome: _no(api.OutcomeCode.temporary_failure, 'Down'));
      await writes.post(_fridge);
      await writes.post(_fridge.copyWith(budget: '60'));
      expect(lf.requestIds[4], isNot(lf.requestIds[3]), reason: 'changed entries are a new request');
    });

    test('the server\'s field names land under the form\'s boxes; its refusal sentences pass through', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onCreate = () => api.CreateRequestResult(
            outcome: _no(api.OutcomeCode.invalid_input, 'Keep it under \$10000.', field: 'budgetCents'),
          );
      final ProviderContainer c = _container(lf);
      final Outcome budget = await c.read(lookingForWritesProvider).post(_fridge);
      expect((budget as Invalid).problems, <String, String>{BountyField.budget.name: r'Keep it under $10000.'});
      lf.onCreate = () => api.CreateRequestResult(
            outcome: _no(api.OutcomeCode.invalid_input, 'That category is closed.', field: 'categoryId'),
          );
      final Outcome category = await c.read(lookingForWritesProvider).post(_fridge.copyWith(title: 'Other'));
      expect((category as Invalid).problems.keys, <String>[BountyField.kind.name]);
      lf.onCreate = () => api.CreateRequestResult(
            outcome: _no(api.OutcomeCode.forbidden, 'Looking For posts are for students. Sign in with a student '
                'account.'),
          );
      final Outcome staff = await c.read(lookingForWritesProvider).post(_fridge.copyWith(title: 'Staff'));
      expect((staff as NotAllowed).reason, startsWith('Looking For posts are for students.'));
    });

    test('an edit sends the form\'s entries and keeps the post as the server answered it', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onUpdate = (int id, api.RequestDraft d) => api.RequestResult(
            outcome: _ok(),
            request: _detail(_card(id, d.title, requester: 12, budgetCents: d.budgetCents!, categoryId: d.categoryId!)),
          );
      final ProviderContainer c = _container(lf);
      final Outcome saved =
          await c.read(lookingForWritesProvider).saveEdit('8', _fridge.copyWith(budget: '70', categoryId: '2'));
      expect((saved as Succeeded).id, '8');
      expect(lf.drafts.single.budgetCents, 7000);
      expect(c.read(serverBountiesByIdProvider)['8']!.budgetWords, r'Up to $70');
      expect(c.read(serverBountiesByIdProvider)['8']!.categoryId, '2');
      lf.onUpdate = (int id, api.RequestDraft d) =>
          api.RequestResult(outcome: _no(api.OutcomeCode.forbidden, 'This request is closed, so it cannot be '
              'changed.'));
      final Outcome closed = await c.read(lookingForWritesProvider).saveEdit('8', _fridge);
      expect((closed as NotAllowed).reason, 'This request is closed, so it cannot be changed.');
    });
  });

  group('claiming', () {
    test('the claim is the first message: it answers with the conversation to open, and is counted once', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onGet = (int id) => api.RequestResult(outcome: _ok(), request: _detail(_card(id, 'Mini fridge', claims: 1)));
      final ProviderContainer c = _container(lf);
      final ProviderSubscription<Bounty?> page = await _watch(c, bountyByIdProvider('7'));
      final Outcome claimed = await c.read(lookingForWritesProvider).claim('7', text: '  I have one.  ');
      expect((claimed as Succeeded).id, '501', reason: 'the conversation the message sheet\'s Open chat opens');
      expect(RoutePaths.chat(claimed.id!), '/chats/501');
      expect(lf.asked.last, 'claim 7 I have one.');
      expect(page.read()!.claimedBy(_me.id), isTrue);
      expect(page.read()!.claimWords, '2 claims');
      // Claiming again adds nothing to the count (the server records nothing more either).
      await c.read(lookingForWritesProvider).claim('7', text: 'Still have it.');
      expect(page.read()!.claimWords, '2 claims');
    });

    test('an empty claim is refused at once; a lost answer is sent again with the same request id', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onClaim = (int id, String text) =>
          api.ClaimRequestResult(outcome: _no(api.OutcomeCode.temporary_failure, 'x'));
      final ProviderContainer c = _container(lf);
      final LookingForWrites writes = c.read(lookingForWritesProvider);
      expect(await writes.claim('7', text: '   '), isA<Invalid>());
      expect(lf.asked, isEmpty);
      expect(await writes.claim('7', text: 'I have one.'), isA<Failed>());
      lf.onClaim = (int id, String text) => api.ClaimRequestResult(outcome: _ok(), postId: id, conversationId: 502);
      expect(await writes.claim('7', text: 'I have one.'), isA<Succeeded>());
      expect(lf.requestIds[0], lf.requestIds[1]);
    });

    test('a refused claim keeps the server\'s sentence', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onClaim = (int id, String text) => api.ClaimRequestResult(
            outcome: _no(api.OutcomeCode.forbidden, 'student_31 already settled this request, so it takes no more '
                'claims.'),
          );
      final ProviderContainer c = _container(lf);
      final Outcome o = await c.read(lookingForWritesProvider).claim('7', text: 'Hi');
      expect((o as NotAllowed).reason, startsWith('student_31 already settled this request'));
    });
  });

  group('settling', () {
    api.RequestDetail settledDetail(int id) => _detail(
          _card(id, 'Mini fridge', requester: 12, status: api.LookingForStatus.settled, claims: 1),
          claims: <api.RequestClaimView>[_claimView(31, 501)],
          settledWithId: 31,
          settledWithUsername: 'student_31',
          settledAt: _utc,
        );

    test('with stars: a rating is written, and the page keeps the stars given', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onSettle = (int id, int claimant, int? stars) =>
          api.SettleRequestResult(outcome: _ok(), request: settledDetail(id), ratingWritten: true);
      final ProviderContainer c = _container(lf);
      final SettleAnswer answer =
          await c.read(lookingForWritesProvider).settle('8', claimantId: '31', stars: 4, body: '  Quick and kind.  ');
      expect(answer.outcome, isA<Succeeded>());
      expect(answer.ratingWritten, isTrue);
      expect(answer.ratingNote, isNull);
      expect(lf.asked.single, 'settle 8 31 4 Quick and kind.');
      final Bounty b = c.read(serverBountiesByIdProvider)['8']!;
      expect(b.status, BountyStatus.settled);
      expect(b.settledWithName, 'student_31');
      expect(b.stars, 4);
    });

    test('without stars, when staff removed the earlier rating: settled, no rating, and the server\'s sentence',
        () async {
      const String note = 'Staff removed your earlier rating of student_31, so settling adds no rating.';
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onSettle = (int id, int claimant, int? stars) =>
          api.SettleRequestResult(outcome: _ok(), request: settledDetail(id), ratingWritten: false, ratingNote: note);
      final ProviderContainer c = _container(lf);
      final SettleAnswer answer = await c.read(lookingForWritesProvider).settle('8', claimantId: '31', stars: null);
      expect(answer.outcome, isA<Succeeded>());
      expect(answer.ratingWritten, isFalse);
      expect(answer.ratingNote, note);
      expect(lf.asked.single, 'settle 8 31 - -');
      expect(c.read(serverBountiesByIdProvider)['8']!.stars, isNull);
    });

    test('the page\'s own rules first; the server says when stars are needed', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onSettle = (int id, int claimant, int? stars) => api.SettleRequestResult(
            outcome: _no(api.OutcomeCode.invalid_input, 'Choose how many stars to give, from 1 to 5.', field: 'stars'),
          );
      final ProviderContainer c = _container(lf);
      final LookingForWrites writes = c.read(lookingForWritesProvider);
      final SettleAnswer none = await writes.settle('8', claimantId: null, stars: 9, body: 'x' * 301);
      expect((none.outcome as Invalid).problems.keys, <String>[settleClaimantField, settleStarsField, settleTextField]);
      expect(lf.asked, isEmpty);
      final SettleAnswer noStars = await writes.settle('8', claimantId: '31', stars: null);
      expect((noStars.outcome as Invalid).problems, <String, String>{
        settleStarsField: 'Choose how many stars to give, from 1 to 5.',
      });
      lf.onSettle = (int id, int claimant, int? stars) =>
          api.SettleRequestResult(outcome: _no(api.OutcomeCode.forbidden, 'This request was already settled.'));
      final SettleAnswer twice = await writes.settle('8', claimantId: '31', stars: 5);
      expect((twice.outcome as NotAllowed).reason, 'This request was already settled.');
    });
  });

  group('taking down and renewing', () {
    test('take-down closes it (the server\'s expired, now); renew puts it back for 30 days', () async {
      final DateTime later = _utc.add(const Duration(days: 30));
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onClose = (int id) => api.RequestResult(
            outcome: _ok(),
            request: _detail(_card(id, 'Mini fridge', requester: 12, status: api.LookingForStatus.expired,
                expiresAt: _utc)),
          );
      lf.onRenew = (int id) => api.RequestResult(
            outcome: _ok(),
            request: _detail(_card(id, 'Mini fridge', requester: 12, expiresAt: later)),
          );
      final ProviderContainer c = _container(lf);
      final LookingForWrites writes = c.read(lookingForWritesProvider);
      expect(await writes.takeDown('8'), isA<Succeeded>());
      Bounty b = c.read(serverBountiesByIdProvider)['8']!;
      expect(b.status, BountyStatus.takenDown);
      expect(b.closedAt, _utc.toLocal());
      expect(b.canRenew, isTrue);
      expect(await writes.renew('8'), isA<Succeeded>());
      b = c.read(serverBountiesByIdProvider)['8']!;
      expect(b.status, BountyStatus.open);
      expect(b.expiresAt, later.toLocal());
      expect(lf.asked, <String>['close 8', 'renew 8']);
    });

    test('a settled post is not renewed: the server\'s sentence', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onRenew = (int id) =>
          api.RequestResult(outcome: _no(api.OutcomeCode.forbidden, 'This request was settled, so it cannot be '
              'renewed.'));
      final ProviderContainer c = _container(lf);
      final Outcome o = await c.read(lookingForWritesProvider).renew('8');
      expect((o as NotAllowed).reason, 'This request was settled, so it cannot be renewed.');
    });
  });

  group('"Already on LCM?"', () {
    api.AnswerEntry listingAnswer(int id, String title, api.SaleFormat format, {int? price, int? bid}) =>
        api.AnswerEntry(
          kind: api.AnswerTargetKind.listing,
          listing: api.ListingCard(
            id: id,
            title: title,
            categorySlug: 'phones',
            condition: api.ListingCondition.good,
            saleFormat: format,
            status: api.ListingStatus.available,
            priceCents: price,
            currentBidCents: bid,
            sellerId: 31,
            createdAt: _utc,
          ),
          score: 216,
        );

    api.AnswerEntry serviceAnswer(int id, String name, {String? priceNote}) => api.AnswerEntry(
          kind: api.AnswerTargetKind.service,
          service: api.ServiceCard(
            id: id,
            name: name,
            categoryId: 21,
            description: 'What $name does.',
            priceNote: priceNote,
            ownerId: 32,
            ownerUsername: 'student_32',
            ratingCount: 0,
            status: api.ServiceStatus.available,
            createdAt: _utc,
          ),
          score: 208,
        );

    test('one call per check; rows in the sheet\'s shape with the pages to open; the check\'s id', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      lf.onFind = (String title, String details, api.CategoryKind? wants) => api.FindAnswersResult(
            outcome: _ok(),
            answers: <api.AnswerEntry>[
              listingAnswer(40, 'Old iPhone', api.SaleFormat.fixed, price: 4000),
              serviceAnswer(5, 'Phone Fix', priceNote: r'$20'),
              listingAnswer(41, 'Spare phone', api.SaleFormat.auction, bid: 1250),
              listingAnswer(42, 'Phone case', api.SaleFormat.free),
              serviceAnswer(6, 'Screen Help'),
            ],
            checkId: 55,
          );
      final _FakeCategories categories = _FakeCategories();
      final ProviderContainer c = _container(lf, categories);
      final ServerBountyAnswers answers = c.read(bountyAnswersProvider);
      final BountyDraft phone = _fridge.copyWith(title: 'A phone', categoryId: '3');
      // Two presses at once make one call.
      final List<AnswersCheck> both =
          await Future.wait(<Future<AnswersCheck>>[answers.check(phone), answers.check(phone)]);
      expect(lf.asked.where((String a) => a.startsWith('find')), <String>['find item']);
      final AnswersCheck check = both.first;
      expect(check.checkId, '55');
      expect(<String>[for (final KindedSuggestion s in check.rows) s.match.detail], <String>[
        r'Electronics · $40',
        r'Tutoring & lessons · $20',
        r'Electronics · Auction · current bid $12.50',
        'Electronics · Free',
        'Tutoring & lessons',
      ]);
      expect(check.rows.first.kind, BountyKind.item);
      expect(check.rows.first.match.route, RoutePaths.listing('40'));
      expect(check.rows[1].kind, BountyKind.service);
      expect(check.rows[1].match.route, RoutePaths.service('5'));
      expect(check.rows[1].match.title, 'Phone Fix');

      // Pressing again later is a new showing, so a new call.
      await answers.check(phone);
      expect(lf.asked.where((String a) => a.startsWith('find')), hasLength(2));
    });

    test('the board asked for comes from the category (request-only asks services first) or the kind', () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      final ProviderContainer c = _container(lf);
      final ServerBountyAnswers answers = c.read(bountyAnswersProvider);
      await answers.check(_fridge.copyWith(categoryId: '40'));
      await answers.check(_fridge.copyWith(categoryId: '21'));
      await answers.check(const BountyDraft(title: 'x', details: 'y', kind: BountyKind.service));
      await answers.check(const BountyDraft(title: 'x', details: 'y'));
      expect(lf.asked.where((String a) => a.startsWith('find')),
          <String>['find request', 'find service', 'find service', 'find -']);
    });

    test('what the student did is recorded, naming the answer opened; a check that fails posts without rows',
        () async {
      final _FakeLookingFor lf = _FakeLookingFor();
      final ProviderContainer c = _container(lf);
      final ServerBountyAnswers answers = c.read(bountyAnswersProvider);
      const KindedSuggestion row = (
        kind: BountyKind.item,
        match: (
          id: '40',
          title: 'Old iPhone',
          detail: '',
          route: '/listing/40',
          score: 216,
          ownerId: '31',
          ownerName: '',
        ),
      );
      expect(await answers.record('55', SuggestionAction.opened, row: row), isA<Succeeded>());
      expect(await answers.record('55', SuggestionAction.postedAnyway, row: row), isA<Succeeded>());
      await answers.record('55', SuggestionAction.keptEditing);
      expect(lf.asked, <String>[
        'record 55 opened listing 40',
        'record 55 posted_anyway - -',
        'record 55 kept_editing - -',
      ]);
      lf.onFind = (String title, String details, api.CategoryKind? wants) =>
          api.FindAnswersResult(outcome: _no(api.OutcomeCode.temporary_failure, 'Down'), answers: []);
      final AnswersCheck failed = await answers.check(_fridge);
      expect(failed.failure, isA<Failed>());
      expect(failed.rows, isEmpty);
      expect(failed.checkId, isNull);
    });
  });

  test('the practice copy\'s pretend claims and store are never built by the server build\'s writes', () async {
    final _FakeLookingFor lf = _FakeLookingFor();
    lf.onGet = (int id) => api.RequestResult(outcome: _ok(), request: _detail(_card(id, 'Mini fridge', requester: 12)));
    final ProviderContainer c = _container(lf);
    await _watch(c, boardBountiesProvider);
    await _watch(c, myBountiesProvider);
    await c.read(lookingForWritesProvider).post(_fridge);
    await c.read(lookingForWritesProvider).claim('7', text: 'Hi');
    await _settle();
    expect(c.exists(simulatedClaimsProvider), isFalse);
    expect(c.exists(bountyWritesProvider), isFalse);
    expect(c.exists(bountyStoreProvider), isFalse);
    expect(c.read(lookingForWritesProvider), isA<ServerLookingForWrites>());
  });
}
