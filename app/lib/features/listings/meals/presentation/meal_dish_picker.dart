// Choosing a dish: one row on a form that names the choice ("Not sure", "Any dish", a dish of today's menu), and
// pressing it opens the list. The app's picker style, as the Looking For form's "What kind of thing?" has it: the
// text boxes' look for the row, a sheet on a phone and a dialog in the middle of a laptop's window for the list
// (Escape or a click outside closes it without choosing). The list never holds more than today's menu for that meal,
// after the one choice that is not a dish ("Not sure", "Any dish", "Anything else"), when there is one.
import 'package:flutter/widgets.dart';

import '../../../../core/glass/lcm_glass.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../../core/widgets/student_desk.dart';
import '../data/meal_menu.dart';

/// The row on a form: what is chosen, and a chevron saying it opens a list. [error] gives it the red outline of a
/// wrong field.
class MealDishField extends StatelessWidget {
  const MealDishField({
    required this.words,
    required this.question,
    required this.onTap,
    this.chosen = true,
    this.error = false,
    super.key,
  });

  /// What it says: the dish chosen, or the choice that is not a dish.
  final String words;

  /// The question it answers, for a screen reader ("Which dish?").
  final String question;
  final VoidCallback? onTap;

  /// False draws [words] in grey: nothing chosen yet ("Choose a dish").
  final bool chosen;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    final Widget row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppCards.formRow),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s8),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                words,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: chosen && enabled ? AppType.body : AppType.body.copyWith(color: AppColors.inkTertiary),
              ),
            ),
            const Icon(AppIcons.chevron, size: AppSpace.s24, color: AppColors.inkTertiary),
          ],
        ),
      ),
    );
    final Widget box = DecoratedBox(
      decoration: ShapeDecoration(
        color: enabled ? AppColors.surface : AppColors.disabledFill,
        shape: RoundedSuperellipseBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.field)),
          side: BorderSide(
            color: error ? AppColors.danger : AppColors.fieldBorder,
            width: error ? AppGate.errorOutline : 1,
          ),
        ),
      ),
      child: row,
    );
    final String said = '$question $words.${enabled ? ' Change it.' : ''}';
    if (StudentDesk.of(context) || DashDesktop.of(context)) {
      return DeskPressable(
        onTap: onTap,
        semantics: said,
        ringRadius: AppRadius.field,
        builder: (BuildContext context, DeskStates s) => box,
      );
    }
    return Semantics(
      button: true,
      enabled: enabled,
      label: said,
      excludeSemantics: true,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: box),
    );
  }
}

/// What the list hands back: a dish, or the one choice that is not a dish ([dish] null).
typedef DishChoice = ({MealDish? dish});

/// Opens the list: [first] (the choice that is not a dish, or null for none), then [dishes]. [chosenId] is ticked
/// (null ticks [first]). Completes with the choice, or null when the list was closed without one.
Future<DishChoice?> showMealDishPicker(
  BuildContext context, {
  required String title,
  required List<MealDish> dishes,
  String? first,
  String? chosenId,
  String? note,
}) {
  Widget list(BuildContext sheetContext) => MealDishList(
        title: title,
        note: note,
        first: first,
        dishes: dishes,
        chosenId: chosenId,
        onPick: (MealDish? dish) => Navigator.of(sheetContext).pop<DishChoice>((dish: dish)),
      );
  if (isDesktopWidth(context)) return showDeskDialog<DishChoice>(context, builder: list);
  // The light sheet wherever it opens (over the Bounty Board too, whose navy it used to take).
  return showLcmGlassSheet<DishChoice>(context: context, scheme: GlassScheme.light, halfHeight: 0.8, builder: list);
}

/// The list itself: a title, an optional sentence, then the choices in one white box.
class MealDishList extends StatelessWidget {
  const MealDishList({
    required this.title,
    required this.dishes,
    required this.onPick,
    this.first,
    this.chosenId,
    this.note,
    super.key,
  });

  final String title;
  final String? note;
  final String? first;
  final List<MealDish> dishes;
  final String? chosenId;
  final ValueChanged<MealDish?> onPick;

