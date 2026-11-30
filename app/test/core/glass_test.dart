// Tests for the glass rules: the tints are floors, solid is solid, and the right thing decides the mode.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/glass/glass.dart';
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A container (the place Riverpod keeps provider values) with pretend storage and the given switches.
Future<ProviderContainer> glassContainer({
  Map<String, Object> stored = const <String, Object>{},
  bool reduceTransparency = false,
  bool highContrast = false,
  bool shader = true,
}) async {
  SharedPreferences.setMockInitialValues(stored);
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final ProviderContainer container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      // A Notifier cannot be swapped for a plain value, so its starting value is replaced.
      reduceTransparencyProvider.overrideWithBuild((_, _) => reduceTransparency),
      highContrastProvider.overrideWithBuild((_, _) => highContrast),
      glassShaderSupportedProvider.overrideWithValue(shader),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('lcmGlass settings', () {
    test('every tier, scheme and mode uses plain see-through tinting and no whitening', () {
      for (final GlassTier tier in GlassTier.values) {
        for (final GlassScheme scheme in GlassScheme.values) {
          for (final GlassMode mode in GlassMode.values) {
            final LiquidGlassSettings s = lcmGlass(tier, scheme, mode);
            expect(s.bodyMode, GlassBodyMode.clear, reason: '$tier $scheme $mode');
            expect(s.whitenStrength, 0, reason: '$tier $scheme $mode');
          }
          expect(lcmGlass(tier, scheme, GlassMode.liquid).glassColor, lcmGlassTint(tier, scheme));
        }
      }
    });

    test('more text on a tier means a thicker cloud, and the page always shows through a little', () {
      for (final GlassScheme scheme in GlassScheme.values) {
        final List<LiquidGlassSettings> tiers = <LiquidGlassSettings>[
          for (final GlassTier t in GlassTier.values) lcmGlass(t, scheme, GlassMode.liquid),
        ];
        for (int i = 1; i < tiers.length; i++) {
          expect(tiers[i].frost, greaterThan(tiers[i - 1].frost), reason: '$scheme');
          expect(tiers[i].frostOpacity, greaterThan(tiers[i - 1].frostOpacity), reason: '$scheme');
        }
        expect(tiers.every((LiquidGlassSettings s) => s.frostOpacity < 1), isTrue);
      }
    });

    test('the tints are at least the floors in spec 3.2', () {
      // Alpha (how solid) as a share of 1. A tint may be raised later; it may never go under these.
      const Map<GlassTier, (double light, double board)> floors = <GlassTier, (double, double)>{
        GlassTier.clear: (0.45, 0.55),
        GlassTier.chrome: (0.65, 0.80),
        GlassTier.field: (0.80, 0.86),
        GlassTier.card: (0.88, 0.90),
        GlassTier.sheet: (0.88, 0.90),
      };
      for (final MapEntry<GlassTier, (double, double)> floor in floors.entries) {
        expect(
          lcmGlassTint(floor.key, GlassScheme.light).a,
          greaterThanOrEqualTo(floor.value.$1 - 0.005),
          reason: '${floor.key} light',
        );
        expect(
          lcmGlassTint(floor.key, GlassScheme.board).a,
          greaterThanOrEqualTo(floor.value.$2 - 0.005),
          reason: '${floor.key} board',
        );
      }
    });

    test('more text on a tier means more tint: clear < chrome < field < card < sheet', () {
      for (final GlassScheme scheme in GlassScheme.values) {
        final List<double> alphas = <double>[for (final GlassTier t in GlassTier.values) lcmGlassTint(t, scheme).a];
        for (int i = 1; i < alphas.length; i++) {
          expect(alphas[i], greaterThan(alphas[i - 1]), reason: '$scheme');
        }
      }
    });

    test('solid mode is opaque with no blur; frosted blurs more and keeps the tint', () {
      for (final GlassTier tier in GlassTier.values) {
        final LiquidGlassSettings solid = lcmGlass(tier, GlassScheme.light, GlassMode.solid);
        expect(solid.glassColor.a, 1);
        expect(solid.blur, 0);
        final LiquidGlassSettings board = lcmGlass(tier, GlassScheme.board, GlassMode.solid);
        expect(board.glassColor, AppGlassTints.solidBoard);
        final LiquidGlassSettings frosted = lcmGlass(tier, GlassScheme.light, GlassMode.frosted);
        expect(frosted.blur, lcmFrostedBlur);
        expect(frosted.glassColor, lcmGlassTint(tier, GlassScheme.light));
      }
    });

    test('the cross-fade between the rooms starts light, ends board, and passes between', () {
      final LiquidGlassSettings start = lcmGlassBetween(GlassTier.chrome, GlassMode.liquid, 0);
      final LiquidGlassSettings middle = lcmGlassBetween(GlassTier.chrome, GlassMode.liquid, 0.5);
      final LiquidGlassSettings end = lcmGlassBetween(GlassTier.chrome, GlassMode.liquid, 1);
      expect(start.glassColor, AppGlassTints.chromeLight);
      expect(end.glassColor, AppGlassTints.chromeBoard);
      expect(middle.glassColor, Color.lerp(AppGlassTints.chromeLight, AppGlassTints.chromeBoard, 0.5));
      // Part-way through, the tint is never thinner than the thinner of the two ends.
      expect(middle.glassColor.a, greaterThanOrEqualTo(AppGlassTints.chromeLight.a));
    });

    test('liquid runs at the package\'s best; frosted and solid use no shader', () {
      expect(lcmGlassQuality(GlassMode.liquid), GlassQuality.premium);
      expect(lcmGlassQuality(GlassMode.frosted), GlassQuality.minimal);
      expect(lcmGlassQuality(GlassMode.solid), GlassQuality.minimal);
    });

    test('labels are ink on light glass and white on board glass', () {
      expect(lcmOnGlass(GlassScheme.light), AppColors.ink);
      expect(lcmOnGlass(GlassScheme.board), AppColors.white);
    });
  });

  group('glassModeProvider', () {
    test('liquid by default', () async {
      final ProviderContainer c = await glassContainer();
      expect(c.read(glassModeProvider), GlassMode.liquid);
      expect(c.read(glassLockedToSolidProvider), isFalse);
    });

    test('Reduce Transparency forces solid, whatever was chosen', () async {
      final ProviderContainer c = await glassContainer(
        reduceTransparency: true,
        stored: <String, Object>{glassStyleKey: 'frosted'},
      );
      expect(c.read(glassModeProvider), GlassMode.solid);
      expect(c.read(glassLockedToSolidProvider), isTrue);
    });

    test('Increase Contrast forces solid', () async {
      final ProviderContainer c = await glassContainer(highContrast: true);
      expect(c.read(glassModeProvider), GlassMode.solid);
    });

    test('a phone that cannot run the shader gets solid in place of liquid, but keeps a frosted choice', () async {
      final ProviderContainer noShader = await glassContainer(shader: false);
      expect(noShader.read(glassModeProvider), GlassMode.solid);
      final ProviderContainer frosted = await glassContainer(
        shader: false,
        stored: <String, Object>{glassStyleKey: 'frosted'},
      );
      expect(frosted.read(glassModeProvider), GlassMode.frosted);
    });

    test('the Settings choice is applied at once and remembered on the phone', () async {
      final ProviderContainer c = await glassContainer();
      c.read(glassStyleChoiceProvider.notifier).choose(GlassMode.frosted);
      expect(c.read(glassModeProvider), GlassMode.frosted);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(glassStyleKey), 'frosted');
    });

    test('a saved value that is not a style counts as liquid', () async {
      final ProviderContainer c = await glassContainer(stored: <String, Object>{glassStyleKey: 'sparkly'});
      expect(c.read(glassStyleChoiceProvider), GlassMode.liquid);
    });
  });
}
