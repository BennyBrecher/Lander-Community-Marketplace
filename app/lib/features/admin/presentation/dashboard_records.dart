// The dashboards' cards about LCM's own records: colleges (and adding one), a college's figures, students, listings,
// the service review queue and the sign-ins.
//
// Every list has the same three states: "loading", an empty sentence, and the server's sentence with Try again.
// A long list shows its first rows and "Show more".
//
// THE ORDER OF ACTIONS ON A ROW IS DELIBERATE. The soft action comes first (Close account, Unlist): it stops the
// harm and can be put right (all but an auction canceled: "Cancel auction…", or closing its seller's account, ends it
// for good and tells its bidders). "Delete for good" comes last, set apart on its own line, at the right and in red
// (dashboard_parts.dart, DashDangerLine), and its sheet shows what would be removed before it asks for the typed
// confirmation. No line is drawn between a row's soft actions and its delete: the only lines in a list
// are the ones BETWEEN rows, so it is never in doubt which student or listing a "Delete for good" belongs to.
//
// ONE CORE, TWO LAYOUTS. Each list here is in two parts. Its CORE (StudentsCore, ListingsCore ...) holds everything
// that is not drawing: the search and filters, the answer, what each action does and how it is confirmed, and the
// description of each row's actions ([DashDo]). The phone's card (this file) and the desktop layout's table
// (dashboard_desktop_records.dart) both stand on that core and only draw.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../auth/data/account.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';
import 'dashboard_activity.dart';
import 'dashboard_cancel_auction.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import 'dashboard_parts.dart';
import '../../../core/widgets/dashboard/dashboard_sheets.dart';
import 'dashboard_sheets.dart';
import 'dashboard_turn_down.dart';

/// "All colleges" and one chip per college, for the cards that can be narrowed to one. Shows nothing until the
/// colleges have been fetched.
class DashCollegeChips extends ConsumerWidget {
  const DashCollegeChips({
    required this.selected,
    required this.onChanged,
    required this.keyPrefix,
    this.all = true,
    this.realOnly = false,
    super.key,
  });

  final String? selected;
  final ValueChanged<String?> onChanged;
  final String keyPrefix;

  /// False leaves out "All colleges" (the figures card always shows exactly one).
  final bool all;

  /// True leaves out the test-data college (a staff invitation is for a real one).
  final bool realOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<CollegeRow>? colleges = ref
        .watch(adminCollegesProvider)
        ?.valueOrNull
        ?.where((CollegeRow c) => !(realOnly && c.isDemo))
        .toList();
    if (colleges == null || colleges.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
      child: InsetChipWrap(
        children: <Widget>[
          if (all)
            InsetChip(
              key: Key('$keyPrefix-college-all'),
              label: 'All colleges',
              selected: selected == null,
              onTap: () => onChanged(null),
            ),
          for (final CollegeRow c in colleges)
            InsetChip(
              key: Key('$keyPrefix-college-${c.id}'),
              label: c.name,
              selected: selected == c.id,
              onTap: () => onChanged(c.id),
            ),
        ],
      ),
    );
  }
}

// ─── Colleges ─────────────────────────────────────────────────────────────────────────────────────────────────────

/// Opens the "Add a college" form and, once a college was added, shows the new list. Both layouts' "Add a college"
/// button calls this.
Future<void> addCollege(BuildContext context, WidgetRef ref) async {
  playHaptic(ref, Haptic.selection);
  final List<CollegeRow>? colleges = await showDashSheet<List<CollegeRow>>(
    context,
    builder: (_) => const _AddCollegeSheet(),
  );
  if (colleges == null || !context.mounted) return;
  ref.read(adminCollegesProvider.notifier).show(colleges);
  ref.read(dashChangesProvider.notifier).note();
  dashToast(context, ref, problem: null, done: 'College added. Students with its email endings can now sign up.');
}

/// What each list says when it has nothing to show. The same sentence in both layouts.
const String collegesEmptyWords = 'No colleges yet.';
const String studentsEmptyWords = 'No student matches.';
const String listingsEmptyWords = 'No listing matches.';
const String reviewEmptyWords = 'Nothing is waiting for review.';
const String loginsEmptyWords = 'No sign-in matches.';

/// What a college with no email ending says in place of its endings.
const String collegeNoEndingWords = 'No email ending: nobody can sign up into it.';

/// A college's email endings as a sentence, or that it has none.
String collegeEndingsWords(CollegeRow c) =>
    c.emailDomains.isEmpty ? collegeNoEndingWords : 'Email endings: ${c.emailDomains.join(', ')}';

/// The chip that marks the test-data college.
const Widget demoCollegeChip = DashChip('Test-data college', tone: DashTone.waiting);

/// "Show its figures" for one college; greyed out, and worded as done, for the college whose figures are showing.
DashDo collegeFiguresAction(WidgetRef ref, CollegeRow c, {required String? figuresOf}) => DashDo(
  key: Key('dash-college-figures-${c.id}'),
  label: figuresOf == c.id ? 'Showing its figures' : 'Show its figures',
  semantics: 'Show the figures of ${c.name}',
  onTap: figuresOf == c.id ? null : () => ref.read(figuresCollegeProvider.notifier).choose(c.id),
);

