// The cafeteria's menu: which dishes a college serves for lunch and for dinner, on which weekdays. Students read
// "today's menu" (the switched-on dishes of a meal whose weekdays include the college's own today); the give,
// ask and trade forms list it. Developers edit it on the dashboard's Meal menu (college staff do not: the owner
// said "keep staff limited"), and every change is a line of the dashboard's audit log.
//
// A dish is never deleted: a developer switches it off. Meals, asks and trades keep the dish's NAME as it was
// when they were made, so a rename never rewrites an old meal.
import 'package:serverpod/serverpod.dart';

import '../admin/admin_audit_log.dart';
import '../generated/protocol.dart';
import '../shared/rule_failure.dart';
import '../shared/schema_extras.dart';
import 'college_time.dart';
import 'meal_words.dart';

/// The longest dish name.
const maxDishNameLength = 60;

const _weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

class MealMenuService {
  const MealMenuService();

  static const _audit = AdminAuditLog();

  // ---------------------------------------------------------------------------------------------------------
  // What students read
  // ---------------------------------------------------------------------------------------------------------

  /// Today's menu of [collegeId] on the college day [wall]: its switched-on dishes served on that weekday, lunch
  /// first, each meal in its order.
  Future<List<MealDish>> todayMenu(
    Session session,
    int collegeId,
    CollegeWall wall, {
    Transaction? tx,
  }) async {
    await SchemaExtras.ensure(session);
    final rows = await MealDish.db.find(
      session,
      where: (t) => t.collegeId.equals(collegeId) & t.active.equals(true),
      orderByList: (t) => [t.sortOrder.asc(), t.id.asc()],
      transaction: tx,
    );
    return [
      for (final type in MealType.values)
        for (final row in rows)
          if (row.mealType == type && row.weekdays.contains(wall.weekday)) row,
    ];
  }

  /// The dish [dishId] when it is on today's [type] menu of [collegeId]; refused in plain words otherwise
  /// (another college's dish reads the same as one that does not exist).
  Future<MealDish> onTodaysMenu(
    Session session,
    Transaction tx, {
    required int collegeId,
    required MealType type,
    required int dishId,
    required CollegeWall wall,
    required String field,
  }) async {
    final dish = await MealDish.db.findById(session, dishId, transaction: tx);
    if (dish == null ||
        dish.collegeId != collegeId ||
        dish.mealType != type ||
        !dish.active ||
        !dish.weekdays.contains(wall.weekday)) {
      throw RuleFailure.invalid(field, dishNotOnMenu(type));
    }
    return dish;
  }

  static MealDishView view(MealDish dish) => MealDishView(
    id: dish.id!,
    type: dish.mealType,
    name: dish.name,
    weekdays: dish.weekdays,
  );

  // ---------------------------------------------------------------------------------------------------------
  // The developer dashboard's Meal menu
  // ---------------------------------------------------------------------------------------------------------

  /// Every dish of [collegeId], switched off ones included, lunch first, each meal in its order.
  Future<List<AdminMealDishRow>> adminRows(
    Session session,
    int collegeId,
  ) async {
    await SchemaExtras.ensure(session);
    await _college(session, null, collegeId);
    final rows = await MealDish.db.find(
      session,
      where: (t) => t.collegeId.equals(collegeId),
      orderByList: (t) => [t.sortOrder.asc(), t.id.asc()],
    );
    return [
      for (final type in MealType.values)
        for (final row in rows)
          if (row.mealType == type)
            AdminMealDishRow(
              id: row.id!,
              collegeId: row.collegeId,
              type: row.mealType,
              name: row.name,
              weekdays: row.weekdays,
              active: row.active,
              sortOrder: row.sortOrder,
            ),
    ];
  }

