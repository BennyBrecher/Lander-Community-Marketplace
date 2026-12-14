// The desktop layout's MARKETPLACE pages: Categories (a tree table), and Rules (a table in groups).
//
// On a phone each is a card of stacked rows with sheets (dashboard_categories.dart, dashboard_rules.dart); here
// each is a table laid out for a mouse, with dialogs. The pages only draw: which board is showing, the answer, every
// action and what it asks live in the cores the phone's cards stand on too (CategoriesCore, RulesCore).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/app_tokens.dart';
import '../data/admin_models.dart';
import '../data/admin_words.dart';
import 'dashboard_categories.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'dashboard_desktop_records.dart';
import 'dashboard_desktop_system.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import 'dashboard_rules.dart';
import 'dashboard_screen.dart';

// ─── Categories ───────────────────────────────────────────────────────────────────────────────────────────────────

class DeskCategoriesPage extends ConsumerStatefulWidget {
  const DeskCategoriesPage({super.key});

  @override
  ConsumerState<DeskCategoriesPage> createState() => _DeskCategoriesPageState();
}

class _DeskCategoriesPageState extends CategoriesCore<DeskCategoriesPage> {
  /// How far a category inside another is set in from the left: enough to read as "inside", under its parent's name.
  static const double _indent = AppSpace.s24 + AppSpace.s4;

