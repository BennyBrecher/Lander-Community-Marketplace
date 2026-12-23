// Fix round 4 (2026-12-21), the polish items: R7 the dashboards' logo name opens to the right of the icon-only rail and is
// spoken "LCM, go to ..."; R8 Settings with the rail hidden starts Back on the content's left edge; R14 spoken rows add
// no "." after a part that already ends a sentence.
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/util/words.dart';
import 'package:lcm/core/widgets/student_desk.dart' show DeskGroup;

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';

void main() {
  setUpAll(loadRealFontOnPhone);

  // R7.
  testWidgets('R7: at 1100 the developer dashboard names its logo to the right of the rail', (
    WidgetTester tester,
  ) async {
    await openDeveloperDesktop(tester, size: const Size(1100, 800));
    final Rect rail = tester.getRect(find.byKey(const Key('dash-rail')));
    final Rect logo = tester.getRect(find.byKey(const Key('dash-rail-home')));
    final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(logo.center);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    final Iterable<Rect> tips = find.text('Home').evaluate().map((Element e) => tester.getRect(find.byWidget(e.widget)));
    expect(
      tips.where((Rect r) => r.left >= rail.right && (r.center.dy - logo.center.dy).abs() < AppSpace.s24),
      isNotEmpty,
      reason: 'rail $rail, logo $logo, "Home" at $tips',
    );
    await mouse.moveTo(const Offset(600, 400));
    await tester.pumpAndSettle();
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  // R8.
  testWidgets('R8: Settings at 1280 with the rail hidden starts Back and the title on the content\'s left edge', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await useWindow(tester, const Size(1280, 900));
    await tester.tap(find.byKey(const Key('student-rail-grip')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-rail')), findsNothing);
    await openAddress(tester, RoutePaths.settings);
    final Rect back = tester.getRect(find.byKey(const Key('page-back')).last);
    Rect boxOf(String label) {
      final Finder group = find.ancestor(of: find.text(label.toUpperCase()), matching: find.byType(DeskGroup));
      return tester.getRect(find.descendant(of: group.first, matching: find.byType(ClipRSuperellipse)).first);
    }
    final Rect card = boxOf('Appearance');
    final Rect last = boxOf('About LCM');
    expect(back.left, moreOrLessEquals(card.left, epsilon: 1), reason: 'Back $back, first card $card');
    // The content sits in the window's middle.
    expect(card.left, moreOrLessEquals(1280 - last.right, epsilon: 2), reason: 'first card $card, last $last');
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  // R14.
  test('R14: a spoken row adds no "." after a part that ends a sentence', () {
    expect(spokenJoin(<String>['Dana', 'about the desk lamp', 'Is it still free?', '2 unread']),
        'Dana. about the desk lamp. Is it still free? 2 unread');
    expect(spokenJoin(<String>['New', 'Rated 5 stars.', 'Open your ratings.', 'just now'], closed: true),
        'New. Rated 5 stars. Open your ratings. just now.');
    expect(spokenJoin(<String>['You wrote: See you there!', '', '5m ago'], closed: true),
        'You wrote: See you there! 5m ago.');
    expect(spokenJoin(<String>['He said "yes."', 'ok'], closed: true), 'He said "yes." ok.');
  });
}
