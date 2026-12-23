// The owner's logo at the top of the desktop rails (Benny, 2026-12-20: the "LCM." word there was a placeholder nobody
// approved; "replace it with a copy of ... BestLogoCandidate.png"). The students' rail and a dashboard's, each in a
// 1280-wide window (the rail shows its words: the whole banner, 32 tall, inside the rail, its left edge on the rail's
// lines) and an 1100-wide one (icons only: the arrow cycle alone, 32 square, centred). Both pictures are in the
// app's assets, and the logo is one image VoiceOver calls "LCM".
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/brand_logo.dart';
import 'package:lcm/features/auth/data/people.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

const Size wideWindow = Size(1280, 800);
const Size narrowWindow = Size(1100, 800);

/// The picture the logo draws, and which file it is.
String drawnAsset(WidgetTester tester, Finder logo) =>
    (tester.widget<Image>(find.descendant(of: logo, matching: find.byType(Image))).image as AssetImage).assetName;

/// The logo's checks in one rail: [railKey] the rail, [markKey] the logo, [wide] whether the rail shows its words.
void checkLogo(WidgetTester tester, {required bool wide, required String railKey, required String markKey}) {
  final Finder logo = keyed(markKey);
  expect(logo, findsOneWidget);
  final Rect rail = tester.getRect(keyed(railKey));
  final Rect picture = tester.getRect(find.descendant(of: logo, matching: find.byType(Image)));
  expect(picture.height, closeTo(AppDesk.logo, 0.01));
  // Wholly inside the rail, never cut.
  expect(picture.left, greaterThanOrEqualTo(rail.left));
  expect(picture.right, lessThanOrEqualTo(rail.right));
  expect(picture.top, greaterThanOrEqualTo(rail.top));
  if (wide) {
    expect(drawnAsset(tester, logo), brandBannerAsset);
    expect(picture.width, closeTo(AppDesk.logo * brandBannerAspect, 0.01));
    // Left, where the old word started: the rail's margin, the left edge of its lines' words.
    expect(picture.left, closeTo(rail.left + AppSpace.s24, 0.01));
  } else {
    expect(drawnAsset(tester, logo), brandCycleAsset);
    expect(picture.width, closeTo(AppDesk.logo, 0.01));
    // Centred in the rail (it draws a line down its right side, one point wide).
    expect(picture.center.dx, closeTo(rail.left + rail.width / 2, 1));
  }
  // One thing: "LCM" as a picture; on a rail where it goes Home a button named for what it is and where it goes,
  // "LCM, go to Home" (or for college staff "LCM, go to the Review queue"; round 4 R7).
  final SemanticsHandle handle = tester.ensureSemantics();
  final String said = tester.getSemantics(find.descendant(of: logo, matching: find.byType(Semantics)).first).label;
  expect(said, anyOf('LCM', 'LCM, go to Home', 'LCM, go to the Review queue'));
  handle.dispose();
  // No placeholder word left in the rail.
  expect(find.descendant(of: keyed(railKey), matching: find.text('LCM')), findsNothing);
}

void main() {
  testWidgets('both pictures are in the app\'s assets', (WidgetTester tester) async {
    await tester.runAsync(() async {
      expect((await rootBundle.load(brandBannerAsset)).lengthInBytes, greaterThan(0));
      expect((await rootBundle.load(brandCycleAsset)).lengthInBytes, greaterThan(0));
      expect((await rootBundle.load(brandBannerLightAsset)).lengthInBytes, greaterThan(0));
      expect((await rootBundle.load(brandCycleLightAsset)).lengthInBytes, greaterThan(0));
    });
  });

  // The Bounty Board turns the students' rail navy: dark blue letters could not be read there, so the logo's blue
  // parts are drawn in white while that rail is dark, and in blue again on the way back.
  for (final Size size in <Size>[wideWindow, narrowWindow]) {
    final bool wide = size.width >= AppDesk.railWideFrom;
    testOnDesktop('on the dark rail of the Bounty Board at ${size.width.toInt()} wide the logo is the light one', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoStudentId);
      await useWindow(tester, size);
      final Finder logo = keyed('student-rail-mark');
      expect(drawnAsset(tester, logo), wide ? brandBannerAsset : brandCycleAsset);
      await tester.tap(keyed('tab-bounties'));
      await tester.pumpAndSettle();
      expect(drawnAsset(tester, logo), wide ? brandBannerLightAsset : brandCycleLightAsset);
      await tester.tap(keyed('tab-home'));
      await tester.pumpAndSettle();
      expect(drawnAsset(tester, logo), wide ? brandBannerAsset : brandCycleAsset);
      expect(tester.takeException(), isNull);
    });
  }

  for (final Size size in <Size>[wideWindow, narrowWindow]) {
    final bool wide = size.width >= AppDesk.railWideFrom;
    final String what = wide ? 'the banner, left, on the rail\'s lines' : 'the arrow cycle alone, centred';

    testOnDesktop('the students\' rail at ${size.width.toInt()} wide: $what, 32 tall', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoStudentId);
      await useWindow(tester, size);
      checkLogo(tester, wide: wide, railKey: 'student-rail', markKey: 'student-rail-mark');
      if (wide) {
        // The Home line's icon starts where the logo does.
        final Rect home = tester.getRect(keyed('tab-home'));
        expect(tester.getRect(keyed('student-rail-mark')).left, closeTo(home.left + AppSpace.s12, 0.5));
      }
      expect(tester.takeException(), isNull);
    });

    testOnDesktop('the business dashboard\'s rail at ${size.width.toInt()} wide: $what, 32 tall', (
      WidgetTester tester,
    ) async {
      await openBusinessDesktop(tester, size: size);
      checkLogo(tester, wide: wide, railKey: 'dash-rail', markKey: 'dash-rail-mark');
      if (wide) {
        // The dashboard's name under it starts where it does.
        expect(tester.getRect(keyed('dash-title')).left, closeTo(tester.getRect(keyed('dash-rail-mark')).left, 0.5));
      }
      expect(tester.takeException(), isNull);
    });
  }
}
