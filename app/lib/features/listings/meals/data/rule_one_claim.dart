// RULE: a student holds at most ONE live claim per meal period: one lunch and one dinner a day. A meal they
// released no longer counts, so after releasing one they may claim another.
//
// Benny approved this in a blanket way on 2026-12-16 (it was not one of his own decisions), so it is kept apart and
// easy to take out. TO REMOVE IT: delete this file and the two lines marked "RULE: one claim" in practice_meals.dart
// (its import and its one call in `claim`). Nothing else knows the rule; the server's version of it lives on the
// server.
import '../../../../core/demo/outcome.dart';
import 'meal.dart';

/// "You already hold a lunch today. Release it to claim another."
NotAllowed alreadyHoldsOne(MealType type) =>
    NotAllowed('You already hold a ${type.word} today. Release it to claim another.');

/// Why the student may not claim one more [type] meal, given [held], the meals they hold today; or null when they
/// may. Only a claim that is still good counts (not one whose release time has passed).
NotAllowed? oneClaimPerMeal(Iterable<MealOffer> held, MealType type) {
  for (final MealOffer offer in held) {
    if (offer.type == type && offer.state == MealOfferState.claimed) return alreadyHoldsOne(type);
  }
  return null;
}