class CollegesCard extends ConsumerWidget {
  const CollegesCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The list is read again whenever something on the page changes (dashboard_screen.dart does that, because on a
    // phone this card is not on the screen while another section's card makes the change).
    final AdminAnswer<List<CollegeRow>>? answer = ref.watch(adminCollegesProvider);
    final String? figuresOf = ref.watch(figuresCollegeProvider);
    return DashCard(
      key: const Key('dash-colleges'),
      label: 'Colleges',
      children: <Widget>[
        ...switch (answer) {
          null => <Widget>[const DashLoading(key: Key('dash-colleges-loading'))],
          AdminRefused<List<CollegeRow>>(:final AdminProblem problem) => <Widget>[
            DashProblem(
              problem,
              keyPrefix: 'dash-colleges',
              onRetry: () => unawaited(ref.read(adminCollegesProvider.notifier).load()),
            ),
          ],
          AdminGot<List<CollegeRow>>(value: final List<CollegeRow> colleges) => <Widget>[
            if (colleges.isEmpty) const DashQuiet(collegesEmptyWords, key: Key('dash-colleges-empty')),
            for (final CollegeRow c in colleges)
              Padding(
                key: Key('dash-college-${c.id}'),
                padding: dashRowEndingInActions,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(child: Text(c.name, style: AppType.subheadStrong)),
                        if (c.isDemo) demoCollegeChip,
                      ],
                    ),
                    Text(collegeEndingsWords(c), style: AppType.footnote),
                    Text(
                      '${plural(c.students, 'student')} · ${plural(c.listings, 'listing')}',
                      style: AppType.footnote,
                    ),
                    DashActions(
                      alignEnd: true,
                      children: <Widget>[collegeFiguresAction(ref, c, figuresOf: figuresOf).asAction()],
                    ),
                  ],
                ),
              ),
          ],
        },
        DashActions(
          children: <Widget>[
            DashAction(
              key: const Key('dash-colleges-add'),
              label: 'Add a college',
              icon: AppIcons.add,
              onTap: () => unawaited(addCollege(context, ref)),
            ),
          ],
        ),
      ],
    );
  }
}

/// The "Add a college" form: its name, a short name, and the school email endings. Each entry the server refuses
/// gets the server's sentence under it, and what was typed is kept.
class _AddCollegeSheet extends ConsumerStatefulWidget {
  const _AddCollegeSheet();

  @override
  ConsumerState<_AddCollegeSheet> createState() => _AddCollegeSheetState();
}

