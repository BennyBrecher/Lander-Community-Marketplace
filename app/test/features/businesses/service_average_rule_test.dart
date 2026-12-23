// A service's average stays hidden until it has enough ratings (Benny, 2026-12-16: "i say we should hide average until
// 3rd yeah"). "Enough" is the spotlight's own rule, "Ratings for the spotlight" (3 unless a developer changes it), so
// the two never disagree. Below it a student sees how many ratings ("2 ratings") and can still open and read each one.
// Checked here in the practice build, at 0, 1, 2 and 3 ratings, on a 390-wide phone and in a 1280-wide laptop window,
// with the words drawn in Roboto (support/real_font.dart) so "nothing cut" means what a reader would see: the Service
// Hub's cards, the folded Ratings row on a service's page, Home's service results (which show no rating line) and the
// Bookmarks page's Services tab (which shows the Hub's line since 2026-12-17: the count, and the average only from
// the rule's number). The rule set to another number moves the line with it. The owner's own
// views (the business dashboard and My services on Account) keep the true average at any count. The server build is
// checked in test_server/service_average_rule_test.dart.
//
// ON A CARD ON A PHONE the average is written short, "4.7 · 3 ratings" (2026-12-16): the sentence the rest of the app
// uses, "4.7 from 3 students", is about 115 points wide and a card's line on a 390-wide iPhone is 105, so it ended in
// "…". The count keeps its words ("2 ratings" below the rule, "4.7 · 3 ratings" from it), VoiceOver still hears the
// whole sentence, and a laptop's cards, which have the room, say what they said. Checked from 375 to 440 wide.
//
// Also here, the two buttons that now say what they do (Benny, 2026-12-16): a new Looking For request's main button
// says "Post request" (an edit's says "Save changes", as the listing form's does), and the question before deleting
// a listing says "Delete", from the edit form and from the My listings table, with "Keep it" beside it.
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/rating_line.dart';
import 'package:lcm/features/auth/data/demo_sales.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/demo_service_ratings.dart';
import 'package:lcm/features/businesses/data/service_ratings_providers.dart';
import 'package:lcm/features/businesses/presentation/service_ratings_section.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// The service the counts are set on: Screen Doctor, which the practice copy starts with two ratings (5 and 5).
const String service = 'b13';

/// The narrow phone and the laptop window the brief names.
const Size narrowPhone = Size(390, 844);
const Size laptop = Size(1280, 800);

/// What students see of [service] at each count, with the rule at its default of 3. A third rating of 4 stars makes
/// the average (5 + 5 + 4) / 3 = 4.7.
const Map<int, String> shownAt = <int, String>{1: '1 rating', 2: '2 ratings', 3: '4.7 from 3 students'};

/// The same on a Service Hub card on a phone, where the average is written short.
const Map<int, String> shownOnPhoneCard = <int, String>{1: '1 rating', 2: '2 ratings', 3: '4.7 · 3 ratings'};

/// Every phone width the cards are checked at, narrowest first (iPhone SE to iPhone 17 Pro Max).
const List<Size> phoneSizes = <Size>[
  Size(375, 667),
  narrowPhone,
  Size(393, 852),
  Size(402, 874),
  Size(430, 932),
  Size(440, 956),
];

/// Leaves [serviceId] with exactly [count] ratings that count: the newest are removed by staff (a removed rating no
/// longer counts), or students who never rated it add ratings of 4 stars.
void useRatings(ProviderContainer c, String serviceId, int count) {
  final DemoServiceRatingsStore store = c.read(demoServiceRatingsProvider.notifier);
  List<DemoServiceRating> counted() => <DemoServiceRating>[
        for (final DemoServiceRating r in c.read(demoServiceRatingsProvider))
          if (r.serviceId == serviceId && !r.removed) r,
      ];
  while (counted().length > count) {
    store.remove(counted().last.id, reason: 'Test.', by: 'staff');
  }
  int extra = 0;
  while (counted().length < count) {
    store.rate(serviceId: serviceId, raterId: 'extra-rater-${extra++}', stars: 4);
  }
}