  /// Adds a dish last on [collegeId]'s [type] menu. A name already on that meal's menu is refused.
  Future<MealDish> add(
    Session session, {
    required Student actor,
    required int collegeId,
    required MealType type,
    required String name,
    required List<int> weekdays,
  }) async {
    await SchemaExtras.ensure(session);
    final cleanName = _cleanName(name);
    final days = _cleanWeekdays(weekdays);
    return session.db.transaction((tx) async {
      await _lock(session, tx);
      final college = await _college(session, tx, collegeId);
      final siblings = await _siblings(session, tx, collegeId, type);
      _checkNameFree(siblings, cleanName);
      final last = siblings.fold<int>(
        0,
        (top, s) => s.sortOrder > top ? s.sortOrder : top,
      );
      final row = await MealDish.db.insertRow(
        session,
        MealDish(
          collegeId: collegeId,
          mealType: type,
          name: cleanName,
          weekdays: days,
          active: true,
          sortOrder: last + 100,
        ),
        transaction: tx,
      );
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'meal_dish.add',
        targetKind: 'meal_dish',
        targetId: row.id,
        collegeId: college.id,
        detail:
            'Added "$cleanName" to the ${mealWord(type)} menu, served '
            '${_daysText(days)}.',
      );
      return row;
    });
  }

  /// Renames a dish or changes its weekdays. Old meals keep the name they were made with.
  Future<MealDish> update(
    Session session, {
    required Student actor,
    required int dishId,
    required String name,
    required List<int> weekdays,
  }) async {
    final cleanName = _cleanName(name);
    final days = _cleanWeekdays(weekdays);
    return session.db.transaction((tx) async {
      await _lock(session, tx);
      final row = await _find(session, tx, dishId);
      final sameDays = _daysText(row.weekdays) == _daysText(days);
      if (row.name == cleanName && sameDays) return row;
      final siblings = await _siblings(
        session,
        tx,
        row.collegeId,
        row.mealType,
      );
      _checkNameFree(siblings.where((s) => s.id != dishId), cleanName);
      final updated = await MealDish.db.updateRow(
        session,
        row.copyWith(name: cleanName, weekdays: days),
        columns: (t) => [t.name, t.weekdays],
        transaction: tx,
      );
      final meal = mealWord(row.mealType);
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'meal_dish.update',
        targetKind: 'meal_dish',
        targetId: dishId,
        collegeId: row.collegeId,
        // Names the dish, never its id, and says what changed (M11, 2026-12-20).
        detail: row.name != cleanName && !sameDays
            ? 'Renamed the $meal dish "${row.name}" to "$cleanName" and '
                  'changed its days to ${_daysText(days)}.'
            : row.name != cleanName
            ? 'Renamed the $meal dish "${row.name}" to "$cleanName".'
            : 'Changed the days of the $meal dish "${row.name}" to '
                  '${_daysText(days)}.',
      );
      return updated;
    });
  }

  /// Switches a dish off (it leaves today's menu) or on again.
  Future<MealDish> setActive(
    Session session, {
    required Student actor,
    required int dishId,
    required bool active,
  }) => session.db.transaction((tx) async {
    await _lock(session, tx);
    final row = await _find(session, tx, dishId);
    if (row.active == active) return row;
    final updated = await MealDish.db.updateRow(
      session,
      row.copyWith(active: active),
      columns: (t) => [t.active],
      transaction: tx,
    );
    await _audit.record(
      session,
      tx: tx,
      actor: actor,
      action: active ? 'meal_dish.on' : 'meal_dish.off',
      targetKind: 'meal_dish',
      targetId: dishId,
      collegeId: row.collegeId,
      detail: active
          ? 'Switched "${row.name}" back on for ${mealWord(row.mealType)}.'
          : 'Switched "${row.name}" off for ${mealWord(row.mealType)}.',
    );
    return updated;
  });

  /// Puts [collegeId]'s [type] menu in the order of [orderedIds], which must name every dish of that menu,
  /// switched-off ones included, exactly once.
  Future<void> reorder(
    Session session, {
    required Student actor,
    required int collegeId,
    required MealType type,
    required List<int> orderedIds,
  }) => session.db.transaction((tx) async {
    await _lock(session, tx);
    await _college(session, tx, collegeId);
    final siblings = await _siblings(session, tx, collegeId, type);
    final current = {for (final s in siblings) s.id!};
    if (orderedIds.length != current.length ||
        !current.containsAll(orderedIds) ||
        orderedIds.toSet().length != orderedIds.length) {
      throw RuleFailure.invalid(
        'orderedIds',
        'The list must name every dish of this meal exactly once. Reload the '
            'page and try again.',
      );
    }
    final byId = {for (final s in siblings) s.id!: s};
    var changed = false;
    for (var i = 0; i < orderedIds.length; i++) {
      final row = byId[orderedIds[i]]!;
      final place = (i + 1) * 100;
      if (row.sortOrder == place) continue;
      changed = true;
      await MealDish.db.updateRow(
        session,
        row.copyWith(sortOrder: place),
        columns: (t) => [t.sortOrder],
        transaction: tx,
      );
    }
    if (!changed) return;
    await _audit.record(
      session,
      tx: tx,
      actor: actor,
      action: 'meal_dish.reorder',
      targetKind: 'meal_dish',
      collegeId: collegeId,
      detail: reorderWords(
        type,
        before: [for (final s in _inOrder(siblings)) s.name],
        after: [for (final id in orderedIds) byId[id]!.name],
      ),
    );
  });

  /// [siblings] in their order before a reorder.
  static List<MealDish> _inOrder(List<MealDish> siblings) =>
      [...siblings]..sort((a, b) {
        final byPlace = a.sortOrder.compareTo(b.sortOrder);
        return byPlace != 0 ? byPlace : a.id!.compareTo(b.id!);
      });

  /// The activity log's line for a reorder of the [type] menu from [before] to [after] (dish names in order): which
  /// dish moved and to which place. An arrow press swaps two neighbours, worded with no direction (2026-12-21: an up
  /// press was logged as the OTHER dish going down). A drag that moved one dish names it; anything else says how many
  /// dishes changed place.
  static String reorderWords(
    MealType type, {
    required List<String> before,
    required List<String> after,
  }) {
    final meal = mealWord(type);
    final total = after.length;
    final moved = [
      for (var i = 0; i < after.length; i++)
        if (i >= before.length || before[i] != after[i]) i,
    ];
    if (moved.length == 2 &&
        moved[1] == moved[0] + 1 &&
        before[moved[0]] == after[moved[1]]) {
      // The server is told only the new order, not which arrow was pressed, so a swap of two neighbours has no
      // direction: the dish named first is the one now higher.
      final lower = after[moved[1]];
      final higher = after[moved[0]];
      return 'Swapped "$higher" and "$lower" on the $meal menu: "$higher" is '
          'now place ${moved[0] + 1} of $total.';
    }
    // One dish taken out and put back elsewhere: the rest keep their order.
    for (final name in after) {
      final rest = [
        for (final n in before)
          if (n != name) n,
      ];
      final restAfter = [
        for (final n in after)
          if (n != name) n,
      ];
      if (moved.isNotEmpty && _sameList(rest, restAfter)) {
        return 'Moved "$name" to place ${after.indexOf(name) + 1} of $total on '
            'the $meal menu.';
      }
    }
    return 'Put the $meal menu in a new order: ${moved.length} of $total '
        'dishes changed place.';
  }

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  // ---------------------------------------------------------------------------------------------------------

  /// Menu edits take turns, so two developers cannot both take one name or one last place. Its own number in
  /// the two-number form of the advisory lock (meals_service.dart lists the others).
  Future<void> _lock(Session session, Transaction tx) =>
      session.db.unsafeExecute(
        'SELECT pg_advisory_xact_lock(4117208, 0)',
        transaction: tx,
      );

  Future<College> _college(
    Session session,
    Transaction? tx,
    int collegeId,
  ) async {
    final college = await College.db.findById(
      session,
      collegeId,
      transaction: tx,
    );
    if (college == null) {
      throw RuleFailure.invalid('collegeId', 'Pick a college.');
    }
    return college;
  }

  Future<MealDish> _find(Session session, Transaction tx, int dishId) async {
    final row = await MealDish.db.findById(session, dishId, transaction: tx);
    if (row == null) {
      throw RuleFailure.forbidden('This dish is no longer on the menu list.');
    }
    return row;
  }

  Future<List<MealDish>> _siblings(
    Session session,
    Transaction tx,
    int collegeId,
    MealType type,
  ) => MealDish.db.find(
    session,
    where: (t) => t.collegeId.equals(collegeId) & t.mealType.equals(type),
    transaction: tx,
  );

  static String _cleanName(String name) {
    final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty) {
      throw RuleFailure.invalid('name', 'Give the dish a name.');
    }
    if (clean.length > maxDishNameLength) {
      throw RuleFailure.invalid(
        'name',
        'Keep the name to $maxDishNameLength letters or fewer.',
      );
    }
    return clean;
  }

  static List<int> _cleanWeekdays(List<int> weekdays) {
    final days = weekdays.toSet().toList()..sort();
    if (days.isEmpty) {
      throw RuleFailure.invalid('weekdays', 'Pick at least one day.');
    }
    if (days.any((d) => d < 1 || d > 7)) {
      throw RuleFailure.invalid('weekdays', 'Pick days of the week only.');
    }
    return days;
  }

  static void _checkNameFree(Iterable<MealDish> siblings, String name) {
    final lower = name.toLowerCase();
    if (siblings.any((s) => s.name.toLowerCase() == lower)) {
      throw RuleFailure.invalid(
        'name',
        'This meal already has a dish called "$name".',
      );
    }
  }

  /// "Sun, Tue, Thu": the days in the week's order as the college reads it, Sunday first.
  static String _daysText(List<int> days) {
    final sorted = [...days]..sort((a, b) => (a % 7).compareTo(b % 7));
    return sorted.map((d) => _weekdayNames[d - 1]).join(', ');
  }
}
