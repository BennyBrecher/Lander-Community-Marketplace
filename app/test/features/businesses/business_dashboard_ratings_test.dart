// The business dashboard's ratings (rules approved 2026-12-14), in both layouts, for the demo business owner: the
// Rating among the figures is about ALL his SERVICES (not him as a person), like the figures beside it, with "N new
// ratings in the last 14 days" under it; the picked service's own rating sits beside the service picker; the
// services table has a Rating column and each service's card carries its own rating; and "Ratings" lists every
// service's ratings (each named) or the picked one's, each with Report, which asks first ("Reported" once sent, the
// row keeping its height).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_parts.dart';
import 'package:lcm/core/widgets/rating_line.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/my_business.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/presentation/business_dashboard_cards.dart';
import 'package:lcm/features/businesses/presentation/business_dashboard_ratings.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

String ratingIn(WidgetTester tester, String key) =>
    tester.widget<RatingLine>(find.descendant(of: keyed(key), matching: find.byType(RatingLine))).words;

String textOfKey(WidgetTester tester, String key) => tester.widget<Text>(keyed(key)).data!;

/// The ratings the "Ratings" card lists, top to bottom.
List<String> listed(WidgetTester tester) =>
    rowIds(tester, 'biz-rating-', without: <String>['report', 'reported', 'when']);

/// The words of every Text inside [key], top to bottom.
List<String?> textsIn(WidgetTester tester, String key) => <String?>[
      for (final Element e in find.descendant(of: keyed(key), matching: find.byType(Text)).evaluate())
        (e.widget as Text).data,
    ];

