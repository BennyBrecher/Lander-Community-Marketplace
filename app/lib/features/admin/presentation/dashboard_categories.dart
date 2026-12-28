// The developer dashboard's CATEGORIES: the lists people choose from when they post an item, a service or a Looking
// For request. One board at a time, as a tree of two levels: a top-level category ("Electronics") and the ones
// inside it ("Phones").
//
// What can be done to a category, and what each means:
// - EDIT its name (and, on the Items board, whether only free items may be posted in it). Posts already in it show
//   the new name at once. Its fixed code name, made from its first name when it was added, never changes: posts are
//   filed under that.
// - MOVE it up or down among the others at its level.
// - RETIRE it: people posting are no longer offered it, and posts already in it keep it. It can be brought back.
//   THERE IS NO DELETE. A board's catch-all ("Other") and its last open top-level category cannot be retired.
// - ADD one: at the top level, or inside a top-level category. Two levels at most.
//
// ONE CORE, TWO LAYOUTS. [CategoriesCore] holds the board showing, the answer, the tree, and what each action does
// and asks. The phone's card (this file) and the desktop layout's tree table (dashboard_desktop_marketplace.dart)
// stand on it and only draw. Every refusal is the server's own sentence, shown against the entry it is about.
//
// KEYS (for tests): everything about one category ends in ":" and its id ("dash-category-edit:electronics"). A
// category's fixed code name is letters, digits and hyphens, so the colon keeps one category's key from ever
// spelling another's.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
import 'dashboard_sheets.dart';

/// The sentence under the page's title on the desktop layout, and under the card on a phone.
const String categoriesNoteWords =
    'The grey name under each category is its fixed code name. Posts are filed under it, so it never changes; the '
    'name people see can be changed at any time.';

/// What a board with no category at all says.
const String categoriesEmptyWords = 'This board has no categories yet.';

/// The one honest line on the two boards whose lists students do not see yet, or null for the Items board.
String? categoriesNotLiveWords(CategoryBoardKind board) => switch (board) {
  CategoryBoardKind.item => null,
  CategoryBoardKind.service =>
    'Students see this list once the Service Hub is connected to the server. The Items board is live now.',
  CategoryBoardKind.request =>
    'Students see this list once the Looking For board is connected to the server. The Items board is live now.',
};

/// The three boards, with the key and the words each has on the switch in both layouts.
final List<({CategoryBoardKind value, String key, String label})> categoryBoards =
    <({CategoryBoardKind value, String key, String label})>[
      for (final CategoryBoardKind b in CategoryBoardKind.values)
        (value: b, key: 'dash-categories-board-${b.name}', label: b.label),
    ];

/// What both layouts of the Categories page share.
abstract class CategoriesCore<W extends ConsumerStatefulWidget> extends DashLoadState<W, List<CategoryRow>> {
  /// The board showing.
  CategoryBoardKind board = CategoryBoardKind.item;

  @override
  Future<AdminAnswer<List<CategoryRow>>> fetch() => ref.read(adminApiProvider).categories(board);

  /// Reads the board again. An answer that arrives after another board was chosen is dropped.
  @override
  Future<void> reload() async {
    final CategoryBoardKind asked = board;
    final AdminAnswer<List<CategoryRow>> next = await fetch();
    if (mounted && asked == board) setState(() => answer = next);
  }

  /// Shows another board, from "loading".
  void chooseBoard(CategoryBoardKind next) {
    if (next == board) return;
    playHaptic(ref, Haptic.selection);
    setState(() {
      board = next;
      answer = null;
    });
    unawaited(reload());
  }

  /// Shows the rows a change answered with, and lets the activity log read again.
  void _show(List<CategoryRow> rows) {
    setState(() => answer = AdminGot<List<CategoryRow>>(rows));
    ref.read(dashChangesProvider.notifier).note();
  }

  // ─── The tree ───────────────────────────────────────────────────────────────────────────────────────────────────

