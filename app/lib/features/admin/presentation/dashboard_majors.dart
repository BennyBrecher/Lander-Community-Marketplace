// The developer dashboard's MAJORS: the one list students pick from at sign-up and on Account, and sellers mark their
// listings with. Every college has the same one.
//
// What can be done to a major, and what each means:
// - ADD one: it goes last.
// - EDIT its name: every student and listing that has it gets the new name.
// - MOVE it up or down.
// - MERGE IT INTO another: its students and listings move there, and it leaves the list for good.
// - RETIRE it: nobody is offered it any more, and whoever has it keeps it. It can be brought back. The last open one
//   cannot be retired. THERE IS NO DELETE.
// Developers only. Every change is written to the activity log.
//
// ONE CORE, TWO LAYOUTS, as the Categories page has: [MajorsCore] holds the answer and what each action does and asks;
// the phone's card and the desktop layout's table only draw. Every refusal is the server's own sentence.
//
// KEYS (for tests): everything about one major ends in ":" and its id ("dash-major-edit:6").
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/dashboard/dashboard_sheets.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/sheet_measure.dart';
import '../../auth/data/major_providers.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';
import 'dashboard_desktop_records.dart';
import 'dashboard_parts.dart';
import 'dashboard_screen.dart';
import 'dashboard_sheets.dart';

/// The sentence over the table on the desktop layout, and under the card on a phone.
const String majorsNoteWords =
    'Every college has this one list. Whoever has a retired major keeps it until they pick another.';

/// What the merge sheet says once the other major is picked.
String mergeMajorWords(String from, String into) =>
    'Every student and listing under $from moves to $into. $from leaves the list. This cannot be undone.';

/// What both layouts of the Majors page share.
abstract class MajorsCore<W extends ConsumerStatefulWidget> extends DashLoadState<W, List<MajorRow>> {
  @override
  Future<AdminAnswer<List<MajorRow>>> fetch() => ref.read(adminApiProvider).majors();

  /// "9 majors, 1 retired".
  static String countWords(List<MajorRow> rows) {
    final int retired = rows.where((MajorRow m) => m.retired).length;
    final String all = plural(rows.length, 'major');
    return retired == 0 ? all : '$all, $retired retired';
  }

  /// Shows the rows a change answered with, lets the activity log read again, and brings the app's own list in step
  /// (a developer is a student too, and their Account and forms read it).
  void _show(List<MajorRow> rows) {
    setState(() => answer = AdminGot<List<MajorRow>>(rows));
    ref.read(dashChangesProvider.notifier).note();
    if (usesServer) unawaited(ref.read(serverMajorsProvider.notifier).refresh());
  }

  /// The mark after a retired major's name: a word, never a colour alone.
  List<Widget> marksOf(MajorRow m) => <Widget>[
        if (m.retired) DashChip('Retired', key: Key('dash-major-retired:${m.id}')),
      ];

  DashDo addAction() => DashDo(
        key: const Key('dash-majors-add'),
        label: 'Add major',
        semantics: 'Add a major',
        icon: AppIcons.add,
        onTap: () => unawaited(_openForm()),
      );

  DashDo editAction(MajorRow m) => DashDo(
        key: Key('dash-major-edit:${m.id}'),
        label: 'Edit',
        semantics: 'Edit ${m.name}',
        onTap: () => unawaited(_openForm(editing: m)),
      );

  /// "Move up" or "Move down"; greyed out at the end it is already at.
  DashDo moveAction(List<MajorRow> rows, MajorRow m, {required bool up}) {
    final int at = rows.indexWhere((MajorRow other) => other.id == m.id);
    final bool can = up ? at > 0 : at >= 0 && at < rows.length - 1;
    return DashDo(
      key: Key('dash-major-${up ? 'up' : 'down'}:${m.id}'),
      label: up ? 'Move up' : 'Move down',
      semantics: 'Move ${m.name} ${up ? 'up' : 'down'}',
      icon: up ? AppIcons.moveUp : AppIcons.moveDown,
      onTap: can ? () => unawaited(_move(rows, at, up ? at - 1 : at + 1)) : null,
    );
  }

  /// The majors [m] can be merged into: every other open one.
  static List<MajorRow> _others(List<MajorRow> rows, MajorRow m) => <MajorRow>[
        for (final MajorRow other in rows)
          if (other.id != m.id && !other.retired) other,
      ];

