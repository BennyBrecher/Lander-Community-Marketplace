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
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/backend/sign_in_gateway.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/storage/preferences.dart';
import 'account.dart';
import 'majors.dart';
import 'ratings.dart';

/// Where "Sign in again" (the dashboards' button) keeps the address to come back to, and when it was pressed, as
/// `milliseconds|address`. It has to outlive the page: in a browser, signing out leaves LCM for the sign-in
/// server and the app starts afresh on the way back. It is an address inside LCM, never a token or a password.
const String signInAgainKey = 'lcm.auth.sign_in_again';

/// How long that note counts. Older than this, it is forgotten: nobody is waiting for it any more.
const Duration signInAgainLife = Duration(minutes: 5);

/// Where the page a signed-out student asked for is kept while they sign in, as `milliseconds|address` (a link to
/// "/bookmarks", pasted before signing in). In a browser the sign-in leaves LCM for Keycloak and the app starts afresh
/// on the way back, so the router's own memory of it is gone; this note outlives that. It is an address inside LCM,
/// never a token or a password, and it is used once ([takeWantedPage]).
const String wantedPageKey = 'lcm.auth.wanted_page';

/// How long that note counts: long enough to make a new account at Keycloak and confirm its email. Older than this,
/// nobody is waiting for it any more.
const Duration wantedPageLife = Duration(minutes: 30);

