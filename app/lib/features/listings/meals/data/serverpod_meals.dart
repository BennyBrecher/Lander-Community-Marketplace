// The SERVER build's meals: the meals interface (meals_api.dart) through the generated Serverpod client
// (`client.meals.getMealsToday`, `offerMeal`, `withdrawMeal`, `claimMeal`, `releaseMeal`, `getMealPass`, and since
// 2026-12-20 `postMealAsk`, `deleteMealAsk`, `giveMealToAsk`, `postMealTrade`, `deleteMealTrade`, `takeMealTrade`,
// `cancelMealTrade`), and the translation between Serverpod's shapes and the app's own. Server build only.
//
// The server does everything the practice copy's pretend server does (practice_meals.dart), and for real: it works
// out the college's day and each meal's release time from its own rules, keeps the first claim and refuses the
// second, writes the status line in the two students' chat, and tells the giver. Every refusal arrives as a plain
// sentence, which the screens show as it is.
//
// What the translation bridges:
// - Ids: Serverpod's are numbers; the app's are text, so "42" stands for 42. People are named by their username.
// - The day: the server sends the college's day as "2026-12-15" (New York's calendar); the app keeps it as a MealDay.
// - Times: every time is a moment. Each answer carries the server's own "now", which the app follows for the pass's
//   moving clock and for "is it over?" (meals_providers.dart, meal_pass_screen.dart).
// - Giving again after a lost answer: giving travels with a request ID, and the server answers a repeated ID with
//   its first answer. So the ID of a give whose answer never came is kept and sent again with the next try of the
//   same meal; an answer of any kind ends it. Asking, answering an ask, posting a trade and taking one travel the
//   same way, each keyed by what it is about.
// - A trade's meal is told by its paired meal: the server marks the two meals of a trade with each other's id.
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../../core/backend/request_id.dart';
import '../../../../core/backend/server_outcome.dart';
import '../../../../core/demo/outcome.dart';
import 'meal.dart';
import 'meal_asks.dart';
import 'meal_menu.dart';
import 'meal_words.dart';
import 'meals_api.dart';

/// The app's meal for the server's, and back.
MealType mealTypeFromApi(api.MealType type) => switch (type) {
      api.MealType.lunch => MealType.lunch,
      api.MealType.dinner => MealType.dinner,
    };

api.MealType mealTypeToApi(MealType type) => switch (type) {
      MealType.lunch => api.MealType.lunch,
      MealType.dinner => api.MealType.dinner,
    };

/// The app's state for the server's.
MealOfferState mealStateFromApi(api.MealOfferState state) => switch (state) {
      api.MealOfferState.open => MealOfferState.open,
      api.MealOfferState.claimed => MealOfferState.claimed,
      api.MealOfferState.over => MealOfferState.over,
      api.MealOfferState.withdrawn => MealOfferState.withdrawn,
    };

/// The college's day the server wrote as "2026-12-15", or null when it is not a day written that way.
MealDay? mealDayFromApi(String day) {
  final RegExpMatch? parts = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(day);
  if (parts == null) return null;
  return MealDay(int.parse(parts.group(1)!), int.parse(parts.group(2)!), int.parse(parts.group(3)!));
}

/// One meal as the server shows it to the signed-in student. A day the app cannot read falls back to the college's
/// day at the meal's release time, which is the same day.
MealOffer mealOfferFromApi(api.MealOfferView view) {
  final int? claimer = view.claimerId;
  final int? chat = view.conversationId;
  final int? dish = view.dishId;
  final int? paired = view.pairedOfferId;
  return MealOffer(
    dishId: dish == null ? null : '$dish',
    dishName: view.dishName,
    pairedOfferId: paired == null ? null : '$paired',
    id: '${view.id}',
    type: mealTypeFromApi(view.type),
    day: mealDayFromApi(view.day) ?? MealDay.at(view.releaseAt),
    giver: MealPerson(id: '${view.giverId}', name: view.giverUsername),
    postedAt: view.postedAt,
    releaseAt: view.releaseAt,
    state: mealStateFromApi(view.state),
    claimer: claimer == null ? null : MealPerson(id: '$claimer', name: view.claimerUsername ?? ''),
    claimedAt: view.claimedAt,
    conversationId: chat == null ? null : '$chat',
  );
}

