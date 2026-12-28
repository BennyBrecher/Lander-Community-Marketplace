// Where the app's list of majors comes from: [majorCatalogProvider], the one every screen reads.
//
// - SERVER build: [ServerMajors] fetches the server's list (account.listMajors) as soon as a student has a profile,
//   so sign-up already offers it, and again when they are in, whenever the app comes back to the front, and whenever
//   Home's listings are fetched again (server_listings.dart). Until the first answer, and whenever a fetch fails, the
//   last good list stays (at first the built-in copy). When the list has changed, the student's profile is read again:
//   a rename changed their major on the server too.
// - PRACTICE copy: the list the practice dashboard changes (demo_major_store.dart).
import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import 'demo_major_store.dart';
import 'majors.dart';
import 'server_session.dart';

/// THE list of majors every screen reads: the server's in the server build, the practice store's in the practice copy.
final Provider<MajorCatalog> majorCatalogProvider = Provider<MajorCatalog>(
  (Ref ref) => usesServer
      ? ref.watch(serverMajorsProvider)
      : MajorCatalog(<Major>[for (final PracticeMajor m in ref.watch(demoMajorStoreProvider)) m.major]),
);

/// The server build's copy of the server's list.
class ServerMajors extends Notifier<MajorCatalog> {
  /// The last good list. It stays when somebody else signs in: every college has the same one.
  MajorCatalog _last = MajorCatalog.builtIn;

  /// The fetch on its way, so two reasons to fetch at the same moment make one call.
  Future<void>? _fetching;

  /// The student to fetch for: in the wizard, or signed in. Null for nobody, and for college staff, who have no major.
  static String? _student(ServerSessionState s) {
    if (s.step != SignInStep.onboarding && s.step != SignInStep.ready) return null;
    return (s.account?.role.usesDashboardOnly ?? true) ? null : s.account!.id;
  }

  @override
  MajorCatalog build() {
    final String? student = ref.watch(serverSessionProvider.select(_student));
    _fetching = null;
    if (student == null) return _last;
    // Back in front after being in the background: a developer may have changed the list meanwhile.
    final AppLifecycleListener lifecycle = AppLifecycleListener(onResume: () => unawaited(refresh()));
    ref.onDispose(lifecycle.dispose);
    // Asking talks to the server, which a provider may not wait for while it is being built: so just after.
    unawaited(Future<void>.microtask(refresh));
    return _last;
  }

  /// Fetches the list again. A failed fetch keeps the list the app has.
  Future<void> refresh() => _fetching ??= _fetch().whenComplete(() => _fetching = null);

  Future<void> _fetch() async {
    if (!ref.mounted || _student(ref.read(serverSessionProvider)) == null) return;
    final List<Major>? majors = await ref.read(profileServiceProvider).majors();
    if (!ref.mounted || majors == null) return;
    // An answer with no open major would leave sign-up with nothing to pick: the list the app has is kept instead.
    if (!majors.any((Major m) => !m.retired)) return;
    final MajorCatalog next = MajorCatalog(List<Major>.unmodifiable(majors));
    if (next == state) return;
    state = _last = next;
    unawaited(ref.read(serverSessionProvider.notifier).refreshProfile());
  }
}

final NotifierProvider<ServerMajors, MajorCatalog> serverMajorsProvider =
    NotifierProvider<ServerMajors, MajorCatalog>(ServerMajors.new);
