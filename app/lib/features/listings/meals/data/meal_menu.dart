// The college's menu, as plain values: one dish of one meal (lunch or dinner), served on some weekdays. "Today's
// menu" for a meal is the college's switched-on dishes of that meal whose weekdays include the college's day. A dish
// that was used keeps its name on the meal it was used for (a meal stores the name, not only the dish), so renaming
// or switching off a dish never changes an old meal.
import 'package:flutter/foundation.dart';

import 'meal.dart';

/// One dish of a college's menu, as a student's form lists it.
@immutable
class MealDish {
  const MealDish({required this.id, required this.type, required this.name, required this.weekdays});

  final String id;
  final MealType type;
  final String name;

  /// The weekdays it is served, Monday 1 to Sunday 7.
  final List<int> weekdays;

  /// True when it is served on [day].
  bool servedOn(MealDay day) => weekdays.contains(day.weekday);

  @override
  bool operator ==(Object other) =>
      other is MealDish &&
      other.id == id &&
      other.type == type &&
      other.name == name &&
      listEquals(other.weekdays, weekdays);

  @override
  int get hashCode => Object.hash(id, type, name, Object.hashAll(weekdays));

  @override
  String toString() => 'MealDish($id, ${type.name}, $name)';
}

/// The dishes of [type] in [menu] (today's menu, as "today" answered it), in the menu's order.
List<MealDish> dishesOf(List<MealDish> menu, MealType type) => <MealDish>[
      for (final MealDish dish in menu)
        if (dish.type == type) dish,
    ];

/// The dish [id] in [menu], or null.
MealDish? dishById(List<MealDish> menu, String? id) {
  if (id == null) return null;
  for (final MealDish dish in menu) {
    if (dish.id == id) return dish;
  }
  return null;
}
