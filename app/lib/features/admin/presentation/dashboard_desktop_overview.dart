// The desktop layout's OVERVIEW: the page a developer lands on. One screen that says how LCM is doing, with a way
// into each section.
//
//   - a row of stat tiles: the server and its build, the database, email, the alarms, the review queue, students
//     and listings. Each tile opens the section it is about;
//   - the developer's own college's three daily charts, side by side, for the last 14 days or all time;
//   - every real college's activity added together, for all the time counted;
//   - the newest lines of the activity log.
//
// THE OVERVIEW SHOWS NOTHING OF ITS OWN. Every number on it is one the other sections already show, read with the
// same calls those sections make (the health reading, the one AWS reading, the college list, a college's figures
// and its all-time activity, the review queue, the newest page of the log), and the all-time activity of every
// real college added together, which the phone shows as a card under Colleges.
//
// AND IT NEVER READS WHAT THE PHONE WAITS FOR A TAP TO READ. Above all not this month's AWS cost: AWS bills a cent
// for each fresh reading, so that stays on the AWS page behind its own button, and nothing here goes near it.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/error_line.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';
import 'dashboard_activity.dart';
import 'dashboard_demo_log.dart';
import 'dashboard_desktop.dart';
import 'dashboard_desktop_log.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'dashboard_desktop_records.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import 'dashboard_parts.dart';
import 'dashboard_records.dart';
import 'dashboard_system.dart';

/// How many lines of the activity log the Overview shows.
const int deskOverviewLogLines = 6;

class DeskOverviewPage extends ConsumerStatefulWidget {
  const DeskOverviewPage({
    required this.awsOff,
    required this.waiting,
    required this.onOpen,
    required this.onReadWaiting,
    super.key,
  });

  /// True on a server with no AWS settings: one tile then says so in place of the three AWS tiles.
  final bool awsOff;

  /// The services waiting for review, as the desktop layout last read them (it shows their number in the rail too).
  final AdminAnswer<AdminList<ReviewService>>? waiting;

  /// Opens a section's page.
  final ValueChanged<DeskSection> onOpen;

  /// Reads the review queue again, for "Refresh".
  final VoidCallback onReadWaiting;

  @override
  ConsumerState<DeskOverviewPage> createState() => _DeskOverviewPageState();
}

class _DeskOverviewPageState extends ConsumerState<DeskOverviewPage> {
  /// Goes up by one at each "Refresh": the parts that fetch for themselves read again when it changes.
  int _refreshes = 0;

  /// Reads again everything the Overview shows. The same calls as when it opened: nothing more.
  void _refresh() {
    setState(() => _refreshes += 1);
    widget.onReadWaiting();
    unawaited(ref.read(adminCollegesProvider.notifier).load());
    unawaited(ref.read(cloudOverviewProvider.notifier).load(refresh: true));
  }

  DeskTile _tile({
    required String name,
    required String label,
    required IconData icon,
    required DeskSection opens,
    String value = '',
    String? detail,
    bool bad = false,
    Widget? child,
  }) => DeskTile(
    key: Key('dash-overview-$name'),
    label: label,
    icon: icon,
    value: value,
    detail: detail,
    bad: bad,
    opens: opens.label,
    onOpen: () => widget.onOpen(opens),
    child: child,
  );

