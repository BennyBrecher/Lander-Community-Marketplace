// The SERVER build's side of the dashboards and the status page, against fakes: the routing rules (who reaches
// /dev, /staff and /status), the Account page's dashboard row, Home's "Browsing ... (read only)" banner, and "Sign
// in again". Run with the command in README.md; a plain `flutter test` does not compile these as the server build.
//
// The dashboards' own server is played by the demo build's in-memory stand-in (features/admin/data/
// demo_admin_api.dart), told who is asking: it follows the real server's rules, which is all these tests need.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/core/util/words.dart' show keepLastTwo;
import 'package:lcm/features/account/presentation/account_screen.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/admin/presentation/status_screen.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/majors.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';

import '../test/support/pump_app.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

/// Keycloak, also noting the address each sign-in was asked to come back to.
class _Gateway extends FakeGateway {
  _Gateway({super.remembered});

  final List<Uri?> returnedTo = <Uri?>[];

  @override
  Future<void> signIn({bool createAccount = false, Uri? returnTo}) {
    returnedTo.add(returnTo);
    return super.signIn(createAccount: createAccount, returnTo: returnTo);
  }
}

/// Serverpod's Accounts module for Sara, with the college she is browsing (a test switches it), or not answering.
class _Profiles implements ProfileService {
  _Profiles({this.viewing, this.down = false});

  String? viewing;
  bool down;
  int asked = 0;

  @override
  Future<ProfileAnswer> me(SignedIn who) async {
    asked += 1;
    if (down) return const ProfileUnavailable(Failed(FailureReason.serviceDown));
    rememberTenant(
      const Tenant(
        id: collegeId,
        name: collegeName,
        shortName: collegeName,
        emailDomains: <String>['student.touro.edu'],
      ),
    );
    return ProfileFound(
      account: saraAccount(major: 'Biology'),
      onboarded: true,
      collegeName: collegeName,
      viewingCollegeName: viewing,
    );
  }

  @override
  Future<Outcome> completeOnboarding({required String major}) async => const Succeeded();

  @override
  Future<Outcome> changeMajor(String major) async => const Succeeded();

  @override
  Future<List<Major>?> majors() async => null;
}

/// The listings, counting how often Home's were fetched.
class _Listings extends FakeListings {
  _Listings(super.up);

  int fetched = 0;

  @override
  Future<List<Listing>?> newest({required String tenantId}) {
    fetched += 1;
    return super.newest(tenantId: tenantId);
  }
}

/// The dashboards' server: the in-memory stand-in, answering for [who]. Like the real server, it moves the college
/// being browsed on the profile too, which is where the rest of the app reads it from.
class _Admin extends DemoAdminApi {
  _Admin(DemoCaller who, {this.profiles}) : super(clock: () => noon, caller: () => who);

  final _Profiles? profiles;
  final List<String?> browsed = <String?>[];

  @override
  Future<AdminAnswer<DemoCollegeStatus>> setViewingCollege(String? collegeId) {
    browsed.add(collegeId);
    profiles?.viewing = collegeId == null ? null : 'LCM Test Data College';
    return super.setViewingCollege(collegeId);
  }
}

const DemoCaller _asDeveloper = DemoCaller(role: AccountRole.developer, id: '12', username: 'sara_k');
const DemoCaller _asStaff = DemoCaller(role: AccountRole.collegeStaff, id: '12', username: 'sara_k');
const DemoCaller _asStudent = DemoCaller(role: AccountRole.student, id: '12', username: 'sara_k');

List<Override> _fakes({
  required FakeGateway gateway,
  required ProfileService profiles,
  required DemoAdminApi admin,
  FakeListings? listings,
}) => <Override>[
  signInGatewayProvider.overrideWithValue(gateway),
  profileServiceProvider.overrideWithValue(profiles),
  listingsApiProvider.overrideWithValue(listings ?? FakeListings()),
  chatApiProvider.overrideWithValue(FakeChat()),
  mealsApiProvider.overrideWithValue(NoMeals()),
  notificationsApiProvider.overrideWithValue(NoNotifications()),
  adminApiProvider.overrideWithValue(admin),
];

Future<void> _tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// Opens the page at [address] over the app, the way a tap would.
Future<void> _open(WidgetTester tester, String address) async {
  unawaited(containerOf(tester).read(appRouterProvider).push(address));
  await tester.pumpAndSettle();
}

/// Goes to [address] the way a typed address would.
Future<void> _goTo(WidgetTester tester, String address) async {
  containerOf(tester).read(appRouterProvider).go(address);
  await tester.pumpAndSettle();
}

