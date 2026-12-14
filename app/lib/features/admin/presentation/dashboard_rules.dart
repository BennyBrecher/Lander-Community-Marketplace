// The developer dashboard's RULES: the numbers the marketplace runs on that a developer may change without a new
// build of the app or the server. How many points a student's interest in a category gains when they open, bookmark
// or chat about a post; how fast that interest fades; how long an unlisted post is kept before it is deleted.
//
// Each rule has a default and a range it may move in. The server is the lock: it refuses a value of the wrong kind
// or outside the range, naming the rule. The form checks the same first, so an obviously wrong number is said
// before anything is sent. "Back to default" forgets the change.
//
// ONE CORE, TWO LAYOUTS. [RulesCore] holds the answer, the groups (the server's own), the words for a rule's value,
// range and last change, and what Edit does. The phone's cards (this file) and the desktop layout's tables
// (dashboard_desktop_marketplace.dart) stand on it and only draw.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/haptics.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import 'dashboard_parts.dart';
import '../../../core/widgets/dashboard/dashboard_sheets.dart';

/// The sentence under the page's title on the desktop layout, and under the last card on a phone.
const String rulesNoteWords =
    'A change takes effect at once. Each rule has a default and a range; the server refuses a value outside it.';

/// What the page says if the server sent no rule at all.
const String rulesEmptyWords = 'There are no rules to change.';

/// What both layouts of the Rules page share.
abstract class RulesCore<W extends ConsumerStatefulWidget> extends DashLoadState<W, List<RuleRow>> {
  @override
  Future<AdminAnswer<List<RuleRow>>> fetch() => ref.read(adminApiProvider).rules();

  /// The rules in the server's groups, each group and each rule in the order the server sent them.
  static List<({String name, List<RuleRow> rules})> groupsOf(List<RuleRow> rules) {
    final List<({String name, List<RuleRow> rules})> groups = <({String name, List<RuleRow> rules})>[];
    for (final RuleRow r in rules) {
      final int at = groups.indexWhere((({String name, List<RuleRow> rules}) g) => g.name == r.group);
      if (at < 0) {
        groups.add((name: r.group, rules: <RuleRow>[r]));
      } else {
        groups[at].rules.add(r);
      }
    }
    return groups;
  }

  /// "3 points": the value in force.
  static String valueWords(RuleRow r) => ruleAmountWords(r.value, r.unit);

  /// "3 points": what "Back to default" would put back.
  static String defaultWords(RuleRow r) => ruleAmountWords(r.defaultValue, r.unit);

  /// Who changed it and when, when it is not left at its default: "By covy, 3 days ago". Null for one at its default.
  static String? changedWords(RuleRow r, DateTime now) {
    if (!r.changed) return null;
    final String who = (r.updatedByUsername ?? '').isEmpty ? 'Changed' : 'By ${r.updatedByUsername}';
    return r.updatedAt == null ? who : '$who, ${agoWords(r.updatedAt!, now)}';
  }

  /// The mark on a rule a developer changed.
  Widget changedChip(RuleRow r) => DashChip('Changed', key: Key('dash-rule-changed:${r.key}'), tone: DashTone.waiting);

  DashDo editAction(RuleRow r) => DashDo(
    key: Key('dash-rule-edit:${r.key}'),
    label: 'Edit',
    semantics: 'Edit the rule ${r.label}',
    onTap: () => unawaited(_edit(r)),
  );

  Future<void> _edit(RuleRow r) async {
    playHaptic(ref, Haptic.selection);
    final List<RuleRow>? rules = await showDashSheet<List<RuleRow>>(context, builder: (_) => _RuleForm(rule: r));
    if (rules == null || !mounted) return;
    setState(() => answer = AdminGot<List<RuleRow>>(rules));
    ref.read(dashChangesProvider.notifier).note();
    final RuleRow now = rules.firstWhere((RuleRow other) => other.key == r.key, orElse: () => r);
    dashToast(
      context,
      ref,
      problem: null,
      done: now.changed
          ? '"${now.label}" is now ${valueWords(now)}.'
          : '"${now.label}" is back at its default, ${defaultWords(now)}.',
    );
  }
}

/// The form "Edit" opens: the rule's one sentence, a box for the number with the range said under it, and "Back to
/// default". A number of the wrong kind or outside the range is said under the box before anything is sent; the
/// server's own refusal lands in the same place.
class _RuleForm extends ConsumerStatefulWidget {
  const _RuleForm({required this.rule});

  final RuleRow rule;

  @override
  ConsumerState<_RuleForm> createState() => _RuleFormState();
}

class _RuleFormState extends ConsumerState<_RuleForm> {
  late final TextEditingController _number = TextEditingController(text: widget.rule.value);
  AdminProblem? _problem;
  bool _waiting = false;

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  Future<void> _finish(Future<AdminAnswer<List<RuleRow>>> Function() call) async {
    if (_waiting) return;
    setState(() => _waiting = true);
    final AdminAnswer<List<RuleRow>> answer = await call();
    if (!mounted) return;
    switch (answer) {
      case AdminGot<List<RuleRow>>(:final List<RuleRow> value):
        playHaptic(ref, Haptic.success);
        Navigator.of(context).pop(value);
      case AdminRefused<List<RuleRow>>(:final AdminProblem problem):
        playHaptic(ref, Haptic.error);
        setState(() {
          _waiting = false;
          _problem = problem;
        });
    }
  }

