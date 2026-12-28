// The desktop layout's pages about LCM's own records: Colleges (with a college's figures), Students, Listings,
// Services, Looking For posts, the service review queue and the Sign-ins. On a phone each of these is a card of stacked rows; here each is a TABLE.
//
// Every table works the same way:
//   - a toolbar: the search box (Enter or "Search" runs it), the filters, and how many rows are listed;
//   - a header row that stays put while the rows scroll;
//   - short rows, the one under the mouse tinted, text that can be selected and copied;
//   - the row's actions at its end: the soft one first, then a thin line, then the one that removes something, in
//     red. A value too long for its column ends in "…" and shows whole in a tooltip.
//
// A table lists EVERYTHING the server answered with (the phone shows eight rows and "Show more"): it scrolls, so
// there is nothing to hold back.
//
// The pages only draw. The search, the filters, the answer, each action and its confirmation live in the cores the
// phone's cards stand on too (dashboard_records.dart, dashboard_services_requests.dart): StudentsCore, ListingsCore,
// ServicesCore, RequestsCore, ReviewCore, LoginsCore, FiguresCore.
import 'dart:async';

import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';
import 'dashboard_activity.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import 'dashboard_parts.dart';
import 'dashboard_records.dart';
import 'dashboard_screen.dart';
import 'dashboard_services_requests.dart';

/// What a table shows in place of its rows: "loading", the server's sentence with Try again, or (when the answer
/// holds nothing) the list's empty sentence. Null when there are rows to draw.
Widget? deskInsteadOfRows<T>(
  AdminAnswer<T>? answer, {
  required String keyPrefix,
  required VoidCallback onRetry,
  required bool Function(T value) isEmpty,
  required String emptyWords,
}) => switch (answer) {
  null => DashLoading(key: Key('$keyPrefix-loading')),
  AdminRefused<T>(:final AdminProblem problem) => DashProblem(problem, keyPrefix: keyPrefix, onRetry: onRetry),
  AdminGot<T>(:final T value) => isEmpty(value) ? DashQuiet(emptyWords, key: Key('$keyPrefix-empty')) : null,
};

/// A table's search box and its "Search" button: typing changes nothing until Enter or the button, so the server is
/// asked once per search and not once per letter (as on the phone, and under the same keys).
List<Widget> deskSearch({
  required TextEditingController controller,
  required String placeholder,
  required String keyPrefix,
  required VoidCallback onSearch,
}) => <Widget>[
  SizedBox(
    width: 280,
    child: DashTextBox(
      key: Key('$keyPrefix-search'),
      controller: controller,
      placeholder: placeholder,
      action: TextInputAction.search,
      deskLeading: AppIcons.search,
      onSubmitted: (_) => onSearch(),
    ),
  ),
  DeskButton(key: Key('$keyPrefix-search-go'), label: 'Search', height: AppDesk.field, onTap: onSearch),
];

