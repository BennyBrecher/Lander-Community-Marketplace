// Who is signed in: an account id, remembered on the phone so the app opens signed in next time.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/app_info.dart';
import '../../../core/backend/backend.dart';
import '../../../core/storage/preferences.dart';
import 'account.dart';
import 'accounts_repository.dart';
import 'demo_major_store.dart';
import 'major_providers.dart';
import 'majors.dart';
import 'people.dart';
import 'server_session.dart';

/// The storage key the signed-in account's id is saved under. Only this file reads or writes it.
const String sessionKey = 'lcm.auth.session';

/// Where the email-only sign-in of the first prototype kept its address. That sign-in is gone; the key is removed
/// the first time this build opens, so no stale address is left on the phone.
const String retiredEmailKey = 'lcm.auth.email';

/// The signed-in account's id, or null when nobody is signed in. (currentAccountProvider below turns the id into
/// the account itself.)
///
/// A Notifier is Riverpod's "a value plus the methods allowed to change it" class: screens call
/// `ref.read(sessionProvider.notifier).signIn(...)`, and everything that watches `sessionProvider` updates.
class SessionNotifier extends Notifier<String?> {
  @override
  String? build() {
    final SharedPreferences prefs = ref.watch(sharedPreferencesProvider);
    if (prefs.containsKey(retiredEmailKey)) unawaited(prefs.remove(retiredEmailKey));
    return prefs.getString(sessionKey);
  }

  /// Signs in when [username] and [password] belong to an account on this phone, and returns true. Returns false
  /// (and changes nothing) otherwise; the student may try again as often as they like (SRS 3.1, Login).
  bool signIn(String username, String password) {
    final Stopwatch watch = Stopwatch()..start();
    final Account? account = ref.read(accountsProvider.notifier).check(username, password);
    // In a debug build only: how long the password check took, so the number of hash rounds can be measured on a
    // phone (docs/build-log.md, "SRS build slice 1"). A release build leaves this line out.
    if (kDebugMode) debugPrint('LCM sign-in: password check took ${watch.elapsedMilliseconds} ms');
    if (account == null) return false;
    _remember(account.id);
    return true;
  }

  /// Signs in as [accountId] without a password. Only two callers: the wizard, straight after it made that
  /// account, and the demo sheet, for a demo person (who has no password). Returns false for an id that is not an
  /// account on this phone or, in the demo build, a demo person. A simulated student (a demo seller or service
  /// owner) is never signed in as: the demo answers for them.
  bool signInAs(String accountId) {
    final bool known = ref.read(accountsProvider).any((StoredAccount s) => s.account.id == accountId) ||
        (appIsDemo && !isSimulatedPerson(accountId) && demoPeople.any((Account a) => a.id == accountId));
    if (!known) return false;
    _remember(accountId);
    return true;
  }

  /// Forgets who is signed in; the router sends the app back to the login screen. The accounts stay on the phone.
  /// In the server build this signs out of Keycloak instead (server_session.dart), so every "Sign out" button in
  /// the app keeps calling this one method.
  void signOut() {
    if (usesServer) {
      unawaited(ref.read(serverSessionProvider.notifier).signOut());
      return;
    }
    unawaited(ref.read(sharedPreferencesProvider).remove(sessionKey));
    state = null;
  }

  void _remember(String accountId) {
    unawaited(ref.read(sharedPreferencesProvider).setString(sessionKey, accountId));
    state = accountId;
  }
}

final NotifierProvider<SessionNotifier, String?> sessionProvider =
    NotifierProvider<SessionNotifier, String?>(SessionNotifier.new);

/// The signed-in account, or null when nobody is signed in. An id that no longer matches any account (the
/// accounts were cleared) also counts as nobody, so the app shows the login screen instead of a blank profile.
///
/// In the server build the account is the profile Serverpod keeps, and it counts as signed in only once the
/// onboarding wizard is done (SDD 7.4); until then the router keeps the student in the wizard.
///
/// Their major shows under the name it has now ([majorCatalogProvider]). In the practice copy that is all a rename on
/// the dashboard does to an account; the server rewrites the student, and the name here is right at once instead of
/// after the profile is read again.
final Provider<Account?> currentAccountProvider = Provider<Account?>((Ref ref) {
  final MajorCatalog majors = ref.watch(majorCatalogProvider);
  if (usesServer) {
    final ServerSessionState session = ref.watch(serverSessionProvider);
    final Account? me = session.step == SignInStep.ready ? session.account : null;
    return me?.withMajor(majors.nowCalled(me.major));
  }
  final String? id = ref.watch(sessionProvider);
  if (id == null) return null;
  final String? picked = ref.watch(practiceMajorPicksProvider)[id];
  Account asNow(Account a) => a.withMajor(majors.nowCalled(picked ?? a.major));
  for (final StoredAccount stored in ref.watch(accountsProvider)) {
    if (stored.account.id == id) return asNow(stored.account);
  }
  if (appIsDemo) {
    for (final Account person in demoPeople) {
      if (person.id == id) return asNow(person);
    }
  }
  return null;
});

/// The name of the college a developer is BROWSING instead of their own, or null (everyone else, always; and always
/// in the demo build). While it is set, the server answers Home, search and listing pages with that college's
/// listings, read only, and refuses posting and chat with a plain sentence (the developer dashboard's demo college).
/// Home shows a banner while it is set, and the fetched listings start again whenever it changes.
final Provider<String?> browsingCollegeNameProvider = Provider<String?>((Ref ref) {
  if (!usesServer) return null;
  return ref.watch(
    serverSessionProvider.select(
      (ServerSessionState s) => s.step == SignInStep.ready ? s.viewingCollegeName : null,
    ),
  );
});

/// The account id of the STUDENT signed in now, or null (nobody, or college staff: staff have no bookmarks and no
/// searches; a developer is a student and has them). Bookmarks, recent searches, the search box, the filters and the viewing history all belong to this
/// student (SRS 3.3: a bookmark is kept "in the user's archive collection"), so each of them watches this and starts
/// again from the student's own data when it changes. It changes only when a different person signs in, not when
/// the same student changes their picture.
final Provider<String?> signedInStudentIdProvider = Provider<String?>((Ref ref) {
  final Account? me = ref.watch(currentAccountProvider);
  return me == null || me.role.usesDashboardOnly ? null : me.id;
});
