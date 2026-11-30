// Dissolves the content of a scrolling area over the last stretch of its ends, so a line is never sliced in half
// by the area's hard edge: it fades to nothing instead. Used where a list scrolls inside a panel (the filters
// sheet above its button) and where chips scroll inside a strip (the Services chip strip).
//
// How: a ShaderMask ("paint my child, then keep only as much of each pixel as this gradient says") with a
// gradient that is clear at an end and solid in the middle. It works on flat content only, never on glass.
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

class FadeMask extends StatelessWidget {
  const FadeMask({
    required this.child,
    this.axis = Axis.vertical,
    this.start = true,
    this.end = true,
    this.length = AppMetrics.chromeFade,
    this.clearEdge = 0,
    super.key,
  });

  final Widget child;

  /// Vertical fades the top and bottom; horizontal fades the left and right.
  final Axis axis;

  /// Whether to fade the top (or left) end, and the bottom (or right) end.
  final bool start;
  final bool end;

  /// How long each fade is, in points.
  final double length;

  /// Points right at the edge that are fully clear, before the fade begins. A small clear margin means a glyph
  /// at the very edge is gone, not merely faint.
  final double clearEdge;

  /// The gradient's colours and stops for an area [extent] points long. Only the colours' opacity matters.
  static ({List<Color> colors, List<double> stops}) gradient({
    required double extent,
    required bool start,
    required bool end,
    required double length,
    double clearEdge = 0,
  }) {
    if (extent <= 0) return (colors: <Color>[AppColors.white, AppColors.white], stops: <double>[0, 1]);
    // Never let the two fades overlap on a short area.
    final double half = extent / 2;
    final double clear = (clearEdge / extent).clamp(0, 0.5).toDouble();
    final double solid = ((clearEdge + length).clamp(0, half) / extent).toDouble();
    return (
      colors: <Color>[
        if (start) ...<Color>[AppColors.transparent, AppColors.transparent] else ...<Color>[AppColors.white, AppColors.white],
        AppColors.white,
        AppColors.white,
        if (end) ...<Color>[AppColors.transparent, AppColors.transparent] else ...<Color>[AppColors.white, AppColors.white],
      ],
      stops: <double>[0, clear, solid, 1 - solid, 1 - clear, 1],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Always the same widget around the child, even with both fades off: swapping the ShaderMask in and out
    // would rebuild the list inside from scratch and lose its scroll position.
    return ShaderMask(
      // dstIn = keep the child's pixels only where the gradient is solid.
      blendMode: BlendMode.dstIn,
      shaderCallback: (Rect bounds) {
        final bool vertical = axis == Axis.vertical;
        final ({List<Color> colors, List<double> stops}) g = gradient(
          extent: vertical ? bounds.height : bounds.width,
          start: start,
          end: end,
          length: length,
          clearEdge: clearEdge,
        );
        return LinearGradient(
          begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
          end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
          colors: g.colors,
          stops: g.stops,
        ).createShader(bounds);
      },
      child: child,
    );
  }
}