  /// The three AWS tiles, or the one that says this server has no AWS settings.
  List<Widget> _awsTiles() {
    if (widget.awsOff) {
      return <Widget>[
        _tile(
          name: 'aws-off',
          label: 'AWS',
          icon: AppIcons.server,
          opens: DeskSection.aws,
          child: Text(cloudNotConfiguredWords, style: AppType.footnote),
        ),
      ];
    }
    final AdminAnswer<CloudOverview>? cloud = ref.watch(cloudOverviewProvider);
    final CloudOverview? read = cloud?.valueOrNull;
    // While the reading is on its way, or when all of it failed: the same on each of the three.
    final Widget? instead = switch (cloud) {
      null => const DashLoading(),
      AdminRefused<CloudOverview>(:final AdminProblem problem) => ErrorLine(problem.sentence),
      AdminGot<CloudOverview>() => null,
    };
    // One part could not be read: its own sentence, as on its card.
    Widget missing(String? why) => why == null ? Text(cloudNoReadingWords, style: AppType.footnote) : ErrorLine(why);

    final DatabasePower? db = read?.database;
    final EmailStatus? email = read?.email;
    final List<CloudAlarm>? alarms = read?.alarms;
    final int inAlarm = alarms?.where((CloudAlarm a) => a.state == 'ALARM').length ?? 0;
    return <Widget>[
      _tile(
        name: 'database',
        label: 'Database',
        icon: AppIcons.server,
        opens: DeskSection.aws,
        value: db == null ? '' : statusChipWords(db.status),
        bad: db != null && toneForDatabase(db.status) == DashTone.bad,
        detail: db == null ? null : (databaseStorageWords(db) ?? db.instanceId),
        child: instead ?? (db == null ? missing(read?.databaseError) : null),
      ),
      _tile(
        name: 'email',
        label: 'Email',
        icon: AppIcons.email,
        opens: DeskSection.aws,
        value: email == null ? '' : '${numberWords(email.sentLast24Hours)} of ${numberWords(email.max24HourSend)}',
        bad: email != null && !email.sendingEnabled,
        detail: email == null
            ? null
            : (email.sendingEnabled ? 'sent in the last 24 hours' : 'sent in the last 24 hours. Sending is off'),
        child: instead ?? (email == null ? missing(read?.emailError) : null),
      ),
      _tile(
        name: 'alarms',
        label: 'Alarms',
        icon: AppIcons.notifications,
        opens: DeskSection.aws,
        value: inAlarm == 0 ? 'None in alarm' : '$inAlarm in alarm',
        bad: inAlarm > 0,
        detail: alarms == null
            ? null
            : (alarms.isEmpty ? 'No alarms are set up.' : 'of ${plural(alarms.length, 'alarm')}'),
        child: instead ?? (alarms == null ? missing(read?.alarmsError) : null),
      ),
    ];
  }

  Widget _reviewTile() {
    final AdminAnswer<AdminList<ReviewService>>? waiting = widget.waiting;
    final int count = waiting?.valueOrNull?.total ?? 0;
    return _tile(
      name: 'review',
      label: 'Review queue',
      icon: AppIcons.reviewQueue,
      opens: DeskSection.review,
      value: count == 0 ? 'None waiting' : '$count waiting',
      detail: count == 0 ? reviewEmptyWords : (count == 1 ? 'service to review' : 'services to review'),
      child: switch (waiting) {
        null => const DashLoading(),
        AdminRefused<AdminList<ReviewService>>(:final AdminProblem problem) => ErrorLine(problem.sentence),
        AdminGot<AdminList<ReviewService>>() => null,
      },
    );
  }

