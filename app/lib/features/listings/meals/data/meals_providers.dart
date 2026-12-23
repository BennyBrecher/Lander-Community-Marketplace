// What the screens read and call for meals: the one meals interface in force, "today" kept fresh, and the writes.
//
// THE SWITCH between the two builds is [mealsApiProvider], and it is the only one: the practice copy gets the pretend
// server (practice_meals.dart), the server build gets Serverpod's (serverpod_meals.dart). Nothing else in the meals
// folder asks which build it is in, except to tell Chat Archives to read its list again before a chat the server
// just made is opened. A test of the server build hands in a stand-in by overriding the provider.
//
// "Today" is asked again whenever it may have changed: after every write, when a meal's release time arrives, once a
// minute (every 20 seconds while Home is in front, [mealsOnHomeProvider], and at once when the app or the browser tab
// comes back to the front, or Home itself does inside the app; never while it is hidden), when another student signs
// in, and when there is news: in the practice copy at once whenever the pretend server's store changes (a simulated
// student claimed your meal), in the server build whenever the bell's count moves (the server tells the giver that a
// meal was claimed or released, and a student who asked for a meal that one was given).
import 'dart:async';

import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter/widgets.dart' show AppLifecycleListener, AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/backend/api_client.dart';
import '../../../../core/backend/backend.dart';
import '../../../../core/demo/demo_clock.dart';
import '../../../../core/demo/outcome.dart';
import '../../../auth/data/session.dart';
import '../../../notifications/data/notifications_repository.dart';
import 'meal.dart';
import 'meal_asks.dart';
import 'meals_api.dart';
import 'practice_meals.dart';
import 'practice_menu_store.dart';
import 'serverpod_meals.dart';

/// THE SWITCH (the top of this file): the meals interface in force.
final Provider<MealsApi> mealsApiProvider = Provider<MealsApi>(
  (Ref ref) => usesServer ? ServerpodMealsApi(ref.watch(apiClientProvider).meals) : PracticeMealsApi(ref),
);

/// How often "today" is asked again by itself.
const Duration mealsRefreshEvery = Duration(minutes: 1);

/// How often "today" is asked again while Home is in front ([mealsOnHomeProvider]). A meal can be claimed only before
/// its release time and the first claim wins, so a minute is long for a meal just given (browser runs of 2026-12-17).
const Duration mealsOnHomeRefreshEvery = Duration(seconds: 20);

/// Home coming to the front asks for "today" again unless it was asked for this recently ([mealsOnHomeProvider]).
const Duration mealsOnHomeFreshFor = Duration(seconds: 5);

/// True while the app (or, in a browser, its tab) can be seen: nothing is asked while it is hidden. Before the first
/// report of the app's state there is nothing to say it is hidden.
bool mealsAppInFront() {
  final AppLifecycleState? state = SchedulerBinding.instance.lifecycleState;
  return state == null || state == AppLifecycleState.resumed || state == AppLifecycleState.inactive;
}

/// Home's faster asking. Home watches this while it is in front (its own tab chosen and no page over it), so it lives
/// exactly that long: every [mealsOnHomeRefreshEvery] it asks for "today" again, and when the app or the browser tab
/// comes back to the front it asks at once. While the app is hidden it asks nothing. The server's clock is handled
/// as before: every answer carries the server's own "now".
///
/// It also asks once as it starts, that is each time Home comes to the front inside the app (back from another tab or
/// from a page over it), unless "today" was asked for in the last [mealsOnHomeFreshFor]: another student's new ask used
/// to wait for the next tick or a reload (found on the real local stack, 2026-12-20). The same call as the tick, and
/// never while the app is hidden.
final Provider<void> mealsOnHomeProvider = Provider.autoDispose<void>((Ref ref) {
  void ask() {
    if (ref.mounted) unawaited(ref.read(mealsTodayProvider.notifier).refresh());
  }

  // After this provider is built: a provider may not change another while it is being built.
  unawaited(Future<void>.microtask(() {
    if (ref.mounted && mealsAppInFront()) {
      unawaited(ref.read(mealsTodayProvider.notifier).refreshUnlessFresh(mealsOnHomeFreshFor));
    }
  }));

  final Timer tick = Timer.periodic(mealsOnHomeRefreshEvery, (_) {
    if (mealsAppInFront()) ask();
  });
  final AppLifecycleListener back = AppLifecycleListener(onShow: ask);
  ref.onDispose(() {
    tick.cancel();
    back.dispose();
  });
});

