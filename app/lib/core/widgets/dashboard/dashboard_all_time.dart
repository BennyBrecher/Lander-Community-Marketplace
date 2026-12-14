// The ALL-TIME charts every dashboard shares: the two-way switch "14 days | All time", how a long run of days is
// grouped into bars, the words under the charts, and the charts themselves in both layouts.
//
// A chart of five months has too many days for one bar each, so the days are GROUPED: one bar a day up to 60 days,
// one a week up to two years, one a month beyond that ([groupDays]). Under the charts: the day counting started, how
// the bars are grouped, and the totals.
//
// The staff and developer dashboards (features/admin: sign-ups, listings and messages) and a student's business
// dashboard (features/businesses: views, bookmarks and chats) both draw with it. It knows days and numbers, never
// what was counted, so it imports no feature (app/test/data_boundary_test.dart).
import 'package:flutter/widgets.dart';

import '../../theme/app_tokens.dart';
import '../../util/words.dart';
import 'dashboard_desktop_parts.dart';
import 'dashboard_layout.dart';
import 'dashboard_parts.dart';

/// Which stretch of time the charts show.
enum ActivityPeriod { twoWeeks, allTime }

/// The two choices of the switch, with the key and the words each has in both layouts. [keyPrefix] starts the keys:
/// "dash-figures" gives `dash-figures-period-14` and `dash-figures-period-all`.
List<({ActivityPeriod value, String key, String label})> activityPeriods(String keyPrefix) =>
    <({ActivityPeriod value, String key, String label})>[
      (value: ActivityPeriod.twoWeeks, key: '$keyPrefix-period-14', label: '14 days'),
      (value: ActivityPeriod.allTime, key: '$keyPrefix-period-all', label: 'All time'),
    ];

/// What one bar of an all-time chart stands for.
enum ActivityGrain {
  day('day'),
  week('week'),
  month('month');

  const ActivityGrain(this.one);

  /// The word inside a sentence: "each bar is one week", "the busiest week".
  final String one;
}

/// The longest stretch drawn one bar a day, and the longest drawn one bar a week (two years).
const int activityDaysByDay = 60;
const int activityDaysByWeek = 730;

/// One bar of a grouped chart: a day, a week or a month, with one sum for each thing counted.
@immutable
class GroupedBar {
  const GroupedBar({required this.label, required this.sums});

  /// "28 Nov" for a day, "Week of 23 Nov" for a week, "Nov 2026" for a month.
  final String label;

  /// One sum per thing counted, in the order [groupDays] was given them.
  final List<int> sums;
}

/// How [days] (oldest first, one entry a day) are grouped into bars: by day up to [activityDaysByDay] days, by week
/// (Monday to Sunday) up to [activityDaysByWeek], by month beyond. [dayOf] gives an entry's day and [countsOf] its
/// counts, the same number of them for every entry. The first and last bar may hold part of a week or a month: the
/// days before counting started, and after today, are simply not there.
({ActivityGrain grain, List<GroupedBar> bars}) groupDays<T>(
  List<T> days, {
  required DateTime Function(T entry) dayOf,
  required List<int> Function(T entry) countsOf,
}) {
  final ActivityGrain grain = days.length <= activityDaysByDay
      ? ActivityGrain.day
      : (days.length <= activityDaysByWeek ? ActivityGrain.week : ActivityGrain.month);
  // The start of the day, week or month a day falls in: days with the same start share a bar.
  DateTime startOf(DateTime day) => switch (grain) {
    ActivityGrain.day => DateTime(day.year, day.month, day.day),
    ActivityGrain.week => DateTime(day.year, day.month, day.day - (day.weekday - DateTime.monday)),
    ActivityGrain.month => DateTime(day.year, day.month),
  };
  String labelOf(DateTime start) => switch (grain) {
    ActivityGrain.day => shortDay(start),
    ActivityGrain.week => 'Week of ${shortDay(start)}',
    ActivityGrain.month => monthWords(start),
  };

  final List<GroupedBar> bars = <GroupedBar>[];
  DateTime? current;
  List<int> sums = <int>[];
  void close() {
    final DateTime? start = current;
    if (start == null) return;
    bars.add(GroupedBar(label: labelOf(start), sums: List<int>.unmodifiable(sums)));
  }

  for (final T entry in days) {
    final DateTime start = startOf(dayOf(entry));
    final List<int> counts = countsOf(entry);
    if (start != current) {
      close();
      current = start;
      sums = List<int>.filled(counts.length, 0);
    }
    for (int i = 0; i < counts.length; i++) {
      sums[i] += counts[i];
    }
  }
  close();
  return (grain: grain, bars: bars);
}