  /// "Merge into…"; greyed out when there is no other open major to merge into.
  DashDo mergeAction(List<MajorRow> rows, MajorRow m) => DashDo(
        key: Key('dash-major-merge:${m.id}'),
        label: 'Merge into…',
        semantics: 'Merge ${m.name} into another major',
        onTap: _others(rows, m).isEmpty ? null : () => unawaited(_merge(rows, m)),
      );

  /// "Retire…", or "Bring back" for one already retired.
  DashDo retireOrBringBack(MajorRow m) => m.retired
      ? DashDo(
          key: Key('dash-major-reopen:${m.id}'),
          label: 'Bring back',
          semantics: 'Bring ${m.name} back',
          onTap: () => unawaited(_bringBack(m)),
        )
      : DashDo(
          key: Key('dash-major-retire:${m.id}'),
          label: 'Retire…',
          semantics: 'Retire ${m.name}',
          onTap: () => unawaited(_retire(m)),
        );

  // ─── What the actions do ────────────────────────────────────────────────────────────────────────────────────────

  Future<void> _openForm({MajorRow? editing}) async {
    playHaptic(ref, Haptic.selection);
    final List<MajorRow>? rows = await showDashSheet<List<MajorRow>>(
      context,
      builder: (_) => _MajorForm(editing: editing),
    );
    if (rows == null || !mounted) return;
    _show(rows);
    dashToast(
      context,
      ref,
      problem: null,
      done: editing == null
          ? 'Major added, last on the list.'
          : 'Saved. Students and listings that have it show the new name.',
    );
  }

  Future<void> _move(List<MajorRow> rows, int from, int to) async {
    playHaptic(ref, Haptic.selection);
    final List<String> ids = <String>[for (final MajorRow m in rows) m.id];
    final String moved = ids.removeAt(from);
    ids.insert(to, moved);
    final AdminAnswer<List<MajorRow>> result = await ref.read(adminApiProvider).reorderMajors(ids);
    if (!mounted) return;
    switch (result) {
      case AdminGot<List<MajorRow>>(:final List<MajorRow> value):
        _show(value);
      case AdminRefused<List<MajorRow>>(:final AdminProblem problem):
        dashToast(context, ref, problem: problem, done: '');
    }
  }

  Future<void> _merge(List<MajorRow> rows, MajorRow m) async {
    playHaptic(ref, Haptic.selection);
    final ({MajorRow into, List<MajorRow> rows})? done = await showDashSheet<({MajorRow into, List<MajorRow> rows})>(
      context,
      panelHeight: _MergeSheet.heightFor(context, from: m, others: _others(rows, m)),
      builder: (_) => _MergeSheet(from: m, others: _others(rows, m)),
    );
    if (done == null || !mounted) return;
    _show(done.rows);
    dashToast(context, ref, problem: null, done: 'Merged "${m.name}" into "${done.into.name}".');
  }

  Future<void> _retire(MajorRow m) async {
    playHaptic(ref, Haptic.selection);
    final List<MajorRow>? rows = await showDashActionSheet<List<MajorRow>>(
      context,
      keyPrefix: 'dash-retire-major',
      title: 'Retire "${m.name}"?',
      lines: const <String>[
        'Nobody is offered it any more. Students and listings that have it keep it.',
        'There is no delete: a retired major stays in this list and can be brought back at any time.',
      ],
      confirmLabel: 'Retire',
      danger: true,
      onConfirm: (String _, String _) => ref.read(adminApiProvider).setMajorRetired(m.id, retired: true),
    );
    if (rows == null || !mounted) return;
    _show(rows);
    dashToast(context, ref, problem: null, done: 'Retired "${m.name}". Whoever has it keeps it.');
  }

  Future<void> _bringBack(MajorRow m) async {
    final AdminAnswer<List<MajorRow>> result =
        await ref.read(adminApiProvider).setMajorRetired(m.id, retired: false);
    if (!mounted) return;
    dashToast(context, ref, problem: result.problemOrNull, done: '"${m.name}" is offered again.');
    final List<MajorRow>? rows = result.valueOrNull;
    if (rows != null) _show(rows);
  }
}

/// The form "Add major" and "Edit" open: the name. A refusal of the name shows under it; any other shows above the
/// button, and what was typed is kept.
class _MajorForm extends ConsumerStatefulWidget {
  const _MajorForm({required this.editing});

  /// The major being renamed; null when adding.
  final MajorRow? editing;

  @override
  ConsumerState<_MajorForm> createState() => _MajorFormState();
}