/// "Today" for the signed-in student, or null while there is none to show: not asked yet, nobody signed in, an
/// admin, or an answer that did not come.
class MealsTodayController extends Notifier<MealsToday?> {
  Timer? _tick;
  Timer? _atRelease;
  bool _asking = false;
  bool _askAgain = false;

  /// When "today" was last asked for, by this phone's clock (a test sets that clock).
  DateTime? _lastAsked;

  /// Raised each time this is built afresh (another student signed in, or nobody; the practice clock moved): an
  /// answer asked for before that is the earlier student's, and is dropped. (A Notifier stays "mounted" when it is
  /// built again, so that alone does not tell.)
  int _round = 0;

  @override
  MealsToday? build() {
    _round += 1;
    final MealsApi api = ref.watch(mealsApiProvider);
    final String? student = ref.watch(signedInStudentIdProvider);
    // The practice copy's clock can be moved (Settings → Demo controls): then the day is worked out afresh.
    ref.watch(demoClockProvider);
    ref.onDispose(() {
      _tick?.cancel();
      _atRelease?.cancel();
    });
    _asking = false;
    _askAgain = false;
    if (student == null) return null;
    if (api is PracticeMealsApi) {
      // The pretend server's stores changed (a simulated student claimed a meal, gave one to an ask, traded, or a
      // dish of the menu changed): ask again at once.
      ref.listen(practiceMealsProvider, (_, _) => unawaited(refresh()));
      ref.listen(practiceAsksProvider, (_, _) => unawaited(refresh()));
      ref.listen(practiceTradesProvider, (_, _) => unawaited(refresh()));
      ref.listen(practiceMenuProvider, (_, _) => unawaited(refresh()));
    } else {
      // The bell's count moved: the news may be about a meal.
      ref.listen<int>(unreadNotificationCountProvider, (_, _) => unawaited(refresh()));
    }
    _tick = Timer.periodic(mealsRefreshEvery, (_) {
      if (mealsAppInFront()) unawaited(refresh());
    });
    // Just after this provider is built: a provider may not change while it is being built.
    unawaited(Future<void>.microtask(refresh));
    return null;
  }

  /// Asks for "today" again. Asked while an answer is on its way, it asks once more when that answer is in, so the
  /// last thing shown is never older than the last request.
  Future<void> refresh() async {
    if (!ref.mounted || ref.read(signedInStudentIdProvider) == null) return;
    _lastAsked = ref.read(wallClockProvider)();
    if (_asking) {
      _askAgain = true;
      return;
    }
    final int asked = _round;
    _asking = true;
    try {
      do {
        _askAgain = false;
        final MealsAnswer<MealsToday> answer = await ref.read(mealsApiProvider).today();
        // Signed out, or someone else signed in, while it was on its way: not theirs to see.
        if (!ref.mounted || asked != _round) return;
        final MealsToday? today = answer.value;
        if (today != null) _refreshAtNextRelease(today);
        // An answer that did not come keeps what was shown; a refusal (not a student) shows nothing.
        if (today != null || answer.problem is! Failed) state = today;
      } while (_askAgain);
    } finally {
      // A request from before a new start leaves the new start's own asking alone.
      if (asked == _round) _asking = false;
    }
  }

  /// Asks for "today" again unless it was asked for in the last [fresh] (or an answer is on its way).
  Future<void> refreshUnlessFresh(Duration fresh) async {
    final DateTime? last = _lastAsked;
    if (_asking || (last != null && ref.read(wallClockProvider)().difference(last).abs() < fresh)) return;
    await refresh();
  }

  /// Asks again a moment after the next release time of [today]: that is when a meal ends by itself. The wait is
  /// counted from the answer's own "now", so it is right whatever this phone's clock says.
  void _refreshAtNextRelease(MealsToday today) {
    _atRelease?.cancel();
    _atRelease = null;
    DateTime? next;
    for (final MealPeriod period in today.periods) {
      if (period.open && (next == null || period.releaseAt.isBefore(next))) next = period.releaseAt;
    }
    if (next == null) return;
    final Duration wait = next.difference(today.now) + const Duration(seconds: 1);
    _atRelease = Timer(wait, () => unawaited(refresh()));
  }