/// True for an address that is a page of THIS app: a path starting with one "/", with no scheme ("https:") and no
/// other site's name in it. Anything else is never followed, whoever wrote it into the browser's storage.
bool isAddressInsideApp(String address) {
  if (!address.startsWith('/') || address.startsWith('//') || address.contains(r'\')) return false;
  final Uri? uri = Uri.tryParse(address);
  return uri != null && !uri.hasScheme && !uri.hasAuthority;
}

/// Keeps [address] as the page to open after the sign-in now starting ([wantedPageKey]).
void noteWantedPage(SharedPreferences prefs, String address, DateTime now) {
  if (!isAddressInsideApp(address)) return;
  prefs.setString(wantedPageKey, '${now.millisecondsSinceEpoch}|$address').ignore();
}

/// The page kept by [noteWantedPage], or null when there is none, it is too old, or it is not a page of this app. The
/// note is removed either way, so it is used once.
String? takeWantedPage(SharedPreferences prefs, DateTime now) {
  final String? note = prefs.getString(wantedPageKey);
  if (note == null) return null;
  prefs.remove(wantedPageKey).ignore();
  final int bar = note.indexOf('|');
  final int? written = bar < 0 ? null : int.tryParse(note.substring(0, bar));
  if (written == null) return null;
  if (now.difference(DateTime.fromMillisecondsSinceEpoch(written)).abs() > wantedPageLife) return null;
  final String address = note.substring(bar + 1);
  return isAddressInsideApp(address) ? address : null;
}

/// What Serverpod answered when asked "who is this, to LCM?".
sealed class ProfileAnswer {
  const ProfileAnswer();
}

/// LCM has a profile for them. [onboarded] is false until the wizard's Done.
final class ProfileFound extends ProfileAnswer {
  const ProfileFound({
    required this.account,
    required this.onboarded,
    required this.collegeName,
    this.viewingCollegeName,
    this.rating,
  });

  final Account account;
  final bool onboarded;

  /// The student's own rating as LCM counts it, or null while nobody has rated them. Every place that shows them
  /// shows this number (ratings.dart, [OwnServerRating]).
  final RatingSummary? rating;

  /// The college LCM matched from the school email's ending ("Lander College for Men"), for the wizard's first
  /// screen, where the student confirms it.
  final String collegeName;

  /// Set only while a developer browses another college instead of their own (the developer dashboard's demo
  /// college): the college whose listings the app is showing, read only.
  final String? viewingCollegeName;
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

/// The calls the app makes to Serverpod's Accounts module (SDD table T-api: getMe, completeOnboarding,
/// updateMyProfile, listMajors).
/// An interface, so the session's rules can be tested with a fake that needs no server.
abstract interface class ProfileService {
  /// The signed-in person's profile. [who] carries the names from Keycloak, which LCM's own table does not keep.
  Future<ProfileAnswer> me(SignedIn who);

  /// The wizard's Done: records the major and marks the profile onboarded, which unlocks listing and chat.
  Future<Outcome> completeOnboarding({required String major});

  /// Changes the student's major after the wizard (Account's "Change").
  Future<Outcome> changeMajor(String major);

  /// Every major in order, retired ones included. Null: the request did not get through (major_providers.dart keeps
  /// the list it has).
  Future<List<Major>?> majors();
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
  const ServerSessionState({
    required this.step,
    this.who,
    this.account,
    this.collegeName,
    this.viewingCollegeName,
    this.message,
  });

  static const ServerSessionState starting = ServerSessionState(step: SignInStep.starting);

  final SignInStep step;

  /// Who Keycloak says is signed in; null while nobody is.
  final SignedIn? who;

  /// Their LCM profile, once fetched (steps onboarding and ready).
  final Account? account;
  final String? collegeName;

  /// The college a developer is browsing instead of their own, or null (everyone else, always).
  final String? viewingCollegeName;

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
      other.viewingCollegeName == viewingCollegeName &&
      other.message == message;

  @override
  int get hashCode => Object.hash(step, who, account, collegeName, viewingCollegeName, message);
}

class ServerSession extends Notifier<ServerSessionState> {
  StreamSubscription<SignedIn?>? _changes;

  /// Counts profile fetches, so an answer that arrives after a newer question (a sign-out in between) is dropped.
  int _asked = 0;

  /// Counts the quiet fetches ([refreshProfile]) and the changes of the major, so an answer read before a change does
  /// not bring the old major back.
  int _refreshed = 0;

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
    // The second half of "Sign in again" in a browser: the app has just come back from signing out, and the note
    // left before leaving says to open the sign-in page at once ([signInAgain]).
    if (who == null && _signInAgainNote(take: false) != null) await signIn();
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
    _hearRating(answer);
    state = switch (answer) {
      ProfileFound(
        :final Account account,
        :final bool onboarded,
        :final String collegeName,
        :final String? viewingCollegeName,
      ) =>
        ServerSessionState(
          // College staff never see the students' wizard: the server marks theirs done when they accept the
          // invitation, and the app does not wait for that mark either.
          step: onboarded || account.role.usesDashboardOnly ? SignInStep.ready : SignInStep.onboarding,
          who: who,
          account: account,
          collegeName: collegeName,
          viewingCollegeName: viewingCollegeName,
        ),
      ProfileRefused(:final String reason) => ServerSessionState(step: SignInStep.refused, who: who, message: reason),
      ProfileUnavailable(:final Failed failure) => ServerSessionState(
          step: SignInStep.unreachable,
          who: who,
          message: failure.sentence('Not signed in'),
        ),
    };
  }

  /// Notes the student's own rating the profile carried, so every place that shows them shows it.
  void _hearRating(ProfileAnswer answer) {
    if (answer case ProfileFound(:final Account account, :final RatingSummary? rating)) {
      ref.read(ownServerRatingProvider.notifier).heard(account.id, rating);
    }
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

  /// Fetches the signed-in student's profile again WITHOUT leaving the page they are on: the step stays "ready"
  /// while the answer is on its way, so the router moves nothing. Used after something about the profile changed
  /// on the server (a developer started or stopped browsing another college). An answer that is not a profile
  /// (the request did not get through) changes nothing.
  Future<void> refreshProfile() async {
    final SignedIn? who = state.who;
    if (who == null || state.step != SignInStep.ready) return;
    final int asking = _asked;
    final int refresh = ++_refreshed;
    final ProfileAnswer answer = await ref.read(profileServiceProvider).me(who);
    // A sign-out or another fetch in the meantime makes this answer stale.
    if (!ref.mounted || asking != _asked || refresh != _refreshed || state.step != SignInStep.ready) return;
    _hearRating(answer);
    if (answer case ProfileFound(
      :final Account account,
      onboarded: true,
      :final String collegeName,
      :final String? viewingCollegeName,
    )) {
      state = ServerSessionState(
        step: SignInStep.ready,
        who: who,
        account: account,
        collegeName: collegeName,
        viewingCollegeName: viewingCollegeName,
      );
    }
  }

  /// Account's "Change": saves [major] on the server, and shows it at once.
  Future<Outcome> changeMajor(String major) async {
    final SignedIn? who = state.who;
    if (who == null || state.step != SignInStep.ready) return const NotAllowed('Sign in first.');
    final int asking = _asked;
    final Outcome outcome = await ref.read(profileServiceProvider).changeMajor(major);
    if (!ref.mounted || !outcome.succeeded || asking != _asked || state.step != SignInStep.ready) return outcome;
    _refreshed += 1;
    state = ServerSessionState(
      step: SignInStep.ready,
      who: who,
      account: state.account?.withMajor(major),
      collegeName: state.collegeName,
      viewingCollegeName: state.viewingCollegeName,
    );
    return outcome;
  }

  /// Opens Keycloak's login page, or its sign-up page. The browser leaves LCM; when it comes back the app starts
  /// again and finds the session. A failure to even open the page is shown on the sign-in screen.
  ///
  /// With no [returnTo], a fresh "Sign in again" note decides where to come back to; otherwise it is the page the
  /// browser is on.
  Future<void> signIn({bool createAccount = false, Uri? returnTo}) async {
    try {
      await _gateway.signIn(createAccount: createAccount, returnTo: returnTo ?? _signInAgainNote(take: true));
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

  /// "Sign in again": signs out, then opens the sign-in page, and comes back to [returnTo]. The dashboards offer it
  /// when the server asks for a password typed in the last few minutes (stopping the database, deleting a student).
  /// Signing out first is what makes Keycloak ask for the password instead of waving the browser through.
  ///
  /// In a browser the sign-out makes the whole page leave LCM, so nothing after it in this method runs. The note
  /// written first survives that: when the app starts again, signed out, [_start] finds it and opens the sign-in
  /// page. Anywhere the app keeps running (a phone app, a test), this method carries straight on.
  Future<void> signInAgain({required Uri returnTo}) async {
    final SharedPreferences prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(signInAgainKey, '${DateTime.now().millisecondsSinceEpoch}|$returnTo');
    await signOut();
    if (!kIsWeb && ref.mounted) await signIn();
  }

  /// The address a fresh "Sign in again" note names, or null when there is none (or it is too old to count). [take]
  /// removes the note, so it is used once.
  Uri? _signInAgainNote({required bool take}) {
    final SharedPreferences prefs = ref.read(sharedPreferencesProvider);
    final String? note = prefs.getString(signInAgainKey);
    if (note == null) return null;
    final int bar = note.indexOf('|');
    final int? written = bar < 0 ? null : int.tryParse(note.substring(0, bar));
    final bool fresh =
        written != null &&
        DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(written)).abs() <= signInAgainLife;
    if (take || !fresh) unawaited(prefs.remove(signInAgainKey));
    return fresh ? Uri.tryParse(note.substring(bar + 1)) : null;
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