  Widget _recordsTile() {
    final AdminAnswer<List<CollegeRow>>? answer = ref.watch(adminCollegesProvider);
    final List<CollegeRow> colleges = answer?.valueOrNull ?? const <CollegeRow>[];
    final int students = colleges.fold<int>(0, (int sum, CollegeRow c) => sum + c.students);
    final int listings = colleges.fold<int>(0, (int sum, CollegeRow c) => sum + c.listings);
    return _tile(
      name: 'records',
      label: 'Records',
      icon: AppIcons.team,
      opens: DeskSection.colleges,
      value: plural(students, 'student'),
      detail: '${plural(listings, 'listing')} in ${plural(colleges.length, 'college')}',
      child: switch (answer) {
        null => const DashLoading(),
        AdminRefused<List<CollegeRow>>(:final AdminProblem problem) => ErrorLine(problem.sentence),
        AdminGot<List<CollegeRow>>() => null,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> tiles = <Widget>[
      _ServerTile(refreshes: _refreshes, onOpen: () => widget.onOpen(DeskSection.health)),
      ..._awsTiles(),
      _reviewTile(),
      _recordsTile(),
    ];
    return DeskPage(
      title: 'Overview',
      sentence: 'How LCM is doing right now. Each tile opens its section.',
      actions: <Widget>[
        DeskButton(key: const Key('dash-overview-refresh'), label: 'Refresh', icon: AppIcons.retry, onTap: _refresh),
      ],
      child: Column(
        key: const Key('dash-overview'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LayoutBuilder(
            // All the tiles in one row where there is room for six; two rows in a narrower window.
            builder: (BuildContext context, BoxConstraints box) =>
                DeskGrid(columns: box.maxWidth >= 1040 ? tiles.length : (tiles.length + 1) ~/ 2, children: tiles),
          ),
          const SizedBox(height: AppSpace.s24),
          _OverviewFigures(refreshes: _refreshes, onChoose: () => widget.onOpen(DeskSection.colleges)),
          const SizedBox(height: AppSpace.s24),
          _OverviewAllColleges(refreshes: _refreshes),
          const SizedBox(height: AppSpace.s24),
          _OverviewLog(refreshes: _refreshes, onOpen: () => widget.onOpen(DeskSection.log)),
        ],
      ),
    );
  }
}

/// The server and its build: read with Health's own call, shown as one tile.
class _ServerTile extends ConsumerStatefulWidget {
  const _ServerTile({required this.refreshes, required this.onOpen});

  final int refreshes;
  final VoidCallback onOpen;

  @override
  ConsumerState<_ServerTile> createState() => _ServerTileState();
}

class _ServerTileState extends HealthCore<_ServerTile> {
  @override
  void didUpdateWidget(_ServerTile old) {
    super.didUpdateWidget(old);
    if (old.refreshes != widget.refreshes) unawaited(reload());
  }

  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    final SystemHealth? h = answer?.valueOrNull;
    return DeskTile(
      key: const Key('dash-overview-server'),
      label: 'Server',
      icon: AppIcons.health,
      value: h == null ? '' : freshnessWords(buildFreshness(h)),
      detail: h == null ? null : 'Server started ${agoWords(h.serverStartedAt, now)}',
      opens: DeskSection.health.label,
      onOpen: widget.onOpen,
      child: switch (answer) {
        null => const DashLoading(),
        AdminRefused<SystemHealth>(:final AdminProblem problem) => ErrorLine(problem.sentence),
        AdminGot<SystemHealth>() => null,
      },
    );
  }
}

/// The three daily charts of the college whose figures are showing (the developer's own, until another is chosen on
/// the Colleges page): read with the figures' own call.
class _OverviewFigures extends ConsumerStatefulWidget {
  const _OverviewFigures({required this.refreshes, required this.onChoose});

  final int refreshes;
  final VoidCallback onChoose;

  @override
  ConsumerState<_OverviewFigures> createState() => _OverviewFiguresState();
}

class _OverviewFiguresState extends FiguresCore<_OverviewFigures> {
  @override
  bool get canChoose => true;

  @override
  void didUpdateWidget(_OverviewFigures old) {
    super.didUpdateWidget(old);
    if (old.refreshes != widget.refreshes) unawaited(reload());
  }

