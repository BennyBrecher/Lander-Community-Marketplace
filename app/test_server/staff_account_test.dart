// College staff in the SERVER build (the owner's decision of 2026-12-20: staff join only by a developer's invitation,
// "and when the staff accepts they get to see the staff view"). A staff account lands on the staff dashboard at once,
// never sees the wizard or the student app, and leaves by Settings or Sign out. An invitation that is expired,
// withdrawn or used is refused on the sign-in screen, with Sign out. And the developer's College staff section is
// there in this build too. Run with the command in README.md; the dashboards' server is played by the demo build's
// in-memory stand-in, told who is asking, as in dashboard_test.dart.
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
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/majors.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm/features/settings/presentation/settings_screen.dart';

import '../test/support/pump_app.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

/// The person an invitation made: their sign-in at Keycloak.
const SignedIn _avery = SignedIn(
  subject: '9a1e',
  email: 'avery@example.edu',
  emailVerified: true,
  username: 'avery@example.edu',
  firstName: 'Avery',
  lastName: 'Test',
);

/// Serverpod's Accounts module for an invited staff member: a college_staff profile. [onboarded] false plays a
/// profile that came without the wizard's mark: the app must not send staff into the wizard even then.
class _StaffProfiles implements ProfileService {
  _StaffProfiles({this.onboarded = true});

  final bool onboarded;

  @override
  Future<ProfileAnswer> me(SignedIn who) async {
    rememberTenant(
      const Tenant(id: collegeId, name: collegeName, shortName: collegeName, emailDomains: <String>['example.edu']),
    );
    return ProfileFound(
      account: const Account(
        id: '77',
        username: 'avery',
        tenantId: collegeId,
        email: 'avery@example.edu',
        major: '',
        name: 'Avery Test',
        role: AccountRole.collegeStaff,
      ),
      onboarded: onboarded,
      collegeName: collegeName,
    );
  }

  @override
  Future<Outcome> completeOnboarding({required String major}) async => throw StateError('staff never onboard');

  @override
  Future<Outcome> changeMajor(String major) async => throw StateError('staff have no major');

  @override
  Future<List<Major>?> majors() async => throw StateError('staff have no major');
}

const DemoCaller _asStaff = DemoCaller(role: AccountRole.collegeStaff, id: '77', username: 'avery');
const DemoCaller _asDeveloper = DemoCaller(role: AccountRole.developer, id: '12', username: 'sara_k');

