// One student's answer must never land in the next student's state (audit of 2026-12-17). In Riverpod 3 a Notifier
// stays "mounted" when it is built again for another student, so a request started for student A could finish after
// A signed out and B signed in, and be shown as B's; after a plain sign-out it could bring A's back with nobody
// signed in. Each test starts a request as A, switches to B (or to nobody) before it answers, answers it, and shows
// the state holds nothing of A's: the business dashboard, and the staff dashboard's "what may this person open".
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/features/admin/data/admin_api.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/businesses/data/my_business.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';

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

class _Admin implements AdminApi {
  final _Held<AdminAnswer<AdminAccess>> access_ = _Held<AdminAnswer<AdminAccess>>();

  @override
  Future<AdminAnswer<AdminAccess>> access() => access_.ask();

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _World {
  _World(this.c, this.business, this.admin);

  final ProviderContainer c;
  final _Business business;
  final _Admin admin;

  void signIn(String? who) => c.read(_whoProvider.notifier).set(who);
}

Future<_World> _world() async {
  final _Business business = _Business();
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
      myBusinessApiProvider.overrideWithValue(business),
      adminApiProvider.overrideWithValue(admin),
    ],
  );
  addTearDown(c.dispose);
  return _World(c, business, admin);
}

/// Lets everything waiting on a microtask or a finished answer run.
Future<void> _settle() async {
  for (int i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// Keeps [provider] alive and up to date, as a screen watching it would.
void _watch<T>(_World w, ProviderListenable<T> provider) => w.c.listen<T>(provider, (_, _) {}, fireImmediately: true);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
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