class _AddCollegeSheetState extends ConsumerState<_AddCollegeSheet> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _short = TextEditingController();
  final TextEditingController _domains = TextEditingController();
  AdminProblem? _problem;
  bool _waiting = false;

  @override
  void dispose() {
    _name.dispose();
    _short.dispose();
    _domains.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_waiting) return;
    setState(() => _waiting = true);
    final AdminAnswer<List<CollegeRow>> answer = await ref
        .read(adminApiProvider)
        .addCollege(
          name: _name.text,
          shortName: _short.text,
          // Endings may be typed with commas or spaces between them, and with or without the "@".
          emailDomains: <String>[
            for (final String part in _domains.text.split(RegExp(r'[,\s]+')))
              if (part.trim().isNotEmpty) part.trim().replaceFirst('@', ''),
          ],
        );
    if (!mounted) return;
    switch (answer) {
      case AdminGot<List<CollegeRow>>(:final List<CollegeRow> value):
        playHaptic(ref, Haptic.success);
        Navigator.of(context).pop(value);
      case AdminRefused<List<CollegeRow>>(:final AdminProblem problem):
        playHaptic(ref, Haptic.error);
        setState(() {
          _waiting = false;
          _problem = problem;
        });
    }
  }

  /// What stays in view under the last box while it is typed in: its helper line, the button, "Cancel" and the
  /// sheet's bottom padding.
  static const double _underLastBox =
      AppSpace.s40 + AppSpace.s16 + 56 + AppSpace.s8 + AppMetrics.minTapTarget + AppSpace.s24;

  /// The server's sentence for [field], when its refusal named that entry.
  String? _under(String field) =>
      _problem?.kind == AdminProblemKind.invalid && _problem?.field == field ? _problem!.sentence : null;

  void _typed(String _) {
    if (_problem != null) setState(() => _problem = null);
  }

  @override
  Widget build(BuildContext context) {
    final AdminProblem? problem = _problem;
    // A refusal that names one of the three entries shows under that entry; any other shows above the button.
    final bool underAField = <String>['name', 'shortName', 'emailDomains'].any((String f) => _under(f) != null);
    final bool desktop = DashDesktop.of(context);
    final bool mayPress = !_waiting && problem?.kind != AdminProblemKind.notAllowed;
    final ValueChanged<String>? enter = desktop && mayPress ? (_) => unawaited(_send()) : null;
    return DashSheetBody(
      children: <Widget>[
        Semantics(header: true, child: const Text('Add a college', style: AppType.title3)),
        const SizedBox(height: AppSpace.s8),
        Text(
          'From then on, students whose school email ends in one of its endings can sign up into it. Its '
          'students see only its own listings. Nothing else changes.',
          style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
        ),
        const SizedBox(height: AppSpace.s16),
        DashFormField(
          label: 'Name',
          controller: _name,
          placeholder: 'Yeshiva University',
          fieldKey: const Key('dash-college-name'),
          problem: _under('name'),
          onChanged: _typed,
          // In a desktop dialog the first box has the keyboard at once, and Enter in any box sends the form.
          deskAutofocus: true,
          onSubmitted: enter,
        ),
        DashFormField(
          label: 'Short name',
          controller: _short,
          placeholder: 'yu',
          fieldKey: const Key('dash-college-short'),
          problem: _under('shortName'),
          helper: 'Small letters, digits or hyphens. Used in addresses and never shown to students.',
          onChanged: _typed,
          onSubmitted: enter,
          // Its helper line stays in view above the keyboard with it.
          clearBelow: AppSpace.s40 + AppSpace.s16,
        ),
        DashFormField(
          label: 'School email endings',
          controller: _domains,
          placeholder: 'yu.edu',
          fieldKey: const Key('dash-college-domains'),
          problem: _under('emailDomains'),
          helper: 'Each must end in .edu. Commas between several.',
          onChanged: _typed,
          onSubmitted: enter,
          // The last box keeps its helper line, the button and "Cancel" in view above the keyboard with it.
          clearBelow: _underLastBox,
        ),
        if (problem != null && !underAField) ...<Widget>[
          if (desktop)
            ErrorLine(problem.sentence, key: const Key('dash-college-problem'))
          else
            Center(child: ErrorLine(problem.sentence, key: const Key('dash-college-problem'), centred: true)),
          const SizedBox(height: AppSpace.s12),
        ],
        DashSheetButtons(
          mainKey: const Key('dash-college-submit'),
          label: _waiting ? 'Adding…' : 'Add college',
          onPressed: mayPress ? () => unawaited(_send()) : null,
          cancelKey: const Key('dash-college-cancel'),
          onCancel: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

// ─── A college's figures ──────────────────────────────────────────────────────────────────────────────────────────

class FiguresCard extends ConsumerStatefulWidget {
  const FiguresCard({required this.canChoose, super.key});

  /// True for a developer, who may look at any college. College staff see their own, and get no chooser.
  final bool canChoose;

  @override
  ConsumerState<FiguresCard> createState() => _FiguresCardState();
}

/// The quiet sentence under a college's figures.
const String figuresNoteWords = 'Counts only. No names, no addresses and no message text.';

/// What both layouts of a college's figures share: which college is asked for, reading again when another is
/// chosen or something on the dashboard changed, and which stretch of time the charts show (the last 14 days, or
/// every day since counting started: dashboard_activity.dart).
abstract class FiguresCore<W extends ConsumerStatefulWidget> extends DashLoadState<W, CollegeSummary>
    with LifetimeReader<W> {
  /// True for a developer, who may look at any college. College staff see their own.
  bool get canChoose;

  /// The stretch of time the charts show. The all-time chart is read the first time it is asked for.
  ActivityPeriod period = ActivityPeriod.twoWeeks;

  @override
  Future<AdminAnswer<CollegeSummary>> fetch() =>
      ref.read(adminApiProvider).collegeSummary(collegeId: canChoose ? ref.read(figuresCollegeProvider) : null);

  /// The college whose all-time chart goes with the figures showing. A developer names it (leaving it out would
  /// mean every college together); for staff the server answers with their own whatever is asked.
  String? get _lifetimeCollege => canChoose ? answer?.valueOrNull?.collegeId : null;

  /// Reads the all-time chart again, from "loading" when the college showing is not the one it was read for.
  Future<void> readAllTime() {
    final String? college = _lifetimeCollege;
    return readLifetime(collegeId: college, fresh: lifetime?.valueOrNull?.collegeId != college && canChoose);
  }

  /// Shows the last 14 days or all time.
  void choosePeriod(ActivityPeriod next) {
    if (next == period) return;
    playHaptic(ref, Haptic.selection);
    setState(() => period = next);
    if (next == ActivityPeriod.allTime) unawaited(readAllTime());
  }

  /// The figures were read again (another college, or something changed): so is the all-time chart, while it shows.
  @override
  Future<void> reload() async {
    await super.reload();
    if (mounted && period == ActivityPeriod.allTime) await readAllTime();
  }

  /// "Reset…" beside the all-time chart, for a developer; null for college staff. Once emptied, the chart is read
  /// again.
  VoidCallback? get onResetAllTime => canChoose
      ? () => unawaited(() async {
          if (await resetLifetime(context, ref) && mounted) await readAllTime();
        }())
      : null;

  /// Call from build: another college was chosen, or something on the page changed the numbers, so read again.
  void readAgainWhenItChanges() {
    ref.listen<String?>(figuresCollegeProvider, (_, _) => unawaited(reload()));
    ref.listen<int>(dashChangesProvider, (_, _) => unawaited(reload()));
  }
}

/// A college's six figures, as facts. Both layouts show exactly these.
List<Widget> figuresFacts(CollegeSummary s) => <Widget>[
  DashFact(
    key: const Key('dash-figures-students'),
    label: 'Students',
    value:
        '${countWords(s.students)} (${countWords(s.onboarded)} finished setting up, '
        '${countWords(s.closedAccounts)} closed)',
  ),
  DashFact(
    label: 'Listings',
    value: '${countWords(s.listingsAvailable)} up, ${countWords(s.listingsUnlisted)} unlisted',
  ),
  DashFact(label: 'Auctions open', value: countWords(s.auctionsOpen)),
  DashFact(label: 'Chats', value: '${plural(s.conversations, 'conversation')}, ${plural(s.messages, 'message')}'),
  DashFact(
    label: 'Services',
    value: '${countWords(s.servicesPending)} waiting for review, ${countWords(s.servicesAvailable)} approved',
  ),
  DashFact(label: 'Looking For requests open', value: countWords(s.requestsOpen)),
];

/// The three daily charts of a college's figures: a title, the key both layouts give the chart, and the numbers.
List<({String title, Key key, List<int> values})> figuresCharts(CollegeSummary s) =>
    <({String title, Key key, List<int> values})>[
      (
        title: 'New sign-ups',
        key: const Key('dash-figures-signups'),
        values: <int>[for (final DailyCount d in s.daily) d.signUps],
      ),
      (
        title: 'New listings',
        key: const Key('dash-figures-listings'),
        values: <int>[for (final DailyCount d in s.daily) d.listings],
      ),
      (
        title: 'New messages',
        key: const Key('dash-figures-messages'),
        values: <int>[for (final DailyCount d in s.daily) d.messages],
      ),
    ];

class _FiguresCardState extends FiguresCore<FiguresCard> {
  @override
  bool get canChoose => widget.canChoose;

  @override
  Widget build(BuildContext context) {
    readAgainWhenItChanges();
    final String? chosen = ref.watch(figuresCollegeProvider);
    return DashCard(
      key: const Key('dash-figures'),
      label: 'College figures',
      note: figuresNoteWords,
      children: rowsWhenLoaded('dash-figures', (CollegeSummary s) {
        final List<DailyCount> days = s.daily;
        final String first = days.isEmpty ? '' : shortDay(days.first.day);
        final String last = days.isEmpty ? '' : shortDay(days.last.day);
        return <Widget>[
          // The college's name and, for a developer, the chips that choose another: one row, no line between them.
          Padding(
            padding: EdgeInsets.only(top: AppSpace.s12, bottom: widget.canChoose ? AppSpace.s8 : AppSpace.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(s.collegeName, key: const Key('dash-figures-college'), style: AppType.headline),
                if (widget.canChoose) ...<Widget>[
                  const SizedBox(height: AppSpace.s4),
                  DashCollegeChips(
                    keyPrefix: 'dash-figures',
                    all: false,
                    selected: chosen ?? s.collegeId,
                    onChanged: (String? id) => ref.read(figuresCollegeProvider.notifier).choose(id),
                  ),
                ],
              ],
            ),
          ),
          ...figuresFacts(s),
          // The last 14 days day by day, or every day since counting started: one row, so no line is drawn between
          // the switch and its charts.
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                DashChoice<ActivityPeriod>(
                  options: activityPeriods('dash-figures'),
                  selected: period,
                  onChanged: choosePeriod,
                ),
                if (period == ActivityPeriod.allTime)
                  LifetimeCharts(
                    answer: lifetime,
                    keyPrefix: 'dash-figures-all',
                    onRetry: () => unawaited(readAllTime()),
                    onReset: onResetAllTime,
                  )
                else if (days.isNotEmpty)
                  for (final ({String title, Key key, List<int> values}) chart in figuresCharts(s))
                    DashBars(
                      key: chart.key,
                      title: chart.title,
                      values: chart.values,
                      firstLabel: first,
                      lastLabel: last,
                    ),
              ],
            ),
          ),
        ];
      }),
    );
  }
}

