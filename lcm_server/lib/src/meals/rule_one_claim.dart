// RULE: a student holds at most ONE live claim per meal period: one lunch and one dinner a day. A meal they
// released no longer counts, so after releasing one they may claim another; neither does a claim whose release
// time has passed.
//
// The owner approved this in a blanket way on 2026-12-16 (it was not one of his own decisions), so it is kept
// apart and easy to take out.
//   TO SWITCH IT OFF: the dashboard's Rules page, "One claimed meal per meal time", 0.
//   TO REMOVE IT:     delete this file, the lines marked "RULE: one claim" in meals_service.dart, and the rule
//                     meals.one_claim_per_meal in settings/settings_registry.dart. Nothing else knows it.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_service.dart';
import '../shared/rule_failure.dart';
import 'meal_words.dart';

/// "You already hold a lunch today. Release it to claim another." (the practice copy's sentence)
String alreadyHoldsOne(MealType type) =>
    'You already hold a ${mealWord(type)} today. Release it to claim another.';

class OneClaimRule {
  const OneClaimRule();

  static const _settings = SettingsService();

  /// True while the rule is switched on.
  Future<bool> isOn(Session session) async =>
      await _settings.wholeNumber(session, SettingKeys.oneClaimPerMeal) != 0;

  /// Refuses when [claimerId] already holds another claimed meal of the same college, day and meal as [offer]
  /// whose release time is still ahead of [now]. Called inside the claim's transaction [tx], after the claimer's
  /// own lock was taken (MealsService.lockStudent), so two claims by one student cannot both pass it.
  Future<void> check(
    Session session,
    Transaction tx, {
    required int claimerId,
    required MealOffer offer,
    required DateTime now,
  }) async {
    final held = await MealOffer.db.findFirstRow(
      session,
      where: (t) =>
          t.claimerId.equals(claimerId) &
          t.collegeId.equals(offer.collegeId) &
          t.day.equals(offer.day) &
          t.mealType.equals(offer.mealType) &
          t.status.equals(MealOfferState.claimed) &
          (t.releaseAt > now) &
          t.id.notEquals(offer.id!),
      transaction: tx,
    );
    if (held != null) {
      throw RuleFailure.forbidden(alreadyHoldsOne(offer.mealType));
    }
  }
}
