// The PRACTICE copy's meals: the pretend server behind the meals interface (meals_api.dart). Everything is in the
// phone's memory, gone when LCM closes; signing out keeps it, so you can sign in as the other demo student and claim
// what the first one gave.
//
// It works in the order a server would:
//   1. a write has to get through: the demo connection (Settings → Demo controls) can stop it;
//   2. the person asking has to be a student;
//   3. the meal has to exist in the student's college and be in a state that allows the request. This is where two
//      people acting at once are kept apart: a claim is checked against the meal as it is NOW, so the first claim
//      wins and the second is told "Someone claimed it a moment before you.";
//   4. only then does the store change, the line is written in the two students' chat, and the giver is told.
//
// THE CLOCK is the app's demo clock (core/demo/demo_clock.dart), which a test replaces with one it drives. Every
// request reads it afresh, so "is it over?" is always answered for that moment.
//
// THE MADE-UP STUDENTS, so the feature has something to show on one phone:
//   - a few of the demo sellers give a meal at set times through the day ([practiceMealScript]). A meal appears once
//     the clock passes its time, as if that student had just posted it;
//   - one of them is claimed by a made-up student a few minutes later ("someone was faster": a student still looking
//     at it then is refused when they press Claim);
//   - when YOU give a meal, a simulated student claims it a few seconds later, so the giver's side (the notice, the
//     chat line, the pass) can be shown. Settings → Demo controls → Simulated students switches that off.
//   - ASKS AND TRADES (2026-12-20): a few made-up students ask for a meal and post trades at set times
//     ([practiceAskScript], [practiceTradeScript]); one trade is taken by another made-up student a little later.
//     When YOU ask, a simulated student gives you a meal
//     a few seconds later; when you post a trade for "Anything else", one trades with you. A trade that wants one
//     dish waits for a post that fits (Eitan's lunch trade fits a student who has Teriyaki Salmon and wants pizza).
// The release times are the college's posted ones (meal_release_times.dart); nothing here invents a meal time. The
// dishes are the menu's (practice_menu_store.dart); a scripted dish not served that day is replaced by one that is.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/app_info.dart';
import '../../../../core/demo/demo_clock.dart';
import '../../../../core/demo/demo_network.dart';
import '../../../../core/demo/demo_simulation.dart';
import '../../../../core/demo/outcome.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/util/seed.dart';
import '../../../auth/data/account.dart';
import '../../../auth/data/people.dart';
import '../../../auth/data/session.dart';
import '../../../auth/data/tenants.dart';
import '../../../messages/data/messages_repository.dart';
import '../../../notifications/data/app_notification.dart';
import '../../../notifications/data/meal_notifications.dart';
import '../../../notifications/data/notifications_repository.dart';
import 'college_time.dart';
import 'meal.dart';
import 'meal_asks.dart';
import 'meal_chat.dart';
import 'meal_menu.dart';
import 'meal_release_times.dart';
import 'meal_words.dart';
import 'meals_api.dart';
import 'practice_menu_store.dart';
import 'rule_one_claim.dart'; // RULE: one claim

/// One meal as the pretend server keeps it: everything about it, for everyone. What one student is told about it
/// is [seenBy].
@immutable
class PracticeMeal {
  const PracticeMeal({
    required this.id,
    required this.tenantId,
    required this.type,
    required this.day,
    required this.giver,
    required this.postedAt,
    required this.releaseAt,
    this.withdrawn = false,
    this.claimer,
    this.claimedAt,
    this.conversationId,
    this.dishId,
    this.dishName,
    this.tradeId,
    this.pairedId,
  });

  final String id;

  /// What the giver ordered, with its name as it was then; null for "Not sure".
  final String? dishId;
  final String? dishName;

  /// For one of a trade's two meals: the trade post it belongs to, and the other meal.
  final String? tradeId;
  final String? pairedId;

  /// The college it was given at. A student only ever sees their own college's meals.
  final String tenantId;
  final MealType type;
  final MealDay day;
  final MealPerson giver;
  final DateTime postedAt;
  final DateTime releaseAt;

  /// True once its giver took it back.
  final bool withdrawn;
  final MealPerson? claimer;
  final DateTime? claimedAt;
  final String? conversationId;

  PracticeMeal _with({required bool withdrawn, MealPerson? claimer, DateTime? claimedAt, String? conversationId}) =>
      PracticeMeal(
        id: id,
        tenantId: tenantId,
        type: type,
        day: day,
        giver: giver,
        postedAt: postedAt,
        releaseAt: releaseAt,
        withdrawn: withdrawn,
        claimer: claimer,
        claimedAt: claimedAt,
        conversationId: conversationId,
        dishId: dishId,
        dishName: dishName,
        tradeId: tradeId,
        pairedId: pairedId,
      );

  /// The same meal, now one of a trade's two: claimed by [who] at [at], linked to [trade] and the [other] meal.
  PracticeMeal tradedTo(MealPerson who, DateTime at, {required String trade, required String other, String? chat}) =>
      PracticeMeal(
        id: id,
        tenantId: tenantId,
        type: type,
        day: day,
        giver: giver,
        postedAt: postedAt,
        releaseAt: releaseAt,
        claimer: who,
        claimedAt: at,
        conversationId: chat,
        dishId: dishId,
        dishName: dishName,
        tradeId: trade,
        pairedId: other,
      );

  /// The same meal, claimed by [who] at [at], with the two students' conversation.
  PracticeMeal claimedBy(MealPerson who, DateTime at, String? conversationId) =>
      _with(withdrawn: false, claimer: who, claimedAt: at, conversationId: conversationId);

  /// The same meal with nobody holding it: up for a claim again.
  PracticeMeal reopened() => _with(withdrawn: false);

  /// The same meal, taken back by its giver.
  PracticeMeal takenBack() => _with(withdrawn: true);

  /// Where it stands at [now].
  MealOfferState stateAt(DateTime now) {
    if (withdrawn) return MealOfferState.withdrawn;
    if (!now.isBefore(releaseAt)) return MealOfferState.over;
    return claimer == null ? MealOfferState.open : MealOfferState.claimed;
  }