/// Opens the app as [accountId] at [size]: a phone of that size, or a laptop's window.
Future<void> openAt(WidgetTester tester, Size size, {String accountId = demoStudentId}) async {
  await pumpApp(tester, sessionId: accountId, clock: () => dashNow);
  if (size.width < 700) {
    tester.view.physicalSize = size * phonePixelRatio;
    await tester.pumpAndSettle();
  } else {
    await useWindow(tester, size);
  }
}

/// Goes to a tab's page, as the tab bar or the rail would.
Future<void> goTo(WidgetTester tester, String address) async {
  containerOf(tester).read(appRouterProvider).go(address);
  await tester.pumpAndSettle();
}

/// The words of the rating line inside [key].
String ratingIn(WidgetTester tester, String key) =>
    tester.widget<RatingLine>(find.descendant(of: keyed(key), matching: find.byType(RatingLine))).words;

/// Every bit of text under [where] that ends cut ("…" or lines left out).
List<String> cutIn(Finder where) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines) (e.widget as RichText).text.toPlainText(),
    ];

/// True when [inner] lies wholly inside [outer] (half a point of rounding allowed).
bool inside(Rect inner, Rect outer) =>
    inner.left >= outer.left - 0.5 &&
    inner.top >= outer.top - 0.5 &&
    inner.right <= outer.right + 0.5 &&
    inner.bottom <= outer.bottom + 0.5;

/// The ratings listed under the opened row, top to bottom.
List<String> listed(WidgetTester tester) =>
    <String>[for (final String id in rowIds(tester, 'flyer-rating-')) if (id.startsWith('rating-')) id];

/// Every text on screen that shows an average "from N students" for [count] ratings.
Finder averageFor(int count) => find.textContaining('from $count student', skipOffstage: false);

