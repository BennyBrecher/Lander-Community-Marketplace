// Changing the signed-in student's own major (Account's "Change"), in either build.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_network.dart';
import '../../../core/demo/outcome.dart';
import 'account.dart';
import 'accounts_repository.dart';
import 'demo_major_store.dart';
import 'major_providers.dart';
import 'majors.dart';
import 'server_session.dart';
import 'session.dart';

/// Saves another major for the signed-in student: `await ref.read(changeMyMajorProvider)('Biology')`.
///
/// Server build: account.updateMyProfile. Practice copy: by the server's rule and in its words, kept with the account
/// when it was made on this phone, and until the app closes for a made-up person.
final Provider<Future<Outcome> Function(String major)> changeMyMajorProvider =
    Provider<Future<Outcome> Function(String major)>(
  (Ref ref) => usesServer
      ? (String major) => ref.read(serverSessionProvider.notifier).changeMajor(major)
      : (String major) async => _practiceChange(ref, major),
);

Outcome _practiceChange(Ref ref, String major) {
  final Failed? down = demoNetworkFailure(ref.read(demoConnectionProvider));
  if (down != null) return down;
  final Account? me = ref.read(currentAccountProvider);
  if (me == null) return const NotAllowed('Sign in first.');
  final String? settled = ref.read(majorCatalogProvider).settled(major, saved: <String>[me.major]);
  if (settled == null) return const Invalid(<String, String>{'major': majorNotOnTheListWords});
  ref.read(practiceMajorPicksProvider.notifier).picked(me.id, settled);
  ref.read(accountsProvider.notifier).changeMajor(me.id, settled);
  return const Succeeded();
}
