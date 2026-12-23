// Hiding the students' rail (core/router/student_frame.dart, 2026-12-20), the logo that goes Home, and the rail's
// "Looking For": at 1280 and 1100 wide (the wide rail and the narrow one) and at a phone's width.
//
//   - a grip set into the rail's right edge, near the middle of its height, hides it: the rail goes, the page takes the
//     whole width, and the phone's glass tab bar comes in at the bottom, alone. The same grip waits at the window's
//     left edge at the same height and brings the rail back (chosen by Benny, 2026-12-22). Enter and Space press it, and the
//     keyboard stays on it;
//   - with the rail hidden it is there on every page, in the page's margin, over nothing;
//   - the choice is kept on this device across a reload;
//   - with the rail hidden, Notifications, Settings and Account are on the page's bar, as the phone's header holds
//     them, and each opens its page;
//   - the bar never covers a page's own foot (the Looking For form's "Post request") or a list's last rows;
//   - below the laptop width nothing changes: no rail, no menu control;
//   - the logo goes Home (the students' rail, and the developer's dashboard rail; staff go to their first page).
import 'dart:ui' show ViewFocusDirection, ViewFocusEvent, ViewFocusState;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/router/student_frame.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/form_parts.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/core/widgets/student_desk.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart' show DeskPressable, RailTipLabel;
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_shell.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';

Finder rail() => find.byKey(const Key('student-rail'));
Finder tabBar() => find.byKey(const Key('shell-tab-bar'));
Finder grip() => find.byKey(const Key('student-rail-grip'));

/// The grip as it is drawn (its box, which answers a click, is larger).
Finder drawnGrip() => find.byKey(const Key('student-rail-grip-drawn'));

Future<void> openAt(
  WidgetTester tester,
  double width, {
  double height = 900,
  Map<String, Object> stored = const <String, Object>{},
  GlassMode mode = GlassMode.solid,
}) async {
  await pumpApp(tester, signedIn: true, stored: stored, mode: mode);
  await useWindow(tester, Size(width, height));
}

