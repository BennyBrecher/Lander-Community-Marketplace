// LCM's glass rules in one place: which kind of glass goes where, how see-through it is, and what it turns into
// when it must not be see-through. Screens import THIS file (and glass.dart) and never the package itself.
//
// Words used here:
// - Glass: a see-through surface that blurs and bends (refracts) what is behind it.
// - Tint: the see-through colour laid on the glass. "White 65 %" lets 35 % of the page show through.
// - Tier: how much tint a piece of glass gets. More text on it = more tint, so the text stays readable.
// - Scheme: which room the glass is in. `light` = the bright pages; `board` = over the blue corkboard.
// - Mode: how the glass is drawn. `liquid` = the real thing; `frosted` = blur only; `solid` = not see-through.
//
// Source: docs/design/lcm-design-spec.md, section 3.
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import 'glass.dart';

export 'glass_bar.dart';
export 'glass_button.dart';
export 'glass_chip.dart';
export 'glass_field.dart';
export 'glass_mode.dart';
export 'glass_sheet.dart';
export 'glass_style_picker.dart';
export 'glass_surface.dart';

/// How much tint a piece of glass carries (spec 3.2). What may be written on each is in spec 3.5.
enum GlassTier {
  /// Round ICON-ONLY buttons. The clearest glass. No text on it, ever.
  clear,

  /// The tab bar, the title pill, the action bar. Labels and icons only, never a sentence.
  chrome,

  /// The search field, floating chips, the jump strip.
  field,

  /// The sign-in card: a sheet's words on a slightly clearer pane (the spec's own sheet floor, 88 %), so the
  /// picture tucked behind its top edge shows through it and bends at its rim. Only the plain blue gradient is
  /// ever behind its words, never a page of text.
  card,

  /// Sheets, and the toast. The most tint: whole paragraphs sit on it, over a page full of words.
  sheet,
}

/// Which room the glass is in (spec 3.3).
enum GlassScheme {
  /// White glass with dark text: Home, Saved, Account, Settings.
  light,

  /// Deep-blue glass with WHITE text: Services (the corkboard) and the business flyer.
  board,
}

/// How the glass is drawn (spec 3.3). glass_mode.dart decides which one is in force; nothing else may.
enum GlassMode {
  /// The default: a shader (a tiny program on the graphics chip) bends and blurs the page behind.
  liquid('Liquid'),

  /// Blur and tint only, drawn by Flutter itself. No shader.
  frosted('Frosted'),

  /// Not see-through at all. Used when the iPhone's Reduce Transparency or Increase Contrast is on, when the
  /// phone cannot run the shader, when chosen in Settings, and always in tests.
  solid('Solid');

  const GlassMode(this.label);

  /// The word shown in Settings.
  final String label;
}

/// The tint for [tier] in [scheme]. These are the floors from spec 3.2: raise one if a capture shows text
/// washing out, never lower one.
Color lcmGlassTint(GlassTier tier, GlassScheme scheme) {
  final bool light = scheme == GlassScheme.light;
  return switch (tier) {
    GlassTier.clear => light ? AppGlassTints.clearLight : AppGlassTints.clearBoard,
    GlassTier.chrome => light ? AppGlassTints.chromeLight : AppGlassTints.chromeBoard,
    GlassTier.field => light ? AppGlassTints.fieldLight : AppGlassTints.fieldBoard,
    GlassTier.card => light ? AppGlassTints.cardLight : AppGlassTints.cardBoard,
    GlassTier.sheet => light ? AppGlassTints.sheetLight : AppGlassTints.sheetBoard,
  };
}

/// The colour a piece of glass becomes in `solid` mode.
Color lcmSolidColor(GlassScheme scheme) =>
    scheme == GlassScheme.light ? AppGlassTints.solidLight : AppGlassTints.solidBoard;

/// The thin outline a solid piece gets so it still reads as its own surface.
Color lcmSolidOutline(GlassScheme scheme) =>
    scheme == GlassScheme.light ? AppGlassTints.solidOutlineLight : AppGlassTints.solidOutlineBoard;

/// The colour of labels and icons ON glass: ink on light glass, white on board glass.
Color lcmOnGlass(GlassScheme scheme) => scheme == GlassScheme.light ? AppColors.ink : AppColors.white;

/// The colour of a text BUTTON on glass ("Cancel"): Lander blue on light glass, flame on board glass.
Color lcmAccentOnGlass(GlassScheme scheme) =>
    scheme == GlassScheme.light ? AppColors.brandBlue : AppColors.brandFlame;

/// How cloudy each tier is, and how much of the page still shows through the cloud.
///
/// `frost` is the width of the cloud: a heavy blur of the page behind (a bigger number = cloudier).
/// `frostOpacity` is how much of that cloud covers the page: at 0.73 a faint, sharp "ghost" of the page still
/// shows through, which is what makes this read as glass and not as a white sticker. More text on a tier means
/// a thicker cloud, the same order as the tints.
({double frost, double frostOpacity}) _cloud(GlassTier tier) => switch (tier) {
      GlassTier.clear => (frost: 8, frostOpacity: 0.60),
      GlassTier.chrome => (frost: 14, frostOpacity: 0.73),
      GlassTier.field => (frost: 16, frostOpacity: 0.80),
      // The sign-in card: between the field and the sheet, so what is behind its top edge still shows.
      GlassTier.card => (frost: 18, frostOpacity: 0.82),
      // A sheet holds whole paragraphs, so its cloud all but hides the page: only 4 % of it shows through sharp.
      GlassTier.sheet => (frost: 22, frostOpacity: 0.96),
    };

