// The basic piece of glass: a shaped, tinted, see-through surface with something on it. Every other glass
// primitive (bar, button, chip, sheet) is this idea with a job attached.
//
// It has the SOLID FALLBACK built in: in `solid` mode it does not use the glass package at all. It paints a plain
// opaque shape of the same size with a thin outline and a soft shadow, so nothing behind it can show through.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import 'glass.dart';
import 'lcm_glass.dart';

/// The corner size that means "a pill": a rectangle whose ends are half-circles. Any corner at least half the
/// height gives one, so one large number works at every height. It is the package's own constant for this.
const double lcmPillRadius = GlassDefaults.capsuleRadius;

/// The package shape for a corner size: a true pill, or a "squircle" (Apple's smooth corner) for anything smaller.
LiquidShape lcmGlassShape(double radius) => radius >= lcmPillRadius
    ? LiquidRoundedRectangle(borderRadius: radius)
    : LiquidRoundedSuperellipse(borderRadius: radius);

/// The same shape for a plain (non-glass) Flutter widget.
ShapeBorder lcmPlainShape(double radius, {BorderSide side = BorderSide.none}) => radius >= lcmPillRadius
    ? StadiumBorder(side: side)
    : RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(radius), side: side);

/// A piece of glass holding [child].
///
/// [tier] says how much tint it carries. [scheme] is normally left out: the surface then asks the nearest
/// [GlassSchemeScope] which room it is in. [radius] is the corner size ([lcmPillRadius] for a pill).
class LcmGlassSurface extends ConsumerWidget {
  const LcmGlassSurface({
    required this.tier,
    required this.child,
    this.scheme,
    this.boardAmount,
    this.radius = AppRadius.panel,
    this.width,
    this.height,
    this.padding,
    this.alignment,
    super.key,
  });

  final GlassTier tier;
  final Widget child;

  /// Which room this glass is in. Null = ask the nearest [GlassSchemeScope].
  final GlassScheme? scheme;

  /// For the shell only: 0 = light glass, 1 = board glass, anything between = part-way through the cross-fade.
  /// When set, it wins over [scheme].
  final double? boardAmount;

  final double radius;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final AlignmentGeometry? alignment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GlassMode mode = ref.watch(glassModeProvider);
    final GlassScheme room = scheme ?? GlassSchemeScope.of(context);
    final double amount = boardAmount ?? (room == GlassScheme.board ? 1 : 0);

    if (mode == GlassMode.solid) {
      return _SolidSurface(
        fill: Color.lerp(lcmSolidColor(GlassScheme.light), lcmSolidColor(GlassScheme.board), amount)!,
        outline: Color.lerp(lcmSolidOutline(GlassScheme.light), lcmSolidOutline(GlassScheme.board), amount)!,
        radius: radius,
        width: width,
        height: height,
        padding: padding,
        alignment: alignment,
        child: child,
      );
    }

    return GlassContainer(
      width: width,
      height: height,
      padding: padding,
      alignment: alignment,
      shape: lcmGlassShape(radius),
      settings: lcmGlassBetween(tier, mode, amount),
      quality: lcmGlassQuality(mode),
      // Its own layer: this surface bends the page behind it by itself and is not merged into a neighbour.
      useOwnLayer: true,
      child: child,
    );
  }
}

/// The opaque stand-in for glass. Same size, same corners, nothing showing through.
class _SolidSurface extends StatelessWidget {
  const _SolidSurface({
    required this.fill,
    required this.outline,
    required this.radius,
    required this.child,
    this.width,
    this.height,
    this.padding,
    this.alignment,
  });

  final Color fill;
  final Color outline;
  final double radius;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final AlignmentGeometry? alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    Widget content = child;
    if (padding != null) content = Padding(padding: padding!, child: content);
    if (alignment != null) content = Align(alignment: alignment!, child: content);
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: fill,
          shadows: AppShadows.solidChrome,
          shape: lcmPlainShape(radius, side: BorderSide(color: outline)),
        ),
        child: content,
      ),
    );
  }
}