/// The menu that narrows a table to one college: "All colleges" and one line per college, under the keys the phone's
/// chips have. Shows nothing until the colleges have been fetched.
class DeskCollegeMenu extends ConsumerWidget {
  const DeskCollegeMenu({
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

  /// False leaves out "All colleges" (the figures always show exactly one).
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
    String chosen = 'All colleges';
    for (final CollegeRow c in colleges) {
      if (c.id == selected) chosen = c.name;
    }
    return DeskMenuButton(
      key: Key('$keyPrefix-college-menu'),
      lead: 'College',
      label: chosen,
      height: AppDesk.field,
      items: <DeskMenuItem>[
        if (all)
          DeskMenuItem(
            key: Key('$keyPrefix-college-all'),
            label: 'All colleges',
            selected: selected == null,
            onTap: () => onChanged(null),
          ),
        for (final CollegeRow c in colleges)
          DeskMenuItem(
            key: Key('$keyPrefix-college-${c.id}'),
            label: c.name,
            selected: selected == c.id,
            onTap: () => onChanged(c.id),
          ),
      ],
    );
  }
}

/// What goes under a table's last row when the server cut its list short: the shared "Showing 50 of 213" line, or
/// nothing when every match is listed.
Widget? deskCapNote<T>(AdminList<T>? found, String keyPrefix) => found == null || found.hidden == 0
    ? null
    : DashCapNote(shown: found.rows.length, total: found.total, keyPrefix: keyPrefix);

/// A plain cell: one line of ink, cut with "…" and a tooltip when it does not fit.
Widget _plain(String words) => DeskClip(words, style: DeskClip.plain);

/// A number, set against its column's right edge by the column.
Widget _number(int n) => Text(countWords(n), style: DeskClip.plain);

// ─── Colleges, and a college's figures ────────────────────────────────────────────────────────────────────────────

class DeskCollegesPage extends ConsumerWidget {
  const DeskCollegesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AdminAnswer<List<CollegeRow>>? answer = ref.watch(adminCollegesProvider);
    final String? figuresOf = ref.watch(figuresCollegeProvider);
    final List<CollegeRow> colleges = answer?.valueOrNull ?? const <CollegeRow>[];
    return DeskPage(
      title: DashSection.colleges.label,
      sentence: "Every college on LCM, and one college's figures. Students see only their own college's listings.",
      actions: <Widget>[
        DeskButton(
          key: const Key('dash-colleges-add'),
          label: 'Add a college',
          icon: AppIcons.add,
          kind: DeskButtonKind.filled,
          colour: AppColors.brandBlue,
          onTap: () => unawaited(addCollege(context, ref)),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          KeyedSubtree(
            key: const Key('dash-colleges'),
            child: DeskTable<CollegeRow>(
              fill: false,
              rows: colleges,
              rowKey: (CollegeRow c) => Key('dash-college-${c.id}'),
              instead: deskInsteadOfRows<List<CollegeRow>>(
                answer,
                keyPrefix: 'dash-colleges',
                onRetry: () => unawaited(ref.read(adminCollegesProvider.notifier).load()),
                isEmpty: (List<CollegeRow> all) => all.isEmpty,
                emptyWords: collegesEmptyWords,
              ),
              columns: <DeskColumn<CollegeRow>>[
                DeskColumn<CollegeRow>(
                  label: 'College',
                  flex: 2,
                  // Its chip sits after the name while there is room, and under it in a narrow column.
                  cell: (_, CollegeRow c) =>
                      DeskTwoLines(first: c.name, second: null, after: <Widget>[if (c.isDemo) demoCollegeChip]),
                ),
                DeskColumn<CollegeRow>(
                  label: 'Email endings',
                  flex: 3,
                  cell: (_, CollegeRow c) =>
                      _plain(c.emailDomains.isEmpty ? collegeNoEndingWords : c.emailDomains.join(', ')),
                ),
                DeskColumn<CollegeRow>(
                  label: 'Students',
                  width: 80,
                  end: true,
                  cell: (_, CollegeRow c) => _number(c.students),
                ),
                DeskColumn<CollegeRow>(
                  label: 'Listings',
                  width: 80,
                  end: true,
                  cell: (_, CollegeRow c) => _number(c.listings),
                ),
                DeskColumn<CollegeRow>(
                  label: 'Figures',
                  width: 156,
                  end: true,
                  cell: (_, CollegeRow c) => collegeFiguresAction(ref, c, figuresOf: figuresOf).asButton(),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s24),
          const DeskFiguresPanel(canChoose: true),
        ],
      ),
    );
  }
}

/// The staff dashboard's second page: their own college's figures, with no way to choose another.
class DeskFiguresPage extends StatelessWidget {
  const DeskFiguresPage({super.key});

  @override
  Widget build(BuildContext context) => const DeskPage(
    title: 'College figures',
    sentence: 'How your college has been using LCM: the last two weeks day by day, or all the time counted.',
    child: DeskFiguresPanel(canChoose: false),
  );
}

/// One college's figures as a wide panel: its name (and, for a developer, the menu that chooses another college),
/// the six figures in columns, and the three daily charts side by side.
class DeskFiguresPanel extends ConsumerStatefulWidget {
  const DeskFiguresPanel({required this.canChoose, super.key});

  /// True for a developer, who may look at any college. College staff see their own, and get no chooser.
  final bool canChoose;

  @override
  ConsumerState<DeskFiguresPanel> createState() => _DeskFiguresPanelState();
}

class _DeskFiguresPanelState extends FiguresCore<DeskFiguresPanel> {
  @override
  bool get canChoose => widget.canChoose;

  @override
  Widget build(BuildContext context) {
    readAgainWhenItChanges();
    final String? chosen = ref.watch(figuresCollegeProvider);
    final CollegeSummary? s = answer?.valueOrNull;
    return KeyedSubtree(
      key: const Key('dash-figures'),
      child: s == null
          ? DeskPanel(title: 'College figures', children: rowsWhenLoaded('dash-figures', (_) => const <Widget>[]))
          : DeskPanel(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
              note: figuresNoteWords,
              dividers: false,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: AppSpace.s16, bottom: AppSpace.s8),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('COLLEGE FIGURES', style: AppType.kicker),
                            Text(s.collegeName, key: const Key('dash-figures-college'), style: AppType.title3),
                          ],
                        ),
                      ),
                      if (canChoose)
                        DeskCollegeMenu(
                          keyPrefix: 'dash-figures',
                          all: false,
                          selected: chosen ?? s.collegeId,
                          onChanged: (String? id) => ref.read(figuresCollegeProvider.notifier).choose(id),
                        ),
                    ],
                  ),
                ),
                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints box) =>
                      _FactColumns(columns: box.maxWidth >= 980 ? 3 : 2, facts: figuresFacts(s)),
                ),
                // The last 14 days day by day, or every day since counting started.
                Padding(
                  padding: const EdgeInsets.only(top: AppSpace.s20, bottom: AppSpace.s16),
                  child: DashChoice<ActivityPeriod>(
                    options: activityPeriods('dash-figures'),
                    selected: period,
                    onChanged: choosePeriod,
                  ),
                ),
                if (period == ActivityPeriod.allTime)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s16),
                    child: LifetimeCharts(
                      answer: lifetime,
                      keyPrefix: 'dash-figures-all',
                      onRetry: () => unawaited(readAllTime()),
                      onReset: onResetAllTime,
                    ),
                  )
                else if (s.daily.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s20),
                    child: DeskFiguresCharts(summary: s),
                  ),
              ],
            ),
    );
  }
}

