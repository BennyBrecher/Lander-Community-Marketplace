// The developer dashboard's MEAL MENU: the dishes students choose from when they give, ask for or trade a meal. One
// college and one meal (Lunch, Dinner) at a time, in the order students see them.
//
// What can be done to a dish, and what each means:
// - ADD one: its name, its meal, and the weekdays it is served. It goes last in its meal's list.
// - EDIT its name or its weekdays. Meals given earlier keep the name the dish had then.
// - MOVE it up or down.
// - SWITCH IT OFF: it leaves the menu students choose from (today's and every day's), and can be switched on again.
//   There is no delete.
// Developers only (Benny: "keep staff limited"). Every change is written to the activity log.
//
// ONE CORE, TWO LAYOUTS, as the Categories page has: [MealMenuCore] holds the college and meal showing, the answer,
// and what each action does and asks; the phone's card and the desktop layout's table only draw.
//
// KEYS (for tests): everything about one dish ends in ":" and its id ("dash-dish-edit:dish-3").
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/dashboard/dashboard_sheets.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';
import '../data/meal_menu_port.dart';
import 'dashboard_desktop_records.dart';
import 'dashboard_parts.dart';
import 'dashboard_sheets.dart';

/// The page's name, on the rail, on the phone's chip, and over its table.
const String mealMenuTitle = 'Meal menu';

/// The sentence under the page's title on the desktop layout, and under the card on a phone.
const String mealMenuNoteWords = 'Students choose from the dishes switched on and served that day. A meal already '
    'given keeps the name its dish had then.';

/// What a meal with no dish at all says.
String mealMenuEmptyWords(MealDishMeal meal) => 'No ${meal.label.toLowerCase()} dishes yet.';

/// The two meals, with the key and the words each has on the switch in both layouts.
final List<({MealDishMeal value, String key, String label})> mealMenuMeals =
    <({MealDishMeal value, String key, String label})>[
      for (final MealDishMeal m in MealDishMeal.values) (value: m, key: 'dash-meal-menu-${m.name}', label: m.label),
    ];

/// What both layouts of the Meal menu share.
abstract class MealMenuCore<W extends ConsumerStatefulWidget> extends DashLoadState<W, List<MealDishRow>> {
  /// The colleges, once read, and the one showing.
  List<CollegeRow>? colleges;
  String? collegeId;

  /// The meal showing.
  MealDishMeal meal = MealDishMeal.lunch;

  @override
  Future<AdminAnswer<List<MealDishRow>>> fetch() async {
    if (collegeId == null) {
      final AdminAnswer<List<CollegeRow>> read = await ref.read(adminApiProvider).colleges();
      switch (read) {
        case AdminRefused<List<CollegeRow>>(:final AdminProblem problem):
          return AdminRefused<List<MealDishRow>>(problem);
        case AdminGot<List<CollegeRow>>(:final List<CollegeRow> value):
          colleges = value;
          if (value.isEmpty) return const AdminGot<List<MealDishRow>>(<MealDishRow>[]);
          collegeId = value.first.id;
      }
    }
    return ref.read(adminApiProvider).mealDishes(collegeId!);
  }

  /// Reads the college again. An answer that arrives after another college was chosen is dropped.
  @override
  Future<void> reload() async {
    final String? asked = collegeId;
    final AdminAnswer<List<MealDishRow>> next = await fetch();
    if (mounted && (asked == null || asked == collegeId)) setState(() => answer = next);
  }

  void chooseCollege(String id) {
    if (id == collegeId) return;
    playHaptic(ref, Haptic.selection);
    setState(() {
      collegeId = id;
      answer = null;
    });
    unawaited(reload());
  }

  void chooseMeal(MealDishMeal next) {
    if (next == meal) return;
    playHaptic(ref, Haptic.selection);
    setState(() => meal = next);
  }

  /// The college showing, as its name.
  String get collegeName =>
      colleges?.where((CollegeRow c) => c.id == collegeId).firstOrNull?.name ?? '';

  /// The dishes of the meal showing, in order.
  List<MealDishRow> rowsOf(List<MealDishRow> all) => <MealDishRow>[
        for (final MealDishRow d in all)
          if (d.meal == meal) d,
      ]..sort((MealDishRow a, MealDishRow b) => a.order.compareTo(b.order));

