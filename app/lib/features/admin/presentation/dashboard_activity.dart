// The ALL-TIME activity chart: sign-ups, listings and messages for every day since the server started counting,
// beside the 14-day chart wherever that one is shown (a college's figures for staff and developers, the developer's
// Overview). A two-way switch, "14 days | All time", chooses between them.
//
// The grouping into days, weeks or months, the switch, the caption words and the drawing of the charts are the
// dashboards' shared ones (core/widgets/dashboard/dashboard_all_time.dart, which a student's business dashboard uses
// too); this file adds what is the staff and developer dashboards' own: what is counted, the reading and the reset.
// It hands the shared names on, so a file that imports this one keeps finding them here.
//
// The server keeps these counts even when the rows themselves are deleted later. A developer can EMPTY the chart
// ("Reset…"): it asks for the words "reset activity" typed and a fresh sign-in, empties the chart for every college
// and starts counting again from now. Nothing else is touched.
//
// ONE CORE, TWO LAYOUTS. The reading and the reset are written once here; [LifetimeCharts] draws them for a phone
// (three small charts one under the other) or for the desktop layout (three larger ones side by side).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_all_time.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/haptics.dart';
import '../data/admin_api.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';
import 'dashboard_parts.dart';
import 'dashboard_sheets.dart';

export '../../../core/widgets/dashboard/dashboard_all_time.dart'
    show
        ActivityGrain,
        ActivityPeriod,
        activityDaysByDay,
        activityDaysByWeek,
        activityPeriods,
        lifetimeBarsSummary,
        lifetimeCaptionWords,
        lifetimeEmptyWords;

/// One bar: a day, a week or a month, with what was counted in it.
@immutable
class ActivityBar {
  const ActivityBar({required this.label, required this.signUps, required this.listings, required this.messages});

  /// "28 Nov" for a day, "Week of 23 Nov" for a week, "Nov 2026" for a month.
  final String label;
  final int signUps;
  final int listings;
  final int messages;
}

/// [days] grouped into bars the shared way ([groupDays]): by day up to [activityDaysByDay] days, by week up to
/// [activityDaysByWeek], by month beyond.
({ActivityGrain grain, List<ActivityBar> bars}) groupActivity(List<DailyCount> days) {
  final ({ActivityGrain grain, List<GroupedBar> bars}) grouped = groupDays<DailyCount>(
    days,
    dayOf: (DailyCount d) => d.day,
    countsOf: (DailyCount d) => <int>[d.signUps, d.listings, d.messages],
  );
  return (
    grain: grouped.grain,
    bars: <ActivityBar>[
      for (final GroupedBar b in grouped.bars)
        ActivityBar(label: b.label, signUps: b.sums[0], listings: b.sums[1], messages: b.sums[2]),
    ],
  );
}

/// The three totals as one line: "181 sign-ups, 310 listings and 2,410 messages in all."
String lifetimeTotalsWords(LifetimeActivity a) => inAllTotalsWords(<String>[
  plural(a.signUps, 'sign-up'),
  plural(a.listings, 'listing'),
  plural(a.messages, 'message'),
]);

/// The one sentence the reset's question carries.
const String lifetimeResetWords =
    'This empties the all-time chart for every college and starts counting again from now. Nothing else is touched.';

/// Asks before emptying the all-time chart, with the words typed and the fresh sign-in the server wants. Completes
/// with true once it was emptied.
Future<bool> resetLifetime(BuildContext context, WidgetRef ref) async {
  playHaptic(ref, Haptic.selection);
  final bool? done = await showDashActionSheet<bool>(
    context,
    keyPrefix: 'dash-reset-activity',
    title: 'Reset the all-time chart?',
    lines: const <String>[lifetimeResetWords],
    typeThis: resetActivityWord,
    typeWhat: 'these words',
    typeIgnoresCase: true,
    confirmLabel: 'Reset the chart',
    permanent: true,
    emailsDevelopers: true,
    onConfirm: (String typed, String _) async =>
        answerOf(await ref.read(adminApiProvider).resetLifetimeActivity(typed)),
  );
  if (done != true || !context.mounted) return false;
  dashToast(context, ref, problem: null, done: 'The all-time chart is empty. Counting starts again now.');
  ref.read(dashChangesProvider.notifier).note();
  return true;
}

/// The three all-time charts, their caption and, for a developer, "Reset…": drawn for whichever layout it is in.
///
/// [answer] is the reading (null while it is on its way). [keyPrefix] starts every key ("dash-figures-all" gives
/// `dash-figures-all-signups`, `-listings`, `-messages`, `-caption`, `-totals` and `-reset`). [onReset] null leaves
/// "Reset…" out (college staff).
class LifetimeCharts extends StatelessWidget {
  const LifetimeCharts({required this.answer, required this.keyPrefix, required this.onRetry, this.onReset, super.key});

