// The SERVER build's services (features/businesses/data/server_services.dart and serverpod_services.dart), against
// stand-ins for the generated client's Business and Listings endpoints: the Service Hub paged to the end with the
// server's spotlight, search, one service's page asked for once per opening, the student's own services and "am I an
// owner", the server's service categories in place of the practice copy's seven, the writes with their request id and
// the server's field names, each shape's translation, and the ratings section's refresh when a chat is answered.
// Run with the command in README.md.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override, ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/business_chat.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/businesses/data/serverpod_my_business.dart';
import 'package:lcm/features/businesses/data/serverpod_services.dart';
import 'package:lcm/features/businesses/data/service_draft.dart';
import 'package:lcm/features/businesses/data/service_ratings.dart';
import 'package:lcm/features/businesses/data/service_ratings_providers.dart';
import 'package:lcm/features/businesses/data/service_search.dart';
import 'package:lcm/features/businesses/data/service_writes.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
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

/// Serverpod's Business endpoint, answering what a test tells it to and noting what it was asked.
class _FakeBusiness extends api.EndpointBusiness {
  _FakeBusiness() : super(_NoNetwork());

  final List<String> asked = <String>[];
  FutureOr<api.ServiceSearchResult> Function(String? query, String? cursor) onSearch =
      (String? _, String? _) => api.ServiceSearchResult(outcome: _ok(), items: <api.ServiceCard>[]);
  FutureOr<api.ServiceResult> Function(int id) onGet =
      (int _) => api.ServiceResult(outcome: _no(api.OutcomeCode.forbidden, 'No such service.'));
  FutureOr<api.SubmitServiceResult> Function(api.ServiceDraft draft, String requestId) onSubmit =
      (api.ServiceDraft _, String _) => api.SubmitServiceResult(outcome: _ok(), serviceId: 77);
  FutureOr<api.ServiceResult> Function(int id, api.ServiceDraft draft) onUpdate =
      (int _, api.ServiceDraft _) => api.ServiceResult(outcome: _ok());
  FutureOr<api.ActionResult> Function(int id) onDelist = (int _) => api.ActionResult(outcome: _ok());
  FutureOr<api.MyBusinessResult> Function() onMine = () => api.MyBusinessResult(outcome: _ok(), business: _mine());
  final List<api.ServiceDraft> drafts = <api.ServiceDraft>[];
  final List<String> requestIds = <String>[];

  @override
  Future<api.ServiceSearchResult> searchServices({
    String? query,
    int? categoryId,
    String? cursor,
    required int pageSize,
  }) async {
    asked.add('search ${query ?? '-'} ${cursor ?? '-'} $pageSize');
    return onSearch(query, cursor);
  }

  @override
  Future<api.ServiceResult> getService(int serviceId) async {
    asked.add('get $serviceId');
    return onGet(serviceId);
  }

  @override
  Future<api.SubmitServiceResult> submitService(api.ServiceDraft draft, String requestId) async {
    asked.add('submit');
    drafts.add(draft);
    requestIds.add(requestId);
    return onSubmit(draft, requestId);
  }

  @override
  Future<api.ServiceResult> updateMyService(int serviceId, api.ServiceDraft draft) async {
    asked.add('update $serviceId');
    drafts.add(draft);
    return onUpdate(serviceId, draft);
  }

  @override
  Future<api.ActionResult> delistMyService(int serviceId) async {
    asked.add('delist $serviceId');
    return onDelist(serviceId);
  }

  @override
  Future<api.MyBusinessResult> getMyBusiness() async {
    asked.add('mine');
    return onMine();
  }
}

/// Serverpod's Listings endpoint, for its one shared call: the category list.
class _FakeCategories extends api.EndpointListings {
  _FakeCategories() : super(_NoNetwork());

  List<api.CategoryView> rows = _categories();
  int asked = 0;

  @override
  Future<api.CategoriesResult> listCategories() async {
    asked += 1;
    return api.CategoriesResult(outcome: _ok(), categories: rows);
  }
}

/// The server's service categories (two of the item board's too, which the businesses world must leave out).
List<api.CategoryView> _categories() => <api.CategoryView>[
      api.CategoryView(id: 1, kind: api.CategoryKind.item, slug: 'electronics', name: 'Electronics', sortOrder: 1,
          freeOnly: false),
      api.CategoryView(id: 21, kind: api.CategoryKind.service, slug: 'tutoring-lessons', name: 'Tutoring & lessons',
          sortOrder: 1205, freeOnly: false),
      api.CategoryView(id: 20, kind: api.CategoryKind.service, slug: 'barber-grooming', name: 'Barber & grooming',
          sortOrder: 1208, freeOnly: false),
      api.CategoryView(id: 22, kind: api.CategoryKind.service, slug: 'moving-hauling', name: 'Moving & hauling',
          sortOrder: 1207, freeOnly: false, retired: true),
      api.CategoryView(id: 29, kind: api.CategoryKind.service, slug: 'other-service', name: 'Other service',
          sortOrder: 1210, freeOnly: false),
    ];