  @override
  Widget build(BuildContext context) {
    readAgainWhenItChanges();
    final CollegeSummary? s = answer?.valueOrNull;
    return DeskPanel(
      key: const Key('dash-overview-figures'),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
      dividers: false,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpace.s56),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    period == ActivityPeriod.allTime
                        ? (s == null ? 'All time' : '${s.collegeName}, all time')
                        : (s == null
                              ? 'The last 14 days'
                              : '${s.collegeName}, the last ${plural(s.daily.length, 'day')}'),
                    key: const Key('dash-overview-figures-title'),
                    style: AppType.subheadStrong,
                  ),
                ),
              ),
              DashChoice<ActivityPeriod>(
                options: activityPeriods('dash-overview'),
                selected: period,
                onChanged: choosePeriod,
              ),
              const SizedBox(width: AppSpace.s8),
              DeskButton(
                key: const Key('dash-overview-open-colleges'),
                label: 'Colleges and figures',
                kind: DeskButtonKind.plain,
                height: AppDesk.rowControl,
                onTap: widget.onChoose,
              ),
            ],
          ),
        ),
        if (s == null)
          ...rowsWhenLoaded('dash-overview-figures', (_) => const <Widget>[])
        else if (period == ActivityPeriod.allTime)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s4, bottom: AppSpace.s16),
            child: LifetimeCharts(
              answer: lifetime,
              keyPrefix: 'dash-overview-all',
              onRetry: () => unawaited(readAllTime()),
              onReset: onResetAllTime,
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s4, bottom: AppSpace.s20),
            child: DeskFiguresCharts(summary: s, keyPrefix: 'dash-overview'),
          ),
      ],
    );
  }
}

/// Every real college's activity added together, for all the time counted: the chart no single college's figures
/// show. (On a phone it is a card under Colleges: dashboard_activity.dart, AllCollegesCard.)
class _OverviewAllColleges extends ConsumerStatefulWidget {
  const _OverviewAllColleges({required this.refreshes});

  final int refreshes;

  @override
  ConsumerState<_OverviewAllColleges> createState() => _OverviewAllCollegesState();
}

class _OverviewAllCollegesState extends AllCollegesCore<_OverviewAllColleges> {
  @override
  void didUpdateWidget(_OverviewAllColleges old) {
    super.didUpdateWidget(old);
    if (old.refreshes != widget.refreshes) unawaited(read());
  }

  @override
  Widget build(BuildContext context) {
    readAgainWhenItChanges();
    return DeskPanel(
      key: const Key('dash-overview-all-colleges'),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
      dividers: false,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpace.s56),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(header: true, child: Text(allCollegesTitleWords, style: AppType.subheadStrong)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.s4, bottom: AppSpace.s16),
          child: charts('dash-overall'),
        ),
      ],
    );
  }
}

/// The newest lines of the activity log: read with the log's own call (its newest page), cut to the first few.
class _OverviewLog extends ConsumerStatefulWidget {
  const _OverviewLog({required this.refreshes, required this.onOpen});

  final int refreshes;
  final VoidCallback onOpen;

  @override
  ConsumerState<_OverviewLog> createState() => _OverviewLogState();
}

class _OverviewLogState extends ActivityLogCore<_OverviewLog> {
  @override
  void didUpdateWidget(_OverviewLog old) {
    super.didUpdateWidget(old);
    if (old.refreshes != widget.refreshes) unawaited(reload());
  }

  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    readAgainWhenItChanges();
    final List<AuditEntry> newest = answer?.valueOrNull ?? const <AuditEntry>[];
    return DeskTable<AuditEntry>(
      key: const Key('dash-overview-log'),
      fill: false,
      top: true,
      rows: newest.take(deskOverviewLogLines).toList(),
      rowKey: (AuditEntry e) => Key('dash-overview-log-${e.id}'),
      columns: deskLogColumns(now),
      above: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpace.s56),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Semantics(header: true, child: Text('Newest activity', style: AppType.subheadStrong)),
              ),
              DeskButton(
                key: const Key('dash-overview-open-log'),
                label: 'Open the activity log',
                kind: DeskButtonKind.plain,
                height: AppDesk.rowControl,
                onTap: widget.onOpen,
              ),
            ],
          ),
        ),
      ),
      instead: deskInsteadOfRows<List<AuditEntry>>(
        answer,
        keyPrefix: 'dash-overview-log',
        onRetry: () => unawaited(reload()),
        isEmpty: (List<AuditEntry> all) => all.isEmpty,
        emptyWords: logEmptyWords,
      ),
    );
  }
}
