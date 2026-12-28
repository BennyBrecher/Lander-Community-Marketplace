// The end of a Looking For post in the PRACTICE copy (export F, 2026-12-28): the part LCM's server plays about time.
//
// On the server a post ends by itself 30 days after it was posted or last renewed, its owner is warned three days
// before (the Rules page's number), and they may renew it. Here a post written on this phone ends the same way:
//   its end      Bounty.expiresAt, set when it is posted and when it is renewed (bounty_writes.dart)
//   past it      the post reads "Closed" and is off the board (bounties_providers.dart works that out from the clock,
//                so a clock set back brings it back)
//   the warning  raised here, once per life of the post, and taken away when the post is renewed, settled or closed
// Settings' "Jump ahead 31 days" passes a new post's whole life, so its owner then reads that it HAS ended; a day
// chosen under "Time of day" after a jump can land in its last three days ("ends tomorrow").
//
// The made-up posts of demo_bounties.dart have no end: a jump ahead must not leave an empty board.
//
// It must be kept running: LcmApp listens to [practiceExpiryProvider] in the practice build (app.dart). The server
// build never starts it.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../notifications/data/post_notifications.dart';
import 'bounties_providers.dart';
import 'bounty.dart';

/// How long a post stays up: the server's number (lcm_server/lib/src/businesses/looking_for_rows.dart).
const Duration practiceRequestLife = Duration(days: 30);

/// How many days before its end a post's owner is warned, unless the practice dashboard's Rules page says otherwise.
const int practiceWarningDays = 3;

/// The posts whose owner has been warned, each with the end they were warned about: a renewed post has another end,
/// so it is warned about again.
class PracticeExpiry extends Notifier<Map<String, DateTime>> {
  int _days = practiceWarningDays;

  @override
  Map<String, DateTime> build() {
    if (!usesServer) {
      // Every write to a post, every move of the clock and every minute. A moment later and not at once: the news can
      // arrive while a page is being drawn, when nothing may change.
      ref
        ..listen(bountyStoreProvider, (List<Bounty>? _, List<Bounty> _) => _soon())
        ..listen(bountiesNowProvider, (DateTime? _, DateTime _) => _soon());
    }
    return const <String, DateTime>{};
  }

  void _soon() => Future<void>.microtask(() {
        if (ref.mounted) check();
      });

  /// The Rules page's "Days before a Looking For post ends that its owner is warned" is now [days].
  void warnDaysBefore(int days) {
    _days = days;
    check();
  }

  /// Brings what each owner was told in step with their posts as they stand now.
  void check() {
    final DateTime now = ref.read(demoClockProvider)();
    final NotificationsStore notes = ref.read(notificationsStoreProvider.notifier);
    final Map<String, DateTime> told = <String, DateTime>{};
    // The store and not the board's list: there a post that ran out is already closed.
    for (final Bounty b in ref.read(bountyStoreProvider)) {
      final DateTime? end = b.expiresAt;
      if (end == null || !b.isOpen || now.isBefore(end.subtract(Duration(days: _days)))) continue;
      told[b.id] = end;
      if (state[b.id] == end) {
        notes.rewordRequestExpiring(postId: b.id, title: b.title, endsAt: end, now: now);
      } else {
        notes
          ..dropRequestExpiring(b.id)
          ..requestExpiring(ownerId: b.ownerId, postId: b.id, title: b.title, endsAt: end, now: now);
      }
    }
    state.keys.where((String id) => !told.containsKey(id)).forEach(notes.dropRequestExpiring);
    state = Map<String, DateTime>.unmodifiable(told);
  }
}

final NotifierProvider<PracticeExpiry, Map<String, DateTime>> practiceExpiryProvider =
    NotifierProvider<PracticeExpiry, Map<String, DateTime>>(PracticeExpiry.new);