Future<void> press(WidgetTester tester, Finder target) async {
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// The words a screen reader hears on the thing with [key].
String said(WidgetTester tester, Finder target) => tester.getSemantics(target).label;

/// The rail's stops, in the order Tab visits them.
const List<String> railStops = <String>[
  'student-rail-home',
  'tab-home',
  'tab-services',
  'tab-bounties',
  'tab-chats',
  'tab-bookmarks',
  'shell-notifications',
  'shell-settings',
  'shell-account',
  'student-rail-grip',
];

/// True while the keyboard is on [target] or on something inside it.
bool _holds(WidgetTester tester, Finder target) {
  final BuildContext? at = FocusManager.instance.primaryFocus?.context;
  if (at == null || target.evaluate().isEmpty) return false;
  final Element element = tester.element(target);
  if (identical(at, element)) return true;
  bool inside = false;
  (at as Element).visitAncestorElements((Element e) => !(inside = identical(e, element)));
  return inside;
}

/// What the browser tells the app when the page loses its focus and the next Tab comes into it.
Future<void> comeIn(WidgetTester tester) async {
  for (final (ViewFocusState state, ViewFocusDirection way) in <(ViewFocusState, ViewFocusDirection)>[
    (ViewFocusState.unfocused, ViewFocusDirection.undefined),
    (ViewFocusState.focused, ViewFocusDirection.forward),
  ]) {
    tester.binding.handleViewFocusChanged(ViewFocusEvent(viewId: tester.view.viewId, state: state, direction: way));
    await tester.pumpAndSettle();
  }
}

/// The glass bar as it is drawn: its box less the margin it keeps clear round itself.
Rect drawnBar(WidgetTester tester) {
  final Rect box = tester.getRect(tabBar());
  return Rect.fromLTRB(
    box.left + AppMetrics.tabBarSideInset,
    box.top + AppMetrics.tabBarBottomGap,
    box.right - AppMetrics.tabBarSideInset,
    box.bottom - AppMetrics.tabBarBottomGap,
  );
}

/// The grip's strip: 10 by 64, the last 10 points of the rail with its border, or the window's first 10.
Rect placeOf(double width, {required bool hidden, required double middle}) {
  final double edge = width >= AppDesk.railWideFrom ? AppDesk.railWide : AppDesk.railNarrow;
  return Rect.fromLTWH(hidden ? 0 : edge - 10, middle - 32, 10, 64);
}

void expectRect(Rect at, Rect wanted, String where) {
  expect(at.left, closeTo(wanted.left, 0.01), reason: where);
  expect(at.top, closeTo(wanted.top, 0.01), reason: where);
  expect(at.right, closeTo(wanted.right, 0.01), reason: where);
  expect(at.bottom, closeTo(wanted.bottom, 0.01), reason: where);
}

/// The grip, in the place and with the words it has now; near the middle of the window's height; and nothing else
/// that shows or hides.
void expectGrip(WidgetTester tester, double width, {required double height, required bool hidden}) {
  expect(grip().hitTestable(), findsOneWidget);
  expect(said(tester, grip().hitTestable()), hidden ? 'Show menu' : 'Hide menu');
  expect(find.byKey(const Key('student-rail-hide')), findsNothing);
  expect(find.byKey(const Key('student-rail-show')), findsNothing);
  final Rect drawn = tester.getRect(drawnGrip().hitTestable());
  final Rect box = tester.getRect(grip().hitTestable());
  expect(drawn.center.dy, inInclusiveRange(height / 3, height * 2 / 3), reason: 'the middle third');
  expectRect(drawn, placeOf(width, hidden: hidden, middle: box.center.dy), 'drawn, hidden: $hidden');
  expect(box.height, greaterThanOrEqualTo(44));
  expect(box.width, greaterThanOrEqualTo(24));
  expect(tester.getSemantics(grip().hitTestable()).rect.size, box.size);
  if (hidden) {
    expect(box.left, closeTo(0, 0.01));
    expect(box.right, closeTo(AppDesk.gutter, 0.01));
  } else {
    final double edge = width >= AppDesk.railWideFrom ? AppDesk.railWide : AppDesk.railNarrow;
    expect(box.right, lessThanOrEqualTo(edge + AppDesk.gutter));
  }
  // It answers wherever it is drawn.
  expect(box.expandToInclude(drawn), box);
  // Rounded on the side away from the edge it is set into, by 5.
  final BoxDecoration shape = tester.widget<AnimatedContainer>(drawnGrip().hitTestable()).decoration! as BoxDecoration;
  const Radius round = Radius.circular(5);
  expect(
    shape.borderRadius,
    hidden ? const BorderRadius.horizontal(right: round) : const BorderRadius.horizontal(left: round),
  );
  expect(
    find.descendant(
      of: grip().hitTestable(),
      matching: find.byKey(Key('student-rail-arrow-${hidden ? 'right' : 'left'}')),
    ),
    findsOneWidget,
  );
}

/// Nothing on the page that can be pressed, typed in or read lies under what the grip draws or answers in the window.
void expectGripOverNothing(WidgetTester tester, String where) {
  final Rect seen = tester.getRect(grip().hitTestable()).intersect(Offset.zero & const Size(3000, 3000));
  final Finder things = find.byWidgetPredicate(
    (Widget w) => w is RichText || w is EditableText || w is GestureDetector || w is FocusableActionDetector,
  );
  for (final Element e in things.hitTestable().evaluate()) {
    // The grip itself, and what holds the whole page (a page that puts the keyboard away on a tap, a scroll view).
    bool own = false;
    e.visitAncestorElements((Element up) {
      own = own || up.widget.key == const Key('student-rail-grip');
      return !own;
    });
    final RenderBox box = e.renderObject! as RenderBox;
    if (own || box.size.width > 500 && box.size.height > 300) continue;
    final Rect at = box.localToGlobal(Offset.zero) & box.size;
    expect(at.overlaps(seen), isFalse, reason: '$where: ${e.widget.runtimeType} $at under the grip $seen');
  }
}

/// Hidden: no rail, the glass bar alone at the bottom in the middle at a phone's width, the grip at the window's left
/// edge, and the page's room the whole window.
void expectHidden(WidgetTester tester, double width, {double height = 900}) {
  expect(tester.takeException(), isNull);
  expect(rail(), findsNothing);
  expect(tabBar(), findsOneWidget);
  final Rect whole = tester.getRect(tabBar());
  expect(whole.width, AppDesk.glassBarWidth);
  expect(whole.center.dx, closeTo(width / 2, 0.5));
  expect(whole.bottom, height);
  expect(tester.getRect(find.byType(StudentDesk).first).left, 0);
  expectGrip(tester, width, height: height, hidden: true);
}

/// Shown: the rail at the left with Account its last line, the grip on its edge over none of its lines, no glass bar.
void expectShown(WidgetTester tester, double width, {double height = 900}) {
  expect(tester.takeException(), isNull);
  expect(rail(), findsOneWidget);
  expect(tabBar(), findsNothing);
  final bool wide = width >= AppDesk.railWideFrom;
  final Rect all = tester.getRect(rail());
  expect(all.width, wide ? AppDesk.railWide : AppDesk.railNarrow);
  expect(find.text('Hide menu'), findsNothing);
  // The foot is as it was: Account last, 14 from the window's edge.
  expect(tester.getRect(find.byKey(const Key('shell-account'))).bottom, closeTo(height - AppSpace.s12 - AppSpace.s2, 0.5));
  expectGrip(tester, width, height: height, hidden: false);
  final Rect drawn = tester.getRect(drawnGrip().hitTestable());
  final Rect box = tester.getRect(grip().hitTestable());
  int lines = 0;
  for (final Element e in find.descendant(of: rail(), matching: find.byType(DeskPressable)).evaluate()) {
    final Rect line = tester.getRect(find.byElementPredicate((Element x) => x == e));
    expect(line.overlaps(drawn.expandToInclude(box)), isFalse, reason: '${e.widget.key} under the grip');
    lines++;
  }
  expect(lines, 9, reason: 'the logo and the eight places');
}

void main() {
  setUpAll(loadRealFont);

  for (final double width in <double>[1280, 1100]) {
    testOnDesktop('at $width wide the grip hides the rail, the glass bar comes in, and the grip brings it back', (
      WidgetTester tester,
    ) async {
      await openAt(tester, width);
      expectShown(tester, width);
      await press(tester, grip());
      expectHidden(tester, width);
      // The same five places and words, and Home selected.
      for (final String word in <String>['Services', 'Looking For', 'Home', 'Chats', 'Bookmarks']) {
        expect(find.descendant(of: tabBar(), matching: find.text(word)), findsOneWidget, reason: word);
      }
      // The bar changes tab, and the page keeps its laptop layout (its bar, its title).
      await press(tester, find.byKey(const Key('tab-bookmarks')));
      expect(titlePill('Bookmarks'), findsOneWidget);
      expect(find.byType(DeskPageBar), findsWidgets);
      expectHidden(tester, width);
      await press(tester, grip());
      expectShown(tester, width);
      expect(tester.widget<StudentRail>(rail()).selected, RailSpot.bookmarks);
    });

    testOnDesktop('at $width wide, with the rail hidden, Notifications, Settings and Account are on the page bar', (
      WidgetTester tester,
    ) async {
      await openAt(tester, width);
      await press(tester, grip());
      for (final (String key, String title) in <(String, String)>[
        ('shell-notifications', 'Notifications'),
        ('shell-settings', 'Settings'),
        ('shell-account', 'Account'),
      ]) {
        final Finder door = find.byKey(Key(key));
        expect(door, findsOneWidget, reason: key);
        // On the page's own bar, at its right end.
        expect(find.ancestor(of: door, matching: find.byType(DeskPageBar)), findsOneWidget, reason: key);
        await press(tester, door);
        expect(titlePill(title), findsOneWidget, reason: key);
        // A page opened over the tabs has no tab bar, as on a phone; its back control returns.
        expect(tabBar(), findsNothing, reason: key);
        expect(rail(), findsNothing, reason: key);
        expectGrip(tester, width, height: 900, hidden: true);
        await press(tester, find.byKey(const Key('page-back')).last);
        expect(titlePill('Home'), findsOneWidget, reason: key);
        expectHidden(tester, width);
      }
    });
  }

  // The brief's three windows, on the light pages and on the board.
  for (final Size window in const <Size>[Size(1280, 800), Size(1100, 720), Size(1024, 640)]) {
    final String at = '${window.width.toInt()}x${window.height.toInt()}';
    testOnDesktop('$at: the grip is in its place on every tab, open and hidden, over nothing', (
      WidgetTester tester,
    ) async {
      await openAt(tester, window.width, height: window.height);
      for (final String tab in <String>['tab-home', 'tab-bounties', 'tab-services', 'tab-chats', 'tab-bookmarks']) {
        await press(tester, find.byKey(Key(tab)));
        expectShown(tester, window.width, height: window.height);
        final double open = tester.getRect(drawnGrip()).center.dy;
        await press(tester, grip());
        expectHidden(tester, window.width, height: window.height);
        expect(tester.getRect(drawnGrip()).center.dy, open, reason: 'the same height');
        expectGripOverNothing(tester, '$at $tab');
        await press(tester, grip());
      }
    });

    testOnDesktop('$at, hidden: the grip is over nothing on a conversation, a listing, Settings and the form', (
      WidgetTester tester,
    ) async {
      await openAt(tester, window.width, height: window.height, stored: <String, Object>{railHiddenKey: true});
      await press(tester, find.byKey(const Key('tab-chats')));
      final Finder row = find.byWidgetPredicate((Widget w) => '${w.key}'.contains('chat-row-'));
      await press(tester, row.first);
      expect(find.byKey(const Key('chat-box')).hitTestable(), findsOneWidget);
      expectGrip(tester, window.width, height: window.height, hidden: true);
      expectGripOverNothing(tester, '$at a conversation');
      for (final String address in <String>[RoutePaths.listing('t1'), RoutePaths.settings, RoutePaths.newBounty]) {
        await openAddress(tester, address);
        expect(tester.takeException(), isNull);
        expectGrip(tester, window.width, height: window.height, hidden: true);
        expectGripOverNothing(tester, '$at $address');
        // The way back (a form's is its Cancel, looked at with everything else above).
        final Finder back = find.byKey(const Key('page-back')).hitTestable();
        if (address != RoutePaths.newBounty) expect(back, findsOneWidget, reason: address);
        if (back.evaluate().isNotEmpty) {
          expect(tester.getRect(back).overlaps(tester.getRect(grip().hitTestable())), isFalse, reason: address);
        }
      }
      // And it brings the rail back from such a page.
      await press(tester, grip().hitTestable());
      expect(rail().hitTestable(), findsOneWidget);
    });
  }

  for (final (String tab, bool board) in <(String, bool)>[('tab-home', false), ('tab-bounties', true)]) {
    testOnDesktop('$tab: its colours at rest; under the mouse it takes its blue or white and says its name', (
      WidgetTester tester,
    ) async {
      await openAt(tester, 1280);
      await press(tester, find.byKey(Key(tab)));
      // With a screen reader on, as a browser then has it: every click arrives as a finger's tap (as a test's tap does),
      // after which Flutter shows no hover highlight (round 8 P5).
      final SemanticsHandle reader = tester.ensureSemantics();
      expect(FocusManager.instance.highlightMode, FocusHighlightMode.touch);
      BoxDecoration look() => tester.widget<AnimatedContainer>(drawnGrip()).decoration! as BoxDecoration;
      double arrow() => tester
          .widget<AnimatedOpacity>(
            find.descendant(of: drawnGrip(), matching: find.byType(AnimatedOpacity)).last,
          )
          .opacity;
      double dots() => tester.widget<AnimatedOpacity>(find.byKey(const Key('student-rail-grip-dots'))).opacity;
      final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(700, 200));
      addTearDown(mouse.removePointer);
      for (final bool hidden in <bool>[false, true]) {
        final String words = hidden ? 'Show menu' : 'Hide menu';
        final Color rest = board
            ? (hidden ? AppColors.railGripAloneOnBoard : AppColors.railGripOnBoard)
            : (hidden ? AppColors.railGripAlone : AppColors.surfaceSunken);
        expect(look().color, rest, reason: words);
        expect(look().boxShadow, isNull);
        expect(look().shape, BoxShape.rectangle);
        expect(arrow(), 0);
        expect(dots(), 1);
        final Rect before = tester.getRect(drawnGrip());
        await mouse.moveTo(before.center);
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text(words), findsNothing, reason: 'not before the mouse has rested there');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        final Rect grown = tester.getRect(drawnGrip());
        expect(grown, before, reason: 'it fills where it is');
        expect(look().color, board ? AppColors.white : AppColors.brandBlue);
        expect(arrow(), 1);
        expect(dots(), 0);
        final Rect name = tester.getRect(find.byType(RailTipLabel));
        expect(find.descendant(of: find.byType(RailTipLabel), matching: find.text(words)), findsOneWidget);
        expect(name.left - grown.right, closeTo(AppSpace.s8, 0.01));
        expect(name.center.dy, closeTo(grown.center.dy, 1));
        await mouse.moveTo(const Offset(700, 200));
        await tester.pumpAndSettle();
        expect(find.text(words), findsNothing);
        expect(tester.getRect(drawnGrip()), before);
        await press(tester, grip());
        await mouse.moveTo(const Offset(700, 210));
        await tester.pumpAndSettle();
      }
      reader.dispose();
    });
  }

  testOnDesktop('the keyboard: Tab goes logo, places, then the grip last; Enter hides, Space shows, and the '
      'keyboard stays on it', (WidgetTester tester) async {
    await openAt(tester, 1280);
    Future<void> tabKey({bool back = false}) async {
      if (back) await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      if (back) await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
      await tester.pumpAndSettle();
    }

    expect(said(tester, find.byKey(const Key('student-rail-home'))), 'LCM, go to Home');
    for (final String stop in railStops) {
      await tabKey();
      expect(_holds(tester, find.byKey(Key(stop))), isTrue, reason: stop);
    }
    // On it: filled, with its name beside it.
    expect((tester.widget<AnimatedContainer>(drawnGrip()).decoration! as BoxDecoration).color, AppColors.brandBlue);
    expect(find.text('Hide menu'), findsOneWidget);
    await tabKey();
    expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<StudentFrame>(), isNotNull);
    expect(railStops.any((String k) => _holds(tester, find.byKey(Key(k)))), isFalse, reason: 'then the page');
    expect(find.text('Hide menu'), findsNothing);
    await tabKey(back: true);
    expect(_holds(tester, grip()), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(rail(), findsNothing);
    expect(_holds(tester, grip()), isTrue, reason: 'the keyboard stays on it');
    expect(find.text('Show menu'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(rail(), findsOneWidget);
    expect(_holds(tester, grip()), isTrue);
  });

  testOnDesktop('the mouse wheel scrolls the page with the mouse on the grip, open and hidden, and a click there '
      'presses the grip alone', (WidgetTester tester) async {
    await openAt(tester, 1280, height: 640);
    for (final bool hidden in <bool>[false, true]) {
      // Read afresh: the page is laid out again when the rail goes.
      final ScrollPosition page = Scrollable.of(tester.element(
        find.descendant(of: find.byType(StudentDeskPage), matching: find.byType(Viewport)).first,
      )).position;
      // (With the rail open, on the part of its box that is over the page: over the rail the wheel is the rail's.)
      final Rect box = tester.getRect(grip());
      final double before = page.pixels;
      final TestPointer mouse = TestPointer(hidden ? 8 : 7, PointerDeviceKind.mouse)
        ..hover(hidden ? tester.getRect(drawnGrip()).center : Offset(box.right - 4, box.center.dy));
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, 120)));
      await tester.pumpAndSettle();
      expect(page.pixels, greaterThan(before), reason: 'hidden: $hidden');
      await press(tester, grip());
      expect(rail(), hidden ? findsOneWidget : findsNothing);
      expect(titlePill('Home'), findsOneWidget);
    }
  });

  // L2 (round 7): in a browser with a screen reader on, a tooltip that opens takes the browser's focus off the page.
  // The next Tab comes INTO the page, as it does from the address bar: Flutter answers that by itself, with the first
  // thing of the page, and the rail was skipped (on a tab's page for good).
  for (final double width in <double>[1280, 1100, 1024]) {
    for (final String tab in <String>['tab-home', 'tab-chats']) {
      testOnDesktop('$width wide, $tab: a Tab that comes into the page lands on the rail\'s first stop, then visits all', (
        WidgetTester tester,
      ) async {
        await openAt(tester, width);
        await press(tester, find.byKey(Key(tab)));
        await comeIn(tester);
        final List<String> visited = <String>[];
        for (int i = 0; i < railStops.length; i++) {
          if (i > 0) await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          visited.add(railStops.firstWhere((String k) => _holds(tester, find.byKey(Key(k))), orElse: () => 'elsewhere'));
        }
        expect(visited, railStops);
      });
    }
  }

  testOnDesktop('a Tab that comes into a page over the tabs lands on that page\'s own rail', (
    WidgetTester tester,
  ) async {
    await openAt(tester, 1280);
    await openAddress(tester, RoutePaths.listing('t1'));
    await comeIn(tester);
    expect(_holds(tester, find.byKey(const Key('student-rail-home')).hitTestable()), isTrue);
  });

  // The dashboards' rails (round 7 D3): the same event, at the icon-only width, where every line has a tooltip.
  for (final (String who, Future<void> Function(WidgetTester, {Size size}) open, String first)
      in <(String, Future<void> Function(WidgetTester, {Size size}), String)>[
    ('developer', openDeveloperDesktop, 'dash-nav-overview'),
    ('staff', openStaffDesktop, 'dash-nav-review'),
  ]) {
    testOnDesktop('the $who dashboard: a Tab that comes into the page lands on the logo, then the first page', (
      WidgetTester tester,
    ) async {
      await open(tester, size: const Size(1100, 720));
      await comeIn(tester);
      expect(_holds(tester, find.byKey(const Key('dash-rail-home'))), isTrue,
          reason: '${FocusManager.instance.primaryFocus}');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(_holds(tester, find.byKey(Key(first))), isTrue);
    });
  }

  testOnDesktop('with the rail hidden a Tab that comes into the page lands on the grip', (WidgetTester tester) async {
    await openAt(tester, 1280, stored: <String, Object>{railHiddenKey: true});
    await comeIn(tester);
    expect(_holds(tester, grip()), isTrue);
  });

  testOnDesktop('at 1024 by 640 an empty Bookmarks page keeps its button whole above the bar', (
    WidgetTester tester,
  ) async {
    await openAt(tester, 1024, height: 640, stored: <String, Object>{railHiddenKey: true});
    await press(tester, find.byKey(const Key('tab-bookmarks')));
    final Rect button = tester.getRect(find.ancestor(of: find.text('Browse listings'), matching: find.byType(MainButton)));
    expect(button.bottom, lessThanOrEqualTo(drawnBar(tester).top - AppMetrics.chromeFade));
  });

  // And with the browser's focus kept (no screen reader), a tooltip that came and went changes nothing.
  for (final Size window in const <Size>[Size(1100, 720), Size(1024, 640)]) {
    for (final String rested in <String>['student-rail-grip', 'shell-settings', 'tab-bounties', 'student-rail-home']) {
      testOnDesktop('${window.width.toInt()} wide: after the tooltip of $rested, Tab still visits every rail stop in order', (
        WidgetTester tester,
      ) async {
        await openAt(tester, window.width, height: window.height);
        final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: const Offset(600, 300));
        addTearDown(mouse.removePointer);
        await mouse.moveTo(tester.getCenter(find.byKey(Key(rested))));
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        await mouse.moveTo(const Offset(600, 300));
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        final List<String> visited = <String>[];
        for (int i = 0; i < railStops.length; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          visited.add(railStops.firstWhere(
            (String key) => _holds(tester, find.byKey(Key(key))),
            orElse: () => 'elsewhere',
          ));
        }
        expect(visited, railStops);
      });
    }
  }

  testOnDesktop('the keyboard on a page opened with the rail hidden: the grip is the first stop', (
    WidgetTester tester,
  ) async {
    await openAt(tester, 1280, stored: <String, Object>{railHiddenKey: true});
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(
      find.ancestor(
        of: find.byElementPredicate((Element e) => e == FocusManager.instance.primaryFocus?.context),
        matching: grip(),
      ),
      findsOneWidget,
    );
  });

  testOnDesktop('the choice is kept on this device: a reload opens with the rail as it was left', (
    WidgetTester tester,
  ) async {
    await openAt(tester, 1280);
    await press(tester, grip());
    expect(containerOf(tester).read(sharedPreferencesProvider).getBool(railHiddenKey), isTrue);
    // A new start of the app with that storage.
    await openAt(tester, 1280, stored: <String, Object>{railHiddenKey: true});
    expectHidden(tester, 1280);
    await press(tester, grip());
    expect(containerOf(tester).read(sharedPreferencesProvider).getBool(railHiddenKey), isFalse);
  });

  testOnDesktop('the bar covers neither a list\'s last rows nor a form\'s foot', (WidgetTester tester) async {
    await openAt(tester, 1280);
    await press(tester, grip());
    // A list: its end leaves the phone's room for the bar and its soft edge, as a phone's tab page does.
    final CustomScrollView list = tester.widget<CustomScrollView>(
      find.descendant(of: find.byType(StudentDeskPage), matching: find.byType(CustomScrollView)).first,
    );
    final SliverPadding end = list.slivers.last as SliverPadding;
    expect((end.padding as EdgeInsets).bottom, AppMetrics.contentBottomAllowance);
    // Scrolled to the end, the last thing in the list ends above the bar.
    await tester.drag(find.byType(StudentDeskPage).first, const Offset(0, -20000));
    await tester.pumpAndSettle();
    final RenderBox scroll = tester.renderObject<RenderBox>(
      find.descendant(of: find.byType(StudentDeskPage), matching: find.byType(Scrollable)).first,
    );
    final ScrollPosition position = Scrollable.of(tester.element(
      find.descendant(of: find.byType(StudentDeskPage), matching: find.byType(Viewport)).first,
    )).position;
    expect(position.pixels, position.maxScrollExtent);
    expect(scroll.size.height, greaterThan(0));
    // The Looking For form: a page opened over the tabs, so no tab bar (as on a phone), and its foot is clear.
    await openAddress(tester, RoutePaths.newBounty);
    expect(tabBar(), findsNothing);
    final Finder post = find.descendant(of: find.byType(FormSubmitBar), matching: find.text('Post request'));
    expect(post.hitTestable(), findsOneWidget);
  });

  testOnDesktop('a page opened over the tabs with the rail hidden has the grip, and neither rail nor bar', (
    WidgetTester tester,
  ) async {
    await openAt(tester, 1280);
    await press(tester, grip());
    await openAddress(tester, RoutePaths.listing('t1'));
    expect(rail(), findsNothing);
    expect(tabBar(), findsNothing);
    expectGrip(tester, 1280, height: 900, hidden: true);
    await press(tester, find.byKey(const Key('page-back')).hitTestable());
    expectHidden(tester, 1280);
  });

  testOnDesktop('in a short window the grip is in the gap between Bookmarks and the three at the foot; in a taller one, '
      'in the middle', (WidgetTester tester) async {
    await openAt(tester, 1280, height: 800);
    expect(tester.getRect(drawnGrip()).center.dy, closeTo(400, 0.01));
    await openAt(tester, 1024, height: 640);
    final Rect grip = tester.getRect(drawnGrip());
    final double over = grip.top - tester.getRect(find.byKey(const Key('tab-bookmarks'))).bottom;
    final double under = tester.getRect(find.byKey(const Key('shell-notifications'))).top - grip.bottom;
    expect(over, greaterThan(20));
    expect(under, greaterThan(20));
  });

  for (final double width in <double>[1000, 1023]) {
    testOnDesktop('at $width wide there is no rail and no grip, even with the rail left hidden', (
      WidgetTester tester,
    ) async {
      await openAt(tester, width);
      expect(rail(), findsNothing);
      expect(grip(), findsNothing);
      await openAt(tester, width, stored: <String, Object>{railHiddenKey: true});
      expect(grip(), findsNothing);
      expect(tabBar(), findsOneWidget);
    });
  }

  testOnPhone('at a phone\'s width nothing changes, even with the rail left hidden on this device', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, stored: <String, Object>{railHiddenKey: true});
    expect(grip(), findsNothing);
    expect(rail(), findsNothing);
    expect(tabBar(), findsOneWidget);
    expect(find.byType(DeskFloatingBar), findsNothing);
    expect(find.byKey(const Key('shell-account')), findsOneWidget);
  });

  group('the logo goes Home', () {
    for (final double width in <double>[1280, 1100]) {
      testOnDesktop('at $width wide, from the Bounty Board', (WidgetTester tester) async {
        await openAt(tester, width);
        await press(tester, find.byKey(const Key('tab-bounties')));
        expect(titlePill('Bounty Board'), findsOneWidget);
        await press(tester, find.byKey(const Key('student-rail-home')));
        expect(titlePill('Home'), findsOneWidget);
        expect(tester.widget<StudentRail>(rail()).selected, RailSpot.home);
      });
    }

    testOnDesktop('from a page opened over the tabs', (WidgetTester tester) async {
      await openAt(tester, 1280);
      await openAddress(tester, RoutePaths.listing('t1'));
      await press(tester, find.byKey(const Key('student-rail-home')).hitTestable());
      expect(titlePill('Home'), findsOneWidget);
    });

    testOnDesktop('in the developer dashboard it goes to Home', (WidgetTester tester) async {
      await openDeveloperDesktop(tester);
      expect(said(tester, find.byKey(const Key('dash-rail-home'))), 'LCM, go to Home');
      await press(tester, find.byKey(const Key('dash-rail-home')));
      // The practice copy's developer has the dashboard for a home: its admin page (a student never sees it).
      expect(titlePill('Admin'), findsOneWidget);
    });

    testOnDesktop('in the staff dashboard it goes to the dashboard\'s first page', (WidgetTester tester) async {
      await openStaffDesktop(tester);
      await go(tester, DeskSection.ratings);
      // Its spoken name says what it is and where it goes (round 4 R7); its tooltip, "Review queue" (P3).
      expect(said(tester, find.byKey(const Key('dash-rail-home'))), 'LCM, go to the Review queue');
      expect(tester.widget<DeskRailItem>(find.byKey(const Key('dash-nav-review'))).entry.selected, isFalse);
      await press(tester, find.byKey(const Key('dash-rail-home')));
      expect(tester.widget<DeskRailItem>(find.byKey(const Key('dash-nav-review'))).entry.selected, isTrue);
    });
  });

  group('the rail and the glass bar say "Looking For"', () {
    testOnDesktop('in words on the wide rail and under the bar\'s icon; the page keeps its name', (
      WidgetTester tester,
    ) async {
      await openAt(tester, 1280);
      final Finder line = find.byKey(const Key('tab-bounties'));
      expect(find.descendant(of: line, matching: find.text('Looking For')), findsOneWidget);
      expect(find.descendant(of: line, matching: find.text('Bounty Board')), findsNothing);
      expect(said(tester, line), 'Looking For');
      await press(tester, line);
      expect(titlePill('Bounty Board'), findsOneWidget);
      await press(tester, grip());
      expect(find.descendant(of: tabBar(), matching: find.text('Looking For')), findsOneWidget);
    });

    testOnDesktop('as its tooltip and its spoken name on the narrow rail', (WidgetTester tester) async {
      await openAt(tester, 1100);
      final Finder line = find.byKey(const Key('tab-bounties'));
      expect(find.descendant(of: line, matching: find.byTooltip('Looking For', skipOffstage: false)), findsWidgets);
      expect(said(tester, line), 'Looking For');
    });
  });
}
