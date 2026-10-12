// The root widget: hands the router and the theme to Flutter's MaterialApp. Everything visible starts here.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/glass/glass.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

class LcmApp extends ConsumerWidget {
  const LcmApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'LCM',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // Light only in the first build (spec 2.7), whatever the iPhone is set to.
      themeMode: ThemeMode.light,
      routerConfig: ref.watch(appRouterProvider),
      // `builder` wraps every page of the app. Two wrappers, both from spec 3.1:
      builder: (BuildContext context, Widget? page) => GlassAccessibilityScope(
        // The package has its own fallback for "Reduce Transparency", but it stays partly see-through (its tint
        // stops at 80 %). Passing false switches that path off; LCM's own solid mode (core/glass/glass_mode.dart)
        // handles the setting instead, and it is fully opaque.
        reduceTransparency: false,
        // Text needs a Material ancestor to get its default style. This one is invisible: it paints nothing.
        child: Material(type: MaterialType.transparency, child: page),
      ),
    );
  }
}