// ─── Students ─────────────────────────────────────────────────────────────────────────────────────────────────────

class StudentsCard extends ConsumerStatefulWidget {
  const StudentsCard({super.key});

  @override
  ConsumerState<StudentsCard> createState() => _StudentsCardState();
}

/// What both layouts of the Students list share: the search and the college it is narrowed to, the answer, and
/// what each action on a student does.
abstract class StudentsCore<W extends ConsumerStatefulWidget> extends DashLoadState<W, AdminList<StudentRow>> {
  final TextEditingController query = TextEditingController();
  String? collegeId;

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Future<AdminAnswer<AdminList<StudentRow>>> fetch() =>
      ref.read(adminApiProvider).findStudents(query: query.text, collegeId: collegeId);

  /// Narrows the list to one college (null = all of them) and reads it again.
  void chooseCollege(String? id) {
    setState(() => collegeId = id);
    unawaited(reload());
  }

  /// Something about a student changed: this list and the cards that count students read again.
  void _changed() {
    ref.read(dashChangesProvider.notifier).note();
    unawaited(reload());
  }

  /// The chips after a student's name. [withRole] false leaves the role's chip out, for a layout that shows the
  /// role in a column of its own.
  List<Widget> chipsOf(StudentRow s, {bool withRole = true}) => <Widget>[
    if (withRole && s.role != AccountRole.student) DashChip(s.role.label, tone: DashTone.good),
    // A made-up seller of the test-data college: marked, and offered no role.
    if (s.seed) DashChip('Test-data seller', key: Key('dash-student-seed-${s.id}'), tone: DashTone.waiting),
    if (s.closed) DashChip('Closed', key: Key('dash-student-closed-${s.id}'), tone: DashTone.bad),
    if (!s.onboarded) const DashChip('Has not finished setting up'),
  ];

  /// One "Make ..." for each role the student does not hold. None for a made-up seller, and none for a staff
  /// account. College staff are never offered: they join by invitation only (2026-12-20), and the server refuses
  /// both ways ([staffJoinByInvitationWords]).
  List<DashDo> roleActions(StudentRow s) => <DashDo>[
    if (!s.seed && s.role != AccountRole.collegeStaff)
      for (final AccountRole role in AccountRole.values)
        if (role != s.role && role != AccountRole.collegeStaff)
          DashDo(
            key: Key('dash-student-role-${role.name}-${s.id}'),
            label: 'Make ${roleInWords(role)}',
            semantics: 'Make ${s.username} ${roleInWords(role)}',
            onTap: () => unawaited(_setRole(s, role)),
          ),
  ];

  /// The soft action: "Close account", or "Reopen account" for one already closed.
  DashDo closeOrReopen(StudentRow s) => s.closed
      ? DashDo(
          key: Key('dash-student-reopen-${s.id}'),
          label: 'Reopen account',
          semantics: 'Reopen the account of ${s.username}',
          onTap: () => unawaited(_reopen(s)),
        )
      : DashDo(
          key: Key('dash-student-close-${s.id}'),
          label: 'Close account',
          semantics: 'Close the account of ${s.username}',
          onTap: () => unawaited(_close(s)),
        );

  /// The permanent one.
  DashDo deleteAction(StudentRow s) => DashDo(
    key: Key('dash-student-delete-${s.id}'),
    label: 'Delete for good…',
    semantics: 'Delete ${s.username} for good',
    icon: AppIcons.delete,
    colour: AppColors.danger,
    onTap: () => unawaited(_delete(s)),
  );

  Future<void> _setRole(StudentRow s, AccountRole role) async {
    playHaptic(ref, Haptic.selection);
    final bool? done = await showDashActionSheet<bool>(
      context,
      keyPrefix: 'dash-role',
      title: 'Make ${s.username} ${roleInWords(role)}?',
      lines: <String>[
        'They are ${roleInWords(s.role)} now.',
        switch (role) {
          AccountRole.student => 'A student uses the app and opens no dashboard.',
          AccountRole.collegeStaff =>
            "College staff also review their own college's new services and read its figures. They see no other "
                "college's data.",
          AccountRole.developer =>
            'A developer may open this dashboard: every college, the database, the record tools. They also need '
                'the lcm-developer role in Keycloak, the sign-in server. That one is given by hand there, never '
                'from this page.',
        },
        'The server asks for a password typed in the last few minutes before it changes a role.',
      ],
      confirmLabel: 'Change role',
      emailsDevelopers: true,
      onConfirm: (String _, String _) async => answerOf(await ref.read(adminApiProvider).setStudentRole(s.id, role)),
    );
    if (done != true || !mounted) return;
    dashToast(context, ref, problem: null, done: '${s.username} is now ${roleInWords(role)}.');
    _changed();
  }

  Future<void> _close(StudentRow s) async {
    playHaptic(ref, Haptic.selection);
    final bool? done = await showDashActionSheet<bool>(
      context,
      keyPrefix: 'dash-close',
      title: 'Close the account of ${s.username}?',
      lines: const <String>[
        'They can no longer use LCM, and they are signed out everywhere.',
        'Their open auctions are canceled and the bidders are told. A canceled auction does not come back when the '
            'account is reopened.',
        'Nothing else of theirs is removed: their other listings and their chats are kept, and the account can be '
            'reopened from here at any time.',
      ],
      confirmLabel: 'Close account',
      danger: true,
      emailsDevelopers: true,
      onConfirm: (String _, String _) async =>
          answerOf(await ref.read(adminApiProvider).setStudentClosed(s.id, closed: true)),
    );
    if (done != true || !mounted) return;
    dashToast(context, ref, problem: null, done: 'Closed the account of ${s.username}.');
    _changed();
  }