  /// The top-level categories, in order.
  static List<CategoryRow> topLevel(List<CategoryRow> rows) => <CategoryRow>[
    for (final CategoryRow c in rows)
      if (c.isTopLevel) c,
  ];

  /// The categories inside [parent], in order.
  static List<CategoryRow> inside(List<CategoryRow> rows, CategoryRow parent) => <CategoryRow>[
    for (final CategoryRow c in rows)
      if (c.parentId == parent.id) c,
  ];

  /// The whole board as the tree reads top to bottom: each top-level category followed by the ones inside it.
  static List<CategoryRow> asTree(List<CategoryRow> rows) => <CategoryRow>[
    for (final CategoryRow top in topLevel(rows)) ...<CategoryRow>[top, ...inside(rows, top)],
  ];

  /// The categories at [c]'s own level (itself included), in order: what "up" and "down" move it among.
  static List<CategoryRow> levelOf(List<CategoryRow> rows, CategoryRow c) => <CategoryRow>[
    for (final CategoryRow other in rows)
      if (other.parentId == c.parentId) other,
  ];

  /// "11 categories, 35 inside them".
  static String countWords(List<CategoryRow> rows) {
    final int top = topLevel(rows).length;
    final int rest = rows.length - top;
    return rest == 0
        ? plural(top, 'category', 'categories')
        : '${plural(top, 'category', 'categories')}, $rest inside them';
  }

  // ─── A row's marks and actions ──────────────────────────────────────────────────────────────────────────────────

  /// The marks after a category's name. Each is a word: colour is never the only signal.
  List<Widget> marksOf(CategoryRow c) => <Widget>[
    if (c.freeOnly) DashChip('Free items only', key: Key('dash-category-free:${c.id}'), tone: DashTone.good),
    if (c.retired) DashChip('Retired', key: Key('dash-category-retired:${c.id}')),
    if (c.protected) DashChip('Cannot be retired', key: Key('dash-category-protected:${c.id}'), tone: DashTone.waiting),
  ];

  DashDo addTopAction() => DashDo(
    key: const Key('dash-categories-add'),
    label: 'Add category',
    semantics: 'Add a category to ${board.label}',
    icon: AppIcons.add,
    onTap: () => unawaited(_openForm(parent: null)),
  );

  /// "Add under Electronics": only a top-level category that is not retired can hold others.
  DashDo? addUnderAction(CategoryRow c) => !c.isTopLevel || c.retired
      ? null
      : DashDo(
          key: Key('dash-category-add-under:${c.id}'),
          label: 'Add under ${c.name}…',
          deskLabel: 'Add under',
          onTap: () => unawaited(_openForm(parent: c)),
        );

  DashDo editAction(CategoryRow c) => DashDo(
    key: Key('dash-category-edit:${c.id}'),
    label: 'Edit',
    semantics: 'Edit ${c.name}',
    onTap: () => unawaited(_openForm(parent: null, editing: c)),
  );

  /// "Move up" or "Move down" among the categories at its level; greyed out at the end it is already at.
  DashDo moveAction(List<CategoryRow> rows, CategoryRow c, {required bool up}) {
    final List<CategoryRow> level = levelOf(rows, c);
    final int at = level.indexWhere((CategoryRow other) => other.id == c.id);
    final bool can = up ? at > 0 : at >= 0 && at < level.length - 1;
    return DashDo(
      key: Key('dash-category-${up ? 'up' : 'down'}:${c.id}'),
      label: up ? 'Move up' : 'Move down',
      semantics: 'Move ${c.name} ${up ? 'up' : 'down'}',
      icon: up ? AppIcons.moveUp : AppIcons.moveDown,
      onTap: can ? () => unawaited(_move(level, at, up ? at - 1 : at + 1)) : null,
    );
  }

