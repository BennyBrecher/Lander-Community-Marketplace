// Ratings on the staff and developer dashboards (features/admin/presentation/dashboard_ratings.dart and
// dashboard_desktop_ratings.dart), in both layouts, against the demo build's own ratings through the router's port
// (rules approved 2026-12-14): All, Reported, Removed; who wrote each one (staff only) and what a person's rating was
// for; Keep, Restore and Remove with a reason of 3 to 300 characters that its writer is told, on one line at a phone
// row's end; 50 at a time with "Show more" and a true count; the open reports beside Ratings in the rail; staff see
// their own college only; and the Rules page's "Ratings before an average shows", which reaches the practice Service
// Hub.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_layout.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_parts.dart';
import 'package:lcm/features/admin/data/admin_api.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/demo_admin_seed.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/features/admin/presentation/dashboard_ratings.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/businesses/data/demo_service_ratings.dart';
import 'package:lcm/features/businesses/data/service_ratings_providers.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/notifications/data/rating_notifications.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

/// The made-up ratings the tests act on (features/businesses/data/demo_service_ratings.dart): Calc Clinic's newest,
/// the demo student's removed one of Late Night Deli Run, the one the demo owner reported, and Sample College's.
const String calcFirst = 'rating-7';
const String removedOne = 'rating-17';
const String reportedOne = 'rating-29';
const String sampleOne = 'rating-30';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// The ratings the list shows, top to bottom.
List<String> listed(WidgetTester tester) =>
    rowIds(tester, 'dash-rating-', without: <String>['state', 'keep', 'restore', 'remove', 'for-']);

