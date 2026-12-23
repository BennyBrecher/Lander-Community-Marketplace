// A service's own page (the flyer) with its ratings, on a pretend phone and in a laptop's window (rules approved
// 2026-12-14): the service's rating in words, in a row that opens the rest (each test opens it first; the folding
// itself is in service_ratings_fold_test.dart); what students wrote, newest first and with no names; "Rate this
// service" in each of its states for each demo sign-in; the rating sheet (stars with their words, the optional text
// and its count, Save, the server's refusals in plain words; a dialog on a laptop); the owner's Report, which asks
// first and keeps the row's height; going from one service to another under the same flyer; and the ask to rate a
// service, which opens the flyer with the sheet.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/util/words.dart';
import 'package:lcm/core/widgets/corkboard/board_desk.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_layout.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/core/widgets/rating_line.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/businesses/data/demo_service_ratings.dart';
import 'package:lcm/features/businesses/data/service_ratings.dart';
import 'package:lcm/features/businesses/data/service_ratings_providers.dart';
import 'package:lcm/features/businesses/presentation/rate_service_sheet.dart';
import 'package:lcm/features/businesses/presentation/service_ratings_section.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/notifications/data/rating_notifications.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Brings [key] into view inside the flyer's paper (which scrolls) and taps it.
Future<void> tapOnPaper(WidgetTester tester, String key) async {
  await tester.ensureVisible(keyed(key));
  await tester.pumpAndSettle();
  await tester.tap(keyed(key));
  await tester.pumpAndSettle();
}

String words(WidgetTester tester, String key) => tester.widget<Text>(keyed(key)).data!;

/// Opens the ratings under the service's rating (folded until pressed).
Future<void> openRatings(WidgetTester tester) => tapOnPaper(tester, 'flyer-ratings-fold');

/// The ids of the ratings the flyer lists, top to bottom.
List<String> listed(WidgetTester tester) => <String>[
      for (final String id in rowIds(tester, 'flyer-rating-'))
        if (id.startsWith('rating-') && !id.contains('report')) id,
    ];

/// Opens the flyer of [serviceId] as [accountId].
Future<void> openFlyer(WidgetTester tester, String accountId, String serviceId) async {
  await pumpApp(tester, sessionId: accountId, clock: () => dashNow);
  await openAddress(tester, RoutePaths.service(serviceId));
}

/// A ratings service that may always rate and whose Save LCM refuses with the chat-first rule.
class _Refusing implements ServiceRatingsApi {
  @override
  Future<ServiceRatingsAnswer> load(String serviceId, {String? cursor}) async => ServiceRatingsLoaded(
        ServiceRatingsPage(
          serviceId: serviceId,
          summary: null,
          ratings: const <ServiceRating>[],
          mayRate: true,
          mayReport: false,
        ),
      );

  @override
  Future<Outcome> rate(String serviceId, {required int stars, String? body}) async =>
      NotAllowed(rateRefusalWords(RateRefusal.chatFirst));

  @override
  Future<Outcome> report(String ratingId) async => const Succeeded();
}