/// The address of the page on top: the one pushed last, or the one gone to.
String _at(WidgetTester tester) {
  final RouteMatchList pages = containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration;
  final RouteMatchBase top = pages.last;
  return top is ImperativeRouteMatch ? top.matches.uri.toString() : pages.uri.toString();
}

/// Scrolls [page] until [target] is on the screen, clear of the header and the bottom edge.
Future<void> _scrollTo(WidgetTester tester, Finder target, Type page) async {
  final Finder scroll = find.descendant(of: find.byType(page), matching: find.byType(Scrollable)).first;
  await tester.scrollUntilVisible(target, 200, scrollable: scroll);
  await tester.pumpAndSettle();
  const double headerBottom = phoneSafeTop + 52 + 16;
  final double floor = phoneSize.height - phoneSafeBottom - 24;
  final Rect rect = tester.getRect(target);
  double nudge = 0;
  if (rect.bottom > floor) nudge = floor - rect.bottom - 24;
  if (rect.top < headerBottom) nudge = headerBottom - rect.top + 24;
  if (nudge != 0) {
    await tester.drag(scroll, Offset(0, nudge), warnIfMissed: false);
    await tester.pumpAndSettle();
  }
}

void main() {
  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  group('routing', () {
    testOnPhone('a signed-in student may type /dev or /staff: the page opens, says it is not theirs, and loads '
        'nothing', (WidgetTester tester) async {
      await pumpApp(
        tester,
        overrides: _fakes(
          gateway: FakeGateway(remembered: sara),
          profiles: _Profiles(),
          admin: _Admin(_asStudent),
        ),
      );
      expect(titlePill('Home'), findsOneWidget);

      await _goTo(tester, RoutePaths.dev);
      expect(_at(tester), RoutePaths.dev, reason: 'the router lets an onboarded student through');
      expect(find.byKey(const Key('dash-not-for-you')), findsOneWidget);
      expect(find.text("This page is for LCM's developers"), findsOneWidget);
      expect(find.byKey(const Key('dash-health')), findsNothing);
      expect(find.byKey(const Key('dash-sections')), findsNothing);

      await _goTo(tester, RoutePaths.staff);
      expect(find.text('This page is for college staff'), findsOneWidget);
      expect(find.byKey(const Key('dash-review')), findsNothing);

      await tester.tap(find.text('Back to Home'));
      await tester.pumpAndSettle();
      expect(_at(tester), RoutePaths.home);
      expect(titlePill('Home'), findsOneWidget);
    });

    testOnPhone('signed out, /dev leads to the sign-in screen, and /status opens all the same', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        overrides: _fakes(gateway: FakeGateway(), profiles: _Profiles(), admin: _Admin(DemoCaller.nobody)),
      );
      await _goTo(tester, RoutePaths.dev);
      expect(_at(tester), RoutePaths.login);
      expect(find.byType(DashboardScreen), findsNothing);

      // The quiet link on the sign-in screen.
      await _tapKey(tester, 'login-status');
      expect(_at(tester), RoutePaths.status);
      expect(find.byType(StatusScreen), findsOneWidget);
      expect(find.text('LCM is up'), findsOneWidget);
      expect(find.text('You can sign in now.'), findsOneWidget);
      // The real build's note about the passphrase never names one.
      expect(find.textContaining(demoStartPassphrase), findsNothing);
      await tester.tap(find.text('Go to sign in'));
      await tester.pumpAndSettle();
      expect(_at(tester), RoutePaths.login);
    });

    testOnPhone('when LCM cannot be reached, the sign-in card itself offers the status page, which opens in that '
        'state too', (WidgetTester tester) async {
      final _Profiles profiles = _Profiles(down: true);
      await pumpApp(
        tester,
        overrides: _fakes(
          gateway: FakeGateway(remembered: sara),
          profiles: profiles,
          admin: _Admin(DemoCaller.nobody),
        ),
      );
      expect(containerOf(tester).read(serverSessionProvider).step, SignInStep.unreachable);
      expect(find.byKey(const Key('login-retry')), findsOneWidget);
      await _tapKey(tester, 'login-status-card');
      expect(_at(tester), RoutePaths.status);
      expect(find.byType(StatusScreen), findsOneWidget);

      // LCM is back: leaving the status page tries the sign-in again, and the student lands in the app.
      profiles.down = false;
      await tester.tap(find.text('Go to sign in'));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(serverSessionProvider).step, SignInStep.ready);
      expect(titlePill('Home'), findsOneWidget);
    });

    testOnPhone('the status page with the database stopped: the two sentences, and a note that the passphrase is '
        'not kept (and no passphrase named)', (WidgetTester tester) async {
      DemoCaller who = _asDeveloper;
      DateTime clock = noon;
      final DemoAdminApi admin = DemoAdminApi(clock: () => clock, caller: () => who);
      // A developer stopped it earlier; now nobody is signed in.
      expect((await admin.stopDatabase(demoDatabaseName)).valueOrNull, 'stopping');
      clock = clock.add(demoStopTakes);
      who = DemoCaller.nobody;
      await pumpApp(
        tester,
        overrides: _fakes(gateway: FakeGateway(), profiles: _Profiles(), admin: admin),
      );
      await _tapKey(tester, 'login-status');
      expect(find.text('The database is not answering'), findsOneWidget);
      expect(find.text('Nobody can sign in or use LCM while it is off.'), findsOneWidget);
      expect(find.text('A developer can start it here with the start passphrase.'), findsOneWidget);
      await _scrollTo(tester, find.byKey(const Key('status-start')), StatusScreen);
      expect(find.text('It is sent once to start the database and is not kept on this device.'), findsOneWidget);
      expect(find.textContaining(demoStartPassphrase), findsNothing);
    });
  });

  group('the Account page', () {
    Future<void> openAccount(WidgetTester tester, DemoCaller who) async {
      await pumpApp(
        tester,
        overrides: _fakes(
          gateway: FakeGateway(remembered: sara),
          profiles: _Profiles(),
          admin: _Admin(who),
        ),
      );
      await _tapKey(tester, 'shell-account');
    }

    testOnPhone('a developer gets the "Developer dashboard" row, and it opens the dashboard', (
      WidgetTester tester,
    ) async {
      await openAccount(tester, _asDeveloper);
      await _scrollTo(tester, find.byKey(const Key('account-dashboard-dev')), AccountScreen);
      expect(find.text('Developer dashboard'), findsOneWidget);
      expect(find.byKey(const Key('account-dashboard-staff')), findsNothing);
      await _tapKey(tester, 'account-dashboard-dev');
      expect(_at(tester), RoutePaths.dev);
      expect(find.byKey(const Key('dash-health')), findsOneWidget);
      expect(find.byKey(const Key('dash-sections')), findsOneWidget);
      // Back returns to Account.
      await _tapKey(tester, 'page-back');
      expect(find.byType(AccountScreen), findsOneWidget);
    });

    testOnPhone('college staff get the "Staff dashboard" row: the review queue and their college\'s figures', (
      WidgetTester tester,
    ) async {
      await openAccount(tester, _asStaff);
      await _scrollTo(tester, find.byKey(const Key('account-dashboard-staff')), AccountScreen);
      expect(find.byKey(const Key('account-dashboard-dev')), findsNothing);
      await _tapKey(tester, 'account-dashboard-staff');
      expect(_at(tester), RoutePaths.staff);
      expect(find.byKey(const Key('dash-review')), findsOneWidget);
      expect(find.byKey(const Key('dash-health')), findsNothing);
    });

    testOnPhone('the real dashboards carry no "practice copy" strip, and the Test-data college page no practice '
        'sentence: those are the demo build\'s', (WidgetTester tester) async {
      await openAccount(tester, _asStaff);
      await _scrollTo(tester, find.byKey(const Key('account-dashboard-staff')), AccountScreen);
      await _tapKey(tester, 'account-dashboard-staff');
      expect(find.byKey(const Key('dash-review')), findsOneWidget);
      expect(find.byKey(const Key('dash-practice-strip')), findsNothing);
      expect(find.textContaining('Practice copy'), findsNothing);
      expect(find.byKey(const Key('dash-demo-practice'), skipOffstage: false), findsNothing);
    });

    testOnPhone('a student gets no dashboard row at all', (WidgetTester tester) async {
      await openAccount(tester, _asStudent);
      expect(find.byKey(const Key('account-dashboard'), skipOffstage: false), findsNothing);
      expect(find.text('Developer dashboard', skipOffstage: false), findsNothing);
      expect(find.text('Staff dashboard', skipOffstage: false), findsNothing);
    });

    testOnPhone('a developer whose sign-in lacks Keycloak\'s role still gets the row; the page says why it stays '
        'closed', (WidgetTester tester) async {
      await openAccount(
        tester,
        const DemoCaller(role: AccountRole.developer, id: '12', username: 'sara_k', tokenHasDeveloperRole: false),
      );
      await _scrollTo(tester, find.byKey(const Key('account-dashboard-dev')), AccountScreen);
      await _tapKey(tester, 'account-dashboard-dev');
      expect(find.textContaining("does not carry Keycloak's lcm-developer role"), findsOneWidget);
      expect(find.byKey(const Key('dash-health')), findsNothing);
    });
  });

  group('browsing another college', () {
    testOnPhone('Home shows one slim banner; "Back to my college" tells the server, then the profile and the '
        'listings are fetched again', (WidgetTester tester) async {
      final _Profiles profiles = _Profiles(viewing: 'LCM Test Data College');
      final _Listings listings = _Listings(<Listing>[lamp()]);
      final _Admin admin = _Admin(_asDeveloper, profiles: profiles);
      await pumpApp(
        tester,
        overrides: _fakes(
          gateway: FakeGateway(remembered: sara),
          profiles: profiles,
          admin: admin,
          listings: listings,
        ),
      );
      expect(find.byKey(const Key('home-browsing-banner')), findsOneWidget);
      expect(find.text('Browsing LCM Test Data College (read only)'), findsOneWidget);
      // Below the glass header and the search row, never under them.
      final double bannerTop = tester.getRect(find.byKey(const Key('home-browsing-banner'))).top;
      expect(bannerTop, greaterThanOrEqualTo(tester.getRect(find.byKey(const Key('home-search-field'))).bottom));
      final int fetchedBefore = listings.fetched;
      final int askedBefore = profiles.asked;

      await _tapKey(tester, 'home-browsing-back');
      expect(admin.browsed, <String?>[null]);
      expect(profiles.asked, askedBefore + 1, reason: 'the account was fetched again');
      expect(listings.fetched, greaterThan(fetchedBefore), reason: 'and so were the listings');
      expect(find.byKey(const Key('home-browsing-banner')), findsNothing);
      expect(containerOf(tester).read(serverSessionProvider).step, SignInStep.ready);
      expect(_at(tester), RoutePaths.home, reason: 'the student never left Home');
    });

    testOnPhone('nobody else ever sees the banner, and it takes no room', (WidgetTester tester) async {
      await pumpApp(
        tester,
        overrides: _fakes(
          gateway: FakeGateway(remembered: sara),
          profiles: _Profiles(),
          admin: _Admin(_asStudent),
          listings: FakeListings(<Listing>[lamp()]),
        ),
      );
      expect(find.byKey(const Key('home-browsing-banner')), findsNothing);
      expect(find.text('Desk lamp'), findsWidgets);
    });

    testOnPhone('starting to browse from the dashboard puts the banner on Home', (WidgetTester tester) async {
      final _Profiles profiles = _Profiles();
      final _Admin admin = _Admin(_asDeveloper, profiles: profiles);
      await pumpApp(
        tester,
        overrides: _fakes(
          gateway: FakeGateway(remembered: sara),
          profiles: profiles,
          admin: admin,
        ),
      );
      await admin.populateDemo();
      await _open(tester, RoutePaths.dev);
      await _tapKey(tester, 'dash-section-demo');
      await _scrollTo(tester, find.byKey(const Key('dash-demo-browse')), DashboardScreen);
      await _tapKey(tester, 'dash-demo-browse');
      await _tapKey(tester, 'dash-demo-browse-confirm');
      expect(admin.browsed, <String?>['demo']);
      expect(containerOf(tester).read(serverSessionProvider).viewingCollegeName, 'LCM Test Data College');

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await _goTo(tester, RoutePaths.home);
      expect(find.text('Browsing LCM Test Data College (read only)'), findsOneWidget);
    });
  });

  group('"Sign in again"', () {
    testOnPhone('an action that needs a fresh sign-in offers it; it signs out through the gateway and opens sign-in '
        'again, to come back to the dashboard', (WidgetTester tester) async {
      final _Gateway gateway = _Gateway(remembered: sara);
      final _Admin admin = _Admin(_asDeveloper)..signInIsStale = true;
      await pumpApp(
        tester,
        overrides: _fakes(gateway: gateway, profiles: _Profiles(), admin: admin),
      );
      await _open(tester, RoutePaths.dev);
      await _tapKey(tester, 'dash-section-aws');
      await _scrollTo(tester, find.byKey(const Key('dash-database-stop')), DashboardScreen);
      await _tapKey(tester, 'dash-database-stop');
      await tester.enterText(find.byKey(const Key('dash-stop-typed')), demoDatabaseName);
      await tester.pumpAndSettle();
      await _tapKey(tester, 'dash-stop-confirm');

      expect(find.text(keepLastTwo(freshSignInSentence)), findsOneWidget);
      expect(admin.databaseStatus, 'available', reason: 'nothing was stopped');
      await _tapKey(tester, 'dash-stop-sign-in-again');

      expect(gateway.calls, <String>['sign-out', 'sign-in']);
      // The address to come back to is the page the browser was on: the dashboard's.
      expect(gateway.returnedTo.single, Uri.base);
      // Nothing about it is left in the browser's storage afterwards.
      expect(containerOf(tester).read(sharedPreferencesProvider).getString(signInAgainKey), isNull);
      expect(containerOf(tester).read(serverSessionProvider).step, SignInStep.signedOut);
      expect(_at(tester), RoutePaths.login);
    });
  });
}