void main() {
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  group('the practice stand-in', () {
    testOnPhone('staff see their own college\'s ratings, open reports first; a developer sees every college', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoStaffId, clock: () => dashNow);
      final AdminList<RatingRow> all = (await demoApi(tester).findRatings()).valueOrNull!;
      expect(all.rows.first.id, reportedOne, reason: 'the open report first');
      expect(all.rows.every((RatingRow r) => r.collegeName == 'Lander College'), isTrue);
      expect(all.rows.any((RatingRow r) => r.id == sampleOne), isFalse);
      // A service's and a person's, each saying what it is about and who wrote it.
      final RatingRow service = all.rows.firstWhere((RatingRow r) => r.id == calcFirst);
      expect(service.serviceName, 'Calc Clinic');
      expect(service.raterUsername, 'eitan.roth');
      expect(all.rows.any((RatingRow r) => r.ratedUsername == demoStudent.username), isTrue);

      final AdminList<RatingRow> reported =
          (await demoApi(tester).findRatings(filter: RatingFilter.reported)).valueOrNull!;
      expect(reported.rows.map((RatingRow r) => r.id), <String>[reportedOne]);
      expect(reported.rows.single.reportedByUsername, demoOwner.username);
      final AdminList<RatingRow> removed =
          (await demoApi(tester).findRatings(filter: RatingFilter.removed)).valueOrNull!;
      expect(removed.rows.single.id, removedOne);
      expect(removed.rows.single.raterUsername, demoStudent.username);
      // A person's rating says which request it was for; a service's says nothing of the kind.
      final RatingRow person = all.rows.firstWhere((RatingRow r) => r.ratedUsername == demoStudent.username);
      expect(person.basedOnTitle, isNotNull);
      expect(ratingForWords(person), 'For the Looking For post “${person.basedOnTitle}”');
      expect(ratingForWords(service), isNull);

      // Past the first 50: the offset reads on, in the same order, and every page says the same total.
      expect(all.rows, hasLength(adminListCap));
      expect(all.total, greaterThan(adminListCap));
      final AdminList<RatingRow> next = (await demoApi(tester).findRatings(offset: adminListCap)).valueOrNull!;
      expect(next.total, all.total);
      expect(next.rows, hasLength(all.total - adminListCap));
      expect(<String>{...all.rows.map((RatingRow r) => r.id), ...next.rows.map((RatingRow r) => r.id)},
          hasLength(all.total));

      // The refusals, in the server's words.
      expect((await demoApi(tester).restoreRating(calcFirst))!.sentence, 'This rating is not removed.');
      expect((await demoApi(tester).keepRating(calcFirst))!.sentence, 'This rating has no open report.');
      expect((await demoApi(tester).removeRating(removedOne, 'Again.'))!.sentence, 'This rating was already removed.');
      final AdminProblem short = (await demoApi(tester).removeRating(calcFirst, ' no '))!;
      expect(short.kind, AdminProblemKind.invalid);
      expect(short.field, reasonField);
      expect((await demoApi(tester).removeRating(sampleOne, 'Not allowed.'))!.sentence, 'No such rating.',
          reason: "staff may not touch another college's");
    });

    testOnPhone('a developer sees Sample College too, or one college', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => dashNow);
      final AdminList<RatingRow> all = (await demoApi(tester).findRatings()).valueOrNull!;
      expect(all.rows.any((RatingRow r) => r.id == sampleOne), isTrue);
      final AdminList<RatingRow> sample = (await demoApi(tester).findRatings(collegeId: 'sample')).valueOrNull!;
      expect(sample.rows.map((RatingRow r) => r.id), contains(sampleOne));
      expect(sample.rows.every((RatingRow r) => r.collegeId == 'sample'), isTrue);
    });

    testOnPhone('"Ratings before an average shows" is on the practice Rules page and reaches the Service Hub', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => dashNow);
      final RuleRow rule =
          (await demoApi(tester).rules()).valueOrNull!.firstWhere((RuleRow r) => r.key == spotlightRuleKey);
      expect(rule.label, 'Ratings before an average shows');
      expect(
        rule.help,
        'The fewest ratings a service needs before students see its average. Below that they see only how many ratings '
        'it has.',
      );
      expect(rule.group, 'Ratings');
      expect(<String>[rule.value, rule.defaultValue], <String>['3', '3']);
      expect(<double>[rule.min, rule.max], <double>[1, 20]);
      expect(rule.kind, RuleKind.wholeNumber);
      await demoApi(tester).setRule(spotlightRuleKey, '2');
      expect(containerOf(tester).read(spotlightMinRatingsProvider), 2);
      await demoApi(tester).resetRule(spotlightRuleKey);
      expect(containerOf(tester).read(spotlightMinRatingsProvider), 3);
      expect((await demoApi(tester).setRule(spotlightRuleKey, '21')).problemOrNull, isNotNull);
    });
  });

  group('FA 4.7: the Rules page names the rule by what it does', () {
    void expectNamed() {
      final Finder rule = find.byKey(const Key('dash-rule:$spotlightRuleKey'));
      expect(find.descendant(of: rule, matching: find.text('Ratings before an average shows')), findsOneWidget);
      expect(find.textContaining('spotlight'), findsNothing);
    }

    testOnPhone('on a phone', (WidgetTester tester) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.rules);
      await scrollTo(tester, find.byKey(const Key('dash-rule:$spotlightRuleKey')));
      expectNamed();
    });

    testOnDesktop('in a laptop window', (WidgetTester tester) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.rules);
      await tester.ensureVisible(find.byKey(const Key('dash-rule:$spotlightRuleKey')));
      await tester.pumpAndSettle();
      expectNamed();
    });
  });

  group('on a phone', () {
    testOnPhone('the staff dashboard has a Ratings card under the review queue: views, rows, Keep', (
      WidgetTester tester,
    ) async {
      await openStaffPhone(tester);
      expect(find.byType(RatingsCard), findsOneWidget);
      expect(tester.getTopLeft(keyed('dash-ratings')).dy, greaterThan(tester.getTopLeft(keyed('dash-review')).dy));
      // The first rows are the open report, then the newest.
      expect(listed(tester).first, reportedOne);
      expect(chipWords(tester, 'dash-rating-state-$reportedOne'), 'Reported');
      expect(textOf(tester, 'dash-rating-state-words-$reportedOne'), startsWith('Reported by noam.sternberg'));
      expect(find.text('From chaim.weinberg · 1 day ago', skipOffstage: false), findsOneWidget);

      // Its decisions are one line at the row's end, as the review queue's cards have them: Keep, then Remove.
      final Offset keep = tester.getCenter(keyed('dash-rating-keep-$reportedOne'));
      final Offset remove = tester.getCenter(keyed('dash-rating-remove-$reportedOne'));
      expect(keep.dy, remove.dy);
      expect(remove.dx, greaterThan(keep.dx));
      expect(tester.getTopRight(keyed('dash-rating-remove-$reportedOne')).dx,
          closeTo(tester.getTopRight(keyed('dash-rating-$reportedOne')).dx, 1));

      await scrollAndTap(tester, 'dash-ratings-reported');
      expect(listed(tester), <String>[reportedOne]);
      await scrollAndTap(tester, 'dash-rating-keep-$reportedOne');
      expect(find.text('Kept. The rating stays, and its report is cleared.'), findsOneWidget);
      await toastGone(tester);
      expect(keyed('dash-ratings-empty'), findsOneWidget);
      expect(find.text(ratingsEmptyWords(RatingFilter.reported), skipOffstage: false), findsOneWidget);
    });

    testOnPhone('50 at a time: the rows read so far, then "Show more" for the next 50, with a true count', (
      WidgetTester tester,
    ) async {
      await openStaffPhone(tester);
      final int total = (await demoApi(tester).findRatings()).valueOrNull!.total;
      expect(total, greaterThan(adminListCap));
      String wordsIn(String key) =>
          tester.widget<Text>(find.descendant(of: keyed(key), matching: find.byType(Text))).data!;
      expect(listed(tester), hasLength(dashRowsAtFirst));
      expect(wordsIn('dash-ratings-count'), 'Showing $dashRowsAtFirst of $total ratings.');
      expect(find.textContaining('Narrow the search', skipOffstage: false), findsNothing);
      // First the rest of the 50 read already, then the next page. More match than were read, so the press does not
      // name a number that would disagree with the count under it.
      expect(find.text('Show ${adminListCap - dashRowsAtFirst} more', skipOffstage: false), findsNothing);
      final Finder rest = find.text('Show more');
      await scrollTo(tester, rest);
      await tester.tap(rest);
      await tester.pumpAndSettle();
      expect(listed(tester), hasLength(adminListCap));
      expect(wordsIn('dash-ratings-count'), 'Showing $adminListCap of $total ratings.');
      expect(wordsIn('dash-ratings-more'), 'Show ${total - adminListCap} more');
      await scrollAndTap(tester, 'dash-ratings-more');
      expect(listed(tester), hasLength(total));
      expect(keyed('dash-ratings-more'), findsNothing);
      expect(keyed('dash-ratings-count'), findsNothing);
    });

    testOnPhone('Removed → Restore; then Remove with a reason, which its writer is told', (WidgetTester tester) async {
      await openStaffPhone(tester);
      await scrollAndTap(tester, 'dash-ratings-removed');
      expect(listed(tester), <String>[removedOne]);
      expect(textOf(tester, 'dash-rating-state-words-$removedOne'), contains(demoRemovedReason));
      expect(keyed('dash-rating-remove-$removedOne'), findsNothing);
      await scrollAndTap(tester, 'dash-rating-restore-$removedOne');
      await toastGone(tester);
      expect(containerOf(tester).read(serviceRatingSummaryProvider('b09'))!.count, 5);

      // Remove it again, from All: the sheet asks for a reason first.
      await scrollAndTap(tester, 'dash-ratings-all');
      await scrollAndTap(tester, 'dash-rating-remove-$removedOne');
      expect(textOf(tester, 'dash-remove-rating-title'), 'Remove this rating?');
      expect(mainButtonIsOn(tester, 'dash-remove-rating-confirm'), isFalse);
      await typeIn(tester, 'dash-remove-rating-reason', 'ab');
      expect(textOf(tester, 'dash-remove-rating-count'), '2 of 300');
      expect(mainButtonIsOn(tester, 'dash-remove-rating-confirm'), isFalse);
      await typeIn(tester, 'dash-remove-rating-reason', 'Name-calling   again.');
      expect(textOf(tester, 'dash-remove-rating-count'), '19 of 300', reason: 'measured as the server measures it');
      await tapInSheet(tester, 'dash-remove-rating-confirm');
      expect(find.text('Removed. Its writer is told why, and cannot rate it again.'), findsOneWidget);
      await toastGone(tester);
      expect(containerOf(tester).read(serviceRatingSummaryProvider('b09'))!.count, 4);
      final AppNotification told = containerOf(tester)
          .read(notificationsStoreProvider)
          .lastWhere((AppNotification n) => n.recipientId == demoStudentId);
      expect(told.title, ratingRemovedTitle);
      expect(told.body, 'Your rating of Late Night Deli Run: Name-calling again.');
      expect(told.route, RoutePaths.serviceRatings('b09'));
    });

    testOnPhone('the developer dashboard has a Ratings section with the college chips', (WidgetTester tester) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.ratings);
      expect(find.byType(RatingsCard), findsOneWidget);
      expect(keyed('dash-ratings-college-all'), findsOneWidget);
      await scrollAndTap(tester, 'dash-ratings-college-sample');
      expect(listed(tester), contains(sampleOne));
    });
  });

  group('in a laptop\'s window', () {
    testOnDesktop('the staff dashboard\'s rail has Ratings: a table with Keep, Restore and Remove in a dialog', (
      WidgetTester tester,
    ) async {
      await openStaffDesktop(tester);
      expect(keyed('dash-nav-ratings'), findsOneWidget);
      // The open report is counted beside Ratings, as the waiting services are beside the review queue.
      expect(chipWords(tester, 'dash-nav-ratings-count'), '1');
      await go(tester, DeskSection.ratings);
      expect(pageTitle(tester), 'Ratings');
      expect(find.byType(DeskTable<RatingRow>), findsOneWidget);
      expect(listed(tester).first, reportedOne);
      // A true count, and the next 50 a click away.
      final int total = (await demoApi(tester).findRatings()).valueOrNull!.total;
      expect(find.text('50 of $total ratings'), findsOneWidget);
      expect(listed(tester), hasLength(adminListCap));
      await click(tester, 'dash-ratings-more');
      expect(listed(tester), hasLength(total));
      expect(find.text('$total ratings'), findsOneWidget);
      expect(keyed('dash-ratings-more'), findsNothing);
      expect(deskButtonIsOn(tester, 'dash-rating-keep-$reportedOne'), isTrue);

      await click(tester, 'dash-ratings-removed');
      expect(listed(tester), <String>[removedOne]);
      await click(tester, 'dash-rating-restore-$removedOne');
      await toastGone(tester);
      expect(keyed('dash-ratings-empty'), findsOneWidget);

      await click(tester, 'dash-ratings-all');
      await click(tester, 'dash-rating-remove-$calcFirst');
      expect(find.ancestor(of: keyed('dash-remove-rating-title'), matching: find.byType(DashDesktop)), findsOneWidget);
      await typeIn(tester, 'dash-remove-rating-reason', 'Not about this service.');
      await click(tester, 'dash-remove-rating-confirm');
      await toastGone(tester);
      expect(containerOf(tester).read(serviceRatingSummaryProvider('b20'))!.count, 6);
    });

    testOnDesktop('the columns leave what it says and what it is about readable at 1024, and split About from Written '
        'by in a wide window', (WidgetTester tester) async {
      await openStaffDesktop(tester, size: const Size(1024, 768));
      await go(tester, DeskSection.ratings);
      expect(find.text('ABOUT · WRITTEN BY'), findsOneWidget);
      expect(find.text('WRITTEN BY'), findsNothing);
      // What it says has room for a few words to a line, and a service's whole name fits on two lines.
      final Rect says = tester.getRect(find.text('WHAT IT SAYS'));
      final Rect about = tester.getRect(find.text('ABOUT · WRITTEN BY'));
      expect(about.left - says.left, greaterThanOrEqualTo(240));
      expect(find.text('Service: Late Night Deli Run', skipOffstage: false), findsWidgets);

      await useWindow(tester, laptopWindow);
      expect(find.text('ABOUT'), findsOneWidget);
      expect(find.text('WRITTEN BY'), findsOneWidget);
      expect(
        tester.getRect(find.text('ABOUT')).left - tester.getRect(find.text('WHAT IT SAYS')).left,
        greaterThanOrEqualTo(300),
      );
    });

    testOnDesktop('the developer dashboard\'s rail has Ratings beside the review queue, with the college menu', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester);
      final List<DeskSection> rail = DeskSection.forDevelopers;
      expect(rail.indexOf(DeskSection.ratings), rail.indexOf(DeskSection.review) + 1);
      expect(DeskSection.forStaff, <DeskSection>[DeskSection.review, DeskSection.ratings, DeskSection.figures]);
      await go(tester, DeskSection.ratings);
      expect(keyed('dash-ratings-college-menu'), findsOneWidget);
      expect(ratingsNoteWords, contains('Only staff see who wrote a rating'));
    });
  });
}
