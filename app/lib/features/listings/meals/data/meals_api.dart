// THE MEALS INTERFACE: what the app asks about hefker meals, the same in both builds: giving and claiming (the first
// six), and since 2026-12-20 asking for a meal and trading one (meal_asks.dart). The practice copy
// fills it in with made-up students and a clock a test can drive (practice_meals.dart); the server build's version
// sends each call to LCM's server and turns its answers into these same shapes. The screens know only this file and
// meal.dart, so nothing on screen changes when the server version is plugged in (meals_providers.dart holds the one
// switch).
//
// Every answer comes LATER (a Future), because a real request travels to a server and back. A write answers with
// an Outcome (core/demo/outcome.dart): Succeeded, NotAllowed with the refusal in plain words for the student to
// read, or Failed when the request did not get through. A read answers with what was asked for, or with the
// Outcome that says why there is nothing.
//
// TIME. Every time is a moment. "today" and "pass" each carry [now], the answerer's own clock at the moment it
// answered, so the phone can follow the server's clock for the pass's moving clock and for "is it over?".
import 'package:flutter/foundation.dart';

import '../../../../core/demo/outcome.dart';
import 'meal.dart';

/// What a read answered: [value], or, when there is none, [problem] saying why (a refusal in plain words, or a
/// request that did not get through).
@immutable
class MealsAnswer<T> {
  const MealsAnswer.of(T this.value) : problem = null;

  const MealsAnswer.refused(Outcome this.problem) : value = null;

  final T? value;
  final Outcome? problem;
}

abstract interface class MealsApi {
  /// The college's day and its meals (each with its release time and whether it is still open), the meals other
  /// students are giving that can be claimed now (unclaimed and not over), and the signed-in student's own: what
  /// they gave and what they hold today, in any state.
  Future<MealsAnswer<MealsToday>> today();

  /// Gives the signed-in student's [type] meal of today: it is up for a claim until that meal's release time, and
  /// ends by itself then. Succeeded carries the new offer's id.
  ///
  /// Refused, in plain words, when [type] is not served today, when its release time has passed ("Lunch is already
  /// free for everyone since 4:30 PM."), and when the student already gave that meal today (a meal they took back
  /// does not count, so it can be given again).
  ///
  /// [dishId] is what the student ordered, one of today's menu for that meal, or null for "Not sure". Refused too
  /// while the student has a trade post up for that meal.
  Future<Outcome> offer(MealType type, {String? dishId});

  /// Takes the meal [offerId] back. Only its giver may, and only while nobody has claimed it.
  Future<Outcome> withdraw(String offerId);

  /// Claims the meal [offerId] for the signed-in student. The first claim wins. Succeeded carries [offerId]; the
  /// pass can be asked for at once. On success LCM itself writes the status line in the two students' conversation
  /// (made if they have none) and tells the giver.
  ///
  /// Refused, in plain words, when it is the student's own meal, when someone was faster ("Someone claimed it a
  /// moment before you."), when the student already holds a claim for that meal today, and when it is over or was
  /// taken back.
  Future<Outcome> claim(String offerId);

  /// The student who claimed the meal [offerId] gives it back. It is open for a claim again if its release time has
  /// not passed, and its giver is told.
  Future<Outcome> release(String offerId);

  /// The meal pass of the claimed meal [offerId], for its giver and the student who claimed it only: both names,
  /// the meal, the day, when it was claimed, until when it is good, and the answerer's "now".
  Future<MealsAnswer<MealPass>> pass(String offerId);

  // ─── Asking for a meal ──────────────────────────────────────────────────────────────────────────────────────────

  /// Posts an ask for a [type] meal of today: any dish ([dishId] null) or one dish of today's menu, with an optional
  /// short [note]. One live ask per student and meal time; it ends at that meal's release time. Succeeded carries the
  /// ask's id. Refused when that meal is not served or already released, when the student already has a live ask for
  /// it, and when they already hold a meal for it.
  Future<Outcome> ask(MealType type, {String? dishId, String? note});

  /// Deletes the student's own live ask [askId].
  Future<Outcome> deleteAsk(String askId);

  /// Answers the ask [askId] with the signed-in student's own meal: it is given straight to the asker, who holds it
  /// at once and gets the pass; the ask closes. [dishId] is what the giver ordered when the ask said "Any dish" (or
  /// null for "Not sure"); an ask that named a dish is given as that dish. Succeeded carries the new meal's id. The
  /// rules of giving and claiming hold: the giver may not have given that meal already, and the asker may not hold
  /// one already.
  Future<Outcome> giveToAsk(String askId, {String? dishId});

  // ─── Trading a meal ─────────────────────────────────────────────────────────────────────────────────────────────

  /// Posts a trade: the student has [haveDishId] for their [type] meal of today and wants [wantDishId] (null for
  /// "Anything else"). LCM pairs it at once with the oldest trade post that fits. Succeeded carries the post's id. One
  /// live trade post per student and meal time, and not while the student has a meal up for that meal time.
  Future<Outcome> postTrade(MealType type, {required String haveDishId, String? wantDishId});

  /// Deletes the student's own trade post [tradeId] while it is waiting for a trade.
  Future<Outcome> deleteTrade(String tradeId);

  /// Trades with the post [tradeId]: the signed-in student gives the dish it wants, or, when it wants anything else,
  /// [haveDishId] (not the same dish as the post's). First tap wins. Succeeded carries the id of the meal the student
  /// gets, whose pass can be asked for at once.
  Future<Outcome> takeTrade(String tradeId, {String? haveDishId});

  /// Cancels the paired trade that the meal [offerId] belongs to. Either student may, until the release time: both
  /// meals go back to their owners, the other student is told, their trade post goes back up if they had one, and
  /// the canceller's own post is gone.
  Future<Outcome> cancelTrade(String offerId);
}