  /// "Retire…", or "Bring back" for one already retired. Null for a board's catch-all, which is never retired.
  DashDo? retireOrBringBack(CategoryRow c) {
    if (c.retired) {
      return DashDo(
        key: Key('dash-category-reopen:${c.id}'),
        label: 'Bring back',
        semantics: 'Bring ${c.name} back',
        onTap: () => unawaited(_bringBack(c)),
      );
    }
    if (c.protected) return null;
    // Not drawn as a dangerous action: retiring removes nothing and can be undone, like unlisting a listing. Its
    // question still says what it does before anything happens.
    return DashDo(
      key: Key('dash-category-retire:${c.id}'),
      label: 'Retire…',
      semantics: 'Retire ${c.name}',
      onTap: () => unawaited(_retire(c)),
    );
  }

  // ─── What the actions do ────────────────────────────────────────────────────────────────────────────────────────

  Future<void> _openForm({required CategoryRow? parent, CategoryRow? editing}) async {
    playHaptic(ref, Haptic.selection);
    final List<CategoryRow>? rows = await showDashSheet<List<CategoryRow>>(
      context,
      builder: (_) => _CategoryForm(board: board, parent: parent, editing: editing),
    );
    if (rows == null || !mounted) return;
    _show(rows);
    dashToast(
      context,
      ref,
      problem: null,
      done: editing == null ? 'Category added, last in its list.' : 'Saved. Posts in it show the new name at once.',
    );
  }

  Future<void> _move(List<CategoryRow> level, int from, int to) async {
    playHaptic(ref, Haptic.selection);
    final List<String> ids = <String>[for (final CategoryRow c in level) c.id];
    final String moved = ids.removeAt(from);
    ids.insert(to, moved);
    final AdminAnswer<List<CategoryRow>> result = await ref
        .read(adminApiProvider)
        .reorderCategories(board: board, parentId: level.first.parentId, orderedIds: ids);
    if (!mounted) return;
    switch (result) {
      case AdminGot<List<CategoryRow>>(:final List<CategoryRow> value):
        _show(value);
      case AdminRefused<List<CategoryRow>>(:final AdminProblem problem):
        dashToast(context, ref, problem: problem, done: '');
    }
  }

  Future<void> _retire(CategoryRow c) async {
    playHaptic(ref, Haptic.selection);
    final List<CategoryRow>? rows = await showDashActionSheet<List<CategoryRow>>(
      context,
      keyPrefix: 'dash-retire-category',
      title: 'Retire "${c.name}"?',
      lines: <String>[
        c.isTopLevel
            ? 'People posting are no longer offered it or the categories inside it. Posts already there keep it.'
            : 'People posting are no longer offered it. Posts already in it keep it.',
        'There is no delete: a retired category stays in this list and can be brought back at any time.',
      ],
      confirmLabel: 'Retire',
      danger: true,
      onConfirm: (String _, String _) => ref.read(adminApiProvider).setCategoryRetired(c.id, retired: true),
    );
    if (rows == null || !mounted) return;
    _show(rows);
    dashToast(context, ref, problem: null, done: 'Retired "${c.name}". Posts already in it keep it.');
  }

  Future<void> _bringBack(CategoryRow c) async {
    final AdminAnswer<List<CategoryRow>> result = await ref
        .read(adminApiProvider)
        .setCategoryRetired(c.id, retired: false);
    if (!mounted) return;
    dashToast(context, ref, problem: result.problemOrNull, done: '"${c.name}" is offered to people posting again.');
    final List<CategoryRow>? rows = result.valueOrNull;
    if (rows != null) _show(rows);
  }
}

/// The form both "Add category" and "Edit" open: the name, and on the Items board whether only free items may be
/// posted in it. One plain sentence says what the change means. A refusal that names the name or the free-items
/// choice shows under that entry; any other shows above the button, and what was typed is kept.
class _CategoryForm extends ConsumerStatefulWidget {
  const _CategoryForm({required this.board, required this.parent, required this.editing});

  final CategoryBoardKind board;

  /// The top-level category a new one goes under; null for a new top-level one (and when editing).
  final CategoryRow? parent;

