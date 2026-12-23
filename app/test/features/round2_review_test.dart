// The screen reviewer's faults of 2026-12-20 (round 2), each checked where it was seen:
//   M3  a conversation open on a laptop with the rail hidden keeps the glass tab bar and the bar's three buttons;
//   M4  on the dark pages the bell, Settings and the account disc read on the navy (contrast of the icon);
//   M7  a meal note carries its action word; your own note offers "Delete", and a tap elsewhere on it opens nothing;
//   M8  a meal note shows no price line ("Free");
//   M10 the phone's Meal menu rows keep their four actions on one line at 375;
//   M12 the seven day chips of the dish form sit on one line at 1280 and 1100, four and three on a phone;
//   P6  the Looking For form's three-way question is first, so pressing Meal moves nothing, and the words typed for
//       an item come back from Meal;
//   P11 a trade's pass says "Traded" and "Traded at", and one line for each side;
//   P16 after giving lunch, lunch trades and asks offer no action, on Home and on the board.
// And the reviewer's cases round 1 already fixed: the delete prompt over the board is the light sheet, and the
// moon on a dinner note.
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/router/student_frame.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/presentation/bounty_note.dart';
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meal_asks.dart';
import 'package:lcm/features/listings/meals/data/meal_menu.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/listings/meals/presentation/meals_today_row.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

DateTime _at(int hour, [int minute = 0]) => collegeInstant(2026, 12, 15, hour, minute);

Future<void> _tap(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key).last), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key).last);
  await tester.pumpAndSettle();
}

