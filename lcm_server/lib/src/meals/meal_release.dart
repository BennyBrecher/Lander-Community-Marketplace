// RELEASING a claimed meal: the student who claimed it gives it back. While its release time is still ahead it
// is open for a claim again; LCM writes a second status line in the two students' chat and tells the giver.
//
// The owner approved this in a blanket way on 2026-12-16 (it was not one of his own decisions), so it is kept
// apart and easy to take out.
//   TO REMOVE IT: delete this file and the releaseMeal method of meals_endpoint.dart (then run the generator),
//                 and take "Release this meal" off the app's pass. Nothing else calls it; the one-claim rule
//                 (rule_one_claim.dart) only loses the way to make room for another claim.
//
// Past the release time there is nothing to give back: the meal is free for everyone anyway, so a release then is
// refused and the pass stays as the record that the meal was theirs.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../messaging/messaging_service.dart';
import '../notifications/notifications_service.dart';
import '../shared/rule_failure.dart';
import 'meal_words.dart';
import 'meals_service.dart';

class MealRelease {
  const MealRelease();

  static const _meals = MealsService();
  static const _messaging = MessagingService();
  static const _notifications = NotificationsService();

  /// [claimer] gives the meal [offerId] back. Only the student who holds it may, and only before its release
  /// time. One transaction, under the offer's row lock: the offer forgets its claimer and is open again, LCM
  /// writes its "released" line into the chat between the two, and the giver is told. The students waiting for
  /// a meal are not told a second time (meal_alerts.dart: once per meal).
  Future<MealOfferResult> release(
    Session session,
    Student claimer,
    int offerId,
  ) async {
    _meals.studentsOnly(claimer);
    final saved = await session.db.transaction((tx) async {
      final offer = await _meals.lockOffer(session, tx, claimer, offerId);
      final at = MealsService.now();
      if (offer.claimerId != claimer.id) {
        throw RuleFailure.forbidden(onlyClaimerReleases);
      }
      // The two meals of a trade stand or fall together: the trade is cancelled, not one half released.
      if (offer.pairedOfferId != null) {
        throw RuleFailure.forbidden(releaseIsCancel);
      }
      if (!at.isBefore(offer.releaseAt)) {
        throw RuleFailure.forbidden(mealAlreadyEnded(offer.releaseAt));
      }
      final line = await _messaging.statusLineLocked(
        session,
        tx,
        contextKind: ConversationContextKind.meal,
        contextId: offer.id!,
        collegeId: offer.collegeId,
        ownerId: offer.giverId,
        otherId: claimer.id!,
        causedById: claimer.id!,
        body: releasedLine(
          receiver: claimer.username,
          type: offer.mealType,
          dayText: offer.day,
          releaseAt: offer.releaseAt,
        ),
        at: at,
      );
      final reopened = await MealOffer.db.updateRow(
        session,
        offer.copyWith(
          status: MealOfferState.open,
          claimerId: null,
          claimedAt: null,
          conversationId: null,
        ),
        columns: (t) => [
          t.status,
          t.claimerId,
          t.claimedAt,
          t.conversationId,
        ],
        transaction: tx,
      );
      // "<name> released your lunch": about the chat the line went into, like the claim's notice.
      final note = await _notifications.addInTransaction(
        session,
        tx,
        recipientId: offer.giverId,
        actorId: claimer.id,
        kind: NotificationKind.meal_released,
        subjectKind: NotificationSubjectKind.conversation,
        subjectId: line.conversationId,
      );
      final views = await _meals.viewsOf(
        session,
        [reopened],
        viewerId: claimer.id!,
        now: at,
        tx: tx,
      );
      return (
        result: MealOfferResult(
          outcome: successOutcome(),
          now: at,
          offer: views.single,
        ),
        line: line,
        note: note,
      );
    });
    await _messaging.publishStatusLine(session, saved.line);
    await _notifications.queuePushIfWanted(session, saved.note);
    return saved.result;
  }
}