  /// What the student [viewerId] is told about it at [now]: who claimed it, when, and the conversation only when
  /// they are its giver or the student who claimed it.
  MealOffer seenBy(String viewerId, DateTime now) {
    final bool party = viewerId == giver.id || viewerId == claimer?.id;
    return MealOffer(
      id: id,
      type: type,
      day: day,
      giver: giver,
      postedAt: postedAt,
      releaseAt: releaseAt,
      state: stateAt(now),
      claimer: party ? claimer : null,
      claimedAt: party ? claimedAt : null,
      conversationId: party ? conversationId : null,
      dishId: dishId,
      dishName: dishName,
      tradeId: party ? tradeId : null,
      pairedOfferId: party ? pairedId : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PracticeMeal &&
      other.id == id &&
      other.tenantId == tenantId &&
      other.type == type &&
      other.day == day &&
      other.giver == giver &&
      other.postedAt == postedAt &&
      other.releaseAt == releaseAt &&
      other.withdrawn == withdrawn &&
      other.claimer == claimer &&
      other.claimedAt == claimedAt &&
      other.conversationId == conversationId &&
      other.dishId == dishId &&
      other.dishName == dishName &&
      other.tradeId == tradeId &&
      other.pairedId == pairedId;

  @override
  int get hashCode => Object.hash(
        id,
        tenantId,
        type,
        day,
        giver,
        postedAt,
        releaseAt,
        withdrawn,
        claimer,
        claimedAt,
        conversationId,
        dishId,
        dishName,
        tradeId,
        pairedId,
      );

  @override
  String toString() => 'PracticeMeal($id, ${type.name}, by ${giver.id}, held by ${claimer?.id})';
}

/// The store: every meal every student gave, in memory. Only [PracticeMealsApi] changes it.
class PracticeMeals extends Notifier<List<PracticeMeal>> {
  int _made = 0;

  /// The release time of every meal that was ever in this store, by the meal's id. The store itself starts empty when
  /// the practice clock is moved (below), but the chat about a meal stays, and once the meal is 30 days past this time
  /// the chat's title says it is gone (app_router.dart).
  final Map<String, DateTime> releases = <String, DateTime>{};

  // Set afresh whenever Demo controls move the clock: the day is then played again up to the new moment, so a clock
  // set back shows none of what came later (2026-12-21: dinner cards at "Sunday 12:10 PM" after an evening start).
  @override
  List<PracticeMeal> build() {
    ref.watch(demoClockOffsetProvider);
    return const <PracticeMeal>[];
  }

  String nextId() {
    _made += 1;
    return 'meal-$_made';
  }

  PracticeMeal? byId(String id) {
    for (final PracticeMeal meal in state) {
      if (meal.id == id) return meal;
    }
    return null;
  }

  /// Puts [meal] in the store, in place of the one with its id. Nothing is told to anyone when nothing changed.
  void put(PracticeMeal meal) {
    final PracticeMeal? before = byId(meal.id);
    if (before == meal) return;
    releases[meal.id] = meal.releaseAt;
    state = List<PracticeMeal>.unmodifiable(<PracticeMeal>[
      for (final PracticeMeal m in state)
        if (m.id == meal.id) meal else m,
      if (before == null) meal,
    ]);
  }
}

final NotifierProvider<PracticeMeals, List<PracticeMeal>> practiceMealsProvider =
    NotifierProvider<PracticeMeals, List<PracticeMeal>>(PracticeMeals.new);

/// One ask as the pretend server keeps it.
@immutable
class PracticeAsk {
  const PracticeAsk({
    required this.id,
    required this.tenantId,
    required this.type,
    required this.day,
    required this.asker,
    required this.postedAt,
    required this.releaseAt,
    this.dishId,
    this.dishName,
    this.note,
    this.deleted = false,
    this.offerId,
  });

  final String id;
  final String tenantId;
  final MealType type;
  final MealDay day;
  final MealPerson asker;
  final DateTime postedAt;
  final DateTime releaseAt;
  final String? dishId;
  final String? dishName;
  final String? note;
  final bool deleted;

  /// The meal the asker got for this meal time (given to them, or claimed), once they got one.
  final String? offerId;

  PracticeAsk _with({bool? deleted, String? offerId}) => PracticeAsk(
        id: id,
        tenantId: tenantId,
        type: type,
        day: day,
        asker: asker,
        postedAt: postedAt,
        releaseAt: releaseAt,
        dishId: dishId,
        dishName: dishName,
        note: note,
        deleted: deleted ?? this.deleted,
        offerId: offerId ?? this.offerId,
      );

  PracticeAsk get removed => _with(deleted: true);

  PracticeAsk gotMeal(String offer) => _with(offerId: offer);

  MealAskState stateAt(DateTime now) {
    if (deleted) return MealAskState.deleted;
    if (offerId != null) return MealAskState.gotMeal;
    if (!now.isBefore(releaseAt)) return MealAskState.over;
    return MealAskState.open;
  }

  bool liveAt(DateTime now) => stateAt(now) == MealAskState.open;

  MealAsk seenAt(DateTime now) => MealAsk(
        id: id,
        type: type,
        day: day,
        asker: asker,
        dishId: dishId,
        dishName: dishName,
        note: note,
        postedAt: postedAt,
        releaseAt: releaseAt,
        state: stateAt(now),
        offerId: offerId,
      );

  @override
  bool operator ==(Object other) =>
      other is PracticeAsk &&
      other.id == id &&
      other.tenantId == tenantId &&
      other.type == type &&
      other.day == day &&
      other.asker == asker &&
      other.postedAt == postedAt &&
      other.releaseAt == releaseAt &&
      other.dishId == dishId &&
      other.dishName == dishName &&
      other.note == note &&
      other.deleted == deleted &&
      other.offerId == offerId;

  @override
  int get hashCode =>
      Object.hash(id, tenantId, type, day, asker, postedAt, releaseAt, dishId, dishName, note, deleted, offerId);
}

/// One trade post as the pretend server keeps it.
@immutable
class PracticeTrade {
  const PracticeTrade({
    required this.id,
    required this.tenantId,
    required this.type,
    required this.day,
    required this.owner,
    required this.haveDishId,
    required this.haveDishName,
    required this.postedAt,
    required this.releaseAt,
    this.wantDishId,
    this.wantDishName,
    this.deleted = false,
    this.partner,
    this.partnerTradeId,
    this.giveOfferId,
    this.getOfferId,
  });

  final String id;
  final String tenantId;
  final MealType type;
  final MealDay day;
  final MealPerson owner;
  final String haveDishId;
  final String haveDishName;
  final String? wantDishId;
  final String? wantDishName;
  final DateTime postedAt;
  final DateTime releaseAt;
  final bool deleted;

  /// Once paired: the other student, their own trade post when LCM paired two posts, the meal the owner gave and the
  /// meal they got.
  final MealPerson? partner;
  final String? partnerTradeId;
  final String? giveOfferId;
  final String? getOfferId;

  PracticeTrade paired({
    required MealPerson partner,
    required String give,
    required String get,
    String? partnerTradeId,
  }) =>
      PracticeTrade(
        id: id,
        tenantId: tenantId,
        type: type,
        day: day,
        owner: owner,
        haveDishId: haveDishId,
        haveDishName: haveDishName,
        postedAt: postedAt,
        releaseAt: releaseAt,
        wantDishId: wantDishId,
        wantDishName: wantDishName,
        partner: partner,
        partnerTradeId: partnerTradeId,
        giveOfferId: give,
        getOfferId: get,
      );

  /// Back up, as it was before it paired.
  PracticeTrade get reopened => PracticeTrade(
        id: id,
        tenantId: tenantId,
        type: type,
        day: day,
        owner: owner,
        haveDishId: haveDishId,
        haveDishName: haveDishName,
        postedAt: postedAt,
        releaseAt: releaseAt,
        wantDishId: wantDishId,
        wantDishName: wantDishName,
      );

  PracticeTrade get removed => PracticeTrade(
        id: id,
        tenantId: tenantId,
        type: type,
        day: day,
        owner: owner,
        haveDishId: haveDishId,
        haveDishName: haveDishName,
        postedAt: postedAt,
        releaseAt: releaseAt,
        wantDishId: wantDishId,
        wantDishName: wantDishName,
        deleted: true,
      );

  MealTradeState stateAt(DateTime now) {
    if (deleted) return MealTradeState.deleted;
    if (partner != null) return MealTradeState.paired;
    if (!now.isBefore(releaseAt)) return MealTradeState.over;
    return MealTradeState.open;
  }

  bool liveAt(DateTime now) => stateAt(now) == MealTradeState.open;

  /// What [viewerId] is told at [now]: who it paired with and the two meals only when they are one of the two.
  MealTrade seenBy(String viewerId, DateTime now) {
    final bool party = viewerId == owner.id || viewerId == partner?.id;
    return MealTrade(
      id: id,
      type: type,
      day: day,
      owner: owner,
      haveDishId: haveDishId,
      haveDishName: haveDishName,
      wantDishId: wantDishId,
      wantDishName: wantDishName,
      postedAt: postedAt,
      releaseAt: releaseAt,
      state: stateAt(now),
      partner: party ? partner : null,
      giveOfferId: party ? giveOfferId : null,
      getOfferId: party ? getOfferId : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PracticeTrade &&
      other.id == id &&
      other.tenantId == tenantId &&
      other.type == type &&
      other.day == day &&
      other.owner == owner &&
      other.haveDishId == haveDishId &&
      other.haveDishName == haveDishName &&
      other.wantDishId == wantDishId &&
      other.wantDishName == wantDishName &&
      other.postedAt == postedAt &&
      other.releaseAt == releaseAt &&
      other.deleted == deleted &&
      other.partner == partner &&
      other.partnerTradeId == partnerTradeId &&
      other.giveOfferId == giveOfferId &&
      other.getOfferId == getOfferId;

  @override
  int get hashCode => Object.hashAll(<Object?>[
        id,
        tenantId,
        type,
        day,
        owner,
        haveDishId,
        haveDishName,
        wantDishId,
        wantDishName,
        postedAt,
        releaseAt,
        deleted,
        partner,
        partnerTradeId,
        giveOfferId,
        getOfferId,
      ]);
}

/// The asks, in memory. Only [PracticeMealsApi] changes it.
class PracticeAsks extends Notifier<List<PracticeAsk>> {
  int _made = 0;

  // Set afresh whenever Demo controls move the clock: the day is then played again up to the new moment, so a clock
  // set back shows none of what came later (2026-12-21: dinner cards at "Sunday 12:10 PM" after an evening start).
  @override
  List<PracticeAsk> build() {
    ref.watch(demoClockOffsetProvider);
    return const <PracticeAsk>[];
  }

  String nextId() => 'ask-${++_made}';

  PracticeAsk? byId(String id) => state.where((PracticeAsk a) => a.id == id).firstOrNull;

  void put(PracticeAsk ask) {
    final PracticeAsk? before = byId(ask.id);
    if (before == ask) return;
    state = List<PracticeAsk>.unmodifiable(<PracticeAsk>[
      for (final PracticeAsk a in state)
        if (a.id == ask.id) ask else a,
      if (before == null) ask,
    ]);
  }
}

final NotifierProvider<PracticeAsks, List<PracticeAsk>> practiceAsksProvider =
    NotifierProvider<PracticeAsks, List<PracticeAsk>>(PracticeAsks.new);

/// The trade posts, in memory. Only [PracticeMealsApi] changes it.
class PracticeTrades extends Notifier<List<PracticeTrade>> {
  int _made = 0;

  // Set afresh whenever Demo controls move the clock: the day is then played again up to the new moment, so a clock
  // set back shows none of what came later (2026-12-21: dinner cards at "Sunday 12:10 PM" after an evening start).
  @override
  List<PracticeTrade> build() {
    ref.watch(demoClockOffsetProvider);
    return const <PracticeTrade>[];
  }

  String nextId() => 'trade-${++_made}';

  PracticeTrade? byId(String id) => state.where((PracticeTrade t) => t.id == id).firstOrNull;

  void put(PracticeTrade trade) {
    final PracticeTrade? before = byId(trade.id);
    if (before == trade) return;
    state = List<PracticeTrade>.unmodifiable(<PracticeTrade>[
      for (final PracticeTrade t in state)
        if (t.id == trade.id) trade else t,
      if (before == null) trade,
    ]);
  }
}

final NotifierProvider<PracticeTrades, List<PracticeTrade>> practiceTradesProvider =
    NotifierProvider<PracticeTrades, List<PracticeTrade>>(PracticeTrades.new);

/// One made-up meal of the day: which meal, which demo seller gives it, the time on the college's clock it appears
/// at, the dish by its name (null: the giver did not say), and, for a meal a made-up student claims first, who and
/// when.
typedef ScriptedMeal = ({
  MealType type,
  String giverId,
  MealClock posted,
  String? dish,
  (String claimerId, MealClock at)? taken,
});

/// The practice copy's day, the same every day, so a demo plays the same way twice. A meal whose time falls at or
/// after its release time is left out (Friday's lunch is released at 1:30 PM), and so is a meal that is not served
/// that day.
const List<ScriptedMeal> practiceMealScript = <ScriptedMeal>[
  (type: MealType.lunch, giverId: 's2', posted: MealClock(10, 45), dish: null, taken: null),
  (type: MealType.lunch, giverId: 's5', posted: MealClock(12, 20), dish: null, taken: ('s10', MealClock(12, 32))),
  (type: MealType.lunch, giverId: 's6', posted: MealClock(14, 5), dish: null, taken: null),
  (type: MealType.dinner, giverId: 's8', posted: MealClock(17, 15), dish: null, taken: null),
  (type: MealType.dinner, giverId: 's9', posted: MealClock(18, 40), dish: null, taken: ('s10', MealClock(18, 49))),
  (type: MealType.dinner, giverId: 's12', posted: MealClock(20, 30), dish: null, taken: null),
  (type: MealType.dinner, giverId: 's6', posted: MealClock(17, 31), dish: 'Poppers', taken: null),
  // Added 2026-12-23, at the end so the meals above keep their ids. Lunch is released at 4:30 PM and the first dinner
  // appears at 5:15 PM, so for 45 minutes there was nothing to claim. These two fill the gap, and are claimed as that
  // dinner appears, so the evening goes on as it always did.
  (
    type: MealType.dinner,
    giverId: 's11',
    posted: MealClock(16, 0),
    dish: 'Schnitzel Sandwich',
    taken: ('s1', MealClock(17, 15)),
  ),
  (type: MealType.dinner, giverId: 's7', posted: MealClock(16, 25), dish: null, taken: ('s5', MealClock(17, 15))),
];

/// The id of the [index]th scripted meal (counting from 1) on [day]: "meal-20260929-1".
String scriptedMealId(MealDay day, int index) => 'meal-${day.compact}-$index';

/// One made-up ask of the day: which meal, who asks, when, the dish by its name (null: any dish) and a note.
typedef ScriptedAsk = ({MealType type, String askerId, MealClock posted, String? dish, String? note});

/// The made-up asks, the same every day. Shmuel's comes first, so a student who gives lunch in the morning sees
/// Home's Wanted card at once.
const List<ScriptedAsk> practiceAskScript = <ScriptedAsk>[
  (type: MealType.lunch, askerId: 's3', posted: MealClock(11, 10), dish: null, note: 'Between two labs today.'),
  (type: MealType.lunch, askerId: 's11', posted: MealClock(13, 15), dish: 'Teriyaki Salmon', note: null),
  (type: MealType.dinner, askerId: 's4', posted: MealClock(17, 40), dish: null, note: null),
];

/// One made-up trade post of the day: which meal, whose, when, the dish they have and want (by name; null wants
/// anything else), and a made-up student who taps "Trade" on it later.
typedef ScriptedTrade = ({
  MealType type,
  String ownerId,
  MealClock posted,
  String have,
  String? want,
  String? takerId,
  MealClock? taken,
});

/// The made-up trades, the same every day: one waits for a student with Teriyaki Salmon, one is taken by a made-up
/// student 45 minutes after it went up, and one waits all evening.
const List<ScriptedTrade> practiceTradeScript = <ScriptedTrade>[
  (
    type: MealType.lunch,
    ownerId: 's7',
    posted: MealClock(11, 30),
    have: '2 Slices of Pizza',
    want: 'Teriyaki Salmon',
    takerId: null,
    taken: null,
  ),
  (
    type: MealType.lunch,
    ownerId: 's12',
    posted: MealClock(12, 5),
    have: 'Baked Ziti',
    want: null,
    takerId: 's1',
    taken: MealClock(12, 50),
  ),
  (
    type: MealType.dinner,
    ownerId: 's3',
    posted: MealClock(18, 10),
    have: 'Burgers & Fries',
    want: 'Chicken Shawarma',
    takerId: null,
    taken: null,
  ),
];

/// The ids of the scripted asks and trades on [day].
String scriptedAskId(MealDay day, int index) => 'ask-${day.compact}-$index';
String scriptedTradeId(MealDay day, int index) => 'trade-${day.compact}-$index';

MealPerson _person(Account account) => MealPerson(id: account.id, name: account.displayName);

/// The moment the college's clock shows [clock] on [day].
DateTime _onDay(MealDay day, MealClock clock) => collegeInstant(day.year, day.month, day.day, clock.hour, clock.minute);

class PracticeMealsApi implements MealsApi {
  PracticeMealsApi(this._ref) {
    _ref.onDispose(() {
      for (final Timer timer in _timers) {
        timer.cancel();
      }
    });
  }

  final Ref _ref;
  final List<Timer> _timers = <Timer>[];

  DateTime get _now => _ref.read(demoClockProvider)();

  /// The student whose own press is being answered right now (taking a trade, posting one that pairs at once), or
  /// null: their notice of it shows no banner.
  String? _pressing;

  Failed? get _networkFailure => demoNetworkFailure(_ref.read(demoConnectionProvider));

  PracticeMeals get _store => _ref.read(practiceMealsProvider.notifier);
  PracticeAsks get _asks => _ref.read(practiceAsksProvider.notifier);
  PracticeTrades get _trades => _ref.read(practiceTradesProvider.notifier);
  PracticeMenu get _menu => _ref.read(practiceMenuProvider.notifier);

  /// The signed-in STUDENT, or null (nobody, or college staff: staff are not on the meal plan; a developer is a
  /// student and is).
  Account? get _me {
    final Account? me = _ref.read(currentAccountProvider);
    return me == null || me.role.usesDashboardOnly ? null : me;
  }

  /// The meal [id] as the store holds it NOW, in [me]'s college, or null. Read fresh on every request.
  PracticeMeal? _find(String id, Account me) {
    final PracticeMeal? meal = _store.byId(id);
    return meal == null || meal.tenantId != me.tenantId ? null : meal;
  }

  /// Today's menu of [tenantId] on [day] for [type].
  List<MealDish> _menuOf(String tenantId, MealDay day, MealType type) =>
      dishesOf(_menu.todayAt(tenantId, day), type);

  /// The dish of today's [type] menu named [name], or null.
  MealDish? _dishNamed(String tenantId, MealDay day, MealType type, String name) =>
      _menuOf(tenantId, day, type).where((MealDish d) => d.name == name).firstOrNull;

  /// Brings the made-up day up to [now]: every scripted meal, ask and trade whose time has come is in the stores, the
  /// made-up students have done what they do. Called first by every request, so the stores are always the day as it
  /// stands at that moment. Calling it twice for the same moment changes nothing.
  void _sync(DateTime now) {
    final MealDay day = MealDay.at(now);
    final List<MealPeriod> periods = mealPeriodsOn(day, tenantId: landerCollegeId, now: now);
    MealPeriod? periodOf(MealType type) => periods.where((MealPeriod p) => p.type == type).firstOrNull;
    for (int i = 0; i < practiceMealScript.length; i++) {
      final ScriptedMeal scripted = practiceMealScript[i];
      final MealPeriod? period = periodOf(scripted.type);
      if (period == null) continue;
      final DateTime posted = _onDay(day, scripted.posted);
      if (posted.isAfter(now) || !posted.isBefore(period.releaseAt)) continue;
      final String id = scriptedMealId(day, i + 1);
      PracticeMeal? meal = _store.byId(id);
      if (meal == null) {
        final Account? giver = demoPersonById(scripted.giverId);
        if (giver == null) continue;
        final String? named = scripted.dish;
        final MealDish? dish = named == null
            ? null
            : _dishNamed(landerCollegeId, day, scripted.type, named) ??
                _menuOf(landerCollegeId, day, scripted.type).firstOrNull;
        meal = PracticeMeal(
          id: id,
          tenantId: landerCollegeId,
          type: scripted.type,
          day: day,
          giver: _person(giver),
          postedAt: posted,
          releaseAt: period.releaseAt,
          dishId: dish?.id,
          dishName: dish?.name,
        );
        _store.put(meal);
        _tellAskers(meal, now);
      }
      // The made-up student who sometimes claims first. (Nobody reads a chat between two made-up students, so no
      // line is written for it.)
      final (String claimerId, MealClock at)? taken = scripted.taken;
      final Account? claimer = taken == null ? null : demoPersonById(taken.$1);
      if (taken == null || claimer == null || meal.claimer != null || meal.withdrawn) continue;
      final DateTime at = _onDay(day, taken.$2);
      if (at.isAfter(now) || !at.isBefore(period.releaseAt)) continue;
      _store.put(meal.claimedBy(_person(claimer), at, null));
    }
    for (int i = 0; i < practiceAskScript.length; i++) {
      final ScriptedAsk scripted = practiceAskScript[i];
      final MealPeriod? period = periodOf(scripted.type);
      if (period == null) continue;
      final DateTime posted = _onDay(day, scripted.posted);
      if (posted.isAfter(now) || !posted.isBefore(period.releaseAt)) continue;
      final String id = scriptedAskId(day, i + 1);
      if (_asks.byId(id) != null) continue;
      final Account? asker = demoPersonById(scripted.askerId);
      if (asker == null) continue;
      final MealDish? dish =
          scripted.dish == null ? null : _dishNamed(landerCollegeId, day, scripted.type, scripted.dish!);
      _asks.put(
        PracticeAsk(
          id: id,
          tenantId: landerCollegeId,
          type: scripted.type,
          day: day,
          asker: _person(asker),
          postedAt: posted,
          releaseAt: period.releaseAt,
          dishId: dish?.id,
          dishName: dish?.name,
          note: scripted.note,
        ),
      );
    }
    for (int i = 0; i < practiceTradeScript.length; i++) {
      final ScriptedTrade scripted = practiceTradeScript[i];
      final MealPeriod? period = periodOf(scripted.type);
      if (period == null) continue;
      final DateTime posted = _onDay(day, scripted.posted);
      if (posted.isAfter(now) || !posted.isBefore(period.releaseAt)) continue;
      final String id = scriptedTradeId(day, i + 1);
      final Account? owner = demoPersonById(scripted.ownerId);
      if (owner == null) continue;
      PracticeTrade? trade = _trades.byId(id);
      if (trade == null) {
        final List<MealDish> menu = _menuOf(landerCollegeId, day, scripted.type);
        if (menu.isEmpty) continue;
        final MealDish? wanted =
            scripted.want == null ? null : _dishNamed(landerCollegeId, day, scripted.type, scripted.want!);
        // A dish not served today is replaced by the first one that is and that no scripted trade of this meal has or
        // wants, so the day's trades behave the same on every meal day (2026-12-21: on a Monday or a Wednesday, where
        // the lunch pizza and ziti are not served, the replacement was the dish another trade wanted, and the two
        // scripted lunch trades paired with each other at once, leaving no Trade card at 12:10).
        final Set<String> scriptedNames = <String>{
          for (final ScriptedTrade t in practiceTradeScript)
            if (t.type == scripted.type) ...<String>[t.have, ?t.want],
        };
        // Nor one an earlier trade of this meal already stands in with: two scripted lunch trades both gave "Baked
        // Salmon" on a Monday or a Wednesday (round 4 R9).
        final Set<String> standIns = <String>{
          for (int j = 0; j < i; j++)
            if (practiceTradeScript[j].type == scripted.type)
              ?_trades.byId(scriptedTradeId(day, j + 1))?.haveDishName,
        };
        final MealDish have = _dishNamed(landerCollegeId, day, scripted.type, scripted.have) ??
            menu.firstWhere(
              (MealDish d) => d.id != wanted?.id && !scriptedNames.contains(d.name) && !standIns.contains(d.name),
              orElse: () => menu.firstWhere((MealDish d) => d.id != wanted?.id, orElse: () => menu.first),
            );
        trade = PracticeTrade(
          id: id,
          tenantId: landerCollegeId,
          type: scripted.type,
          day: day,
          owner: _person(owner),
          haveDishId: have.id,
          haveDishName: have.name,
          wantDishId: wanted?.id == have.id ? null : wanted?.id,
          wantDishName: wanted?.id == have.id ? null : wanted?.name,
          postedAt: posted,
          releaseAt: period.releaseAt,
        );
        _trades.put(trade);
        _pairIfFits(trade, posted);
        trade = _trades.byId(id)!;
      }
      final MealClock? taken = scripted.taken;
      final Account? taker = scripted.takerId == null ? null : demoPersonById(scripted.takerId!);
      if (taken == null || taker == null || !trade.liveAt(now)) continue;
      final DateTime at = _onDay(day, taken);
      if (at.isAfter(now) || !at.isBefore(period.releaseAt)) continue;
      final MealDish? give = _menuOf(landerCollegeId, day, trade.type)
          .where((MealDish d) => d.id != trade!.haveDishId && (trade.wantDishId == null || d.id == trade.wantDishId))
          .firstOrNull;
      if (give == null) continue;
      _pairByTap(trade, _person(taker), give, at);
    }
  }

  @override
  Future<MealsAnswer<MealsToday>> today() async {
    final Account? me = _me;
    if (me == null) return const MealsAnswer<MealsToday>.refused(mealsForStudents);
    final DateTime now = _now;
    _sync(now);
    final MealDay day = MealDay.at(now);
    final List<PracticeMeal> todays = <PracticeMeal>[
      for (final PracticeMeal meal in _ref.read(practiceMealsProvider))
        if (meal.tenantId == me.tenantId && meal.day == day) meal,
    ];
    final List<PracticeAsk> asks = <PracticeAsk>[
      for (final PracticeAsk ask in _ref.read(practiceAsksProvider))
        if (ask.tenantId == me.tenantId && ask.day == day) ask,
    ];
    final List<PracticeTrade> trades = <PracticeTrade>[
      for (final PracticeTrade trade in _ref.read(practiceTradesProvider))
        if (trade.tenantId == me.tenantId && trade.day == day) trade,
    ];
    return MealsAnswer<MealsToday>.of(
      MealsToday(
        now: now,
        day: day,
        periods: mealPeriodsOn(day, tenantId: me.tenantId, now: now),
        offers: List<MealOffer>.unmodifiable(<MealOffer>[
          for (final PracticeMeal meal in todays)
            if (meal.giver.id != me.id && meal.stateAt(now) == MealOfferState.open) meal.seenBy(me.id, now),
        ]),
        myOffers: List<MealOffer>.unmodifiable(<MealOffer>[
          for (final PracticeMeal meal in todays)
            if (meal.giver.id == me.id) meal.seenBy(me.id, now),
        ]),
        myClaims: List<MealOffer>.unmodifiable(<MealOffer>[
          for (final PracticeMeal meal in todays)
            if (meal.claimer?.id == me.id) meal.seenBy(me.id, now),
        ]),
        menu: _menu.todayAt(me.tenantId, day),
        asks: List<MealAsk>.unmodifiable(<MealAsk>[
          for (final PracticeAsk ask in asks)
            if (ask.asker.id != me.id && ask.liveAt(now)) ask.seenAt(now),
        ]),
        trades: List<MealTrade>.unmodifiable(<MealTrade>[
          for (final PracticeTrade trade in trades)
            if (trade.owner.id != me.id && trade.liveAt(now)) trade.seenBy(me.id, now),
        ]),
        myAsks: List<MealAsk>.unmodifiable(<MealAsk>[
          for (final PracticeAsk ask in asks)
            if (ask.asker.id == me.id) ask.seenAt(now),
        ]),
        myTrades: List<MealTrade>.unmodifiable(<MealTrade>[
          for (final PracticeTrade trade in trades)
            if (trade.owner.id == me.id) trade.seenBy(me.id, now),
        ]),
      ),
    );
  }

  /// The period of [type] on [day] at [me]'s college, or the refusal that says why there is none to use now.
  ({MealPeriod? period, NotAllowed? refusal}) _openPeriod(Account me, MealDay day, MealType type, DateTime now) {
    final List<MealPeriod> periods = mealPeriodsOn(day, tenantId: me.tenantId, now: now);
    final MealPeriod? period = periods.where((MealPeriod p) => p.type == type).firstOrNull;
    if (period == null) {
      return (period: null, refusal: mealNotServed(type, day, anyMealThatDay: periods.isNotEmpty));
    }
    if (!period.open) return (period: null, refusal: mealAlreadyFree(type, period.releaseAt));
    return (period: period, refusal: null);
  }

  /// True when [studentId] gave their [type] meal on [day] (one they took back, or a trade that was canceled, does
  /// not count).
  bool _gave(String studentId, MealDay day, MealType type) => _ref.read(practiceMealsProvider).any(
        (PracticeMeal m) => m.giver.id == studentId && m.day == day && m.type == type && !m.withdrawn,
      );

  /// [studentId]'s live trade post for [type] on [day], or null.
  PracticeTrade? _liveTradeOf(String studentId, MealDay day, MealType type, DateTime now) =>
      _ref.read(practiceTradesProvider).where(
            (PracticeTrade t) => t.owner.id == studentId && t.day == day && t.type == type && t.liveAt(now),
          ).firstOrNull;

  /// [studentId]'s live ask for [type] on [day], or null.
  PracticeAsk? _liveAskOf(String studentId, MealDay day, MealType type, DateTime now) =>
      _ref.read(practiceAsksProvider).where(
            (PracticeAsk a) => a.asker.id == studentId && a.day == day && a.type == type && a.liveAt(now),
          ).firstOrNull;

  /// The meals [studentId] holds on [day], as they stand at [now].
  List<MealOffer> _heldById(String studentId, String tenantId, MealDay day, DateTime now) => <MealOffer>[
        for (final PracticeMeal meal in _ref.read(practiceMealsProvider))
          if (meal.claimer?.id == studentId && meal.day == day && meal.tenantId == tenantId)
            meal.seenBy(studentId, now),
      ];

  @override
  Future<Outcome> offer(MealType type, {String? dishId}) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Account? me = _me;
    if (me == null) return mealsForStudents;
    final DateTime now = _now;
    _sync(now);
    final MealDay day = MealDay.at(now);
    final ({MealPeriod? period, NotAllowed? refusal}) open = _openPeriod(me, day, type, now);
    final MealPeriod? period = open.period;
    if (period == null) return open.refusal!;
    // A meal the student took back does not count: they changed their mind, and may change it again.
    if (_gave(me.id, day, type)) return alreadyGave(type);
    if (_liveTradeOf(me.id, day, type, now) != null) return giveWhileTrading(type);
    MealDish? dish;
    if (dishId != null) {
      dish = dishById(_menuOf(me.tenantId, day, type), dishId);
      if (dish == null) return dishNotOnMenu(type);
    }
    final PracticeMeal meal = PracticeMeal(
      id: _store.nextId(),
      tenantId: me.tenantId,
      type: type,
      day: day,
      giver: _person(me),
      postedAt: now,
      releaseAt: period.releaseAt,
      dishId: dish?.id,
      dishName: dish?.name,
    );
    _store.put(meal);
    _tellAskers(meal, now);
    _claimSoon(meal);
    return Succeeded(id: meal.id);
  }

  /// Tells every student with a live ask [meal] fits (the same meal; any dish, or that dish) that it is up, once.
  void _tellAskers(PracticeMeal meal, DateTime now) {
    for (final PracticeAsk ask in _ref.read(practiceAsksProvider)) {
      if (ask.tenantId != meal.tenantId || ask.day != meal.day || ask.type != meal.type) continue;
      if (!ask.liveAt(now) || ask.asker.id == meal.giver.id) continue;
      if (ask.dishId != null && ask.dishId != meal.dishId) continue;
      _ref.read(notificationsStoreProvider.notifier).mealFitsAsk(
            studentId: ask.asker.id,
            giverId: meal.giver.id,
            giverName: meal.giver.name,
            meal: meal.type.word,
            mealTitle: mealChatTitle(meal.type, meal.day),
          );
    }
  }

  @override
  Future<Outcome> withdraw(String offerId) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Account? me = _me;
    if (me == null) return mealsForStudents;
    final DateTime now = _now;
    _sync(now);
    final PracticeMeal? meal = _find(offerId, me);
    if (meal == null) return mealGone;
    if (meal.giver.id != me.id) return onlyGiverTakesBack;
    if (meal.withdrawn) return alreadyTakenBack;
    if (meal.claimer != null) return alreadyClaimedBy(meal.claimer!.name);
    if (!now.isBefore(meal.releaseAt)) return mealAlreadyEnded(meal.releaseAt);
    _store.put(meal.takenBack());
    return const Succeeded();
  }

  @override
  Future<Outcome> claim(String offerId) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Account? me = _me;
    if (me == null) return mealsForStudents;
    final DateTime now = _now;
    _sync(now);
    final PracticeMeal? meal = _find(offerId, me);
    if (meal == null) return mealGone;
    if (meal.giver.id == me.id) return mealIsYourOwn;
    if (meal.withdrawn) return giverTookItBack(meal.giver.name);
    if (!now.isBefore(meal.releaseAt)) return mealAlreadyFree(meal.type, meal.releaseAt);
    // First wins: whoever holds it now keeps it. (Pressing Claim twice on a meal you already hold is not a refusal.)
    if (meal.claimer != null) return meal.claimer!.id == me.id ? Succeeded(id: offerId) : someoneWasFaster;
    // RULE: one claim (rule_one_claim.dart).
    final NotAllowed? holdsOne = oneClaimPerMeal(_heldBy(me, meal.day, now), meal.type);
    if (holdsOne != null) return holdsOne;
    _recordClaim(meal, _person(me), now);
    return Succeeded(id: offerId);
  }

  /// The meals [me] holds on [day], as they stand at [now].
  List<MealOffer> _heldBy(Account me, MealDay day, DateTime now) => _heldById(me.id, me.tenantId, day, now);

  /// [who] now holds [meal]: LCM writes the line in the two students' chat (made if they have none), the store
  /// changes, and the giver is told. The student's live ask for that meal time closes: they have a meal now.
  void _recordClaim(PracticeMeal meal, MealPerson who, DateTime now) {
    final String conversationId = _ref.read(messagesWritesProvider).statusLine(
          firstId: meal.giver.id,
          firstName: meal.giver.name,
          secondId: who.id,
          secondName: who.name,
          subject: mealChatSubject(offerId: meal.id, type: meal.type, day: meal.day),
          text: claimedLine(giver: meal.giver.name, receiver: who.name, type: meal.type, day: meal.day, claimedAt: now),
          causedBy: who.id,
        );
    _store.put(meal.claimedBy(who, now, conversationId));
    _closeAsk(who.id, meal.day, meal.type, meal.id, now);
    _ref.read(notificationsStoreProvider.notifier).mealClaimed(
          giverId: meal.giver.id,
          claimerId: who.id,
          claimerName: who.name,
          meal: meal.type.word,
          mealTitle: mealChatTitle(meal.type, meal.day),
          passRoute: RoutePaths.mealPass(meal.id),
          conversationId: conversationId,
        );
  }

  /// [studentId] got the meal [offerId] for [type] on [day]: their live ask for it closes.
  void _closeAsk(String studentId, MealDay day, MealType type, String offerId, DateTime now) {
    final PracticeAsk? ask = _liveAskOf(studentId, day, type, now);
    if (ask != null) _asks.put(ask.gotMeal(offerId));
  }

  /// RULE: a claimer may release (approved in a blanket way on 2026-12-16; kept apart so it is easy to take out).
  /// TO REMOVE IT: answer every call here with a refusal, and take "Release this meal" off the pass
  /// (presentation/meal_release.dart and its one line in meal_pass_screen.dart).
  @override
  Future<Outcome> release(String offerId) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Account? me = _me;
    if (me == null) return mealsForStudents;
    final DateTime now = _now;
    _sync(now);
    final PracticeMeal? meal = _find(offerId, me);
    if (meal == null) return mealGone;
    if (meal.claimer?.id != me.id) return onlyClaimerReleases;
    // A trade's meal is not released: the trade is canceled instead, which hands both meals back (the server's rule).
    if (meal.pairedId != null) return partOfATrade;
    // Past its release time there is nothing to give back: the meal is free for everyone anyway.
    if (!now.isBefore(meal.releaseAt)) return mealAlreadyEnded(meal.releaseAt);
    _store.put(meal.reopened());
    final String conversationId = _ref.read(messagesWritesProvider).statusLine(
          firstId: meal.giver.id,
          firstName: meal.giver.name,
          secondId: me.id,
          secondName: me.displayName,
          subject: mealChatSubject(offerId: meal.id, type: meal.type, day: meal.day),
          text: releasedLine(receiver: me.displayName, type: meal.type, day: meal.day, releaseAt: meal.releaseAt),
          causedBy: me.id,
        );
    _ref.read(notificationsStoreProvider.notifier).mealReleased(
          giverId: meal.giver.id,
          claimerId: me.id,
          claimerName: me.displayName,
          meal: meal.type.word,
          mealTitle: mealChatTitle(meal.type, meal.day),
          conversationId: conversationId,
        );
    return const Succeeded();
  }

