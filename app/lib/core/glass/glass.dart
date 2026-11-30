// The single door to the liquid-glass widget package: every file that wants glass imports THIS file, not the package.
//
// "Liquid glass" is Apple's iOS 26 look: see-through bars and buttons that bend (refract) the content scrolling
// behind them. The package liquid_glass_widgets (pinned at 1.8.0 in pubspec.yaml) draws it with GPU shaders
// (small programs that run on the graphics chip). main.dart loads those shaders before the first frame.
//
// Going through one file means that if the package is ever swapped or upgraded, only this line and main.dart change.
// The package offers GlassScaffold, GlassAppBar, GlassIconButton, GlassSearchBar, GlassTabBar / GlassTab and more;
// a working sample of them is in reports/glass-proof/main.dart (gitignored, on Benny's Mac).
export 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
