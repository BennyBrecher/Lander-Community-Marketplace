// Glass buttons: the round icon-only button (account, settings, back, filters) and the pill with one word on it
// ("Cancel"). Each has a solid fallback of the same size for when glass must not be see-through.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import '../widgets/count_badge.dart';
import '../widgets/dashboard/dashboard_desktop_parts.dart' show KeyboardReach;
import 'glass.dart';
import 'lcm_glass.dart';

/// A round glass button holding an icon (or any small widget, like the account disc) and NO text.
///
/// It is the clearest glass in the app (tier `clear`), which is why text is banned on it: over a dark picture
/// only an icon stays readable (spec 3.5). [label] is what VoiceOver, the iPhone's screen reader, says.
class LcmGlassIconButton extends ConsumerWidget {
  const LcmGlassIconButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.child,
    this.scheme,
    this.boardAmount,
    this.size = AppMetrics.controlSize,
    this.tier = GlassTier.clear,
    this.onLongPress,
    this.badge = 0,
    super.key,
  }) : assert(icon != null || child != null, 'Give the button an icon or a child.');

  final String label;
  final VoidCallback? onPressed;

  /// The icon to draw. It is coloured for the glass it sits on (ink on light glass, white on board glass).
  final IconData? icon;

  /// Used in place of [icon] when the button holds something else (the account disc).
  final Widget? child;

  final GlassScheme? scheme;

  /// For the shell only; see [LcmGlassSurface.boardAmount].
  final double? boardAmount;

  final double size;

  /// How much tint the glass carries. `clear` for every ordinary icon button. The Post button asks for
  /// `chrome`, because its "+" is Lander blue, and blue is only readable on the more tinted glass (spec 3.5).
  final GlassTier tier;

  final VoidCallback? onLongPress;

  /// A count on the icon's corner (new notifications on the bell, SRS slice 4); 0 draws none. [label] should say
  /// the number in words too, for VoiceOver.
  final int badge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GlassMode mode = ref.watch(glassModeProvider);
    final GlassScheme room = scheme ?? GlassSchemeScope.of(context);
    final double amount = boardAmount ?? (room == GlassScheme.board ? 1 : 0);
    final Color foreground = Color.lerp(lcmOnGlass(GlassScheme.light), lcmOnGlass(GlassScheme.board), amount)!;

    final Widget content =
        BadgedIcon(count: badge, icon: child ?? Icon(icon, size: AppMetrics.chromeIcon, color: foreground));

    final Widget button;
    if (mode == GlassMode.solid) {
      button = _SolidPressable(
        label: label,
        onPressed: onPressed,
        child: SizedBox.square(
          dimension: size,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: Color.lerp(lcmSolidColor(GlassScheme.light), lcmSolidColor(GlassScheme.board), amount),
              shadows: AppShadows.solidChrome,
              shape: CircleBorder(
                side: BorderSide(
                  color: Color.lerp(
                    lcmSolidOutline(GlassScheme.light),
                    lcmSolidOutline(GlassScheme.board),
                    amount,
                  )!,
                ),
              ),
            ),
            child: Center(child: content),
          ),
        ),
      );
    } else {
      button = GlassIconButton(
        size: size,
        icon: content,
        onPressed: onPressed,
        semanticLabel: label,
        settings: lcmGlassBetween(tier, mode, amount),
        quality: lcmGlassQuality(mode),
        useOwnLayer: true,
      );
    }

    // The keyboard's half (2026-12-17): a stop for Tab, pressed by Enter and Space, with the app's focus ring, in
    // the bright blue on light glass and the flame on board glass. The press itself stays the button's own.
    final Widget reached = KeyboardReach(
      onPressed: onPressed,
      ringColour: amount > 0.5 ? AppColors.brandFlame : AppColors.brandBlueBright,
      child: button,
    );
    if (onLongPress == null) return reached;
    return GestureDetector(onLongPress: onLongPress, child: reached);
  }
}

/// A glass pill with one short label, for a text button that floats over a page ("Cancel" on the post form).
///
/// Tier `chrome`: a label, never a sentence. The label is Lander blue on light glass and flame on board glass,
/// the two colours spec 3.5 allows for a button's text.
class LcmGlassTextButton extends ConsumerWidget {
  const LcmGlassTextButton({
    required this.label,
    required this.onPressed,
    this.scheme,
    this.height = AppMetrics.titlePillHeight,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final GlassScheme? scheme;
  final double height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GlassMode mode = ref.watch(glassModeProvider);
    final GlassScheme room = scheme ?? GlassSchemeScope.of(context);
    final Widget text = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: AppType.chromeMaxTextScale,
        child: Text(label, maxLines: 1, style: AppType.body.copyWith(color: lcmAccentOnGlass(room))),
      ),
    );

    // The pill is [height] tall but its tap area is never under 44 (spec 7).
    final double tapHeight = height < AppMetrics.minTapTarget ? AppMetrics.minTapTarget : height;

    // The keyboard's half, as on the icon button above.
    Widget reached(Widget button) => KeyboardReach(
          onPressed: onPressed,
          ringColour: room == GlassScheme.board ? AppColors.brandFlame : AppColors.brandBlueBright,
          child: button,
        );

    if (mode == GlassMode.solid) {
      final Widget solid = _SolidPressable(
        label: label,
        onPressed: onPressed,
        child: SizedBox(
          height: tapHeight,
          child: Center(
            // widthFactor 1 = "be as wide as the pill, no wider", so the button never claims a whole row.
            widthFactor: 1,
            child: LcmGlassSurface(
              tier: GlassTier.chrome,
              scheme: room,
              radius: lcmPillRadius,
              height: height,
              // No `alignment` here: the solid surface answers one by filling every point of width it is
              // offered, which stretched "Cancel" across the whole header and squeezed the title to a line
              // (every browser, and every phone with glass drawn solid). This Center is as wide as the label
              // and only centres it up and down.
              child: Center(widthFactor: 1, child: text),
            ),
          ),
        ),
      );
      return reached(solid);
    }

    final Widget glass = SizedBox(
      height: tapHeight,
      child: Center(
        widthFactor: 1,
        child: GlassButton.custom(
          onTap: onPressed ?? () {},
          enabled: onPressed != null,
          label: label,
          height: height,
          shape: lcmGlassShape(lcmPillRadius),
          settings: lcmGlass(GlassTier.chrome, room, mode),
          quality: lcmGlassQuality(mode),
          useOwnLayer: true,
          child: text,
        ),
      ),
    );
    return reached(glass);
  }
}

/// Press feedback for a solid stand-in: it shrinks a little while a finger is on it, like the glass version does.
class _SolidPressable extends StatefulWidget {
  const _SolidPressable({required this.label, required this.onPressed, required this.child});

  final String label;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  State<_SolidPressable> createState() => _SolidPressableState();
}

class _SolidPressableState extends State<_SolidPressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      enabled: widget.onPressed != null,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        child: AnimatedScale(
          scale: _down && !still ? 0.95 : 1,
          duration: AppMotion.press,
          curve: AppMotion.pressCurve,
          child: widget.child,
        ),
      ),
    );
  }
}