void main() {
  setUpAll(loadRealFontOnPhone);
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  group('the words', () {
    test('the average shows from the rule\'s number of ratings; below it, how many, in words', () {
      const RatingSummary one = RatingSummary(average: 5, count: 1);
      const RatingSummary two = RatingSummary(average: 4.5, count: 2);
      const RatingSummary three = RatingSummary(average: 14 / 3, count: 3);
      expect(ShownServiceRating.of(null, least: 3), isNull);
      expect(ShownServiceRating.of(one, least: 3)!.words, '1 rating');
      expect(ShownServiceRating.of(one, least: 3)!.spoken, '1 rating, too few for an average yet');
      expect(ShownServiceRating.of(two, least: 3)!.words, '2 ratings');
      expect(ShownServiceRating.of(three, least: 3)!.words, '4.7 from 3 students');
      expect(ShownServiceRating.of(three, least: 3)!.spoken, 'Rated 4.7 out of 5 by 3 students');
      // The rule set to another number moves the line with it.
      expect(ShownServiceRating.of(one, least: 1)!.words, '5.0 from 1 student');
      expect(ShownServiceRating.of(two, least: 2)!.words, '4.5 from 2 students');
      expect(ShownServiceRating.of(three, least: 4)!.words, '3 ratings');
    });

    test('on a card on a phone the average is written short, and the count keeps its words', () {
      const RatingSummary one = RatingSummary(average: 5, count: 1);
      const RatingSummary two = RatingSummary(average: 4.5, count: 2);
      const RatingSummary three = RatingSummary(average: 14 / 3, count: 3);
      const RatingSummary many = RatingSummary(average: 4.94, count: 120);
      expect(ShownServiceRating.of(one, least: 3)!.cardWords, '1 rating');
      expect(ShownServiceRating.of(two, least: 3)!.cardWords, '2 ratings');
      expect(ShownServiceRating.of(three, least: 3)!.cardWords, '4.7 · 3 ratings');
      expect(ShownServiceRating.of(many, least: 3)!.cardWords, '4.9 · 120 ratings');
      expect(ShownServiceRating.of(one, least: 1)!.cardWords, '5.0 · 1 rating');
      expect(ShownServiceRating.of(three, least: 4)!.cardWords, '3 ratings');
      // What VoiceOver says does not get shorter.
      expect(ShownServiceRating.of(three, least: 3)!.spoken, 'Rated 4.7 out of 5 by 3 students');
    });
  });

  for (final Size size in <Size>[narrowPhone, laptop]) {
    final String where =
        size == laptop ? 'in a ${size.width.toInt()}-wide window' : 'on a ${size.width.toInt()}-wide phone';
    final void Function(String, Future<void> Function(WidgetTester)) testAt =
        size == laptop ? testOnDesktop : testOnPhone;

    group(where, () {
      for (final int count in <int>[0, 1, 2, 3]) {
        final String? onCard = size == laptop ? shownAt[count] : shownOnPhoneCard[count];
        testAt('the Service Hub\'s card at $count ratings: ${onCard ?? 'no rating line'}, nothing cut', (
          WidgetTester tester,
        ) async {
          await openAt(tester, size);
          useRatings(containerOf(tester), service, count);
          await goTo(tester, RoutePaths.services);
          expect(keyed('business-$service'), findsOneWidget);
          if (count == 0) {
            expect(keyed('business-rating-$service'), findsNothing);
          } else {
            expect(tester.widget<RatingLine>(keyed('business-rating-$service')).words, onCard);
            // The line sits inside its card, above the owner's name, and nothing on the card is cut.
            final Rect card = tester.getRect(keyed('business-$service'));
            final Rect line = tester.getRect(keyed('business-rating-$service'));
            expect(inside(line, card), isTrue, reason: 'line $line, card $card');
            final Rect owner = tester.getRect(find.descendant(
                of: keyed('business-$service'), matching: find.textContaining('Benzion Farkas', skipOffstage: false)));
            expect(line.bottom, lessThanOrEqualTo(owner.top + 0.5));
          }
          // Nothing on the card is cut, the average's own words included. (Until the card wrote them short, "4.7 from
          // 3 students" ended in "…" on the narrow phone, and this check let that one line through.)
          expect(cutIn(keyed('business-$service')), isEmpty);
          // No average for it anywhere on the board below the rule.
          if (count < 3) expect(averageFor(count), findsNothing);
          // The TOP RATED card is the spotlight, which needs the same number: its average shows.
          expect(tester.widget<RatingLine>(keyed('featured-rating')).words,
              size == laptop ? '4.9 from 7 students' : '4.9 · 7 ratings');
          expect(cutIn(keyed('business-featured')), isEmpty);
          expect(tester.takeException(), isNull);
        });

        testAt('a service\'s page at $count ratings: the folded row says '
            '"${shownAt[count] ?? noRatingsYetWords}", and opening it lists each rating', (WidgetTester tester) async {
          await openAt(tester, size);
          useRatings(containerOf(tester), service, count);
          await openAddress(tester, RoutePaths.service(service));
          if (count == 0) {
            expect(find.descendant(of: keyed('flyer-rating'), matching: find.text(noRatingsYetWords)), findsOneWidget);
          } else {
            expect(ratingIn(tester, 'flyer-rating'), shownAt[count]);
            final SemanticsHandle handle = tester.ensureSemantics();
            expect(
              tester.getSemantics(keyed('flyer-ratings-row')).getSemanticsData().label,
              count < 3
                  ? 'Ratings, ${shownAt[count]}, too few for an average yet'
                  : 'Ratings, Rated 4.7 out of 5 by 3 students',
            );
            handle.dispose();
            expect(cutIn(keyed('flyer-ratings-row')), isEmpty);
            // The way to the ratings stays: each one can still be read.
            await tester.ensureVisible(keyed('flyer-ratings-fold'));
            await tester.pumpAndSettle();
            await tester.tap(keyed('flyer-ratings-fold'));
            await tester.pumpAndSettle();
            expect(listed(tester), hasLength(count));
            expect(cutIn(keyed('flyer-ratings')), isEmpty);
          }
          if (count < 3) expect(averageFor(count), findsNothing);
          expect(tester.takeException(), isNull);
        });
      }

      testAt('the rule set to 2: a service with 2 ratings shows its average; set to 5, one with 3 does not', (
        WidgetTester tester,
      ) async {
        await openAt(tester, size);
        final ProviderContainer c = containerOf(tester);
        useRatings(c, service, 2);
        c.read(spotlightMinRatingsProvider.notifier).set(2);
        await goTo(tester, RoutePaths.services);
        expect(tester.widget<RatingLine>(keyed('business-rating-$service')).words,
            size == laptop ? '5.0 from 2 students' : '5.0 · 2 ratings');
        await openAddress(tester, RoutePaths.service(service));
        expect(ratingIn(tester, 'flyer-rating'), '5.0 from 2 students');

        useRatings(c, service, 3);
        c.read(spotlightMinRatingsProvider.notifier).set(5);
        await tester.pumpAndSettle();
        expect(ratingIn(tester, 'flyer-rating'), '3 ratings');
        expect(tester.widget<RatingLine>(keyed('business-rating-$service')).words, '3 ratings');
        expect(tester.takeException(), isNull);
      });

      testAt('Home\'s service results and the Bookmarks page\'s Services tab show no average below the rule', (
        WidgetTester tester,
      ) async {
        await openAt(tester, size);
        final ProviderContainer c = containerOf(tester);
        useRatings(c, service, 2);
        final BookmarkedBusinessIds ids = c.read(bookmarkedBusinessIdsProvider.notifier);
        if (!ids.isBookmarked(service)) ids.toggle(service);
        await goTo(tester, RoutePaths.home);
        await typeIn(tester, 'home-search-field', 'Screen Doctor');
        expect(keyed('result-service-$service'), findsOneWidget);
        expect(find.descendant(of: keyed('result-service-$service'), matching: find.byType(RatingLine)), findsNothing);
        expect(averageFor(2), findsNothing);

        await goTo(tester, RoutePaths.bookmarks);
        await tester.tap(keyed('bookmarks-tab-services'));
        await tester.pumpAndSettle();
        expect(keyed('bookmarked-service-$service'), findsOneWidget);
        // The Service Hub's line: with two ratings, the count only.
        expect(
          find.descendant(of: keyed('bookmarked-service-$service'), matching: find.textContaining('2 ratings')),
          findsOneWidget,
        );
        expect(averageFor(2), findsNothing);
        expect(tester.takeException(), isNull);
      });
    });
  }

  group('a card\'s rating line is whole on every phone, 375 to 440 wide', () {
    for (final Size size in phoneSizes) {
      // 3 ratings is the fewest that show an average; 12 and 120 make the line as long as a campus will see it.
      for (final int count in <int>[2, 3, 12, 120]) {
        testOnPhone('${size.width.toInt()} wide, $count ratings: the card\'s line and the TOP RATED card\'s line are '
            'whole, and VoiceOver hears the whole sentence', (WidgetTester tester) async {
          await openAt(tester, size);
          useRatings(containerOf(tester), service, count);
          await goTo(tester, RoutePaths.services);
          await tester.ensureVisible(keyed('business-$service'));
          await tester.pumpAndSettle();

          final RatingLine line = tester.widget<RatingLine>(keyed('business-rating-$service'));
          final ShownServiceRating shown = containerOf(tester).read(shownServiceRatingProvider(service))!;
          expect(line.words, shown.cardWords);
          expect(line.words, count < 3 ? '$count ratings' : endsWith(' · $count ratings'));
          expect(line.words, isNot(contains('student')));
          // Whole: no "…" anywhere on the card, and the line's words are as wide as they need.
          expect(cutIn(keyed('business-$service')), isEmpty);
          final Finder words = find.descendant(of: keyed('business-rating-$service'), matching: find.text(line.words));
          final RenderParagraph drawn = tester.renderObject<RenderParagraph>(words);
          expect(drawn.size.width, greaterThanOrEqualTo(drawn.getMaxIntrinsicWidth(double.infinity) - 0.01));
          // Inside the card, with its star. (The card hangs a little crooked, so this is the box around it.)
          final Rect card = tester.getRect(keyed('business-$service'));
          final Rect row = tester.getRect(keyed('business-rating-$service'));
          expect(inside(row, card), isTrue, reason: 'line $row, card $card');

          // The TOP RATED card (Calc Clinic, 7 ratings): the same short words, whole beside "TOP RATED".
          await tester.ensureVisible(keyed('business-featured'));
          await tester.pumpAndSettle();
          expect(tester.widget<RatingLine>(keyed('featured-rating')).words, '4.9 · 7 ratings');
          expect(cutIn(keyed('business-featured')), isEmpty);

          // A screen reader hears the sentence, not the short words.
          final SemanticsHandle handle = tester.ensureSemantics();
          final String heard = tester
              .getSemantics(find.ancestor(of: keyed('business-$service'), matching: find.byType(Semantics)).first)
              .getSemanticsData()
              .label;
          expect(heard, contains(shown.spoken));
          if (count >= 3) expect(heard, contains(' out of 5 by $count students'));
          handle.dispose();
          expect(tester.takeException(), isNull);
        });
      }
    }

    testOnDesktop('a laptop\'s cards say what they said: "4.7 from 3 students" and "4.9 from 7 students"', (
      WidgetTester tester,
    ) async {
      await openAt(tester, laptop);
      useRatings(containerOf(tester), service, 3);
      await goTo(tester, RoutePaths.services);
      expect(tester.widget<RatingLine>(keyed('business-rating-$service')).words, '4.7 from 3 students');
      expect(tester.widget<RatingLine>(keyed('featured-rating')).words, '4.9 from 7 students');
      expect(cutIn(keyed('business-$service')), isEmpty);
      expect(cutIn(keyed('business-featured')), isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  // One quiet line inside the opened Ratings part says why a count shows and no average (Benny, 2026-12-20: "dont
  // make it too in the face of the user"). Students only; never on the folded row.
  group('the line saying why the average is hidden', () {
    test('its words follow the rule\'s number', () {
      expect(averageShowsFromWords(3), 'An average shows once a service has 3 ratings.');
      const RatingSummary two = RatingSummary(average: 5, count: 2);
      expect(ShownServiceRating.of(two, least: 3)!.whyNoAverage, 'An average shows once a service has 3 ratings.');
      expect(ShownServiceRating.of(two, least: 4)!.whyNoAverage, 'An average shows once a service has 4 ratings.');
      expect(ShownServiceRating.of(two, least: 2)!.whyNoAverage, isNull);
    });

    /// Opens [serviceId]'s page as [accountId] at [size] with [count] ratings, and opens its Ratings part.
    Future<void> openRatings(WidgetTester tester, int count,
        {Size size = narrowPhone, String serviceId = service, String accountId = demoStudentId}) async {
      await openAt(tester, size, accountId: accountId);
      useRatings(containerOf(tester), serviceId, count);
      await openAddress(tester, RoutePaths.service(serviceId));
      await tester.ensureVisible(keyed('flyer-ratings-fold'));
      await tester.pumpAndSettle();
      await tester.tap(keyed('flyer-ratings-fold'));
      await tester.pumpAndSettle();
    }

    final Finder why = keyed('flyer-ratings-why-no-average');

    for (final int count in <int>[1, 2]) {
      testOnPhone('at $count of 3 ratings a student reads it once the part is opened, not on the folded row', (
        WidgetTester tester,
      ) async {
        await openAt(tester, narrowPhone);
        useRatings(containerOf(tester), service, count);
        await openAddress(tester, RoutePaths.service(service));
        expect(why, findsNothing);
        expect(ratingIn(tester, 'flyer-rating'), shownAt[count]);
        await tester.ensureVisible(keyed('flyer-ratings-fold'));
        await tester.pumpAndSettle();
        await tester.tap(keyed('flyer-ratings-fold'));
        await tester.pumpAndSettle();
        expect(tester.widget<Text>(why).data, 'An average shows once a service has 3 ratings.');
        expect(tester.widget<Text>(why).style, AppType.caption);
        expect(listed(tester), hasLength(count));
        expect(tester.takeException(), isNull);
      });
    }

    testOnPhone('not at 0 ratings, nor at 3 when the average shows', (WidgetTester tester) async {
      await openAt(tester, narrowPhone);
      final ProviderContainer c = containerOf(tester);
      useRatings(c, service, 3);
      await openAddress(tester, RoutePaths.service(service));
      await tester.ensureVisible(keyed('flyer-ratings-fold'));
      await tester.pumpAndSettle();
      await tester.tap(keyed('flyer-ratings-fold'));
      await tester.pumpAndSettle();
      expect(keyed('flyer-ratings-open'), findsOneWidget);
      expect(why, findsNothing);
      useRatings(c, service, 0);
      await tester.pumpAndSettle();
      expect(find.descendant(of: keyed('flyer-rating'), matching: find.text(noRatingsYetWords)), findsOneWidget);
      expect(why, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testOnPhone('the rule set to 4 says 4; set to 2, a service with 2 ratings shows its average and no line', (
      WidgetTester tester,
    ) async {
      await openRatings(tester, 2);
      final ProviderContainer c = containerOf(tester);
      c.read(spotlightMinRatingsProvider.notifier).set(4);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(why).data, 'An average shows once a service has 4 ratings.');
      c.read(spotlightMinRatingsProvider.notifier).set(2);
      await tester.pumpAndSettle();
      expect(ratingIn(tester, 'flyer-rating'), '5.0 from 2 students');
      expect(why, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testOnPhone('not for the owner on his own service\'s page', (WidgetTester tester) async {
      await openRatings(tester, 2, serviceId: 'p01', accountId: demoOwnerId);
      expect(keyed('flyer-ratings-open'), findsOneWidget);
      expect(why, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testOnPhone('not for staff', (WidgetTester tester) async {
      await openRatings(tester, 2, accountId: demoStaffId);
      expect(keyed('flyer-ratings-open'), findsOneWidget);
      expect(why, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testOnPhone('one whole line on a 375-wide phone', (WidgetTester tester) async {
      await openRatings(tester, 2, size: const Size(375, 667));
      final RenderParagraph drawn =
          tester.renderObject<RenderParagraph>(find.descendant(of: why, matching: find.byType(RichText)));
      // One line: as tall as one line of the caption style.
      expect(drawn.size.height, closeTo(AppType.caption.fontSize! * AppType.caption.height!, 0.5));
      expect(cutIn(why), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testOnDesktop('in a 1280-wide window too', (WidgetTester tester) async {
      await openRatings(tester, 1, size: laptop);
      expect(tester.widget<Text>(why).data, 'An average shows once a service has 3 ratings.');
      expect(tester.takeException(), isNull);
    });
  });

  group('the owner\'s own views keep the true average at any count', () {
    for (final int count in <int>[1, 2]) {
      testOnPhone('the business dashboard on a phone, his service at $count', (WidgetTester tester) async {
        await openBusinessPhone(
          tester,
          before: () async => useRatings(containerOf(tester), 'p01', count),
        );
        expect(ratingIn(tester, 'biz-services-list-rating-p01'), contains(' from $count student'));
        expect(tester.takeException(), isNull);
      });

      testOnDesktop('the business dashboard and My services on Account at 1280, his service at $count', (
        WidgetTester tester,
      ) async {
        await openBusinessDesktop(
          tester,
          size: laptop,
          before: () async => useRatings(containerOf(tester), 'p01', count),
        );
        final List<String?> cell = <String?>[
          for (final Element e
              in find.descendant(of: keyed('biz-services-list-rating-p01'), matching: find.byType(Text)).evaluate())
            (e.widget as Text).data,
        ];
        expect(cell.first, contains(' from $count student'));

        await goTo(tester, RoutePaths.account);
        await tester.ensureVisible(keyed('account-service-rating-p01'));
        await tester.pumpAndSettle();
        expect(ratingIn(tester, 'account-service-rating-p01'), contains(' from $count student'));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the buttons say what they do', () {
    for (final Size size in <Size>[narrowPhone, laptop]) {
      final bool desk = size == laptop;
      final void Function(String, Future<void> Function(WidgetTester)) testAt = desk ? testOnDesktop : testOnPhone;

      testAt('${size.width.toInt()} wide: a new request\'s button says "Post request", whole', (
        WidgetTester tester,
      ) async {
        await openAt(tester, size);
        await openAddress(tester, RoutePaths.newBounty);
        expect(find.descendant(of: keyed('bounty-submit'), matching: find.text('Post request')), findsOneWidget);
        expect(find.descendant(of: keyed('bounty-submit'), matching: find.text('Confirm')), findsNothing);
        expect(cutIn(keyed('bounty-submit')), isEmpty);
        expect(tester.takeException(), isNull);
      });

      testAt('${size.width.toInt()} wide: deleting a listing asks with "Delete" and "Keep it", from the form and '
          '${desk ? 'from the My listings table' : 'nowhere else'}', (WidgetTester tester) async {
        await openAt(tester, size);
        await openAddress(tester, RoutePaths.editListing(demoShelfListingId));
        await tester.tap(keyed('post-delete'));
        await tester.pumpAndSettle();
        expect(find.descendant(of: keyed('delete-confirm'), matching: find.text('Delete')), findsOneWidget);
        expect(find.descendant(of: keyed('delete-cancel'), matching: find.text('Keep it')), findsOneWidget);
        expect(find.text('Confirm'), findsNothing);
        expect(cutIn(keyed('delete-confirm')), isEmpty);
        await tester.tap(keyed('delete-cancel'));
        await tester.pumpAndSettle();
        if (desk) {
          await goTo(tester, RoutePaths.account);
          await click(tester, 'account-delete-$demoShelfListingId');
          expect(find.descendant(of: keyed('delete-confirm'), matching: find.text('Delete')), findsOneWidget);
          expect(find.descendant(of: keyed('delete-cancel'), matching: find.text('Keep it')), findsOneWidget);
          expect(find.text('Confirm'), findsNothing);
          expect(cutIn(keyed('delete-confirm')), isEmpty);
          await click(tester, 'delete-cancel');
        }
        expect(tester.takeException(), isNull);
      });
    }

    testOnPhone('an edited request\'s button says "Save changes", as an edited listing\'s does', (
      WidgetTester tester,
    ) async {
      await openAt(tester, narrowPhone);
      await openAddress(tester, RoutePaths.newBounty);
      await tester.enterText(keyed('bounty-title'), 'Shofar for Elul');
      await tester.pumpAndSettle();
      await tester.tap(keyed('bounty-kind-item'));
      await tester.pumpAndSettle();
      await tester.enterText(keyed('bounty-details'), "A ram's horn that is kosher.");
      await tester.enterText(keyed('bounty-budget'), '40');
      await tester.pumpAndSettle();
      await tester.ensureVisible(keyed('bounty-submit'));
      await tester.tap(keyed('bounty-submit'));
      await tester.pumpAndSettle();
      final Bounty mine = containerOf(tester).read(openBountiesProvider).first;
      expect(mine.ownerId, demoStudentId);
      await openAddress(tester, RoutePaths.editBounty(mine.id));
      expect(find.descendant(of: keyed('bounty-submit'), matching: find.text('Save changes')), findsOneWidget);
      await openAddress(tester, RoutePaths.editListing(demoShelfListingId));
      expect(find.descendant(of: keyed('post-submit'), matching: find.text('Save changes')), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