  /// "34 dishes, 2 switched off".
  static String countWords(List<MealDishRow> rows) {
    final int off = rows.where((MealDishRow d) => !d.active).length;
    final String all = plural(rows.length, 'dish', 'dishes');
    return off == 0 ? all : '$all, $off switched off';
  }

  void _show(List<MealDishRow> rows) {
    setState(() => answer = AdminGot<List<MealDishRow>>(rows));
    ref.read(dashChangesProvider.notifier).note();
  }

  // ─── The college menu, the actions ──────────────────────────────────────────────────────────────────────────────

  /// The college switch: a short menu, when there is more than one college.
  Widget? collegeMenu() {
    final List<CollegeRow>? all = colleges;
    if (all == null || all.length < 2) return null;
    return DeskMenuButton(
      key: const Key('dash-meal-menu-college'),
      lead: 'College',
      label: collegeName,
      items: <DeskMenuItem>[
        for (final CollegeRow c in all)
          DeskMenuItem(
            key: Key('dash-meal-menu-college:${c.id}'),
            label: c.name,
            selected: c.id == collegeId,
            onTap: () => chooseCollege(c.id),
          ),
      ],
    );
  }

  DashDo addAction() => DashDo(
        key: const Key('dash-dish-add'),
        label: 'Add dish',
        semantics: 'Add a ${meal.label.toLowerCase()} dish',
        icon: AppIcons.add,
        onTap: collegeId == null ? null : () => unawaited(_openForm()),
      );

  DashDo editAction(MealDishRow d) => DashDo(
        key: Key('dash-dish-edit:${d.id}'),
        label: 'Edit',
        semantics: 'Edit ${d.name}',
        onTap: () => unawaited(_openForm(editing: d)),
      );

  DashDo moveAction(List<MealDishRow> rows, MealDishRow d, {required bool up}) {
    final int at = rows.indexWhere((MealDishRow other) => other.id == d.id);
    final bool can = up ? at > 0 : at >= 0 && at < rows.length - 1;
    return DashDo(
      key: Key('dash-dish-${up ? 'up' : 'down'}:${d.id}'),
      label: up ? 'Move up' : 'Move down',
      semantics: 'Move ${d.name} ${up ? 'up' : 'down'}',
      icon: up ? AppIcons.moveUp : AppIcons.moveDown,
      onTap: can ? () => unawaited(_move(rows, at, up ? at - 1 : at + 1)) : null,
    );
  }

  DashDo switchAction(MealDishRow d) => DashDo(
        key: Key('dash-dish-${d.active ? 'off' : 'on'}:${d.id}'),
        label: d.active ? 'Switch off' : 'Switch on',
        semantics: '${d.active ? 'Switch off' : 'Switch on'} ${d.name}',
        onTap: () => unawaited(_setActive(d, active: !d.active)),
      );

  /// The marks after a dish's name: a word, never a colour alone.
  List<Widget> marksOf(MealDishRow d) => <Widget>[
        if (!d.active) DashChip('Switched off', key: Key('dash-dish-off-mark:${d.id}')),
      ];

  Future<void> _openForm({MealDishRow? editing}) async {
    final String? college = collegeId;
    if (college == null) return;
    playHaptic(ref, Haptic.selection);
    final List<MealDishRow>? rows = await showDashSheet<List<MealDishRow>>(
      context,
      builder: (_) => _DishForm(collegeId: college, meal: editing?.meal ?? meal, editing: editing),
    );
    if (rows == null || !mounted) return;
    _show(rows);
    dashToast(
      context,
      ref,
      problem: null,
      // "Meals given earlier keep the old name." only when the name changed (2026-12-21: it was said after a change
      // of the days alone).
      done: editing == null
          ? 'Dish added, last in its list.'
          : rows.any((MealDishRow d) => d.id == editing.id && d.name != editing.name)
              ? 'Saved. Meals given earlier keep the old name.'
              : 'Saved.',
    );
  }

  Future<void> _move(List<MealDishRow> rows, int from, int to) async {
    final String? college = collegeId;
    if (college == null) return;
    playHaptic(ref, Haptic.selection);
    final List<String> ids = <String>[for (final MealDishRow d in rows) d.id];
    final String moved = ids.removeAt(from);
    ids.insert(to, moved);
    final AdminAnswer<List<MealDishRow>> result =
        await ref.read(adminApiProvider).reorderMealDishes(collegeId: college, meal: meal, orderedIds: ids);
    if (!mounted) return;
    switch (result) {
      case AdminGot<List<MealDishRow>>(:final List<MealDishRow> value):
        _show(value);
      case AdminRefused<List<MealDishRow>>(:final AdminProblem problem):
        dashToast(context, ref, problem: problem, done: '');
    }
  }