/// Facts in [columns] columns, filled row by row, with a thin line between the rows of a column.
class _FactColumns extends StatelessWidget {
  const _FactColumns({required this.columns, required this.facts});

  final int columns;
  final List<Widget> facts;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      for (int column = 0; column < columns; column++) ...<Widget>[
        if (column > 0) const SizedBox(width: AppSpace.s40),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = column; i < facts.length; i += columns) ...<Widget>[
                if (i >= columns) const PanelDivider(),
                facts[i],
              ],
            ],
          ),
        ),
      ],
    ],
  );
}

/// The three daily charts of a college's figures, side by side, each under the key the phone's small chart has.
class DeskFiguresCharts extends StatelessWidget {
  const DeskFiguresCharts({required this.summary, this.keyPrefix, super.key});

  final CollegeSummary summary;

  /// Replaces the start of each chart's key ("dash-figures"), for a second place that shows the same charts.
  final String? keyPrefix;

  @override
  Widget build(BuildContext context) {
    final List<String> days = <String>[for (final DailyCount d in summary.daily) shortDay(d.day)];
    final List<({String title, Key key, List<int> values})> charts = figuresCharts(summary);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int i = 0; i < charts.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: AppSpace.s40),
          Expanded(
            child: DeskBarChart(
              key: keyPrefix == null
                  ? charts[i].key
                  : Key((charts[i].key as ValueKey<String>).value.replaceFirst('dash-figures', keyPrefix!)),
              title: charts[i].title,
              values: charts[i].values,
              dayLabels: days,
              summary: dashBarsSummary(charts[i].title, charts[i].values),
            ),
          ),
        ],
      ],
    );
  }
}

// ─── Students ─────────────────────────────────────────────────────────────────────────────────────────────────────

class DeskStudentsPage extends ConsumerStatefulWidget {
  const DeskStudentsPage({super.key});

  @override
  ConsumerState<DeskStudentsPage> createState() => _DeskStudentsPageState();
}

