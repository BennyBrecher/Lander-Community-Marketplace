// The SERVER build's category question on the Looking For form ("What kind of thing?"). The server files every request
// under one of its open categories, of any board: items, services, or the request-only ones (gigs and jobs, rides).
// The form shows one row that names the category chosen (or asks for one); pressing it opens the list, grouped by
// board, each top-level category followed by the ones under it, set in a little. A bottom sheet on a phone; a dialog
// in the middle of a laptop-width window (Escape, or a click outside it, closes it without choosing).
//
// The practice copy never shows it: its form asks "An item or a service?" instead.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/student_desk.dart';
import '../data/bounties_providers.dart';
import '../data/bounty.dart';
import '../data/bounty_category.dart';
import 'bounty_note.dart';

/// The heading over each board's categories.
String bountyBoardHeading(BountyBoard board) => switch (board) {
      BountyBoard.item => 'Items',
      BountyBoard.service => 'Services',
      BountyBoard.request => 'Other help',
    };

/// The row on the form: the category chosen, or "Choose a category", and a chevron saying it opens a list. [error]
/// gives it the red outline of a wrong field.
class BountyCategoryField extends StatelessWidget {
  const BountyCategoryField({required this.chosen, required this.error, required this.onTap, super.key});

  final BountyCategory? chosen;
  final bool error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BountyCategory? c = chosen;
    final Widget words = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppCards.formRow),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s8),
        child: Row(
          children: <Widget>[
            Icon(
              c == null ? AppIcons.categories : bountyKindIcon(c.kind),
              size: AppSpace.s20,
              color: AppColors.brandBlue,
            ),
            const SizedBox(width: AppSpace.s8),
            Expanded(
              child: Text(
                c == null ? 'Choose a category' : '${c.label} · ${bountyBoardHeading(c.board)}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: c == null ? AppType.body.copyWith(color: AppColors.inkTertiary) : AppType.body,
              ),
            ),
            const Icon(AppIcons.chevron, size: AppSpace.s24, color: AppColors.inkTertiary),
          ],
        ),
      ),
    );
    // The text boxes' look (core/widgets/form_parts.dart): white, the field's corners, a thin outline, red when wrong.
    final Widget box = DecoratedBox(
      decoration: ShapeDecoration(
        color: AppColors.surface,
        shape: RoundedSuperellipseBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.field)),
          side: BorderSide(
            color: error ? AppColors.danger : AppColors.fieldBorder,
            width: error ? AppGate.errorOutline : 1,
          ),
        ),
      ),
      child: words,
    );
    final String said = c == null ? 'Category: none chosen. Choose one.' : 'Category: ${c.label}. Change it.';
    if (StudentDesk.of(context)) {
      return DeskPressable(
        onTap: onTap,
        semantics: said,
        ringRadius: AppRadius.field,
        builder: (BuildContext context, DeskStates s) => box,
      );
    }
    return Semantics(
      button: true,
      label: said,
      excludeSemantics: true,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: box),
    );
  }
}

/// Opens the list of the categories offered (bountyCategoriesProvider, which it follows, so a list still on its way
/// fills in when it comes), [chosenId] ticked. With [kind] (the form's Item or Service), only that kind's categories.
/// The server's Meals category is never offered: a meal is asked for or traded with the form's Meal choice, which is
/// not a request (2026-12-20). Completes with the category picked, or null when the list was closed without one.
Future<BountyCategory?> showBountyCategoryPicker(BuildContext context, {String? chosenId, BountyKind? kind}) {
  Widget list(BuildContext sheetContext) => Consumer(
        builder: (BuildContext _, WidgetRef ref, Widget? _) => BountyCategoryList(
          categories: <BountyCategory>[
            for (final BountyCategory c in ref.watch(bountyCategoriesProvider))
              if (c.slug != mealsBountyCategorySlug && (kind == null || c.kind == kind)) c,
          ],
          chosenId: chosenId,
          onPick: (BountyCategory c) => Navigator.of(sheetContext).pop(c),
        ),
      );
  // In a laptop-width window: a dialog in the middle of it.
  if (isDesktopWidth(context)) return showDeskDialog<BountyCategory>(context, builder: list);
  return showLcmGlassSheet<BountyCategory>(context: context, halfHeight: 0.8, builder: list);
}