class _MajorFormState extends ConsumerState<_MajorForm> {
  late final TextEditingController _name = TextEditingController(text: widget.editing?.name ?? '');
  AdminProblem? _problem;
  bool _waiting = false;

  /// The server's own limits, checked here first so an obviously wrong name is said at once.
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
    setState(() => _waiting = true);
    final MajorRow? editing = widget.editing;
    final AdminAnswer<List<MajorRow>> answer = editing == null
        ? await ref.read(adminApiProvider).addMajor(name)
        : await ref.read(adminApiProvider).updateMajor(editing.id, name: name);
    if (!mounted) return;
    switch (answer) {
      case AdminGot<List<MajorRow>>(:final List<MajorRow> value):
        playHaptic(ref, Haptic.success);
        Navigator.of(context).pop(value);
      case AdminRefused<List<MajorRow>>(:final AdminProblem problem):
        playHaptic(ref, Haptic.error);
        setState(() {
          _waiting = false;
          _problem = problem;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final MajorRow? editing = widget.editing;
    final AdminProblem? problem = _problem;
    final bool ofTheName = problem?.kind == AdminProblemKind.invalid && problem?.field == 'name';
    final bool mayPress = !_waiting && problem?.kind != AdminProblemKind.notAllowed;
    return DashSheetBody(
      // The name's own row ends with the room over the buttons, and a refusal over them with its own.
      footGap: 0,
      foot: <Widget>[
        DashSheetButtons(
          mainKey: const Key('dash-major-submit'),
          label: _waiting ? 'Saving…' : (editing == null ? 'Add major' : 'Save'),
          onPressed: mayPress ? () => unawaited(_send()) : null,
          cancelKey: const Key('dash-major-cancel'),
          onCancel: () => Navigator.of(context).pop(),
        ),
      ],
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            editing != null ? 'Edit "${editing.name}"' : 'Add a major',
            key: const Key('dash-major-form-title'),
            style: AppType.title3,
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(
          editing != null
              ? 'Every student and listing that has it gets the new name.'
              : 'It goes last on the list. Students are offered it at once.',
          key: const Key('dash-major-form-words'),
          style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
        ),
        const SizedBox(height: AppSpace.s16),
        DashFormField(
          label: 'Name',
          controller: _name,
          placeholder: 'History',
          fieldKey: const Key('dash-major-name'),
          problem: ofTheName ? problem!.sentence : null,
          helper: '$_shortest to $_longest characters, and no two majors share a name.',
          onChanged: (_) {
            if (_problem != null) setState(() => _problem = null);
          },
          deskAutofocus: true,
          onSubmitted: DashDesktop.of(context) && mayPress ? (_) => unawaited(_send()) : null,
          // The line under it stays in view above the keyboard with it (the two buttons do anyway).
          clearBelow: AppSpace.s56,
        ),
        if (problem != null && !ofTheName) _SheetProblem(problem),
      ],
    );
  }
}

/// "Merge into…": which major, then what will happen, and the button, which stays grey until one is picked. It closes
/// with the major picked and the rows as they are afterwards.
class _MergeSheet extends ConsumerStatefulWidget {
  const _MergeSheet({required this.from, required this.others});

  final MajorRow from;
  final List<MajorRow> others;

  static String _title(MajorRow from) => 'Merge "${from.name}" into another major';

  /// How tall the sheet is on a phone: its content's height once a major is picked, whichever it is, so the sentence
  /// that then shows has its room; and no taller than any sheet may be (its majors then scroll over the buttons).
  static double heightFor(BuildContext context, {required MajorRow from, required List<MajorRow> others}) {
    final SheetMeasure m =
        SheetMeasure(context, maxOuterWidth: dashSheetMaxOuterWidth, maxWordsWidth: dashSheetMaxWidth);
    final List<String> names = <String>[for (final MajorRow other in others) other.name];
    double picked = 0;
    for (final String into in names) {
      final double chips = InsetChipWrap.heightFor(
        names,
        maxWidth: m.width,
        scaler: MediaQuery.textScalerOf(context),
        base: DefaultTextStyle.of(context).style,
        ticked: <String>{into},
      );
      picked = math.max(picked, chips + AppSpace.s16 + m.text(mergeMajorWords(from.name, into), AppType.subheadStrong));
    }
    return m.fittedHeight(
      AppSpace.s20 +
          AppSpace.s16 +
          m.text(_title(from), AppType.title3) +
          AppSpace.s16 +
          m.label('Merge into', required: true) +
          picked +
          AppSpace.s16 +
          m.buttons +
          AppSpace.s24,
    );
  }