  Future<void> _setActive(MealDishRow d, {required bool active}) async {
    playHaptic(ref, Haptic.selection);
    final AdminAnswer<List<MealDishRow>> result =
        await ref.read(adminApiProvider).setMealDishActive(d.id, active: active);
    if (!mounted) return;
    dashToast(
      context,
      ref,
      problem: result.problemOrNull,
      done: active ? '"${d.name}" is on the menu again.' : '"${d.name}" is off the menu. Meals given keep it.',
    );
    final List<MealDishRow>? rows = result.valueOrNull;
    if (rows != null) _show(rows);
  }
}

/// The form "Add dish" and "Edit" open: the name and the weekdays. A refusal that names an entry shows under it; any
/// other shows above the button, and what was typed is kept.
class _DishForm extends ConsumerStatefulWidget {
  const _DishForm({required this.collegeId, required this.meal, required this.editing});

  final String collegeId;
  final MealDishMeal meal;
  final MealDishRow? editing;

  @override
  ConsumerState<_DishForm> createState() => _DishFormState();
}

class _DishFormState extends ConsumerState<_DishForm> {
  late final TextEditingController _name = TextEditingController(text: widget.editing?.name ?? '');
  late final Set<int> _days = <int>{...?widget.editing?.weekdays};
  AdminProblem? _problem;
  bool _waiting = false;