final DateTime _utc = DateTime.utc(2026, 12, 15, 12);

api.ServiceCard _card(
  int id,
  String name, {
  int categoryId = 20,
  int ownerId = 31,
  double? average,
  int count = 0,
  api.ServiceStatus status = api.ServiceStatus.available,
}) =>
    api.ServiceCard(
      id: id,
      name: name,
      categoryId: categoryId,
      description: 'What $name does.',
      priceNote: r'$10',
      hours: 'Evenings',
      area: 'Dorm lobby',
      ownerId: ownerId,
      ownerUsername: 'owner_$ownerId',
      ratingAverage: average,
      ratingCount: count,
      status: status,
      createdAt: _utc,
    );

api.ServiceDetail _detail(
  int id,
  String name, {
  int ownerId = 31,
  api.ServiceStatus status = api.ServiceStatus.available,
  String? reviewNote,
  DateTime? unlistedAt,
  DateTime? deleteAfter,
  String description = 'The whole description.',
}) =>
    api.ServiceDetail(
      id: id,
      name: name,
      categoryId: 20,
      description: description,
      priceNote: null,
      hours: 'Sun 2-6 pm',
      area: 'Library steps',
      ownerId: ownerId,
      ownerUsername: 'owner_$ownerId',
      ratingAverage: 4.5,
      ratingCount: 4,
      status: status,
      isMine: ownerId == 12,
      bookmarked: false,
      reviewNote: reviewNote,
      unlistedAt: unlistedAt,
      deleteAfter: deleteAfter,
      createdAt: _utc,
    );

api.MyServiceRow _row(int id, String name, api.ServiceStatus status, {String? reviewNote}) => api.MyServiceRow(
      id: id,
      name: name,
      categoryId: 21,
      categoryName: 'Tutoring & lessons',
      status: status,
      reviewNote: reviewNote,
      createdAt: _utc,
      priceNote: r'$20 an hour',
      hours: 'Evenings',
      area: 'Library',
      viewsTotal: 0,
      views14: 0,
      bookmarksTotal: 0,
      bookmarks14: 0,
      chatsTotal: 0,
      chats14: 0,
      awaitingReply: 0,
      days: <api.MyServiceDay>[],
    );

api.MyBusiness _mine([List<api.MyServiceRow> services = const <api.MyServiceRow>[]]) => api.MyBusiness(
      services: services,
      inbox: <api.MyServiceChat>[],
      events: <api.MyServiceEvent>[],
      ratingCount: 0,
      unlistedDays: 30,
    );

/// The student signed in: id 12, of college-1. A made-up name.
const Account _me = Account(
  id: '12',
  username: 'student_a',
  tenantId: 'college-1',
  email: 'student.a@example.test',
  major: '',
);

/// A messages store that starts with [_start] and never asks the server.
class _Held extends MessagesStore {
  _Held(this._start);

  final List<Conversation> _start;

  @override
  List<Conversation> build() => _start;
}

