// The fixes from the ratings work's phone review (iPhone 17 Pro Max, 440 x 956, keyboard 344 tall; and a short phone,
// 375 x 667, keyboard 291 tall):
//   - the rating sheet, the staff's Remove sheet and the Report question rest at about their content's height, with
//     the room the app's other sheets leave under their buttons; with the keyboard up the title, the box, the count
//     and both buttons stay reachable, the box and what is under it in view together, by the same scroll each time;
//   - the service page's paper keeps its top edge while its ratings open and fold, so the row stays under the finger
//     (folding a scrolled paper brings the row back to where it was before the paper was scrolled), and a report on a
//     paper scrolled to its end moves nothing (the paper is laid out once, in the room under its top edge);
//   - every notification about a service's ratings opens its page with the ratings open (only the ask opens the sheet);
//   - the settle page keeps the line under its box above the bar while typing, and the box grows to five lines (also
//     typed a letter at a time with motion on: the box's own scroll keeps the same room under the caret);
//   - a toast on a page with no tab bar sits low;
//   - the arrow on a service no one rated names what it opens;
//   - the first star's drawn edge lines up with the words above and below the stars;
//   - the text does not re-wrap when the box turns red at 301 characters;
//   - the quote in the Report question sits in a tinted box, the Remove sheet keeps "From <name>" together, the
//     request's title is in curly quotes, "Reported" is a chip, "Show more" names no number that disagrees;
//   - the tear-off strip never cuts a name mid-letter, and a student's own request says "MOST YOU'D PAY".
//
// The words are drawn in Roboto (support/real_font.dart), so "cut" means what a reader would see.
import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_parts.dart';
import 'package:lcm/core/widgets/form_parts.dart';
import 'package:lcm/core/widgets/quote_box.dart';
import 'package:lcm/core/widgets/star_picker.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_draft.dart';
import 'package:lcm/features/bounties/data/bounty_writes.dart';
import 'package:lcm/features/bounties/presentation/settle_bounty_screen.dart';
import 'package:lcm/features/businesses/data/service_ratings.dart';
import 'package:lcm/features/businesses/data/service_ratings_providers.dart';
import 'package:lcm/features/businesses/presentation/rate_service_sheet.dart';
import 'package:lcm/features/businesses/presentation/service_ratings_section.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/notifications/data/rating_notifications.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// A phone to test on: its size in points, the strips kept clear at its top and bottom, and its keyboard's height.
typedef Phone = ({String name, Size size, double top, double bottom, double keyboard});

const Phone bigPhone = (name: '440 x 956', size: Size(440, 956), top: 62, bottom: 34, keyboard: 344);
const Phone shortPhone = (name: '375 x 667', size: Size(375, 667), top: 20, bottom: 0, keyboard: 291);

/// Makes the pretend screen [phone], keyboard down.
Future<void> usePhone(WidgetTester tester, Phone phone) async {
  tester.view.physicalSize = phone.size * phonePixelRatio;
  tester.view.padding = FakeViewPadding(top: phone.top * phonePixelRatio, bottom: phone.bottom * phonePixelRatio);
  tester.view.viewPadding = tester.view.padding;
  tester.view.viewInsets = FakeViewPadding.zero;
  await tester.pumpAndSettle();
}

/// Brings the keyboard up (or down with [up] false), as an iPhone reports it: the bottom strip is under it.
Future<void> keyboard(WidgetTester tester, Phone phone, {bool up = true}) async {
  tester.view.viewInsets = up ? FakeViewPadding(bottom: phone.keyboard * phonePixelRatio) : FakeViewPadding.zero;
  tester.view.padding =
      FakeViewPadding(top: phone.top * phonePixelRatio, bottom: up ? 0 : phone.bottom * phonePixelRatio);
  await tester.pumpAndSettle();
}

/// The open sheet's panel: the rounded shape its content is drawn in.
Rect panelOf(WidgetTester tester, String insideKey) => tester.getRect(
      find.ancestor(of: keyed(insideKey), matching: find.byType(ClipRSuperellipse)).first,
    );

/// The part of the sheet's panel its words may be read in: under the drag handle, above the panel's bottom.
Rect readableOf(WidgetTester tester, String insideKey) {
  final Rect panel = panelOf(tester, insideKey);
  return Rect.fromLTRB(panel.left, panel.top + 20, panel.right, panel.bottom);
}

/// Every bit of text under [where] that ends cut ("…" or lines left out).
List<String> cutIn(Finder where) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines) (e.widget as RichText).text.toPlainText(),
    ];

/// Scrolls [key] into view inside its sheet and says whether it is then wholly inside the sheet's readable part.
Future<bool> reachable(WidgetTester tester, String key, String sheetKey) async {
  await tester.ensureVisible(keyed(key));
  await tester.pumpAndSettle();
  final Rect inside = readableOf(tester, sheetKey);
  final Rect it = tester.getRect(keyed(key));
  return it.top >= inside.top - 0.5 && it.bottom <= inside.bottom + 0.5;
}

