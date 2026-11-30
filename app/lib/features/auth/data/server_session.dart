// Who is signed in, in the SERVER build: the answer comes from two places, in this order.
//   1. Keycloak says WHO the person is (core/backend/sign_in_gateway.dart).
//   2. Serverpod says what LCM knows about them: their profile, their college, and whether they finished the
//      onboarding wizard (SDD 6.1: "A first call creates a profile only for a verified college email").
// The demo build never reads this file's providers; it keeps using the accounts on the phone (session.dart).
//
// The steps the session can be in ([SignInStep]) are what the router and the sign-in screen read:
//   starting    the app just opened and is finding out who, if anyone, is signed in
//   signedOut   nobody is: the sign-in screen offers "Sign in" and "Create an account"
//   loading     Keycloak named someone; their LCM profile is being fetched
//   onboarding  they have a profile but have not finished the wizard: the router sends them to it (SDD 7.4)
//   ready       signed in and onboarded: the app opens
//   refused     Keycloak signed them in, but LCM will not make them a profile (not a verified school email)
//   unreachable Keycloak or Serverpod did not answer; the screen says so and offers Try again
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/sign_in_gateway.dart';
import '../../../core/demo/outcome.dart';
import 'account.dart';

/// What Serverpod answered when asked "who is this, to LCM?".
sealed class ProfileAnswer {
  const ProfileAnswer();
}

/// LCM has a profile for them. [onboarded] is false until the wizard's Done.
final class ProfileFound extends ProfileAnswer {
  const ProfileFound({required this.account, required this.onboarded, required this.collegeName});

  final Account account;
  final bool onboarded;

  /// The college LCM matched from the school email's ending ("Lander College for Men"), for the wizard's first
  /// screen, where the student confirms it.
  final String collegeName;
}

/// LCM will not make a profile for them. [reason] is one plain sentence saying why.
final class ProfileRefused extends ProfileAnswer {
  const ProfileRefused(this.reason);

  final String reason;
}

/// The question did not get through.
final class ProfileUnavailable extends ProfileAnswer {
  const ProfileUnavailable(this.failure);

  final Failed failure;
}

/// The two calls the session makes to Serverpod's Accounts module (SDD table T-api: getMe, completeOnboarding).
/// An interface, so the session's rules can be tested with a fake that needs no server.
abstract interface class ProfileService {
  /// The signed-in person's profile. [who] carries the names from Keycloak, which LCM's own table does not keep.
  Future<ProfileAnswer> me(SignedIn who);

  /// The wizard's Done: records the major and marks the profile onboarded, which unlocks listing and chat.
  Future<Outcome> completeOnboarding({required String major});
}

/// The app's one profile service. The server build's real one is handed in from main.dart; a test hands in a fake.
final Provider<ProfileService> profileServiceProvider = Provider<ProfileService>(
  (Ref ref) => throw StateError(
    'profileServiceProvider was not overridden. The server build passes the real one from main.dart; a test passes '
    'a fake.',
  ),
);

enum SignInStep { starting, signedOut, loading, onboarding, ready, refused, unreachable }

@immutable
class ServerSessionState {
  const ServerSessionState({required this.step, this.who, this.account, this.collegeName, this.message});

  static const ServerSessionState starting = ServerSessionState(step: SignInStep.starting);

  final SignInStep step;

  /// Who Keycloak says is signed in; null while nobody is.
  final SignedIn? who;

  /// Their LCM profile, once fetched (steps onboarding and ready).
  final Account? account;
  final String? collegeName;

  /// The sentence to show for [SignInStep.refused] and [SignInStep.unreachable].
  final String? message;

  /// True while somebody is signed in at Keycloak, whatever LCM thinks of them: "Sign out" is offered then.
  bool get hasSomebody => who != null;

  @override
  bool operator ==(Object other) =>
      other is ServerSessionState &&
      other.step == step &&
      other.who == who &&
      other.account == account &&
      other.collegeName == collegeName &&
      other.message == message;

  @override
  int get hashCode => Object.hash(step, who, account, collegeName, message);
}

class ServerSession extends Notifier<ServerSessionState> {
  StreamSubscription<SignedIn?>? _changes;

  /// Counts profile fetches, so an answer that arrives after a newer question (a sign-out in between) is dropped.
  int _asked = 0;