  Future<void> _reopen(StudentRow s) async {
    final AdminProblem? problem = await ref.read(adminApiProvider).setStudentClosed(s.id, closed: false);
    if (!mounted) return;
    // Reopening asks nothing first, so what its sheet would have said goes in the toast.
    dashToast(
      context,
      ref,
      problem: problem,
      done: 'Reopened the account of ${s.username}. They can use LCM again. $developersEmailedWords',
    );
    if (problem == null) _changed();
  }

  Future<void> _delete(StudentRow s) async {
    playHaptic(ref, Haptic.selection);
    final PurgeReport? report = await showDashActionSheet<PurgeReport>(
      context,
      keyPrefix: 'dash-delete-student',
      title: 'Delete ${s.username} for good?',
      lines: <String>[
        if (s.seed)
          'This removes the made-up test-data seller and everything of theirs.'
        else ...<String>[
          'This removes the student, everything of theirs, and their sign-in.',
          'Every conversation they took part in is deleted for the other student too.',
          'To only stop them using LCM, close the account instead: that removes nothing, but it cancels their open '
              'auctions.',
        ],
      ],
      preview: () => ref.read(adminApiProvider).previewDeleteStudent(s.id),
      typeThis: s.username,
      typeWhat: "the student's username",
      confirmLabel: 'Delete for good',
      permanent: true,
      emailsDevelopers: true,
      doneLines: purgeDoneLines,
      onConfirm: (String typed, String _) => ref.read(adminApiProvider).deleteStudent(s.id, typed),
    );
    if (report != null && mounted) _changed();
  }
}

/// The words in the Students search box while it is empty.
const String studentsSearchWords = 'A username or an email';

class _StudentsCardState extends StudentsCore<StudentsCard> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    return DashCard(
      key: const Key('dash-students'),
      label: 'Students',
      note: staffJoinByInvitationWords,
      children: <Widget>[
        DashFilters(
          search: DashSearch(
            controller: query,
            placeholder: studentsSearchWords,
            keyPrefix: 'dash-students',
            onSearch: () => unawaited(reload()),
          ),
          chips: <Widget>[DashCollegeChips(keyPrefix: 'dash-students', selected: collegeId, onChanged: chooseCollege)],
        ),
        ...rowsWhenLoaded('dash-students', (AdminList<StudentRow> found) {
          final List<StudentRow> students = found.rows;
          final List<StudentRow> shown = _showAll ? students : students.take(dashRowsAtFirst).toList();
          return <Widget>[
            if (students.isEmpty) const DashQuiet(studentsEmptyWords, key: Key('dash-students-empty')),
            for (final StudentRow s in shown)
              Padding(
                key: Key('dash-student-${s.id}'),
                padding: dashRowEndingInActions,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: AppSpace.s8,
                      runSpacing: AppSpace.s4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(s.username, style: AppType.subheadStrong),
                        ...chipsOf(s),
                      ],
                    ),
                    Text(s.email, style: AppType.footnote),
                    Text(
                      '${s.collegeName} · ${plural(s.listings, 'listing')} · joined ${agoWords(s.createdAt, now)}',
                      style: AppType.footnote,
                    ),
                    DashActions(
                      children: <Widget>[
                        for (final DashDo role in roleActions(s)) role.asAction(),
                        closeOrReopen(s).asAction(),
                      ],
                    ),
                    deleteAction(s).asDangerLine(),
                  ],
                ),
              ),
            if (students.length > shown.length)
              DashShowMore(hidden: students.length - shown.length, onTap: () => setState(() => _showAll = true))
            // Once every row the server sent is on the screen: whether more match than it sent.
            else if (found.hidden > 0)
              DashCapNote(shown: students.length, total: found.total, keyPrefix: 'dash-students'),
          ];
        }),
      ],
    );
  }
}

/// A role inside a sentence: "a student", "college staff", "a developer".
String roleInWords(AccountRole role) => switch (role) {
  AccountRole.student => 'a student',
  AccountRole.collegeStaff => 'college staff',
  AccountRole.developer => 'a developer',
};

// ─── Listings ─────────────────────────────────────────────────────────────────────────────────────────────────────

class ListingsCard extends ConsumerStatefulWidget {
  const ListingsCard({super.key});

  @override
  ConsumerState<ListingsCard> createState() => _ListingsCardState();
}

/// What both layouts of the Listings list share: the search, the college and the kind it is narrowed to, the
/// answer, and what each action on a listing does.
abstract class ListingsCore<W extends ConsumerStatefulWidget> extends DashLoadState<W, AdminList<ListingRow>> {
  final TextEditingController query = TextEditingController();
  String? collegeId;

  /// Null shows both kinds; true only those up; false only the unlisted.
  bool? listed;

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Future<AdminAnswer<AdminList<ListingRow>>> fetch() =>
      ref.read(adminApiProvider).findListings(query: query.text, collegeId: collegeId, listed: listed);

  /// Narrows the list to one college (null = all of them) and reads it again.
  void chooseCollege(String? id) {
    setState(() => collegeId = id);
    unawaited(reload());
  }

  /// Shows both kinds (null), only those up (true) or only the unlisted (false), and reads the list again.
  void show(bool? which) {
    setState(() => listed = which);
    unawaited(reload());
  }

  /// The three choices of [show], with the key and the words each has in both layouts.
  static const List<({bool? listed, String key, String label})> kinds = <({bool? listed, String key, String label})>[
    (listed: null, key: 'dash-listings-any', label: 'Up and unlisted'),
    (listed: true, key: 'dash-listings-up', label: 'Up'),
    (listed: false, key: 'dash-listings-unlisted', label: 'Unlisted'),
  ];

  /// The chip that says whether a listing is on the board.
  Widget chipOf(ListingRow l) => DashChip(
    l.listed ? 'Up' : 'Unlisted',
    key: Key('dash-listing-status-${l.id}'),
    tone: l.listed ? DashTone.good : DashTone.quiet,
  );

