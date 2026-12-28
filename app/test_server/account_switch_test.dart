// One student's answer must never land in the next student's state (audit of 2026-12-17). In Riverpod 3 a Notifier
// stays "mounted" when it is built again for another student, so a request started for student A could finish after
// A signed out and B signed in, and be shown as B's; after a plain sign-out it could bring A's back with nobody
// signed in. Each test starts a request as A, switches to B (or to nobody) before it answers, answers it, and shows
// the state holds nothing of A's: "today"'s meals, the business dashboard, the bell, Account's requests, a Looking
// For post's "you claimed this", and the staff dashboard's "what may this person open".
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/features/admin/data/admin_api.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/businesses/data/my_business.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meals_api.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/test_prefs.dart';

/// Who is signed in, as the test sets it: 'A', 'B' or nobody.
class _Who extends Notifier<String?> {
  @override
  String? build() => 'A';

  void set(String? id) => state = id;
}

final NotifierProvider<_Who, String?> _whoProvider = NotifierProvider<_Who, String?>(_Who.new);

/// Answers held until the test lets them go, in the order they were asked.
class _Held<T> {
  final List<Completer<T>> asked = <Completer<T>>[];

  Future<T> ask() {
    final Completer<T> c = Completer<T>();
    asked.add(c);
    return c.future;
  }
}

MealsToday _today(String who) => MealsToday(
      now: DateTime.utc(2026, 12, 15, 17),
      day: const MealDay(2026, 12, 15),
      periods: <MealPeriod>[MealPeriod(type: MealType.lunch, releaseAt: DateTime.utc(2026, 12, 15, 21), open: true)],
      offers: const <MealOffer>[],
      myOffers: <MealOffer>[
        MealOffer(
          id: 'lunch-of-$who',
          type: MealType.lunch,
          day: const MealDay(2026, 12, 15),
          giver: MealPerson(id: who, name: who),
          postedAt: DateTime.utc(2026, 12, 15, 16),
          releaseAt: DateTime.utc(2026, 12, 15, 21),
          state: MealOfferState.open,
        ),
      ],
      myClaims: const <MealOffer>[],
    );

class _Meals implements MealsApi {
  final _Held<MealsAnswer<MealsToday>> today_ = _Held<MealsAnswer<MealsToday>>();

  @override
  Future<MealsAnswer<MealsToday>> today() => today_.ask();

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _Notifications implements NotificationsApi {
  /// When true, first pages wait for the test; otherwise each is answered at once with no rows.
  bool hold = false;
  final _Held<NotificationsPage> pages = _Held<NotificationsPage>();

  @override
  Future<NotificationsPage> page({String? cursor}) =>
      hold ? pages.ask() : Future<NotificationsPage>.value(const NotificationsPage.page(<api.NotificationView>[]));

  @override
  Future<Outcome> markRead(int id) async => const Succeeded();

  @override
  Future<Outcome> markAllRead() async => const Succeeded();

  @override
  Future<List<api.NotificationKind>?> kindsOff() async => const <api.NotificationKind>[];

  @override
  Future<Outcome> setSwitch(api.NotificationKind kind, {required bool on}) async => const Succeeded();
}

MyBusinessAnswer _business(int unlistedDays) => MyBusinessLoaded(
      MyBusiness(
        services: const <MyService>[],
        inbox: const <MyServiceChat>[],
        events: const <MyServiceEvent>[],
        rating: null,
        unlistedDays: unlistedDays,
      ),
    );

class _Business implements MyBusinessApi {
  final _Held<MyBusinessAnswer> loads = _Held<MyBusinessAnswer>();