  /// The category being edited; null when adding.
  final CategoryRow? editing;

  @override
  ConsumerState<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends ConsumerState<_CategoryForm> {
  late final TextEditingController _name = TextEditingController(text: widget.editing?.name ?? '');
  late bool _freeOnly = widget.editing?.freeOnly ?? false;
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
    final CategoryRow? editing = widget.editing;
    final AdminAnswer<List<CategoryRow>> answer = editing == null
        ? await ref
              .read(adminApiProvider)
              .addCategory(board: widget.board, name: name, parentId: widget.parent?.id, freeOnly: _freeOnly)
        : await ref.read(adminApiProvider).updateCategory(editing.id, name: name, freeOnly: _freeOnly);
    if (!mounted) return;
    switch (answer) {
      case AdminGot<List<CategoryRow>>(:final List<CategoryRow> value):
        playHaptic(ref, Haptic.success);
        Navigator.of(context).pop(value);
      case AdminRefused<List<CategoryRow>>(:final AdminProblem problem):
        playHaptic(ref, Haptic.error);
        setState(() {
          _waiting = false;
          _problem = problem;
        });
    }
  }

  /// The server's sentence for [field], when its refusal named that entry.
  String? _under(String field) =>
      _problem?.kind == AdminProblemKind.invalid && _problem?.field == field ? _problem!.sentence : null;

