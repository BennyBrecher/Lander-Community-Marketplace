// The ratings on a service's page (the flyer), folded into one row (2026-12-14: everything at once made the page look
// clogged). Folded, the row says the service's rating in words and, at its right, "Ratings" with a chevron; pressing
// it opens the rest in place, and pressing again folds it. It starts open only from the ask to rate the service, and
// it is open after a rating is saved; anywhere else, and on going to another service, it starts folded. A service
// with no ratings still opens if there is something to say about rating it; with nothing at all, the row is plain
// words. While loading the row holds a quiet bar; when loading failed it says so, and opening it says why with Try
// again. Pumped at the six laptop widths and on phones of two sizes, folded and open, nothing cut and nothing under
// the category's stamp (and, on a phone, ending at the paper's margin under the bookmark's white disc).
//
// The words are drawn in Roboto (support/real_font.dart), so "cut" means what a reader would see.
import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/rating_line.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/businesses/data/demo_service_ratings.dart';
import 'package:lcm/features/businesses/data/service_ratings.dart';
import 'package:lcm/features/businesses/data/service_ratings_providers.dart';
import 'package:lcm/features/businesses/presentation/rate_service_sheet.dart';
import 'package:lcm/features/businesses/presentation/service_ratings_section.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// True while the part under the row is open (drawn at all).
bool isOpen() => keyed('flyer-ratings-open').evaluate().isNotEmpty;

/// Brings the row into view and presses it.
Future<void> pressRow(WidgetTester tester) async {
  await tester.ensureVisible(keyed('flyer-ratings-fold'));
  await tester.pumpAndSettle();
  await tester.tap(keyed('flyer-ratings-fold'));
  await tester.pumpAndSettle();
}

/// The ids of the ratings listed, top to bottom.
List<String> listed(WidgetTester tester) =>
    <String>[for (final String id in rowIds(tester, 'flyer-rating-')) if (id.startsWith('rating-')) id];

/// What a screen reader is told about the row.
SemanticsData rowSemantics(WidgetTester tester) => tester.getSemantics(keyed('flyer-ratings-row')).getSemanticsData();

/// Every bit of text under [where] that ends cut ("…" or lines left out).
List<String> cutIn(Finder where) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines) (e.widget as RichText).text.toPlainText(),
    ];

Future<void> openFlyer(WidgetTester tester, String accountId, String serviceId, {List<Override>? overrides}) async {
  await pumpApp(tester, sessionId: accountId, clock: () => dashNow, overrides: overrides ?? const <Override>[]);
  await openAddress(tester, RoutePaths.service(serviceId));
}

/// A ratings service that hands back [page] for every service, or [problem] when one is given.
class _Fixed implements ServiceRatingsApi {
  _Fixed(this.page);

  final ServiceRatingsPage Function(String serviceId) page;
  RatingsProblem? problem;
  Completer<void>? hold;

  @override
  Future<ServiceRatingsAnswer> load(String serviceId, {String? cursor}) async {
    await hold?.future;
    final RatingsProblem? p = problem;
    return p != null ? ServiceRatingsNotLoaded(p) : ServiceRatingsLoaded(page(serviceId));
  }

  @override
  Future<Outcome> rate(String serviceId, {required int stars, String? body}) async => const Succeeded();

  @override
  Future<Outcome> report(String ratingId) async => const Succeeded();
}

/// A service no one rated yet, as [mayRate] / [refusal] say for the student looking.
ServiceRatingsPage Function(String) unrated({bool mayRate = false, RateRefusal? refusal, String? removedReason}) =>
    (String id) => ServiceRatingsPage(
          serviceId: id,
          summary: null,
          ratings: const <ServiceRating>[],
          mayRate: mayRate,
          mayReport: false,
          refusal: refusal,
          removedReason: removedReason,
        );