/// The plain blur used by `frosted` mode (spec 3.3).
const double lcmFrostedBlur = 16;

/// A quarter turn, in radians (the unit Flutter measures angles in). Light from straight above is +90 degrees.
const double _quarterTurn = 1.5707963267948966;

/// The package settings for one piece of glass.
///
/// TWO THINGS NEVER CHANGE, because the readability sums in spec 3.5 rest on them:
///   1. the tint is the floor from spec 3.2 ([lcmGlassTint]);
///   2. `GlassBodyMode.clear`. The package's default way of tinting keeps the BRIGHTNESS of whatever is behind
///      the glass, so white glass over a dark picture would stay dark and dark text on it would vanish. `clear`
///      lays the tint on as plain see-through colour instead.
///
/// Everything else in `liquid` mode is the recipe that looked most like real iPhone glass when four recipes were
/// captured side by side in the simulator (docs/build-log.md, 2026-09-29): a thick pane (32) whose rim folds the
/// page behind it, a hairline outline with a highlight at the top, a cloud with ghosts of the page in it, and
/// stronger colour so the page stays vivid through the tint. These are the package's own measurements of the
/// native material (`LiquidGlassSettings.ios27Light` and `ios27Dark`), with LCM's tint laid over them.
LiquidGlassSettings lcmGlass(GlassTier tier, GlassScheme scheme, GlassMode mode) {
  final bool light = scheme == GlassScheme.light;

  if (mode != GlassMode.liquid) {
    // Frosted and solid use no shader, so only three numbers matter: the colour, the blur, and the shadow.
    return LiquidGlassSettings(
      glassColor: mode == GlassMode.solid ? lcmSolidColor(scheme) : lcmGlassTint(tier, scheme),
      blur: mode == GlassMode.solid ? 0 : lcmFrostedBlur, // with no blur the package paints one flat fill
      bodyMode: GlassBodyMode.clear,
      saturation: 1.4,
      shadowElevation: 1.0,
    );
  }

  final ({double frost, double frostOpacity}) cloud = _cloud(tier);
  return LiquidGlassSettings(
    glassColor: lcmGlassTint(tier, scheme),
    bodyMode: GlassBodyMode.clear,
    whitenStrength: 0,
    // The pane: thick, bending light the small-angle way, so the rim shows a folded copy of the page.
    thickness: 32,
    refractiveIndex: 1.24,
    lensModel: GlassLensModel.paraxial,
    // The cloud and the ghosts in it.
    frost: cloud.frost,
    frostOpacity: cloud.frostOpacity,
    frostClamp: light ? 0.4 : -0.45,
    frostWeight: light ? 2.0 : 0.5,
    blur: 0.6,
    blurWeight: light ? 0.8 : 2.5,
    // Colour coming through the glass is strengthened, or the tint would wash it out.
    saturation: light ? 2.1 : 1.6,
    // The edge: a hairline outline and a highlight, lit from above on light glass and from below on dark.
    rimShade: light ? 1.0 : 0.45,
    rimShadeEnds: light ? 0.2 : 0,
    rimLight: light ? 1.0 : 1.15,
    edgeAbsorption: 0.035,
    lightAngle: light ? _quarterTurn : -_quarterTurn,
    // The wide glare and the colour fringe are off: the rim highlight above does that job more quietly.
    lightIntensity: 0,
    fresnelStrength: 0,
    chromaticAberration: 0,
    shadowElevation: 1.0,
  );
}

/// The settings part-way between the light and the board scheme: [boardAmount] 0 = light, 1 = board. The shell
/// uses it to cross-fade its glass from white to blue as you move between Home and Services.
LiquidGlassSettings lcmGlassBetween(GlassTier tier, GlassMode mode, double boardAmount) {
  final LiquidGlassSettings light = lcmGlass(tier, GlassScheme.light, mode);
  if (boardAmount <= 0) return light;
  final LiquidGlassSettings board = lcmGlass(tier, GlassScheme.board, mode);
  if (boardAmount >= 1) return board;
  // `lerp` (linear interpolation) mixes every number and colour in the two settings by the same share.
  return LiquidGlassSettings.lerp(light, board, boardAmount);
}

/// The drawing quality to ask the package for.
///
/// In `liquid` every piece of glass is drawn at the package's best (`premium`). The rim, the cloud and the ghosts
/// only exist on that path; at the lighter `standard` quality a chip would look like a different material from
/// the bar beside it. It is affordable because LCM's glass never scrolls and there are at most eight pieces on
/// a screen. `frosted` and `solid` both use `minimal`: Flutter's own blur and tint, no shader at all.
GlassQuality lcmGlassQuality(GlassMode mode) => switch (mode) {
      GlassMode.liquid => GlassQuality.premium,
      GlassMode.frosted || GlassMode.solid => GlassQuality.minimal,
    };

/// Tells every piece of glass below it which room it is in, so a screen sets the scheme once and its chips,
/// buttons and sheets follow.
class GlassSchemeScope extends InheritedWidget {
  const GlassSchemeScope({required this.scheme, required super.child, super.key});

  final GlassScheme scheme;

  /// The scheme in force at [context]; `light` when nothing above set one.
  static GlassScheme of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassSchemeScope>()?.scheme ?? GlassScheme.light;

  @override
  bool updateShouldNotify(GlassSchemeScope oldWidget) => scheme != oldWidget.scheme;
}