  final AdminAnswer<LifetimeActivity>? answer;
  final String keyPrefix;
  final VoidCallback onRetry;
  final VoidCallback? onReset;

  /// The quiet action that empties the chart. Described once; each layout draws it.
  DashDo? get _reset => onReset == null
      ? null
      : DashDo(
          key: Key('$keyPrefix-reset'),
          label: 'Reset…',
          semantics: 'Reset the all-time chart',
          colour: AppColors.inkSecondary,
          onTap: onReset,
        );

  @override
  Widget build(BuildContext context) {
    final AdminAnswer<LifetimeActivity>? answer = this.answer;
    switch (answer) {
      case null:
        return DashLoading(key: Key('$keyPrefix-loading'));
      case AdminRefused<LifetimeActivity>(:final AdminProblem problem):
        return DashProblem(problem, keyPrefix: keyPrefix, onRetry: onRetry);
      case AdminGot<LifetimeActivity>(value: final LifetimeActivity a):
        final DateTime? since = a.countingSince;
        if (since == null || a.days.isEmpty) return DashQuiet(lifetimeEmptyWords, key: Key('$keyPrefix-empty'));
        final ({ActivityGrain grain, List<ActivityBar> bars}) grouped = groupActivity(a.days);
        return DashAllTimeCharts(
          keyPrefix: keyPrefix,
          since: since,
          grain: grouped.grain,
          labels: <String>[for (final ActivityBar b in grouped.bars) b.label],
          charts: <AllTimeSeries>[
            (
              title: 'New sign-ups',
              name: 'signups',
              values: <int>[for (final ActivityBar b in grouped.bars) b.signUps],
            ),
            (
              title: 'New listings',
              name: 'listings',
              values: <int>[for (final ActivityBar b in grouped.bars) b.listings],
            ),
            (
              title: 'New messages',
              name: 'messages',
              values: <int>[for (final ActivityBar b in grouped.bars) b.messages],
            ),
          ],
          totals: lifetimeTotalsWords(a),
          action: _reset,
        );
    }
  }
}

/// Reads the all-time activity for a State that shows it: keeps the last answer, drops one that arrives after
/// another college was asked for, and empties the chart on "Reset…".
mixin LifetimeReader<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  /// The last reading; null while one is on its way (or before the first was asked for).
  AdminAnswer<LifetimeActivity>? lifetime;

  /// Goes up with every reading asked for, so an answer to an earlier question is told from the newest.
  int _asked = 0;

  /// Reads the chart of [collegeId] (null: the viewer's own college for staff, every real college for a developer).
  /// [fresh] shows "loading" meanwhile, for when the college changed and the old chart would be the wrong one.
  Future<void> readLifetime({required String? collegeId, bool fresh = false}) async {
    final int mine = ++_asked;
    if (fresh && lifetime != null) setState(() => lifetime = null);
    final AdminAnswer<LifetimeActivity> next = await ref.read(adminApiProvider).lifetimeActivity(collegeId: collegeId);
    if (mounted && mine == _asked) setState(() => lifetime = next);
  }
}

/// The words above the chart of every college together.
const String allCollegesTitleWords = 'All colleges together, all time';

/// What both layouts of "every real college together, all time" share: the reading (asked for with no college
/// named, which only a developer may do), reading it again when something on the dashboard changed, and the reset.
/// The test-data college is never part of it.
abstract class AllCollegesCore<W extends ConsumerStatefulWidget> extends ConsumerState<W> with LifetimeReader<W> {
  Future<void> read() => readLifetime(collegeId: null);

  @override
  void initState() {
    super.initState();
    unawaited(read());
  }

  /// Call from build: anything changed on the dashboard may move today's counts, and a reset (from here or from a
  /// college's own chart) empties this chart too.
  void readAgainWhenItChanges() => ref.listen<int>(dashChangesProvider, (_, _) => unawaited(read()));

  /// The three charts with their caption and "Reset…", under [keyPrefix].
  Widget charts(String keyPrefix) => LifetimeCharts(
    answer: lifetime,
    keyPrefix: keyPrefix,
    onRetry: () => unawaited(read()),
    onReset: () => unawaited(resetLifetime(context, ref)),
  );
}

/// The phone's card of it, under a developer's Colleges. (The desktop layout shows the same chart on its Overview.)
class AllCollegesCard extends ConsumerStatefulWidget {
  const AllCollegesCard({super.key});

  @override
  ConsumerState<AllCollegesCard> createState() => _AllCollegesCardState();
}

class _AllCollegesCardState extends AllCollegesCore<AllCollegesCard> {
  @override
  Widget build(BuildContext context) {
    readAgainWhenItChanges();
    return DashCard(
      key: const Key('dash-overall'),
      label: 'All colleges, all time',
      note: 'Every real college added together. The test-data college is never counted.',
      children: <Widget>[charts('dash-overall')],
    );
  }
}