class _DeskStudentsPageState extends StudentsCore<DeskStudentsPage> {
  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    final AdminList<StudentRow>? found = answer?.valueOrNull;
    final List<StudentRow> students = found?.rows ?? const <StudentRow>[];
    return DeskPage(
      title: DashSection.students.label,
      sentence: 'Find a student, change a role, close an account, or delete one for good. $staffJoinByInvitationWords',
      scrolls: false,
      child: KeyedSubtree(
        key: const Key('dash-students'),
        child: DeskTable<StudentRow>(
          rows: students,
          rowKey: (StudentRow s) => Key('dash-student-${s.id}'),
          above: DeskToolbar(
            count: found == null ? null : listCountWords(students.length, found.total, 'student'),
            children: <Widget>[
              ...deskSearch(
                controller: query,
                placeholder: studentsSearchWords,
                keyPrefix: 'dash-students',
                onSearch: () => unawaited(reload()),
              ),
              DeskCollegeMenu(keyPrefix: 'dash-students', selected: collegeId, onChanged: chooseCollege),
            ],
          ),
          below: deskCapNote<StudentRow>(found, 'dash-students'),
          instead: deskInsteadOfRows<AdminList<StudentRow>>(
            answer,
            keyPrefix: 'dash-students',
            onRetry: () => unawaited(reload()),
            isEmpty: (AdminList<StudentRow> all) => all.rows.isEmpty,
            emptyWords: studentsEmptyWords,
          ),
          columns: <DeskColumn<StudentRow>>[
            DeskColumn<StudentRow>(
              label: 'Student',
              flex: 5,
              cell: (_, StudentRow s) =>
                  DeskTwoLines(first: s.username, second: s.email, after: chipsOf(s, withRole: false)),
            ),
            DeskColumn<StudentRow>(label: 'College', flex: 3, cell: (_, StudentRow s) => _plain(s.collegeName)),
            DeskColumn<StudentRow>(label: 'Role', width: 128, cell: (_, StudentRow s) => _role(s)),
            DeskColumn<StudentRow>(
              label: 'Listings',
              width: 64,
              end: true,
              cell: (_, StudentRow s) => _number(s.listings),
            ),
            DeskColumn<StudentRow>(
              label: 'Joined',
              width: 100,
              cell: (_, StudentRow s) => _plain(agoWords(s.createdAt, now)),
            ),
            DeskColumn<StudentRow>(
              label: 'Actions',
              width: 164,
              end: true,
              cell: (_, StudentRow s) =>
                  DeskRowActions(soft: <Widget>[closeOrReopen(s).asButton()], danger: deleteAction(s).asIconButton()),
            ),
          ],
        ),
      ),
    );
  }

  /// The role, as a small menu that changes it: one line for each role the student does not hold. A made-up seller
  /// of the demo college is offered no role, so theirs is plain words.
  Widget _role(StudentRow s) {
    final List<DashDo> roles = roleActions(s);
    if (roles.isEmpty) return _plain(s.role.label);
    // Moved left by the button's own inner margin, so its words start under the column's heading like the plain
    // words of a row with no menu.
    return Transform.translate(
      offset: const Offset(-(AppSpace.s12 - 2), 0),
      child: DeskMenuButton(
        key: Key('dash-student-role-menu-${s.id}'),
        label: s.role.label,
        semantics: 'Role of ${s.username}: ${s.role.label}. Change it',
        height: AppDesk.rowControl,
        maxWidth: 128,
        quiet: true,
        items: <DeskMenuItem>[
          for (final DashDo role in roles) DeskMenuItem(key: role.key, label: role.label, onTap: role.onTap),
        ],
      ),
    );
  }
}

// ─── Listings ─────────────────────────────────────────────────────────────────────────────────────────────────────

class DeskListingsPage extends ConsumerStatefulWidget {
  const DeskListingsPage({super.key});

  @override
  ConsumerState<DeskListingsPage> createState() => _DeskListingsPageState();
}

/// From this window width up, the three actions of an open auction's row stand side by side; below it "Cancel auction…"
/// goes under the other two and the Actions column stays narrow, so the college is read whole. (At 1200 the rail widens
/// and takes back most of the room, as on the Ratings page.)
const double _actionsSideBySideFrom = AppDesk.gutterRoomyFrom;