Future<void> _openMeals(WidgetTester tester, {Size? window, DateTime? now}) async {
  final DateTime when = now ?? _at(12, 10);
  await pumpApp(tester, signedIn: true, now: when, clock: () => when);
  containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
  if (window != null) await useWindow(tester, window);
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

MealsToday _today(WidgetTester tester) => containerOf(tester).read(mealsTodayProvider)!;

double _luminance(Color c) {
  double channel(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrast(Color a, Color b) {
  final double la = _luminance(a);
  final double lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  setUpAll(loadRealFontOnPhone);

  group('M3: a conversation open on a laptop with the rail hidden', () {
    for (final double width in <double>[1280, 1100]) {
      testWidgets('at $width it keeps the glass tab bar and the three buttons, and the bar leaves it', (
        WidgetTester tester,
      ) async {
        await pumpApp(tester, signedIn: true, stored: <String, Object>{railHiddenKey: true});
        await useWindow(tester, Size(width, 900));
        await openAddress(tester, RoutePaths.chat('chat-demo-sale-3'));
        expect(_keyed('shell-tab-bar').hitTestable(), findsOneWidget);
        for (final String door in <String>['shell-notifications', 'shell-settings', 'shell-account']) {
          expect(find.byKey(Key(door)).hitTestable(), findsOneWidget, reason: door);
        }
        // The bar's Home leaves the conversation for Home.
        await tester.tap(find.descendant(of: _keyed('shell-tab-bar'), matching: find.text('Home')).first);
        await tester.pumpAndSettle();
        expect(find.byType(StudentRail), findsNothing);
        expect(tester.takeException(), isNull);
      }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
    }
  });

  // B1 (round 3): the conversation's card ends above the glass bar; a tap at the message box's left end focuses it.
  for (final Size window in <Size>[const Size(1280, 800), const Size(1100, 720), const Size(1024, 640)]) {
    testWidgets('B1: at ${window.width.toInt()} by ${window.height.toInt()} the glass bar never lies on the message '
        'box', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true, stored: <String, Object>{railHiddenKey: true});
      await useWindow(tester, window);
      await openAddress(tester, RoutePaths.chat('chat-demo-sale-3'));
      final Rect box = tester.getRect(find.byKey(const Key('chat-box')).hitTestable());
      final Rect bar = tester.getRect(_keyed('shell-tab-bar').hitTestable());
      expect(box.overlaps(bar), isFalse, reason: 'box $box, bar $bar');
      await tester.tapAt(Offset(box.left + 8, box.center.dy));
      await tester.pumpAndSettle();
      final EditableText field = tester.widget<EditableText>(
        find.descendant(of: find.byKey(const Key('chat-box')), matching: find.byType(EditableText)),
      );
      expect(field.focusNode.hasFocus, isTrue);
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }

  testWidgets('M4: on the Bounty Board the bar\'s bell and gear read on the navy as on a light page', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, stored: <String, Object>{railHiddenKey: true});
    await useWindow(tester, const Size(1280, 900));
    Color iconOf(String key) =>
        tester.widget<Icon>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(Icon)).first).color!;
    Color groundOf(String key) {
      final Element icon = tester.element(find.descendant(of: find.byKey(Key(key)), matching: find.byType(Icon)).first);
      Color? ground;
      icon.visitAncestorElements((Element e) {
        final Widget w = e.widget;
        if (w is Container && w.decoration is ShapeDecoration) {
          ground = (w.decoration! as ShapeDecoration).color;
          return false;
        }
        return true;
      });
      return ground!;
    }

    // A light page first, then the dark board.
    for (final String tab in <String>['tab-home', 'tab-bounties']) {
      final String word = tab == 'tab-home' ? 'Home' : 'Looking For';
      await tester.tap(find.descendant(of: _keyed('shell-tab-bar'), matching: find.text(word)).first);
      await tester.pumpAndSettle();
      for (final String door in <String>['shell-notifications', 'shell-settings']) {
        final Color icon = iconOf(door);
        // The light page's ground is see-through grey over the page colour.
        final Color ground = Color.alphaBlend(groundOf(door), tab == 'tab-home' ? AppColors.canvas : AppBoard.wallTop);
        // On the board the ground is the navy chip's; it must not be the light page's grey.
        if (tab == 'tab-bounties') expect(_luminance(ground), lessThan(0.1), reason: '$door ground on the board');
        expect(_contrast(icon, ground), greaterThanOrEqualTo(4.5), reason: '$door on $tab');
      }
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  group('meal notes on the board (phone)', () {
    testOnPhone('M7/M8: another student\'s ask says "Give my meal", a trade "Trade", no "Free" line; your own note '
        'says "Delete", and a tap elsewhere on it opens nothing', (WidgetTester tester) async {
      await _openMeals(tester);
      // Post an ask of one's own.
      expect(await containerOf(tester).read(mealsTodayProvider.notifier).ask(MealType.dinner), isNotNull);
      await tester.pumpAndSettle();
      final MealsToday t = _today(tester);
      final MealAsk mine = t.myAsks.single;
      final MealAsk theirs = t.asks.first;
      final MealTrade trade = t.trades.first;
      await _tap(tester, 'tab-bounties');
      await _tap(tester, 'bounty-chip-meals');
      String actionOf(String id) {
        final Widget w = tester.widget(_keyed('bounty-note-action-$id'));
        // Your own note's word stands apart from its target (round 4 R10).
        return w is Text ? w.data! : tester.widget<Text>(_keyed('bounty-note-action-word-$id')).data!;
      }
      expect(actionOf('meal-ask:${theirs.id}'), 'Give my meal');
      expect(actionOf('meal-trade:${trade.id}'), 'Trade');
      expect(actionOf('meal-ask:${mine.id}'), 'Delete');
      for (final String id in <String>['meal-ask:${theirs.id}', 'meal-trade:${trade.id}', 'meal-ask:${mine.id}']) {
        expect(find.descendant(of: _keyed('bounty-note-$id'), matching: find.text('Free')), findsNothing, reason: id);
      }
      // B4 (round 3): your own "Delete" answers on the note's whole text width, at least 44 points tall.
      // (Sizes in the note's own points: the board may draw its notes tilted and scaled.)
      final Size target = tester.renderObject<RenderBox>(_keyed('bounty-note-action-meal-ask:${mine.id}')).size;
      final Size noteBox = tester.renderObject<RenderBox>(_keyed('bounty-note-meal-ask:${mine.id}')).size;
      expect(target.height, greaterThanOrEqualTo(44));
      expect(target.width, closeTo(noteBox.width - 2 * BountyNoteCard.sidePadding, 1));
      // R10 (round 4): the word sits straight under the status, and the target reaches down to the note's foot.
      final String ownId = 'meal-ask:${mine.id}';
      final RenderBox word = tester.renderObject<RenderBox>(_keyed('bounty-note-action-word-$ownId'));
      final RenderBox status = tester.renderObject<RenderBox>(_keyed('bounty-note-status-$ownId'));
      final RenderBox note = tester.renderObject<RenderBox>(_keyed('bounty-note-$ownId'));
      final double statusBottom = status.localToGlobal(Offset(0, status.size.height), ancestor: note).dy;
      final double wordTop = word.localToGlobal(Offset.zero, ancestor: note).dy;
      expect(wordTop - statusBottom, lessThanOrEqualTo(AppSpace.s2 + 0.5));
      final RenderBox hit = tester.renderObject<RenderBox>(_keyed('bounty-note-action-$ownId'));
      // (Within 3 points: the note's own box is drawn tilted, which moves a corner a point or two.)
      expect(hit.localToGlobal(Offset(0, hit.size.height), ancestor: note).dy, closeTo(note.size.height, 3));
      // Taps on the tilted note: at the word's centre, and 18 points above and below it, each open the question.
      final Offset centre = word.localToGlobal(word.size.center(Offset.zero));
      for (final double dy in <double>[0, -18, 18]) {
        await tester.tapAt(centre + Offset(0, dy));
        await tester.pumpAndSettle();
        expect(_keyed('meal-delete-confirm'), findsOneWidget, reason: 'a tap ${dy.toInt()} points off');
        await tester.tap(_keyed('meal-delete-cancel'));
        await tester.pumpAndSettle();
      }
      // Your own note: a tap on its title opens nothing.
      final Finder ownNote = _keyed('bounty-note-meal-ask:${mine.id}');
      await tester.tap(find.descendant(of: ownNote, matching: find.byType(Text)).first);
      await tester.pumpAndSettle();
      expect(_keyed('meal-delete-confirm'), findsNothing);
      // Its "Delete" asks, on the light sheet, and names the release time.
      await _tap(tester, 'bounty-note-action-meal-ask:${mine.id}');
      expect(_keyed('meal-delete-confirm'), findsOneWidget);
      expect(find.textContaining('You can post again before 10:30\u00A0PM.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testOnPhone('P16: after giving lunch, lunch asks and trades offer no action on Home and on the board', (
      WidgetTester tester,
    ) async {
      await _openMeals(tester, now: _at(12, 10));
      expect(await containerOf(tester).read(mealsTodayProvider.notifier).give(MealType.lunch), isNotNull);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      final MealsToday t = _today(tester);
      final List<MealAsk> lunchAsks = <MealAsk>[for (final MealAsk a in t.asks) if (a.type == MealType.lunch) a];
      final List<MealTrade> lunchTrades = <MealTrade>[
        for (final MealTrade x in t.trades)
          if (x.type == MealType.lunch) x,
      ];
      expect(lunchAsks.isNotEmpty || lunchTrades.isNotEmpty, isTrue);
      // Home: no "Give my meal" or "Trade" on their cards.
      for (final MealStubEntry e in mealStubsFor(t)) {
        if ((e.kind == MealStubKind.wanted || e.kind == MealStubKind.trade) && mealStubType(e) == MealType.lunch) {
          expect(e.canAct, isFalse);
        }
      }
      for (final MealAsk a in lunchAsks) {
        expect(_keyed('meal-give-to-${a.id}'), findsNothing);
      }
      for (final MealTrade x in lunchTrades) {
        expect(_keyed('meal-trade-${x.id}'), findsNothing);
      }
      // The board: those notes carry no action, and a tap opens nothing.
      await _tap(tester, 'tab-bounties');
      await _tap(tester, 'bounty-chip-meals');
      for (final MealTrade x in lunchTrades) {
        expect(_keyed('bounty-note-action-meal-trade:${x.id}'), findsNothing);
        await _tap(tester, 'bounty-note-meal-trade:${x.id}');
        expect(_keyed('meal-take-trade-confirm'), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('a dinner note shows the moon, a lunch note the sun', (WidgetTester tester) async {
      Bounty note(bool dinner) => Bounty(
            id: 'meal-ask:x',
            ownerId: 's1',
            ownerName: 'Shmuel Tessler',
            tenantId: '',
            kind: BountyKind.item,
            title: 'Dinner · Any dish',
            details: '',
            budget: 0,
            postedAt: _at(17),
            mealTag: 'MEAL',
            mealDinner: dinner,
          );
      expect(bountyNoteIcon(note(true)), AppIcons.dinner);
      expect(bountyNoteIcon(note(false)), AppIcons.lunch);
    });
  });

  testOnPhone('M10: the phone\'s Meal menu rows keep Edit, the two arrows and Switch off/on on one line at 375', (
    WidgetTester tester,
  ) async {
    await openDeveloperPhone(tester);
    tester.view.physicalSize = const Size(375, 667) * phonePixelRatio;
    await tester.pumpAndSettle();
    await openSection(tester, DashSection.mealMenu);
    final Iterable<Element> rows = find.byWidgetPredicate(
      (Widget w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('dash-dish:'),
      skipOffstage: false,
    ).evaluate();
    expect(rows, isNotEmpty);
    int checked = 0;
    for (final Element row in rows.take(4)) {
      final String id = (row.widget.key! as ValueKey<String>).value.substring('dash-dish:'.length);
      final List<String> keys = <String>['dash-dish-edit:$id', 'dash-dish-up:$id', 'dash-dish-down:$id'];
      final Finder sw = find.byWidgetPredicate(
        (Widget w) =>
            w.key == Key('dash-dish-off:$id') || w.key == Key('dash-dish-on:$id'),
        skipOffstage: false,
      );
      final double top = tester.getRect(_keyed(keys.first)).top;
      for (final String k in keys.skip(1)) {
        expect(tester.getRect(_keyed(k)).top, closeTo(top, 0.5), reason: k);
      }
      expect(tester.getRect(sw.first).top, closeTo(top, 0.5), reason: 'switch of $id');
      checked++;
    }
    expect(checked, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  group('M12: the dish form\'s seven day chips', () {
    for (final double width in <double>[1280, 1100]) {
      testWidgets('one line at $width', (WidgetTester tester) async {
        await openDeveloperDesktop(tester, size: Size(width, 800));
        await go(tester, DeskSection.mealMenu);
        await tester.tap(find.byKey(const Key('dash-dish-add')).first);
        await tester.pumpAndSettle();
        final List<double> tops = <double>[
          for (int d = 1; d <= 7; d++) tester.getRect(_keyed('dash-dish-day-$d')).top,
        ];
        expect(tops.toSet(), hasLength(1));
      }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
    }
    testOnPhone('four and three on a phone', (WidgetTester tester) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.mealMenu);
      await _tap(tester, 'dash-dish-add');
      final List<double> tops = <double>[
        for (int d = 1; d <= 7; d++) tester.getRect(_keyed('dash-dish-day-$d')).top,
      ];
      final Map<double, int> perLine = <double, int>{};
      for (final double t in tops) {
        perLine[t] = (perLine[t] ?? 0) + 1;
      }
      expect(perLine.values.toList()..sort(), anyOf(equals(<int>[7]), equals(<int>[3, 4])));
    });
  });

  group('P6: the Looking For form', () {
    for (final Size? window in <Size?>[null, const Size(1280, 800)]) {
      testWidgets('the three chips stay put when Meal is pressed, and an item\'s words come back from Meal '
          '(${window == null ? 'phone' : 'laptop'})', (WidgetTester tester) async {
        await _openMeals(tester, window: window, now: _at(9));
        containerOf(tester).read(appRouterProvider).push(RoutePaths.newBounty);
        await tester.pumpAndSettle();
        await _tap(tester, 'bounty-kind-item');
        final Finder box = find.descendant(of: _keyed('bounty-title'), matching: find.byType(EditableText));
        await tester.enterText(box, 'Desk lamp');
        await tester.pumpAndSettle();
        final Rect before = tester.getRect(_keyed('bounty-kind-meal'));
        await _tap(tester, 'bounty-kind-meal');
        expect(tester.getRect(_keyed('bounty-kind-meal')).top, closeTo(before.top, 1));
        await _tap(tester, 'bounty-kind-item');
        expect(find.descendant(of: _keyed('bounty-title'), matching: find.text('Desk lamp')), findsOneWidget);
      }, variant: TargetPlatformVariant.only(window == null ? TargetPlatform.iOS : TargetPlatform.macOS));
    }
  });

  testOnPhone('P11: a trade\'s pass says Traded, Traded at, and one line for each side', (WidgetTester tester) async {
    await _openMeals(tester);
    final MealTrade trade = _today(tester).trades.firstWhere((MealTrade x) => x.wantDishId == null);
    await _tap(tester, 'meal-trade-${trade.id}');
    await _tap(tester, 'meal-take-trade-have');
    final MealDish give =
        _today(tester).menu.firstWhere((MealDish d) => d.type == MealType.lunch && d.id != trade.haveDishId);
    await _tap(tester, 'dish-choice-${give.id}');
    await _tap(tester, 'meal-take-trade-confirm');
    String words(String key) => tester.widget<Text>(_keyed(key)).data!.replaceAll('\u00A0', ' ');
    expect(words('meal-pass-state'), 'Traded');
    expect(find.descendant(of: _keyed('meal-pass-claimed-at'), matching: find.text('Traded at')), findsOneWidget);
    expect(words('meal-pass-sentence'), "Pick up ${trade.haveDishName}. It is under ${trade.owner.name}'s name.");
    expect(words('meal-pass-pick-up'), '${trade.owner.name} picks up your ${give.name} under your name.');
    // C9 (round 3): a two-way arrow, and under each name what that student gives.
    expect(tester.widget<Icon>(_keyed('meal-pass-arrow')).icon, AppIcons.tradeBothWays);
    expect(find.descendant(of: _keyed('meal-pass-giver'), matching: find.text('gives ${trade.haveDishName}')),
        findsOneWidget);
    expect(
      find.descendant(of: _keyed('meal-pass-receiver'), matching: find.text('gives ${give.name}')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testOnPhone('the delete prompt over the board is the light sheet (round 1, reviewer\'s 390 case)', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844) * phonePixelRatio;
    await _openMeals(tester);
    await containerOf(tester).read(mealsTodayProvider.notifier).ask(MealType.dinner);
    await tester.pumpAndSettle();
    final MealAsk mine = _today(tester).myAsks.single;
    await _tap(tester, 'tab-bounties');
    await _tap(tester, 'bounty-chip-meals');
    await _tap(tester, 'bounty-note-action-meal-ask:${mine.id}');
    final Element title = tester.element(find.text('Delete your dinner ask?'));
    Color? panel;
    title.visitAncestorElements((Element e) {
      final Widget w = e.widget;
      if (w is DecoratedBox && w.decoration is ShapeDecoration && (w.decoration as ShapeDecoration).color != null) {
        panel = (w.decoration as ShapeDecoration).color;
        return false;
      }
      return true;
    });
    expect(_luminance(panel!), greaterThan(0.8));
    final RenderParagraph words = tester.renderObject<RenderParagraph>(
      find.descendant(of: find.text('Delete your dinner ask?'), matching: find.byType(RichText)),
    );
    expect(_contrast(words.text.style!.color!, panel!), greaterThanOrEqualTo(4.5));
  });

  // T4 (round 3, 2026-12-21): taking a trade closes the student's own ask for that meal time; the app says so once.
  testOnPhone('taking a lunch trade with a lunch ask up says "Your lunch ask came down."', (WidgetTester tester) async {
    await _openMeals(tester);
    await containerOf(tester).read(mealsTodayProvider.notifier).ask(MealType.lunch);
    await tester.pumpAndSettle();
    final MealTrade trade = _today(tester).trades.firstWhere(
      (MealTrade x) => x.type == MealType.lunch && x.wantDishId != null,
    );
    await _tap(tester, 'meal-trade-${trade.id}');
    await _tap(tester, 'meal-take-trade-confirm');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Your lunch ask came down.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