/// The scrolling position of the open sheet's content.
ScrollPosition sheetScroll(WidgetTester tester) => tester
    .state<ScrollableState>(find.descendant(of: keyed('dash-sheet-fade'), matching: find.byType(Scrollable)).first)
    .position;

/// Opens the rating sheet (the ask to rate Fade Street, for the demo business owner).
Future<void> openRateSheet(WidgetTester tester, Phone phone) async {
  await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
  await usePhone(tester, phone);
  await openAddress(tester, RoutePaths.rateService('b01'));
  expect(find.byType(RateServiceSheet), findsOneWidget);
}

/// Opens the staff's Remove sheet for the rating that was reported (it has words).
Future<void> openRemoveSheet(WidgetTester tester, Phone phone) async {
  await openStaffPhone(tester);
  await usePhone(tester, phone);
  await scrollAndTap(tester, 'dash-rating-remove-rating-29');
  expect(keyed('dash-remove-rating-title'), findsOneWidget);
}

/// Opens the Report question on the demo business owner's own service, for its second rating.
Future<String> openReportQuestion(WidgetTester tester, Phone phone) async {
  await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
  await usePhone(tester, phone);
  await openAddress(tester, RoutePaths.service('p01'));
  await pressRow(tester);
  final String id = listed(tester)[1];
  await tester.ensureVisible(keyed('flyer-rating-report-$id'));
  await tester.pumpAndSettle();
  await tester.tap(keyed('flyer-rating-report-$id'));
  await tester.pumpAndSettle();
  expect(find.text(reportRatingQuestion), findsOneWidget);
  return id;
}

/// Brings the service page's ratings row into view and presses it.
Future<void> pressRow(WidgetTester tester) async {
  await tester.ensureVisible(keyed('flyer-ratings-fold'));
  await tester.pumpAndSettle();
  await tester.tap(keyed('flyer-ratings-fold'));
  await tester.pumpAndSettle();
}

/// True while the part under the ratings row is open.
bool isOpen() => keyed('flyer-ratings-open').evaluate().isNotEmpty;

/// The ids of the ratings listed on the service page, top to bottom.
List<String> listed(WidgetTester tester) =>
    <String>[for (final String id in rowIds(tester, 'flyer-rating-')) if (id.startsWith('rating-')) id];

/// A ratings service that hands back [page] for every service.
class _Fixed implements ServiceRatingsApi {
  _Fixed(this.page);

  final ServiceRatingsPage Function(String serviceId) page;

  @override
  Future<ServiceRatingsAnswer> load(String serviceId, {String? cursor}) async => ServiceRatingsLoaded(page(serviceId));

  @override
  Future<Outcome> rate(String serviceId, {required int stars, String? body}) async => const Succeeded();

  @override
  Future<Outcome> report(String ratingId) async => const Succeeded();
}

ServiceRatingsPage Function(String) unrated({bool mayRate = false, RateRefusal? refusal}) =>
    (String id) => ServiceRatingsPage(
          serviceId: id,
          summary: null,
          ratings: const <ServiceRating>[],
          mayRate: mayRate,
          mayReport: false,
          refusal: refusal,
          removedReason: refusal == RateRefusal.removed ? 'Rude words.' : null,
        );

/// Posts a Looking For request as the demo student and waits for a simulated student to claim it. Its id.
Future<String> postAndGetClaimed(WidgetTester tester) async {
  final Outcome posted = containerOf(tester).read(bountyWritesProvider).post(
        const BountyDraft(title: 'Ride to the train', kind: BountyKind.item, categoryId: 'other', details: 'Sunday morning.', budget: '5'),
      );
  final String id = (posted as Succeeded).id!;
  await tester.pump(simulatedClaimDelay);
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpAndSettle();
  return id;
}