  static const int _shortest = 2;
  static const int _longest = 60;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_waiting) return;
    final String name = _name.text.trim();
    if (name.length < _shortest || name.length > _longest) {
      playHaptic(ref, Haptic.error);
      setState(
        () => _problem = const AdminProblem(
          AdminProblemKind.invalid,
          'Use $_shortest to $_longest characters for the name.',
          field: 'name',
        ),
      );
      return;
    }
    if (_days.isEmpty) {
      playHaptic(ref, Haptic.error);
      setState(
        () => _problem = const AdminProblem(AdminProblemKind.invalid, 'Pick at least one day.', field: 'weekdays'),
      );
      return;
    }
    setState(() => _waiting = true);
    final List<int> days = _days.toList()..sort();
    final MealDishRow? editing = widget.editing;
    final AdminAnswer<List<MealDishRow>> answer = editing == null
        ? await ref
              .read(adminApiProvider)
              .addMealDish(collegeId: widget.collegeId, meal: widget.meal, name: name, weekdays: days)
        : await ref.read(adminApiProvider).updateMealDish(editing.id, name: name, weekdays: days);
    if (!mounted) return;
    switch (answer) {
      case AdminGot<List<MealDishRow>>(:final List<MealDishRow> value):
        playHaptic(ref, Haptic.success);
        Navigator.of(context).pop(value);
      case AdminRefused<List<MealDishRow>>(:final AdminProblem problem):
        playHaptic(ref, Haptic.error);
        setState(() {
          _waiting = false;
          _problem = problem;
        });
    }
  }

  String? _under(String field) =>
      _problem?.kind == AdminProblemKind.invalid && _problem?.field == field ? _problem!.sentence : null;

  @override
  Widget build(BuildContext context) {
    final MealDishRow? editing = widget.editing;
    final AdminProblem? problem = _problem;
    final bool desktop = DashDesktop.of(context);
    final String? dayProblem = _under('weekdays');
    final bool underAField = _under('name') != null || dayProblem != null;
    final bool mayPress = !_waiting && problem?.kind != AdminProblemKind.notAllowed;
    return DashSheetBody(
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            editing != null ? 'Edit "${editing.name}"' : 'Add a ${widget.meal.label.toLowerCase()} dish',
            key: const Key('dash-dish-form-title'),
            style: AppType.title3,
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(
          editing != null
              ? 'Meals already given keep the name the dish had then.'
              : 'It goes last in the ${widget.meal.label.toLowerCase()} list.',
          key: const Key('dash-dish-form-words'),
          style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
        ),
        const SizedBox(height: AppSpace.s16),
        DashFormField(
          label: 'Name',
          controller: _name,
          // An example that is not on the seeded menu (the dialog refuses a dish the menu already has).
          placeholder: 'Potato Kugel',
          fieldKey: const Key('dash-dish-name'),
          problem: _under('name'),
          helper: '$_shortest to $_longest characters, and no two dishes of one meal share a name.',
          onChanged: (_) {
            if (_problem != null) setState(() => _problem = null);
          },
          deskAutofocus: true,
          onSubmitted: desktop && mayPress ? (_) => unawaited(_send()) : null,
          clearBelow: AppSpace.s40 + AppSpace.s16 + 56 + AppSpace.s8 + AppMetrics.minTapTarget + AppSpace.s24,
        ),
        const FormFieldLabel('Served on'),
        // One line when the seven fit, else four and three; equal gaps, and a chip keeps its width ticked or not.
        EvenChipRow(
          chips: <Widget>[
            for (final ({int day, String short, String long}) d in menuWeekdays)
              InsetChip(
                key: Key('dash-dish-day-${d.day}'),
                dense: true,
                stretch: true,
                label: d.short,
                selected: _days.contains(d.day),
                onTap: () => setState(() {
                  _days.contains(d.day) ? _days.remove(d.day) : _days.add(d.day);
                  _problem = null;
                }),
              ),
          ],
          labels: <String>[for (final ({int day, String short, String long}) d in menuWeekdays) d.short],
        ),
        if (dayProblem != null) ...<Widget>[
          const SizedBox(height: AppSpace.s4),
          ErrorLine(dayProblem, key: const Key('dash-dish-days-problem')),
        ],
        const SizedBox(height: AppSpace.s16),
        if (problem != null && !underAField) ...<Widget>[
          if (desktop)
            ErrorLine(problem.sentence, key: const Key('dash-dish-problem'))
          else
            Center(child: ErrorLine(problem.sentence, key: const Key('dash-dish-problem'), centred: true)),
          const SizedBox(height: AppSpace.s12),
        ],
        DashSheetButtons(
          mainKey: const Key('dash-dish-submit'),
          label: _waiting ? 'Saving…' : (editing == null ? 'Add dish' : 'Save'),
          onPressed: mayPress ? () => unawaited(_send()) : null,
          cancelKey: const Key('dash-dish-cancel'),
          onCancel: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

// ─── The phone's card ─────────────────────────────────────────────────────────────────────────────────────────────

class MealMenuCard extends ConsumerStatefulWidget {
  const MealMenuCard({super.key});

  @override
  ConsumerState<MealMenuCard> createState() => _MealMenuCardState();
}

class _MealMenuCardState extends MealMenuCore<MealMenuCard> {
  /// A move drawn as its arrow alone in a 44-point tap area, its words spoken.
  static Widget _arrow(DashDo move) =>
      DashAction(key: move.key, label: '', icon: move.icon, semantics: move.semantics, onTap: move.onTap);

  Widget _row(List<MealDishRow> rows, MealDishRow d) => Padding(
        key: Key('dash-dish:${d.id}'),
        padding: dashRowEndingInActions,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: AppSpace.s8,
              runSpacing: AppSpace.s4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(d.name, style: d.active ? AppType.subheadStrong : AppType.subhead),
                ...marksOf(d),
              ],
            ),
            Text(weekdaysWords(d.weekdays), style: AppType.footnote),
            // One line at 375: the two moves are arrows alone, as the laptop's table has them, with their spoken
            // names ("Move Teriyaki Salmon up"); "Switch off" used to drop to a line of its own on every row.
            DashActions(
              children: <Widget>[
                editAction(d).asAction(),
                _arrow(moveAction(rows, d, up: true)),
                _arrow(moveAction(rows, d, up: false)),
                switchAction(d).asAction(),
              ],
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final Widget? college = collegeMenu();
    return DashCard(
      key: const Key('dash-meal-menu'),
      label: mealMenuTitle,
      note: mealMenuNoteWords,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (college != null) ...<Widget>[
                Align(alignment: Alignment.centerLeft, child: college),
                const SizedBox(height: AppSpace.s8),
              ],
              DashChoice<MealDishMeal>(options: mealMenuMeals, selected: meal, onChanged: chooseMeal),
            ],
          ),
        ),
        ...rowsWhenLoaded('dash-meal-menu', (List<MealDishRow> all) {
          final List<MealDishRow> rows = rowsOf(all);
          return <Widget>[
            DashActions(children: <Widget>[addAction().asAction()]),
            if (rows.isEmpty) DashQuiet(mealMenuEmptyWords(meal), key: const Key('dash-meal-menu-empty')),
            for (final MealDishRow d in rows) _row(rows, d),
          ];
        }),
      ],
    );
  }
}

