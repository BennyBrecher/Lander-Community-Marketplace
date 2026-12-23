// LCM's logo at the top of a desktop rail (the students' and the dashboards'): the owner's banner, the arrow cycle
// and the word "LCMarketplace", when the rail shows its words; the arrow cycle alone when the rail is icons only.
// It replaces the placeholder word "LCM." that sat there before. A picture, so the text-size setting never grows it.
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

/// The two pictures, in `assets/brand/` (declared in pubspec.yaml).
const String brandBannerAsset = 'assets/brand/lcm-banner.png';
const String brandCycleAsset = 'assets/brand/lcm-cycle.png';

/// The same two pictures with the blue parts in white, for a dark rail (the Bounty Board's): dark blue on its navy
/// could not be read. The yellow parts are unchanged.
const String brandBannerLightAsset = 'assets/brand/lcm-banner-light.png';
const String brandCycleLightAsset = 'assets/brand/lcm-cycle-light.png';

/// The banner's width over its height (748 by 144 pixels).
const double brandBannerAspect = 748 / 144;

class BrandLogo extends StatelessWidget {
  const BrandLogo({required this.wide, this.onDark = 0, super.key});

  /// True draws the banner; false the arrow cycle alone.
  final bool wide;

  /// How dark the ground under the logo is, 0 (light, the usual pictures) to 1 (the Bounty Board's navy, the light
  /// pictures). Between the two, while a rail changes colour, both are drawn and cross-fade.
  final double onDark;

  @override
  Widget build(BuildContext context) {
    final Widget picture = wide
        // [AppDesk.logo] tall, and smaller (same shape) only if the rail gives it less room than that.
        ? LayoutBuilder(
            builder: (BuildContext context, BoxConstraints room) {
              double width = AppDesk.logo * brandBannerAspect;
              if (room.hasBoundedWidth && room.maxWidth < width) width = room.maxWidth;
              return _faded(brandBannerAsset, brandBannerLightAsset, width, width / brandBannerAspect);
            },
          )
        : _faded(brandCycleAsset, brandCycleLightAsset, AppDesk.logo, AppDesk.logo);
    return Semantics(label: 'LCM', image: true, excludeSemantics: true, child: picture);
  }

  /// One picture on a light or a dark ground; both, cross-fading, while the ground is between the two.
  Widget _faded(String usual, String light, double width, double height) {
    Widget draw(String asset) => Image.asset(
          asset,
          width: width,
          height: height,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        );
    if (onDark <= 0) return draw(usual);
    if (onDark >= 1) return draw(light);
    return Stack(
      children: <Widget>[
        Opacity(opacity: 1 - onDark, child: draw(usual)),
        Opacity(opacity: onDark, child: draw(light)),
      ],
    );
  }
}
