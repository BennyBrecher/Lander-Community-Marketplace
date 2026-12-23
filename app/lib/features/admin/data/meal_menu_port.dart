// The developer dashboard's MEAL MENU, as the dashboard knows it: the rows it shows, and the practice copy's way to
// the demo build's menu.
//
// The menu belongs to the meals (features/listings/meals/): the give sheet, the ask and the trade read today's dishes
// there. The dashboard is a FRAME and may not import that world (AGENTS.md rule 7), so it says here what it needs,
// and the router (core/router/app_router.dart) hands the demo stand-in something that does it with the real store,
// as it does for the categories (category_port.dart). The server build asks the server (serverpod_admin_api.dart).
//
// Dishes are never deleted: a dish that was used keeps its name on the meals it was used for, and one no longer
// served is switched off (it leaves the menu students choose from) and can be switched on again.
import 'package:flutter/foundation.dart';

/// The two meals a dish belongs to.
enum MealDishMeal {
  lunch('Lunch'),
  dinner('Dinner');

  const MealDishMeal(this.label);

  final String label;
}

/// The weekdays as the menu counts them, Monday 1 to Sunday 7, with their short names.
const List<({int day, String short, String long})> menuWeekdays = <({int day, String short, String long})>[
  (day: 7, short: 'Sun', long: 'Sunday'),
  (day: 1, short: 'Mon', long: 'Monday'),
  (day: 2, short: 'Tue', long: 'Tuesday'),
  (day: 3, short: 'Wed', long: 'Wednesday'),
  (day: 4, short: 'Thu', long: 'Thursday'),
  (day: 5, short: 'Fri', long: 'Friday'),
  (day: 6, short: 'Sat', long: 'Saturday'),
];

/// "Sun, Tue, Thu, Fri", or "Every day", in the week's order starting Sunday.
String weekdaysWords(List<int> days) {
  if (days.length == menuWeekdays.length) return 'Every day';
  if (days.isEmpty) return 'No days';
  return <String>[
    for (final ({int day, String short, String long}) d in menuWeekdays)
      if (days.contains(d.day)) d.short,
  ].join(', ');
}

/// The activity log's line for a reorder of the [meal] menu from [before] to [after] (dish names in order), in the
/// server's words (meal_menu_service.dart, reorderWords): a swap of two neighbours (an arrow press) names both, with no
/// direction; a dish taken to another place names that dish;
/// anything else says how many changed place.
String mealDishReorderWords(MealDishMeal meal, {required List<String> before, required List<String> after}) {
  final String word = meal.label.toLowerCase();
  final int total = after.length;
  final List<int> moved = <int>[
    for (int i = 0; i < after.length; i++)
      if (i >= before.length || before[i] != after[i]) i,
  ];
  // A swap of two neighbours has no direction (the server is told only the new order): the dish named first is the one
  // now higher.
  if (moved.length == 2 && moved[1] == moved[0] + 1 && before[moved[0]] == after[moved[1]]) {
    return 'Swapped "${after[moved[0]]}" and "${after[moved[1]]}" on the $word menu: "${after[moved[0]]}" is now '
        'place ${moved[0] + 1} of $total.';
  }
  for (final String name in after) {
    final List<String> rest = <String>[for (final String n in before) if (n != name) n];
    final List<String> restAfter = <String>[for (final String n in after) if (n != name) n];
    if (moved.isNotEmpty && listEquals(rest, restAfter)) {
      return 'Moved "$name" to place ${after.indexOf(name) + 1} of $total on the $word menu.';
    }
  }
  return 'Put the $word menu in a new order: ${moved.length} of $total dishes changed place.';
}

/// One dish as the dashboard lists it.
@immutable
class MealDishRow {
  const MealDishRow({
    required this.id,
    required this.collegeId,
    required this.meal,
    required this.name,
    required this.weekdays,
    required this.active,
    required this.order,
  });

  final String id;
  final String collegeId;
  final MealDishMeal meal;
  final String name;

  /// Monday 1 to Sunday 7.
  final List<int> weekdays;

  /// False once switched off: it is no longer on the menu students choose from.
  final bool active;

  /// Its place in its meal's list, 0 first.
  final int order;

  @override
  bool operator ==(Object other) =>
      other is MealDishRow &&
      other.id == id &&
      other.collegeId == collegeId &&
      other.meal == meal &&
      other.name == name &&
      listEquals(other.weekdays, weekdays) &&
      other.active == active &&
      other.order == order;

  @override
  int get hashCode => Object.hash(id, collegeId, meal, name, Object.hashAll(weekdays), active, order);
}

/// What one change to the demo menu came to: done, or refused with a sentence and the entry it is about ("name",
/// "weekdays", "orderedIds").
class MealMenuPortAnswer {
  const MealMenuPortAnswer.done([this.id]) : sentence = null, field = null;

  const MealMenuPortAnswer.refused(String this.sentence, {this.field}) : id = null;

  final String? id;
  final String? sentence;
  final String? field;

  bool get done => sentence == null;
}

/// The demo build's menu, as the practice dashboard reaches it.
abstract interface class DemoMealMenuPort {
  /// Every dish of [collegeId], switched-off ones included, lunch first, each meal in its order.
  List<MealDishRow> rows(String collegeId);

  MealDishRow? byId(String id);

  MealMenuPortAnswer add({
    required String collegeId,
    required MealDishMeal meal,
    required String name,
    required List<int> weekdays,
  });

  MealMenuPortAnswer update(String id, {required String name, required List<int> weekdays});

  MealMenuPortAnswer setActive(String id, {required bool active});

  MealMenuPortAnswer reorder({required String collegeId, required MealDishMeal meal, required List<String> orderedIds});
}
