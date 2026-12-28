// The server build's sign-in session (features/auth/data/server_session.dart), with a fake Keycloak and a fake
// Serverpod: each step it can land on, and what moves it.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/majors.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

const SignedIn _sara = SignedIn(
  subject: '7d0c',
  email: 'sara@student.touro.edu',
  emailVerified: true,
  username: 'sara_k',
  firstName: 'Sara',
  lastName: 'Klein',
);

const Account _saraAccount = Account(
  id: '12',
  username: 'sara_k',
  tenantId: 'college-1',
  email: 'sara@student.touro.edu',
  major: '',
  name: 'Sara Klein',
);

/// Keycloak, as far as the session can tell.
class _FakeGateway implements SignInGateway {
  _FakeGateway({this.remembered, this.startFails = false});

  /// Who the browser remembers as signed in when the app opens.
  SignedIn? remembered;
  bool startFails;
  final StreamController<SignedIn?> _news = StreamController<SignedIn?>.broadcast();
  final List<String> calls = <String>[];

  /// Keycloak's own news after start: a sign-out in another tab, a session that ran out.
  void tell(SignedIn? who) => _news.add(who);

  @override
  Future<SignedIn?> start() async {
    calls.add('start');
    if (startFails) throw const SignInFailure("LCM can't reach its sign-in server from this network.");
    return remembered;
  }

  @override
  Stream<SignedIn?> get changes => _news.stream;

  /// The address each sign-in was asked to come back to (null: the page the browser is on).
  final List<Uri?> returnedTo = <Uri?>[];

  @override
  Future<void> signIn({bool createAccount = false, Uri? returnTo}) async {
    calls.add(createAccount ? 'sign-up' : 'sign-in');
    returnedTo.add(returnTo);
  }

  @override
  Future<void> signOut() async {
    calls.add('sign-out');
    remembered = null;
  }

  @override
  Future<String?> accessToken({bool forceRenew = false}) async => remembered == null ? null : 'token';
}

/// Serverpod's Accounts module, as far as the session can tell.
class _FakeProfiles implements ProfileService {
  _FakeProfiles(this.answer);

  ProfileAnswer answer;
  Outcome onboardingOutcome = const Succeeded();
  final List<String> sentMajors = <String>[];
  int asked = 0;

  @override
  Future<ProfileAnswer> me(SignedIn who) async {
    asked += 1;
    return answer;
  }

  @override
  Future<Outcome> completeOnboarding({required String major}) async {
    sentMajors.add(major);
    if (onboardingOutcome.succeeded) {
      answer = const ProfileFound(account: _saraAccount, onboarded: true, collegeName: 'Lander College for Men');
    }
    return onboardingOutcome;
  }

  @override
  Future<Outcome> changeMajor(String major) async => const Succeeded();

  @override
  Future<List<Major>?> majors() async => null;
}

/// The pretend browser storage of the test that is running. The session keeps one note in it: where to come back to
/// after "Sign in again".
late SharedPreferences _prefs;

ProviderContainer _container(_FakeGateway gateway, _FakeProfiles profiles) {
  final ProviderContainer container = ProviderContainer(
    overrides: [
      signInGatewayProvider.overrideWithValue(gateway),
      profileServiceProvider.overrideWithValue(profiles),
      sharedPreferencesProvider.overrideWithValue(_prefs),
    ],
  );
  addTearDown(container.dispose);
  // Keep the session alive for the whole test, as the router does in the app.
  container.listen(serverSessionProvider, (_, _) {});
  return container;
}