  @override
  Future<MyBusinessAnswer> load() => loads.ask();

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _LookingFor implements LookingForApi {
  final _Held<BountiesPage> mine_ = _Held<BountiesPage>();
  final _Held<BountyAnswer> details = _Held<BountyAnswer>();

  @override
  Future<BountiesPage> mine() => mine_.ask();

  @override
  Future<BountyAnswer> detail(String id) => details.ask();

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _Admin implements AdminApi {
  final _Held<AdminAnswer<AdminAccess>> access_ = _Held<AdminAnswer<AdminAccess>>();

  @override
  Future<AdminAnswer<AdminAccess>> access() => access_.ask();

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _World {
  _World(this.c, this.meals, this.notifications, this.business, this.lookingFor, this.admin);

  final ProviderContainer c;
  final _Meals meals;
  final _Notifications notifications;
  final _Business business;
  final _LookingFor lookingFor;
  final _Admin admin;

  void signIn(String? who) => c.read(_whoProvider.notifier).set(who);
}

Future<_World> _world() async {
  final _Meals meals = _Meals();
  final _Notifications notifications = _Notifications();
  final _Business business = _Business();
  final _LookingFor lookingFor = _LookingFor();
  final _Admin admin = _Admin();
  final ProviderContainer c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await emptyTestPrefs()),
      signedInStudentIdProvider.overrideWith((Ref ref) => ref.watch(_whoProvider)),
      browsingCollegeNameProvider.overrideWithValue(null),
      // The staff dashboards go by the account signed in.
      currentAccountProvider.overrideWith((Ref ref) {
        final String? who = ref.watch(_whoProvider);
        return who == null
            ? null
            : Account(id: who, username: who, tenantId: 'college-1', email: '$who@example.edu', major: 'Biology');
      }),
      mealsApiProvider.overrideWithValue(meals),
      notificationsApiProvider.overrideWithValue(notifications),
      myBusinessApiProvider.overrideWithValue(business),
      lookingForApiProvider.overrideWithValue(lookingFor),
      adminApiProvider.overrideWithValue(admin),
    ],
  );
  addTearDown(c.dispose);
  return _World(c, meals, notifications, business, lookingFor, admin);
}

/// Lets everything waiting on a microtask or a finished answer run.
Future<void> _settle() async {
  for (int i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// Keeps [provider] alive and up to date, as a screen watching it would.
void _watch<T>(_World w, ProviderListenable<T> provider) => w.c.listen<T>(provider, (_, _) {}, fireImmediately: true);

Bounty _bounty(String id) => Bounty(
      id: id,
      ownerId: '40',
      ownerName: 'dov_b',
      tenantId: 'college-1',
      kind: BountyKind.item,
      title: 'A desk lamp',
      details: '',
      budget: 20,
      postedAt: DateTime.utc(2026, 12, 15, 12),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  group('"today"\'s meals', () {
    test('A\'s answer, arriving after B signed in, is not shown as B\'s, even when it comes last', () async {
      final _World w = await _world();
      _watch(w, mealsTodayProvider);
      await _settle();
      expect(w.meals.today_.asked, hasLength(1), reason: 'asked as A');
      w.signIn('B');
      _watch(w, mealsTodayProvider);
      await _settle();
      expect(w.meals.today_.asked, hasLength(2), reason: 'asked as B, at once: A\'s request does not hold it up');
      w.meals.today_.asked[1].complete(MealsAnswer<MealsToday>.of(_today('B')));
      await _settle();
      expect(w.c.read(mealsTodayProvider)!.myOffers.single.id, 'lunch-of-B');
      w.meals.today_.asked[0].complete(MealsAnswer<MealsToday>.of(_today('A')));
      await _settle();
      expect(w.c.read(mealsTodayProvider)!.myOffers.single.id, 'lunch-of-B', reason: 'A\'s came last, and is dropped');
    });

    test('A\'s answer, arriving after A signed out, brings nothing back', () async {
      final _World w = await _world();
      _watch(w, mealsTodayProvider);
      await _settle();
      w.signIn(null);
      _watch(w, mealsTodayProvider);
      await _settle();
      w.meals.today_.asked.single.complete(MealsAnswer<MealsToday>.of(_today('A')));
      await _settle();
      expect(w.c.read(mealsTodayProvider), isNull);
    });
  });

  group('the business dashboard', () {
    test('A\'s answer, arriving after B signed in, is not B\'s', () async {
      final _World w = await _world();
      _watch(w, myBusinessProvider);
      await _settle();
      w.signIn('B');
      _watch(w, myBusinessProvider);
      await _settle();
      expect(w.business.loads.asked, hasLength(2));
      w.business.loads.asked[0].complete(_business(30));
      await _settle();
      expect(w.c.read(myBusinessProvider), isNull, reason: 'B\'s answer is still on its way; A\'s is not shown');
      w.business.loads.asked[1].complete(_business(7));
      await _settle();
      expect((w.c.read(myBusinessProvider)! as MyBusinessLoaded).business.unlistedDays, 7);
    });

    test('A\'s answer, arriving after A signed out, brings nothing back', () async {
      final _World w = await _world();
      _watch(w, myBusinessProvider);
      await _settle();
      w.signIn(null);
      _watch(w, myBusinessProvider);
      await _settle();
      w.business.loads.asked.single.complete(_business(30));
      await _settle();
      expect(w.c.read(myBusinessProvider), isNull);
    });
  });

  test('the bell: A\'s first page, arriving after A signed out, brings back no rows and no count', () async {
    final _World w = await _world();
    w.notifications.hold = true;
    _watch(w, serverNotificationsProvider);
    await _settle();
    w.signIn(null);
    _watch(w, serverNotificationsProvider);
    await _settle();
    w.notifications.pages.asked.single.complete(
      NotificationsPage.page(
        <api.NotificationView>[
          api.NotificationView(
            id: 1,
            kind: api.NotificationKind.message,
            subjectKind: api.NotificationSubjectKind.conversation,
            subjectId: 5,
            createdAt: DateTime.utc(2026, 12, 15, 17),
          ),
        ],
        unread: 1,
      ),
    );
    await _settle();
    expect(w.c.read(serverNotificationsProvider).views, isEmpty);
    expect(w.c.read(serverNotificationsProvider).unread, 0);
  });

  test('Account\'s requests: A\'s list, arriving after B signed in, is not B\'s', () async {
    final _World w = await _world();
    _watch(w, serverMyBountiesProvider);
    await _settle();
    w.signIn('B');
    _watch(w, serverMyBountiesProvider);
    await _settle();
    expect(w.lookingFor.mine_.asked, hasLength(2));
    w.lookingFor.mine_.asked[0].complete(const BountiesPage.failed(Failed(FailureReason.serviceDown)));
    await _settle();
    expect(w.c.read(serverMyBountiesProvider).failure, isNull, reason: 'A\'s failure is not B\'s');
  });

  test('a Looking For post A asked for, answered after B signed in, is not held, and never says B claimed it',
      () async {
    final _World w = await _world();
    _watch(w, serverBountiesProvider);
    final Future<BountyAnswer> asked = w.c.read(serverBountiesProvider.notifier).load('8');
    await _settle();
    w.signIn('B');
    _watch(w, serverBountiesProvider);
    await _settle();
    w.lookingFor.details.asked.single.complete(BountyAnswer.found(_bounty('8'), claimedByMe: true));
    await asked;
    await _settle();
    expect(w.c.read(serverBountiesProvider).records, isEmpty);
  });

  test('the staff dashboards: what A may open, answered after B signed in, is not B\'s', () async {
    final _World w = await _world();
    _watch(w, adminAccessProvider);
    await _settle();
    w.signIn('B');
    _watch(w, adminAccessProvider);
    await _settle();
    expect(w.admin.access_.asked, hasLength(2));
    w.admin.access_.asked[0].complete(const AdminRefused<AdminAccess>(AdminProblem(AdminProblemKind.notAllowed, 'No.')));
    await _settle();
    expect(w.c.read(adminAccessProvider), isNull, reason: 'B\'s answer is still on its way; A\'s is not shown');
  });
}
