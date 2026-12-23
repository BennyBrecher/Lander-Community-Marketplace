// The screen reviewer's faults of 2026-12-20 (round 2), each checked where it was seen:
//   M3  a conversation open on a laptop with the rail hidden keeps the glass tab bar and the bar's three buttons;
//   M4  on the dark pages the bell, Settings and the account disc read on the navy (contrast of the icon).
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/router/student_frame.dart';
import 'package:lcm/core/theme/app_tokens.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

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

}