MealPeriod _period(api.MealPeriodView view) =>
    MealPeriod(type: mealTypeFromApi(view.type), releaseAt: view.releaseAt, open: view.open);

List<MealOffer> _offers(List<api.MealOfferView> views) =>
    List<MealOffer>.unmodifiable(<MealOffer>[for (final api.MealOfferView view in views) mealOfferFromApi(view)]);

/// The app's ask state for the server's.
MealAskState mealAskStateFromApi(api.MealAskState state) => switch (state) {
      api.MealAskState.open => MealAskState.open,
      api.MealAskState.got_meal => MealAskState.gotMeal,
      api.MealAskState.deleted => MealAskState.deleted,
      api.MealAskState.over => MealAskState.over,
    };

/// The app's trade state for the server's.
MealTradeState mealTradeStateFromApi(api.MealTradeState state) => switch (state) {
      api.MealTradeState.open => MealTradeState.open,
      api.MealTradeState.paired => MealTradeState.paired,
      api.MealTradeState.deleted => MealTradeState.deleted,
      api.MealTradeState.over => MealTradeState.over,
    };

/// One dish of today's menu as the server sent it.
MealDish mealDishFromApi(api.MealDishView view) =>
    MealDish(id: '${view.id}', type: mealTypeFromApi(view.type), name: view.name, weekdays: view.weekdays);

/// One ask as the server shows it.
MealAsk mealAskFromApi(api.MealAskView view) {
  final int? dish = view.dishId;
  final int? offer = view.offerId;
  return MealAsk(
    id: '${view.id}',
    type: mealTypeFromApi(view.type),
    day: mealDayFromApi(view.day) ?? MealDay.at(view.releaseAt),
    asker: MealPerson(id: '${view.askerId}', name: view.askerUsername),
    dishId: dish == null ? null : '$dish',
    dishName: view.dishName,
    note: view.note,
    postedAt: view.postedAt,
    releaseAt: view.releaseAt,
    state: mealAskStateFromApi(view.state),
    offerId: offer == null ? null : '$offer',
  );
}

/// One trade post as the server shows it.
MealTrade mealTradeFromApi(api.MealTradeView view) {
  final int? want = view.wantDishId;
  final int? partner = view.partnerId;
  final int? give = view.giveOfferId;
  final int? get = view.getOfferId;
  return MealTrade(
    id: '${view.id}',
    type: mealTypeFromApi(view.type),
    day: mealDayFromApi(view.day) ?? MealDay.at(view.releaseAt),
    owner: MealPerson(id: '${view.ownerId}', name: view.ownerUsername),
    haveDishId: '${view.haveDishId}',
    haveDishName: view.haveDishName,
    wantDishId: want == null ? null : '$want',
    wantDishName: view.wantDishName,
    postedAt: view.postedAt,
    releaseAt: view.releaseAt,
    state: mealTradeStateFromApi(view.state),
    partner: partner == null ? null : MealPerson(id: '$partner', name: view.partnerUsername ?? ''),
    giveOfferId: give == null ? null : '$give',
    getOfferId: get == null ? null : '$get',
  );
}

/// "Today" as the server answered it.
MealsToday mealsTodayFromApi(api.MealsTodayResult result) => MealsToday(
      now: result.now,
      day: mealDayFromApi(result.day) ?? MealDay.at(result.now),
      periods: List<MealPeriod>.unmodifiable(<MealPeriod>[
        for (final api.MealPeriodView p in result.periods) _period(p),
      ]),
      offers: _offers(result.offers),
      myOffers: _offers(result.myOffers),
      myClaims: _offers(result.myClaims),
      menu: List<MealDish>.unmodifiable(<MealDish>[...?result.menu?.map(mealDishFromApi)]),
      asks: List<MealAsk>.unmodifiable(<MealAsk>[...?result.asks?.map(mealAskFromApi)]),
      trades: List<MealTrade>.unmodifiable(<MealTrade>[...?result.trades?.map(mealTradeFromApi)]),
      myAsks: List<MealAsk>.unmodifiable(<MealAsk>[...?result.myAsks?.map(mealAskFromApi)]),
      myTrades: List<MealTrade>.unmodifiable(<MealTrade>[...?result.myTrades?.map(mealTradeFromApi)]),
      nextMealDay: result.nextMealDay == null ? null : mealDayFromApi(result.nextMealDay!),
      nextMealType: result.nextMealType == null ? null : mealTypeFromApi(result.nextMealType!),
    );

