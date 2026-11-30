// Checks the design tokens against the numbers written in the design spec, so a mistyped colour cannot slip in.
//
// "Contrast ratio" is how readable one colour is on another, from 1 (invisible) to 21 (black on white). The
// standard (WCAG) asks for 4.5 for text and 3 for icons. The formula below is the standard's own.
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';

/// How bright a colour is to the eye, 0 (black) to 1 (white).
double luminance(Color c) {
  double channel(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

/// The contrast ratio between two solid colours.
double contrast(Color a, Color b) {
  final double la = luminance(a);
  final double lb = luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// What you see when see-through [tint] is laid over solid [behind].
Color over(Color tint, Color behind) => Color.alphaBlend(tint, behind);

void main() {
  group('colours match the contrast numbers in spec 2.1', () {
    const Map<String, (Color, double)> onWhite = <String, (Color, double)>{
      'brandBlue': (AppColors.brandBlue, 11.96),
      'brandBlueDeep': (AppColors.brandBlueDeep, 15.81),
      'brandBlueBright': (AppColors.brandBlueBright, 8.27),
      'brandFlame': (AppColors.brandFlame, 1.58),
      'ink': (AppColors.ink, 18.72),
      'inkSecondary': (AppColors.inkSecondary, 8.86),
      'inkTertiary': (AppColors.inkTertiary, 5.74),
      'fieldBorder': (AppColors.fieldBorder, 4.49),
      'danger': (AppColors.danger, 9.49),
      'success': (AppColors.success, 6.61),
    };
    for (final MapEntry<String, (Color, double)> entry in onWhite.entries) {
      test('${entry.key} on white is ${entry.value.$2}', () {
        expect(contrast(entry.value.$1, AppColors.white), closeTo(entry.value.$2, 0.02));
      });
    }

    test('status chips: the word is readable on its fill (5.79, 7.02, 7.54)', () {
      expect(contrast(AppColors.statusActiveText, AppColors.statusActiveFill), closeTo(5.79, 0.02));
      expect(contrast(AppColors.statusPendingText, AppColors.statusPendingFill), closeTo(7.02, 0.02));
      expect(contrast(AppColors.statusSoldText, AppColors.statusSoldFill), closeTo(7.54, 0.02));
    });

    test('a greyed-out button can still be read (6.81)', () {
      expect(contrast(AppColors.inkSecondary, AppColors.disabledFill), closeTo(6.81, 0.02));
    });

    test('the sign-in button: deep blue on flame (10.03)', () {
      expect(contrast(AppColors.brandBlueDeep, AppColors.brandFlame), closeTo(10.03, 0.02));
    });
  });

  group('the corkboard (2026-09-30): real cork, and pins, string and tape in Lander colours that read on it', () {
    // The cork is the original Goal Billboard's; the page around it is Lander blue.
    test('the cork is the original board\'s base colour and the wall is Lander blue', () {
      expect(AppBoard.cork.toARGB32(), 0xFF9D7641);
      expect(AppBoard.wallTop, AppColors.brandBlue);
    });

    test('the string\'s edge stands out on the cork and on the paper it crosses (3 : 1, the standard for shapes)',
        () {
      expect(contrast(AppBoard.threadBody, AppBoard.cork), closeTo(3.84, 0.02));
      for (final Color paper in <Color>[AppBoard.paperWhite, AppBoard.paperBlue, AppBoard.paperYellow]) {
        expect(contrast(AppBoard.threadBody, paper), greaterThanOrEqualTo(12));
      }
    });

    test('a pin\'s rim is its own darkest shade and stands out on every paper a pin goes through', () {
      expect(AppBoard.pinBlueRim, AppBoard.pinBlueShade);
      for (final Color paper in <Color>[AppBoard.paperWhite, AppBoard.paperBlue, AppBoard.paperYellow]) {
        expect(contrast(AppBoard.pinBlueRim, paper), greaterThanOrEqualTo(12));
        expect(contrast(AppBoard.pinFlameRim, paper), greaterThanOrEqualTo(4));
      }
      // The rim is darker than the ball's own shade edge, so the ball reads as round, not outlined.
      expect(AppBoard.pinFlameRim.computeLuminance(), lessThan(AppBoard.pinFlameShade.computeLuminance()));
    });

    test('the pins\' own colours, written down', () {
      expect(contrast(AppBoard.pinBlue, AppBoard.cork), closeTo(2.90, 0.02));
      expect(contrast(AppBoard.pinFlame, AppBoard.cork), closeTo(2.61, 0.02));
      expect(contrast(AppBoard.pinBlue, AppBoard.paperWhite), closeTo(11.96, 0.02));
    });

    test('tape over the cork: white 3.05 (it reads); flame 2.20 (flame tape is only on the flyer, off the board)', () {
      expect(contrast(over(AppBoard.tapeWhite, AppBoard.cork), AppBoard.cork), closeTo(3.05, 0.02));
      expect(contrast(over(AppBoard.tapeFlame, AppBoard.cork), AppBoard.cork), closeTo(2.20, 0.02));
    });

    test('every paper stands out from the cork, and the white frame from the blue wall', () {
      expect(contrast(AppBoard.paperWhite, AppBoard.cork), closeTo(4.12, 0.02));
      expect(contrast(AppBoard.paperBlue, AppBoard.cork), greaterThanOrEqualTo(3));
      expect(contrast(AppBoard.paperYellow, AppBoard.cork), greaterThanOrEqualTo(3));
      expect(contrast(AppBoard.frameLight, AppBoard.wallTop), closeTo(11.96, 0.02));
      expect(contrast(AppBoard.frameDark, AppBoard.wallBottom), greaterThanOrEqualTo(3));
    });
  });

  group('glass tints give the worst-case colours in spec 3.5', () {
    // Light glass is measured over pure black; board glass over white paper.
    test('light glass over black', () {
      expect(over(AppGlassTints.clearLight, AppColors.black).toARGB32(), 0xFF737373);
      expect(over(AppGlassTints.chromeLight, AppColors.black).toARGB32(), 0xFFA6A6A6);
      expect(over(AppGlassTints.fieldLight, AppColors.black).toARGB32(), 0xFFCCCCCC);
      expect(over(AppGlassTints.sheetLight, AppColors.black).toARGB32(), 0xFFF2F2F2);
    });

    test('what each light tier may carry is readable at its worst', () {
      final Color clear = over(AppGlassTints.clearLight, AppColors.black);
      final Color chrome = over(AppGlassTints.chromeLight, AppColors.black);
      final Color field = over(AppGlassTints.fieldLight, AppColors.black);
      final Color sheet = over(AppGlassTints.sheetLight, AppColors.black);
      expect(contrast(AppColors.ink, clear), greaterThanOrEqualTo(3)); // icons only
      expect(contrast(AppColors.ink, chrome), greaterThanOrEqualTo(4.5));
      expect(contrast(AppColors.brandBlue, chrome), greaterThanOrEqualTo(4.5));
      expect(contrast(AppColors.inkSecondary, field), greaterThanOrEqualTo(4.5));
      expect(contrast(AppColors.inkSecondary, sheet), greaterThanOrEqualTo(4.5));
      // And the ones the spec bans really do fail, which is why they are banned.
      expect(contrast(AppColors.inkSecondary, chrome), lessThan(4.5));
    });

    test('what each board tier may carry is readable at its worst', () {
      final Color clear = over(AppGlassTints.clearBoard, AppColors.white);
      final Color chrome = over(AppGlassTints.chromeBoard, AppColors.white);
      final Color field = over(AppGlassTints.fieldBoard, AppColors.white);
      expect(contrast(AppColors.white, clear), greaterThanOrEqualTo(3)); // icons only
      expect(contrast(AppColors.white, chrome), greaterThanOrEqualTo(4.5));
      expect(contrast(AppColors.brandFlame, chrome), greaterThanOrEqualTo(4.5));
      expect(contrast(AppColors.white, field), greaterThanOrEqualTo(4.5));
    });

    test('the selected tab is readable in both rooms (11.96)', () {
      expect(contrast(AppColors.white, AppColors.brandBlue), closeTo(11.96, 0.02));
    });

    test('the veil over a deleted listing\'s picture keeps its ink words over 12 to 1 on ANY picture, even black', () {
      // The veil is the page colour at 85 %, so the worst picture under it is pure black.
      expect(contrast(AppColors.ink, over(AppColors.unavailableVeil, AppColors.black)), greaterThan(12));
      expect(contrast(AppColors.inkSecondary, over(AppColors.unavailableVeil, AppColors.black)), greaterThan(4.5));
      expect(contrast(AppColors.ink, over(AppColors.unavailableVeil, AppColors.brandBlue)), greaterThan(12));
    });

    test('solid glass is fully opaque', () {
      expect(AppGlassTints.solidLight.a, 1);
      expect(AppGlassTints.solidBoard.a, 1);
    });
  });

  test('the see-through colours given names in the code review are exactly the colours drawn before', () {
    // Each file used to type these by hand (for example `AppColors.white.withValues(alpha: 0.85)`). The names must
    // not change a single pixel, so each one has to be EQUAL to the old expression, not just close to it.
    expect(AppBoard.flyerStamp, AppColors.brandBlue.withValues(alpha: 0.12));
    expect(AppBoard.tearOffDash, AppColors.ink.withValues(alpha: 0.35));
    expect(AppColors.shadowClear, AppColors.shadowBase.withValues(alpha: 0));
    // The cork's shade is the cork's own dark brown (2026-09-30, the real cork), so it fades out to that brown with
    // nothing showing, not to the app's blue.
    expect(AppBoard.corkShadowClear, AppBoard.vignette.withValues(alpha: 0));
    expect(AppBoard.corkShadowClear, AppBoard.corkFrameShade.withValues(alpha: 0));
  });

  group('sizes', () {
    test('the shell adds up: content starts 16 past the lowest control (184, or 130 with no second row) and '
        'ends 134 early', () {
      const double safeTop = 62;
      const double safeBottom = 34;
      const double searchRowBottom = safeTop + AppMetrics.headerHeight + AppMetrics.secondRowTopGap + AppMetrics.controlSize;
      expect(searchRowBottom, 168);
      expect(searchRowBottom + AppMetrics.chromeFade, 184);
      expect(safeTop + AppMetrics.headerHeight + AppMetrics.chromeFade, 130);
      expect(AppMetrics.tabBarReach, 84);
      expect(safeBottom + AppMetrics.contentBottomAllowance, 134);
      // The last item, scrolled to the end, sits clear of the tab bar's soft edge.
      expect(AppMetrics.contentBottomAllowance, greaterThanOrEqualTo(AppMetrics.tabBarReach + AppMetrics.chromeFade));
    });

    test('the second row holds 48-point controls with 6 above and 10 below', () {
      expect(
        AppMetrics.secondRowTopGap + AppMetrics.controlSize + AppMetrics.secondRowBottomGap,
        AppMetrics.secondRowHeight,
      );
    });

    test('no text style is smaller than 11', () {
      const List<TextStyle> styles = <TextStyle>[
        AppType.wordmark,
        AppType.display,
        AppType.title1,
        AppType.title2,
        AppType.title3,
        AppType.headline,
        AppType.body,
        AppType.bodyReading,
        AppType.subhead,
        AppType.subheadStrong,
        AppType.footnote,
        AppType.footnoteStrong,
        AppType.caption,
        AppType.kicker,
        AppType.tabLabel,
        AppType.price,
        AppType.priceSmall,
        AppType.countdown,
      ];
      for (final TextStyle style in styles) {
        expect(style.fontSize, greaterThanOrEqualTo(11));
      }
    });

    test('there are four paper stocks, in the order the formula counts them', () {
      expect(<String>[for (final PaperStock s in AppStocks.all) s.name], <String>['sky', 'flame', 'mist', 'ink']);
    });
  });
}
