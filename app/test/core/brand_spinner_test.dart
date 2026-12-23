// LCM's loading sign (Benny, 2026-12-20: show what the plain spinners would look like as the logo's arrow cycle). It
// turns clockwise (one smooth full turn, then a short rest); it sits still when "Reduce Motion" is on; it draws the
// light picture on a dark surface; a screen reader hears "Loading"; and it stands in for the two plain spinners at
// their size.
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/brand_logo.dart';
import 'package:lcm/core/widgets/brand_spinner.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_parts.dart';

Widget frame(Widget child, {bool still = false}) => MediaQuery(
  data: MediaQueryData(disableAnimations: still),
  child: Directionality(textDirection: TextDirection.ltr, child: Center(child: child)),
);

double turnsOf(WidgetTester tester) =>
    tester.widget<RotationTransition>(find.byType(RotationTransition)).turns.value;

String assetOf(WidgetTester tester) =>
    (tester.widget<Image>(find.byType(Image)).image as AssetImage).assetName;

void main() {
  testWidgets('one smooth full turn clockwise, then a rest', (WidgetTester tester) async {
    await tester.pumpWidget(frame(const BrandSpinner()));
    double at = 0;
    Future<void> to(double part) async {
      await tester.pump(AppMotion.spin * (part - at));
      at = part;
    }
    expect(turnsOf(tester), 0);
    double before = 0;
    for (final double part in <double>[0.18, 0.36, 0.54]) {
      await to(part);
      expect(turnsOf(tester), greaterThan(before));
      expect(turnsOf(tester), lessThan(1));
      before = turnsOf(tester);
    }
    // It arrives at 72% of the time and rests for the remainder.
    await to(0.72);
    expect(turnsOf(tester), closeTo(1.0, 0.001));
    await to(0.86);
    expect(turnsOf(tester), closeTo(1.0, 0.001));
    // It goes round again.
    await to(1.18);
    expect(turnsOf(tester), inExclusiveRange(0, 0.5));
  });

  testWidgets('sits still with Reduce Motion on, and starts when it is turned off', (WidgetTester tester) async {
    await tester.pumpWidget(frame(const BrandSpinner(), still: true));
    await tester.pump(AppMotion.spin ~/ 4);
    expect(turnsOf(tester), 0);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(frame(const BrandSpinner()));
    await tester.pump(AppMotion.spin ~/ 4);
    expect(turnsOf(tester), greaterThan(0));
    await tester.pumpWidget(frame(const BrandSpinner(), still: true));
    expect(turnsOf(tester), 0);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('the usual picture on light, the light picture on dark, at the size asked', (WidgetTester tester) async {
    await tester.pumpWidget(frame(const BrandSpinner()));
    expect(assetOf(tester), brandCycleAsset);
    expect(tester.getSize(find.byType(Image)), const Size.square(AppMetrics.spinnerInline));
    await tester.pumpWidget(frame(const BrandSpinner(onDark: true, size: AppMetrics.spinnerPage)));
    expect(assetOf(tester), brandCycleLightAsset);
    expect(tester.getSize(find.byType(Image)), const Size.square(AppMetrics.spinnerPage));
  });

  testWidgets('a screen reader hears one thing: "Loading"', (WidgetTester tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await tester.pumpWidget(frame(const BrandSpinner()));
    expect(
      tester.getSemantics(find.descendant(of: find.byType(BrandSpinner), matching: find.byType(Semantics)).first),
      isSemantics(label: 'Loading', isImage: true),
    );
    handle.dispose();
  });

  testWidgets('a loading dashboard card shows the logo where the plain spinner was', (WidgetTester tester) async {
    await tester.pumpWidget(frame(const SizedBox(width: 400, child: DashLoading())));
    expect(find.byType(CupertinoActivityIndicator), findsNothing);
    expect(find.byType(BrandSpinner), findsOneWidget);
    expect(tester.getSize(find.byType(Image)), const Size.square(AppMetrics.spinnerInline));
    expect(find.text('Loading…'), findsOneWidget);
  });
}