  @override
  Future<MealsAnswer<MealPass>> pass(String offerId) async {
    final Account? me = _me;
    if (me == null) return const MealsAnswer<MealPass>.refused(mealsForStudents);
    final DateTime now = _now;
    _sync(now);
    final PracticeMeal? meal = _find(offerId, me);
    if (meal == null) return const MealsAnswer<MealPass>.refused(mealGone);
    final MealPerson? claimer = meal.claimer;
    final DateTime? claimedAt = meal.claimedAt;
    final bool party = me.id == meal.giver.id || me.id == claimer?.id;
    if (claimer == null || claimedAt == null || meal.withdrawn) {
      // Only its giver learns that nobody holds it; anyone else learns nothing about it.
      return MealsAnswer<MealPass>.refused(me.id == meal.giver.id ? nobodyHoldsIt : passIsForTheTwo);
    }
    if (!party) return const MealsAnswer<MealPass>.refused(passIsForTheTwo);
    return MealsAnswer<MealPass>.of(
      MealPass(
        offerId: meal.id,
        giver: meal.giver,
        receiver: claimer,
        type: meal.type,
        day: meal.day,
        claimedAt: claimedAt,
        goodUntil: meal.releaseAt,
        now: now,
        dishName: meal.dishName,
        pairedOfferId: meal.pairedId,
      ),
    );
  }