  @override
  ConsumerState<_MergeSheet> createState() => _MergeSheetState();
}

class _MergeSheetState extends ConsumerState<_MergeSheet> {
  MajorRow? _into;
  AdminProblem? _problem;
  bool _waiting = false;

  Future<void> _send(MajorRow into) async {
    if (_waiting) return;
    setState(() => _waiting = true);
    final AdminAnswer<List<MajorRow>> answer =
        await ref.read(adminApiProvider).mergeMajor(widget.from.id, intoId: into.id);
    if (!mounted) return;
    switch (answer) {
      case AdminGot<List<MajorRow>>(:final List<MajorRow> value):
        playHaptic(ref, Haptic.success);
        Navigator.of(context).pop((into: into, rows: value));
      case AdminRefused<List<MajorRow>>(:final AdminProblem problem):
        playHaptic(ref, Haptic.error);
        setState(() {
          _waiting = false;
          _problem = problem;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final MajorRow? into = _into;
    final AdminProblem? problem = _problem;
    final bool mayPress = into != null && !_waiting && problem?.kind != AdminProblemKind.notAllowed;
    return DashSheetBody(
      footGap: problem != null ? 0 : AppSpace.s16,
      footAlwaysStays: true,
      foot: <Widget>[
        DashSheetButtons(
          mainKey: const Key('dash-merge-major-confirm'),
          label: _waiting ? 'Working…' : 'Merge',
          danger: true,
          onPressed: mayPress ? () => unawaited(_send(into)) : null,
          cancelKey: const Key('dash-merge-major-cancel'),
          onCancel: () => Navigator.of(context).pop(),
        ),
      ],
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            _MergeSheet._title(widget.from),
            key: const Key('dash-merge-major-title'),
            style: AppType.title3,
          ),
        ),
        const SizedBox(height: AppSpace.s16),
        const FormFieldLabel('Merge into', required: true),
        InsetChipWrap(
          children: <Widget>[
            for (final MajorRow m in widget.others)
              InsetChip(
                key: Key('dash-merge-major-into:${m.id}'),
                label: m.name,
                selected: m.id == into?.id,
                onTap: () {
                  if (_waiting) return;
                  playHaptic(ref, Haptic.selection);
                  setState(() {
                    _into = m;
                    _problem = null;
                  });
                },
              ),
          ],
        ),
        if (into != null) ...<Widget>[
          const SizedBox(height: AppSpace.s16),
          // Whichever is picked, what it will do is brought into view: it cannot be undone.
          DashShowWhenAdded(
            key: ValueKey<String>('dash-merge-major-words:${into.id}'),
            child: Text(
              mergeMajorWords(widget.from.name, into.name),
              key: const Key('dash-merge-major-words'),
              style: AppType.subheadStrong,
            ),
          ),
        ],
        if (problem != null) ...<Widget>[const SizedBox(height: AppSpace.s16), _SheetProblem(problem)],
      ],
    );
  }
}

/// A refusal over a sheet's button: from the left, its last two words together.
class _SheetProblem extends StatelessWidget {
  const _SheetProblem(this.problem);

  final AdminProblem problem;

  @override
  Widget build(BuildContext context) => DashShowWhenAdded(
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.s12),
          child: ErrorLine(keepLastTwo(problem.sentence), key: const Key('dash-major-problem')),
        ),
      );
}

// ─── The phone's card ─────────────────────────────────────────────────────────────────────────────────────────────

class MajorsCard extends ConsumerStatefulWidget {
  const MajorsCard({super.key});

  @override
  ConsumerState<MajorsCard> createState() => _MajorsCardState();
}

class _MajorsCardState extends MajorsCore<MajorsCard> {
  /// A move drawn as its arrow alone in a 44-point tap area, its words spoken.
  static Widget _arrow(DashDo move) =>
      DashAction(key: move.key, label: '', icon: move.icon, semantics: move.semantics, onTap: move.onTap);

  /// The room after one of the three words under a name, so that all three stand 20 points apart. "Edit" is narrower
  /// than the 44 points it can be tapped in, and the rest of those already stands after it.
  static double _gapAfter(BuildContext context, String label) {
    final double words = SheetMeasure(context).widthOf(label, AppType.subheadStrong);
    return math.max(0, AppSpace.s20 - math.max(0, AppMetrics.minTapTarget - words));
  }