void main() {
  group('on a phone', () {
    testOnPhone('a student with no chat: the rating in words, what students wrote, and "message the owner first"', (
      WidgetTester tester,
    ) async {
      await openFlyer(tester, demoStudentId, 'b20');
      expect(tester.widget<RatingLine>(find.descendant(of: keyed('flyer-rating'), matching: find.byType(RatingLine)))
          .words, '4.9 from 7 students');
      await openRatings(tester);
      expect(words(tester, 'flyer-rate-chat-first'), chatFirstWords('Gedalya Hoffer'));
      expect(keyed('flyer-rate'), findsNothing);
      // Seven ratings, newest first, each with its stars in words and no name anywhere.
      final List<String> ids = listed(tester);
      expect(ids, hasLength(7));
      expect(find.textContaining('Got me through the Calc II', skipOffstage: false), findsOneWidget);
      expect(find.textContaining('Moshe Kaplowitz', skipOffstage: false), findsNothing);
      expect(find.textContaining('moshe.kaplowitz', skipOffstage: false), findsNothing);
      expect(keyed('flyer-rating-report-${ids.first}'), findsNothing, reason: 'only the owner reports');
      // Each says its stars in words and the month only, never whether it was changed.
      final ServiceRating newest = (await containerOf(tester).read(serviceRatingsApiProvider).load('b20')
              as ServiceRatingsLoaded)
          .page
          .ratings
          .first;
      expect(find.text(serviceRatingLine(newest), skipOffstage: false), findsWidgets);
      expect(serviceRatingLine(newest), '5 stars, Excellent · ${monthWords(newest.updatedAt)}');
      expect(find.textContaining('(changed)', skipOffstage: false), findsNothing);
      // The page shows the service's rating only: not the owner's own as a person.
      expect(keyed('flyer-owner-rating'), findsNothing);
      expect(find.byType(RatingLine, skipOffstage: false), findsOneWidget);
    });

    testOnPhone('going from one service to another under the same flyer shows the second one\'s ratings', (
      WidgetTester tester,
    ) async {
      await openFlyer(tester, demoStudentId, 'b20');
      await openRatings(tester);
      expect(listed(tester), hasLength(7));
      // Another address, the way a link or Back and Forward change it: the same flyer page, another service.
      containerOf(tester).read(appRouterProvider).go(RoutePaths.service('b09'));
      await tester.pumpAndSettle();
      expect(words(tester, 'flyer-name'), 'Late Night Deli Run');
      expect(tester.widget<RatingLine>(find.descendant(of: keyed('flyer-rating'), matching: find.byType(RatingLine)))
          .words, '4.5 from 4 students');
      // It starts folded again: the second service's ratings open on their own press.
      expect(listed(tester), isEmpty);
      await openRatings(tester);
      expect(listed(tester), hasLength(4));
      expect(keyed('flyer-rate-removed'), findsOneWidget);
      expect(keyed('flyer-rate-chat-first'), findsNothing);
      // And back again.
      containerOf(tester).read(appRouterProvider).go(RoutePaths.service('b20'));
      await tester.pumpAndSettle();
      await openRatings(tester);
      expect(listed(tester), hasLength(7));
      expect(keyed('flyer-rate-chat-first'), findsOneWidget);
    });

    testOnPhone('the service staff removed the student\'s rating of: it says so, and offers no way to rate', (
      WidgetTester tester,
    ) async {
      await openFlyer(tester, demoStudentId, 'b09');
      await openRatings(tester);
      expect(words(tester, 'flyer-rate-removed'), removedRatingWords(demoRemovedReason));
      expect(keyed('flyer-rate'), findsNothing);
      expect(keyed('flyer-rate-mine'), findsNothing);
    });

    testOnPhone('may rate → the sheet: stars with their words, the text and its count, Save; then Change', (
      WidgetTester tester,
    ) async {
      await openFlyer(tester, demoOwnerId, 'b01');
      await openRatings(tester);
      // A quiet button as wide as its words, not a second solid one under Message.
      expect(find.descendant(of: keyed('flyer-rate'), matching: find.byType(MainButton)), findsNothing);
      await tapOnPaper(tester, 'flyer-rate');
      expect(words(tester, 'rate-title'), 'Rate Fade Street');
      expect(find.text(rateWhoSeesWords), findsOneWidget);
      expect(words(tester, 'rate-stars-words'), rateTapAStarWords);
      expect(words(tester, 'rate-count'), '0 of 300');
      expect(mainButtonIsOn(tester, 'rate-save'), isFalse, reason: 'no star chosen yet');
      expect(keyed('rate-replaces'), findsNothing);

      await tester.tap(keyed('rate-star-4'));
      await tester.pumpAndSettle();
      expect(words(tester, 'rate-stars-words'), '4 stars, Very good');
      await tester.enterText(keyed('rate-text'), 'Clean fade.');
      await tester.pumpAndSettle();
      expect(words(tester, 'rate-count'), '11 of 300');
      // Too long: the box says so, and Save waits.
      await tester.enterText(keyed('rate-text'), 'a' * 301);
      await tester.pumpAndSettle();
      expect(keyed('rate-error-text'), findsOneWidget);
      expect(mainButtonIsOn(tester, 'rate-save'), isFalse);
      await tester.enterText(keyed('rate-text'), 'Clean fade, on time.');
      await tester.pumpAndSettle();
      expect(mainButtonIsOn(tester, 'rate-save'), isTrue);
      await tapInSheet(tester, 'rate-save');
      expect(find.byType(RateServiceSheet), findsNothing);
      expect(find.text(ratingSavedWords), findsOneWidget);
      await toastGone(tester);

      // Already rated: his stars and words, with Change; the service now counts six, and his own rating is not
      // listed a second time under his box.
      expect(keyed('flyer-rate-mine'), findsOneWidget);
      expect(listed(tester), hasLength(5));
      expect(find.text(keepLastTwo('Clean fade, on time.'), skipOffstage: false), findsOneWidget);
      expect(find.descendant(of: keyed('flyer-rate-mine'), matching: find.text(keepLastTwo('Clean fade, on time.'))),
          findsOneWidget);
      expect(tester.widget<RatingLine>(find.descendant(of: keyed('flyer-rating'), matching: find.byType(RatingLine)))
          .words, '4.5 from 6 students');
      await tapOnPaper(tester, 'flyer-rate-change');
      expect(words(tester, 'rate-title'), 'Change your rating of Fade Street');
      expect(words(tester, 'rate-replaces'), rateReplacesWords);
      expect(words(tester, 'rate-stars-words'), '4 stars, Very good');
      await tapInSheet(tester, 'rate-star-5');
      await tapInSheet(tester, 'rate-save');
      await toastGone(tester);
      expect(tester.widget<RatingLine>(find.descendant(of: keyed('flyer-rating'), matching: find.byType(RatingLine)))
          .words, '4.7 from 6 students', reason: 'one voice: still six');
    });

    testOnPhone('LCM\'s refusal lands in plain words under the button, and Save stays grey', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        sessionId: demoOwnerId,
        clock: () => dashNow,
        overrides: [serviceRatingsApiProvider.overrideWith((Ref ref) => _Refusing())],
      );
      await openAddress(tester, RoutePaths.service('b01'));
      await openRatings(tester);
      await tapOnPaper(tester, 'flyer-rate');
      await tapInSheet(tester, 'rate-star-3');
      await tapInSheet(tester, 'rate-save');
      expect(find.descendant(of: keyed('rate-problem'), matching: find.text(rateRefusalWords(RateRefusal.chatFirst))),
          findsOneWidget);
      expect(mainButtonIsOn(tester, 'rate-save'), isFalse);
    });

    testOnPhone('the owner on his own service: no rating block, Report on each rating, then "Reported"', (
      WidgetTester tester,
    ) async {
      await openFlyer(tester, demoOwnerId, 'p01');
      await openRatings(tester);
      expect(keyed('flyer-rate'), findsNothing);
      expect(keyed('flyer-rate-chat-first'), findsNothing);
      final List<String> ids = listed(tester);
      expect(ids, hasLength(3));
      // The newest is the one he reported already.
      expect(keyed('flyer-rating-reported-${ids.first}'), findsOneWidget);
      final double before = tester.getSize(keyed('flyer-rating-${ids[1]}')).height;
      // Report asks first; Cancel reports nothing.
      await tapOnPaper(tester, 'flyer-rating-report-${ids[1]}');
      expect(find.text(reportRatingQuestion), findsOneWidget);
      expect(find.text(reportRatingExplained), findsOneWidget);
      // The question quotes the rating it is about: its stars in words and its month, as its line in the list.
      expect(find.descendant(of: keyed('confirm-quote'), matching: find.textContaining('stars, ')), findsOneWidget);
      await tester.tap(keyed('flyer-rating-report-cancel'));
      await tester.pumpAndSettle();
      expect(keyed('flyer-rating-reported-${ids[1]}'), findsNothing);
      await tapOnPaper(tester, 'flyer-rating-report-${ids[1]}');
      await tester.tap(keyed('flyer-rating-report-confirm'));
      await tester.pumpAndSettle();
      expect(keyed('flyer-rating-reported-${ids[1]}'), findsOneWidget);
      expect(find.text(ratingReportedWords), findsOneWidget);
      // The row keeps its height: nothing under it moves.
      expect(tester.getSize(keyed('flyer-rating-${ids[1]}')).height, before);
      await toastGone(tester);
    });

    testOnPhone('the ask: tapping it in the bell opens the service with the rating sheet', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
      await openAddress(tester, RoutePaths.notifications);
      final Finder ask = find.text(ratingAskTitle('Fade Street'));
      expect(ask, findsOneWidget);
      await tester.tap(ask);
      await tester.pumpAndSettle();
      expect(words(tester, 'rate-title'), 'Rate Fade Street');
    });

    testOnPhone('the demo student, after he and the owner both wrote: may rate; a day later he is asked once', (
      WidgetTester tester,
    ) async {
      final DateTime started = dashNow;
      await openFlyer(tester, demoStudentId, 'b20');
      await openRatings(tester);
      expect(keyed('flyer-rate-chat-first'), findsOneWidget);
      await tapOnPaper(tester, 'flyer-message-button');
      await tester.enterText(find.byType(EditableText).last, 'Do you have room on Sunday?');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('message-send')));
      // The message goes, and the simulated owner answers a few seconds later.
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      final ProviderContainer c = containerOf(tester);
      final ServiceRatingsPage page =
          (await c.read(serviceRatingsApiProvider).load('b20') as ServiceRatingsLoaded).page;
      expect(page.mayRate, isTrue);

      // Not asked yet: the chat began moments ago.
      c.read(demoServiceRatingsProvider.notifier).askWhenDue();
      bool asked() => c.read(myNotificationsProvider).any(
            (n) => isRatingAsk(n, RoutePaths.rateService('b20')),
          );
      expect(asked(), isFalse);
      // A day and an hour later: asked, once.
      dashNow = started.add(const Duration(days: 1, hours: 1));
      c.read(demoServiceRatingsProvider.notifier).askWhenDue();
      c.read(demoServiceRatingsProvider.notifier).askWhenDue();
      expect(c.read(myNotificationsProvider).where((n) => isRatingAsk(n, RoutePaths.rateService('b20'))),
          hasLength(1));
      dashNow = started;
    });
  });

  group('in a laptop\'s window', () {
    testOnDesktop('the rating sheet is a dialog in the middle of the window, not a phone sheet', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
      await useWindow(tester, laptopWindow);
      await openAddress(tester, RoutePaths.service('b01'));
      await openRatings(tester);
      // The ratings keep to a reading width on the wide paper.
      expect(tester.getSize(keyed('flyer-ratings')).width, lessThanOrEqualTo(AppDesk.readingWidth));
      expect(tester.getSize(keyed('flyer-paper')).width, greaterThan(AppDesk.readingWidth));
      // "Rate this service" is as wide as its words, not as wide as the column it sits in. (It was measured against
      // the Message button while that ran the paper's whole width. In the students' laptop frame Message is on the
      // sheet beside the flyer, as wide as its own words, so the column the button sits in is the yardstick now: the
      // ratings' own, which is as wide as the flyer's words.)
      expect(
        tester.getSize(keyed('flyer-rate')).width,
        lessThan(tester.getSize(keyed('flyer-ratings')).width / 2),
      );
      // Message too is as wide as its words, not as wide as the sheet it is on.
      expect(
        tester.getSize(keyed('flyer-message-button')).width,
        lessThan(tester.getSize(keyed('flyer-side')).width - 2 * BoardSidePaper.padding),
      );
      await tapOnPaper(tester, 'flyer-rate');
      expect(find.byType(RateServiceSheet), findsOneWidget);
      expect(find.ancestor(of: find.byType(RateServiceSheet), matching: find.byType(DashDesktop)), findsOneWidget);
      // The dialog's buttons: Cancel and Save side by side.
      expect(tester.widget<DeskButton>(keyed('rate-save')).onTap, isNull);
      await tester.tap(keyed('rate-star-2'));
      await tester.pumpAndSettle();
      expect(words(tester, 'rate-stars-words'), '2 stars, Fair');
      expect(tester.widget<DeskButton>(keyed('rate-save')).onTap, isNotNull);
      await tester.tap(keyed('rate-save'));
      await tester.pumpAndSettle();
      expect(find.byType(RateServiceSheet), findsNothing);
      expect(containerOf(tester).read(serviceRatingSummaryProvider('b01'))!.count, 6);
      await toastGone(tester);
      expect(starsInWords(2), '2 stars, Fair');
    });
  });
}