  /// After [simulatedClaimDelay], a simulated student of the giver's college claims [meal], so the giver's side can
  /// be shown on one phone. Nothing when the simulated students are switched off, or the meal is no longer up by
  /// then (taken back, claimed by someone else, or over).
  void _claimSoon(PracticeMeal meal) {
    // appIsDemo first: a compile-time constant, so the server build drops the simulated students' names.
    if (!appIsDemo || !_ref.read(simulatedStudentsProvider) || isSimulatedPerson(meal.giver.id)) return;
    final List<Account> pool = <Account>[
      for (final Account a in simulatedSellers)
        if (a.tenantId == meal.tenantId && a.id != meal.giver.id) a,
    ];
    if (pool.isEmpty) return;
    // The same meal always draws the same simulated student, so a demo plays the same way twice.
    final Account taker = pool[fnv1a32(meal.id) % pool.length];
    _timers.add(
      Timer(simulatedClaimDelay, () {
        if (!_ref.read(simulatedStudentsProvider)) return;
        final PracticeMeal? fresh = _store.byId(meal.id);
        final DateTime now = _now;
        if (fresh == null || fresh.stateAt(now) != MealOfferState.open) return;
        _recordClaim(fresh, _person(taker), now);
      }),
    );
  }

  // ─── Asking for a meal ──────────────────────────────────────────────────────────────────────────────────────────