/// The list itself: a title, a sentence, then each board's categories under its heading.
class BountyCategoryList extends StatelessWidget {
  const BountyCategoryList({required this.categories, required this.onPick, this.chosenId, super.key});

  final List<BountyCategory> categories;
  final String? chosenId;
  final ValueChanged<BountyCategory> onPick;

  @override
  Widget build(BuildContext context) {
    // True in the laptop's dialog: no drag handle to stay clear of, rows for a mouse.
    final bool dialog = DashDesktop.of(context);
    final List<Widget> groups = <Widget>[];
    for (final BountyBoard board in BountyBoard.values) {
      final List<BountyCategory> mine = <BountyCategory>[
        for (final BountyCategory c in categories)
          if (c.board == board) c,
      ];
      if (mine.isEmpty) continue;
      groups.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s4, AppSpace.s16, 0, AppSpace.s8),
          child: Text(bountyBoardHeading(board).toUpperCase(), style: AppType.kicker),
        ),
      );
      final Widget rows = Column(
        children: <Widget>[
          for (int i = 0; i < mine.length; i++) ...<Widget>[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.only(left: AppSpace.s16),
                child: SizedBox(height: 1, width: double.infinity, child: ColoredBox(color: AppColors.separator)),
              ),
            _CategoryRow(
              category: mine[i],
              chosen: mine[i].id == chosenId,
              forMouse: dialog,
              onTap: () => onPick(mine[i]),
            ),
          ],
        ],
      );
      groups.add(
        dialog
            ? ClipRSuperellipse(
                borderRadius: const BorderRadius.all(Radius.circular(AppRadius.panel)),
                child: ColoredBox(color: AppColors.canvas, child: rows),
              )
            : DecoratedBox(
                decoration: const ShapeDecoration(
                  color: AppColors.surface,
                  shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
                ),
                child: rows,
              ),
      );
    }
    return SingleChildScrollView(
      key: const Key('bounty-category-list'),
      // The top 20 points of a sheet hold its drag handle.
      padding: dialog
          ? const EdgeInsets.all(AppDesk.dialogPadding)
          : const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(header: true, child: const Text('What kind of thing?', style: AppType.title3)),
          const SizedBox(height: AppSpace.s8),
          Text(
            'Pick the closest. It decides which chip your note shows under on the Bounty Board.',
            style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
          ),
          if (categories.isEmpty) ...<Widget>[
            const SizedBox(height: AppSpace.s16),
            const BountyCategoryLoading(),
          ],
          ...groups,
        ],
      ),
    );
  }
}

/// What the list says before the server's categories have come.
class BountyCategoryLoading extends StatelessWidget {
  const BountyCategoryLoading({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Text(
          'Loading the categories…',
          key: const Key('bounty-category-loading'),
          style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
        ),
      );
}

/// One category: its name (set in a little under its top-level category), and a tick on the chosen one.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category, required this.chosen, required this.onTap, this.forMouse = false});

  final BountyCategory category;
  final bool chosen;
  final VoidCallback onTap;
  final bool forMouse;

  @override
  Widget build(BuildContext context) {
    final BountyCategory c = category;
    final String said = '${c.label}, ${bountyBoardHeading(c.board)}${chosen ? ', chosen' : ''}.';
    final Widget words = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
      child: Padding(
        padding: EdgeInsets.fromLTRB(c.topLevel ? AppSpace.s16 : AppSpace.s32, AppSpace.s8, AppSpace.s16, AppSpace.s8),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                c.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: c.topLevel ? AppType.subheadStrong : AppType.subhead,
              ),
            ),
            if (chosen) const Icon(AppIcons.tick, size: AppSpace.s20, color: AppColors.brandBlueBright),
          ],
        ),
      ),
    );
    if (forMouse) {
      return DeskPressable(
        key: Key('bounty-category-${c.id}'),
        onTap: onTap,
        semantics: said,
        selected: chosen,
        ringRadius: AppRadius.thumb,
        builder: (BuildContext context, DeskStates s) => ColoredBox(
          color: s.hovered || s.pressed ? AppColors.rowHover : AppColors.transparent,
          child: words,
        ),
      );
    }
    return Semantics(
      button: true,
      selected: chosen,
      label: said,
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('bounty-category-${c.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: words,
      ),
    );
  }
}
