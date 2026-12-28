// The Settings switches in the SERVER build (export F, spec 5.2;
// features/notifications/data/server_notification_switches.dart), against a stand-in for the server's two calls:
//   - the three steps at sign-in, IN THEIR ORDER: a switch that was off before the update is still off after the
//     first sign-in and is off on the server; an upload that did not get through leaves it off and is tried again at
//     the next sign-in (one that stopped part-way goes on for the same student); a student who already has choices
//     on the server gets those and nothing is sent; no answer changes nothing and says nothing; a browser whose
//     values were taken once never sends them again;
//   - an upload cut short by a reload, a sign-out or a failed call: whose it is and what is left are written down
//     before the first call leaves, that student's next sign-in sends exactly the rest, and another student's sign-in
//     in between neither sends any of it nor forgets it;
//   - asked again when LCM comes back to the front and when the Settings page opens: a switch flipped on another
//     device shows here, one whose own call is still on its way is not written over, and no answer changes nothing;
//   - a tap: the switch changes at once and the server is told the switch's first kind; a save that did not get
//     through puts the switch back, and the Settings page says so, on a 390-wide phone and in a 1280-wide laptop
//     window; two quick taps end on what the server holds, and the second call leaves only once the first has its
//     answer;
//   - the six switches' words on both screens, and the bell's number following a switch.
// Run with the command in README.md.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/core/widgets/toast.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/notifications/data/server_notification_switches.dart';
import 'package:lcm/features/notifications/data/server_notification_words.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';
import 'package:lcm_client/lcm_client.dart' as api;
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/dashboard_driver.dart' show useWindow;
import '../test/support/pump_app.dart';
import '../test/support/real_font.dart';
import '../test/support/test_prefs.dart';
import 'connected_fakes.dart';
import 'fakes.dart';
import 'looking_for_fakes.dart';

/// The server's side of the switches: which kinds are off for the student signed in, saved for a whole switch at a
/// time as the real server does. [calls] notes every call, in order.
class _Server implements NotificationsApi {
  final Set<api.NotificationKind> off = <api.NotificationKind>{};
  final List<String> calls = <String>[];

  /// The question "which kinds are off?" gets no answer.
  bool askDown = false;

  /// Saves of these switches' first kinds do not get through.
  final Set<api.NotificationKind> saveDown = <api.NotificationKind>{};

  /// The answers to the next saves, in the order the calls arrive (true: it gets through), before [saveDown] is
  /// looked at.
  final List<bool> script = <bool>[];

  /// While set, a save waits for it.
  Completer<void>? holdSave;

  /// The next saves wait for these, one each in the order the calls arrive, so a test can answer an earlier call late.
  final List<Completer<void>> holds = <Completer<void>>[];

  /// The bell's rows, for the tests that look at its number.
  List<api.NotificationView> rows = <api.NotificationView>[];

  @override
  Future<List<api.NotificationKind>?> kindsOff() async {
    calls.add('off?');
    return askDown ? null : off.toList();
  }

  @override
  Future<Outcome> setSwitch(api.NotificationKind kind, {required bool on}) async {
    calls.add('${kind.name} ${on ? 'on' : 'off'}');
    // Decided as the call arrives, so two calls waiting together keep their own answers.
    final bool through = script.isEmpty ? !saveDown.contains(kind) : script.removeAt(0);
    final Completer<void>? waiting = holds.isEmpty ? holdSave : holds.removeAt(0);
    if (waiting != null) await waiting.future;
    if (!through) return const Failed(FailureReason.serviceDown);
    final List<api.NotificationKind> group = serverKindsOfSwitch[switchOfServerKind(kind)]!;
    on ? off.removeAll(group) : off.addAll(group);
    return const Succeeded();
  }

  @override
  Future<NotificationsPage> page({String? cursor}) async => NotificationsPage.page(
        cursor == null ? List<api.NotificationView>.of(rows) : const <api.NotificationView>[],
        unread: rows.where((api.NotificationView v) => v.readAt == null && !off.contains(v.kind)).length,
      );

  @override
  Future<Outcome> markRead(int id) async => const Succeeded();

  @override
  Future<Outcome> markAllRead() async => const Succeeded();
}

/// Who is signed in, for a container: a test signs them out and in again.
class _Who extends Notifier<Account?> {
  _Who([this._first = _sara]);

  final Account _first;

  @override
  Account? build() => _first;

  void be(Account? account) => state = account;
}

final NotifierProvider<_Who, Account?> _who = NotifierProvider<_Who, Account?>(_Who.new);

const Account _sara = Account(id: '12', username: 'sara_k', tenantId: collegeId, email: 'sara@example.test', major: '');
const Account _dov = Account(id: '32', username: 'dov', tenantId: collegeId, email: 'dov@example.test', major: '');

/// A browser's storage holding [stored] (a switch's key and false: it was off before the update).
Future<SharedPreferences> _browser([Map<String, bool> stored = const <String, bool>{}]) async {
  final SharedPreferences prefs = await emptyTestPrefs();
  for (final MapEntry<String, bool> e in stored.entries) {
    await prefs.setBool(e.key, e.value);
  }
  return prefs;
}