  Future<Outcome> _write(Future<Outcome> Function(MealsApi api) request) async {
    final Outcome outcome = await request(ref.read(mealsApiProvider));
    // Whatever it answered, the row shows the meals as they stand now (a refusal usually means they changed).
    if (ref.mounted) await refresh();
    return outcome;
  }

  /// Gives the student's [type] meal of today, with what they ordered ([dishId], or null for "Not sure").
  Future<Outcome> give(MealType type, {String? dishId}) => _write((MealsApi api) => api.offer(type, dishId: dishId));

  /// Asks for a [type] meal: any dish, or [dishId].
  Future<Outcome> ask(MealType type, {String? dishId, String? note}) =>
      _write((MealsApi api) => api.ask(type, dishId: dishId, note: note));

  Future<Outcome> deleteAsk(String askId) => _write((MealsApi api) => api.deleteAsk(askId));

  /// Gives the student's meal to the ask [askId].
  Future<Outcome> giveToAsk(String askId, {String? dishId}) =>
      _write((MealsApi api) => api.giveToAsk(askId, dishId: dishId));

  /// Posts a trade.
  Future<Outcome> postTrade(MealType type, {required String haveDishId, String? wantDishId}) =>
      _write((MealsApi api) => api.postTrade(type, haveDishId: haveDishId, wantDishId: wantDishId));

  Future<Outcome> deleteTrade(String tradeId) => _write((MealsApi api) => api.deleteTrade(tradeId));

  /// Trades with the post [tradeId], giving [haveDishId] when it takes anything else.
  Future<Outcome> takeTrade(String tradeId, {String? haveDishId}) =>
      _write((MealsApi api) => api.takeTrade(tradeId, haveDishId: haveDishId));

  /// Cancels the trade the meal [offerId] belongs to.
  Future<Outcome> cancelTrade(String offerId) => _write((MealsApi api) => api.cancelTrade(offerId));

  /// Takes the student's unclaimed meal [offerId] back.
  Future<Outcome> takeBack(String offerId) => _write((MealsApi api) => api.withdraw(offerId));

  /// Claims the meal [offerId]. First wins.
  Future<Outcome> claim(String offerId) => _write((MealsApi api) => api.claim(offerId));

  /// Gives the claimed meal [offerId] back.
  Future<Outcome> release(String offerId) => _write((MealsApi api) => api.release(offerId));

  /// The pass of the claimed meal [offerId].
  Future<MealsAnswer<MealPass>> pass(String offerId) => ref.read(mealsApiProvider).pass(offerId);
}

final NotifierProvider<MealsTodayController, MealsToday?> mealsTodayProvider =
    NotifierProvider<MealsTodayController, MealsToday?>(MealsTodayController.new);

/// The signed-in student's meals of today as they stand, without the clock: each meal they can see, its state and who
/// holds it. It changes only when a meal does (given, claimed, released, taken back, over), not with each answer's
/// "now", so what follows it (an open list of notices about meals) is not asked again every 20 seconds.
final Provider<String> mealsStandingProvider = Provider<String>((Ref ref) {
  final MealsToday? today = ref.watch(mealsTodayProvider);
  if (today == null) return '';
  return <String>[
    for (final MealOffer o in <MealOffer>[...today.offers, ...today.myOffers, ...today.myClaims])
      '${o.id} ${o.state.name} ${o.claimer?.id ?? '-'}',
    for (final MealAsk a in <MealAsk>[...today.asks, ...today.myAsks]) '${a.id} ${a.state.name}',
    for (final MealTrade t in <MealTrade>[...today.trades, ...today.myTrades]) '${t.id} ${t.state.name}',
  ].join(',');
});

/// True when Home shows its "Meals today" row for [today]: while some meal of the day has not reached its release
/// time, or the student still has a meal up or a claim that is good. So it is absent on Saturday, on Friday once
/// lunch is released, and every night after the last release time.
bool mealsRowShows(MealsToday? today) {
  if (today == null) return false;
  return today.hasOpenPeriod ||
      today.myOffers.any((MealOffer offer) => offer.isLive) ||
      today.myClaims.any((MealOffer offer) => offer.isLive) ||
      today.myAsks.any((MealAsk ask) => ask.isLive) ||
      today.myTrades.any((MealTrade trade) => trade.isLive);
}
