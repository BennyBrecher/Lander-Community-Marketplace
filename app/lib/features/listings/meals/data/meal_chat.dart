// How a hefker meal is named in the two students' conversation: as plain values, so the messages feature never has
// to know what a meal is. It files the conversation under "something else" with the word and the icon given here
// ("Meal · Lunch, Tue 29 Sep"), and its chip opens the meal's pass.
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../messages/data/conversation.dart';
import 'meal.dart';
import 'meal_words.dart';

/// The meal [offerId] as the subject of the conversation between its giver and the student who claimed it.
ChatSubject mealChatSubject({required String offerId, required MealType type, required MealDay day}) => ChatSubject(
      kind: ChatSubjectKind.other,
      id: offerId,
      title: mealChatTitle(type, day),
      route: RoutePaths.mealPass(offerId),
      label: mealChatLabel,
      icon: AppIcons.mealPass,
    );