/// A container of the server build over [prefs] and [server], with [who] signed in. Listening to the switches is
/// what app.dart does from the app's start: it runs the three steps.
ProviderContainer _container(SharedPreferences prefs, _Server server, {Account who = _sara}) {
  final ProviderContainer c = ProviderContainer(
    overrides: <Override>[
      sharedPreferencesProvider.overrideWithValue(prefs),
      wallClockProvider.overrideWithValue(() => serverNow.toLocal()),
      demoClockProvider.overrideWithValue(() => serverNow.toLocal()),
      _who.overrideWith(() => _Who(who)),
      currentAccountProvider.overrideWith((Ref ref) => ref.watch(_who)),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(server),
    ],
  );
  addTearDown(c.dispose);
  c.listen<bool>(serverSwitchesProvider, (_, _) {});
  return c;
}

/// Lets everything already queued run (the steps start just after the provider is built).
Future<void> _settle() async {
  for (int i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

bool _on(ProviderContainer c, NotificationKind kind) => c.read(notificationSwitchProvider(kind));

/// Every switch that is off in the app, by name.
List<String> _offHere(ProviderContainer c) => <String>[
      for (final NotificationKind kind in NotificationKind.values)
        if (!_on(c, kind)) kind.name,
    ];

/// Every switch that is off on the server, by name: one with any of its kinds off.
List<String> _offThere(_Server server) => <String>[
      for (final NotificationKind kind in NotificationKind.values)
        if (serverKindsOfSwitch[kind]!.any(server.off.contains)) kind.name,
    ];

// ─── The app around the Settings page ─────────────────────────────────────────

final DateTime _now = serverNow.toLocal();

List<Override> _fakes(_Server server) => <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(FakeListings()),
      chatApiProvider.overrideWithValue(FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(server),
      servicesApiProvider.overrideWithValue(NoServices()),
      myBusinessApiProvider.overrideWithValue(NoBusiness()),
      bookmarksApiProvider.overrideWithValue(NoBookmarks()),
      lookingForApiProvider.overrideWithValue(NoLookingFor()),
      adminApiProvider.overrideWithValue(
        DemoAdminApi.as(const DemoCaller(role: AccountRole.student, id: '12', username: 'sara_k'), clock: () => _now),
      ),
    ];

enum _Screen {
  phone390(Size(390, 844)),
  laptop1280(Size(1280, 800));

  const _Screen(this.size);

  final Size size;

  bool get laptop => this == _Screen.laptop1280;
}

/// The app with sara signed in, on [screen], with the Settings page open. [stored] is what the browser held.
Future<void> _openSettings(
  WidgetTester tester,
  _Server server,
  _Screen screen, {
  Map<String, Object> stored = const <String, Object>{},
}) async {
  await pumpApp(tester, now: _now, stored: stored, overrides: _fakes(server));
  if (screen.laptop) {
    await useWindow(tester, screen.size);
  } else {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = screen.size * 3;
    tester.view.padding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
    tester.view.viewPadding = tester.view.padding;
    await tester.pumpAndSettle();
  }
  unawaited(containerOf(tester).read(appRouterProvider).push(RoutePaths.settings));
  await tester.pumpAndSettle();
}

void _onEachScreen(String description, Future<void> Function(WidgetTester tester, _Screen screen) body) {
  for (final _Screen screen in _Screen.values) {
    testWidgets(
      '${screen.name}: $description',
      (WidgetTester tester) => body(tester, screen),
      variant: TargetPlatformVariant.only(screen.laptop ? TargetPlatform.macOS : TargetPlatform.iOS),
    );
  }
}

Finder _row(NotificationKind kind) => find.byKey(Key('settings-notify-${kind.name}'), skipOffstage: false);

bool _shownOn(WidgetTester tester, NotificationKind kind) => tester
    .widget<CupertinoSwitch>(
      find.descendant(of: _row(kind), matching: find.byType(CupertinoSwitch, skipOffstage: false)),
    )
    .value;

/// Taps the words of [kind]'s row (the whole row is one target), after bringing it into view.
Future<void> _tapRow(WidgetTester tester, NotificationKind kind) async {
  await Scrollable.ensureVisible(tester.element(_row(kind)), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: _row(kind), matching: find.text(kind.label)));
  await tester.pump();
}

/// The number on the bell: on the phone's header, or on the laptop rail's Notifications line. Null when none shows.
String? _bellNumber(WidgetTester tester, _Screen screen) {
  final Finder holder = screen.laptop
      ? find.byKey(const Key('rail-count-notifications'))
      : find.byKey(const Key('shell-notifications'));
  if (holder.evaluate().isEmpty) return null;
  final Iterable<Text> texts = tester.widgetList<Text>(
    find.descendant(of: holder, matching: find.byType(Text), matchRoot: true),
  );
  for (final Text t in texts) {
    if (t.data != null && RegExp(r'^\d+\+?$').hasMatch(t.data!)) return t.data;
  }
  return null;
}

api.NotificationView _bookmarkRow(int id) => api.NotificationView(
      id: id,
      kind: api.NotificationKind.bookmark,
      subjectKind: api.NotificationSubjectKind.listing,
      subjectId: 40,
      subjectTitle: 'Desk lamp',
      actorId: 32,
      actorUsername: 'dov',
      createdAt: serverNow.subtract(Duration(minutes: id)),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue);
  });

  group('FA 5.2, at sign-in, in order', () {
    test('a switch that was off before the update is still off after the first sign-in, and is off on the server',
        () async {
      final SharedPreferences prefs = await _browser(<String, bool>{
        NotificationKind.messages.storageKey: false,
        NotificationKind.ratings.storageKey: false,
      });
      final _Server server = _Server();
      final ProviderContainer c = _container(prefs, server);
      await _settle();
      // Asked first, then sent up (each switch by its first kind), and only then written over.
      expect(server.calls, <String>['off?', 'message off', 'service_rated off']);
      expect(_offHere(c), <String>['messages', 'ratings'], reason: 'the empty answer was not written over them');
      expect(_offThere(server), <String>['messages', 'ratings']);
      expect(server.off, containsAll(serverKindsOfSwitch[NotificationKind.messages]!), reason: 'every kind of it');
      expect(prefs.getBool(NotificationKind.messages.storageKey), isFalse);
      expect(prefs.getBool(switchesTakenKey), isTrue);
      expect(c.read(serverSwitchesProvider), isTrue, reason: 'the three steps ran to their end');

      // The next sign-in sends nothing: the values were taken, and the server's answer is what shows.
      c.read(_who.notifier).be(null);
      await _settle();
      c.read(_who.notifier).be(_sara);
      await _settle();
      expect(server.calls, <String>['off?', 'message off', 'service_rated off', 'off?']);
      expect(_offHere(c), <String>['messages', 'ratings']);
    });

    test('an upload that did not get through leaves the switch off, and the next sign-in tries again', () async {
      final SharedPreferences prefs = await _browser(<String, bool>{NotificationKind.messages.storageKey: false});
      final _Server server = _Server()..saveDown.add(api.NotificationKind.message);
      final ProviderContainer c = _container(prefs, server);
      await _settle();
      expect(server.calls, <String>['off?', 'message off']);
      expect(_offHere(c), <String>['messages'], reason: 'the values are left alone');
      expect(prefs.getBool(NotificationKind.messages.storageKey), isFalse);
      expect(prefs.getBool(switchesTakenKey), isNull, reason: 'and so is the mark');
      expect(_offThere(server), isEmpty);
      expect(c.read(serverSwitchesProvider), isFalse);

      // LCM answers again; the student signs out and in.
      server.saveDown.clear();
      c.read(_who.notifier).be(null);
      await _settle();
      c.read(_who.notifier).be(_sara);
      await _settle();
      expect(server.calls, <String>['off?', 'message off', 'off?', 'message off']);
      expect(_offHere(c), <String>['messages']);
      expect(_offThere(server), <String>['messages']);
      expect(prefs.getBool(switchesTakenKey), isTrue);
    });

    test('a reload after an upload that did not get through tries again too', () async {
      final SharedPreferences prefs = await _browser(<String, bool>{NotificationKind.auctions.storageKey: false});
      final _Server server = _Server()..saveDown.add(api.NotificationKind.outbid);
      _container(prefs, server);
      await _settle();
      server.saveDown.clear();
      final ProviderContainer reloaded = _container(prefs, server);
      await _settle();
      expect(_offHere(reloaded), <String>['auctions']);
      expect(_offThere(server), <String>['auctions']);
    });

    test('an upload that stopped part-way goes on at the same student\'s next sign-in', () async {
      final SharedPreferences prefs = await _browser(<String, bool>{
        NotificationKind.messages.storageKey: false,
        NotificationKind.auctions.storageKey: false,
      });
      final _Server server = _Server()..saveDown.add(api.NotificationKind.outbid);
      final ProviderContainer c = _container(prefs, server);
      await _settle();
      expect(server.calls, <String>['off?', 'message off', 'outbid off']);
      expect(_offThere(server), <String>['messages'], reason: 'the first got through, the second did not');
      expect(_offHere(c), <String>['messages', 'auctions']);
      expect(prefs.getBool(switchesTakenKey), isNull);

      // The server's answer is no longer empty, yet the rest is still sent: it is the same student's upload.
      server.saveDown.clear();
      c.read(_who.notifier).be(null);
      await _settle();
      c.read(_who.notifier).be(_sara);
      await _settle();
      expect(server.calls.sublist(3), <String>['off?', 'outbid off'], reason: 'only what is not off there yet');
      expect(_offThere(server), <String>['messages', 'auctions']);
      expect(_offHere(c), <String>['messages', 'auctions']);
      expect(prefs.getBool(switchesTakenKey), isTrue);
      expect(prefs.getString(switchesUploadForKey), isNull);
    });

    test('another student, who has choices on the server, gets theirs: nothing is sent, even after a stopped upload',
        () async {
      final SharedPreferences prefs = await _browser(<String, bool>{NotificationKind.ratings.storageKey: false});
      // sara's upload stops; then dov signs in on the same computer, with Messages off on his phone already.
      final _Server server = _Server()..saveDown.add(api.NotificationKind.service_rated);
      final ProviderContainer c = _container(prefs, server);
      await _settle();
      expect(prefs.getString(switchesUploadForKey), '12|ratings');
      server
        ..saveDown.clear()
        ..calls.clear()
        ..off.addAll(serverKindsOfSwitch[NotificationKind.messages]!);
      c.read(_who.notifier).be(_dov);
      await _settle();
      expect(server.calls, <String>['off?'], reason: 'sara\'s choice is not saved to dov');
      expect(_offHere(c), <String>['messages'], reason: 'dov\'s own choices, written over what the browser held');
      expect(_offThere(server), <String>['messages']);
      expect(prefs.getBool(switchesTakenKey), isTrue);
    });

    test('no answer to "which are off?": nothing changes, nothing is sent, and nothing is marked', () async {
      final SharedPreferences prefs = await _browser(<String, bool>{NotificationKind.bookmarks.storageKey: false});
      final _Server server = _Server()..askDown = true;
      final ProviderContainer c = _container(prefs, server);
      await _settle();
      expect(server.calls, <String>['off?']);
      expect(_offHere(c), <String>['bookmarks'], reason: 'the browser\'s values stay');
      expect(prefs.getBool(switchesTakenKey), isNull);
      expect(c.read(serverSwitchesProvider), isFalse);
    });

    test('once taken, this browser\'s values are a copy: the server\'s answer is written over them, nothing sent',
        () async {
      // The copy another student left behind on a shared computer.
      final SharedPreferences prefs = await _browser(<String, bool>{
        NotificationKind.messages.storageKey: false,
        switchesTakenKey: true,
      });
      final _Server server = _Server()..off.addAll(serverKindsOfSwitch[NotificationKind.lookingFor]!);
      final ProviderContainer c = _container(prefs, server);
      await _settle();
      expect(server.calls, <String>['off?']);
      expect(_offHere(c), <String>['lookingFor']);
      expect(prefs.getBool(NotificationKind.messages.storageKey), isTrue);
      expect(prefs.getBool(NotificationKind.lookingFor.storageKey), isFalse);
    });

    test('a switch is off when ANY of its kinds is off on the server (a kind added later has no row of its own)',
        () async {
      final _Server server = _Server()..off.add(api.NotificationKind.meal_offered);
      final ProviderContainer c = _container(await _browser(), server);
      await _settle();
      expect(_offHere(c), <String>['lookingFor']);
    });

    test('nobody signed in: nothing is asked', () async {
      final _Server server = _Server();
      final ProviderContainer c = ProviderContainer(
        overrides: <Override>[
          sharedPreferencesProvider.overrideWithValue(await _browser()),
          currentAccountProvider.overrideWithValue(null),
          notificationsApiProvider.overrideWithValue(server),
        ],
      );
      addTearDown(c.dispose);
      c.listen<bool>(serverSwitchesProvider, (_, _) {});
      await _settle();
      expect(server.calls, isEmpty);
      expect(c.read(serverSwitchesProvider), isFalse);
    });
  });

  group('CM1: an upload cut short by a reload, a closed tab or a sign-out', () {
    test('CM1: a sign-out between two uploads: the next sign-in of the same student sends the rest', () async {
      final SharedPreferences prefs = await _browser(<String, bool>{
        NotificationKind.messages.storageKey: false,
        NotificationKind.ratings.storageKey: false,
      });
      // The first save is held on its way: the server will save it, but its answer has not come back yet.
      final _Server server = _Server()..holdSave = Completer<void>();
      final ProviderContainer c = _container(prefs, server);
      await _settle();
      expect(server.calls, <String>['off?', 'message off'], reason: 'the first of two uploads is on its way');
      expect(prefs.getString(switchesUploadForKey), '12|messages,ratings', reason: 'written before it left');

      // The page goes away in that moment.
      c.read(_who.notifier).be(null);
      await _settle();
      // The call that had left is saved all the same.
      server.holdSave!.complete();
      server.holdSave = null;
      await _settle();
      expect(_offThere(server), <String>['messages'], reason: 'the server saved the call that had left');
      expect(prefs.getString(switchesUploadForKey), '12|ratings', reason: 'struck off as its call answered');
      expect(prefs.getBool(switchesTakenKey), isNull, reason: 'the upload did not finish');

      // The same student comes back.
      c.read(_who.notifier).be(_sara);
      await _settle();
      expect(server.calls.sublist(2), <String>['off?', 'service_rated off'], reason: 'exactly what was left');
      expect(_offThere(server), <String>['messages', 'ratings'], reason: 'the rest of the upload went on');
      expect(_offHere(c), <String>['messages', 'ratings'], reason: 'no switch she had off was turned on');
      expect(prefs.getBool(NotificationKind.ratings.storageKey), isFalse);
      expect(prefs.getBool(switchesTakenKey), isTrue);
      expect(prefs.getString(switchesUploadForKey), isNull);
    });

    test('CM1: a reload between two uploads: the page that opens next sends the rest', () async {
      final SharedPreferences prefs = await _browser(<String, bool>{
        NotificationKind.bookmarks.storageKey: false,
        NotificationKind.auctions.storageKey: false,
      });
      final _Server server = _Server()..holdSave = Completer<void>();
      final ProviderContainer before = _container(prefs, server);
      await _settle();
      expect(server.calls, <String>['off?', 'bookmark off']);

      // The reload: the page is gone, the browser's storage and the server stay.
      before.dispose();
      server.holdSave!.complete();
      server.holdSave = null;
      await _settle();
      expect(_offThere(server), <String>['bookmarks']);

      final ProviderContainer after = _container(prefs, server);
      await _settle();
      expect(_offThere(server), <String>['bookmarks', 'auctions']);
      expect(_offHere(after), <String>['bookmarks', 'auctions']);
    });

    test('CM1: another student signs in between: nothing of the upload is sent or forgotten, and it goes on later',
        () async {
      // The other student's own choices: none in one round, one in the other.
      for (final bool dovHasChoices in <bool>[false, true]) {
        final SharedPreferences prefs = await _browser(<String, bool>{
          NotificationKind.messages.storageKey: false,
          NotificationKind.ratings.storageKey: false,
        });
        final _Server saras = _Server()..saveDown.add(api.NotificationKind.service_rated);
        final ProviderContainer first = _container(prefs, saras);
        await _settle();
        expect(_offThere(saras), <String>['messages'], reason: 'the second call did not get through');
        first.dispose();

        // dov, on the same browser. The server keeps his choices apart from hers.
        final _Server dovs = _Server();
        if (dovHasChoices) dovs.off.addAll(serverKindsOfSwitch[NotificationKind.auctions]!);
        final List<String> his = dovHasChoices ? <String>['auctions'] : <String>[];
        final ProviderContainer second = _container(prefs, dovs, who: _dov);
        await _settle();
        expect(dovs.calls, <String>['off?'], reason: 'nothing of hers is saved to him');
        expect(_offHere(second), his, reason: 'what he has on the server');
        expect(prefs.getString(switchesUploadForKey), '12|ratings', reason: 'left alone');
        second.dispose();

        // sara again, on a server that answers: exactly what was left, and his choices are not hers.
        saras
          ..saveDown.clear()
          ..calls.clear();
        final ProviderContainer third = _container(prefs, saras);
        await _settle();
        expect(saras.calls, <String>['off?', 'service_rated off']);
        expect(_offThere(saras), <String>['messages', 'ratings']);
        expect(_offHere(third), <String>['messages', 'ratings']);
        expect(prefs.getString(switchesUploadForKey), isNull);
        third.dispose();
      }
    });

    test('CM1: a switch turned on by hand after a stopped upload is not turned off again by the rest of it', () async {
      final SharedPreferences prefs = await _browser(<String, bool>{
        NotificationKind.messages.storageKey: false,
        NotificationKind.ratings.storageKey: false,
      });
      final _Server server = _Server()..script.add(false);
      final ProviderContainer c = _container(prefs, server);
      await _settle();
      expect(prefs.getString(switchesUploadForKey), '12|messages,ratings');
      expect(await c.read(serverSwitchesProvider.notifier).set(NotificationKind.messages, on: true), isA<Succeeded>());
      expect(prefs.getString(switchesUploadForKey), '12|ratings', reason: 'her newer choice is on the server');
      c.read(_who.notifier).be(null);
      await _settle();
      c.read(_who.notifier).be(_sara);
      await _settle();
      expect(_offThere(server), <String>['ratings']);
      expect(_offHere(c), <String>['ratings']);
    });
  });

  group('CM3: asked again', () {
    /// LCM goes behind another window or app, and comes back to the front.
    void awayAndBack() {
      final TestWidgetsFlutterBinding binding = TestWidgetsFlutterBinding.instance;
      for (final AppLifecycleState s in <AppLifecycleState>[
        AppLifecycleState.resumed,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        binding.handleAppLifecycleStateChanged(s);
      }
    }

    test('CM3: back to the front: a switch flipped on another device shows here', () async {
      final SharedPreferences prefs = await _browser();
      final _Server server = _Server()..off.addAll(serverKindsOfSwitch[NotificationKind.auctions]!);
      final ProviderContainer c = _container(prefs, server);
      await _settle();
      expect(_offHere(c), <String>['auctions']);
      // On the phone she turns Auctions on and Messages off. A tap made here before that is older than the answer.
      expect(await c.read(serverSwitchesProvider.notifier).set(NotificationKind.messages, on: true), isA<Succeeded>());
      server
        ..off.clear()
        ..off.addAll(serverKindsOfSwitch[NotificationKind.messages]!)
        ..calls.clear();
      awayAndBack();
      await _settle();
      expect(server.calls, <String>['off?']);
      expect(_offHere(c), <String>['messages']);
      expect(prefs.getBool(NotificationKind.messages.storageKey), isFalse, reason: 'this browser\'s copy too');
    });

    test('CM3: a switch whose own call is still on its way is not written over; the others are', () async {
      final _Server server = _Server();
      final ProviderContainer c = _container(await _browser(), server);
      await _settle();
      final Completer<void> late = Completer<void>();
      server.holds.add(late);
      final Future<Outcome?> tap = c.read(serverSwitchesProvider.notifier).set(NotificationKind.ratings, on: false);
      server.off.addAll(serverKindsOfSwitch[NotificationKind.bookmarks]!);
      await c.read(serverSwitchesProvider.notifier).askAgain();
      expect(_offHere(c), <String>['bookmarks', 'ratings'], reason: 'the answer says Ratings is on, from before');
      late.complete();
      expect(await tap, isA<Succeeded>());
      expect(_offHere(c), <String>['bookmarks', 'ratings']);
      expect(_offThere(server), <String>['bookmarks', 'ratings']);
    });

    test('CM3: that call does not get through: the switch goes back to what the newer answer said', () async {
      final _Server server = _Server();
      final ProviderContainer c = _container(await _browser(), server);
      await _settle();
      final Completer<void> late = Completer<void>();
      server
        ..holds.add(late)
        ..script.add(false)
        ..off.addAll(serverKindsOfSwitch[NotificationKind.ratings]!);
      final Future<Outcome?> tap = c.read(serverSwitchesProvider.notifier).set(NotificationKind.ratings, on: true);
      await c.read(serverSwitchesProvider.notifier).askAgain();
      expect(_on(c, NotificationKind.ratings), isTrue, reason: 'her tap still shows');
      late.complete();
      expect(await tap, isA<Failed>());
      expect(_on(c, NotificationKind.ratings), isFalse, reason: 'she had turned it off on her phone');
    });

    test('CM3: a failed ask changes nothing, here or on the server', () async {
      final SharedPreferences prefs = await _browser();
      final _Server server = _Server()..off.addAll(serverKindsOfSwitch[NotificationKind.auctions]!);
      final ProviderContainer c = _container(prefs, server);
      await _settle();
      server
        ..askDown = true
        ..off.clear()
        ..calls.clear();
      awayAndBack();
      await _settle();
      expect(server.calls, <String>['off?']);
      expect(_offHere(c), <String>['auctions']);
      expect(c.read(serverSwitchesProvider), isTrue, reason: 'this sign-in\'s steps had run');
    });

    test('CM3: the first ask failed: the next one still takes this browser\'s old values up, and loses none', () async {
      final SharedPreferences prefs = await _browser(<String, bool>{NotificationKind.bookmarks.storageKey: false});
      final _Server server = _Server()..askDown = true;
      final ProviderContainer c = _container(prefs, server);
      await _settle();
      server.askDown = false;
      awayAndBack();
      await _settle();
      expect(server.calls, <String>['off?', 'off?', 'bookmark off']);
      expect(_offHere(c), <String>['bookmarks']);
      expect(_offThere(server), <String>['bookmarks']);
      expect(prefs.getBool(switchesTakenKey), isTrue);
    });

    test('CM3: nobody signed in: coming to the front asks nothing', () async {
      final _Server server = _Server();
      final ProviderContainer c = _container(await _browser(), server);
      await _settle();
      c.read(_who.notifier).be(null);
      await _settle();
      server.calls.clear();
      awayAndBack();
      await c.read(serverSwitchesProvider.notifier).askAgain();
      await _settle();
      expect(server.calls, isEmpty);
    });
  });

  group('FA 5.2, a tap', () {
    test('the switch changes at once, and the server is told its first kind', () async {
      final _Server server = _Server()..holdSave = Completer<void>();
      final ProviderContainer c = _container(await _browser(), server);
      await _settle();
      server.calls.clear();
      final Future<Outcome?> saving =
          c.read(serverSwitchesProvider.notifier).set(NotificationKind.lookingFor, on: false);
      expect(_on(c, NotificationKind.lookingFor), isFalse, reason: 'before the server has answered');
      expect(server.calls, <String>['bounty_claim off']);
      server.holdSave!.complete();
      expect(await saving, isA<Succeeded>());
      expect(_on(c, NotificationKind.lookingFor), isFalse);
      expect(server.off, containsAll(serverKindsOfSwitch[NotificationKind.lookingFor]!));
    });

    test('a save that did not get through puts the switch back, and has the words for the page', () async {
      final _Server server = _Server()..saveDown.add(api.NotificationKind.bookmark);
      final ProviderContainer c = _container(await _browser(), server);
      await _settle();
      final Future<Outcome?> saving =
          c.read(serverSwitchesProvider.notifier).set(NotificationKind.bookmarks, on: false);
      expect(_on(c, NotificationKind.bookmarks), isFalse, reason: 'at once');
      final Outcome? outcome = await saving;
      expect(outcome, isA<Failed>());
      expect(_on(c, NotificationKind.bookmarks), isTrue, reason: 'back');
      expect(switchNotSavedWords(outcome!), 'Not saved: LCM did not answer. Try again.');
      expect(
        switchNotSavedWords(const Failed(FailureReason.noConnection)),
        "Not saved: LCM can't reach its server from this network. Try again.",
      );
      expect(switchNotSavedWords(const NotAllowed('Sign in first.')), 'Sign in first.');
      expect(_offThere(server), isEmpty);
    });

    test('two quick taps that both fail end on what the server holds, not on the second tap\'s start', () async {
      final _Server server = _Server()
        ..saveDown.add(api.NotificationKind.outbid)
        ..holdSave = Completer<void>();
      final ProviderContainer c = _container(await _browser(), server);
      await _settle();
      final ServerSwitches switches = c.read(serverSwitchesProvider.notifier);
      final Future<Outcome?> first = switches.set(NotificationKind.auctions, on: false);
      final Future<Outcome?> second = switches.set(NotificationKind.auctions, on: true);
      server.holdSave!.complete();
      expect(await first, isA<Failed>());
      expect(await second, isA<Failed>());
      expect(_on(c, NotificationKind.auctions), isTrue, reason: 'the server still holds it on');

      // Off got through, back on did not: off is what the server holds, and what shows.
      server
        ..saveDown.clear()
        ..script.addAll(<bool>[true, false])
        ..holdSave = Completer<void>();
      final Future<Outcome?> off = switches.set(NotificationKind.auctions, on: false);
      final Future<Outcome?> on = switches.set(NotificationKind.auctions, on: true);
      expect(_on(c, NotificationKind.auctions), isTrue, reason: 'the second tap shows at once');
      server.holdSave!.complete();
      expect(await off, isA<Succeeded>());
      expect(await on, isA<Failed>());
      expect(_offThere(server), <String>['auctions']);
      expect(_on(c, NotificationKind.auctions), isFalse);
    });

    test('M4: a second tap waits for the first one\'s answer: a late answer cannot leave the older choice behind',
        () async {
      final Completer<void> late = Completer<void>();
      final _Server server = _Server()..holds.add(late);
      final ProviderContainer c = _container(await _browser(), server);
      await _settle();
      server.calls.clear();
      final ServerSwitches switches = c.read(serverSwitchesProvider.notifier);
      final Future<Outcome?> first = switches.set(NotificationKind.messages, on: false);
      final Future<Outcome?> second = switches.set(NotificationKind.messages, on: true);
      await _settle();
      expect(_on(c, NotificationKind.messages), isTrue, reason: 'the second tap shows at once');
      expect(server.calls, <String>['message off'], reason: 'the second call has not left');
      // Another switch does not wait for this one.
      expect(await switches.set(NotificationKind.ratings, on: false), isA<Succeeded>());
      late.complete();
      expect(await first, isA<Succeeded>());
      expect(await second, isA<Succeeded>());
      expect(server.calls, <String>['message off', 'service_rated off', 'message on']);
      expect(_offThere(server), <String>['ratings'], reason: 'the server ends with the second tap\'s choice');
      expect(_offHere(c), <String>['ratings'], reason: 'and so does the switch');
    });

    test('M4: the first call fails late: the second is still sent, and both end on its choice', () async {
      final Completer<void> late = Completer<void>();
      final _Server server = _Server()
        ..holds.add(late)
        ..script.addAll(<bool>[false, true]);
      server.off.addAll(serverKindsOfSwitch[NotificationKind.messages]!);
      final ProviderContainer c = _container(await _browser(), server);
      await _settle();
      final ServerSwitches switches = c.read(serverSwitchesProvider.notifier);
      final Future<Outcome?> first = switches.set(NotificationKind.messages, on: true);
      final Future<Outcome?> second = switches.set(NotificationKind.messages, on: false);
      final Future<Outcome?> third = switches.set(NotificationKind.messages, on: true);
      late.complete();
      expect(await first, isA<Failed>());
      expect(await second, isA<Succeeded>());
      expect(await third, isA<Succeeded>());
      expect(_offThere(server), isEmpty);
      expect(_on(c, NotificationKind.messages), isTrue);
    });

    test('M4: a tap while the sign-in steps are sending that same switch up waits for that call too', () async {
      final Completer<void> late = Completer<void>();
      final _Server server = _Server()..holds.add(late);
      final ProviderContainer c = _container(
        await _browser(<String, bool>{NotificationKind.messages.storageKey: false}),
        server,
      );
      await _settle();
      expect(server.calls, <String>['off?', 'message off'], reason: 'on its way up');
      final Future<Outcome?> tap = c.read(serverSwitchesProvider.notifier).set(NotificationKind.messages, on: true);
      await _settle();
      expect(server.calls, hasLength(2));
      late.complete();
      expect(await tap, isA<Succeeded>());
      await _settle();
      expect(_offThere(server), isEmpty);
      expect(_offHere(c), isEmpty);
    });

    test('M4: a tap still waiting its turn when the student signs out is not saved to the next student', () async {
      final Completer<void> late = Completer<void>();
      final _Server server = _Server()..holds.add(late);
      final ProviderContainer c = _container(await _browser(), server);
      await _settle();
      final ServerSwitches switches = c.read(serverSwitchesProvider.notifier);
      final Future<Outcome?> first = switches.set(NotificationKind.messages, on: true);
      final Future<Outcome?> second = switches.set(NotificationKind.messages, on: false);
      c.read(_who.notifier).be(_dov);
      await _settle();
      late.complete();
      expect(await first, isA<Succeeded>());
      expect(await second, isNull, reason: 'nothing was sent, so there is nothing to say');
      expect(server.calls, isNot(contains('message off')));
    });

    test('a switch tapped while the sign-in steps wait is not written over by their older answer', () async {
      final _Held held = _Held();
      final ProviderContainer c = _container(await _browser(), held);
      await _settle();
      expect(held.calls, <String>['off?']);
      await c.read(serverSwitchesProvider.notifier).set(NotificationKind.ratings, on: false);
      held.answer.complete(<api.NotificationKind>[]);
      await _settle();
      expect(_offHere(c), <String>['ratings'], reason: 'the empty answer was asked before the tap');
      expect(_offThere(held), <String>['ratings']);
    });

    test('a tap that did not get through while the steps wait: the server\'s answer is written after all', () async {
      final _Held held = _Held()..saveDown.add(api.NotificationKind.service_rated);
      final ProviderContainer c = _container(await _browser(), held);
      await _settle();
      // She turns Ratings off, which fails and goes back on; meanwhile her phone had turned it off for real.
      expect(await c.read(serverSwitchesProvider.notifier).set(NotificationKind.ratings, on: false), isA<Failed>());
      expect(_on(c, NotificationKind.ratings), isTrue);
      held.answer.complete(serverKindsOfSwitch[NotificationKind.ratings]!);
      await _settle();
      expect(_offHere(c), <String>['ratings'], reason: 'what the server holds');
    });
  });

  group('FA 5.2 and 2.8, the Settings page', () {
    setUpAll(loadRealFontOnPhone);

    _onEachScreen('the six switches, each with its words', (WidgetTester tester, _Screen screen) async {
      await _openSettings(tester, _Server(), screen);
      const Map<String, String> words = <String, String>{
        'Messages': 'When someone writes to you, and news about a meal you gave, asked for or\u00A0traded',
        'Bookmarks on my posts': 'When someone bookmarks your listing or\u00A0service',
        'Staff decisions': 'When staff review your service, or take down one of your\u00A0posts',
        'Looking For':
            'Claims and matches on your posts, a post about to end, and meals given while you wait for\u00A0one',
        'Ratings': 'When you or your service are rated, when you can rate, and what staff decide about a\u00A0rating',
        'Auctions': 'When you are outbid, when an auction you bid on or sell ends, and when one is\u00A0canceled',
      };
      expect(<String>[for (final NotificationKind kind in NotificationKind.values) kind.label], words.keys);
      for (final NotificationKind kind in NotificationKind.values) {
        expect(_row(kind), findsOneWidget);
        expect(find.descendant(of: _row(kind), matching: find.text(kind.label, skipOffstage: false)), findsOneWidget);
        expect(kind.detail, words[kind.label]);
        // The laptop keeps a sentence's last two words on one line: the same words, read with plain spaces.
        final Iterable<String?> said = tester
            .widgetList<Text>(find.descendant(of: _row(kind), matching: find.byType(Text, skipOffstage: false)))
            .map((Text t) => t.data?.replaceAll('\u00A0', ' '));
        expect(said, contains(kind.detail.replaceAll('\u00A0', ' ')), reason: kind.label);
      }
      expect(find.text('Service approvals', skipOffstage: false), findsNothing);
      expect(find.text('Replies to my Looking For posts', skipOffstage: false), findsNothing);
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('a switch that was off before the update shows off, and is off on the server', (
      WidgetTester tester,
      _Screen screen,
    ) async {
      final _Server server = _Server();
      await _openSettings(
        tester,
        server,
        screen,
        stored: <String, Object>{NotificationKind.approvals.storageKey: false},
      );
      expect(_shownOn(tester, NotificationKind.approvals), isFalse);
      expect(_shownOn(tester, NotificationKind.messages), isTrue);
      // Asked at the start, sent up, and asked again as the page opened.
      expect(server.calls, <String>['off?', 'service_reviewed off', 'off?']);
      expect(_offThere(server), <String>['approvals']);
    });

    _onEachScreen('CM3: a switch flipped on another device since the start shows as the page opens', (
      WidgetTester tester,
      _Screen screen,
    ) async {
      final _Server server = _Server();
      await _openSettings(tester, server, screen);
      expect(_shownOn(tester, NotificationKind.messages), isTrue);
      containerOf(tester).read(appRouterProvider).pop();
      await tester.pumpAndSettle();
      server
        ..off.addAll(serverKindsOfSwitch[NotificationKind.messages]!)
        ..calls.clear();
      unawaited(containerOf(tester).read(appRouterProvider).push(RoutePaths.settings));
      await tester.pumpAndSettle();
      expect(server.calls, <String>['off?']);
      expect(_shownOn(tester, NotificationKind.messages), isFalse);
      expect(_shownOn(tester, NotificationKind.ratings), isTrue);
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('a tap: off at once, saved for the whole switch, and the bell stops counting that kind', (
      WidgetTester tester,
      _Screen screen,
    ) async {
      final _Server server = _Server()..rows = <api.NotificationView>[_bookmarkRow(2), _bookmarkRow(1)];
      await _openSettings(tester, server, screen);
      expect(containerOf(tester).read(unreadNotificationCountProvider), 2);
      server
        ..calls.clear()
        ..holdSave = Completer<void>();
      await _tapRow(tester, NotificationKind.bookmarks);
      expect(_shownOn(tester, NotificationKind.bookmarks), isFalse, reason: 'before the server has answered');
      expect(server.calls, <String>['bookmark off']);
      server.holdSave!.complete();
      await tester.pumpAndSettle();
      expect(_shownOn(tester, NotificationKind.bookmarks), isFalse);
      expect(_offThere(server), <String>['bookmarks']);
      expect(find.textContaining('Not saved'), findsNothing);
      expect(containerOf(tester).read(unreadNotificationCountProvider), 0, reason: 'the bell was read again');
      if (screen.laptop) expect(_bellNumber(tester, screen), isNull);

      // And on again.
      await _tapRow(tester, NotificationKind.bookmarks);
      await tester.pumpAndSettle();
      expect(_shownOn(tester, NotificationKind.bookmarks), isTrue);
      expect(server.calls.last, 'bookmark on');
      expect(_offThere(server), isEmpty);
      expect(containerOf(tester).read(unreadNotificationCountProvider), 2);
      if (screen.laptop) expect(_bellNumber(tester, screen), '2');
    });

    _onEachScreen('M4: two taps, the first answered late: the server and the switch end with the second', (
      WidgetTester tester,
      _Screen screen,
    ) async {
      final Completer<void> late = Completer<void>();
      final _Server server = _Server()..holds.add(late);
      await _openSettings(tester, server, screen);
      server.calls.clear();
      await _tapRow(tester, NotificationKind.messages);
      expect(_shownOn(tester, NotificationKind.messages), isFalse, reason: 'at once');
      await _tapRow(tester, NotificationKind.messages);
      expect(_shownOn(tester, NotificationKind.messages), isTrue, reason: 'at once');
      await tester.pumpAndSettle();
      expect(server.calls, <String>['message off']);
      late.complete();
      await tester.pumpAndSettle();
      expect(server.calls, <String>['message off', 'message on']);
      expect(_offThere(server), isEmpty);
      expect(_shownOn(tester, NotificationKind.messages), isTrue);
      expect(find.textContaining('Not saved'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('a save that did not get through: the switch goes back and the page says so', (
      WidgetTester tester,
      _Screen screen,
    ) async {
      final _Server server = _Server()
        ..saveDown.add(api.NotificationKind.message)
        ..holdSave = Completer<void>();
      await _openSettings(tester, server, screen);
      await _tapRow(tester, NotificationKind.messages);
      expect(_shownOn(tester, NotificationKind.messages), isFalse, reason: 'at once');
      server.holdSave!.complete();
      await tester.pumpAndSettle();
      expect(_shownOn(tester, NotificationKind.messages), isTrue, reason: 'back');
      expect(containerOf(tester).read(notificationSwitchProvider(NotificationKind.messages)), isTrue);
      expect(find.text('Not saved: LCM did not answer. Try again.'), findsOneWidget);
      expect(_offThere(server), isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pump(toastMinimum);
      await tester.pumpAndSettle();
    });
  });
}

/// A server whose answer to "which are off?" waits for the test.
class _Held extends _Server {
  final Completer<List<api.NotificationKind>> answer = Completer<List<api.NotificationKind>>();

  @override
  Future<List<api.NotificationKind>?> kindsOff() {
    calls.add('off?');
    return answer.future;
  }
}
