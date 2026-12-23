// What the first run on the real local stack found cut or cramped (2026-12-20), checked where it was seen:
//   - the phone's Looking For form for a meal: its help line ("Your trade goes on the Bounty Board ...") was cut by
//     the Post bar; at 375 by 667, and at a large text size, the whole line is in the scrolling part, never cut;
//   - a meal note on the Bounty Board at 375 wide (two columns): a 20-letter username and "just now", and the status
//     ("Ends 11:59 PM"; the owner's "Your ask · ends ..."), each whole;
//   - Home's meal cards: the first line ("Lunch for e2e.student.b") whole on a laptop whenever the row has room, and
//     wrapped to a second line on a narrow phone before it is ever cut;
//   - the pass dialog on a laptop window 800 points tall: as much room under its last link as above its close button.
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/form_parts.dart';
import 'package:lcm/core/widgets/fade_mask.dart';
import 'package:lcm/core/widgets/corkboard/cork_pieces.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/presentation/bounty_board_layout.dart';
import 'package:lcm/features/bounties/presentation/bounty_note.dart';
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meal_asks.dart';
import 'package:lcm/features/listings/meals/data/meal_menu.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/listings/meals/presentation/meal_pass_screen.dart' show passScrollGutter;
import 'package:lcm/features/listings/meals/data/meal_words.dart';

import '../../../support/dashboard_driver.dart';
import '../../../support/pump_app.dart';
import '../../../support/real_font.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Tuesday 15 December 2026 at [hour]:[minute] on the college's clock.
DateTime _at(int hour, [int minute = 0]) => collegeInstant(2026, 12, 15, hour, minute);

Future<void> _open(WidgetTester tester, {Size? phone, Size? window, double textScale = 1, DateTime? now}) async {
  final DateTime when = now ?? _at(12, 10);
  await pumpApp(tester, signedIn: true, now: when, clock: () => when);
  containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
  if (textScale != 1) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  if (window != null) {
    await useWindow(tester, window);
  } else if (phone != null) {
    tester.view.physicalSize = phone * phonePixelRatio;
    tester.view.padding = FakeViewPadding(top: 20 * phonePixelRatio);
    tester.view.viewPadding = tester.view.padding;
  }
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key).last), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key).last);
  await tester.pumpAndSettle();
}

/// Every text under [where] that ends cut (more words than its lines hold).
List<String> _cutIn(Finder where) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines) (e.widget as RichText).text.toPlainText(),
    ];

MealsToday _today(WidgetTester tester) => containerOf(tester).read(mealsTodayProvider)!;

/// A 20-letter username, as the server build shows on a meal note.
const String _longName = 'e2e.student.abcdefgh';