  @override
  Widget build(BuildContext context) {
    final CategoryRow? editing = widget.editing;
    final CategoryRow? parent = widget.parent;
    final AdminProblem? problem = _problem;
    final bool desktop = DashDesktop.of(context);
    final bool items = widget.board == CategoryBoardKind.item;
    final bool underAField = _under('name') != null || (items && _under('freeOnly') != null);
    final bool mayPress = !_waiting && problem?.kind != AdminProblemKind.notAllowed;
    final String? freeProblem = items ? _under('freeOnly') : null;
    return DashSheetBody(
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            editing != null
                ? 'Edit "${editing.name}"'
                : (parent == null ? 'Add a category to ${widget.board.label}' : 'Add a category under ${parent.name}'),
            key: const Key('dash-category-form-title'),
            style: AppType.title3,
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(
          editing != null
              ? 'Posts already in it show the new name at once. Its fixed code name (${editing.slug}) stays as it is.'
              : 'It goes last in its list. Its fixed code name is made from this name and stays for good; the name '
                    'people see can be changed later.',
          key: const Key('dash-category-form-words'),
          style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
        ),
        const SizedBox(height: AppSpace.s16),
        DashFormField(
          label: 'Name',
          controller: _name,
          placeholder: 'Dorm supplies',
          fieldKey: const Key('dash-category-name'),
          problem: _under('name'),
          helper: '$_shortest to $_longest characters, and no two categories at one level share a name.',
          onChanged: (_) {
            if (_problem != null) setState(() => _problem = null);
          },
          deskAutofocus: true,
          onSubmitted: desktop && mayPress ? (_) => unawaited(_send()) : null,
          // The choice under it, the button and "Cancel" stay in view above the keyboard with it.
          clearBelow: AppSpace.s40 + AppSpace.s16 + 56 + AppSpace.s8 + AppMetrics.minTapTarget + AppSpace.s24,
        ),
        if (items) ...<Widget>[
          const FormFieldLabel('What may be posted in it'),
          DashChoice<bool>(
            selected: _freeOnly,
            onChanged: (bool free) => setState(() {
              _freeOnly = free;
              _problem = null;
            }),
            options: const <({bool value, String key, String label})>[
              (value: false, key: 'dash-category-free-no', label: 'Any price'),
              (value: true, key: 'dash-category-free-yes', label: 'Free items only'),
            ],
          ),
          if (freeProblem != null) ...<Widget>[
            const SizedBox(height: AppSpace.s4),
            ErrorLine(freeProblem, key: const Key('dash-category-free-problem')),
          ],
          const SizedBox(height: AppSpace.s16),
        ],
        if (problem != null && !underAField) ...<Widget>[
          if (desktop)
            ErrorLine(problem.sentence, key: const Key('dash-category-problem'))
          else
            Center(child: ErrorLine(problem.sentence, key: const Key('dash-category-problem'), centred: true)),
          const SizedBox(height: AppSpace.s12),
        ],
        DashSheetButtons(
          mainKey: const Key('dash-category-submit'),
          label: _waiting ? 'Saving…' : (editing == null ? 'Add category' : 'Save'),
          onPressed: mayPress ? () => unawaited(_send()) : null,
          cancelKey: const Key('dash-category-cancel'),
          onCancel: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

// ─── The phone's card ─────────────────────────────────────────────────────────────────────────────────────────────

class CategoriesCard extends ConsumerStatefulWidget {
  const CategoriesCard({super.key});

  @override
  ConsumerState<CategoriesCard> createState() => _CategoriesCardState();
}

class _CategoriesCardState extends CategoriesCore<CategoriesCard> {
  /// The top-level categories whose inside is showing. A phone shows the top level first, so a board of forty
  /// categories is not one endless list.
  final Set<String> _open = <String>{};

  Widget _row(List<CategoryRow> rows, CategoryRow c) {
    final List<CategoryRow> within = c.isTopLevel ? CategoriesCore.inside(rows, c) : const <CategoryRow>[];
    final bool open = _open.contains(c.id);
    final DashDo? under = addUnderAction(c);
    final DashDo? retire = retireOrBringBack(c);
    return Padding(
      key: Key('dash-category:${c.id}'),
      // One step in for a category inside another.
      padding: dashRowEndingInActions.add(EdgeInsets.only(left: c.isTopLevel ? 0 : AppSpace.s16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(c.name, style: c.isTopLevel ? AppType.subheadStrong : AppType.subhead),
              ...marksOf(c),
            ],
          ),
          Text(c.slug, style: AppType.footnote),
          Text(
            within.isEmpty ? plural(c.uses, 'post') : '${plural(c.uses, 'post')} · ${within.length} inside it',
            style: AppType.footnote,
          ),
          DashActions(
            children: <Widget>[
              editAction(c).asAction(),
              moveAction(rows, c, up: true).asAction(),
              moveAction(rows, c, up: false).asAction(),
              // The category's name is right above, so the phone's words leave it out; a screen reader hears it.
              if (under != null)
                DashAction(key: under.key, label: 'Add under…', semantics: under.label, onTap: under.onTap),
              if (within.isNotEmpty)
                DashAction(
                  key: Key('dash-category-inside:${c.id}'),
                  label: open ? 'Hide what is inside' : 'Show the ${within.length} inside',
                  onTap: () => setState(() => open ? _open.remove(c.id) : _open.add(c.id)),
                ),
              ?retire?.asAction(),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? notLive = categoriesNotLiveWords(board);
    return DashCard(
      key: const Key('dash-categories'),
      label: 'Categories',
      note: categoriesNoteWords,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.s8, bottom: AppSpace.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              DashChoice<CategoryBoardKind>(options: categoryBoards, selected: board, onChanged: chooseBoard),
              if (notLive != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpace.s4, bottom: AppSpace.s4),
                  child: Text(notLive, key: const Key('dash-categories-not-live'), style: AppType.footnote),
                ),
            ],
          ),
        ),
        ...rowsWhenLoaded(
          'dash-categories',
          (List<CategoryRow> rows) => <Widget>[
            DashActions(children: <Widget>[addTopAction().asAction()]),
            if (rows.isEmpty) const DashQuiet(categoriesEmptyWords, key: Key('dash-categories-empty')),
            for (final CategoryRow top in CategoriesCore.topLevel(rows)) ...<Widget>[
              _row(rows, top),
              if (_open.contains(top.id))
                for (final CategoryRow child in CategoriesCore.inside(rows, top)) _row(rows, child),
            ],
          ],
        ),
      ],
    );
  }
}
