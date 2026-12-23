// The hefker meals endpoints: what the app's Home row reads (getMealsToday), giving a meal and taking it back
// (offerMeal, withdrawMeal), claiming one (claimMeal), giving a claimed one back (releaseMeal) and the pass the
// claimer shows at the counter (getMealPass). Asking for a meal (postMealAsk, deleteMealAsk) and giving a meal
// straight to an ask (giveMealToAsk); trading (postMealTrade, deleteMealTrade, takeMealTrade, cancelMealTrade).
// Authority: students only (a developer counts as one; college staff do not), each within their own college.
// Anyone of the college may claim an open meal; only its giver takes it back; only its claimer releases it; only
// those two read its pass.
// Every answer carries the server's clock ("now"), so the app follows it and not the phone's.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../shared/guard.dart';
import '../shared/rate_limiter.dart';
import 'college_time.dart';
import 'meal_asks.dart';
import 'meal_release.dart';
import 'meal_trades.dart';
import 'meals_service.dart';

class MealsEndpoint extends Endpoint {
  static const _accounts = AccountsService();
  static const _meals = MealsService();
  static const _release = MealRelease();
  static const _asks = MealAsks();
  static const _trades = MealTrades();

  /// Every method needs a valid Keycloak token; Serverpod refuses the call before it starts otherwise.
  @override
  bool get requireLogin => true;

  /// Today at the caller's college: the college's day (New York's calendar), the meals served that day, each
  /// with its release time and whether it is still open; the meals other students are giving that can be
  /// claimed now; and the caller's own, what they gave and what they hold today, in any state.
  Future<MealsTodayResult> getMealsToday(Session session) => guard(
    session,
    'getMealsToday',
    onFailure: (outcome) {
      final now = MealsService.now();
      return MealsTodayResult(
        outcome: outcome,
        now: now,
        day: collegeWall(now).dayText,
        periods: [],
        offers: [],
        myOffers: [],
        myClaims: [],
        menu: [],
        asks: [],
        trades: [],
        myAsks: [],
        myTrades: [],
      );
    },
    body: () async {
      final student = await _accounts.currentStudent(session);
      return _meals.today(session, student);
    },
  );