// ─── The desktop's page ───────────────────────────────────────────────────────────────────────────────────────────

class DeskMealMenuPage extends ConsumerStatefulWidget {
  const DeskMealMenuPage({super.key});

  @override
  ConsumerState<DeskMealMenuPage> createState() => _DeskMealMenuPageState();
}

class _DeskMealMenuPageState extends MealMenuCore<DeskMealMenuPage> {
  @override
  Widget build(BuildContext context) {
    final List<MealDishRow> rows = rowsOf(answer?.valueOrNull ?? const <MealDishRow>[]);
    final Widget? college = collegeMenu();
    final DashDo add = addAction();
    return DeskPage(
      title: mealMenuTitle,
      sentence: 'The dishes students choose from when they give, ask for or trade a meal.',
      scrolls: false,
      actions: <Widget>[
        if (answer?.valueOrNull != null)
          DeskButton(
            key: add.key,
            label: add.label,
            semantics: add.semantics,
            icon: AppIcons.add,
            kind: DeskButtonKind.filled,
            colour: AppColors.brandBlue,
            onTap: add.onTap,
          ),
      ],
      child: KeyedSubtree(
        key: const Key('dash-meal-menu'),
        child: DeskTable<MealDishRow>(
          // A table of its own per meal: switching Lunch and Dinner starts the other list at its top (it kept the
          // scroll position, P20).
          key: ValueKey<MealDishMeal>(meal),
          rows: rows,
          rowKey: (MealDishRow d) => Key('dash-dish:${d.id}'),
          above: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DeskToolbar(
                count: answer?.valueOrNull == null ? null : MealMenuCore.countWords(rows),
                children: <Widget>[
                  ?college,
                  DashChoice<MealDishMeal>(options: mealMenuMeals, selected: meal, onChanged: chooseMeal),
                ],
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(AppDesk.tableSide, 0, AppDesk.tableSide, AppSpace.s12),
                child: Text(mealMenuNoteWords, style: AppType.footnote),
              ),
            ],
          ),
          instead: deskInsteadOfRows<List<MealDishRow>>(
            answer,
            keyPrefix: 'dash-meal-menu',
            onRetry: () => unawaited(reload()),
            isEmpty: (List<MealDishRow> all) => rowsOf(all).isEmpty,
            emptyWords: mealMenuEmptyWords(meal),
          ),
          columns: <DeskColumn<MealDishRow>>[
            DeskColumn<MealDishRow>(
              label: 'Dish',
              flex: 5,
              cell: (_, MealDishRow d) => Row(
                children: <Widget>[
                  Flexible(child: DeskClip(d.name, style: d.active ? DeskClip.strong : DeskClip.plain)),
                  if (!d.active) ...<Widget>[const SizedBox(width: AppSpace.s8), ...marksOf(d)],
                ],
              ),
            ),
            DeskColumn<MealDishRow>(
              label: 'Served on',
              flex: 4,
              cell: (_, MealDishRow d) => DeskClip(weekdaysWords(d.weekdays), style: DeskClip.plain),
            ),
            DeskColumn<MealDishRow>(
              label: 'Order',
              width: 68,
              cell: (_, MealDishRow d) => Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  moveAction(rows, d, up: true).asQuietIcon(),
                  const SizedBox(width: AppSpace.s8),
                  moveAction(rows, d, up: false).asQuietIcon(),
                ],
              ),
            ),
            DeskColumn<MealDishRow>(
              label: 'Actions',
              width: 200,
              end: true,
              cell: (_, MealDishRow d) => DeskRowActions(
                // "Switch on" keeps the room of the wider "Switch off", so "Edit" stands at the same place on every
                // row (it moved 2 points on a switched-off one, P20).
                soft: <Widget>[
                  editAction(d).asButton(),
                  Stack(
                    alignment: Alignment.centerRight,
                    children: <Widget>[
                      ExcludeSemantics(
                        child: Visibility(
                          visible: false,
                          maintainSize: true,
                          maintainAnimation: true,
                          maintainState: true,
                          child: DeskButton(label: 'Switch off', onTap: null, height: AppDesk.rowControl),
                        ),
                      ),
                      switchAction(d).asButton(),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