/// A container of the server build with the fakes plugged in and the student signed in. Disposed when the test ends.
Future<ProviderContainer> _container(_FakeBusiness business, _FakeCategories categories) async {
  final ProviderContainer c = ProviderContainer(
    overrides: <Override>[
      wallClockProvider.overrideWithValue(() => _utc.toLocal()),
      demoClockProvider.overrideWithValue(() => _utc.toLocal()),
      currentAccountProvider.overrideWithValue(_me),
      browsingCollegeNameProvider.overrideWithValue(null),
      servicesApiProvider.overrideWithValue(ServerpodServicesApi(business, categories)),
      myBusinessApiProvider.overrideWithValue(ServerpodMyBusinessApi(business)),
      messagesStoreProvider.overrideWith(() => _Held(const <Conversation>[])),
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

List<String> _ids(List<Business> list) => <String>[for (final Business b in list) b.id];

const ServiceDraft _draft = ServiceDraft(
  name: 'Essay Help',
  category: BusinessCategory.fromServer(id: 21, name: 'tutoring-lessons', label: 'Tutoring & lessons', order: 1205),
  description: 'I read your essay and mark it up.',
  priceNote: r'$15 an essay',
  hours: 'Sun-Thu evenings',
  area: 'Library',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue);
  });

  group('the Service Hub', () {
    test('pages through to the end, keeps the server\'s order, and shows the spotlight the first page carries',
        () async {
      final _FakeBusiness business = _FakeBusiness();
      business.onSearch = (String? query, String? cursor) => switch (cursor) {
            null => api.ServiceSearchResult(
                outcome: _ok(),
                items: <api.ServiceCard>[_card(5, 'Fade Street', average: 4.8, count: 9), _card(6, 'Quick Trim')],
                nextCursor: 'p2',
                spotlight: _card(5, 'Fade Street', average: 4.8, count: 9),
              ),
            _ => api.ServiceSearchResult(
                outcome: _ok(),
                items: <api.ServiceCard>[_card(7, 'Calc Help', categoryId: 21)],
              ),
          };
      final ProviderContainer c = await _container(business, _FakeCategories());
      await _watch(c, visibleBusinessesProvider);
      expect(
        business.asked.where((String a) => a.startsWith('search')),
        <String>['search - - $servicesPageSize', 'search - p2 $servicesPageSize'],
      );
      expect(_ids(c.read(visibleBusinessesProvider)), <String>['5', '6', '7'], reason: 'the server\'s order, kept');
      expect(c.read(featuredBusinessProvider)!.id, '5');
      expect(c.read(serviceRatingSummaryProvider('5'))!.words, '4.8 from 9 students');
      expect(c.read(serviceRatingSummaryProvider('6')), isNull);
      // The shapes: text ids, the owner's username, and a vouch count that is the rating count (no screen shows it).
      final Business fade = c.read(visibleBusinessesProvider).first;
      expect(fade.ownerId, '31');
      expect(fade.ownerName, 'owner_31');
      expect(fade.tenantId, _me.tenantId);
      expect(fade.vouchCount, 9);
      expect(fade.category.label, 'Barber & grooming');
      // A filter applies to the spotlight, as on the practice board.
      c.read(businessCategoryFilterProvider.notifier).select(c.read(visibleBusinessesProvider).last.category);
      expect(c.read(featuredBusinessProvider), isNull);
      expect(_ids(c.read(boardBusinessesProvider)), <String>['7']);
    });

    // Found in the browser runs of 2026-12-17: after a student saved a rating, the hub's card still said "1 rating"
    // (the database had 2) until a reload. The page of ratings read after the Save carries the new count and average,
    // and the card takes them.
    test('a rating saved: the hub\'s card shows the new count and average without fetching the hub again', () async {
      final _FakeBusiness business = _FakeBusiness();
      business.onSearch = (String? query, String? cursor) => api.ServiceSearchResult(
            outcome: _ok(),
            items: <api.ServiceCard>[_card(5, 'Fade Street', average: 4, count: 1)],
          );
      final ProviderContainer c = await _container(business, _FakeCategories());
      await _watch(c, visibleBusinessesProvider);
      expect(c.read(serviceRatingSummaryProvider('5'))!.count, 1);
      final int searches = business.asked.where((String a) => a.startsWith('search')).length;

      final _SavedRatings ratings = _SavedRatings();
      final Provider<ServiceRatingsApi> wrapped =
          Provider<ServiceRatingsApi>((Ref ref) => HubFollowsRatings(ratings, ref));
      expect(await c.read(wrapped).rate('5', stars: 5), isA<Succeeded>());
      await _settle();
      expect(c.read(serviceRatingSummaryProvider('5'))!.count, 2);
      expect(c.read(serviceRatingSummaryProvider('5'))!.average, 4.5);
      expect(business.asked.where((String a) => a.startsWith('search')).length, searches, reason: 'no new fetch');
      // A later page of ratings (Show more) carries no rating for the card to take.
      ratings.summary = const RatingSummary(average: 1, count: 9);
      await c.read(wrapped).load('5', cursor: '10');
      expect(c.read(serviceRatingSummaryProvider('5'))!.count, 2);
    });

    test('stops at the cap, like Home\'s listings, and says the college may have more', () async {
      int page = 0;
      final _FakeBusiness business = _FakeBusiness();
      business.onSearch = (String? query, String? cursor) {
        page += 1;
        return api.ServiceSearchResult(
          outcome: _ok(),
          items: <api.ServiceCard>[_card(page, 'Service $page')],
          nextCursor: 'p${page + 1}',
        );
      };
      final ProviderContainer c = await _container(business, _FakeCategories());
      await _watch(c, visibleBusinessesProvider);
      expect(business.asked.where((String a) => a.startsWith('search')), hasLength(servicesMostPages));
      expect(c.read(serverServicesProvider).reachedLimit, isTrue);
      expect(c.read(visibleBusinessesProvider), hasLength(servicesMostPages));
    });

    test('a hub that does not load says so; no spotlight comes without one from the server', () async {
      final _FakeBusiness business = _FakeBusiness();
      business.onSearch = (String? query, String? cursor) =>
          api.ServiceSearchResult(outcome: _no(api.OutcomeCode.temporary_failure, 'Down'), items: <api.ServiceCard>[]);
      final ProviderContainer c = await _container(business, _FakeCategories());
      await _watch(c, visibleBusinessesProvider);
      expect(c.read(serverServicesProvider).failure, isA<Failed>());
      expect(c.read(visibleBusinessesProvider), isEmpty);
      expect(c.read(featuredBusinessProvider), isNull);
    });
  });

  group('categories', () {
    test('the server\'s service categories in its order, not retired; the practice seven never show', () async {
      final ProviderContainer c = await _container(_FakeBusiness(), _FakeCategories());
      await _watch(c, serviceCategoriesProvider);
      expect(<String>[for (final BusinessCategory b in c.read(serviceCategoriesProvider)) b.label], <String>[
        'Tutoring & lessons',
        'Barber & grooming',
        'Other service',
      ]);
      expect(c.read(serviceCategoriesProvider).first.serverId, 21);
      expect(c.read(serviceCategoriesProvider), isNot(contains(BusinessCategory.barbers)));
    });

    test('a service filed under a retired category shows under the catch-all; an unknown one is named like it',
        () async {
      final _FakeBusiness business = _FakeBusiness();
      business.onSearch = (String? query, String? cursor) => api.ServiceSearchResult(
            outcome: _ok(),
            items: <api.ServiceCard>[_card(8, 'Van Help', categoryId: 22), _card(9, 'Mystery', categoryId: 99)],
          );
      final ProviderContainer c = await _container(business, _FakeCategories());
      await _watch(c, visibleBusinessesProvider);
      await _watch(c, serviceCategoriesProvider);
      final List<Business> shown = c.read(visibleBusinessesProvider);
      expect(shown.first.category.name, otherServiceSlug);
      expect(shown.last.category.label, 'Other service');
      // The board groups by the categories present, in their order.
      expect(<String>[for (final BusinessCategory b in categoriesOf(shown)) b.name], contains(otherServiceSlug));
    });

    test('categoriesOf keeps each category once, by its place (the practice board\'s order is unchanged)', () {
      Business at(String id, BusinessCategory category) => Business(
            id: id,
            name: id,
            category: category,
            ownerId: 'o',
            ownerName: 'o',
            tenantId: 't',
            description: '',
            priceNote: '',
            hours: '',
            area: '',
            vouchCount: 0,
          );
      expect(
        categoriesOf(<Business>[
          at('a', BusinessCategory.tutoring),
          at('b', BusinessCategory.barbers),
          at('c', BusinessCategory.tutoring),
        ]),
        <BusinessCategory>[BusinessCategory.barbers, BusinessCategory.tutoring],
      );
    });
  });

  group('one service\'s page', () {
    test('getService once per opening: a redraw asks nothing, closing and opening again asks again', () async {
      final _FakeBusiness business = _FakeBusiness();
      business.onGet = (int id) => api.ServiceResult(outcome: _ok(), service: _detail(id, 'Calc Help'));
      final ProviderContainer c = await _container(business, _FakeCategories());
      final ProviderSubscription<Business?> page = await _watch(c, businessByIdProvider('7'));
      expect(business.asked.where((String a) => a.startsWith('get')), <String>['get 7']);
      final Business calc = page.read()!;
      expect(calc.description, 'The whole description.');
      expect(calc.priceNote, '', reason: 'a price left out is empty text');
      // Something else changes and the page redraws: nothing is asked again.
      c.read(serverServicesProvider.notifier).hold(<ServiceRecord>[serviceFromCard(_card(5, 'Fade Street'))]);
      await _settle();
      expect(business.asked.where((String a) => a.startsWith('get')), hasLength(1));
      // Closed, then opened again: a second opening, a second view.
      page.close();
      await _settle();
      await _watch(c, businessByIdProvider('7'));
      expect(business.asked.where((String a) => a.startsWith('get')), <String>['get 7', 'get 7']);
    });

    test('what the hub cannot show: the owner\'s own waiting or turned-down service, and an unlisted bookmark',
        () async {
      final DateTime deleteAfter = _utc.add(const Duration(days: 12));
      final _FakeBusiness business = _FakeBusiness();
      business.onGet = (int id) => api.ServiceResult(
            outcome: _ok(),
            service: switch (id) {
              1 => _detail(1, 'Mine, waiting', ownerId: 12, status: api.ServiceStatus.pending_review),
              2 => _detail(2, 'Mine, turned down', ownerId: 12, status: api.ServiceStatus.rejected,
                  reviewNote: 'Add your hours.'),
              _ => _detail(id, 'Gone soon', status: api.ServiceStatus.unlisted, unlistedAt: _utc,
                  deleteAfter: deleteAfter),
            },
          );
      final ProviderContainer c = await _container(business, _FakeCategories());
      expect((await _watch(c, businessByIdProvider('1'))).read()!.status, BusinessStatus.waiting);
      final Business turnedDown = (await _watch(c, businessByIdProvider('2'))).read()!;
      expect(turnedDown.status, BusinessStatus.notApproved);
      expect(turnedDown.reviewNote, 'Add your hours.');
      final Business unlisted = (await _watch(c, businessByIdProvider('3'))).read()!;
      expect(unlisted.status, BusinessStatus.unlisted);
      // Its days in bookmarks are the server's: it is deleted 12 days from now.
      expect(unlisted.daysLeftInBookmarks(_utc.toLocal()), 12);
      // None of them is on the hub.
      expect(c.read(browsableBusinessesProvider), isEmpty);
    });

    test('a service this student may not open is not there, and leaves the app\'s copy', () async {
      final _FakeBusiness business = _FakeBusiness();
      business.onSearch = (String? query, String? cursor) =>
          api.ServiceSearchResult(outcome: _ok(), items: <api.ServiceCard>[_card(5, 'Fade Street')]);
      final ProviderContainer c = await _container(business, _FakeCategories());
      await _watch(c, visibleBusinessesProvider);
      expect(_ids(c.read(visibleBusinessesProvider)), <String>['5']);
      final ProviderSubscription<Business?> page = await _watch(c, businessByIdProvider('5'));
      expect(page.read(), isNull);
      expect(c.read(visibleBusinessesProvider), isEmpty);
    });

    test('a page that did not load keeps the card the app holds', () async {
      final _FakeBusiness business = _FakeBusiness();
      business.onSearch = (String? query, String? cursor) =>
          api.ServiceSearchResult(outcome: _ok(), items: <api.ServiceCard>[_card(5, 'Fade Street')]);
      business.onGet = (int _) => throw const api.ServerpodClientNetworkException('down');
      final ProviderContainer c = await _container(business, _FakeCategories());
      await _watch(c, visibleBusinessesProvider);
      expect((await _watch(c, businessByIdProvider('5'))).read()!.name, 'Fade Street');
    });
  });

  group('search', () {
    test('the words go to searchServices once, after the typing stops; the matches open at once', () async {
      final _FakeBusiness business = _FakeBusiness();
      business.onSearch = (String? query, String? cursor) => api.ServiceSearchResult(
            outcome: _ok(),
            items: query == null ? <api.ServiceCard>[] : <api.ServiceCard>[_card(40, 'Essay Doctor', categoryId: 21)],
          );
      final ProviderContainer c = await _container(business, _FakeCategories());
      // Typed letter by letter: each question is let go before its wait is over, as Home lets go of the last.
      for (final String typed in <String>['e', 'es', 'ess']) {
        c.listen<List<Business>>(serviceSearchProvider(typed), (_, _) {}).close();
        await _settle();
      }
      final ProviderSubscription<List<Business>> found =
          c.listen<List<Business>>(serviceSearchProvider('  Essay  Doctor '), (_, _) {});
      await Future<void>.delayed(serviceSearchWait + const Duration(milliseconds: 50));
      await _settle();
      expect(
        business.asked.where((String a) => a.startsWith('search essay')),
        <String>['search essay doctor - $servicesPageSize'],
      );
      expect(business.asked.where((String a) => a.startsWith('search e ')), isEmpty);
      expect(_ids(found.read()), <String>['40']);
      expect(c.read(businessByIdProvider('40'))?.name, 'Essay Doctor', reason: 'held, so its page opens at once');
    });

    test('a blank box asks nothing', () async {
      final _FakeBusiness business = _FakeBusiness();
      final ProviderContainer c = await _container(business, _FakeCategories());
      c.listen<List<Business>>(serviceSearchProvider('   '), (_, _) {});
      await Future<void>.delayed(serviceSearchWait + const Duration(milliseconds: 50));
      // (The hub's own browse, which has no words, may run; no search with words does.)
      expect(business.asked.where((String a) => a.startsWith('search') && !a.startsWith('search - ')), isEmpty);
    });
  });

  group('my services', () {
    test('from getMyBusiness, newest first, without the delisted; each page fetched once; owner once one is up',
        () async {
      final _FakeBusiness business = _FakeBusiness();
      business.onMine = () => api.MyBusinessResult(
            outcome: _ok(),
            business: _mine(<api.MyServiceRow>[
              _row(3, 'Essay Help', api.ServiceStatus.pending_review),
              _row(2, 'Calc Help', api.ServiceStatus.available),
              _row(1, 'Old Thing', api.ServiceStatus.unlisted),
            ]),
          );
      business.onGet = (int id) => api.ServiceResult(
            outcome: _ok(),
            service: _detail(id, id == 3 ? 'Essay Help' : 'Calc Help', ownerId: 12),
          );
      final ProviderContainer c = await _container(business, _FakeCategories());
      await _watch(c, serverServicesProvider);
      await _watch(c, myServicesProvider);
      await _settle();
      final List<Business> mine = c.read(myServicesProvider);
      expect(_ids(mine), <String>['3', '2']);
      expect(mine.first.status, BusinessStatus.waiting, reason: 'the dashboard\'s status wins');
      expect(mine.first.description, 'The whole description.', reason: 'each page fetched, for the edit form');
      expect(mine.first.ownerName, 'owner_12');
      expect(business.asked.where((String a) => a.startsWith('get')).toSet(), <String>{'get 3', 'get 2'});
      expect(business.asked.where((String a) => a.startsWith('get')), hasLength(2), reason: 'once each');
      expect(c.read(isBusinessOwnerProvider), isTrue);
    });

    test('before its page comes, a row of mine is made from the dashboard\'s row', () {
      final List<Business> made = myServerServices(
        mine: businessFromApi(_mine(<api.MyServiceRow>[
          _row(4, 'Essay Help', api.ServiceStatus.rejected, reviewNote: 'Too short.'),
        ])),
        held: const <String, Business>{},
        categories: <ServiceCategoryRow>[
          const ServiceCategoryRow(
            21,
            BusinessCategory.fromServer(id: 21, name: 'tutoring-lessons', label: 'Tutoring & lessons', order: 1205),
          ),
        ],
        me: _me,
      );
      expect(made.single.category.label, 'Tutoring & lessons');
      expect(made.single.status, BusinessStatus.notApproved);
      expect(made.single.reviewNote, 'Too short.');
      expect(made.single.ownerName, 'student_a');
      expect(made.single.description, '');
    });

    test('a student with no service is not an owner', () async {
      final ProviderContainer c = await _container(_FakeBusiness(), _FakeCategories());
      await _watch(c, isBusinessOwnerProvider);
      expect(c.read(myServicesProvider), isEmpty);
      expect(c.read(isBusinessOwnerProvider), isFalse);
    });
  });

  group('my own service, whatever order things are read in', () {
    void mineWithPages(_FakeBusiness business) {
      business.onMine = () => api.MyBusinessResult(
            outcome: _ok(),
            business: _mine(<api.MyServiceRow>[
              _row(3, 'Essay Help', api.ServiceStatus.pending_review),
              _row(4, 'Calc Help', api.ServiceStatus.rejected, reviewNote: 'Add your hours.'),
            ]),
          );
      business.onGet = (int id) => api.ServiceResult(
            outcome: _ok(),
            service: _detail(id, id == 3 ? 'Essay Help' : 'Calc Help', ownerId: 12,
                status: id == 3 ? api.ServiceStatus.pending_review : api.ServiceStatus.rejected),
          );
    }

    test('the dashboard answered first (Account), the services after: each of mine is still fetched in full', () async {
      final _FakeBusiness business = _FakeBusiness();
      mineWithPages(business);
      final ProviderContainer c = await _container(business, _FakeCategories());
      await _watch(c, myBusinessProvider);
      expect(c.read(myBusinessProvider)?.businessOrNull?.services, hasLength(2), reason: 'the answer is already here');
      expect(c.exists(serverServicesProvider), isFalse);
      await _watch(c, serverServicesProvider);
      await _settle();
      expect(business.asked.where((String a) => a.startsWith('get')).toSet(), <String>{'get 3', 'get 4'});
      expect(c.read(serverServicesProvider).records['3']?.full, isTrue);
      expect(c.read(myServicesProvider).first.description, 'The whole description.');
    });

    test('an edit address pasted at app start: the form\'s read waits for the whole page', () async {
      final _FakeBusiness business = _FakeBusiness();
      mineWithPages(business);
      final ProviderContainer c = await _container(business, _FakeCategories());
      // Nothing is held yet, so a plain read has nothing to give.
      expect(c.read(businessByIdProvider('4')), isNull);
      final Business? editing = await c.read(serviceToEditProvider('4').future);
      expect(editing?.name, 'Calc Help');
      expect(editing?.status, BusinessStatus.notApproved);
      expect(editing?.description, 'The whole description.');
      expect(editing?.ownerId, _me.id);
      // Held now: a read after it gives the same at once, and asks nothing more.
      await _settle(); // (the plain read above opened it too; that answer lands here)
      final int asked = business.asked.where((String a) => a.startsWith('get')).length;
      expect((await c.read(serviceToEditProvider('4').future))?.name, 'Calc Help');
      expect(business.asked.where((String a) => a.startsWith('get')).length, asked);
      // One the server will not show this student: null, the form's "cannot be changed".
      business.onGet = (int id) => api.ServiceResult(outcome: _no(api.OutcomeCode.forbidden, 'No such service.'));
      expect(await c.read(serviceToEditProvider('99').future), isNull);
    });

    test('the server build never builds the practice copy\'s store', () async {
      final _FakeBusiness business = _FakeBusiness();
      mineWithPages(business);
      final ProviderContainer c = await _container(business, _FakeCategories());
      await _watch(c, visibleBusinessesProvider);
      await _watch(c, servicesNowProvider);
      await _watch(c, myServicesProvider);
      await _watch(c, allBusinessesProvider);
      expect(c.exists(serviceStoreProvider), isFalse);
    });
  });

  group('writes', () {
    test('create: the form\'s rules first, then submitService with a request id kept for a retry', () async {
      final _FakeBusiness business = _FakeBusiness();
      business.onSubmit = (api.ServiceDraft _, String _) => throw const api.ServerpodClientNetworkException('offline');
      business.onGet = (int id) => api.ServiceResult(
            outcome: _ok(),
            service: _detail(id, 'Essay Help', ownerId: 12, status: api.ServiceStatus.pending_review),
          );
      final ProviderContainer c = await _container(business, _FakeCategories());
      final ServiceWrites writes = c.read(serviceWritesProvider);
      // Nothing is sent while the form has a mistake.
      expect(await writes.create(const ServiceDraft()), isA<Invalid>());
      expect(business.drafts, isEmpty);
      expect(await writes.create(_draft), isA<Failed>());
      expect(await writes.create(_draft), isA<Failed>());
      expect(business.requestIds, hasLength(2));
      expect(business.requestIds.toSet(), hasLength(1), reason: 'the same entries again: the same request id');
      final api.ServiceDraft sent = business.drafts.last;
      expect(sent.categoryId, 21);
      expect(sent.priceNote, r'$15 an essay');
      business.onSubmit = (api.ServiceDraft _, String _) => api.SubmitServiceResult(outcome: _ok(), serviceId: 77);
      final Outcome made = await writes.create(_draft);
      expect((made as Succeeded).id, '77');
      expect(business.requestIds.toSet(), hasLength(1), reason: 'the retry that got through used it too');
      expect(c.read(serverServicesProvider).records['77']?.status, BusinessStatus.waiting, reason: 'fetched in full');
      // A new draft after a success gets a new id.
      await writes.create(_draft.copyWith(name: 'Essay Help 2'));
      expect(business.requestIds.toSet(), hasLength(2));
    });

    test('the server names the first wrong box by its field name; each lands under the form\'s own field', () async {
      final _FakeBusiness business = _FakeBusiness();
      final ProviderContainer c = await _container(business, _FakeCategories());
      final ServiceWrites writes = c.read(serviceWritesProvider);
      const Map<String, ServiceField> expected = <String, ServiceField>{
        'name': ServiceField.name,
        'categoryId': ServiceField.category,
        'description': ServiceField.description,
        'priceNote': ServiceField.price,
        'hours': ServiceField.hours,
        'area': ServiceField.area,
      };
      for (final MapEntry<String, ServiceField> field in expected.entries) {
        business.onSubmit = (api.ServiceDraft _, String _) => api.SubmitServiceResult(
              outcome: _no(api.OutcomeCode.invalid_input, 'Fix ${field.key}.', field: field.key),
            );
        final Outcome outcome = await writes.create(_draft.copyWith(name: 'Try ${field.key}'));
        expect((outcome as Invalid).problems, <String, String>{field.value.name: 'Fix ${field.key}.'});
      }
      business.onSubmit = (api.ServiceDraft _, String _) =>
          api.SubmitServiceResult(outcome: _no(api.OutcomeCode.forbidden, 'Finish signing up first.'));
      final Outcome refused = await writes.create(_draft.copyWith(name: 'Refused'));
      expect((refused as NotAllowed).reason, 'Finish signing up first.');
    });

    test('edit with updateMyService (its answer is kept); take down with delistMyService; review is staff\'s',
        () async {
      final _FakeBusiness business = _FakeBusiness();
      business.onUpdate = (int id, api.ServiceDraft d) =>
          api.ServiceResult(outcome: _ok(), service: _detail(id, d.name, ownerId: 12));
      business.onGet = (int id) => api.ServiceResult(
            outcome: _ok(),
            service: _detail(id, 'Essay Help', ownerId: 12, status: api.ServiceStatus.unlisted,
                deleteAfter: _utc.add(const Duration(days: 30))),
          );
      final ProviderContainer c = await _container(business, _FakeCategories());
      final ServiceWrites writes = c.read(serviceWritesProvider);
      final Outcome saved = await writes.saveEdit('3', _draft.copyWith(name: 'Essay Help Plus'));
      expect((saved as Succeeded).id, '3');
      expect(business.asked, contains('update 3'));
      expect(c.read(serverServicesProvider).records['3']!.name, 'Essay Help Plus');
      business.onUpdate = (int _, api.ServiceDraft _) => api.ServiceResult(
            outcome: _no(api.OutcomeCode.forbidden, 'This service was delisted, so it cannot be changed.'),
          );
      expect(await writes.saveEdit('3', _draft), isA<NotAllowed>());
      expect(await writes.delist('3'), isA<Succeeded>());
      expect(business.asked, contains('delist 3'));
      expect(c.read(serverServicesProvider).records['3']!.status, BusinessStatus.unlisted);
      business.onDelist = (int _) => api.ActionResult(outcome: _no(api.OutcomeCode.forbidden, 'Not yours.'));
      expect(((await writes.delist('9')) as NotAllowed).reason, 'Not yours.');
      expect((writes.approve('3') as NotAllowed).reason, staffReviewOnDashboardWords);
      expect((writes.reject('3', 'why') as NotAllowed).reason, staffReviewOnDashboardWords);
    });
  });

  test('the ratings section reads again when a chat about the service is answered (the stale page, server build)',
      () async {
    final ProviderContainer c = await _container(_FakeBusiness(), _FakeCategories());
    const Business service = Business(
      id: '7',
      name: 'Calc Help',
      category: BusinessCategory.tutoring,
      ownerId: '31',
      ownerName: 'owner_31',
      tenantId: 'college-1',
      description: '',
      priceNote: '',
      hours: '',
      area: '',
      vouchCount: 0,
    );
    final List<Object?> changes = <Object?>[];
    c.listen<Object?>(serviceRatingsChangedProvider, (_, Object? next) => changes.add(next));
    final ChatMessage asked = ChatMessage(id: '1', senderId: '12', text: 'Free Sunday?', at: _utc);
    final ChatMessage answered = ChatMessage(id: '2', senderId: '31', text: 'Yes.', at: _utc);
    Conversation chat(List<ChatMessage> messages) => Conversation(
          id: '90',
          ownerId: '12',
          peerId: '31',
          peerName: 'owner_31',
          subject: serviceChatSubject(service),
          startedAt: _utc,
          messages: messages,
        );
    c.read(messagesStoreProvider.notifier).put(chat(<ChatMessage>[asked]));
    await _settle();
    c.read(messagesStoreProvider.notifier).put(chat(<ChatMessage>[asked, answered]));
    await _settle();
    expect(changes, hasLength(2), reason: 'the chat started, then the owner answered');
  });

  test('a card and a page as the app keeps them: an unlisted one\'s days are worked back from deleteAfter', () {
    final DateTime deleteAfter = DateTime.utc(2026, 12, 30);
    final ServiceRecord card = serviceFromCard(
      _card(4, 'Gone soon', status: api.ServiceStatus.unlisted),
      deleteAfter: deleteAfter,
    );
    expect(card.unlistedAt, deleteAfter.toLocal().subtract(serviceBookmarkWindow));
    expect(card.full, isFalse);
    final ServiceRecord page = serviceFromDetail(_detail(4, 'Gone soon'));
    expect(page.full, isTrue);
    expect(page.unlistedAt, isNull);
    expect(page.rating!.count, 4);
  });
}

/// A ratings service whose Save always works, and whose first page carries [summary] (two ratings after the Save).
class _SavedRatings implements ServiceRatingsApi {
  RatingSummary summary = const RatingSummary(average: 4.5, count: 2);

  @override
  Future<ServiceRatingsAnswer> load(String serviceId, {String? cursor}) async => ServiceRatingsLoaded(
        ServiceRatingsPage(
          serviceId: serviceId,
          summary: summary,
          ratings: const <ServiceRating>[],
          mayRate: true,
          mayReport: false,
        ),
      );

  @override
  Future<Outcome> rate(String serviceId, {required int stars, String? body}) async => const Succeeded();

  @override
  Future<Outcome> report(String ratingId) async => const Succeeded();
}
