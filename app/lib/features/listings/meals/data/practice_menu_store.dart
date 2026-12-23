// The PRACTICE copy's menu store: every college's dishes, in the phone's memory. It starts with the cafeteria's dishes
// for Lander College (practice_menu.dart, made from the canon file); the other made-up colleges have no meal times
// (meal_release_times.dart) and so no dishes. The practice dashboard's "Meal menu" changes it through the router
// (core/router/app_router.dart hands the dashboard a way in), and the give sheet, the ask and the trade read today's
// menu from it. The server build never reads this file.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/data/tenants.dart';
import 'meal.dart';
import 'meal_menu.dart';
import 'practice_menu.dart';

/// One dish as the store keeps it: everything about it, switched off or not.
@immutable
class StoredDish {
  const StoredDish({
    required this.id,
    required this.tenantId,
    required this.type,
    required this.name,
    required this.weekdays,
    required this.active,
    required this.order,
  });

  final String id;
  final String tenantId;
  final MealType type;
  final String name;
  final List<int> weekdays;
  final bool active;
  final int order;

  StoredDish copyWith({String? name, List<int>? weekdays, bool? active, int? order}) => StoredDish(
        id: id,
        tenantId: tenantId,
        type: type,
        name: name ?? this.name,
        weekdays: weekdays ?? this.weekdays,
        active: active ?? this.active,
        order: order ?? this.order,
      );

  MealDish get asDish => MealDish(id: id, type: type, name: name, weekdays: weekdays);

  @override
  bool operator ==(Object other) =>
      other is StoredDish &&
      other.id == id &&
      other.tenantId == tenantId &&
      other.type == type &&
      other.name == name &&
      listEquals(other.weekdays, weekdays) &&
      other.active == active &&
      other.order == order;

  @override
  int get hashCode => Object.hash(id, tenantId, type, name, Object.hashAll(weekdays), active, order);
}

/// The shortest and longest a dish's name may be (the server's limits too).
const int dishNameShortest = 2;
const int dishNameLongest = 60;

/// The words of the store's refusals.
const String dishNameLengthWords = 'Use $dishNameShortest to $dishNameLongest characters for the name.';
const String dishWeekdaysWords = 'Pick at least one day.';
String dishNameTakenWords(MealType type) => 'There is already a ${type.word} dish with that name.';
const String dishOrderWords = 'Name every dish of that meal once.';

/// The store. The ids are "dish-1" upward, in the canon file's order.
class PracticeMenu extends Notifier<List<StoredDish>> {
  int _made = 0;

  @override
  List<StoredDish> build() {
    final Map<MealType, int> order = <MealType, int>{};
    final List<StoredDish> seeded = <StoredDish>[];
    for (final PracticeDish d in practiceMenu) {
      _made += 1;
      final int at = order[d.type] ?? 0;
      order[d.type] = at + 1;
      seeded.add(
        StoredDish(
          id: 'dish-$_made',
          tenantId: landerCollegeId,
          type: d.type,
          name: d.name,
          weekdays: d.weekdays,
          active: true,
          order: at,
        ),
      );
    }
    return List<StoredDish>.unmodifiable(seeded);
  }

  /// Every dish of [tenantId], lunch first, each meal in its order.
  List<StoredDish> of(String tenantId) => <StoredDish>[
        for (final MealType type in MealType.values)
          ...(<StoredDish>[
            for (final StoredDish d in state)
              if (d.tenantId == tenantId && d.type == type) d,
          ]..sort((StoredDish a, StoredDish b) => a.order.compareTo(b.order))),
      ];

  StoredDish? byId(String id) {
    for (final StoredDish d in state) {
      if (d.id == id) return d;
    }
    return null;
  }

  static String? _check(String name, List<int> weekdays) {
    final String trimmed = name.trim();
    if (trimmed.length < dishNameShortest || trimmed.length > dishNameLongest) return dishNameLengthWords;
    if (weekdays.isEmpty) return dishWeekdaysWords;
    return null;
  }

