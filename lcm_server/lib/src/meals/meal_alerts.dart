// "A student who wants a meal posts a Looking For request in the Meals category and is notified the moment a meal
// is listed." This is that notice. It stands beside the match alert (matching/match_alerts.dart) and shares none
// of its machinery, because it works by CATEGORY, not by meaning: every student of the giver's college who has
// an open Looking For request filed under Meals is told, whatever the request's words are. So there is no bar,
// no embedder and no daily cap; a student who no longer wants the notices closes or settles their request.
//
// Once per meal and student: the notices are saved inside the transaction that saves the new meal
// (MealsService.offer), which runs once per meal (a retried request replays its first answer), and a student
// with several open requests in Meals is listed once. A meal that is released and so open again tells nobody a
// second time. Never the giver, never another college, never a request that is closed or past its expiry.
//
// The same notice goes to every student with a live ask for a meal (meal_asks.dart) that the new meal fits: same
// meal, and "Any dish" or the meal's own dish. A student both waiting in Meals and asking is told once.
import 'package:serverpod/serverpod.dart';

import '../businesses/looking_for_rows.dart';
import '../generated/protocol.dart';
import '../notifications/notifications_service.dart';
import 'meal_asks.dart';

/// The fixed key of the Meals category (listings/category_seed.dart).
const mealsCategorySlug = 'meals';

class MealAlerts {
  const MealAlerts();

  static const _notifications = NotificationsService();
  static const _asks = MealAsks();

  /// Saves one meal_offered notification for each student waiting for a meal at [offer]'s college, inside the
  /// offer's own transaction [tx]. Returns them, for [pushAfterCommit].
  Future<List<Notification>> tellRequesters(
    Session session,
    Transaction tx,
    MealOffer offer,
  ) async {
    final waiting = await openRequestersIn(
      session,
      collegeId: offer.collegeId,
      categorySlug: mealsCategorySlug,
      tx: tx,
    );
    // And every student with a live ask this meal fits (meal_asks.dart): one notice each, never two.
    final askers = await _asks.fittingAskers(session, tx, offer);
    return _notifications.addManyInTransaction(
      session,
      tx,
      recipientIds: {
        ...waiting,
        ...askers,
      }.where((id) => id != offer.giverId),
      actorId: offer.giverId,
      kind: NotificationKind.meal_offered,
      subjectKind: NotificationSubjectKind.meal,
      subjectId: offer.id!,
    );
  }

  /// Push, for those who did not switch this kind off, once the meal is committed. A failure here is not the
  /// giver's: the meal is up and the notices are saved.
  Future<void> pushAfterCommit(
    Session session,
    List<Notification> notices,
  ) async {
    try {
      await _notifications.queuePushesIfWanted(session, notices);
    } catch (_) {}
  }
}