void main() {
  setUpAll(loadRealFontOnPhone);
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  group('P1 the sheets rest at their content\'s height, and stay usable with the keyboard up', () {
    // What the sign-out sheet and "Is it already on LCM?" leave under their buttons: 80 to 110 points.
    const double least = 60;
    const double most = 110;

    for (final Phone phone in <Phone>[bigPhone, shortPhone]) {
      testOnPhone('the rating sheet at ${phone.name}', (WidgetTester tester) async {
        await openRateSheet(tester, phone);
        final Rect panel = panelOf(tester, 'rate-cancel');
        final double blank = panel.bottom - tester.getRect(keyed('rate-cancel')).bottom;
        // Since the simulator review of 2026-12-17: one margin under "Cancel", as the confirm sheets end.
        expect(blank, closeTo(24, 1));
        expect(cutIn(find.byType(RateServiceSheet)), isEmpty);
        for (final String key in <String>['rate-title', 'rate-text', 'rate-count', 'rate-save', 'rate-cancel']) {
          expect(await reachable(tester, key, 'rate-cancel'), isTrue, reason: key);
        }

        // The keyboard comes up while the box has it: the box, its count and both buttons show together above it.
        await tester.tap(keyed('rate-text'));
        await keyboard(tester, phone);
        final Rect up = readableOf(tester, 'rate-cancel');
        expect(up.bottom, lessThanOrEqualTo(phone.size.height - phone.keyboard + 0.5), reason: 'above the keyboard');
        // "Cancel" clear of the sheet's edge by the sheet's own bottom margin.
        expect(up.bottom - tester.getRect(keyed('rate-cancel')).bottom, greaterThanOrEqualTo(24 - 0.5));
        for (final String key in <String>['rate-text', 'rate-count', 'rate-save', 'rate-cancel']) {
          final Rect it = tester.getRect(keyed(key));
          expect(it.top, greaterThanOrEqualTo(up.top - 0.5), reason: '$key in view with the keyboard up');
          expect(it.bottom, lessThanOrEqualTo(up.bottom + 0.5), reason: '$key in view with the keyboard up');
        }
        expect(cutIn(find.byType(RateServiceSheet)), isEmpty);
        // The title is still there, a scroll away.
        expect(await reachable(tester, 'rate-title', 'rate-cancel'), isTrue);
      });

      testOnPhone('the staff\'s Remove sheet at ${phone.name}', (WidgetTester tester) async {
        await openRemoveSheet(tester, phone);
        final Rect panel = panelOf(tester, 'dash-remove-rating-cancel');
        final double blank = panel.bottom - tester.getRect(keyed('dash-remove-rating-cancel')).bottom;
        expect(blank, inInclusiveRange(phone == shortPhone ? shortPhoneLeast : least, most));
        for (final String key in <String>[
          'dash-remove-rating-title',
          'dash-remove-rating-reason',
          'dash-remove-rating-count',
          'dash-remove-rating-confirm',
          'dash-remove-rating-cancel',
        ]) {
          expect(await reachable(tester, key, 'dash-remove-rating-cancel'), isTrue, reason: key);
        }
        await tester.tap(keyed('dash-remove-rating-reason'));
        await keyboard(tester, phone);
        final Rect up = readableOf(tester, 'dash-remove-rating-cancel');
        expect(up.bottom - tester.getRect(keyed('dash-remove-rating-cancel')).bottom, greaterThanOrEqualTo(24 - 0.5));
        expect(up.bottom, lessThanOrEqualTo(phone.size.height - phone.keyboard + 0.5));
        for (final String key in <String>[
          'dash-remove-rating-reason',
          'dash-remove-rating-count',
          'dash-remove-rating-confirm',
          'dash-remove-rating-cancel',
        ]) {
          final Rect it = tester.getRect(keyed(key));
          expect(it.top, greaterThanOrEqualTo(up.top - 0.5), reason: key);
          expect(it.bottom, lessThanOrEqualTo(up.bottom + 0.5), reason: key);
        }
        expect(await reachable(tester, 'dash-remove-rating-title', 'dash-remove-rating-cancel'), isTrue);
      });

      testOnPhone('the Report question at ${phone.name}: as tall as what it holds', (WidgetTester tester) async {
        await openReportQuestion(tester, phone);
        final Rect panel = panelOf(tester, 'flyer-rating-report-cancel');
        final double blank = panel.bottom - tester.getRect(keyed('flyer-rating-report-cancel')).bottom;
        // A confirm sheet ends one bottom margin under its last button (2026-12-17, confirm_sheet_fit_test.dart); it
        // was the 60 to 110 points the sheets with a box to type in still leave.
        expect(blank, closeTo(shortPhoneLeast, 0.5));
        expect(await reachable(tester, 'confirm-quote', 'flyer-rating-report-cancel'), isTrue);
        expect(await reachable(tester, 'flyer-rating-report-confirm', 'flyer-rating-report-cancel'), isTrue);
      });
    }

    for (final Phone phone in <Phone>[bigPhone, shortPhone]) {
      testOnPhone('a glass sheet at ${phone.name} (it stays put for the keyboard): it rises, and the box, count and '
          'buttons show above the keyboard', (WidgetTester tester) async {
        await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow, mode: GlassMode.frosted);
        await usePhone(tester, phone);
        await openAddress(tester, RoutePaths.rateService('b01'));
        final double resting = tester.getRect(keyed('rate-title')).top;
        await tester.tap(keyed('rate-text'));
        await keyboard(tester, phone);
        final double keyboardTop = phone.size.height - phone.keyboard;
        for (final String key in <String>['rate-text', 'rate-count', 'rate-save', 'rate-cancel']) {
          final Rect it = tester.getRect(keyed(key));
          expect(it.bottom, lessThanOrEqualTo(keyboardTop + 0.5), reason: '$key above the keyboard');
          expect(it.top, greaterThanOrEqualTo(phone.top), reason: '$key below the top of the screen');
        }
        await keyboard(tester, phone, up: false);
        await tester.pumpAndSettle();
        expect(tester.getRect(keyed('rate-title')).top, closeTo(resting, 1), reason: 'back down to its resting height');
      });
    }

    testOnPhone('the Remove sheet in glass at 375 x 667: it rises; the box and its count show above the keyboard, '
        'and both buttons are a scroll away', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoStaffId, clock: () => dashNow, mode: GlassMode.frosted);
      await tapKey(tester, 'admin-open-staff');
      await usePhone(tester, shortPhone);
      await scrollAndTap(tester, 'dash-rating-remove-rating-29');
      await tester.tap(keyed('dash-remove-rating-reason'));
      await keyboard(tester, shortPhone);
      final double keyboardTop = shortPhone.size.height - shortPhone.keyboard;
      final double sheetTop = tester.getRect(keyed('dash-sheet-fade')).top;
      // Its reason (three lines under the box) leaves no room for all of it: the box's top shows, not its bottom.
      for (final String key in <String>['dash-remove-rating-reason', 'dash-remove-rating-count']) {
        final Rect it = tester.getRect(keyed(key));
        expect(it.top, greaterThanOrEqualTo(sheetTop - 0.5), reason: key);
        expect(it.bottom, lessThanOrEqualTo(keyboardTop + 0.5), reason: key);
      }
      final ScrollPosition scroll = sheetScroll(tester);
      scroll.jumpTo(scroll.maxScrollExtent);
      await tester.pumpAndSettle();
      for (final String key in <String>['dash-remove-rating-confirm', 'dash-remove-rating-cancel']) {
        final Rect it = tester.getRect(keyed(key));
        expect(it.top, greaterThanOrEqualTo(sheetTop - 0.5), reason: key);
        expect(it.bottom, lessThanOrEqualTo(keyboardTop + 0.5), reason: '$key above the keyboard, scrolled to');
      }
    });

    testOnPhone('P4: the keyboard scrolls the rating sheet by the same amount wherever the caret is', (
      WidgetTester tester,
    ) async {
      await openRateSheet(tester, shortPhone);
      await tester.enterText(keyed('rate-text'), 'First line.\nSecond line.\nThird line.\nFourth line.');
      await tester.pumpAndSettle();
      final List<double> offsets = <double>[];
      for (final int caret in <int>[0, 25, 49]) {
        await keyboard(tester, shortPhone, up: false);
        sheetScroll(tester).jumpTo(0);
        await tester.pumpAndSettle();
        await tester.tap(keyed('rate-text'));
        final TextEditingController text =
            tester.widget<EditableText>(find.descendant(of: keyed('rate-text'), matching: find.byType(EditableText)))
                .controller;
        text.selection = TextSelection.collapsed(offset: caret);
        await tester.pump();
        await keyboard(tester, shortPhone);
        offsets.add(sheetScroll(tester).pixels);
      }
      expect(offsets.toSet(), hasLength(1), reason: '$offsets');
      // At rest the title is clear of the fade at the sheet's top edge; scrolled, the words fade out there.
      expect(keyed('dash-sheet-fade'), findsOneWidget);
    });

    testOnPhone('P7: the Report question quotes the rating in a quiet tinted box, apart from its own sentence', (
      WidgetTester tester,
    ) async {
      await openReportQuestion(tester, bigPhone);
      expect(tester.widget(keyed('confirm-quote')), isA<QuoteBox>());
      final Rect quote = tester.getRect(keyed('confirm-quote'));
      final Rect sentence = tester.getRect(find.text(reportRatingExplained));
      expect(sentence.top, greaterThan(quote.bottom), reason: 'the app\'s sentence sits under the box, outside it');
    });

    testOnPhone('P8: the Remove sheet keeps "From <name>" together on one line', (WidgetTester tester) async {
      await openRemoveSheet(tester, bigPhone);
      final Finder line = find.descendant(of: keyed('dash-remove-rating-quote'), matching: find.byType(RichText)).first;
      final String words = tester.widget<RichText>(line).text.toPlainText();
      expect(words, contains('From '));
      // Wherever the line breaks, "From" never ends a line.
      final RenderParagraph drawn = tester.renderObject<RenderParagraph>(line);
      final int from = words.indexOf('From ');
      final double fromTop = drawn.getOffsetForCaret(TextPosition(offset: from), Rect.zero).dy;
      final double nameTop = drawn.getOffsetForCaret(TextPosition(offset: from + 5), Rect.zero).dy;
      expect(nameTop, fromTop);
    });
  });

  group('P2 the ratings row stays under the finger', () {
    for (final Phone phone in <Phone>[bigPhone, shortPhone]) {
      testOnPhone('opening and folding at ${phone.name}: the paper\'s top edge and the row stay put', (
        WidgetTester tester,
      ) async {
        await pumpApp(tester, sessionId: demoStudentId, clock: () => dashNow);
        await usePhone(tester, phone);
        await openAddress(tester, RoutePaths.service('b20'));
        await tester.ensureVisible(keyed('flyer-ratings-fold'));
        await tester.pumpAndSettle();
        final double paperTop = tester.getRect(keyed('flyer-paper')).top;
        final Offset finger = tester.getCenter(keyed('flyer-ratings-fold'));
        final double rowTop = tester.getRect(keyed('flyer-ratings-fold')).top;
        await tester.tapAt(finger);
        await tester.pumpAndSettle();
        expect(isOpen(), isTrue);
        expect(tester.getRect(keyed('flyer-paper')).top, closeTo(paperTop, 0.5));
        expect(tester.getRect(keyed('flyer-ratings-fold')).top, closeTo(rowTop, 0.5));
        // A second press on the same spot folds it again.
        await tester.tapAt(finger);
        await tester.pumpAndSettle();
        expect(isOpen(), isFalse);
        expect(tester.getRect(keyed('flyer-ratings-fold')).top, closeTo(rowTop, 0.5));
      });
    }

    testOnPhone('with motion on, the row does not drift while it opens', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoStudentId, clock: () => dashNow, stillness: false);
      await openAddress(tester, RoutePaths.service('b20'));
      await pumpFor(tester, const Duration(seconds: 1));
      final double rowTop = tester.getRect(keyed('flyer-ratings-fold')).top;
      await tester.tap(keyed('flyer-ratings-fold'));
      for (int i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.getRect(keyed('flyer-ratings-fold')).top, closeTo(rowTop, 0.5));
      }
    });

    testOnPhone('folding a scrolled page: the paper\'s top stays, and the row goes back to where it was before', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoStudentId, clock: () => dashNow);
      await openAddress(tester, RoutePaths.service('b20'));
      await tester.ensureVisible(keyed('flyer-ratings-fold'));
      await tester.pumpAndSettle();
      final double paperTop = tester.getRect(keyed('flyer-paper')).top;
      final double folded = tester.getRect(keyed('flyer-ratings-fold')).top;
      await pressRow(tester);
      // Scroll the paper down into the ratings, the row still on the screen.
      await tester.drag(keyed('flyer-paper'), const Offset(0, -260));
      await tester.pumpAndSettle();
      final ScrollPosition scroll = tester
          .state<ScrollableState>(find.descendant(of: keyed('flyer-paper'), matching: find.byType(Scrollable)).first)
          .position;
      final double scrolled = scroll.pixels;
      expect(scrolled, greaterThan(100));
      final Rect row = tester.getRect(keyed('flyer-ratings-fold'));
      await tester.tapAt(row.center);
      await tester.pumpAndSettle();
      expect(isOpen(), isFalse);
      expect(tester.getRect(keyed('flyer-paper')).top, closeTo(paperTop, 0.5));
      expect(tester.getRect(keyed('flyer-ratings-fold')).top, closeTo(folded, 0.5));
      expect(scroll.pixels, 0);
    });

    for (final Phone phone in <Phone>[bigPhone, shortPhone]) {
      testOnPhone('reporting a rating at the end of a scrolled page at ${phone.name}: nothing on the paper moves', (
        WidgetTester tester,
      ) async {
        await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
        await usePhone(tester, phone);
        await openAddress(tester, RoutePaths.service('p01'));
        await pressRow(tester);
        final ScrollPosition scroll = tester
            .state<ScrollableState>(find.descendant(of: keyed('flyer-paper'), matching: find.byType(Scrollable)).first)
            .position;
        expect(scroll.maxScrollExtent, greaterThan(0), reason: 'the open paper scrolls');
        scroll.jumpTo(scroll.maxScrollExtent);
        await tester.pumpAndSettle();
        final List<String> ids = listed(tester);
        for (final String id in <String>[ids[1], ids[2]]) {
          final double at = scroll.pixels;
          final double rowTop = tester.getRect(keyed('flyer-rating-$id')).top;
          await tester.tap(keyed('flyer-rating-report-$id'));
          await tester.pumpAndSettle();
          await tester.tap(keyed('flyer-rating-report-confirm'));
          await tester.pumpAndSettle();
          expect(keyed('flyer-rating-reported-$id'), findsOneWidget);
          expect(scroll.pixels, at, reason: 'the scroll is where it was');
          expect(tester.getRect(keyed('flyer-rating-$id')).top, closeTo(rowTop, 0.5), reason: 'the row stays put');
          await toastGone(tester);
          expect(scroll.pixels, at);
        }
      });
    }
  });

  group('P3 every notification about a service\'s ratings opens them', () {
    Future<void> openNote(WidgetTester tester, String id) async {
      await openAddress(tester, RoutePaths.notifications);
      // Into the middle of the list, clear of the header.
      unawaited(Scrollable.ensureVisible(tester.element(keyed('notification-$id')), alignment: 0.5));
      await tester.pumpAndSettle();
      await tester.tap(keyed('notification-$id'));
      await tester.pumpAndSettle();
    }

    testOnPhone('"A student rated your service" (its owner): the ratings open, no sheet', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
      await openNote(tester, 'note-demo-r1');
      expect(keyed('flyer-paper'), findsOneWidget);
      expect(isOpen(), isTrue);
      expect(find.byType(RateServiceSheet), findsNothing);
    });

    testOnPhone('"Staff removed your rating" (its writer): the ratings open, saying why', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoStudentId, clock: () => dashNow);
      await openNote(tester, 'note-demo-r3');
      expect(isOpen(), isTrue);
      expect(keyed('flyer-rate-removed'), findsOneWidget);
      expect(find.byType(RateServiceSheet), findsNothing);
    });

    testOnPhone('the ask to rate: the ratings open, and the sheet over them', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
      await openNote(tester, 'note-demo-r2');
      expect(isOpen(), isTrue);
      expect(find.byType(RateServiceSheet), findsOneWidget);
    });

    testOnPhone('a rating saved raises the owner\'s notification with the address that opens the ratings', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
      await openAddress(tester, RoutePaths.rateService('b01'));
      await tapInSheet(tester, 'rate-star-4');
      await tapInSheet(tester, 'rate-save');
      await toastGone(tester);
      final AppNotification told = containerOf(tester)
          .read(notificationsStoreProvider)
          .lastWhere((AppNotification n) => n.title == serviceRatedTitle);
      expect(told.route, RoutePaths.serviceRatings('b01'));
      expect(told.route, '/service/b01?ratings=1');
    });
  });

  group('P5 the settle page while typing', () {
    testOnPhone('the line under the box stays above the bar and its fade; the box grows to five lines', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      final String id = await postAndGetClaimed(tester);
      final Bounty b = containerOf(tester).read(allBountiesProvider).singleWhere((Bounty b) => b.id == id);
      await openAddress(tester, RoutePaths.settleBounty(id));
      await tapKey(tester, 'settle-claimant-${b.claims.single.claimantId}');
      await tester.ensureVisible(keyed('settle-text'));
      await tester.pumpAndSettle();
      final double oneLine = tester.getSize(keyed('settle-text')).height;
      await tester.tap(keyed('settle-text'));
      await tester.enterText(keyed('settle-text'), List<String>.filled(8, 'A long thought on how it went.').join('\n'));
      await keyboard(tester, bigPhone);
      // Five lines tall (it started at three), then it scrolls inside.
      final double fiveLines = tester.getSize(keyed('settle-text')).height;
      expect(fiveLines - oneLine, closeTo(2 * 22, 1));
      expect(settleTextMostLines, 5);
      final Rect note = tester.getRect(keyed('settle-text-note'));
      final Rect count = tester.getRect(keyed('settle-text-count'));
      final Rect bar = tester.getRect(keyed('settle-submit'));
      // The bar's line sits 12 + 18 + 8 above its button; its fade 16 more above that.
      final double clearAbove = bar.top - 8 - 18 - 12 - 16;
      expect(note.bottom, lessThanOrEqualTo(clearAbove + 0.5), reason: 'the line under the box is above the fade');
      expect(count.bottom, lessThanOrEqualTo(clearAbove + 0.5));
      expect(bar.bottom, lessThanOrEqualTo(bigPhone.size.height - bigPhone.keyboard + 0.5));
    });

    for (final Phone phone in <Phone>[bigPhone, shortPhone]) {
      testOnPhone('at ${phone.name}, typing a long text with the keyboard up: the line under the five-line box stays '
          'above the fade', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await usePhone(tester, phone);
        final String id = await postAndGetClaimed(tester);
        final Bounty b = containerOf(tester).read(allBountiesProvider).singleWhere((Bounty b) => b.id == id);
        await openAddress(tester, RoutePaths.settleBounty(id));
        await tapKey(tester, 'settle-claimant-${b.claims.single.claimantId}');
        await tester.ensureVisible(keyed('settle-star-4'));
        await tester.pumpAndSettle();
        await tester.tap(keyed('settle-star-4'));
        await tester.ensureVisible(keyed('settle-text'));
        await tester.pumpAndSettle();
        final double threeLines = tester.getSize(keyed('settle-text')).height;
        await tester.tap(keyed('settle-text'));
        await tester.pumpAndSettle();
        await keyboard(tester, phone);
        // Typed a letter at a time with motion on, as quickly as a thumb, to 256 characters (no line breaks): the
        // box's own scroll for the caret runs while the page is still moving up for a new line.
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
        await tester.pump();
        const String thought = 'They came on time and did a careful job with it, and I would ask them again. ';
        String typed = '';
        while (typed.length < 256) {
          typed += thought[typed.length % thought.length];
          await tester.enterText(keyed('settle-text'), typed);
          await tester.pump(const Duration(milliseconds: 16));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await pumpFor(tester, const Duration(seconds: 1));
        expect(tester.getSize(keyed('settle-text')).height, closeTo(threeLines + 2 * 22, 1), reason: 'five lines');
        final Rect note = tester.getRect(keyed('settle-text-note'));
        final Rect count = tester.getRect(keyed('settle-text-count'));
        // The bar starts 12 above its line (one line or two); its fade 16 more above that.
        final double clearAbove = tester.getRect(keyed('settle-missing')).top - 12 - 16;
        expect(note.bottom, lessThanOrEqualTo(clearAbove + 0.5), reason: 'the line under the box is above the fade');
        expect(count.bottom, lessThanOrEqualTo(clearAbove + 0.5));
        expect(tester.getRect(keyed('settle-text')).top, greaterThanOrEqualTo(0), reason: 'the box shows too');
      });
    }
  });

  group('P6 a toast on a page with no tab bar sits low', () {
    testOnPhone('"Rating saved." on the service page', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
      await openAddress(tester, RoutePaths.rateService('b01'));
      await tapInSheet(tester, 'rate-star-4');
      await tapInSheet(tester, 'rate-save');
      expect(find.text(ratingSavedWords), findsOneWidget);
      final Rect toast = tester.getRect(find.byKey(const Key('toast')));
      expect(toast.bottom, closeTo(phoneSize.height - phoneSafeBottom - 16, 0.5));
      // The rating just saved shows clear of it.
      expect(tester.getRect(keyed('flyer-rate-mine')).bottom, lessThanOrEqualTo(toast.top));
      await toastGone(tester);
    });

    testOnPhone('"Kept…" on the staff dashboard', (WidgetTester tester) async {
      await openStaffPhone(tester);
      await scrollAndTap(tester, 'dash-rating-keep-rating-29');
      final Rect toast = tester.getRect(find.byKey(const Key('toast')));
      expect(toast.bottom, closeTo(phoneSize.height - phoneSafeBottom - 16, 0.5));
      await toastGone(tester);
    });
  });

  group('P9 the arrow on a service no one rated names what it opens', () {
    Future<String> arrowFor(WidgetTester tester, ServiceRatingsPage Function(String) page) async {
      await pumpApp(
        tester,
        sessionId: demoStudentId,
        clock: () => dashNow,
        overrides: [serviceRatingsApiProvider.overrideWith((Ref ref) => _Fixed(page))],
      );
      await openAddress(tester, RoutePaths.service('b20'));
      return tester.widget<Text>(keyed('flyer-ratings-fold-words')).data!;
    }

    testOnPhone('"Rate it" when the student may rate', (WidgetTester tester) async {
      expect(await arrowFor(tester, unrated(mayRate: true)), rateItFoldWords);
      expect(rateItFoldWords, 'Rate it');
    });

    testOnPhone('"How to rate" when they must message the owner first', (WidgetTester tester) async {
      expect(await arrowFor(tester, unrated(refusal: RateRefusal.chatFirst)), 'How to rate');
    });

    testOnPhone('"Your rating" when staff removed theirs', (WidgetTester tester) async {
      expect(await arrowFor(tester, unrated(refusal: RateRefusal.removed)), 'Your rating');
    });

    testOnPhone('"Ratings" on a service with ratings', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoStudentId, clock: () => dashNow);
      await openAddress(tester, RoutePaths.service('b20'));
      expect(tester.widget<Text>(keyed('flyer-ratings-fold-words')).data, ratingsFoldWords);
    });
  });

  group('P10 the first star lines up with the words around it', () {
    void expectLinedUp(WidgetTester tester, String star, Finder above, Finder below) {
      // The star's glyph is drawn [size] points square in the middle of its tap area.
      final Finder icon = find.descendant(of: keyed(star), matching: find.byType(Icon));
      final double size = tester.widget<Icon>(icon).size!;
      final double drawn = tester.getCenter(icon).dx - size / 2 + size * StarPicker.glyphInset;
      expect(drawn, closeTo(tester.getRect(above).left, 0.5));
      expect(drawn, closeTo(tester.getRect(below).left, 0.5));
      // Each star keeps its whole tap area.
      expect(tester.getSize(keyed(star)), const Size.square(StarPicker.cell));
    }

    testOnPhone('in the rating sheet', (WidgetTester tester) async {
      await openRateSheet(tester, bigPhone);
      expectLinedUp(
        tester,
        'rate-star-1',
        find.ancestor(of: find.textContaining('Stars'), matching: find.byType(FormFieldLabel)).first,
        keyed('rate-stars-words'),
      );
    });

    testOnPhone('on the settle page', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      final String id = await postAndGetClaimed(tester);
      final Bounty b = containerOf(tester).read(allBountiesProvider).singleWhere((Bounty b) => b.id == id);
      await openAddress(tester, RoutePaths.settleBounty(id));
      await tapKey(tester, 'settle-claimant-${b.claims.single.claimantId}');
      await tester.ensureVisible(keyed('settle-star-1'));
      await tester.pumpAndSettle();
      expectLinedUp(
        tester,
        'settle-star-1',
        find.ancestor(of: find.textContaining('Stars'), matching: find.byType(FormFieldLabel)).first,
        keyed('settle-stars-words'),
      );
    });
  });

  group('P12 the words do not re-wrap when the box turns red at 301 characters', () {
    Future<void> expectSameWidth(WidgetTester tester, String box) async {
      final String words = List<String>.filled(30, 'word word.').join(' ').substring(0, ratingTextMax);
      await tester.enterText(keyed(box), words);
      await tester.pumpAndSettle();
      final Finder editable = find.descendant(of: keyed(box), matching: find.byType(EditableText));
      final double fits = tester.getSize(editable).width;
      final Offset at = tester.getTopLeft(editable);
      await tester.enterText(keyed(box), '${words}x');
      await tester.pumpAndSettle();
      expect(tester.getSize(editable).width, fits);
      expect(tester.getTopLeft(editable).dx, at.dx);
    }

    testOnPhone('in the rating sheet', (WidgetTester tester) async {
      await openRateSheet(tester, bigPhone);
      await expectSameWidth(tester, 'rate-text');
      expect(keyed('rate-error-text'), findsOneWidget, reason: 'red at 301');
    });

    testOnPhone('on the settle page', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      final String id = await postAndGetClaimed(tester);
      final Bounty b = containerOf(tester).read(allBountiesProvider).singleWhere((Bounty b) => b.id == id);
      await openAddress(tester, RoutePaths.settleBounty(id));
      await tapKey(tester, 'settle-claimant-${b.claims.single.claimantId}');
      await expectSameWidth(tester, 'settle-text');
      expect(keyed('settle-error-text'), findsOneWidget);
    });
  });

  group('P13 the same words everywhere', () {
    testOnPhone('"Reported" is the dashboards\' chip on the service page too', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
      await openAddress(tester, RoutePaths.service('p01'));
      await pressRow(tester);
      final String first = listed(tester).first;
      expect(tester.widget(keyed('flyer-rating-reported-$first')), isA<DashChip>());
      expect(tester.widget<DashChip>(keyed('flyer-rating-reported-$first')).words, 'Reported');
    });

    test('a request\'s title is in curly quotes, as on the settle page', () {
      expect(studentRatedBody(4, 'Ride to JFK'), contains('“Ride to JFK”'));
    });

    testOnPhone('"Show more" beside "Showing 8 of 89" names no number that disagrees', (WidgetTester tester) async {
      await openStaffPhone(tester);
      final Finder count = keyed('dash-ratings-count');
      await scrollTo(tester, count);
      final String showing = tester.widget<Text>(find.descendant(of: count, matching: find.byType(Text))).data!;
      final RegExpMatch m = RegExp(r'Showing (\d+) of (\d+)').firstMatch(showing)!;
      final int shown = int.parse(m.group(1)!);
      final int total = int.parse(m.group(2)!);
      final String more = tester
          .widget<Text>(find.descendant(of: keyed('dash-ratings-show-all'), matching: find.byType(Text)).first)
          .data!;
      expect(more == 'Show more' || more == 'Show ${total - shown} more', isTrue, reason: '$more beside $showing');
    });
  });

  group('P14 two older faults', () {
    for (final String id in <String>['b09', 'b24']) {
      testOnPhone('the tear-off strip cuts the service\'s name between words ($id)', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await openAddress(tester, RoutePaths.service(id));
        final Finder tab = find.descendant(of: keyed('flyer-tab-name').first, matching: find.byType(Text)).first;
        final String shown = tester.widget<Text>(tab).data!;
        final String name = tester.widget<Text>(keyed('flyer-name')).data!;
        expect(shown == name || (shown.endsWith('…') && name.startsWith(shown.substring(0, shown.length - 1))),
            isTrue, reason: shown);
        if (shown != name) {
          // Cut where a word ends.
          expect(name[shown.length - 1], anyOf(' ', ',', '&'), reason: shown);
        }
        final RenderParagraph drawn =
            tester.renderObject<RenderParagraph>(find.descendant(of: tab, matching: find.byType(RichText)));
        expect(drawn.didExceedMaxLines, isFalse, reason: 'nothing cut mid-letter');
      });
    }

    testOnPhone('a student\'s own Looking For request says "MOST YOU\'D PAY"; another\'s "MOST THEY\'D PAY"', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      final String id = await postAndGetClaimed(tester);
      await openAddress(tester, RoutePaths.bounty(id));
      expect(find.text("MOST YOU'D PAY", skipOffstage: false), findsOneWidget);
      expect(find.text("MOST THEY'D PAY", skipOffstage: false), findsNothing);
      final Bounty other = containerOf(tester)
          .read(allBountiesProvider)
          .firstWhere((Bounty b) => b.ownerId != demoStudentId && b.isOpen);
      await openAddress(tester, RoutePaths.bounty(other.id));
      expect(find.text("MOST THEY'D PAY", skipOffstage: false), findsOneWidget);
    });
  });
}

/// The least room under a sheet's buttons on the short phone: the sheet's own bottom margin. (There the sheet is as
/// tall as a sheet may be and its content a little taller, so it scrolls instead.)
const double shortPhoneLeast = 24;