  Widget _row(List<MajorRow> rows, MajorRow m) => Padding(
        key: Key('dash-major:${m.id}'),
        padding: dashRowEndingInActions,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // The two arrows stand beside the name, so that the three words under it fit on one line of any phone.
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: AppSpace.s8,
                        runSpacing: AppSpace.s4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(m.name, style: m.retired ? AppType.subhead : AppType.subheadStrong),
                          ...marksOf(m),
                        ],
                      ),
                      Text(
                        '${plural(m.students, 'student')} · ${plural(m.listings, 'listing')}',
                        key: Key('dash-major-counts:${m.id}'),
                        style: AppType.footnote,
                      ),
                    ],
                  ),
                ),
                _arrow(moveAction(rows, m, up: true)),
                _arrow(moveAction(rows, m, up: false)),
              ],
            ),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                children: <Widget>[
                  for (final DashDo action in <DashDo>[editAction(m), mergeAction(rows, m), retireOrBringBack(m)])
                    Padding(
                      padding: EdgeInsets.only(right: _gapAfter(context, action.label)),
                      child: action.asAction(),
                    ),
                ],
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => DashCard(
        key: const Key('dash-majors'),
        label: DashSection.majors.label,
        note: majorsNoteWords,
        children: <Widget>[
          ...rowsWhenLoaded(
            'dash-majors',
            (List<MajorRow> rows) => <Widget>[
              DashActions(children: <Widget>[addAction().asAction()]),
              for (final MajorRow m in rows) _row(rows, m),
            ],
          ),
        ],
      );
}

// ─── The desktop's page ───────────────────────────────────────────────────────────────────────────────────────────

class DeskMajorsPage extends ConsumerStatefulWidget {
  const DeskMajorsPage({super.key});

  @override
  ConsumerState<DeskMajorsPage> createState() => _DeskMajorsPageState();
}

class _DeskMajorsPageState extends MajorsCore<DeskMajorsPage> {
  @override
  Widget build(BuildContext context) {
    final List<MajorRow> rows = answer?.valueOrNull ?? const <MajorRow>[];
    final DashDo add = addAction();
    return DeskPage(
      title: DashSection.majors.label,
      sentence: 'The majors students pick from, and sellers mark listings with.',
      scrolls: false,
      actions: <Widget>[
        // Offered once the list has been read, so a new major is never added to a list nobody has seen.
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
        key: const Key('dash-majors'),
        child: DeskTable<MajorRow>(
          rows: rows,
          rowKey: (MajorRow m) => Key('dash-major:${m.id}'),
          above: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DeskToolbar(
                count: answer?.valueOrNull == null ? null : MajorsCore.countWords(rows),
                children: const <Widget>[Text(majorsNoteWords, style: AppType.footnote)],
              ),
            ],
          ),
          instead: deskInsteadOfRows<List<MajorRow>>(
            answer,
            keyPrefix: 'dash-majors',
            onRetry: () => unawaited(reload()),
            isEmpty: (List<MajorRow> all) => all.isEmpty,
            emptyWords: 'No majors yet.',
          ),
          columns: <DeskColumn<MajorRow>>[
            DeskColumn<MajorRow>(
              label: 'Major',
              flex: 5,
              cell: (_, MajorRow m) => DeskClip(m.name, style: m.retired ? DeskClip.plain : DeskClip.strong),
            ),
            DeskColumn<MajorRow>(
              label: 'Students',
              width: 72,
              end: true,
              cell: (_, MajorRow m) => Text(countWords(m.students), style: DeskClip.plain),
            ),
            DeskColumn<MajorRow>(
              label: 'Listings',
              width: 72,
              end: true,
              cell: (_, MajorRow m) => Text(countWords(m.listings), style: DeskClip.plain),
            ),
            DeskColumn<MajorRow>(
              label: 'Marks',
              width: 80,
              cell: (_, MajorRow m) => Wrap(children: marksOf(m)),
            ),
            DeskColumn<MajorRow>(
              label: 'Order',
              width: 68,
              cell: (_, MajorRow m) => Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  moveAction(rows, m, up: true).asQuietIcon(),
                  const SizedBox(width: AppSpace.s8),
                  moveAction(rows, m, up: false).asQuietIcon(),
                ],
              ),
            ),
            DeskColumn<MajorRow>(
              label: 'Actions',
              // Three buttons share it evenly, and "Merge into…" is the widest.
              width: 316,
              end: true,
              cell: (_, MajorRow m) => DeskRowActions(
                soft: <Widget>[
                  editAction(m).asButton(),
                  mergeAction(rows, m).asButton(),
                  retireOrBringBack(m).asButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