  /// The soft action: "Unlist", or "Put back" for one already unlisted. Null for an unlisted auction: its auction is
  /// over for good, and LCM refuses to put it back.
  DashDo? unlistOrPutBack(ListingRow l) {
    if (l.listed) {
      return DashDo(
        key: Key('dash-listing-unlist-${l.id}'),
        label: 'Unlist',
        semantics: 'Unlist ${l.title}',
        onTap: () => unawaited(_unlist(l)),
      );
    }
    if (l.sale == AdminSaleKind.auction) return null;
    return DashDo(
      key: Key('dash-listing-restore-${l.id}'),
      label: 'Put back',
      semantics: 'Put ${l.title} back on the board',
      onTap: () => unawaited(_putBack(l)),
    );
  }

  /// "Cancel auction…", for an auction that still takes bids; null for every other listing.
  DashDo? cancelAuctionAction(ListingRow l) => l.auctionOpen
      ? DashDo(
          key: Key('dash-listing-cancel-auction-${l.id}'),
          label: 'Cancel auction…',
          semantics: 'Cancel the auction ${l.title}',
          onTap: () => unawaited(_cancelAuction(l)),
        )
      : null;

  /// The permanent one.
  DashDo deleteAction(ListingRow l) => DashDo(
    key: Key('dash-listing-delete-${l.id}'),
    label: 'Delete for good…',
    semantics: 'Delete ${l.title} for good',
    icon: AppIcons.delete,
    colour: AppColors.danger,
    onTap: () => unawaited(_delete(l)),
  );

  void _changed() {
    ref.read(dashChangesProvider.notifier).note();
    unawaited(reload());
  }

  Future<void> _unlist(ListingRow l) async {
    playHaptic(ref, Haptic.selection);
    // An auction taken off the board is over for good, so its sheet and its toast do not promise the way back that
    // every other listing has until it is deleted.
    final bool auction = l.sale == AdminSaleKind.auction;
    final bool? done = await showDashActionSheet<bool>(
      context,
      keyPrefix: 'dash-unlist',
      reasonReader: listingReasonReaderWords,
      title: 'Unlist "${l.title}"?',
      lines: <String>[
        'It leaves Home and search at once.',
        if (auction)
          '$unlistedAuctionStaysWords Students who bookmarked it still see it, marked as no longer available.'
        else
          'It can be put back from here until it is deleted: 30 days from now, unless the Rules page says otherwise. '
              'Students who bookmarked it still see it, marked as no longer available.',
      ],
      confirmLabel: 'Unlist',
      danger: true,
      onConfirm: (String _, String reason) async =>
          answerOf(await ref.read(adminApiProvider).setListingListed(l.id, listed: false, reason: reason)),
    );
    if (done != true || !mounted) return;
    dashToast(
      context,
      ref,
      problem: null,
      done: auction
          ? 'Unlisted "${l.title}". Its auction is over and cannot be put back.'
          : 'Unlisted "${l.title}". It can be put back until it is deleted for\u00A0good.',
    );
    _changed();
  }

  Future<void> _cancelAuction(ListingRow l) async {
    playHaptic(ref, Haptic.selection);
    final bool? done = await showCancelAuction(context, l);
    if (done != true || !mounted) return;
    dashToast(context, ref, problem: null, done: 'Canceled the auction "${l.title}". Its bidders were told.');
    _changed();
  }

  Future<void> _putBack(ListingRow l) async {
    final AdminProblem? problem = await ref.read(adminApiProvider).setListingListed(l.id, listed: true);
    if (!mounted) return;
    dashToast(context, ref, problem: problem, done: '"${l.title}" is back on the board.');
    if (problem == null) _changed();
  }

  Future<void> _delete(ListingRow l) async {
    playHaptic(ref, Haptic.selection);
    final PurgeReport? report = await showDashActionSheet<PurgeReport>(
      context,
      keyPrefix: 'dash-delete-listing',
      reasonReader: listingReasonReaderWords,
      title: 'Delete "${l.title}" for good?',
      lines: <String>[
        'This removes the listing with its chats and everything else that points at it.',
        // The gentler choice, only for a listing still on the board. Unlisting an auction ends it for good, so there it
        // is not offered as one that can be undone.
        if (l.listed && l.sale == AdminSaleKind.auction)
          'To only take it off the board, unlist it instead. $unlistedAuctionStaysWords'
        else if (l.listed)
          'To only take it off the board, unlist it instead: that can be put back.',
      ],
      preview: () => ref.read(adminApiProvider).previewDeleteListing(l.id),
      typeThis: l.title,
      typeWhat: "the listing's title",
      confirmLabel: 'Delete for good',
      permanent: true,
      emailsDevelopers: true,
      doneLines: purgeDoneLines,
      onConfirm: (String typed, String reason) =>
          ref.read(adminApiProvider).deleteListing(l.id, typed, reason: reason),
    );
    if (report != null && mounted) _changed();
  }
}

/// The words in the Listings search box while it is empty.
const String listingsSearchWords = 'Words from a title';

class _ListingsCardState extends ListingsCore<ListingsCard> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    return DashCard(
      key: const Key('dash-listings'),
      label: 'Listings',
      children: <Widget>[
        DashFilters(
          search: DashSearch(
            controller: query,
            placeholder: listingsSearchWords,
            keyPrefix: 'dash-listings',
            onSearch: () => unawaited(reload()),
          ),
          chips: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
              child: InsetChipWrap(
                children: <Widget>[
                  for (final ({bool? listed, String key, String label}) kind in ListingsCore.kinds)
                    InsetChip(
                      key: Key(kind.key),
                      label: kind.label,
                      selected: listed == kind.listed,
                      onTap: () => show(kind.listed),
                    ),
                ],
              ),
            ),
            DashCollegeChips(keyPrefix: 'dash-listings', selected: collegeId, onChanged: chooseCollege),
          ],
        ),
        ...rowsWhenLoaded('dash-listings', (AdminList<ListingRow> found) {
          final List<ListingRow> listings = found.rows;
          final List<ListingRow> shown = _showAll ? listings : listings.take(dashRowsAtFirst).toList();
          return <Widget>[
            if (listings.isEmpty) const DashQuiet(listingsEmptyWords, key: Key('dash-listings-empty')),
            for (final ListingRow l in shown)
              Padding(
                key: Key('dash-listing-${l.id}'),
                padding: dashRowEndingInActions,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(child: Text(l.title, style: AppType.subheadStrong)),
                        const SizedBox(width: AppSpace.s8),
                        chipOf(l),
                      ],
                    ),
                    Text(
                      '${priceWords(l)} · ${l.collegeName} · from ${l.sellerUsername} · ${plural(l.conversations, 'chat')}',
                      style: AppType.footnote,
                    ),
                    Text(
                      l.unlistedAt == null
                          ? 'Posted ${agoWords(l.createdAt, now)}'
                          : 'Posted ${agoWords(l.createdAt, now)} · unlisted ${agoWords(l.unlistedAt!, now)}',
                      style: AppType.footnote,
                    ),
                    DashActions(
                      children: <Widget>[?unlistOrPutBack(l)?.asAction(), ?cancelAuctionAction(l)?.asAction()],
                    ),
                    deleteAction(l).asDangerLine(),
                  ],
                ),
              ),
            if (listings.length > shown.length)
              DashShowMore(hidden: listings.length - shown.length, onTap: () => setState(() => _showAll = true))
            else if (found.hidden > 0)
              DashCapNote(shown: listings.length, total: found.total, keyPrefix: 'dash-listings'),
          ];
        }),
      ],
    );
  }
}