  @override
  ServerSessionState build() {
    ref.onDispose(() => unawaited(_changes?.cancel()));
    // Starting talks to Keycloak, which a provider may not wait for while it is being built: so just after.
    unawaited(Future<void>.microtask(_start));
    return ServerSessionState.starting;
  }

  SignInGateway get _gateway => ref.read(signInGatewayProvider);

  Future<void> _start() async {
    final SignedIn? who;
    try {
      who = await _gateway.start();
    } on SignInFailure catch (failure) {
      if (!ref.mounted) return;
      state = ServerSessionState(step: SignInStep.unreachable, message: failure.message);
      return;
    }
    if (!ref.mounted) return;
    await _became(who);
    if (!ref.mounted) return;
    // From here on Keycloak's own news (a sign-out in another tab, a session that ran out) moves the session.
    _changes ??= _gateway.changes.listen((SignedIn? next) {
      if (next != state.who) unawaited(_became(next));
    });
  }

  /// Keycloak now says [who] is signed in (null: nobody).
  Future<void> _became(SignedIn? who) async {
    if (who == null) {
      _asked += 1;
      state = const ServerSessionState(step: SignInStep.signedOut);
      return;
    }
    await _loadProfile(who);
  }

  Future<void> _loadProfile(SignedIn who) async {
    final int asking = _asked += 1;
    state = ServerSessionState(step: SignInStep.loading, who: who);
    final ProfileAnswer answer = await ref.read(profileServiceProvider).me(who);
    if (!ref.mounted || asking != _asked) return;
    state = switch (answer) {
      ProfileFound(:final Account account, :final bool onboarded, :final String collegeName) => ServerSessionState(
          step: onboarded ? SignInStep.ready : SignInStep.onboarding,
          who: who,
          account: account,
          collegeName: collegeName,
        ),
      ProfileRefused(:final String reason) => ServerSessionState(step: SignInStep.refused, who: who, message: reason),
      ProfileUnavailable(:final Failed failure) => ServerSessionState(
          step: SignInStep.unreachable,
          who: who,
          message: failure.sentence('Not signed in'),
        ),
    };
  }

  /// "Try again" on the sign-in screen after [SignInStep.unreachable].
  Future<void> retry() async {
    final SignedIn? who = state.who;
    if (who == null) {
      state = ServerSessionState.starting;
      await _start();
    } else {
      await _loadProfile(who);
    }
  }

  /// Opens Keycloak's login page, or its sign-up page. The browser leaves LCM; when it comes back the app starts
  /// again and finds the session. A failure to even open the page is shown on the sign-in screen.
  Future<void> signIn({bool createAccount = false, Uri? returnTo}) async {
    try {
      await _gateway.signIn(createAccount: createAccount, returnTo: returnTo);
    } on SignInFailure catch (failure) {
      if (!ref.mounted) return;
      state = ServerSessionState(step: SignInStep.unreachable, message: failure.message);
    }
  }

  /// Signs out here and at Keycloak. The router shows the sign-in screen at once.
  Future<void> signOut() async {
    _asked += 1;
    state = const ServerSessionState(step: SignInStep.signedOut);
    await _gateway.signOut();
  }

  /// The wizard's Done (SDD 7.4): tells Serverpod, and on success fetches the profile again, which now says
  /// onboarded, so the router opens Home. On anything else the wizard stays where it is and shows the outcome.
  Future<Outcome> finishOnboarding({required String major}) async {
    final SignedIn? who = state.who;
    if (who == null || state.step != SignInStep.onboarding) {
      return const NotAllowed('Sign in first.');
    }
    final Outcome outcome = await ref.read(profileServiceProvider).completeOnboarding(major: major);
    if (!ref.mounted || !outcome.succeeded) return outcome;
    final ServerSessionState before = state;
    await _loadProfile(who);
    if (!ref.mounted) return outcome;
    if (state.step == SignInStep.unreachable) {
      // The profile was saved but could not be read back: keep the student in the wizard with their answers, and
      // say it did not get through. Done can be pressed again; saving twice changes nothing.
      state = before;
      return const Failed(FailureReason.serviceDown);
    }
    return outcome;
  }
}

final NotifierProvider<ServerSession, ServerSessionState> serverSessionProvider =
    NotifierProvider<ServerSession, ServerSessionState>(ServerSession.new);
