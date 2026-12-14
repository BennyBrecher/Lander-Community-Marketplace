// The all-time activity chart, beside the 14-day one wherever that is shown: how its days are grouped into bars,
// its caption and totals, the switch in both layouts for staff and developers, the all-colleges chart, and the
// developers' "Reset…".
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/widgets/inset_chip.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/presentation/dashboard_activity.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_parts.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/auth/data/tenants.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

/// [count] days ending on 2 Dec 2026, oldest first, each with 1 sign-up, 2 listings and 3 messages.
List<DailyCount> daysEnding(int count) => <DailyCount>[
  for (int i = count - 1; i >= 0; i--) DailyCount(day: DateTime(2026, 12, 2 - i), signUps: 1, listings: 2, messages: 3),
];

Future<LifetimeActivity> allTimeNow(WidgetTester tester, {String? collegeId}) async =>
    (await demoApi(tester).lifetimeActivity(collegeId: collegeId)).valueOrNull!;

void main() {
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  group('grouping the days into bars', () {
    test('up to 60 days: one bar a day', () {
      final ({ActivityGrain grain, List<ActivityBar> bars}) g = groupActivity(daysEnding(60));
      expect(g.grain, ActivityGrain.day);
      expect(g.bars, hasLength(60));
      expect(g.bars.first.label, '4 Oct');
      expect(g.bars.last.label, '2 Dec');
      expect((g.bars.last.signUps, g.bars.last.listings, g.bars.last.messages), (1, 2, 3));
      expect(groupActivity(daysEnding(1)).bars.single.label, '2 Dec');
      expect(groupActivity(const <DailyCount>[]).bars, isEmpty);
    });

    test('61 days to two years: one bar a week, Monday to Sunday, the ends holding part of a week', () {
      final ({ActivityGrain grain, List<ActivityBar> bars}) g = groupActivity(daysEnding(61));
      expect(g.grain, ActivityGrain.week);
      // 3 Oct 2026 is a Saturday: the first bar holds it and the Sunday after; 2 Dec is a Wednesday.
      expect(g.bars.first.label, 'Week of 28 Sep');
      expect(g.bars.first.listings, 4);
      expect(g.bars[1].label, 'Week of 5 Oct');
      expect(g.bars[1].listings, 14, reason: 'a whole week of 2 a day');
      expect(g.bars.last.label, 'Week of 30 Nov');
      expect(g.bars.last.messages, 9, reason: 'Monday to Wednesday');
      // Nothing is lost in the grouping.
      expect(g.bars.fold<int>(0, (int sum, ActivityBar b) => sum + b.signUps), 61);
      expect(groupActivity(daysEnding(730)).grain, ActivityGrain.week);
    });

    test('beyond two years: one bar a month', () {
      final ({ActivityGrain grain, List<ActivityBar> bars}) g = groupActivity(daysEnding(731));
      expect(g.grain, ActivityGrain.month);
      expect(g.bars.last.label, 'Dec 2026');
      expect(g.bars.last.signUps, 2, reason: 'the 1st and the 2nd');
      expect(g.bars[g.bars.length - 2].label, 'Nov 2026');
      expect(g.bars[g.bars.length - 2].signUps, 30);
      expect(g.bars.first.label, 'Dec 2024');
      expect(g.bars.fold<int>(0, (int sum, ActivityBar b) => sum + b.messages), 731 * 3);
    });

    test('the caption, the totals, and what a screen reader hears', () {
      expect(
        lifetimeCaptionWords(DateTime(2026, 7, 5), ActivityGrain.week),
        'Counting since 5 Jul 2026. Each bar is one week.',
      );
      expect(
        lifetimeTotalsWords(const LifetimeActivity(days: <DailyCount>[], signUps: 1, listings: 1310, messages: 24)),
        '1 sign-up, 1,310 listings and 24 messages in all.',
      );
      expect(
        lifetimeBarsSummary('New listings', const <int>[3, 25, 0], ActivityGrain.week),
        'New listings, all time by week: 28 in total, 25 in the busiest week.',
      );
    });
  });

  group('on a phone', () {
    testOnPhone('a developer switches a college\'s charts to All time: the same three counts by week, the day counting '
        'started, the totals, and Reset', (WidgetTester tester) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.colleges);
      await scrollTo(tester, find.byKey(const Key('dash-figures-period-14')));
      expect(tester.widget<InsetChip>(find.byKey(const Key('dash-figures-period-14'))).selected, isTrue);
      expect(find.byKey(const Key('dash-figures-listings'), skipOffstage: false), findsOneWidget);

      await tapKey(tester, 'dash-figures-period-all');
      expect(find.byKey(const Key('dash-figures-listings'), skipOffstage: false), findsNothing);
      final LifetimeActivity lander = await allTimeNow(tester, collegeId: landerCollegeId);
      await scrollTo(tester, find.byKey(const Key('dash-figures-all-listings')));
      final DashBars listings = tester.widget<DashBars>(find.byKey(const Key('dash-figures-all-listings')));
      expect(listings.values, hasLength(23), reason: '151 days, a bar a week');
      expect(listings.values.fold<int>(0, (int sum, int v) => sum + v), lander.listings);
      expect(listings.firstLabel, 'Week of 29 Jun');
      expect(listings.lastLabel, 'Week of 30 Nov');
      expect(listings.summary, startsWith('New listings, all time by week: ${lander.listings} in total'));
      for (final String chart in <String>['signups', 'messages']) {
        expect(find.byKey(Key('dash-figures-all-$chart'), skipOffstage: false), findsOneWidget, reason: chart);
      }
      await scrollTo(tester, find.byKey(const Key('dash-figures-all-totals')));
      expect(textOf(tester, 'dash-figures-all-caption'), 'Counting since 5 Jul 2026. Each bar is one week.');
      expect(
        textOf(tester, 'dash-figures-all-totals'),
        '${lander.signUps} sign-ups, ${lander.listings} listings and '
        '${lander.messages.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (Match m) => '${m[1]},')} '
        'messages in all.',
      );
      expect(find.byKey(const Key('dash-figures-all-reset'), skipOffstage: false), findsOneWidget);

      // Another college: its own chart, read again.
      await scrollAndTap(tester, 'dash-figures-college-sample');
      final LifetimeActivity sample = await allTimeNow(tester, collegeId: sampleCollegeId);
      await scrollTo(tester, find.byKey(const Key('dash-figures-all-listings')));
      expect(
        tester
            .widget<DashBars>(find.byKey(const Key('dash-figures-all-listings')))
            .values
            .fold<int>(0, (int sum, int v) => sum + v),
        sample.listings,
      );
    });

    testOnPhone('every college together is a card of its own under Colleges, and Reset empties both charts', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.colleges);
      final LifetimeActivity all = await allTimeNow(tester);
      await scrollTo(tester, find.byKey(const Key('dash-overall-listings')));
      expect(
        tester
            .widget<DashBars>(find.byKey(const Key('dash-overall-listings')))
            .values
            .fold<int>(0, (int sum, int v) => sum + v),
        all.listings,
      );

      await scrollAndTap(tester, 'dash-overall-reset');
      expect(find.text('Reset the all-time chart?'), findsOneWidget);
      expect(
        find.text(
          'This empties the all-time chart for every college and starts counting again from now. Nothing else is '
          'touched.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('dash-reset-activity-permanent')), findsOneWidget);
      expect(textOf(tester, 'dash-reset-activity-type-this'), 'reset activity');
      expect(mainButtonIsOn(tester, 'dash-reset-activity-confirm'), isFalse);
      await typeIn(tester, 'dash-reset-activity-typed', 'reset activity');
      await tapInSheet(tester, 'dash-reset-activity-confirm');
      expect(find.text('The all-time chart is empty. Counting starts again now.'), findsOneWidget);

      // Counting starts again today: one bar, with nothing in it yet.
      await scrollTo(tester, find.byKey(const Key('dash-overall-listings')));
      expect(tester.widget<DashBars>(find.byKey(const Key('dash-overall-listings'))).values, <int>[0]);
      await scrollTo(tester, find.byKey(const Key('dash-overall-caption')));
      expect(textOf(tester, 'dash-overall-caption'), 'Counting since 2 Dec 2026. Each bar is one day.');
      expect(textOf(tester, 'dash-overall-totals'), '0 sign-ups, 0 listings and 0 messages in all.');
      expect((await allTimeNow(tester, collegeId: landerCollegeId)).listings, 0);
    });

    testOnPhone('college staff get the switch for their own college, and no Reset', (WidgetTester tester) async {
      await openStaffPhone(tester);
      await scrollAndTap(tester, 'dash-figures-period-all');
      await scrollTo(tester, find.byKey(const Key('dash-figures-all-caption')));
      expect(textOf(tester, 'dash-figures-all-caption'), 'Counting since 5 Jul 2026. Each bar is one week.');
      expect(find.byKey(const Key('dash-figures-all-messages'), skipOffstage: false), findsOneWidget);
      expect(find.byKey(const Key('dash-figures-all-reset'), skipOffstage: false), findsNothing);
      expect(find.byKey(const Key('dash-overall'), skipOffstage: false), findsNothing, reason: 'developers only');
      // Back to the last 14 days.
      await scrollAndTap(tester, 'dash-figures-period-14');
      expect(find.byKey(const Key('dash-figures-listings'), skipOffstage: false), findsOneWidget);
    });
  });

  group('in a laptop window', () {
    testOnDesktop('the Colleges page: the switch sits over the charts, All time draws three larger charts side by side '
        'with the caption under them and Reset at the right', (WidgetTester tester) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.colleges);
      await click(tester, 'dash-figures-period-all');
      final LifetimeActivity lander = await allTimeNow(tester, collegeId: landerCollegeId);
      final List<Rect> charts = <Rect>[
        for (final String name in <String>['signups', 'listings', 'messages'])
          tester.getRect(find.byKey(Key('dash-figures-all-$name'))),
      ];
      expect(charts[0].top, charts[1].top);
      expect(charts[0].right, lessThan(charts[1].left));
      expect(charts[1].right, lessThan(charts[2].left));
      final DeskBarChart listings = tester.widget<DeskBarChart>(find.byKey(const Key('dash-figures-all-listings')));
      expect(listings.values, hasLength(23));
      expect(listings.dayLabels.first, 'Week of 29 Jun');
      expect(listings.values.fold<int>(0, (int sum, int v) => sum + v), lander.listings);
      expect(textOf(tester, 'dash-figures-all-caption'), 'Counting since 5 Jul 2026. Each bar is one week.');
      expect(
        tester.getRect(find.byKey(const Key('dash-figures-all-reset'))).left,
        greaterThan(tester.getRect(find.byKey(const Key('dash-figures-all-caption'))).right),
      );

      // The test-data college is never counted: choosing it says so in the server's sentence.
      await demoApi(tester).populateDemo();
      await appContainer(tester).read(adminCollegesProvider.notifier).load();
      await tester.pumpAndSettle();
      await click(tester, 'dash-college-figures-demo');
      expect(
        find.text('The test data college is not counted: its posts are dated years back on purpose.'),
        findsOneWidget,
      );
    });

    testOnDesktop('the Overview: the college\'s panel has the switch, and every college together has a panel of its '
        'own; a reset there empties both', (WidgetTester tester) async {
      await openDeveloperDesktop(tester);
      expect(textOf(tester, 'dash-overview-figures-title'), 'Lander College, the last 14 days');
      final LifetimeActivity all = await allTimeNow(tester);
      expect(find.text('All colleges together, all time'), findsOneWidget);
      expect(
        tester
            .widget<DeskBarChart>(find.byKey(const Key('dash-overall-listings'), skipOffstage: false))
            .values
            .fold<int>(0, (int sum, int v) => sum + v),
        all.listings,
      );

      await click(tester, 'dash-overview-period-all');
      expect(textOf(tester, 'dash-overview-figures-title'), 'Lander College, all time');
      expect(find.byKey(const Key('dash-overview-all-listings'), skipOffstage: false), findsOneWidget);
      expect(find.byKey(const Key('dash-overview-listings'), skipOffstage: false), findsNothing);

      await click(tester, 'dash-overall-reset');
      expect(find.text('Reset the all-time chart?'), findsOneWidget);
      expect(deskButtonIsOn(tester, 'dash-reset-activity-confirm'), isFalse);
      // The words may be typed in any case.
      await typeIn(tester, 'dash-reset-activity-typed', 'Reset Activity');
      await click(tester, 'dash-reset-activity-confirm');
      expect(find.text('Reset the all-time chart?'), findsNothing);
      for (final String key in <String>['dash-overall-listings', 'dash-overview-all-listings']) {
        expect(tester.widget<DeskBarChart>(find.byKey(Key(key), skipOffstage: false)).values, <int>[0], reason: key);
      }
      await toastGone(tester);
      await go(tester, DeskSection.log);
      expect(find.text('Emptied the all-time activity chart'), findsOneWidget);
    });

    testOnDesktop('college staff get the switch on their figures page, and no Reset', (WidgetTester tester) async {
      await openStaffDesktop(tester);
      await click(tester, 'dash-nav-figures');
      await click(tester, 'dash-figures-period-all');
      expect(find.byKey(const Key('dash-figures-all-signups')), findsOneWidget);
      expect(textOf(tester, 'dash-figures-all-caption'), 'Counting since 5 Jul 2026. Each bar is one week.');
      expect(find.byKey(const Key('dash-figures-all-reset'), skipOffstage: false), findsNothing);
    });

    testOnDesktop('a young chart of many days keeps its bars and fits: 60 bars, no number over each', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 320,
              child: DeskBarChart(
                title: 'New listings',
                values: <int>[for (int i = 0; i < 60; i++) i % 7],
                dayLabels: <String>[for (int i = 0; i < 60; i++) 'day $i'],
                summary: 'sixty days',
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('6'), findsOneWidget, reason: 'only the scale says the busiest day\'s number');
    });
  });
}