/// Lets everything already queued (the start, the profile fetch) run.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    _prefs = await SharedPreferences.getInstance();
  });

  const ProfileFound found =
      ProfileFound(account: _saraAccount, onboarded: true, collegeName: 'Lander College for Men');
  const ProfileFound notOnboarded =
      ProfileFound(account: _saraAccount, onboarded: false, collegeName: 'Lander College for Men');

  test('it starts by finding out, and nobody remembered means signed out', () async {
    final ProviderContainer c = _container(_FakeGateway(), _FakeProfiles(found));
    expect(c.read(serverSessionProvider).step, SignInStep.starting);
    await _settle();
    expect(c.read(serverSessionProvider).step, SignInStep.signedOut);
    expect(c.read(serverSessionProvider).account, isNull);
  });

  test('a remembered, onboarded student is ready, with their LCM profile', () async {
    final _FakeProfiles profiles = _FakeProfiles(found);
    final ProviderContainer c = _container(_FakeGateway(remembered: _sara), profiles);
    await _settle();
    final ServerSessionState state = c.read(serverSessionProvider);
    expect(state.step, SignInStep.ready);
    expect(state.account, _saraAccount);
    expect(state.who, _sara);
    expect(profiles.asked, 1);
  });

  test('a student who has not finished the wizard is onboarding; Done makes them ready', () async {
    final _FakeProfiles profiles = _FakeProfiles(notOnboarded);
    final ProviderContainer c = _container(_FakeGateway(remembered: _sara), profiles);
    await _settle();
    expect(c.read(serverSessionProvider).step, SignInStep.onboarding);
    expect(c.read(serverSessionProvider).collegeName, 'Lander College for Men');

    final Outcome done = await c.read(serverSessionProvider.notifier).finishOnboarding(major: 'Biology');
    expect(done, isA<Succeeded>());
    expect(profiles.sentMajors, <String>['Biology']);
    expect(c.read(serverSessionProvider).step, SignInStep.ready);
  });

  test('Done that does not get through leaves them in the wizard, to try again', () async {
    final _FakeProfiles profiles = _FakeProfiles(notOnboarded)..onboardingOutcome = const Failed(FailureReason.noConnection);
    final ProviderContainer c = _container(_FakeGateway(remembered: _sara), profiles);
    await _settle();
    final Outcome failed = await c.read(serverSessionProvider.notifier).finishOnboarding(major: 'Biology');
    expect(failed, isA<Failed>());
    expect(c.read(serverSessionProvider).step, SignInStep.onboarding);

    profiles.onboardingOutcome = const Succeeded();
    expect(await c.read(serverSessionProvider.notifier).finishOnboarding(major: 'Biology'), isA<Succeeded>());
    expect(c.read(serverSessionProvider).step, SignInStep.ready);
  });

  test('Done is refused when nobody is onboarding', () async {
    final ProviderContainer c = _container(_FakeGateway(), _FakeProfiles(found));
    await _settle();
    expect(await c.read(serverSessionProvider.notifier).finishOnboarding(major: 'Biology'), isA<NotAllowed>());
  });

  test('an email LCM does not serve is refused with the reason, and can sign out', () async {
    final _FakeGateway gateway = _FakeGateway(remembered: _sara);
    final ProviderContainer c = _container(
      gateway,
      _FakeProfiles(const ProfileRefused('LCM is for school emails ending in @student.touro.edu.')),
    );
    await _settle();
    final ServerSessionState state = c.read(serverSessionProvider);
    expect(state.step, SignInStep.refused);
    expect(state.message, 'LCM is for school emails ending in @student.touro.edu.');
    expect(state.account, isNull);
    expect(state.hasSomebody, isTrue);

    await c.read(serverSessionProvider.notifier).signOut();
    expect(c.read(serverSessionProvider).step, SignInStep.signedOut);
    expect(gateway.calls, contains('sign-out'));
  });

  test('Serverpod not answering is "unreachable"; Try again fetches the profile again', () async {
    final _FakeProfiles profiles = _FakeProfiles(const ProfileUnavailable(Failed(FailureReason.noConnection)));
    final ProviderContainer c = _container(_FakeGateway(remembered: _sara), profiles);
    await _settle();
    expect(c.read(serverSessionProvider).step, SignInStep.unreachable);
    expect(c.read(serverSessionProvider).message, contains("LCM can't reach its server from this network"));

    profiles.answer = found;
    await c.read(serverSessionProvider.notifier).retry();
    expect(c.read(serverSessionProvider).step, SignInStep.ready);
    expect(profiles.asked, 2);
  });

  test('Keycloak not answering is "unreachable"; Try again starts over', () async {
    final _FakeGateway gateway = _FakeGateway(remembered: _sara, startFails: true);
    final ProviderContainer c = _container(gateway, _FakeProfiles(found));
    await _settle();
    expect(c.read(serverSessionProvider).step, SignInStep.unreachable);
    expect(c.read(serverSessionProvider).hasSomebody, isFalse);

    gateway.startFails = false;
    await c.read(serverSessionProvider.notifier).retry();
    expect(c.read(serverSessionProvider).step, SignInStep.ready);
  });

  test('"Sign in" and "Create an account" open Keycloak\'s pages', () async {
    final _FakeGateway gateway = _FakeGateway();
    final ProviderContainer c = _container(gateway, _FakeProfiles(found));
    await _settle();
    await c.read(serverSessionProvider.notifier).signIn();
    await c.read(serverSessionProvider.notifier).signIn(createAccount: true);
    expect(gateway.calls.sublist(1), <String>['sign-in', 'sign-up']);
  });

  test("Keycloak's own news moves the session: a session that ended signs the student out here", () async {
    final _FakeGateway gateway = _FakeGateway(remembered: _sara);
    final ProviderContainer c = _container(gateway, _FakeProfiles(found));
    await _settle();
    expect(c.read(serverSessionProvider).step, SignInStep.ready);

    gateway.tell(null);
    await _settle();
    expect(c.read(serverSessionProvider).step, SignInStep.signedOut);

    gateway.tell(_sara);
    await _settle();
    expect(c.read(serverSessionProvider).step, SignInStep.ready);
  });

  // ─── The dashboards' additions: browsing another college, and "Sign in again" ──────────────────────────────────

  test('refreshProfile takes the new profile without ever leaving "ready" (so the router moves nothing)', () async {
    final _FakeProfiles profiles = _FakeProfiles(found);
    final ProviderContainer c = _container(_FakeGateway(remembered: _sara), profiles);
    await _settle();
    expect(c.read(serverSessionProvider).viewingCollegeName, isNull);

    final List<SignInStep> steps = <SignInStep>[];
    c.listen(serverSessionProvider, (_, ServerSessionState s) => steps.add(s.step));
    // A developer started browsing the test-data college: the server's profile now names it.
    profiles.answer = const ProfileFound(
      account: _saraAccount,
      onboarded: true,
      collegeName: 'Lander College for Men',
      viewingCollegeName: 'LCM Test Data College',
    );
    await c.read(serverSessionProvider.notifier).refreshProfile();
    expect(c.read(serverSessionProvider).viewingCollegeName, 'LCM Test Data College');
    expect(steps, <SignInStep>[SignInStep.ready], reason: 'never "loading" in between');

    // An answer that is not a profile (the request did not get through) changes nothing.
    profiles.answer = const ProfileUnavailable(Failed(FailureReason.noConnection));
    await c.read(serverSessionProvider.notifier).refreshProfile();
    expect(c.read(serverSessionProvider).step, SignInStep.ready);
    expect(c.read(serverSessionProvider).viewingCollegeName, 'LCM Test Data College');
  });

  test('"Sign in again" signs out, then opens the sign-in page with the address to come back to', () async {
    final _FakeGateway gateway = _FakeGateway(remembered: _sara);
    final ProviderContainer c = _container(gateway, _FakeProfiles(found));
    await _settle();
    final Uri dashboard = Uri.parse('https://lcm.test/#/dev');

    await c.read(serverSessionProvider.notifier).signInAgain(returnTo: dashboard);
    expect(gateway.calls.sublist(1), <String>['sign-out', 'sign-in']);
    expect(gateway.returnedTo.single, dashboard);
    expect(c.read(serverSessionProvider).step, SignInStep.signedOut);
    // The note is used once: a later plain sign-in comes back to the page the browser is on.
    expect(_prefs.getString(signInAgainKey), isNull);
    await c.read(serverSessionProvider.notifier).signIn();
    expect(gateway.returnedTo.last, isNull);
  });

  test('a browser that comes back signed out with a fresh "Sign in again" note opens the sign-in page at once', () async {
    // What a browser leaves behind: the note written before the page left to sign out.
    await _prefs.setString(signInAgainKey, '${DateTime.now().millisecondsSinceEpoch}|https://lcm.test/#/dev');
    final _FakeGateway gateway = _FakeGateway();
    _container(gateway, _FakeProfiles(found));
    await _settle();
    expect(gateway.calls, <String>['start', 'sign-in']);
    expect(gateway.returnedTo.single, Uri.parse('https://lcm.test/#/dev'));
    expect(_prefs.getString(signInAgainKey), isNull);
  });

  test('an old "Sign in again" note is forgotten: nobody is sent to the sign-in page by surprise', () async {
    final int longAgo = DateTime.now().subtract(signInAgainLife * 3).millisecondsSinceEpoch;
    await _prefs.setString(signInAgainKey, '$longAgo|https://lcm.test/#/dev');
    final _FakeGateway gateway = _FakeGateway();
    final ProviderContainer c = _container(gateway, _FakeProfiles(found));
    await _settle();
    expect(gateway.calls, <String>['start']);
    expect(c.read(serverSessionProvider).step, SignInStep.signedOut);
    expect(_prefs.getString(signInAgainKey), isNull);
  });

  test('someone already signed in is not sent to sign in again by a leftover note', () async {
    await _prefs.setString(signInAgainKey, '${DateTime.now().millisecondsSinceEpoch}|https://lcm.test/#/dev');
    final _FakeGateway gateway = _FakeGateway(remembered: _sara);
    final ProviderContainer c = _container(gateway, _FakeProfiles(found));
    await _settle();
    expect(gateway.calls, <String>['start']);
    expect(c.read(serverSessionProvider).step, SignInStep.ready);
  });
}