  @override
  Widget build(BuildContext context) {
    final bool dialog = DashDesktop.of(context);
    final String? first = this.first;
    final List<Widget> rows = <Widget>[
      if (first != null)
        _DishRow(
          key: const Key('dish-choice-none'),
          words: first,
          chosen: chosenId == null,
          forMouse: dialog,
          onTap: () => onPick(null),
        ),
      for (final MealDish dish in dishes)
        _DishRow(
          key: Key('dish-choice-${dish.id}'),
          words: dish.name,
          chosen: dish.id == chosenId,
          forMouse: dialog,
          onTap: () => onPick(dish),
        ),
    ];
    final Widget box = Column(
      children: <Widget>[
        for (int i = 0; i < rows.length; i++) ...<Widget>[
          if (i > 0)
            const Padding(
              padding: EdgeInsets.only(left: AppSpace.s16),
              child: SizedBox(height: 1, width: double.infinity, child: ColoredBox(color: AppColors.separator)),
            ),
          rows[i],
        ],
      ],
    );
    final String? note = this.note;
    // A laptop's dialog: never taller than the window allows it; the list scrolls with its scrollbar showing between
    // the title and a quiet "Cancel" (2026-12-20: the list ran past the dialog's bottom edge, with neither).
    if (dialog) {
      return Padding(
        key: const Key('dish-list'),
        padding: const EdgeInsets.all(AppDesk.dialogPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Semantics(header: true, child: Text(title, style: AppType.title3)),
            if (note != null) ...<Widget>[
              const SizedBox(height: AppSpace.s8),
              Text(note, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
            ],
            const SizedBox(height: AppSpace.s16),
            Flexible(child: _ScrolledList(child: box)),
            const SizedBox(height: AppSpace.s16),
            Align(
              alignment: Alignment.centerRight,
              child: DeskButton(
                key: const Key('dish-list-cancel'),
                label: 'Cancel',
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      );
    }
    // A phone's sheet: the drag handle stays clear (the sheet's top 20 points), the title is pinned, the list scrolls
    // under it, and a quiet "Cancel" is pinned at the foot (2026-12-21: the title scrolled away with the list, and
    // there was no way out but a drag).
    return Padding(
      key: const Key('dish-list'),
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(header: true, child: Text(title, style: AppType.title3)),
          if (note != null) ...<Widget>[
            const SizedBox(height: AppSpace.s8),
            Text(note, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
          ],
          const SizedBox(height: AppSpace.s16),
          Flexible(
            child: SingleChildScrollView(
              key: const Key('dish-list-scroll'),
              child: DecoratedBox(
                decoration: const ShapeDecoration(
                  color: AppColors.surface,
                  shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
                ),
                child: box,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Cancel',
            excludeSemantics: true,
            child: GestureDetector(
              key: const Key('dish-list-cancel'),
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).pop(),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                child: Center(
                  child: Text('Cancel', style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One choice: its words, and a tick on the one in force. The whole row is the target.
class _DishRow extends StatelessWidget {
  const _DishRow({required this.words, required this.chosen, required this.forMouse, required this.onTap, super.key});

  final String words;
  final bool chosen;
  final bool forMouse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Widget row(Color? ground) => Container(
          constraints: const BoxConstraints(minHeight: AppCards.formRow),
          color: ground,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s8),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(words, style: chosen ? AppType.body.copyWith(fontWeight: FontWeight.w600) : AppType.body),
              ),
              if (chosen) const Icon(AppIcons.tick, size: AppSpace.s20, color: AppColors.brandBlueBright),
            ],
          ),
        );
    return DeskPressable(
      onTap: onTap,
      semantics: words,
      selected: chosen,
      oneOf: true,
      ringInside: true,
      ringRadius: 0,
      builder: (BuildContext context, DeskStates s) =>
          row(forMouse && (s.hovered || s.pressed) ? AppColors.rowHover : null),
    );
  }
}


/// The dialog's list: it scrolls within the dialog, its scrollbar shown.
class _ScrolledList extends StatefulWidget {
  const _ScrolledList({required this.child});

  final Widget child;

  @override
  State<_ScrolledList> createState() => _ScrolledListState();
}

class _ScrolledListState extends State<_ScrolledList> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RawScrollbar(
        controller: _scroll,
        thumbVisibility: true,
        thumbColor: AppColors.inkTertiary,
        radius: const Radius.circular(AppSpace.s4),
        child: SingleChildScrollView(
          key: const Key('dish-list-scroll'),
          controller: _scroll,
          child: ClipRSuperellipse(
            borderRadius: const BorderRadius.all(Radius.circular(AppRadius.panel)),
            child: ColoredBox(color: AppColors.canvas, child: widget.child),
          ),
        ),
      );
}
