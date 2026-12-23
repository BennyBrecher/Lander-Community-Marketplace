// What a chat needs to know about a hefker meal (messaging/conversation_context.dart): the other side is its
// giver, and its title is the meal and its day ("Lunch, Tue 29 Sep").
//
// Nobody starts a meal chat by writing. LCM opens it itself, with the status line of the claim
// (meals_service.dart, through MessagingService.statusLineLocked); from then on the two write to each other like
// in any chat. So [lock], the door startConversation knocks on, always answers "no such thing", and
// startConversation about a meal is refused.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../messaging/conversation_context.dart';
import 'meal_words.dart';
import 'meals_service.dart';

class MealContexts implements ConversationContextSource {
  const MealContexts();

  @override
  Future<ConversationContext?> lock(
    Session session,
    Transaction tx,
    int id,
  ) async => null;

  @override
  Future<Map<int, ConversationContext>> describe(
    Session session,
    Set<int> ids,
  ) async {
    if (ids.isEmpty) return const {};
    final now = MealsService.now();
    final rows = await MealOffer.db.find(
      session,
      where: (t) => t.id.inSet(ids),
    );
    return {
      for (final row in rows)
        row.id!: ConversationContext(
          ownerId: row.giverId,
          collegeId: row.collegeId,
          // Still up for a claim, or claimed and its pass still good.
          available: switch (mealStateAt(row, now)) {
            MealOfferState.open || MealOfferState.claimed => true,
            MealOfferState.over || MealOfferState.withdrawn => false,
          },
          title: mealTitle(row.mealType, row.day),
          // A meal earns no interest points: a claimed dinner every night would drown out every other interest.
          interestCategoryId: null,
        ),
    };
  }
}