  @override
  Future<Outcome> ask(MealType type, {String? dishId, String? note}) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Account? me = _me;
    if (me == null) return mealsForStudents;
    final DateTime now = _now;
    _sync(now);
    final MealDay day = MealDay.at(now);
    final ({MealPeriod? period, NotAllowed? refusal}) open = _openPeriod(me, day, type, now);
    final MealPeriod? period = open.period;
    if (period == null) return open.refusal!;
    if (_liveAskOf(me.id, day, type, now) != null) return alreadyAsked(type);
    if (oneClaimPerMeal(_heldBy(me, day, now), type) != null) return alreadyHaveMeal(type);
    MealDish? dish;
    if (dishId != null) {
      dish = dishById(_menuOf(me.tenantId, day, type), dishId);
      if (dish == null) return dishNotOnMenu(type);
    }
    final String? words = note?.trim();
    if (words != null && words.length > askNoteMaxLength) {
      // The server's words for the same rule (meals.postMealAsk).
      return Invalid(<String, String>{'note': 'Keep the note to $askNoteMaxLength letters or fewer.'});
    }
    final PracticeAsk ask = PracticeAsk(
      id: _asks.nextId(),
      tenantId: me.tenantId,
      type: type,
      day: day,
      asker: _person(me),
      postedAt: now,
      releaseAt: period.releaseAt,
      dishId: dish?.id,
      dishName: dish?.name,
      note: words == null || words.isEmpty ? null : words,
    );
    _asks.put(ask);
    _answerSoon(ask);
    return Succeeded(id: ask.id);
  }

  @override
  Future<Outcome> deleteAsk(String askId) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Account? me = _me;
    if (me == null) return mealsForStudents;
    final DateTime now = _now;
    _sync(now);
    final PracticeAsk? ask = _asks.byId(askId);
    if (ask == null || ask.tenantId != me.tenantId) return askGone;
    if (ask.asker.id != me.id) return onlyAskerDeletes;
    if (!ask.liveAt(now)) return askGone;
    _asks.put(ask.removed);
    return const Succeeded();
  }

  @override
  Future<Outcome> giveToAsk(String askId, {String? dishId}) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Account? me = _me;
    if (me == null) return mealsForStudents;
    final DateTime now = _now;
    _sync(now);
    final Outcome result = _give(_asks.byId(askId), _person(me), me.tenantId, dishId, now);
    return result;
  }

  /// [giver] gives their meal to [ask] at [now]: checked against the ask, the giver and the asker as they stand NOW.
  Outcome _give(PracticeAsk? ask, MealPerson giver, String tenantId, String? dishId, DateTime now) {
    if (ask == null || ask.tenantId != tenantId) return askGone;
    if (ask.asker.id == giver.id) return askIsYourOwn;
    if (ask.offerId != null) return askAnswered;
    if (!ask.liveAt(now)) return ask.deleted ? askGone : mealAlreadyFree(ask.type, ask.releaseAt);
    if (_gave(giver.id, ask.day, ask.type)) return alreadyGave(ask.type);
    if (_liveTradeOf(giver.id, ask.day, ask.type, now) != null) return giveWhileTrading(ask.type);
    if (oneClaimPerMeal(_heldById(ask.asker.id, tenantId, ask.day, now), ask.type) != null) {
      return askerHasMeal(ask.asker.name, ask.type);
    }
    // An ask that named a dish is given as that dish; for "Any dish" the giver says what they ordered, if they know.
    String? dishName;
    String? dish = ask.dishId ?? dishId;
    if (ask.dishId != null) {
      dishName = ask.dishName;
    } else if (dish != null) {
      final MealDish? found = dishById(_menuOf(tenantId, ask.day, ask.type), dish);
      if (found == null) return dishNotOnMenu(ask.type);
      dishName = found.name;
    }
    if (dishName == null) dish = null;
    final PracticeMeal meal = PracticeMeal(
      id: _store.nextId(),
      tenantId: tenantId,
      type: ask.type,
      day: ask.day,
      giver: giver,
      postedAt: now,
      releaseAt: ask.releaseAt,
      dishId: dish,
      dishName: dishName,
    );
    final String conversationId = _ref.read(messagesWritesProvider).statusLine(
          firstId: giver.id,
          firstName: giver.name,
          secondId: ask.asker.id,
          secondName: ask.asker.name,
          subject: mealChatSubject(offerId: meal.id, type: meal.type, day: meal.day),
          text: givenToAskLine(giver: giver.name, receiver: ask.asker.name, type: meal.type, day: meal.day, at: now),
          causedBy: giver.id,
        );
    _store.put(meal.claimedBy(ask.asker, now, conversationId));
    _asks.put(ask.gotMeal(meal.id));
    _ref.read(notificationsStoreProvider.notifier).mealGivenToYou(
          askerId: ask.asker.id,
          giverId: giver.id,
          giverName: giver.name,
          meal: meal.type.word,
          dish: meal.dishName,
          passRoute: RoutePaths.mealPass(meal.id),
          conversationId: conversationId,
        );
    return Succeeded(id: meal.id);
  }

  /// After [simulatedClaimDelay], a simulated student of the asker's college who has not given that meal gives the
  /// asker theirs, so the asker's side (the notice, the pass) can be shown. Nothing when the simulated students are
  /// switched off, or the ask is no longer live by then.
  void _answerSoon(PracticeAsk ask) {
    if (!appIsDemo || !_ref.read(simulatedStudentsProvider) || isSimulatedPerson(ask.asker.id)) return;
    _timers.add(
      Timer(simulatedClaimDelay, () {
        if (!_ref.read(simulatedStudentsProvider)) return;
        final DateTime now = _now;
        final PracticeAsk? fresh = _asks.byId(ask.id);
        if (fresh == null || !fresh.liveAt(now)) return;
        // Only a student who can really give now: not one who already gave that meal, and not one with a trade up
        // for it (the give is refused then, and the ask used to wait forever at 12:10, when Eitan's and Gavriel's
        // lunch trades are up; found 2026-12-20).
        final List<Account> pool = <Account>[
          for (final Account a in simulatedSellers)
            if (a.tenantId == ask.tenantId &&
                a.id != ask.asker.id &&
                !_gave(a.id, ask.day, ask.type) &&
                _liveTradeOf(a.id, ask.day, ask.type, now) == null)
              a,
        ];
        if (pool.isEmpty) return;
        final Account giver = pool[fnv1a32(ask.id) % pool.length];
        final List<MealDish> menu = _menuOf(ask.tenantId, ask.day, ask.type);
        _give(fresh, _person(giver), ask.tenantId, menu.isEmpty ? null : menu.first.id, now);
      }),
    );
  }

  // ─── Trading a meal ─────────────────────────────────────────────────────────────────────────────────────────────

  @override
  Future<Outcome> postTrade(
    MealType type, {
    required String haveDishId,
    String? wantDishId,
  }) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Account? me = _me;
    if (me == null) return mealsForStudents;
    final DateTime now = _now;
    _sync(now);
    final MealDay day = MealDay.at(now);
    final ({MealPeriod? period, NotAllowed? refusal}) open = _openPeriod(me, day, type, now);
    final MealPeriod? period = open.period;
    if (period == null) return open.refusal!;
    if (_liveTradeOf(me.id, day, type, now) != null) return alreadyTrading(type);
    final bool giving = _ref.read(practiceMealsProvider).any(
          (PracticeMeal m) =>
              m.giver.id == me.id && m.day == day && m.type == type && m.stateAt(now) == MealOfferState.open,
        );
    if (giving) return tradeWhileGiving(type);
    if (_gave(me.id, day, type)) return alreadyGave(type);
    final List<MealDish> menu = _menuOf(me.tenantId, day, type);
    final MealDish? have = dishById(menu, haveDishId);
    if (have == null) return dishNotOnMenu(type);
    MealDish? want;
    if (wantDishId != null) {
      want = dishById(menu, wantDishId);
      if (want == null) return dishNotOnMenu(type);
      if (want.id == have.id) return sameDishTrade;
    }
    final PracticeTrade trade = PracticeTrade(
      id: _trades.nextId(),
      tenantId: me.tenantId,
      type: type,
      day: day,
      owner: _person(me),
      haveDishId: have.id,
      haveDishName: have.name,
      wantDishId: want?.id,
      wantDishName: want?.name,
      postedAt: now,
      releaseAt: period.releaseAt,
    );
    _trades.put(trade);
    _pressing = me.id;
    final bool paired = _pairIfFits(trade, now);
    _pressing = null;
    if (!paired) _takeSoon(trade);
    return Succeeded(id: trade.id);
  }

  /// True when [a] takes what [b] has: the dish [a] wants, or any other dish when [a] wants anything else.
  static bool _takes(PracticeTrade a, PracticeTrade b) =>
      a.wantDishId == null ? a.haveDishId != b.haveDishId : a.wantDishId == b.haveDishId;

  /// LCM's own pairing, when [trade] goes up: the OLDEST live post of the same college, day and meal that has what
  /// [trade] wants and wants what [trade] has. Found, the two are paired at once. True when it paired.
  bool _pairIfFits(PracticeTrade trade, DateTime now) {
    final List<PracticeTrade> fits = <PracticeTrade>[
      for (final PracticeTrade other in _ref.read(practiceTradesProvider))
        if (other.id != trade.id &&
            other.owner.id != trade.owner.id &&
            other.tenantId == trade.tenantId &&
            other.day == trade.day &&
            other.type == trade.type &&
            other.liveAt(now) &&
            _takes(trade, other) &&
            _takes(other, trade))
          other,
    ]..sort((PracticeTrade a, PracticeTrade b) => a.postedAt.compareTo(b.postedAt));
    if (fits.isEmpty) return false;
    final PracticeTrade older = fits.first;
    _pair(older: older, newer: trade, at: now);
    return true;
  }

  /// Two meals given to each other in one step: [older]'s owner gives their dish to [newer]'s owner and the other
  /// way round. Both posts are paired, the line is written in the two students' chat, and both are told.
  void _pair({required PracticeTrade older, required PracticeTrade newer, required DateTime at}) {
    final PracticeMeal first = PracticeMeal(
      id: _store.nextId(),
      tenantId: older.tenantId,
      type: older.type,
      day: older.day,
      giver: older.owner,
      postedAt: at,
      releaseAt: older.releaseAt,
      dishId: older.haveDishId,
      dishName: older.haveDishName,
    );
    final PracticeMeal second = PracticeMeal(
      id: _store.nextId(),
      tenantId: newer.tenantId,
      type: newer.type,
      day: newer.day,
      giver: newer.owner,
      postedAt: at,
      releaseAt: newer.releaseAt,
      dishId: newer.haveDishId,
      dishName: newer.haveDishName,
    );
    _trades.put(older.paired(partner: newer.owner, give: first.id, get: second.id, partnerTradeId: newer.id));
    _trades.put(newer.paired(partner: older.owner, give: second.id, get: first.id, partnerTradeId: older.id));
    _recordTrade(first, second, trade: older.id, at: at, causedBy: newer.owner.id);
  }

  /// [taker] taps "Trade" on [trade] and gives [give]: two meals given to each other in one step.
  void _pairByTap(PracticeTrade trade, MealPerson taker, MealDish give, DateTime at) {
    final PracticeMeal first = PracticeMeal(
      id: _store.nextId(),
      tenantId: trade.tenantId,
      type: trade.type,
      day: trade.day,
      giver: trade.owner,
      postedAt: at,
      releaseAt: trade.releaseAt,
      dishId: trade.haveDishId,
      dishName: trade.haveDishName,
    );
    final PracticeMeal second = PracticeMeal(
      id: _store.nextId(),
      tenantId: trade.tenantId,
      type: trade.type,
      day: trade.day,
      giver: taker,
      postedAt: at,
      releaseAt: trade.releaseAt,
      dishId: give.id,
      dishName: give.name,
    );
    _trades.put(trade.paired(partner: taker, give: first.id, get: second.id));
    _recordTrade(first, second, trade: trade.id, at: at, causedBy: taker.id);
  }

  /// Puts the two meals of a trade in the store, each held by the other's giver, linked to each other and to [trade];
  /// writes the line in the two students' chat (both meals carry it), closes their asks for that meal time, and tells
  /// both. A chat between two made-up students is not written: nobody reads it.
  void _recordTrade(
    PracticeMeal first,
    PracticeMeal second, {
    required String trade,
    required DateTime at,
    String? causedBy,
  }) {
    final bool madeUp = isSimulatedPerson(first.giver.id) && isSimulatedPerson(second.giver.id);
    final String? chat = madeUp
        ? null
        : _ref.read(messagesWritesProvider).statusLine(
              firstId: first.giver.id,
              firstName: first.giver.name,
              secondId: second.giver.id,
              secondName: second.giver.name,
              subject: mealChatSubject(offerId: first.id, type: first.type, day: first.day),
              text: tradedLine(
                first: first.giver.name,
                firstDish: first.dishName ?? first.type.label,
                second: second.giver.name,
                secondDish: second.dishName ?? second.type.label,
                type: first.type,
                day: first.day,
                at: at,
              ),
              causedBy: causedBy,
            );
    _store.put(first.tradedTo(second.giver, at, trade: trade, other: second.id, chat: chat));
    _store.put(second.tradedTo(first.giver, at, trade: trade, other: first.id, chat: chat));
    _closeAsk(first.giver.id, first.day, first.type, second.id, at);
    _closeAsk(second.giver.id, second.day, second.type, first.id, at);
    if (madeUp) return;
    final NotificationsStore notes = _ref.read(notificationsStoreProvider.notifier);
    // Each side is told what to pick up, and under whose name: the meal the OTHER one gave.
    final List<(PracticeMeal, PracticeMeal)> sides = <(PracticeMeal, PracticeMeal)>[(second, first), (first, second)];
    for (final (PracticeMeal got, PracticeMeal gave) in sides) {
      notes.tradePaired(
        // The student whose own press made the pair gets no banner: the app opens the pass for them at once, and a
        // banner there landed on top of it (2026-12-21). The notice is still in the bell.
        banner: gave.giver.id != _pressing,
        studentId: gave.giver.id,
        partnerId: got.giver.id,
        partnerName: got.giver.name,
        meal: got.type.word,
        dish: got.dishName ?? got.type.label,
        passRoute: RoutePaths.mealPass(got.id),
        conversationId: chat,
      );
    }
  }

  /// After [simulatedClaimDelay], a simulated student trades with the student's post when it takes anything else (a
  /// post that wants one dish waits for a post with that dish), so the paired side can be shown on one phone.
  void _takeSoon(PracticeTrade trade) {
    if (!appIsDemo || !_ref.read(simulatedStudentsProvider) || isSimulatedPerson(trade.owner.id)) return;
    if (trade.wantDishId != null) return;
    _timers.add(
      Timer(simulatedClaimDelay, () {
        if (!_ref.read(simulatedStudentsProvider)) return;
        final DateTime now = _now;
        final PracticeTrade? fresh = _trades.byId(trade.id);
        if (fresh == null || !fresh.liveAt(now)) return;
        final List<Account> pool = <Account>[
          for (final Account a in simulatedSellers)
            if (a.tenantId == trade.tenantId && a.id != trade.owner.id && !_gave(a.id, trade.day, trade.type)) a,
        ];
        final MealDish? give = _menuOf(trade.tenantId, trade.day, trade.type)
            .where((MealDish d) => d.id != trade.haveDishId)
            .firstOrNull;
        if (pool.isEmpty || give == null) return;
        _pairByTap(fresh, _person(pool[fnv1a32(trade.id) % pool.length]), give, now);
      }),
    );
  }

  @override
  Future<Outcome> deleteTrade(String tradeId) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Account? me = _me;
    if (me == null) return mealsForStudents;
    final DateTime now = _now;
    _sync(now);
    final PracticeTrade? trade = _trades.byId(tradeId);
    if (trade == null || trade.tenantId != me.tenantId) return tradeGone;
    if (trade.owner.id != me.id) return onlyOwnerDeletesTrade;
    if (trade.partner != null) return tradeAlreadyPaired;
    if (!trade.liveAt(now)) return tradeGone;
    _trades.put(trade.removed);
    return const Succeeded();
  }

  @override
  Future<Outcome> takeTrade(String tradeId, {String? haveDishId}) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Account? me = _me;
    if (me == null) return mealsForStudents;
    final DateTime now = _now;
    _sync(now);
    final PracticeTrade? trade = _trades.byId(tradeId);
    if (trade == null || trade.tenantId != me.tenantId) return tradeGone;
    if (trade.owner.id == me.id) return tradeIsYourOwn;
    // First tap wins: a post someone already traded with is refused, as is one that is gone.
    if (trade.partner != null) return tradeAlreadyPaired;
    if (!trade.liveAt(now)) return trade.deleted ? tradeGone : mealAlreadyFree(trade.type, trade.releaseAt);
    if (_gave(me.id, trade.day, trade.type)) return alreadyGave(trade.type);
    if (_liveTradeOf(me.id, trade.day, trade.type, now) != null) return alreadyTrading(trade.type);
    final List<MealDish> menu = _menuOf(me.tenantId, trade.day, trade.type);
    final MealDish? give = dishById(menu, trade.wantDishId ?? haveDishId);
    if (give == null) {
      return trade.wantDishId == null && haveDishId == null ? pickWhatYouHave : dishNotOnMenu(trade.type);
    }
    if (give.id == trade.haveDishId) return sameDishTrade;
    _pressing = me.id;
    _pairByTap(trade, _person(me), give, now);
    _pressing = null;
    return Succeeded(id: _trades.byId(trade.id)!.giveOfferId);
  }

  @override
  Future<Outcome> cancelTrade(String offerId) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Account? me = _me;
    if (me == null) return mealsForStudents;
    final DateTime now = _now;
    _sync(now);
    final PracticeMeal? meal = _find(offerId, me);
    if (meal == null) return mealGone;
    final String? tradeId = meal.tradeId;
    final PracticeMeal? other = meal.pairedId == null ? null : _store.byId(meal.pairedId!);
    if (tradeId == null || other == null) return notATrade;
    if (me.id != meal.giver.id && me.id != meal.claimer?.id) return onlyTradersCancel;
    if (meal.withdrawn) return tradeGone;
    if (!now.isBefore(meal.releaseAt)) return mealAlreadyEnded(meal.releaseAt);
    // Both meals go back to their owners.
    _store.put(meal.takenBack());
    _store.put(other.takenBack());
    final MealPerson partner = meal.giver.id == me.id ? meal.claimer! : meal.giver;
    // The canceller's own post is gone; the other side's post goes back up, and may fit another post at once.
    final PracticeTrade? base = _trades.byId(tradeId);
    final PracticeTrade? second = base?.partnerTradeId == null ? null : _trades.byId(base!.partnerTradeId!);
    PracticeTrade? reopened;
    for (final PracticeTrade? post in <PracticeTrade?>[base, second]) {
      if (post == null) continue;
      if (post.owner.id == me.id) {
        _trades.put(post.removed);
      } else {
        _trades.put(post.reopened);
        reopened = post.reopened;
      }
    }
    final String? chat = meal.conversationId;
    if (chat != null) {
      _ref.read(messagesWritesProvider).statusLine(
            firstId: me.id,
            firstName: me.displayName,
            secondId: partner.id,
            secondName: partner.name,
            subject: mealChatSubject(offerId: base?.giveOfferId ?? meal.id, type: meal.type, day: meal.day),
            text: tradeCanceledLine(who: me.displayName, type: meal.type, day: meal.day),
            causedBy: me.id,
          );
    }
    // The older "trade is set" notices of both sides now say what became of the trade, and open Home.
    final Set<String> passes = <String>{RoutePaths.mealPass(meal.id), RoutePaths.mealPass(other.id)};
    _ref.read(notificationsStoreProvider.notifier).rewrite(
          (AppNotification n) => passes.contains(n.route),
          body: tradeWasCanceledBody,
          route: RoutePaths.home,
          retitle: withoutIsSet,
        );
    _ref.read(notificationsStoreProvider.notifier).tradeCanceled(
          studentId: partner.id,
          partnerId: me.id,
          partnerName: me.displayName,
          meal: meal.type.word,
          mealTitle: mealChatTitle(meal.type, meal.day),
          conversationId: chat,
        );
    if (reopened != null) _pairIfFits(reopened, now);
    return const Succeeded();
  }
}