/// The pass as the server answered it, with the server's [now].
MealPass mealPassFromApi(api.MealPassView view, DateTime now) => MealPass(
      dishName: view.dishName,
      pairedOfferId: view.pairedOfferId == null ? null : '${view.pairedOfferId}',
      offerId: '${view.offerId}',
      giver: MealPerson(id: '${view.giverId}', name: view.giverUsername),
      receiver: MealPerson(id: '${view.receiverId}', name: view.receiverUsername),
      type: mealTypeFromApi(view.type),
      day: mealDayFromApi(view.day) ?? MealDay.at(view.goodUntil),
      claimedAt: view.claimedAt,
      goodUntil: view.goodUntil,
      now: now,
    );

class ServerpodMealsApi implements MealsApi {
  /// [_meals] is the generated client's Meals endpoint (`client.meals`): the only part of the client this needs,
  /// which also lets a test stand in for it.
  ServerpodMealsApi(this._meals);

  final api.EndpointMeals _meals;

  /// The request ID of a give whose answer has not come, by the college's day and the meal (the top of this file).
  /// The day is part of it so that a give left unanswered one day is never mistaken for the next day's.
  final Map<(MealDay, MealType), String> _giving = <(MealDay, MealType), String>{};

  /// The same for the other writes that make something: an ask, an answer to an ask, a trade post, a trade taken.
  /// Each is keyed by what it is about, so a try again of the same thing reuses its ID.
  final Map<Object, String> _making = <Object, String>{};

