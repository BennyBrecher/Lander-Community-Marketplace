// Looking For on a laptop, round 4 R4 (2026-12-21): for an item, a service and a meal the form has ONE "WHAT YOU NEED"
// heading that does not scroll, 4 points in from its card's left edge as "PREVIEW" is from its own, and level with
// "PREVIEW"; the content scrolls away under them.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/grouped_panel.dart';

import '../../support/dashboard_driver.dart' show useWindow;
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// The white box of the [GroupedPanel] that holds [inside].
Rect _boxOf(WidgetTester tester, Finder inside) {
  final Finder panel = find.ancestor(of: inside, matching: find.byType(GroupedPanel)).first;
  return tester.getRect(find.descendant(of: panel, matching: find.byType(DecoratedBox)).first);
}

void main() {
  setUpAll(loadRealFontOnPhone);

  for (final String kind in <String>['item', 'service', 'meal']) {
    for (final Size window in <Size>[const Size(1280, 800), const Size(1100, 720)]) {
      testWidgets('the $kind form at ${window.width.toInt()} has one heading, level with PREVIEW, that stays put', (
        WidgetTester tester,
      ) async {
        await pumpApp(tester, signedIn: true);
        await useWindow(tester, window);
        containerOf(tester).read(appRouterProvider).push(RoutePaths.newBounty);
        await tester.pumpAndSettle();
        if (kind != 'item') {
          await tester.tap(_keyed('bounty-kind-$kind'));
          await tester.pumpAndSettle();
        }
        expect(find.text('WHAT YOU NEED'), findsOneWidget);
        expect(find.text('PREVIEW'), findsOneWidget);
        final Finder main = find.text('WHAT YOU NEED');
        final Finder side = find.text('PREVIEW');
        expect(find.ancestor(of: main, matching: find.byType(CustomScrollView)), findsNothing);
        expect(find.ancestor(of: side, matching: find.byType(CustomScrollView)), findsNothing);
        final Rect m = tester.getRect(main);
        final Rect s = tester.getRect(side);
        expect(m.top, moreOrLessEquals(s.top, epsilon: 0.5));
        // Each 4 points in from its card's left edge: the first panel of the fields, and the preview's.
        final Finder fieldsPanel = find.byType(GroupedPanel).first;
        final Rect fieldsBox = tester.getRect(find.descendant(of: fieldsPanel, matching: find.byType(DecoratedBox)).first);
        final Rect previewBox = _boxOf(tester, find.text('How your note looks on the Bounty Board.'));
        expect(m.left - fieldsBox.left, moreOrLessEquals(AppSpace.s4, epsilon: 0.5), reason: 'main $m box $fieldsBox');
        expect(s.left - previewBox.left, moreOrLessEquals(AppSpace.s4, epsilon: 0.5), reason: 'side $s box $previewBox');
        // Scrolled, the headings stay where they were.
        await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -200));
        await tester.pumpAndSettle();
        expect(tester.getRect(main), m);
        expect(tester.getRect(side), s);
        expect(tester.takeException(), isNull);
      }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
    }
  }
}
