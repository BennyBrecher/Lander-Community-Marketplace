// The simulated interest in what you post (plan section 4): about five seconds after you post a listing, or after
// college staff approve your service, a simulated student bookmarks it, so the owner's notification (SRS 3.3: "The
// Owner of the post you bookmarked is also simultaneously notified") can be shown in class on one phone.
//
// The simulated student's bookmark is not kept anywhere (simulated students have no Bookmarks page); only the
// notification to you is real. Settings → Demo controls → Simulated students switches it off. The timers are
// cancelled if the app's providers are thrown away first (a test ending, the app closing).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_info.dart';
import '../../../core/demo/demo_simulation.dart';
import '../../../core/util/seed.dart';
import '../../auth/data/account.dart';
import '../../auth/data/people.dart';
import 'notifications_repository.dart';

class SimulatedInterest {
  SimulatedInterest(this._ref) {
    _ref.onDispose(() {
      for (final Timer timer in _timers) {
        timer.cancel();
      }
    });
  }

  final Ref _ref;
  final List<Timer> _timers = <Timer>[];

  /// After [simulatedInterestDelay], a simulated student of the college [tenantId] bookmarks the post [postId] of
  /// [ownerId] (a "listing" or a "service", said in [what]) and the owner is told. Nothing when the owner is
  /// simulated themselves, or the simulated students are switched off.
  void bookmarkSoon({
    required String ownerId,
    required String tenantId,
    required String postId,
    required String what,
    required String title,
    required String route,
  }) {
    // appIsDemo first: a compile-time constant, so the server build drops the simulated students' names.
    if (!appIsDemo || !_ref.read(simulatedStudentsProvider) || isSimulatedPerson(ownerId)) return;
    final List<Account> fans = <Account>[
      for (final Account a in simulatedPeople)
        if (a.tenantId == tenantId && a.id != ownerId) a,
    ];
    if (fans.isEmpty) return;
    // The same post always draws the same simulated student, so a demo plays the same way twice.
    final Account fan = fans[fnv1a32(postId) % fans.length];
    _timers.add(
      Timer(simulatedInterestDelay, () {
        _ref.read(notificationsStoreProvider.notifier).bookmarked(
              ownerId: ownerId,
              actorId: fan.id,
              actorName: fan.displayName,
              what: what,
              title: title,
              route: route,
            );
      }),
    );
  }
}

final Provider<SimulatedInterest> simulatedInterestProvider = Provider<SimulatedInterest>(SimulatedInterest.new);
