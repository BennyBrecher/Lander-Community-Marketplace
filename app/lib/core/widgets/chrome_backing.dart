// The soft backing behind the floating bars: what stops a line of text from being readable under the header or
// under the tab bar while the page scrolls beneath them.
//
// Content still scrolls edge to edge, under the glass, the way an iPhone page does. But from the top of the
// screen down to the bottom of the LOWEST header control (on Home that is the search row, on Services the chip
// strip), the page is covered in the colour of the ground it sits on, and then that cover fades away over 16
// points (AppMetrics.chromeFade). The same happens at the bottom, from the bottom of the screen up to the top of
// the tab bar or the action bar. So nothing shows through the glass as a second, ghostly copy of itself, and
// nothing is sliced by a bar's hard edge: a line scrolling up simply fades into the page just under the controls.
//
// Round 3 of the review made it crisp. Until then the cover was 90 % thick with a blur under it, and the blur
// turned words, paper and the board's white frame into soft smears and hazy bands. Now the cover is SOLID up to
// the lowest control (so not even a blurred shape shows behind the glass) and there is NO blur anywhere: in the
// 16 points below the controls the content stays sharp and simply fades, the way a page edge does in print. It is
// the same in all three glass modes; the glass itself (lcm_glass.dart) is what changes between them.
//
// On the board the page is the blue wall, so the cover is wall-blue even where the cork has slid under it, and
// two side columns ([edges]) are washed in the same blue, which hides the board's white frame rails there
// instead of letting them run up under the chips.
//
// The page frames (core/widgets/tab_page.dart and pushed_page.dart) and the two pages with their own frame (a
// listing's page, the post form) each place ONE of these above the content and below the glass. A screen never
// draws its own.
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

class ChromeBacking extends StatelessWidget {
  const ChromeBacking({
    this.topCover,
    this.bottomCover,
    this.boardAmount = 0,
    this.topStrength = 1,
    this.topGround,
    this.bottomGround,
    this.edges = 0,
    super.key,
  });

  /// Where the lowest header control ends, measured from the top of the screen (114 under a header row alone,
  /// 168 under a second row, on the reference phone). Null leaves the top alone: a listing's page does that
  /// while its picture is meant to be seen, sharp, right up under the clock.
  final double? topCover;

  /// Where the bottom bar's top edge is, measured UP from the bottom of the screen (84 for the tab bar). Null
  /// for a page with no bottom bar: then only the home bar's strip is covered.
  final double? bottomCover;

  /// 0 on a light page (the wash is the pale canvas), 1 on the board (the dark wall).
  final double boardAmount;

  /// How strongly the top edge is drawn, 0 to 1. A listing's page brings its top backing in gradually as the
  /// picture scrolls away, instead of switching it on in one jump.
  final double topStrength;

  /// The colour of the ground under the top edge, when a page wants it to differ from its page colour. Null = the
  /// page colour.
  final Color? topGround;

  /// The same for the bottom edge.
  final Color? bottomGround;

  /// How wide a column at the left and at the right edge is covered in the page colour (the wall) instead of the
  /// ground. 0 = none. Services uses it to hide the board's frame rails under the bars.
  final double edges;

  /// How much of the fade the cover holds at full strength before it starts to ease away: the first 4 of the 16
  /// points, so the strip right under a control's rim is still fully covered.
  static const double holdShare = 0.25;

  /// The page colour under the top edge and under the bottom one: the pale canvas, or the board's wall.
  static Color topPageColour(double boardAmount) => Color.lerp(AppColors.canvas, AppBoard.wallTop, boardAmount)!;
  static Color bottomPageColour(double boardAmount) => Color.lerp(AppColors.canvas, AppBoard.wallBottom, boardAmount)!;

  /// The cover for one edge, as gradient colours and the places they sit ("stops", 0 at the screen's edge, 1
  /// where the backing ends).
  ///
  /// Solid from the screen's edge to the bar's edge at [cover], holding solid for the first quarter of the fade,
  /// then easing to nothing along an S-shaped curve. A straight-line fade ends in a visible crease; an eased one
  /// arrives at nothing gently.
  static ({List<Color> colors, List<double> stops}) edgeWash(
    Color color, {
    required double cover,
    required double fade,
  }) {
    const int steps = 10;
    final double total = cover + fade;
    final List<Color> colors = <Color>[color, color];
    final List<double> stops = <double>[0, cover / total];
    for (int i = 1; i <= steps; i++) {
      final double t = i / steps;
      // Held for the first quarter, then Curves.easeInOut: 0 to 1 slowly, then quickly, then slowly.
      final double drop = t <= holdShare ? 0 : Curves.easeInOut.transform((t - holdShare) / (1 - holdShare));
      // How much of the cover is left at this point: all of it, easing to none.
      final double left = 1 - drop;
      colors.add(color.withValues(alpha: left));
      stops.add((cover + fade * t) / total);
    }
    return (colors: colors, stops: stops);
  }

  @override
  Widget build(BuildContext context) {
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final Color topPage = topPageColour(boardAmount);
    final Color bottomPage = bottomPageColour(boardAmount);
    // With no bottom bar, the backing covers just the home bar's strip.
    final double bottom = bottomCover ?? safe.bottom;

    // IgnorePointer: the backing is paint only, so a tap passes straight through to the page.
    return IgnorePointer(
      child: Stack(
        children: <Widget>[
          if (topCover != null && topStrength > 0)
            ..._edge(
              ground: topGround ?? topPage,
              sides: topPage,
              atTop: true,
              cover: topCover!,
              strength: topStrength.clamp(0, 1).toDouble(),
            ),
          ..._edge(
            ground: bottomGround ?? bottomPage,
            sides: bottomPage,
            atTop: false,
            cover: bottom,
          ),
        ],
      ),
    );
  }

  /// The cover for one edge of the screen: [ground] across the middle, and [sides] in the two side columns when
  /// [edges] is more than 0.
  List<Widget> _edge({
    required Color ground,
    required Color sides,
    required bool atTop,
    required double cover,
    double strength = 1,
  }) {
    const double fade = AppMetrics.chromeFade;
    final double total = cover + fade;

    // One cover, at part strength when asked: every colour of it that much more see-through.
    Widget wash(Color colour) {
      final ({List<Color> colors, List<double> stops}) full = edgeWash(colour, cover: cover, fade: fade);
      final List<Color> colors = strength >= 1
          ? full.colors
          : <Color>[for (final Color c in full.colors) c.withValues(alpha: c.a * strength)];
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: atTop ? Alignment.topCenter : Alignment.bottomCenter,
            end: atTop ? Alignment.bottomCenter : Alignment.topCenter,
            colors: colors,
            stops: full.stops,
          ),
        ),
      );
    }

    // Places a layer along this edge: [height] tall, across the screen unless [left] / [right] / [width] say
    // otherwise.
    Widget place(double height, Widget child, {double? left = 0, double? right = 0, double? width}) => Positioned(
          top: atTop ? 0 : null,
          bottom: atTop ? null : 0,
          left: left,
          right: right,
          width: width,
          height: height,
          child: child,
        );

    return <Widget>[
      // The middle: the ground's own colour.
      place(total, wash(ground), left: edges, right: edges),
      // The two side columns: the page colour, so nothing bright shows there.
      if (edges > 0) ...<Widget>[
        place(total, wash(sides), right: null, width: edges),
        place(total, wash(sides), left: null, width: edges),
      ],
    ];
  }
}