  bool _taken(String tenantId, MealType type, String name, {String? except}) => state.any(
        (StoredDish d) =>
            d.tenantId == tenantId &&
            d.type == type &&
            d.id != except &&
            d.name.toLowerCase() == name.trim().toLowerCase(),
      );

  static List<int> _days(List<int> weekdays) => List<int>.unmodifiable(weekdays.toSet().toList()..sort());

  /// Adds a dish last on [tenantId]'s [type] menu. Answers ([id], null), or (null, the refusal and its field).
  ({String? id, String? refusal, String? field}) add({
    required String tenantId,
    required MealType type,
    required String name,
    required List<int> weekdays,
  }) {
    final String? wrong = _check(name, weekdays);
    if (wrong != null) return (id: null, refusal: wrong, field: weekdays.isEmpty ? 'weekdays' : 'name');
    if (_taken(tenantId, type, name)) return (id: null, refusal: dishNameTakenWords(type), field: 'name');
    _made += 1;
    final String id = 'dish-$_made';
    final int last = state.where((StoredDish d) => d.tenantId == tenantId && d.type == type).length;
    state = List<StoredDish>.unmodifiable(<StoredDish>[
      ...state,
      StoredDish(
        id: id,
        tenantId: tenantId,
        type: type,
        name: name.trim(),
        weekdays: _days(weekdays),
        active: true,
        order: last,
      ),
    ]);
    return (id: id, refusal: null, field: null);
  }

  /// Renames the dish [id] or changes its weekdays.
  ({String? refusal, String? field}) update(String id, {required String name, required List<int> weekdays}) {
    final StoredDish? dish = byId(id);
    if (dish == null) return (refusal: 'No such dish.', field: null);
    final String? wrong = _check(name, weekdays);
    if (wrong != null) return (refusal: wrong, field: weekdays.isEmpty ? 'weekdays' : 'name');
    if (_taken(dish.tenantId, dish.type, name, except: id)) {
      return (refusal: dishNameTakenWords(dish.type), field: 'name');
    }
    _put(dish.copyWith(name: name.trim(), weekdays: _days(weekdays)));
    return (refusal: null, field: null);
  }

  /// Switches the dish [id] off (it leaves today's menu) or on again.
  String? setActive(String id, {required bool active}) {
    final StoredDish? dish = byId(id);
    if (dish == null) return 'No such dish.';
    _put(dish.copyWith(active: active));
    return null;
  }

  /// Puts [tenantId]'s [type] menu in the order of [orderedIds], which must name each of its dishes once.
  String? reorder({required String tenantId, required MealType type, required List<String> orderedIds}) {
    final Set<String> mine = <String>{
      for (final StoredDish d in state)
        if (d.tenantId == tenantId && d.type == type) d.id,
    };
    if (orderedIds.length != mine.length || !mine.containsAll(orderedIds)) return dishOrderWords;
    state = List<StoredDish>.unmodifiable(<StoredDish>[
      for (final StoredDish d in state)
        if (mine.contains(d.id)) d.copyWith(order: orderedIds.indexOf(d.id)) else d,
    ]);
    return null;
  }

  void _put(StoredDish dish) {
    state = List<StoredDish>.unmodifiable(<StoredDish>[
      for (final StoredDish d in state)
        if (d.id == dish.id) dish else d,
    ]);
  }

  /// Today's menu at [tenantId] on [day]: its switched-on dishes served that day, lunch first, each meal in order.
  List<MealDish> todayAt(String tenantId, MealDay day) => List<MealDish>.unmodifiable(<MealDish>[
        for (final StoredDish d in of(tenantId))
          if (d.active && d.weekdays.contains(day.weekday)) d.asDish,
      ]);
}

final NotifierProvider<PracticeMenu, List<StoredDish>> practiceMenuProvider =
    NotifierProvider<PracticeMenu, List<StoredDish>>(PracticeMenu.new);