class _DeskListingsPageState extends ListingsCore<DeskListingsPage> {
  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    final AdminList<ListingRow>? found = answer?.valueOrNull;
    final List<ListingRow> listings = found?.rows ?? const <ListingRow>[];
    final bool sideBySide = MediaQuery.sizeOf(context).width >= _actionsSideBySideFrom;
    return DeskPage(
      title: DashSection.listings.label,
      sentence: 'Find a listing, take it off the board, put it back, or delete it for good.',
      scrolls: false,
      child: KeyedSubtree(
        key: const Key('dash-listings'),
        child: DeskTable<ListingRow>(
          rows: listings,
          rowKey: (ListingRow l) => Key('dash-listing-${l.id}'),
          above: DeskToolbar(
            count: found == null ? null : listCountWords(listings.length, found.total, 'listing'),
            children: <Widget>[
              ...deskSearch(
                controller: query,
                placeholder: listingsSearchWords,
                keyPrefix: 'dash-listings',
                onSearch: () => unawaited(reload()),
              ),
              DeskSegmented(
                segments: <DeskSegment>[
                  for (final ({bool? listed, String key, String label}) kind in ListingsCore.kinds)
                    DeskSegment(
                      key: Key(kind.key),
                      label: kind.label,
                      selected: listed == kind.listed,
                      onTap: () => show(kind.listed),
                    ),
                ],
              ),
              DeskCollegeMenu(keyPrefix: 'dash-listings', selected: collegeId, onChanged: chooseCollege),
            ],
          ),
          below: deskCapNote<ListingRow>(found, 'dash-listings'),
          instead: deskInsteadOfRows<AdminList<ListingRow>>(
            answer,
            keyPrefix: 'dash-listings',
            onRetry: () => unawaited(reload()),
            isEmpty: (AdminList<ListingRow> all) => all.rows.isEmpty,
            emptyWords: listingsEmptyWords,
          ),
          columns: <DeskColumn<ListingRow>>[
            DeskColumn<ListingRow>(
              label: 'Listing',
              flex: 5,
              cell: (_, ListingRow l) => DeskTwoLines(first: l.title, second: 'from ${l.sellerUsername}'),
            ),
            // A long college name takes a second line, which the row has room for beside the title and the seller.
            DeskColumn<ListingRow>(
              label: 'College',
              flex: 3,
              cell: (_, ListingRow l) => DeskClip(l.collegeName, style: DeskClip.plain, maxLines: 2),
            ),
            DeskColumn<ListingRow>(label: 'Price', width: 64, cell: (_, ListingRow l) => _plain(priceWords(l))),
            DeskColumn<ListingRow>(
              label: 'Chats',
              width: 48,
              end: true,
              cell: (_, ListingRow l) => _number(l.conversations),
            ),
            DeskColumn<ListingRow>(label: 'On the board', width: 96, cell: (_, ListingRow l) => chipOf(l)),
            DeskColumn<ListingRow>(
              label: 'Posted',
              width: 124,
              // When it was taken off the board goes under when it was posted, as on the phone's row.
              cell: (_, ListingRow l) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _plain(agoWords(l.createdAt, now)),
                  if (l.unlistedAt != null) DeskClip('unlisted ${agoWords(l.unlistedAt!, now)}', style: DeskClip.quiet),
                ],
              ),
            ),
            DeskColumn<ListingRow>(
              label: 'Actions',
              // Room for the row of an open auction: Unlist, "Cancel auction…" and the delete icon, or the first and
              // the last with "Cancel auction…" under them.
              width: sideBySide ? 248 : 132,
              end: true,
              cell: (_, ListingRow l) => _actions(l, sideBySide: sideBySide),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actions(ListingRow l, {required bool sideBySide}) {
    final Widget? soft = unlistOrPutBack(l)?.asButton();
    final Widget? cancel = cancelAuctionAction(l)?.asButton();
    final Widget delete = deleteAction(l).asIconButton();
    if (sideBySide || cancel == null) {
      return DeskRowActions(soft: <Widget>[?soft, ?cancel], softShares: const <int>[1, 2], danger: delete);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        DeskRowActions(soft: <Widget>[?soft], danger: delete),
        const SizedBox(height: AppSpace.s4),
        cancel,
      ],
    );
  }
}

// ─── Services ─────────────────────────────────────────────────────────────────────────────────────────────────────

class DeskServicesPage extends ConsumerStatefulWidget {
  const DeskServicesPage({super.key});

  @override
  ConsumerState<DeskServicesPage> createState() => _DeskServicesPageState();
}

class _DeskServicesPageState extends ServicesCore<DeskServicesPage> {
  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    final AdminList<ServiceRow>? found = answer?.valueOrNull;
    final List<ServiceRow> services = found?.rows ?? const <ServiceRow>[];
    return DeskPage(
      title: DashSection.services.label,
      sentence: 'Find a service, take it off the Service Hub, put it back, or delete it for good.',
      scrolls: false,
      child: KeyedSubtree(
        key: const Key('dash-services'),
        child: DeskTable<ServiceRow>(
          rows: services,
          rowKey: (ServiceRow s) => Key('dash-service-${s.id}'),
          above: DeskToolbar(
            count: found == null ? null : listCountWords(services.length, found.total, 'service'),
            children: <Widget>[
              ...deskSearch(
                controller: query,
                placeholder: servicesSearchWords,
                keyPrefix: 'dash-services',
                onSearch: () => unawaited(reload()),
              ),
              // Five kinds are too many for a row of segments beside the search, so they are a menu here. (The
              // phone's chips carry the same keys.)
              DeskMenuButton(
                key: const Key('dash-services-kind-menu'),
                lead: 'Status',
                label: ServicesCore.kinds.firstWhere((k) => k.value == state).label,
                height: AppDesk.field,
                items: <DeskMenuItem>[
                  for (final ({ServiceState? value, String key, String label}) kind in ServicesCore.kinds)
                    DeskMenuItem(
                      key: Key(kind.key),
                      label: kind.label,
                      selected: state == kind.value,
                      onTap: () => show(kind.value),
                    ),
                ],
              ),
              DeskCollegeMenu(keyPrefix: 'dash-services', selected: collegeId, onChanged: chooseCollege),
            ],
          ),
          below: deskCapNote<ServiceRow>(found, 'dash-services'),
          instead: deskInsteadOfRows<AdminList<ServiceRow>>(
            answer,
            keyPrefix: 'dash-services',
            onRetry: () => unawaited(reload()),
            isEmpty: (AdminList<ServiceRow> all) => all.rows.isEmpty,
            emptyWords: servicesEmptyWords,
          ),
          columns: <DeskColumn<ServiceRow>>[
            DeskColumn<ServiceRow>(
              label: 'Service',
              flex: 6,
              // A turned-down service says why under its name, whole: it is what its owner was told.
              cell: (_, ServiceRow s) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  DeskTwoLines(first: s.name, second: 'from ${s.ownerUsername}'),
                  if (ServicesCore.reasonWords(s) case final String reason?)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.s2),
                      child: Text(reason, key: Key('dash-service-reason-${s.id}'), style: AppType.footnote),
                    ),
                ],
              ),
            ),
            DeskColumn<ServiceRow>(label: 'Category', flex: 4, cell: (_, ServiceRow s) => _plain(s.categoryName)),
            DeskColumn<ServiceRow>(label: 'College', flex: 3, cell: (_, ServiceRow s) => _plain(s.collegeName)),
            DeskColumn<ServiceRow>(
              label: 'Chats',
              width: 48,
              end: true,
              cell: (_, ServiceRow s) => _number(s.conversations),
            ),
            DeskColumn<ServiceRow>(label: 'Status', width: 136, cell: (_, ServiceRow s) => chipOf(s)),
            DeskColumn<ServiceRow>(
              label: 'Sent',
              width: 132,
              // When it was taken down goes under when it was sent, as on the phone's row.
              cell: (_, ServiceRow s) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _plain(agoWords(s.createdAt, now)),
                  if (s.unlistedAt != null)
                    DeskClip('taken down ${agoWords(s.unlistedAt!, now)}', style: DeskClip.quiet),
                ],
              ),
            ),
            DeskColumn<ServiceRow>(
              label: 'Actions',
              width: 148,
              end: true,
              cell: (_, ServiceRow s) => DeskRowActions(
                soft: <Widget>[?takeDownOrPutBack(s)?.asButton()],
                danger: deleteAction(s).asIconButton(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Looking For posts ────────────────────────────────────────────────────────────────────────────────────────────

class DeskRequestsPage extends ConsumerStatefulWidget {
  const DeskRequestsPage({super.key});

  @override
  ConsumerState<DeskRequestsPage> createState() => _DeskRequestsPageState();
}

class _DeskRequestsPageState extends RequestsCore<DeskRequestsPage> {
  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    final AdminList<RequestRow>? found = answer?.valueOrNull;
    final List<RequestRow> posts = found?.rows ?? const <RequestRow>[];
    return DeskPage(
      title: DashSection.requests.label,
      sentence: 'Find a Looking For post, close it, or delete it for good.',
      scrolls: false,
      child: KeyedSubtree(
        key: const Key('dash-requests'),
        child: DeskTable<RequestRow>(
          rows: posts,
          rowKey: (RequestRow r) => Key('dash-request-${r.id}'),
          above: DeskToolbar(
            count: found == null ? null : listCountWords(posts.length, found.total, 'post'),
            children: <Widget>[
              ...deskSearch(
                controller: query,
                placeholder: listingsSearchWords,
                keyPrefix: 'dash-requests',
                onSearch: () => unawaited(reload()),
              ),
              DashChoice<RequestState?>(options: RequestsCore.kinds, selected: state, onChanged: show),
              DeskCollegeMenu(keyPrefix: 'dash-requests', selected: collegeId, onChanged: chooseCollege),
            ],
          ),
          below: deskCapNote<RequestRow>(found, 'dash-requests'),
          instead: deskInsteadOfRows<AdminList<RequestRow>>(
            answer,
            keyPrefix: 'dash-requests',
            onRetry: () => unawaited(reload()),
            isEmpty: (AdminList<RequestRow> all) => all.rows.isEmpty,
            emptyWords: requestsEmptyWords,
          ),
          columns: <DeskColumn<RequestRow>>[
            DeskColumn<RequestRow>(
              label: 'Post',
              flex: 7,
              // Its category goes under the title with who posted it, so the title keeps the room it needs.
              cell: (_, RequestRow r) =>
                  DeskTwoLines(first: r.title, second: '${r.categoryName} · from ${r.requesterUsername}'),
            ),
            DeskColumn<RequestRow>(label: 'College', flex: 3, cell: (_, RequestRow r) => _plain(r.collegeName)),
            DeskColumn<RequestRow>(
              label: 'Budget',
              width: 112,
              cell: (_, RequestRow r) => _plain(RequestsCore.budgetWords(r)),
            ),
            DeskColumn<RequestRow>(label: 'Offers', width: 52, end: true, cell: (_, RequestRow r) => _number(r.claims)),
            DeskColumn<RequestRow>(
              label: 'Chats',
              width: 48,
              end: true,
              cell: (_, RequestRow r) => _number(r.conversations),
            ),
            DeskColumn<RequestRow>(label: 'Status', width: 76, cell: (_, RequestRow r) => chipOf(r)),
            DeskColumn<RequestRow>(
              label: 'On the board',
              width: 132,
              // When it leaves the board (or left it) goes under when it was posted, as on the phone's row.
              cell: (_, RequestRow r) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _plain('posted ${agoWords(r.createdAt, now)}'),
                  if (RequestsCore.boardWords(r, now, short: true) case final String board?)
                    DeskClip(board, style: DeskClip.quiet),
                ],
              ),
            ),
            DeskColumn<RequestRow>(
              label: 'Actions',
              width: 112,
              end: true,
              cell: (_, RequestRow r) =>
                  DeskRowActions(soft: <Widget>[?closeAction(r)?.asButton()], danger: deleteAction(r).asIconButton()),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── The service review queue ─────────────────────────────────────────────────────────────────────────────────────

class DeskReviewPage extends ConsumerStatefulWidget {
  const DeskReviewPage({super.key});

  @override
  ConsumerState<DeskReviewPage> createState() => _DeskReviewPageState();
}

class _DeskReviewPageState extends ReviewCore<DeskReviewPage> {
  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    final AdminList<ReviewService>? found = answer?.valueOrNull;
    final List<ReviewService> queue = found?.rows ?? const <ReviewService>[];
    return DeskPage(
      title: DashSection.review.label,
      sentence: 'Services waiting for review. $reviewNoteWords',
      scrolls: false,
      child: KeyedSubtree(
        key: const Key('dash-review'),
        child: DeskTable<ReviewService>(
          // A service's description runs to several lines, so each row's cells start at its top.
          top: true,
          rows: queue,
          rowKey: (ReviewService s) => Key('dash-review-${s.id}'),
          below: deskCapNote<ReviewService>(found, 'dash-review'),
          instead: deskInsteadOfRows<AdminList<ReviewService>>(
            answer,
            keyPrefix: 'dash-review',
            onRetry: () => unawaited(reload()),
            isEmpty: (AdminList<ReviewService> all) => all.rows.isEmpty,
            emptyWords: reviewEmptyWords,
          ),
          columns: <DeskColumn<ReviewService>>[
            DeskColumn<ReviewService>(
              label: 'Service',
              flex: 5,
              // The description is what the reviewer decides on, so it is shown whole, on as many lines as it needs.
              cell: (_, ReviewService s) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(s.name, style: DeskClip.strong),
                  const SizedBox(height: AppSpace.s2),
                  Text(s.description, style: AppType.footnote),
                  // Its price, hours, area and contact note, when its owner gave them.
                  ReviewDetails(s),
                ],
              ),
            ),
            DeskColumn<ReviewService>(
              label: 'Category',
              width: 132,
              cell: (_, ReviewService s) => _plain(s.categoryName),
            ),
            DeskColumn<ReviewService>(label: 'College', flex: 2, cell: (_, ReviewService s) => _plain(s.collegeName)),
            DeskColumn<ReviewService>(
              label: 'From',
              width: 140,
              cell: (_, ReviewService s) =>
                  DeskTwoLines(first: s.ownerUsername, second: 'sent ${agoWords(s.createdAt, now)}'),
            ),
            DeskColumn<ReviewService>(
              label: 'Decide',
              width: 216,
              end: true,
              cell: (_, ReviewService s) =>
                  DeskRowActions(soft: <Widget>[approveAction(s).asButton()], danger: turnDownAction(s).asButton()),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Sign-ins ─────────────────────────────────────────────────────────────────────────────────────────────────────

class DeskLoginsPage extends ConsumerStatefulWidget {
  const DeskLoginsPage({super.key});

  @override
  ConsumerState<DeskLoginsPage> createState() => _DeskLoginsPageState();
}

class _DeskLoginsPageState extends LoginsCore<DeskLoginsPage> {
  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    readAgainWhenItChanges();
    final LoginsList? list = answer?.valueOrNull;
    final List<LoginRow> logins = list?.logins ?? const <LoginRow>[];
    return DeskPage(
      title: DashSection.logins.label,
      sentence: loginsNoteWords,
      scrolls: false,
      child: KeyedSubtree(
        key: const Key('dash-logins'),
        child: DeskTable<LoginRow>(
          rows: logins,
          rowKey: (LoginRow l) => Key('dash-login-${l.id}'),
          above: DeskToolbar(
            count: list == null || !list.configured
                ? null
                : listCountWords(logins.length, list.total ?? logins.length, 'sign-in'),
            children: deskSearch(
              controller: query,
              placeholder: studentsSearchWords,
              keyPrefix: 'dash-logins',
              onSearch: () => unawaited(reload()),
            ),
          ),
          // Keycloak's own count, when it gave one and it is more than the rows it sent.
          below: list == null || list.hidden == 0
              ? null
              : DashCapNote(shown: logins.length, total: list.total!, keyPrefix: 'dash-logins'),
          // A server that cannot list sign-ins says so calmly, in place of the rows.
          instead: list != null && !list.configured
              ? const DashQuiet(loginsUnconfiguredWords, key: Key('dash-logins-unconfigured'))
              : deskInsteadOfRows<LoginsList>(
                  answer,
                  keyPrefix: 'dash-logins',
                  onRetry: () => unawaited(reload()),
                  isEmpty: (LoginsList all) => all.logins.isEmpty,
                  emptyWords: loginsEmptyWords,
                ),
          columns: <DeskColumn<LoginRow>>[
            DeskColumn<LoginRow>(
              label: 'Sign-in',
              cell: (_, LoginRow l) => DeskTwoLines(first: l.username, second: l.email),
            ),
            DeskColumn<LoginRow>(
              label: 'Email',
              width: 156,
              cell: (_, LoginRow l) => l.emailVerified ? _plain('Confirmed') : LoginsCore.emailNotConfirmedChip,
            ),
            DeskColumn<LoginRow>(label: 'LCM profile', width: 148, cell: (_, LoginRow l) => profileChip(l)),
            DeskColumn<LoginRow>(
              label: 'Signed up',
              width: 104,
              cell: (_, LoginRow l) => _plain(l.createdAt == null ? '' : agoWords(l.createdAt!, now)),
            ),
            DeskColumn<LoginRow>(
              label: 'Actions',
              width: 148,
              end: true,
              cell: (_, LoginRow l) => DeskRowActions(
                soft: <Widget>[if (resendAction(l) case final DashDo resend?) resend.asButton()],
                danger: removeAction(l)?.asIconButton(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