void main() {
  setUpAll(loadRealFontOnPhone);
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  testOnPhone('the words are drawn in a real font on the phone, not the stand-in', (WidgetTester tester) async {
    await openFlyer(tester, demoStudentId, 'b20');
    // In the stand-in font every letter is as wide as the text is tall: "Ratings" would be 7 x 15 wide.
    final Finder word = find.descendant(of: keyed('flyer-ratings-row'), matching: find.text(ratingsFoldWords));
    expect(tester.getSize(word).width, lessThan(7 * 15 * 0.8));
  });

  testOnPhone('folded by default: one row with the rating and "Ratings", no list, no rate button, no sentence', (
    WidgetTester tester,
  ) async {
    await openFlyer(tester, demoStudentId, 'b20');
    expect(tester.widget<RatingLine>(find.descendant(of: keyed('flyer-rating'), matching: find.byType(RatingLine)))
        .words, '4.9 from 7 students');
    expect(find.descendant(of: keyed('flyer-ratings-row'), matching: find.text(ratingsFoldWords)), findsOneWidget);
    expect(keyed('flyer-ratings-chevron'), findsOneWidget);
    expect(isOpen(), isFalse);
    expect(find.byKey(const Key('flyer-rate-chat-first'), skipOffstage: false), findsNothing);
    expect(keyed('flyer-rate'), findsNothing);
    expect(keyed('flyer-rate-mine'), findsNothing);
    expect(find.textContaining('Got me through the Calc II final.', skipOffstage: false), findsNothing);
    expect(find.text('RATINGS', skipOffstage: false), findsNothing, reason: 'the row is the whole section');
    // The whole row is the button, 44 points tall at least.
    expect(tester.getSize(keyed('flyer-ratings-fold')).height, greaterThanOrEqualTo(AppMetrics.minTapTarget));
    expect(tester.getSize(keyed('flyer-ratings-fold')).width, tester.getSize(keyed('flyer-ratings')).width);
    // A screen reader hears a button, the rating, and that it is folded.
    final SemanticsHandle handle = tester.ensureSemantics();
    final SemanticsData said = rowSemantics(tester);
    expect(said.label, 'Ratings, Rated 4.9 out of 5 by 7 students');
    expect(said.value, 'Collapsed');
    expect(said.flagsCollection.isButton, isTrue);
    expect(said.hasAction(SemanticsAction.tap), isTrue);
    handle.dispose();
  });

  testOnPhone('pressing the row opens the rest in place, own state first; pressing again folds it', (
    WidgetTester tester,
  ) async {
    await openFlyer(tester, demoStudentId, 'b20');
    final double turnsFolded = tester.widget<RotationTransition>(keyed('flyer-ratings-chevron')).turns.value;
    final double folded = tester.getSize(keyed('flyer-ratings')).height;
    await pressRow(tester);
    expect(isOpen(), isTrue);
    expect(tester.getSize(keyed('flyer-ratings')).height, greaterThan(folded));
    // The student's own state comes first, then the ratings, newest first.
    final double sentence = tester.getTopLeft(keyed('flyer-rate-chat-first')).dy;
    final List<String> rows = listed(tester);
    expect(rows, hasLength(7));
    expect(sentence, lessThan(tester.getTopLeft(keyed('flyer-rating-${rows.first}')).dy));
    expect(tester.getTopLeft(keyed('flyer-ratings-fold')).dy, lessThan(sentence), reason: 'under the row');
    // The chevron turned, and the screen reader hears "Expanded".
    expect(tester.widget<RotationTransition>(keyed('flyer-ratings-chevron')).turns.value, isNot(turnsFolded));
    final SemanticsHandle handle = tester.ensureSemantics();
    expect(rowSemantics(tester).value, 'Expanded');
    handle.dispose();

    await pressRow(tester);
    expect(isOpen(), isFalse);
    expect(keyed('flyer-rate-chat-first'), findsNothing);
    expect(tester.getSize(keyed('flyer-ratings')).height, folded);
    expect(tester.widget<RotationTransition>(keyed('flyer-ratings-chevron')).turns.value, turnsFolded);
  });

  testOnPhone('with motion on it grows over the app\'s own time; with Reduce Motion on it is open at once', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, sessionId: demoStudentId, clock: () => dashNow, stillness: false);
    await openAddress(tester, RoutePaths.service('b20'));
    await tester.ensureVisible(keyed('flyer-ratings-fold'));
    await tester.pumpAndSettle();
    final double folded = tester.getSize(keyed('flyer-ratings')).height;
    await tester.tap(keyed('flyer-ratings-fold'));
    await tester.pump();
    await tester.pump(AppMotion.move ~/ 2);
    final double halfway = tester.getSize(keyed('flyer-ratings')).height;
    await tester.pumpAndSettle();
    final double open = tester.getSize(keyed('flyer-ratings')).height;
    expect(halfway, greaterThan(folded));
    expect(halfway, lessThan(open));
    // Folding shows the words until the end, shrinking; then they are gone.
    await tester.tap(keyed('flyer-ratings-fold'));
    await tester.pump();
    await tester.pump(AppMotion.move ~/ 2);
    expect(isOpen(), isTrue);
    expect(tester.getSize(keyed('flyer-ratings')).height, lessThan(open));
    await tester.pumpAndSettle();
    expect(isOpen(), isFalse);
  });

  testOnPhone('reduce motion: one press, and the next frame is already all the way open', (WidgetTester tester) async {
    await openFlyer(tester, demoStudentId, 'b20');
    await tester.ensureVisible(keyed('flyer-ratings-fold'));
    await tester.pumpAndSettle();
    await tester.tap(keyed('flyer-ratings-fold'));
    await tester.pump();
    final double first = tester.getSize(keyed('flyer-ratings')).height;
    await tester.pumpAndSettle();
    expect(tester.getSize(keyed('flyer-ratings')).height, first);
  });

  testOnPhone('opened from the ask to rate it (?rate=1): the sheet, over the ratings already open', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
    await openAddress(tester, RoutePaths.rateService('b01'));
    expect(find.byType(RateServiceSheet), findsOneWidget);
    expect(isOpen(), isTrue);
    expect(keyed('flyer-rate'), findsOneWidget);
  });

  testOnPhone('after saving a rating the ratings are open, with the student\'s own on top', (
    WidgetTester tester,
  ) async {
    await openFlyer(tester, demoOwnerId, 'b01');
    await pressRow(tester);
    await tester.ensureVisible(keyed('flyer-rate'));
    await tester.pumpAndSettle();
    await tester.tap(keyed('flyer-rate'));
    await tester.pumpAndSettle();
    await tapInSheet(tester, 'rate-star-4');
    await tapInSheet(tester, 'rate-save');
    expect(find.text(ratingSavedWords), findsOneWidget);
    await toastGone(tester);
    expect(isOpen(), isTrue);
    expect(keyed('flyer-rate-mine'), findsOneWidget);
    final SemanticsHandle handle = tester.ensureSemantics();
    expect(rowSemantics(tester).value, 'Expanded');
    handle.dispose();
  });

  testOnPhone('saved from the ask: open afterwards too', (WidgetTester tester) async {
    await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
    await openAddress(tester, RoutePaths.rateService('b01'));
    await tapInSheet(tester, 'rate-star-5');
    await tapInSheet(tester, 'rate-save');
    await toastGone(tester);
    expect(isOpen(), isTrue);
    expect(keyed('flyer-rate-mine'), findsOneWidget);
  });

  testOnPhone('going to another service under the same flyer starts it folded, and its own ratings load', (
    WidgetTester tester,
  ) async {
    await openFlyer(tester, demoStudentId, 'b20');
    await pressRow(tester);
    expect(isOpen(), isTrue);
    containerOf(tester).read(appRouterProvider).go(RoutePaths.service('b09'));
    await tester.pumpAndSettle();
    expect(isOpen(), isFalse);
    expect(keyed('flyer-rate-removed'), findsNothing);
    expect(tester.widget<RatingLine>(find.descendant(of: keyed('flyer-rating'), matching: find.byType(RatingLine)))
        .words, '4.5 from 4 students');
    await pressRow(tester);
    expect(keyed('flyer-rate-removed'), findsOneWidget);
    containerOf(tester).read(appRouterProvider).go(RoutePaths.service('b20'));
    await tester.pumpAndSettle();
    expect(isOpen(), isFalse);
  });

  group('a service with no ratings', () {
    for (final (String name, ServiceRatingsPage Function(String) page, String inside) in <(
      String,
      ServiceRatingsPage Function(String),
      String,
    )>[
      ('the student may rate it', unrated(mayRate: true), 'flyer-rate'),
      ('the student must message first', unrated(refusal: RateRefusal.chatFirst), 'flyer-rate-chat-first'),
      (
        'staff removed the student\'s rating',
        unrated(refusal: RateRefusal.removed, removedReason: demoRemovedReason),
        'flyer-rate-removed',
      ),
    ]) {
      testOnPhone('$name: "No ratings yet." with a chevron, and opening it shows that', (WidgetTester tester) async {
        await openFlyer(
          tester,
          demoStudentId,
          'b20',
          overrides: [serviceRatingsApiProvider.overrideWith((Ref ref) => _Fixed(page))],
        );
        expect(find.descendant(of: keyed('flyer-rating'), matching: find.text(noRatingsYetWords)), findsOneWidget);
        expect(keyed('flyer-ratings-chevron'), findsOneWidget);
        expect(keyed(inside), findsNothing);
        await pressRow(tester);
        expect(keyed(inside), findsOneWidget);
      });
    }

    for (final (String name, String accountId, String serviceId) in <(String, String, String)>[
      ('a student with nothing to say about rating it', demoStudentId, 'b20'),
      ('its owner', demoOwnerId, 'p01'),
    ]) {
      testOnPhone('$name: "No ratings yet." alone, no chevron, not a button', (WidgetTester tester) async {
        await openFlyer(
          tester,
          accountId,
          serviceId,
          overrides: [serviceRatingsApiProvider.overrideWith((Ref ref) => _Fixed(unrated()))],
        );
        expect(find.descendant(of: keyed('flyer-rating'), matching: find.text(noRatingsYetWords)), findsOneWidget);
        expect(keyed('flyer-ratings-chevron'), findsNothing);
        expect(keyed('flyer-ratings-fold'), findsNothing);
        expect(find.descendant(of: keyed('flyer-ratings-row'), matching: find.text(ratingsFoldWords)), findsNothing);
        await tester.ensureVisible(keyed('flyer-ratings-row'));
        await tester.pumpAndSettle();
        await tester.tap(keyed('flyer-ratings-row'), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(isOpen(), isFalse);
        final SemanticsHandle handle = tester.ensureSemantics();
        final SemanticsData said = rowSemantics(tester);
        expect(said.label, 'Ratings, no ratings yet');
        expect(said.flagsCollection.isButton, isFalse);
        expect(said.hasAction(SemanticsAction.tap), isFalse);
        handle.dispose();
      });
    }
  });

  testOnPhone('while loading: a quiet bar where the words go, no chevron, and nothing moves when they come', (
    WidgetTester tester,
  ) async {
    final _Fixed api = _Fixed(unrated(mayRate: true))..hold = Completer<void>();
    await openFlyer(
      tester,
      demoStudentId,
      'b20',
      overrides: [serviceRatingsApiProvider.overrideWith((Ref ref) => api)],
    );
    expect(keyed('flyer-ratings-loading'), findsOneWidget);
    expect(keyed('flyer-ratings-chevron'), findsNothing);
    expect(find.text('Loading ratings…', skipOffstage: false), findsNothing);
    final double loading = tester.getSize(keyed('flyer-ratings-row')).height;
    final double under = tester.getTopLeft(keyed('flyer-ratings-row')).dy + loading;
    api.hold!.complete();
    await tester.pumpAndSettle();
    expect(keyed('flyer-ratings-loading'), findsNothing);
    expect(keyed('flyer-ratings-chevron'), findsOneWidget);
    expect(tester.getSize(keyed('flyer-ratings-row')).height, loading);
    expect(tester.getTopLeft(keyed('flyer-ratings-row')).dy + loading, under);
  });

  testOnPhone('when loading failed: the row says so, and opening it says why with Try again', (
    WidgetTester tester,
  ) async {
    const RatingsProblem problem = RatingsProblem('Could not reach LCM. Check your connection.', canRetry: true);
    final _Fixed api = _Fixed(unrated(mayRate: true))..problem = problem;
    await openFlyer(
      tester,
      demoStudentId,
      'b20',
      overrides: [serviceRatingsApiProvider.overrideWith((Ref ref) => api)],
    );
    expect(tester.widget<Text>(keyed('flyer-ratings-failed')).data, ratingsNotLoadedWords);
    expect(keyed('flyer-ratings-problem'), findsNothing);
    await pressRow(tester);
    expect(find.descendant(of: keyed('flyer-ratings-problem'), matching: find.text(problem.sentence)),
        findsOneWidget);
    // Try again reads them once more; this time they come, and the section stays open.
    api.problem = null;
    await tester.tap(keyed('flyer-ratings-retry'));
    await tester.pumpAndSettle();
    expect(keyed('flyer-ratings-failed'), findsNothing);
    expect(keyed('flyer-rate'), findsOneWidget);
  });

  // ─── Both layouts, folded and open ─────────────────────────────────────────────────────────────────────────────

  /// Checks the section lays out whole: no overflow, no cut words, the row within the reading width, "Ratings" with
  /// its chevron clear of the category's stamp, and of the bookmark: beside it on a laptop; on a phone it ends at the
  /// paper's right margin, as the words above it do (review item P1, 2026-12-15), and the bookmark pinned in the
  /// corner stands on a disc of the paper's white, so the row scrolling up under it is covered, never seen through it.
  void laysOutWhole(WidgetTester tester, String where) {
    expect(tester.takeException(), isNull, reason: where);
    expect(cutIn(keyed('flyer-ratings')), isEmpty, reason: where);
    expect(tester.getSize(keyed('flyer-ratings')).width, lessThanOrEqualTo(AppDesk.readingWidth), reason: where);
    final Rect paper = tester.getRect(keyed('flyer-paper'));
    final Rect chevron = tester.getRect(keyed('flyer-ratings-chevron'));
    final Rect bookmark = tester.getRect(keyed('flyer-bookmark'));
    expect(chevron.right, lessThanOrEqualTo(paper.right), reason: where);
    final Finder ground = keyed('flyer-bookmark-ground');
    if (ground.evaluate().isEmpty) {
      // The laptop: the bookmark is on the sheet beside the flyer.
      expect(chevron.right, lessThanOrEqualTo(bookmark.left), reason: where);
    } else {
      expect(chevron.right, closeTo(paper.right - 24, 0.5), reason: where);
      expect(tester.getRect(ground).center, bookmark.center, reason: where);
    }
    final Rect row = tester.getRect(keyed('flyer-ratings-row'));
    expect(row.overlaps(tester.getRect(keyed('flyer-stamp'))), isFalse, reason: where);
    if (isOpen()) {
      expect(cutIn(keyed('flyer-ratings-open')), isEmpty, reason: where);
      expect(tester.getRect(keyed('flyer-ratings-open')).right, lessThanOrEqualTo(paper.right), reason: where);
    }
  }

  for (final double width in <double>[1024, 1200, 1280, 1320, 1360, 1440]) {
    testOnDesktop('at $width wide the row and what it opens lay out whole, within the reading width', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoStudentId, clock: () => dashNow);
      await useWindow(tester, Size(width, 900));
      await openAddress(tester, RoutePaths.service('b20'));
      laysOutWhole(tester, 'folded');
      expect(isOpen(), isFalse);
      await pressRow(tester);
      expect(isOpen(), isTrue, reason: 'in place, not a dialog');
      expect(listed(tester), hasLength(7));
      laysOutWhole(tester, 'open');
      // The row stays where it was: what opens goes under it.
      expect(tester.getRect(keyed('flyer-ratings-open')).top,
          greaterThanOrEqualTo(tester.getRect(keyed('flyer-ratings-row')).bottom));
    });
  }

  for (final Size phone in <Size>[phoneSize, const Size(375, 812)]) {
    testOnPhone('on a ${phone.width.toInt()}-wide phone the row and what it opens lay out whole, clear of the '
        'bookmark and the stamp', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoStudentId, clock: () => dashNow);
      tester.view.physicalSize = phone * phonePixelRatio;
      await tester.pumpAndSettle();
      await openAddress(tester, RoutePaths.service('b20'));
      await tester.ensureVisible(keyed('flyer-ratings-row'));
      await tester.pumpAndSettle();
      laysOutWhole(tester, 'folded');
      await pressRow(tester);
      laysOutWhole(tester, 'open');
    });
  }

  testOnPhone('the owner\'s own service, open: Report on each rating, laid out whole', (WidgetTester tester) async {
    await openFlyer(tester, demoOwnerId, 'p01');
    await pressRow(tester);
    expect(rowIds(tester, 'flyer-rating-report-'), isNotEmpty);
    expect(tester.takeException(), isNull);
    expect(cutIn(keyed('flyer-ratings')), isEmpty);
  });
}
