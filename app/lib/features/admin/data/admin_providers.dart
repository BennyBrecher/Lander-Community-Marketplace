// Which [AdminApi] the running app uses, and the few values the dashboards share between their cards.
//
// - The SERVER build's real one is handed in from main.dart (server_build.dart), like every other real service; a
//   test hands in a fake the same way.
// - The DEMO build uses the in-memory stand-in (demo_admin_api.dart), with no hand-in needed.
//
// Words used here: a "provider" is one of Riverpod's shared values; a "Notifier" is a value plus the methods allowed
// to change it; "autoDispose" means the value is thrown away once no screen is watching it, so the next visit to
// the dashboard reads everything afresh.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_network.dart';
import '../../auth/data/account.dart';
import '../../auth/data/server_session.dart';
import '../../auth/data/session.dart';
import 'admin_api.dart';
import 'admin_models.dart';
import 'demo_admin_api.dart';

/// The demo build's stand-in. ONE for as long as the app is open, whoever signs in: it asks "who is signed in?"
/// each time a call is made instead of being rebuilt, so what a developer did (a stopped database, a deleted
/// listing) is still so after signing out.
final Provider<DemoAdminApi> demoAdminApiProvider = Provider<DemoAdminApi>(
  (Ref ref) => DemoAdminApi(
    clock: () => ref.read(demoClockProvider)(),
    caller: () {
      final Account? me = ref.read(currentAccountProvider);
      if (me == null) return DemoCaller.nobody;
      return DemoCaller(role: me.role, id: me.id, username: me.username, collegeId: me.tenantId);
    },
    // Settings → Demo controls → Connection decides whether a request "gets through".
    network: () => demoNetworkFailure(ref.read(demoConnectionProvider)),
  ),
);

/// The app's one [AdminApi].
final Provider<AdminApi> adminApiProvider = Provider<AdminApi>((Ref ref) {
  if (usesServer) {
    throw StateError(
      'adminApiProvider was not overridden. The server build passes the real one from main.dart; a test passes a '
      'fake.',
    );
  }
  return ref.watch(demoAdminApiProvider);
});

/// What the signed-in person may open, as the server last answered. Null while the question is on its way.
///
/// The Account page (to offer the dashboard) and the dashboards (to choose what to show) both watch it. A different
/// person signing in starts it from nothing.
class AdminAccessNotifier extends Notifier<AdminAnswer<AdminAccess>?> {
  /// Raised each time this is built afresh (another person signed in, or nobody): an answer to a question asked
  /// before that is about the earlier person, and is dropped. (A Notifier stays "mounted" when it is built again.)
  int _round = 0;

  @override
  AdminAnswer<AdminAccess>? build() {
    _round += 1;
    final String? signedIn = ref.watch(currentAccountProvider.select((Account? a) => a?.id));
    // With nobody signed in there is nobody to ask about (and no page that shows the answer).
    if (signedIn == null) return null;
    // Asking talks to the server, which a provider may not wait for while it is being built: so just after.
    unawaited(Future<void>.microtask(load));
    return null;
  }

  /// Asks again. The last answer stays on screen until the new one arrives.
  Future<void> load() async {
    if (!ref.mounted) return;
    final int round = _round;
    final AdminAnswer<AdminAccess> answer = await ref.read(adminApiProvider).access();
    if (ref.mounted && round == _round) state = answer;
  }
}

final NotifierProvider<AdminAccessNotifier, AdminAnswer<AdminAccess>?> adminAccessProvider =
    NotifierProvider<AdminAccessNotifier, AdminAnswer<AdminAccess>?>(AdminAccessNotifier.new);

/// AWS as the developer dashboard last read it: five cards (database, email, machine, alarms, storage) show parts
/// of this one answer, so it is fetched once and shared. Null while the first reading is on its way.
class CloudOverviewNotifier extends Notifier<AdminAnswer<CloudOverview>?> {
  @override
  AdminAnswer<CloudOverview>? build() {
    unawaited(Future<void>.microtask(load));
    return null;
  }

  /// Reads AWS again. [refresh] asks the server to skip its half-minute memory.
  Future<void> load({bool refresh = false}) async {
    if (!ref.mounted) return;
    final AdminAnswer<CloudOverview> answer = await ref.read(adminApiProvider).cloudOverview(refresh: refresh);
    if (ref.mounted) state = answer;
  }
}

final cloudOverviewProvider = NotifierProvider.autoDispose<CloudOverviewNotifier, AdminAnswer<CloudOverview>?>(
  CloudOverviewNotifier.new,
);

/// The colleges, shared by the Colleges card and by every card that filters by college. Null while loading.
class AdminCollegesNotifier extends Notifier<AdminAnswer<List<CollegeRow>>?> {
  @override
  AdminAnswer<List<CollegeRow>>? build() {
    unawaited(Future<void>.microtask(load));
    return null;
  }

  Future<void> load() async {
    if (!ref.mounted) return;
    final AdminAnswer<List<CollegeRow>> answer = await ref.read(adminApiProvider).colleges();
    if (ref.mounted) state = answer;
  }

  /// Shows a list the server just answered with (after "Add a college"), without asking again.
  void show(List<CollegeRow> colleges) => state = AdminGot<List<CollegeRow>>(colleges);
}

final adminCollegesProvider = NotifierProvider.autoDispose<AdminCollegesNotifier, AdminAnswer<List<CollegeRow>>?>(
  AdminCollegesNotifier.new,
);

/// The college the figures card shows. Null means the viewer's own college.
class FiguresCollege extends Notifier<String?> {
  @override
  String? build() => null;

  void choose(String? collegeId) => state = collegeId;
}

final figuresCollegeProvider = NotifierProvider.autoDispose<FiguresCollege, String?>(FiguresCollege.new);

/// Counts the changes made from the dashboard since it opened. A card that changed something adds one; the cards
/// whose content depends on other cards' changes (the activity log, the college counts, the figures) watch it and
/// read again. The number itself means nothing.
class DashChanges extends Notifier<int> {
  @override
  int build() => 0;

  void note() => state += 1;
}

final dashChangesProvider = NotifierProvider.autoDispose<DashChanges, int>(DashChanges.new);

/// What the dashboards' "Sign in again" button does, given the address to come back to.
///
/// Server build: signs out through the sign-in gateway and opens the sign-in page again, so the new sign-in carries
/// a password typed just now (features/auth/data/server_session.dart, `signInAgain`). Demo build: there is no
/// sign-in server, so the stand-in is simply told that a password was typed.
final Provider<Future<void> Function(Uri returnTo)> signInAgainProvider = Provider<Future<void> Function(Uri returnTo)>(
  (Ref ref) {
    if (usesServer) {
      return (Uri returnTo) => ref.read(serverSessionProvider.notifier).signInAgain(returnTo: returnTo);
    }
    return (Uri returnTo) async => ref.read(demoAdminApiProvider).noteFreshSignIn();
  },
);
