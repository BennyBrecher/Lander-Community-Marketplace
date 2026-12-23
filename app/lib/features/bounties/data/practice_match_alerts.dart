// The PRACTICE copy's match alert: when a student posts a listing, each OTHER student whose open Looking For request
// it may answer gets one notice in their bell. A copy of the server's rules,
// lcm_server/lib/src/matching/match_alerts.dart:
//   - a stricter bar than any list on a screen ([alertBar]), because a notice interrupts;
//   - at most one notice per request and thing, ever;
//   - at most [alertsPerDay] to one student in 24 hours;
//   - never to the student who posted the thing, never across colleges, never for a closed request;
//   - never without the meaning engine: with no embedder nothing is sent, and the word rule never sends one.
// On one computer it shows with two demo students: one posts a request, signs out, and the other posts a listing.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/router/route_paths.dart';
import '../../auth/data/account.dart';
import '../../auth/data/session.dart';
import '../../notifications/data/match_notifications.dart';
import '../../notifications/data/notifications_repository.dart';
import 'bounties_providers.dart';
import 'practice_meaning.dart';
import 'request_matches.dart';

class PracticeMatchAlerts {
  PracticeMatchAlerts(this._ref);

  final Ref _ref;

  /// Every request and thing already told of ("lf-1/listing-3").
  final Set<String> _told = <String>{};

  /// When each student was sent a notice.
  final Map<String, List<DateTime>> _sent = <String, List<DateTime>>{};

  /// The signed-in student has just posted the listing [thing].
  Future<void> posted(AnswerableThing thing) async {
    final PracticeMeaning meaning = _ref.read(practiceMeaningProvider);
    final Account? me = _ref.read(currentAccountProvider);
    if (!meaning.configured || me == null) return;
    final List<ScoredRequest>? hits = await meaning.requestsFor(
      kind: thing.kind,
      textParts: <String>[thing.title, thing.details],
      wordsTitle: thing.title,
      requests: requestsOpenTo(_ref.read(allBountiesProvider), ownerId: me.id, tenantId: me.tenantId),
      bar: alertBar,
      limit: _mostPerThing,
    );
    for (final ScoredRequest hit in hits ?? const <ScoredRequest>[]) {
      final DateTime now = _ref.read(demoClockProvider)();
      final List<DateTime> today = _sent.putIfAbsent(hit.request.ownerId, () => <DateTime>[])
        ..removeWhere((DateTime at) => now.difference(at) >= const Duration(days: 1));
      if (today.length >= alertsPerDay || !_told.add('${hit.request.id}/${thing.id}')) continue;
      today.add(now);
      _ref.read(notificationsStoreProvider.notifier).mayMatchRequest(
            requesterId: hit.request.ownerId,
            posterId: me.id,
            requestTitle: hit.request.title,
            listingTitle: thing.title,
            route: RoutePaths.listing(thing.id),
          );
    }
  }

  /// The most students one thing tells.
  static const int _mostPerThing = 50;
}

final Provider<PracticeMatchAlerts> practiceMatchAlertsProvider =
    Provider<PracticeMatchAlerts>((Ref ref) => PracticeMatchAlerts(ref));
