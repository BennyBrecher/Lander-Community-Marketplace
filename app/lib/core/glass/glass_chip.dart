// A glass chip: a small floating pill with a label, used OVER a page (for example "Textbooks x" under the search
// row while a filter is on). Tier `field`. It has a solid fallback of the same size.
//
// Not for use inside a sheet: glass on glass turns to mud (spec 3.4). Inside a sheet use a flat "inset chip".
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import 'glass.dart';
import 'lcm_glass.dart';

class LcmGlassChip extends ConsumerWidget {
  const LcmGlassChip({
    required this.label,
    this.icon,
    this.onTap,
    this.onDeleted,
    this.scheme,
    super.key,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;

  /// When given, the chip shows a small "x" and calls this when it is tapped.
  final VoidCallback? onDeleted;

  final GlassScheme? scheme;

  /// What is drawn is 36 tall; the tap area around it is 44 (spec 7).
  static const double drawnHeight = 36;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GlassMode mode = ref.watch(glassModeProvider);
    final GlassScheme room = scheme ?? GlassSchemeScope.of(context);
    final Color foreground = lcmOnGlass(room);
    final TextStyle style = AppType.subheadStrong.copyWith(color: foreground);

    final Widget chip;
    if (mode == GlassMode.solid) {
      chip = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onDeleted ?? onTap,
        child: LcmGlassSurface(
          tier: GlassTier.field,
          scheme: room,
          radius: lcmPillRadius,
          height: drawnHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: AppSpace.s16, color: foreground),
                const SizedBox(width: AppSpace.s4 + AppSpace.s2),
              ],
              Text(label, maxLines: 1, style: style),
              if (onDeleted != null) ...<Widget>[
                const SizedBox(width: AppSpace.s4 + AppSpace.s2),
                Icon(AppIcons.close, size: AppSpace.s16, color: foreground),
              ],
            ],
          ),
        ),
      );
    } else {
      chip = GlassChip(
        label: label,
        icon: icon == null ? null : Icon(icon),
        iconColor: foreground,
        labelStyle: style,
        onTap: onTap,
        onDeleted: onDeleted,
        deleteIcon: Icon(AppIcons.close, color: foreground),
        semanticLabel: onDeleted == null ? label : 'Remove $label',
        settings: lcmGlass(GlassTier.field, room, mode),
        quality: lcmGlassQuality(mode),
        useOwnLayer: true,
      );
    }

    return Semantics(
      button: onTap != null || onDeleted != null,
      label: onDeleted == null ? label : 'Remove $label',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
        child: Center(widthFactor: 1, child: chip),
      ),
    );
  }
}
