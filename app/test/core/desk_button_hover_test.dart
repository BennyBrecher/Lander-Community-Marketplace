// The grey laptop buttons under the mouse (round 13 P2, 2026-12-23): they changed by at most 7 of 255, which nobody
// could see. Now they darken by about the step a line of the rail takes.
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';

/// [colour] as it is seen on [ground], each part from 0 to 255.
List<double> _seen(Color colour, Color ground) {
  final Color c = Color.alphaBlend(colour, ground);
  return <double>[c.r * 255, c.g * 255, c.b * 255];
}

void main() {
  test('each step is plain to see and darker, on the page and on a white card; the words stay readable', () {
    for (final Color ground in <Color>[AppColors.canvas, AppColors.surface]) {
      final List<double> rest = _seen(AppColors.quietFill, ground);
      final List<double> hover = _seen(AppColors.quietFillHover, ground);
      final List<double> pressed = _seen(AppColors.quietFillPressed, ground);
      for (int i = 0; i < 3; i++) {
        expect(rest[i] - hover[i], inInclusiveRange(12, 18));
        expect(hover[i] - pressed[i], greaterThan(6));
      }
      // The rail's line: from the white rail to its grey.
      expect(rest[0] - hover[0], closeTo(255 - _seen(AppColors.quietFill, AppColors.surface)[0], 3));
      final double words = AppColors.brandBlueBright.computeLuminance() + 0.05;
      final double under = Color.alphaBlend(AppColors.quietFillPressed, ground).computeLuminance() + 0.05;
      expect(under / words, greaterThan(4.5));
    }
  });

  testWidgets('a grey button and a grey round button take the colour under the mouse, and give it back', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Overlay.wrap(
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                DeskButton(key: const Key('grey'), label: 'Filters', onTap: () {}),
                DeskIconButton(key: const Key('round'), icon: AppIcons.settings, label: 'Settings', onTap: () {}),
              ],
            ),
          ),
        ),
      ),
    );
    final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    for (final String key in <String>['grey', 'round']) {
      Color? fill() => (tester
              .widget<Container>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(Container)).first)
              .decoration! as ShapeDecoration)
          .color;
      expect(fill(), AppColors.quietFill);
      await mouse.moveTo(tester.getCenter(find.byKey(Key(key))));
      await tester.pump();
      expect(fill(), AppColors.quietFillHover);
      await mouse.moveTo(Offset.zero);
      await tester.pump();
      expect(fill(), AppColors.quietFill);
    }
    await tester.pumpAndSettle();
  });
}