// ─── The service review queue ─────────────────────────────────────────────────────────────────────────────────────

class ReviewQueueCard extends ConsumerStatefulWidget {
  const ReviewQueueCard({super.key});

  @override
  ConsumerState<ReviewQueueCard> createState() => _ReviewQueueCardState();
}

/// The quiet sentence under the review queue.
const String reviewNoteWords =
    "An approved service goes on its college's Service Hub at once. One that is turned down goes back to its "
    'owner with your reason.';

/// What a waiting service's owner wrote besides its description, as label and words: the price, the hours, where
/// they work and how to reach them. Only the ones they filled in, in that order; both layouts show exactly these.
List<({String label, String words})> reviewDetails(ReviewService s) => <({String label, String words})>[
  for (final (String label, String? words) in <(String, String?)>[
    ('Price', s.priceNote),
    ('Hours', s.hours),
    ('Area', s.area),
    ('Contact', s.contactNote),
  ])
    if ((words ?? '').trim().isNotEmpty) (label: label, words: words!.trim()),
];

/// A waiting service's details, one to a line, the label in ink and the words after it. Shows nothing for a service
/// whose owner filled none in.
class ReviewDetails extends StatelessWidget {
  const ReviewDetails(this.service, {super.key});

  final ReviewService service;

  /// Room for the longest label ("Contact") and a gap after it.
  static const double _labelWidth = 64;

  @override
  Widget build(BuildContext context) {
    final List<({String label, String words})> details = reviewDetails(service);
    if (details.isEmpty) return const SizedBox.shrink();
    return Padding(
      key: Key('dash-review-details-${service.id}'),
      padding: const EdgeInsets.only(top: AppSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final ({String label, String words}) d in details)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // One width for every label, so the words after them start in a line.
                SizedBox(
                  width: _labelWidth,
                  child: Text(d.label, style: AppType.footnoteStrong),
                ),
                Expanded(child: Text(d.words, style: AppType.footnote)),
              ],
            ),
        ],
      ),
    );
  }
}

/// What both layouts of the review queue share: the answer, and what Approve and Turn down do.
abstract class ReviewCore<W extends ConsumerStatefulWidget> extends DashLoadState<W, AdminList<ReviewService>> {
  @override
  Future<AdminAnswer<AdminList<ReviewService>>> fetch() => ref.read(adminApiProvider).reviewQueue();

  DashDo turnDownAction(ReviewService s) => DashDo(
    key: Key('dash-review-reject-${s.id}'),
    label: 'Turn down…',
    semantics: 'Turn down ${s.name}',
    colour: AppColors.danger,
    onTap: () => unawaited(_turnDown(s)),
  );

  DashDo approveAction(ReviewService s) => DashDo(
    key: Key('dash-review-approve-${s.id}'),
    label: 'Approve',
    semantics: 'Approve ${s.name}',
    colour: AppColors.success,
    icon: AppIcons.approve,
    onTap: () => unawaited(_approve(s)),
  );

  Future<void> _approve(ReviewService s) async {
    final AdminProblem? problem = await ref.read(adminApiProvider).decideService(s.id, approve: true);
    if (!mounted) return;
    dashToast(context, ref, problem: problem, done: 'Approved. ${s.name} is on the ${s.collegeName} Service Hub.');
    ref.read(dashChangesProvider.notifier).note();
    unawaited(reload());
  }

  Future<void> _turnDown(ReviewService s) async {
    playHaptic(ref, Haptic.selection);
    final bool? done = await showTurnDown(context, s);
    if (done != true || !mounted) return;
    dashToast(context, ref, problem: null, done: '${s.name} was turned down. Its owner sees your reason.');
    ref.read(dashChangesProvider.notifier).note();
    unawaited(reload());
  }
}

class _ReviewQueueCardState extends ReviewCore<ReviewQueueCard> {
  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    return DashCard(
      key: const Key('dash-review'),
      label: 'Services waiting for review',
      note: reviewNoteWords,
      children: rowsWhenLoaded(
        'dash-review',
        (AdminList<ReviewService> found) => <Widget>[
          if (found.rows.isEmpty) const DashQuiet(reviewEmptyWords, key: Key('dash-review-empty')),
          for (final ReviewService s in found.rows)
            Padding(
              key: Key('dash-review-${s.id}'),
              padding: dashRowEndingInActions,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(s.name, style: AppType.subheadStrong),
                  Text('${s.categoryName} · ${s.collegeName}', style: AppType.footnote),
                  Text('From ${s.ownerUsername} · sent ${agoWords(s.createdAt, now)}', style: AppType.footnote),
                  const SizedBox(height: AppSpace.s4),
                  Text(s.description, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
                  ReviewDetails(s),
                  DashActions(
                    alignEnd: true,
                    children: <Widget>[turnDownAction(s).asAction(), approveAction(s).asAction()],
                  ),
                ],
              ),
            ),
          if (found.hidden > 0) DashCapNote(shown: found.rows.length, total: found.total, keyPrefix: 'dash-review'),
        ],
      ),
    );
  }
}

// ─── Sign-ins ─────────────────────────────────────────────────────────────────────────────────────────────────────