  @override
  Widget build(BuildContext context) {
    final List<CategoryRow> rows = answer?.valueOrNull ?? const <CategoryRow>[];
    final String? notLive = categoriesNotLiveWords(board);
    return DeskPage(
      title: DashSection.categories.label,
      sentence: 'The lists people choose from when they post. A category can be renamed, moved, added or retired.',
      scrolls: false,
      actions: <Widget>[
        // Offered once the board has been read, so a new category is never added to a list nobody has seen.
        if (answer?.valueOrNull != null)
          DeskButton(
            key: addTopAction().key,
            label: addTopAction().label,
            semantics: addTopAction().semantics,
            icon: AppIcons.add,
            kind: DeskButtonKind.filled,
            colour: AppColors.brandBlue,
            onTap: addTopAction().onTap,
          ),
      ],
      child: KeyedSubtree(
        key: const Key('dash-categories'),
        child: DeskTable<CategoryRow>(
          rows: CategoriesCore.asTree(rows),
          rowKey: (CategoryRow c) => Key('dash-category:${c.id}'),
          above: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DeskToolbar(
                count: answer?.valueOrNull == null ? null : CategoriesCore.countWords(rows),
                children: <Widget>[
                  DashChoice<CategoryBoardKind>(options: categoryBoards, selected: board, onChanged: chooseBoard),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppDesk.tableSide, 0, AppDesk.tableSide, AppSpace.s12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (notLive != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.s4),
                        child: Text(notLive, key: const Key('dash-categories-not-live'), style: AppType.footnoteStrong),
                      ),
                    Text(categoriesNoteWords, style: AppType.footnote),
                  ],
                ),
              ),
            ],
          ),
          instead: deskInsteadOfRows<List<CategoryRow>>(
            answer,
            keyPrefix: 'dash-categories',
            onRetry: () => unawaited(reload()),
            isEmpty: (List<CategoryRow> all) => all.isEmpty,
            emptyWords: categoriesEmptyWords,
          ),
          columns: <DeskColumn<CategoryRow>>[
            DeskColumn<CategoryRow>(
              label: 'Category',
              flex: 5,
              cell: (_, CategoryRow c) {
                final int within = c.isTopLevel ? CategoriesCore.inside(rows, c).length : 0;
                final Widget words = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    // A top-level category in bold; the ones inside it in plain ink, set in under it.
                    DeskClip(c.name, style: c.isTopLevel ? DeskClip.strong : DeskClip.plain),
                    DeskClip(within == 0 ? c.slug : '${c.slug} · $within inside', style: DeskClip.quiet),
                  ],
                );
                return c.isTopLevel
                    ? words
                    : Padding(
                        padding: const EdgeInsets.only(left: _indent),
                        child: words,
                      );
              },
            ),
            DeskColumn<CategoryRow>(
              label: 'Posts',
              width: 56,
              end: true,
              cell: (_, CategoryRow c) => Text(countWords(c.uses), style: DeskClip.plain),
            ),
            DeskColumn<CategoryRow>(
              label: 'Marks',
              width: 216,
              cell: (_, CategoryRow c) => Wrap(spacing: AppSpace.s4, runSpacing: AppSpace.s4, children: marksOf(c)),
            ),
            DeskColumn<CategoryRow>(
              label: 'Order',
              width: 68,
              cell: (_, CategoryRow c) => Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  moveAction(rows, c, up: true).asQuietIcon(),
                  const SizedBox(width: AppSpace.s8),
                  moveAction(rows, c, up: false).asQuietIcon(),
                ],
              ),
            ),
            DeskColumn<CategoryRow>(
              label: 'Actions',
              width: 252,
              end: true,
              cell: (_, CategoryRow c) => DeskRowActions(
                soft: <Widget>[
                  ?addUnderAction(c)?.asButton(),
                  editAction(c).asButton(),
                  ?retireOrBringBack(c)?.asButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Rules ────────────────────────────────────────────────────────────────────────────────────────────────────────

class DeskRulesPage extends ConsumerStatefulWidget {
  const DeskRulesPage({super.key});

  @override
  ConsumerState<DeskRulesPage> createState() => _DeskRulesPageState();
}

class _DeskRulesPageState extends RulesCore<DeskRulesPage> {
  /// One group's table: its name as the table's heading, and a row for each rule.
  Widget _group(int index, ({String name, List<RuleRow> rules}) group, DateTime now) => DeskTable<RuleRow>(
    key: Key('dash-rules-group-$index'),
    fill: false,
    // A rule's sentence runs to two lines in a narrow window, so each row's cells start at its top.
    top: true,
    rows: group.rules,
    rowKey: (RuleRow r) => Key('dash-rule:${r.key}'),
    above: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDesk.tableSide),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppDesk.tableRow),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Semantics(header: true, child: Text(group.name, style: AppType.subheadStrong)),
        ),
      ),
    ),
    columns: <DeskColumn<RuleRow>>[
      DeskColumn<RuleRow>(
        label: 'Rule',
        flex: 6,
        cell: (_, RuleRow r) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(r.label, style: DeskClip.strong),
            const SizedBox(height: AppSpace.s2),
            // The one sentence is what says what the number does, so it is shown whole.
            Text(r.help, style: AppType.footnote),
          ],
        ),
      ),
      DeskColumn<RuleRow>(
        label: 'Value',
        width: 104,
        cell: (_, RuleRow r) =>
            Text(RulesCore.valueWords(r), key: Key('dash-rule-value:${r.key}'), style: DeskClip.strong),
      ),
      DeskColumn<RuleRow>(
        label: 'Default',
        width: 92,
        cell: (_, RuleRow r) => Text(RulesCore.defaultWords(r), style: DeskClip.plain),
      ),
      DeskColumn<RuleRow>(
        label: 'Allowed',
        width: 84,
        cell: (_, RuleRow r) => Text(ruleRangeWords(r), style: DeskClip.plain),
      ),
      DeskColumn<RuleRow>(
        label: 'Changed',
        flex: 3,
        // Who changed it and when, for one that is not left at its default.
        cell: (_, RuleRow r) {
          final String? changed = RulesCore.changedWords(r, now);
          if (changed == null) return Text('At its default', style: AppType.footnote);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              changedChip(r),
              const SizedBox(height: AppSpace.s2),
              DeskClip(changed, style: DeskClip.quiet),
            ],
          );
        },
      ),
      DeskColumn<RuleRow>(label: 'Actions', width: 72, end: true, cell: (_, RuleRow r) => editAction(r).asButton()),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    final List<RuleRow>? rules = answer?.valueOrNull;
    final List<({String name, List<RuleRow> rules})> groups = RulesCore.groupsOf(rules ?? const <RuleRow>[]);
    return DeskPage(
      title: DashSection.rules.label,
      sentence: 'The numbers the marketplace runs on. $rulesNoteWords',
      child: KeyedSubtree(
        key: const Key('dash-rules'),
        child: groups.isEmpty
            ? DeskLonePanel(
                child: DeskPanel(
                  children: rowsWhenLoaded(
                    'dash-rules',
                    (_) => const <Widget>[DashQuiet(rulesEmptyWords, key: Key('dash-rules-empty'))],
                  ),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (int i = 0; i < groups.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(height: AppSpace.s24),
                    _group(i, groups[i], now),
                  ],
                ],
              ),
      ),
    );
  }
}