void main() {
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  test('the services\' rating in all is every rating of every service, not the owner\'s own', () {
    MyService service(String id, RatingSummary? rating, int recent) => MyService(
          id: id,
          name: id,
          categoryName: '',
          status: BusinessStatus.available,
          viewsTotal: 0,
          views14: 0,
          bookmarksTotal: 0,
          bookmarks14: 0,
          chatsTotal: 0,
          chats14: 0,
          awaitingReply: 0,
          days: const <MyServiceDay>[],
          rating: rating,
          ratings14: recent,
        );
    final MyBusiness b = MyBusiness(
      services: <MyService>[
        service('a', const RatingSummary(average: 5, count: 1), 1),
        service('b', const RatingSummary(average: 3, count: 3), 2),
        service('c', null, 0),
      ],
      inbox: const <MyServiceChat>[],
      events: const <MyServiceEvent>[],
      rating: const RatingSummary(average: 1, count: 9),
      unlistedDays: 30,
    );
    expect(b.ratingOf(null)!.words, '3.5 from 4 students');
    expect(b.ratingOf('b')!.words, '3.0 from 3 students');
    expect(b.ratingOf('c'), isNull);
    expect(b.ratings14Of(null), 3);
    expect(b.ratings14Of('a'), 1);
  });

  group('on a phone', () {
    testOnPhone('the Rating is every service\'s; the picked one\'s is by the picker; "Ratings", with Report', (
      WidgetTester tester,
    ) async {
      await openBusinessPhone(tester);
      // Every service together (Dorm Room Haircuts' three and Finals Week Coffee Runs' one), set like its neighbours.
      expect(tester.widget<DashFact>(keyed('biz-figure-rating')).value,
          '4.0 from 4 students\n3 new ratings in the last 14 days');
      expect(tester.widget<DashFact>(keyed('biz-figure-views')).value, contains('in the last 14 days'));
      expect(ratingIn(tester, 'biz-services-list-rating-p01'), '3.7 from 3 students');
      expect(textsIn(tester, 'biz-services-list-rating-p03'), <String>['No ratings yet']);
      expect(keyed('biz-chart-rating'), findsNothing, reason: 'all services: the figures above say it');
      // With every service picked, the card lists every rating, each with its service named, newest first.
      await scrollTo(tester, keyed('biz-ratings'));
      String cardTitle() =>
          tester.widget<DashCard>(find.descendant(of: keyed('biz-ratings'), matching: find.byType(DashCard))).label;
      expect(cardTitle(), bizRatingsTitle);
      final List<String> every = listed(tester);
      expect(every, hasLength(4));
      expect(textOfKey(tester, 'biz-rating-when-${every.first}'), startsWith('Dorm Room Haircuts · '));
      expect(
        every.map((String id) => textOfKey(tester, 'biz-rating-when-$id')).where((String w) => w.startsWith('Finals')),
        hasLength(1),
      );

      await scrollAndTap(tester, 'biz-chart-of-p01');
      // The figure stays about every service; the picked one's own rating is beside the picker.
      expect(tester.widget<DashFact>(keyed('biz-figure-rating')).value, startsWith('4.0 from 4 students'));
      expect(ratingIn(tester, 'biz-chart-rating-words'), '3.7 from 3 students');
      expect(textOfKey(tester, 'biz-chart-rating-recent'), '3 new ratings in the last 14 days');
      expect(cardTitle(), 'Ratings of Dorm Room Haircuts');
      final List<String> ids = listed(tester);
      expect(ids, hasLength(3));
      // The newest is the one he reported; no rater's name anywhere.
      expect(tester.widget<DashChip>(keyed('biz-rating-reported-${ids.first}')).words, 'Reported');
      expect(find.textContaining('chaim', skipOffstage: false), findsNothing);
      final double before = tester.getSize(keyed('biz-rating-${ids.last}')).height;
      await scrollAndTap(tester, 'biz-rating-report-${ids.last}');
      expect(find.text(reportRatingQuestion), findsOneWidget);
      // The question quotes the rating it is about: its stars in words and its month.
      expect(find.descendant(of: keyed('confirm-quote'), matching: find.textContaining('stars, ')), findsOneWidget);
      await tester.tap(keyed('biz-rating-report-confirm'));
      await tester.pumpAndSettle();
      expect(keyed('biz-rating-reported-${ids.last}'), findsOneWidget);
      expect(tester.getSize(keyed('biz-rating-${ids.last}')).height, before, reason: 'the row keeps its height');
      await toastGone(tester);

      // His own rating as a person is not on the dashboard.
      expect(find.text(demoOwner.displayName), findsNothing);
      expect(find.text('4.6 from 5 students', skipOffstage: false), findsNothing);
    });

    testOnPhone('each service\'s card says its own rating: the last 14 days first, then in all, as its neighbours', (
      WidgetTester tester,
    ) async {
      await openBusinessPhone(tester);
      await openBizSection(tester, BizSection.services);
      expect(textsIn(tester, 'biz-service-rating-p01'), <String>[
        'Rating',
        '3 new ratings in the last 14 days\n3.7 from 3 students',
      ]);
      expect(tester.widget<DashFact>(keyed('biz-service-views-p01')).value, contains(' in the last 14 days\n'));
      expect(keyed('biz-service-rating-p03'), findsNothing, reason: 'never on the hub, so no figures');
    });
  });

  group('in a laptop\'s window', () {
    testOnDesktop('the Rating tile, the Rating column, the picked one\'s by the menu, and "Ratings" as a table', (
      WidgetTester tester,
    ) async {
      await openBusinessDesktop(tester);
      // A fifth figure in the row of tiles: the average with the star, then how many students and how many are new.
      expect(ratingIn(tester, 'biz-tile-rating'), '4.0');
      expect(
        find.descendant(
          of: keyed('biz-tile-rating'),
          matching: find.text('From 4 students, 3 new in the last 14 days'),
        ),
        findsOneWidget,
      );
      expect(tester.widget<DeskTile>(keyed('biz-tile-rating')).onOpen, isNull);
      expect(tester.getTopLeft(keyed('biz-tile-rating')).dy, tester.getTopLeft(keyed('biz-tile-views')).dy);
      // A column of its own in the services table: in all, with the new ones of the last 14 days under it; a
      // service nobody rated says so, with nothing under it.
      expect(find.text('RATING'), findsWidgets);
      expect(textsIn(tester, 'biz-services-list-rating-p01'), <String>['3.7 from 3 students', '3 new']);
      expect(textsIn(tester, 'biz-services-list-rating-p03'), <String>['No ratings yet']);
      // Every service's ratings, each with its service named.
      expect(keyed('biz-ratings-table'), findsOneWidget);
      expect(listed(tester), hasLength(4));
      expect(find.text('Finals Week Coffee Runs', skipOffstage: false), findsWidgets);

      await click(tester, 'biz-chart-menu');
      await click(tester, 'biz-chart-of-p01');
      expect(ratingIn(tester, 'biz-tile-rating'), '4.0', reason: 'the tile is about every service');
      expect(ratingIn(tester, 'biz-chart-rating-words'), '3.7 from 3 students');
      final List<String> ids = listed(tester);
      expect(ids, hasLength(3));
      expect(find.text(bizRatingsNoteWords), findsOneWidget);
      await click(tester, 'biz-rating-report-${ids[1]}');
      expect(find.text(reportRatingQuestion), findsOneWidget);
      await click(tester, 'biz-rating-report-confirm');
      expect(keyed('biz-rating-reported-${ids[1]}'), findsOneWidget);
      await toastGone(tester);
      expect(containerOf(tester).read(myBusinessProvider), isNotNull);
    });
  });
}