class LoginsCard extends ConsumerStatefulWidget {
  const LoginsCard({super.key});

  @override
  ConsumerState<LoginsCard> createState() => _LoginsCardState();
}

/// The quiet sentence under the sign-ins, and what the list says on a server that cannot list them.
const String loginsNoteWords =
    'A sign-in without an LCM profile is someone who signed up and never confirmed their email, or never '
    'came back.';
const String loginsUnconfiguredWords =
    'This server has no admin login for Keycloak, the sign-in server, so sign-ins cannot be listed here. '
    'That is normal on a laptop.';

/// What both layouts of the Sign-ins list share: the search, the answer, and what each action on a sign-in does.
abstract class LoginsCore<W extends ConsumerStatefulWidget> extends DashLoadState<W, LoginsList> {
  final TextEditingController query = TextEditingController();

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Future<AdminAnswer<LoginsList>> fetch() => ref.read(adminApiProvider).logins(query: query.text);

  /// Call from build: a deleted student takes their sign-in with them (or leaves it behind, when the sign-in
  /// server did not answer), so the list reads again when something on the dashboard changed.
  void readAgainWhenItChanges() => ref.listen<int>(dashChangesProvider, (_, _) => unawaited(reload()));

  /// Whether LCM has a profile for this sign-in, as a chip.
  Widget profileChip(LoginRow l) => DashChip(
    l.hasProfile ? 'Has an LCM profile' : 'No LCM profile',
    tone: l.hasProfile ? DashTone.good : DashTone.waiting,
  );

  /// The chip of a sign-in whose email was never confirmed.
  static const Widget emailNotConfirmedChip = DashChip('Email not confirmed', tone: DashTone.waiting);

  /// "Send the verification email again", for a sign-in whose email is not confirmed; null for the others.
  DashDo? resendAction(LoginRow l) => l.emailVerified
      ? null
      : DashDo(
          key: Key('dash-login-resend-${l.id}'),
          label: 'Send the verification email again',
          deskLabel: 'Send again',
          semantics: 'Send ${l.username} the verification email again',
          onTap: () => unawaited(_resend(l)),
        );

  /// "Remove sign-in", only for a sign-in with no profile: one with a profile is deleted through its student, so
  /// the profile is never left behind without its sign-in. Null for the others.
  DashDo? removeAction(LoginRow l) => l.hasProfile
      ? null
      : DashDo(
          key: Key('dash-login-remove-${l.id}'),
          label: 'Remove sign-in…',
          semantics: 'Remove the sign-in ${l.username}',
          icon: AppIcons.delete,
          colour: AppColors.danger,
          onTap: () => unawaited(_remove(l)),
        );

  Future<void> _resend(LoginRow l) async {
    final AdminProblem? problem = await ref.read(adminApiProvider).resendVerification(l.id);
    if (!mounted) return;
    // The address is not repeated in the toast.
    dashToast(context, ref, problem: problem, done: 'Sent ${l.username} the verification email again.');
    if (problem == null) ref.read(dashChangesProvider.notifier).note();
  }

  Future<void> _remove(LoginRow l) async {
    playHaptic(ref, Haptic.selection);
    final bool? done = await showDashActionSheet<bool>(
      context,
      keyPrefix: 'dash-remove-login',
      title: 'Remove the sign-in ${l.username}?',
      lines: const <String>[
        'This removes a sign-in that has no LCM profile: someone who signed up and never got in.',
        'They can sign up again later with the same email.',
        'The server asks for a password typed in the last few minutes before it removes a sign-in.',
      ],
      confirmLabel: 'Remove sign-in',
      permanent: true,
      emailsDevelopers: true,
      onConfirm: (String _, String _) async => answerOf(await ref.read(adminApiProvider).deleteLogin(l.id)),
    );
    if (done != true || !mounted) return;
    dashToast(context, ref, problem: null, done: 'Removed the sign-in ${l.username}.');
    ref.read(dashChangesProvider.notifier).note();
    unawaited(reload());
  }
}

class _LoginsCardState extends LoginsCore<LoginsCard> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    readAgainWhenItChanges();
    return DashCard(
      key: const Key('dash-logins'),
      label: 'Sign-ins',
      note: loginsNoteWords,
      children: <Widget>[
        DashFilters(
          search: DashSearch(
            controller: query,
            placeholder: studentsSearchWords,
            keyPrefix: 'dash-logins',
            onSearch: () => unawaited(reload()),
          ),
        ),
        ...rowsWhenLoaded('dash-logins', (LoginsList list) {
          if (!list.configured) {
            return <Widget>[const DashQuiet(loginsUnconfiguredWords, key: Key('dash-logins-unconfigured'))];
          }
          final List<LoginRow> shown = _showAll ? list.logins : list.logins.take(dashRowsAtFirst).toList();
          return <Widget>[
            if (list.logins.isEmpty) const DashQuiet(loginsEmptyWords, key: Key('dash-logins-empty')),
            for (final LoginRow l in shown)
              Padding(
                key: Key('dash-login-${l.id}'),
                padding: !l.emailVerified || !l.hasProfile ? dashRowEndingInActions : dashRowPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: AppSpace.s8,
                      runSpacing: AppSpace.s4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(l.username, style: AppType.subheadStrong),
                        profileChip(l),
                        if (!l.emailVerified) LoginsCore.emailNotConfirmedChip,
                      ],
                    ),
                    if (l.email != null) Text(l.email!, style: AppType.footnote),
                    if (l.createdAt != null) Text('Signed up ${agoWords(l.createdAt!, now)}', style: AppType.footnote),
                    if (resendAction(l) case final DashDo resend?) DashActions(children: <Widget>[resend.asAction()]),
                    // Removing is permanent, so it is set apart.
                    if (removeAction(l) case final DashDo remove?) remove.asDangerLine(),
                  ],
                ),
              ),
            if (list.logins.length > shown.length)
              DashShowMore(hidden: list.logins.length - shown.length, onTap: () => setState(() => _showAll = true))
            // Keycloak's own count, when it gave one.
            else if (list.hidden > 0)
              DashCapNote(shown: list.logins.length, total: list.total!, keyPrefix: 'dash-logins'),
          ];
        }),
      ],
    );
  }
}