  /// Gives the caller's [type] meal of today, as the dish [dishId] of today's menu ("What did you order?") or
  /// with no dish (null, "Not sure"). It ends by itself at that meal's release time. Refused, in plain words,
  /// when that meal is not served today, when its release time has passed, when the caller already gave that
  /// meal today or has a trade up for it, when the dish is not on today's menu, and when the caller is college
  /// staff. Needs onboarding. A retry with the same request ID returns the first answer.
  Future<MealOfferResult> offerMeal(
    Session session,
    MealType type,
    String requestId, {
    int? dishId,
  }) => guard(
    session,
    'offerMeal',
    requestId: requestId,
    onFailure: _refused,
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.meal);
      return _meals.offer(session, student, type, requestId, dishId: dishId);
    },
  );

  /// Takes the caller's own meal back. Only while nobody has claimed it.
  Future<MealOfferResult> withdrawMeal(Session session, int offerId) => guard(
    session,
    'withdrawMeal',
    onFailure: _refused,
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.meal);
      return _meals.withdraw(session, student, offerId);
    },
  );

  /// Claims a meal for the caller. The first claim wins. On success LCM writes a status line into the chat
  /// between the two students and tells the giver. Refused, in plain words: the caller's own meal, someone was
  /// faster, the caller already holds a meal of that meal time today (while that rule is on), it is over or was
  /// taken back, another college's meal.
  Future<MealOfferResult> claimMeal(Session session, int offerId) => guard(
    session,
    'claimMeal',
    onFailure: _refused,
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.meal);
      return _meals.claim(session, student, offerId);
    },
  );

  /// The caller gives back a meal they claimed. It is open for a claim again while its release time has not
  /// passed; a status line records it and the giver is told.
  Future<MealOfferResult> releaseMeal(Session session, int offerId) => guard(
    session,
    'releaseMeal',
    onFailure: _refused,
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.meal);
      return _release.release(session, student, offerId);
    },
  );

  /// The meal pass of a claimed meal, for its giver and the student who claimed it only. Everyone else is refused
  /// in the same words as for a meal that does not exist.
  Future<MealPassResult> getMealPass(Session session, int offerId) => guard(
    session,
    'getMealPass',
    onFailure: (outcome) =>
        MealPassResult(outcome: outcome, now: MealsService.now()),
    body: () async {
      final student = await _accounts.currentStudent(session);
      return _meals.pass(session, student, offerId);
    },
  );

  // ---------------------------------------------------------------------------------------------------------
  // Asking for a meal (meal_asks.dart)
  // ---------------------------------------------------------------------------------------------------------

  /// Asks for the caller's [type] meal of today: one dish of today's menu ([dishId]) or any dish (null), with an
  /// optional short [note]. One live ask per meal time; it ends at the release time. Refused, in plain words:
  /// the meal is not served today or is already free, they already asked, they already hold one (one-claim rule
  /// on), they have a trade up for it, a dish not on today's menu, a note over 140 letters. A retry with the same
  /// request ID returns the first answer.
  Future<MealAskResult> postMealAsk(
    Session session,
    MealType type,
    String requestId, {
    int? dishId,
    String? note,
  }) => guard(
    session,
    'postMealAsk',
    requestId: requestId,
    onFailure: _askRefused,
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.meal);
      return _asks.post(
        session,
        student,
        type,
        requestId,
        dishId: dishId,
        note: note,
      );
    },
  );

  /// Deletes the caller's own ask while it is up.
  Future<MealAskResult> deleteMealAsk(Session session, int askId) => guard(
    session,
    'deleteMealAsk',
    onFailure: _askRefused,
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.meal);
      return _asks.delete(session, student, askId);
    },
  );

  /// "Give my meal" on an ask: gives the caller's meal straight to the asker, who holds it at once and is told.
  /// The dish is the one the ask named; for "Any dish", [dishId] of today's menu or none. Refused like offerMeal
  /// and claimMeal together, plus: their own ask, an ask no longer up. A retry with the same request ID returns
  /// the first answer.
  Future<MealOfferResult> giveMealToAsk(
    Session session,
    int askId,
    String requestId, {
    int? dishId,
  }) => guard(
    session,
    'giveMealToAsk',
    requestId: requestId,
    onFailure: _refused,
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.meal);
      return _asks.give(session, student, askId, requestId, dishId: dishId);
    },
  );

  // ---------------------------------------------------------------------------------------------------------
  // Trading (meal_trades.dart)
  // ---------------------------------------------------------------------------------------------------------

  /// Posts a trade of the caller's [type] meal of today: [haveDishId] for [wantDishId] or anything else (null).
  /// LCM pairs it at once with the oldest live post that fits; then the answer carries the meal the caller gets ("received").
  /// A retry with the same request ID returns the first answer.
  Future<MealTradeResult> postMealTrade(
    Session session,
    MealType type,
    int haveDishId,
    String requestId, {
    int? wantDishId,
  }) => guard(
    session,
    'postMealTrade',
    requestId: requestId,
    onFailure: _tradeRefused,
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.meal);
      return _trades.post(
        session,
        student,
        type,
        haveDishId,
        requestId,
        wantDishId: wantDishId,
      );
    },
  );

  /// Deletes the caller's own trade post while it is up and unpaired.
  Future<MealTradeResult> deleteMealTrade(Session session, int tradeId) =>
      guard(
        session,
        'deleteMealTrade',
        onFailure: _tradeRefused,
        body: () async {
          final student = await _accounts.onboardedStudent(session);
          RateLimiter.instance.check(student.id!, RateLimitKind.meal);
          return _trades.delete(session, student, tradeId);
        },
      );

  /// "Trade" on another student's live post. When it wants one dish the caller gives that dish; when it wants
  /// anything else, [haveDishId] is what the caller has. First tap wins. The answer carries the meal the caller
  /// gets ("received", open its pass). A retry with the same request ID returns the first answer.
  Future<MealTradeResult> takeMealTrade(
    Session session,
    int tradeId,
    String requestId, {
    int? haveDishId,
  }) => guard(
    session,
    'takeMealTrade',
    requestId: requestId,
    onFailure: _tradeRefused,
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.meal);
      return _trades.take(
        session,
        student,
        tradeId,
        requestId,
        haveDishId: haveDishId,
      );
    },
  );

  /// "Cancel trade" from the pass: [offerId] is either meal of the pair. Both meals go back; the other side is
  /// told and their post (if any) goes back up. Answers with the meal the caller gave, now taken back.
  Future<MealOfferResult> cancelMealTrade(Session session, int offerId) =>
      guard(
        session,
        'cancelMealTrade',
        onFailure: _refused,
        body: () async {
          final student = await _accounts.onboardedStudent(session);
          RateLimiter.instance.check(student.id!, RateLimitKind.meal);
          return _trades.cancel(session, student, offerId);
        },
      );

  static MealAskResult _askRefused(Outcome outcome) =>
      MealAskResult(outcome: outcome, now: MealsService.now());

  static MealTradeResult _tradeRefused(Outcome outcome) =>
      MealTradeResult(outcome: outcome, now: MealsService.now());

  static MealOfferResult _refused(Outcome outcome) =>
      MealOfferResult(outcome: outcome, now: MealsService.now());
}