/// "Counting since 5 Jul 2026. Each bar is one week."
String lifetimeCaptionWords(DateTime since, ActivityGrain grain) =>
    'Counting since ${dateWords(since)}. Each bar is one ${grain.one}.';

/// The totals as one line: "1,204 views, 86 bookmarks and 41 chats in all." [parts] are the counts in words.
String inAllTotalsWords(List<String> parts) => '${listInWords(parts)} in all.';

/// What a screen reader is told in place of an all-time chart: "New listings, all time by week: 310 in total, 25 in
/// the busiest week."
String lifetimeBarsSummary(String title, List<int> values, ActivityGrain grain) {
  final int total = values.fold<int>(0, (int sum, int v) => sum + v);
  final int most = values.fold<int>(0, (int most, int v) => v > most ? v : most);
  return '$title, all time by ${grain.one}: ${countWords(total)} in total, ${countWords(most)} in the busiest '
      '${grain.one}.';
}

/// What an all-time chart says when nothing has been counted yet.
const String lifetimeEmptyWords = 'Nothing has been counted yet.';

/// One all-time chart: its title ("Views"), the last part of its key ("views") and one number per bar.
typedef AllTimeSeries = ({String title, String name, List<int> values});

/// The all-time charts, their caption and totals, and an optional quiet action beside them ("Reset…"): drawn for
/// whichever layout it is in. On a phone the charts sit one under the other; on the desktop layout side by side.
///
/// [keyPrefix] starts every key: "biz-charts-all" gives `biz-charts-all-views` (one per chart, by its name),
/// `biz-charts-all-caption` and `biz-charts-all-totals`.
class DashAllTimeCharts extends StatelessWidget {
  const DashAllTimeCharts({
    required this.keyPrefix,
    required this.since,
    required this.grain,
    required this.labels,
    required this.charts,
    required this.totals,
    this.action,
    super.key,
  });

  final String keyPrefix;

  /// The day counting started, and what one bar stands for.
  final DateTime since;
  final ActivityGrain grain;

  /// One label per bar ("Week of 23 Nov"), and the charts, each with one value per bar.
  final List<String> labels;
  final List<AllTimeSeries> charts;

  /// The line of totals under the caption ([inAllTotalsWords]).
  final String totals;

  /// A quiet action beside the caption, or null for none.
  final DashDo? action;

  @override
  Widget build(BuildContext context) {
    final Widget caption = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          lifetimeCaptionWords(since, grain),
          key: Key('$keyPrefix-caption'),
          style: AppType.footnote.copyWith(color: AppColors.ink),
        ),
        Text(totals, key: Key('$keyPrefix-totals'), style: AppType.footnote),
      ],
    );
    final DashDo? action = this.action;
    if (DashDesktop.of(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (int i = 0; i < charts.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: AppSpace.s40),
                Expanded(
                  child: DeskBarChart(
                    key: Key('$keyPrefix-${charts[i].name}'),
                    title: charts[i].title,
                    values: charts[i].values,
                    dayLabels: labels,
                    summary: lifetimeBarsSummary(charts[i].title, charts[i].values, grain),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpace.s16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(child: caption),
              if (action != null) ...<Widget>[
                const SizedBox(width: AppSpace.s16),
                DeskButton(
                  key: action.key,
                  label: action.label,
                  semantics: action.semantics,
                  kind: DeskButtonKind.plain,
                  colour: action.colour,
                  height: AppDesk.rowControl,
                  onTap: action.onTap,
                ),
              ],
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final AllTimeSeries chart in charts)
          DashBars(
            key: Key('$keyPrefix-${chart.name}'),
            title: chart.title,
            values: chart.values,
            firstLabel: labels.first,
            lastLabel: labels.last,
            summaryInstead: lifetimeBarsSummary(chart.title, chart.values, grain),
          ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.s4),
          child: caption,
        ),
        if (action != null) DashActions(alignEnd: true, children: <Widget>[action.asAction()]),
      ],
    );
  }
}
