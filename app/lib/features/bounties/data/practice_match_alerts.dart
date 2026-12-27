// The PRACTICE copy's match alert: when a student posts a listing, or college staff approve a service (the router tells
// it so), each OTHER student whose open Looking For request
// it may answer gets one notice in their bell. A copy of the server's rules,
// lcm_server/lib/src/matching/match_alerts.dart:
//   - a stricter bar than any list on a screen ([alertBar]), because a notice interrupts;
//   - at most one notice per request and thing, ever;
//   - at most [alertsPerDay] to one student in 24 hours;
//   - never to the student who posted the thing, never across colleges, never for a closed request;
//   - never without the meaning engine: with no embedder nothing is sent, and the word rule never sends one;
//   - a thing that came while the embedder gave no answer is remembered for a day ([catchUp]) and checked, once, when the
//     embedder next answers anything, or at the next try, every ten minutes (the server's sweep).
// On one computer it shows with two demo students: one posts a request, signs out, and the other posts a listing.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/router/route_paths.dart';
import '../../auth/data/account.dart';
import '../../auth/data/session.dart';
import '../../notifications/data/match_notifications.dart';
import '../../notifications/data/notifications_repository.dart';
import 'bounties_providers.dart';
import 'bounty.dart';
import 'bounty_category.dart';
import 'practice_meaning.dart';
import 'practice_world.dart';
import 'request_matches.dart';

class PracticeMatchAlerts {
  PracticeMatchAlerts(this._ref);

  final Ref _ref;

  /// Every request and thing already told of ("lf-1/item-listing-3").
  final Set<String> _told = <String>{};

  /// When each student was sent a notice.
  final Map<String, List<DateTime>> _sent = <String, List<DateTime>>{};

  /// The things whose check could not run yet, by kind and id.
  final Map<String, _Unchecked> _waiting = <String, _Unchecked>{};
  Timer? _sweeps;
  bool _catchingUp = false;

  /// How long after it came onto the board a thing's alert may still be checked, and how often the embedder is asked
  /// again while something waits (the server's numbers).
  static const Duration window = Duration(days: 1);
  static const Duration sweepEvery = Duration(minutes: 10);

  /// [thing] has just come onto the board: a listing the signed-in student posted, or the service of [owner] (their id
  /// and college) that staff approved.
  Future<void> posted(AnswerableThing thing, {({String id, String tenantId})? owner}) async {
    final Account? me = _ref.read(currentAccountProvider);
    final ({String id, String tenantId})? by =
        owner ?? (me == null ? null : (id: me.id, tenantId: me.tenantId));
    if (!_ref.read(practiceMeaningProvider).configured || by == null) return;
    await _check((thing: thing, owner: by, at: _ref.read(demoClockProvider)()));
  }

  /// Checks everything still waiting that students can still see and that came in the last day, the newest first.
  Future<void> catchUp() async {
    if (_catchingUp || _waiting.isEmpty) return;
    _catchingUp = true;
    try {
      final DateTime now = _ref.read(demoClockProvider)();
      _waiting.removeWhere((_, _Unchecked u) => now.difference(u.at) > window);
      for (final _Unchecked u in _waiting.values.toList().reversed) {
        final PracticeThing? stands = _ref.read(practiceWorldProvider).thing?.call(u.thing.kind, u.thing.id);
        if (stands == null || !stands.isUp) continue;
        if (!await _check(u)) break; // still no answer: the rest wait too
        if (!_ref.mounted) return;
      }
    } finally {
      _catchingUp = false;
      if (_waiting.isEmpty) stop();
    }
  }

  /// Ends the tries.
  void stop() {
    _sweeps?.cancel();
    _sweeps = null;
  }

  /// The check itself; false when it could not run now, and [u] is then kept for [catchUp].
  Future<bool> _check(_Unchecked u) async {
    final AnswerableThing thing = u.thing;
    final String key = '${thing.kind.name}-${thing.id}';
    final PracticeThing? known = _ref.read(practiceWorldProvider).thing?.call(thing.kind, thing.id);
    final List<BountyCategory> categories = _ref.read(allBountyCategoriesProvider);
    final List<ScoredRequest>? hits = await _ref.read(practiceMeaningProvider).requestsFor(
          kind: thing.kind,
          textParts: known?.textParts ?? <String>[thing.title, thing.details],
          wordsTitle: known?.wordsTitle ?? thing.title,
          category: known?.category,
          categoryOf: (Bounty b) => topBountyCategoryId(categories, b.categoryId),
          requests:
              requestsOpenTo(_ref.read(allBountiesProvider), ownerId: u.owner.id, tenantId: u.owner.tenantId),
          bar: alertBar,
          limit: _mostPerThing,
        );
    if (!_ref.mounted) return false;
    if (hits == null) {
      _waiting[key] = u;
      _sweeps ??= Timer.periodic(sweepEvery, (_) => unawaited(catchUp()));
      return false;
    }
    _waiting.remove(key);
    for (final ScoredRequest hit in hits) {
      final DateTime now = _ref.read(demoClockProvider)();
      final List<DateTime> today = _sent.putIfAbsent(hit.request.ownerId, () => <DateTime>[])
        ..removeWhere((DateTime at) => now.difference(at) >= window);
      if (today.length >= alertsPerDay || !_told.add('${hit.request.id}/$key')) continue;
      today.add(now);
      _ref.read(notificationsStoreProvider.notifier).mayMatchRequest(
            requesterId: hit.request.ownerId,
            posterId: u.owner.id,
            requestTitle: hit.request.title,
            what: thing.kind == BountyKind.item ? 'listing' : 'service',
            thingTitle: thing.title,
            route: thing.kind == BountyKind.item ? RoutePaths.listing(thing.id) : RoutePaths.service(thing.id),
          );
    }
    return true;
  }

  /// The most students one thing tells.
  static const int _mostPerThing = 50;
}

/// A thing whose check has not run: what it is, whose, and when it came onto the board.
typedef _Unchecked = ({AnswerableThing thing, ({String id, String tenantId}) owner, DateTime at});

final Provider<PracticeMatchAlerts> practiceMatchAlertsProvider = Provider<PracticeMatchAlerts>((Ref ref) {
  final PracticeMatchAlerts alerts = PracticeMatchAlerts(ref);
  ref.watch(practiceMeaningProvider).onAnswer = () => unawaited(alerts.catchUp());
  ref.onDispose(alerts.stop);
  return alerts;
});