  Future<void> _save() async {
    final RuleRow rule = widget.rule;
    if (ruleNumberFrom(rule, _number.text) == null) {
      playHaptic(ref, Haptic.error);
      setState(() => _problem = AdminProblem(AdminProblemKind.invalid, ruleRefusalWords(rule), field: rule.key));
      return;
    }
    await _finish(() => ref.read(adminApiProvider).setRule(rule.key, _number.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final RuleRow rule = widget.rule;
    final AdminProblem? problem = _problem;
    final bool desktop = DashDesktop.of(context);
    // The server names the rule itself as the entry at fault; that sentence belongs under the box.
    final bool underBox = problem?.kind == AdminProblemKind.invalid && problem?.field == rule.key;
    final bool mayPress = !_waiting && problem?.kind != AdminProblemKind.notAllowed;
    return DashSheetBody(
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(rule.label, key: const Key('dash-rule-form-title'), style: AppType.title3),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(rule.help, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
        const SizedBox(height: AppSpace.s16),
        FormFieldLabel('${rule.unit[0].toUpperCase()}${rule.unit.substring(1)}', required: true),
        DashTextBox(
          key: const Key('dash-rule-number'),
          controller: _number,
          placeholder: rule.defaultValue,
          error: underBox,
          keyboard: TextInputType.numberWithOptions(decimal: rule.kind == RuleKind.decimal),
          deskAutofocus: true,
          onSubmitted: desktop && mayPress ? (_) => unawaited(_save()) : null,
          onChanged: (_) {
            if (_problem != null) setState(() => _problem = null);
          },
          // The range, "Back to default", the button and "Cancel" stay in view above the keyboard with it.
          clearBelow: AppSpace.s40 + 2 * AppMetrics.minTapTarget + AppSpace.s16 + 56 + AppSpace.s8 + AppSpace.s24,
        ),
        const SizedBox(height: AppSpace.s4),
        if (underBox)
          ErrorLine(problem!.sentence, key: const Key('dash-rule-number-problem'))
        else
          Text(
            // "A number from 0 to 20. The default is 3 points."
            '${ruleKindWords(rule.kind)[0].toUpperCase()}${ruleKindWords(rule.kind).substring(1)} from '
            '${ruleRangeWords(rule)}. The default is ${RulesCore.defaultWords(rule)}.',
            key: const Key('dash-rule-range'),
            style: AppType.footnote,
          ),
        // Greyed out while the rule is at its default: there is nothing to put back.
        DashAction(
          key: const Key('dash-rule-reset'),
          label: 'Back to default (${RulesCore.defaultWords(rule)})',
          onTap: rule.changed && !_waiting
              ? () => unawaited(_finish(() => ref.read(adminApiProvider).resetRule(rule.key)))
              : null,
        ),
        const SizedBox(height: AppSpace.s8),
        if (problem != null && !underBox) ...<Widget>[
          if (desktop)
            ErrorLine(problem.sentence, key: const Key('dash-rule-problem'))
          else
            Center(child: ErrorLine(problem.sentence, key: const Key('dash-rule-problem'), centred: true)),
          const SizedBox(height: AppSpace.s12),
        ],
        DashSheetButtons(
          mainKey: const Key('dash-rule-submit'),
          label: _waiting ? 'Saving…' : 'Save',
          onPressed: mayPress ? () => unawaited(_save()) : null,
          cancelKey: const Key('dash-rule-cancel'),
          onCancel: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

// ─── The phone's cards ────────────────────────────────────────────────────────────────────────────────────────────

/// One card for each of the server's groups, a group's gap apart.
class RulesCard extends ConsumerStatefulWidget {
  const RulesCard({super.key});

  @override
  ConsumerState<RulesCard> createState() => _RulesCardState();
}

class _RulesCardState extends RulesCore<RulesCard> {
  Widget _row(RuleRow r, DateTime now) {
    final String? changed = RulesCore.changedWords(r, now);
    return Padding(
      key: Key('dash-rule:${r.key}'),
      padding: dashRowEndingInActions,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: Text(r.label, style: AppType.subheadStrong)),
              const SizedBox(width: AppSpace.s8),
              Text(RulesCore.valueWords(r), key: Key('dash-rule-value:${r.key}'), style: AppType.subheadStrong),
            ],
          ),
          const SizedBox(height: AppSpace.s2),
          Text(r.help, style: AppType.footnote),
          const SizedBox(height: AppSpace.s4),
          Text(
            'Default ${RulesCore.defaultWords(r)} · allowed ${ruleRangeWords(r)}',
            style: AppType.footnote.copyWith(color: AppColors.ink),
          ),
          if (changed != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s4),
              child: Wrap(
                spacing: AppSpace.s8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  changedChip(r),
                  Text(changed, style: AppType.footnote),
                ],
              ),
            ),
          DashActions(alignEnd: true, children: <Widget>[editAction(r).asAction()]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    final List<RuleRow>? rules = answer?.valueOrNull;
    if (rules == null || rules.isEmpty) {
      return DashCard(
        key: const Key('dash-rules'),
        label: 'Rules',
        note: rulesNoteWords,
        children: rowsWhenLoaded(
          'dash-rules',
          (_) => const <Widget>[DashQuiet(rulesEmptyWords, key: Key('dash-rules-empty'))],
        ),
      );
    }
    final List<({String name, List<RuleRow> rules})> groups = RulesCore.groupsOf(rules);
    return Column(
      key: const Key('dash-rules'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < groups.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: AppSpace.groupGap),
          DashCard(
            key: Key('dash-rules-group-$i'),
            label: groups[i].name,
            note: i == groups.length - 1 ? rulesNoteWords : null,
            children: <Widget>[for (final RuleRow r in groups[i].rules) _row(r, now)],
          ),
        ],
      ],
    );
  }
}