  /// Sends [request] with the request ID kept for [what]; an answer of any kind but "LCM did not answer" ends it.
  Future<Outcome> _made(Object what, Future<Outcome> Function(String requestId) request) async {
    final String requestId = _making.putIfAbsent(what, newRequestId);
    try {
      final Outcome outcome = await request(requestId);
      if (outcome is! Failed) _making.remove(what);
      return outcome;
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  static int? _id(String? id) => id == null ? null : int.tryParse(id);

  @override
  Future<MealsAnswer<MealsToday>> today() async {
    try {
      final api.MealsTodayResult result = await _meals.getMealsToday();
      final Outcome outcome = outcomeFrom(result.outcome);
      if (!outcome.succeeded) return MealsAnswer<MealsToday>.refused(outcome);
      return MealsAnswer<MealsToday>.of(mealsTodayFromApi(result));
    } on Object catch (error) {
      return MealsAnswer<MealsToday>.refused(failureFromError(error));
    }
  }

  @override
  Future<Outcome> offer(MealType type, {String? dishId}) async {
    final (MealDay, MealType) give = (MealDay.at(DateTime.now()), type);
    final String requestId = _giving.putIfAbsent(give, newRequestId);
    try {
      final api.MealOfferResult result =
          await _meals.offerMeal(mealTypeToApi(type), requestId, dishId: _id(dishId));
      final int? id = result.offer?.id;
      final Outcome outcome = outcomeFrom(result.outcome, id: id == null ? null : '$id');
      // An answer of any kind but "LCM did not answer" ends this give: the next one is a new request.
      if (outcome is! Failed) _giving.remove(give);
      return outcome;
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  @override
  Future<Outcome> withdraw(String offerId) => _write(offerId, _meals.withdrawMeal);

  @override
  Future<Outcome> claim(String offerId) => _write(offerId, _meals.claimMeal);

  @override
  Future<Outcome> release(String offerId) => _write(offerId, _meals.releaseMeal);

  /// One of the three writes about the meal [offerId]. Succeeded carries the meal's id.
  Future<Outcome> _write(String offerId, Future<api.MealOfferResult> Function(int id) request) async {
    final int? id = int.tryParse(offerId);
    if (id == null) return mealGone;
    try {
      return outcomeFrom((await request(id)).outcome, id: offerId);
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  @override
  Future<MealsAnswer<MealPass>> pass(String offerId) async {
    final int? id = int.tryParse(offerId);
    if (id == null) return const MealsAnswer<MealPass>.refused(mealGone);
    try {
      final api.MealPassResult result = await _meals.getMealPass(id);
      final Outcome outcome = outcomeFrom(result.outcome);
      final api.MealPassView? pass = result.pass;
      if (!outcome.succeeded) return MealsAnswer<MealPass>.refused(outcome);
      // "Success" with no pass is not something the server says; if it ever did, it is no pass.
      if (pass == null) return const MealsAnswer<MealPass>.refused(mealGone);
      return MealsAnswer<MealPass>.of(mealPassFromApi(pass, result.now));
    } on Object catch (error) {
      return MealsAnswer<MealPass>.refused(failureFromError(error));
    }
  }

  // ─── Asking and trading ─────────────────────────────────────────────────────────────────────────────────────────

  @override
  Future<Outcome> ask(MealType type, {String? dishId, String? note}) => _made(
        ('ask', MealDay.at(DateTime.now()), type),
        (String requestId) async {
          final api.MealAskResult result =
              await _meals.postMealAsk(mealTypeToApi(type), requestId, dishId: _id(dishId), note: note);
          final int? id = result.ask?.id;
          return outcomeFrom(result.outcome, id: id == null ? null : '$id');
        },
      );

  @override
  Future<Outcome> deleteAsk(String askId) async {
    final int? id = int.tryParse(askId);
    if (id == null) return askGone;
    try {
      return outcomeFrom((await _meals.deleteMealAsk(id)).outcome, id: askId);
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  @override
  Future<Outcome> giveToAsk(String askId, {String? dishId}) async {
    final int? id = int.tryParse(askId);
    if (id == null) return askGone;
    return _made(('give-to-ask', askId), (String requestId) async {
      final api.MealOfferResult result = await _meals.giveMealToAsk(id, requestId, dishId: _id(dishId));
      final int? offer = result.offer?.id;
      return outcomeFrom(result.outcome, id: offer == null ? null : '$offer');
    });
  }

  @override
  Future<Outcome> postTrade(
    MealType type, {
    required String haveDishId,
    String? wantDishId,
  }) async {
    final int? have = int.tryParse(haveDishId);
    if (have == null) return dishNotOnMenu(type);
    return _made(('trade', MealDay.at(DateTime.now()), type), (String requestId) async {
      final api.MealTradeResult result = await _meals.postMealTrade(
        mealTypeToApi(type),
        have,
        requestId,
        wantDishId: _id(wantDishId),
      );
      final int? id = result.trade?.id;
      return outcomeFrom(result.outcome, id: id == null ? null : '$id');
    });
  }

  @override
  Future<Outcome> deleteTrade(String tradeId) async {
    final int? id = int.tryParse(tradeId);
    if (id == null) return tradeGone;
    try {
      return outcomeFrom((await _meals.deleteMealTrade(id)).outcome, id: tradeId);
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  @override
  Future<Outcome> takeTrade(String tradeId, {String? haveDishId}) async {
    final int? id = int.tryParse(tradeId);
    if (id == null) return tradeGone;
    return _made(('take-trade', tradeId), (String requestId) async {
      final api.MealTradeResult result = await _meals.takeMealTrade(id, requestId, haveDishId: _id(haveDishId));
      // Succeeded carries the meal the student gets: its pass can be asked for at once.
      final int? got = result.received?.id;
      return outcomeFrom(result.outcome, id: got == null ? null : '$got');
    });
  }

  @override
  Future<Outcome> cancelTrade(String offerId) => _write(offerId, _meals.cancelMealTrade);
}