void main() {
  setUpAll(loadRealFontOnPhone);

  for (final double scale in <double>[1, 1.3]) {
    testOnPhone('the phone\'s meal form at 375 by 667 shows its whole help line above the Post bar (text x$scale)', (
      WidgetTester tester,
    ) async {
      await _open(tester, phone: const Size(375, 667), textScale: scale, now: _at(9));
      containerOf(tester).read(appRouterProvider).push(RoutePaths.newMealTrade);
      await tester.pumpAndSettle();
      await _tap(tester, 'meal-type-lunch');
      // The help line is in the form, whole, and once scrolled into view it ends above the bar.
      final Finder intro = find.text(tradeIntro);
      expect(intro, findsOneWidget);
      // Scrolled to its end, the form shows the line above the bar.
      final ScrollableState form = tester.state<ScrollableState>(
        find.ancestor(of: intro, matching: find.byType(Scrollable)).first,
      );
      form.position.jumpTo(form.position.maxScrollExtent);
      await tester.pumpAndSettle();
      final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: intro, matching: find.byType(RichText)),
      );
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(tester.getRect(intro).bottom, lessThanOrEqualTo(tester.getRect(_keyed('meal-submit').last).top));
      // The bar no longer carries it, so nothing there is cut either.
      expect(_cutIn(_keyed('meal-submit').last), isEmpty);
    });
  }

  for (final bool mine in <bool>[false, true]) {
    testOnPhone('a meal note at 375 wide keeps a 20-letter name, "just now" and its status whole '
        '(${mine ? 'the owner\'s' : 'another student\'s'})', (WidgetTester tester) async {
      usePhoneScreen(tester);
      tester.view.physicalSize = const Size(375, 667) * phonePixelRatio;
      await loadRealFontOnPhone();
      final DateTime posted = _at(12, 10);
      final Bounty note = Bounty(
        id: 'meal-ask:a1',
        ownerId: 's1',
        ownerName: _longName,
        tenantId: '',
        kind: BountyKind.item,
        title: 'Lunch · Baked Ziti',
        details: 'Pick up after 6 please',
        budget: 0,
        postedAt: posted,
        mealTag: askTag,
        mealLine: mealNoteLine,
        mealStatus: mealNoteStatusWords(mine ? 'Your ask' : null, _at(23, 59)),
      );
      expect(note.ownerName.length, 20);
      late double noteWidth;
      late double noteHeight;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(375, 667)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: DefaultTextStyle(
              // The phone's own font, as the app draws with it on an iPhone (real_font.dart loads it).
              style: AppType.body.copyWith(fontFamily: 'CupertinoSystemText'),
              child: Builder(
                builder: (BuildContext context) {
                  final BountyBoardLayout layout = BountyBoardLayout.compute(
                    bounties: <Bounty>[note],
                    // The board's width on a 375-wide phone: the screen less the board's inset each side.
                    width: 375 - 2 * CorkMetrics.boardSideInset,
                    noteHeight: (Bounty b, double w) => BountyNoteCard.heightFor(
                      b,
                      noteWidth: w,
                      context: context,
                      status: BountyNoteCard.statusWords(b, mine: mine),
                      ago: 'just now',
                    ),
                  );
                  final BountyNoteBox box = layout.notes.single;
                  noteWidth = box.rect.width;
                  noteHeight = box.rect.height;
                  return Stack(
                    children: <Widget>[
                      BountyNoteCard(box: box, ago: 'just now', mine: mine, onTap: () {}),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
      // Two columns at 375: a narrow note.
      expect(noteWidth, lessThan(180));
      expect(noteHeight, greaterThan(0));
      final Finder card = _keyed('bounty-note-meal-ask:a1');
      expect(find.descendant(of: card, matching: find.text('$_longName · just\u00A0now')), findsOneWidget);
      expect(
        find.descendant(
          of: card,
          // Your own wraps before "ends", and its dot goes (round 4 R10).
          matching: find.text(mine ? 'Your ask\nends\u00A011:59\u00A0PM' : 'Ends 11:59\u00A0PM'),
        ),
        findsOneWidget,
      );
      expect(_cutIn(card), isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a laptop\'s Home cards keep every first line whole while the row has room', (WidgetTester tester) async {
    await _open(tester, window: const Size(1280, 800));
    final MealsToday t = _today(tester);
    expect(t.asks, isNotEmpty);
    final Finder row = _keyed('meals-stubs');
    expect(row, findsOneWidget);
    expect(_cutIn(row), isEmpty);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  for (final Size phone in <Size>[const Size(375, 667), phoneSize]) {
    testOnPhone('a phone\'s Home cards wrap a long first line rather than cut it (${phone.width.toInt()} wide)', (
      WidgetTester tester,
    ) async {
      await _open(tester, phone: phone);
      final Finder row = _keyed('meals-stubs');
      expect(row, findsOneWidget);
      expect(_cutIn(row), isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  // 800 tall, where it was seen; and 770, where the practice copy's pass (a line shorter than the server build's,
  // whose usernames wrap the pick-up sentence) is as tall for its window as the server's was at 800.
  // And (M5, round 2) at 1100 by 720 and 1024 by 640, where the ticket scrolls and the two actions stay pinned at the
  // dialog's foot, on screen without scrolling.
  for (final Size window in <Size>[
    const Size(1280, 800),
    const Size(1280, 770),
    const Size(1100, 720),
    const Size(1024, 640),
  ]) {
    testWidgets('on a laptop window ${window.width.toInt()} by ${window.height.toInt()} the pass dialog shows "Open '
        'chat" and "Cancel trade" and leaves as much room under them as above its close button', (
      WidgetTester tester,
    ) async {
      await _open(tester, window: window);
      final MealTrade trade = _today(tester).trades.firstWhere((MealTrade x) => x.wantDishId == null);
      await _tap(tester, 'meal-trade-${trade.id}');
      await _tap(tester, 'meal-take-trade-have');
      final String give =
          _today(tester).menu.firstWhere((MealDish d) => d.type == MealType.lunch && d.id != trade.haveDishId).id;
      await _tap(tester, 'dish-choice-$give');
      await _tap(tester, 'meal-take-trade-confirm');
      final Rect dialog = tester.getRect(_keyed('meal-pass-dialog'));
      final Rect close = tester.getRect(_keyed('meal-pass-close'));
      final Rect link = tester.getRect(_keyed('meal-cancel-trade'));
      final double above = close.top - dialog.top;
      // At rest, without scrolling.
      expect(dialog.bottom - link.bottom, greaterThanOrEqualTo(above - 0.5),
          reason: 'dialog $dialog, close $close, link $link');
      expect(link.bottom, lessThanOrEqualTo(window.height));
      final Rect chat = tester.getRect(_keyed('meal-pass-chat'));
      expect(chat.top, greaterThanOrEqualTo(dialog.top));
      expect(chat.bottom, lessThanOrEqualTo(link.top + 0.5));
      // R3 (round 4): the ticket keeps its full width, with the scrollbar's gutter outside it; at 1280 by 800 it is
      // whole with no fade; at 1024 by 640 it scrolls and its foot fades, the actions pinned below.
      final Rect ticket = tester.getRect(_keyed('meal-pass-ticket'));
      final Rect scroll = tester.getRect(_keyed('meal-pass-scroll'));
      expect(ticket.width, AppMeals.passWidth);
      expect(scroll.right - ticket.right, greaterThanOrEqualTo(passScrollGutter - 0.5));
      final ScrollPosition position = tester.state<ScrollableState>(
        find.descendant(of: _keyed('meal-pass-scroll'), matching: find.byType(Scrollable)).first,
      ).position;
      final FadeMask fade = tester.widget<FadeMask>(
        find.ancestor(of: _keyed('meal-pass-scroll'), matching: find.byType(FadeMask)).first,
      );
      if (window == const Size(1280, 800)) {
        expect(position.maxScrollExtent, 0);
        expect(fade.end, isFalse);
      }
      if (window == const Size(1024, 640)) {
        expect(position.maxScrollExtent, greaterThan(0));
        expect(fade.end, isTrue);
      }
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }

  // P7: the whole trade form, at 1100 by 720 without scrolling.
  testWidgets('the trade form fits a 1100 by 720 window without scrolling', (WidgetTester tester) async {
    await _open(tester, window: const Size(1100, 720), now: _at(9));
    containerOf(tester).read(appRouterProvider).push(RoutePaths.newMealTrade);
    await tester.pumpAndSettle();
    final Rect last = tester.getRect(_keyed('meal-trade-want'));
    final Rect submit = tester.getRect(_keyed('meal-submit').last);
    expect(last.bottom, lessThanOrEqualTo(submit.top - 8));
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  // T3 (2026-12-21): a trade note's title shows both dishes whole at 375 (it was cut "Teriyaki…").
  testOnPhone('a trade note at 375 wide shows both dishes whole', (WidgetTester tester) async {
    usePhoneScreen(tester);
    tester.view.physicalSize = const Size(375, 667) * phonePixelRatio;
    await loadRealFontOnPhone();
    final Bounty note = Bounty(
      id: 'meal-trade:t1',
      ownerId: 's1',
      ownerName: 'Eitan Roth',
      tenantId: '',
      kind: BountyKind.item,
      title: 'Chef Salad with Salmon for Sweet & Sour Meatballs',
      details: 'Lunch trade',
      budget: 0,
      postedAt: _at(11, 30),
      mealTag: tradeTag,
      mealStatus: mealNoteStatusWords(null, _at(16, 30)),
      mealAction: 'Trade',
    );
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(375, 667)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: DefaultTextStyle(
            style: AppType.body.copyWith(fontFamily: 'CupertinoSystemText'),
            child: Builder(
              builder: (BuildContext context) {
                final BountyBoardLayout layout = BountyBoardLayout.compute(
                  bounties: <Bounty>[note],
                  width: 375 - 2 * CorkMetrics.boardSideInset,
                  noteHeight: (Bounty b, double w) => BountyNoteCard.heightFor(
                    b,
                    noteWidth: w,
                    context: context,
                    status: BountyNoteCard.statusWords(b, mine: false),
                    ago: '40m ago',
                  ),
                );
                return Stack(
                  children: <Widget>[
                    BountyNoteCard(box: layout.notes.single, ago: '40m ago', mine: false, onTap: () {}),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
    final Finder card = _keyed('bounty-note-meal-trade:t1');
    expect(find.descendant(of: card, matching: find.textContaining('…')), findsNothing);
    expect(_cutIn(card), isEmpty);
    expect(tester.takeException(), isNull);
  });

  // C5 (round 3): with the error line under "I have", the whole trade form still fits 1100 by 720; and the heading
  // stands outside the scrolling column. R4 (round 4): 16 points to spare above the foot (round 3 left about 5).
  testWidgets('the trade form with its "I have" error still fits a 1100 by 720 window', (WidgetTester tester) async {
    await _open(tester, window: const Size(1100, 720), now: _at(9));
    containerOf(tester).read(appRouterProvider).push(RoutePaths.newMealTrade);
    await tester.pumpAndSettle();
    await _tap(tester, 'meal-submit');
    expect(_keyed('meal-trade-have-error'), findsOneWidget);
    final Rect last = tester.getRect(_keyed('meal-trade-want'));
    // The foot: the bar that holds "Post trade", drawn over the page's bottom.
    final Rect foot =
        tester.getRect(find.ancestor(of: _keyed('meal-submit').last, matching: find.byType(FormSubmitBar)));
    // R4 (round 4): with room to spare, about 10 points more than round 3 left.
    expect(last.bottom, lessThanOrEqualTo(foot.top - 16));
    expect(find.ancestor(of: _keyed('meal-form-heading'), matching: find.byType(CustomScrollView)), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
