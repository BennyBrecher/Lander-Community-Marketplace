// The simulated claim (plan section 4, "Simulated interest"): about eight seconds after you post a Looking For
// request, a simulated student of your college claims it with a message tagged as a bounty, so the whole of SRS 3.7
// (post, claim, settle and rate) can be shown in class on one phone. A request for an item is claimed by one of the
// demo sellers, a request for a service by one of the demo service owners.
//
// Settings → Demo controls → Simulated students switches it off. The timers are cancelled if the app's providers
// are thrown away first (a test ending, the app closing).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_info.dart';
import '../../../core/demo/demo_simulation.dart';
import '../../../core/util/seed.dart';
import '../../auth/data/account.dart';
import '../../auth/data/people.dart';
import '../../messages/data/demo_peers.dart';
import '../../messages/data/messages_repository.dart';
import 'bounty.dart';
import 'bounty_chat.dart';
import 'bounty_writes.dart';

class SimulatedClaims {
  SimulatedClaims(this._ref) {
    _ref.onDispose(() {
      for (final Timer timer in _timers) {
        timer.cancel();
      }
    });
  }

  final Ref _ref;
  final List<Timer> _timers = <Timer>[];

  /// The simulated student who answers [posted]: the same one every time for the same post, so a demo plays the same
  /// way twice. Null when there is nobody suitable at that college.
  static Account? helperFor(Bounty posted) {
    final List<Account> pool = <Account>[
      for (final Account a in posted.kind == BountyKind.item ? simulatedSellers : simulatedServiceOwners)
        if (a.tenantId == posted.tenantId && a.id != posted.ownerId) a,
    ];
    return pool.isEmpty ? null : pool[fnv1a32(posted.id) % pool.length];
  }

  /// After [simulatedClaimDelay], a simulated student claims [posted] and messages its owner. Nothing when the owner
  /// is simulated themselves, the simulated students are switched off, or the post has closed by then.
  void claimSoon(Bounty posted) {
    // appIsDemo first: a compile-time constant, so the server build drops the simulated students' names and lines.
    if (!appIsDemo || !_ref.read(simulatedStudentsProvider) || isSimulatedPerson(posted.ownerId)) return;
    final Account? helper = helperFor(posted);
    if (helper == null) return;
    _timers.add(
      Timer(simulatedClaimDelay, () {
        if (!_ref.read(bountyWritesProvider).claimAsSimulated(posted.id, helper)) return;
        _ref
            .read(messagesWritesProvider)
            .simulatedMessage(
              from: helper,
              toId: posted.ownerId,
              toName: posted.ownerName,
              subject: bountyChatSubject(posted),
              text: simulatedClaimerLines.first,
              bounty: true,
            );
      }),
    );
  }
}

final Provider<SimulatedClaims> simulatedClaimsProvider = Provider<SimulatedClaims>(SimulatedClaims.new);