List<Override> _fakes({required FakeGateway gateway, required ProfileService profiles, required DemoCaller who}) =>
    <Override>[
      signInGatewayProvider.overrideWithValue(gateway),
      profileServiceProvider.overrideWithValue(profiles),
      listingsApiProvider.overrideWithValue(FakeListings()),
      chatApiProvider.overrideWithValue(FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
      adminApiProvider.overrideWithValue(DemoAdminApi(clock: () => noon, caller: () => who)),
    ];

Future<void> _tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Future<void> _goTo(WidgetTester tester, String address) async {
  containerOf(tester).read(appRouterProvider).go(address);
  await tester.pumpAndSettle();
}

/// The address of the page on top.
String _at(WidgetTester tester) {
  final RouteMatchList pages = containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration;
  final RouteMatchBase top = pages.last;
  return top is ImperativeRouteMatch ? top.matches.uri.toString() : pages.uri.toString();
}

/// Makes the pretend screen a laptop's browser window.
Future<void> _laptop(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.padding = FakeViewPadding.zero;
  tester.view.viewPadding = FakeViewPadding.zero;
  await tester.pumpAndSettle();
}

void main() {
  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  group('a staff account', () {
    testOnPhone('lands on the staff dashboard at once: no wizard, no student tabs, labelled college staff', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        overrides: _fakes(gateway: FakeGateway(remembered: _avery), profiles: _StaffProfiles(), who: _asStaff),
      );
      expect(_at(tester), RoutePaths.staff);
      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(titlePill('Staff dashboard'), findsOneWidget);
      expect(find.byKey(const Key('dash-review')), findsOneWidget);
      expect(find.text('College staff · Lander College'), findsOneWidget);
      // None of the student app.
      expect(find.byKey(const Key('shell-tab-bar')), findsNothing);
      expect(find.byKey(const Key('shell-account')), findsNothing);
      expect(find.textContaining('STEP 1 OF'), findsNothing);
      expect(find.textContaining('Verified'), findsNothing);
      // Nothing to go back to: Settings instead, and Sign out at the foot.
      expect(find.byKey(const Key('page-back')), findsNothing);
      expect(find.byKey(const Key('dash-settings')), findsOneWidget);
      expect(find.byKey(const Key('admin-sign-out'), skipOffstage: false), findsOneWidget);
      expect(containerOf(tester).read(serverSessionProvider).step, SignInStep.ready);
    });

    testOnPhone('even a profile without the wizard\'s mark never sees the wizard', (WidgetTester tester) async {
      await pumpApp(
        tester,
        overrides: _fakes(
          gateway: FakeGateway(remembered: _avery),
          profiles: _StaffProfiles(onboarded: false),
          who: _asStaff,
        ),
      );
      expect(containerOf(tester).read(serverSessionProvider).step, SignInStep.ready);
      expect(_at(tester), RoutePaths.staff);
      expect(find.textContaining('STEP 1 OF'), findsNothing);
    });

    testOnPhone('a pasted student address goes to the staff dashboard; Settings opens and leads back', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        overrides: _fakes(gateway: FakeGateway(remembered: _avery), profiles: _StaffProfiles(), who: _asStaff),
      );
      for (final String page in <String>[
        RoutePaths.home,
        RoutePaths.account,
        RoutePaths.chats,
        RoutePaths.bookmarks,
        RoutePaths.postListing,
        RoutePaths.dev,
        RoutePaths.onboarding('college'),
      ]) {
        await _goTo(tester, page);
        expect(_at(tester), RoutePaths.staff, reason: page);
        expect(find.byKey(const Key('dash-review')), findsOneWidget, reason: page);
      }
      await _tapKey(tester, 'dash-settings');
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.byKey(const Key('shell-tab-bar')), findsNothing);
    });

    testOnPhone('signs out from the dashboard, after the question', (WidgetTester tester) async {
      final FakeGateway gateway = FakeGateway(remembered: _avery);
      await pumpApp(tester, overrides: _fakes(gateway: gateway, profiles: _StaffProfiles(), who: _asStaff));
      final Finder out = find.byKey(const Key('admin-sign-out'));
      await tester.scrollUntilVisible(
        out,
        200,
        scrollable: find.descendant(of: find.byType(DashboardScreen), matching: find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      await _tapKey(tester, 'admin-sign-out');
      expect(find.text('Sign out of LCM?'), findsOneWidget);
      await _tapKey(tester, 'sign-out-confirm');
      expect(gateway.calls, <String>['sign-out']);
      expect(_at(tester), RoutePaths.login);
    });

    testWidgets('in a laptop window: the rail offers Settings and Sign out, not "Back to LCM"', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        overrides: _fakes(gateway: FakeGateway(remembered: _avery), profiles: _StaffProfiles(), who: _asStaff),
      );
      await _laptop(tester);
      expect(_at(tester), RoutePaths.staff);
      expect(find.byKey(const Key('dash-nav-review')), findsOneWidget);
      expect(find.byKey(const Key('dash-nav-staff')), findsNothing);
      expect(find.byKey(const Key('page-back')), findsNothing);
      expect(find.byKey(const Key('dash-settings')), findsOneWidget);
      await _tapKey(tester, 'admin-sign-out');
      expect(find.text('Sign out of LCM?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  });

  group('an invitation refused at the first sign-in', () {
    for (final String sentence in <String>[
      'This invitation has expired. Ask a developer to send it again.',
      'This invitation was withdrawn.',
      'This invitation was already used.',
    ]) {
      testOnPhone('"$sentence" shows on the sign-in screen, with Sign out', (WidgetTester tester) async {
        final FakeGateway gateway = FakeGateway(remembered: _avery);
        await pumpApp(
          tester,
          overrides: _fakes(gateway: gateway, profiles: FakeProfiles(refusal: sentence), who: DemoCaller.nobody),
        );
        expect(_at(tester), RoutePaths.login);
        expect(find.text(sentence), findsOneWidget);
        // The card is about the invitation, not about students: no "Students and alumni only." (2026-12-20).
        expect(find.text('Students and alumni only.'), findsNothing);
        expect(find.text('Signed in as avery@example.edu'), findsOneWidget);
        await _tapKey(tester, 'login-sign-out');
        expect(gateway.calls, <String>['sign-out']);
        expect(find.byKey(const Key('login-submit')), findsOneWidget);
      });
    }
  });

  group('a developer', () {
    testOnPhone('is a student as before, and finds the College staff section on the developer dashboard', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        overrides: _fakes(gateway: FakeGateway(remembered: sara), profiles: FakeProfiles(), who: _asDeveloper),
      );
      expect(titlePill('Home'), findsOneWidget);
      unawaited(containerOf(tester).read(appRouterProvider).push(RoutePaths.dev));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('page-back')), findsOneWidget);
      await tester.tap(find.byKey(const Key('dash-section-staff')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dash-staff')), findsOneWidget);
      expect(find.text('Jordan Example'), findsOneWidget);
      // The Rules page has the staff rule.
      await tester.drag(
        find.descendant(of: find.byType(DashboardScreen), matching: find.byType(Scrollable)).first,
        const Offset(0, 20000),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dash-section-rules')));
      await tester.pumpAndSettle();
      expect(find.text('How long a staff invitation lasts', skipOffstage: false), findsOneWidget);
    });

    testOnPhone('opening the staff dashboard still has Back, not Sign out', (WidgetTester tester) async {
      await pumpApp(
        tester,
        overrides: _fakes(gateway: FakeGateway(remembered: sara), profiles: FakeProfiles(), who: _asDeveloper),
      );
      unawaited(containerOf(tester).read(appRouterProvider).push(RoutePaths.staff));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('page-back')), findsOneWidget);
      expect(find.byKey(const Key('dash-settings')), findsNothing);
      expect(find.byKey(const Key('admin-sign-out'), skipOffstage: false), findsNothing);
    });
  });
}
