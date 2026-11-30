// The root widget: hands the router and the theme to Flutter's MaterialApp. Everything visible starts here.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/glass/glass.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/notifications/presentation/notification_banner.dart';

class LcmApp extends ConsumerWidget {
  const LcmApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GoRouter router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'LCM',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // Light only in the first build (spec 2.7), whatever the iPhone is set to.
      themeMode: ThemeMode.light,
      routerConfig: router,
      // `builder` wraps every page of the app. Two wrappers from spec 3.1, and since slice 4 the notification banner
      // (spec 4.14), which has to sit above every page, so it is put around the router here and told how to open a
      // page.
      builder: (BuildContext context, Widget? page) => GlassAccessibilityScope(
        // The package has its own fallback for "Reduce Transparency", but it stays partly see-through (its tint
        // stops at 80 %). Passing false switches that path off; LCM's own solid mode (core/glass/glass_mode.dart)
        // handles the setting instead, and it is fully opaque.
        reduceTransparency: false,
        // Text needs a Material ancestor to get its default style. This one is invisible: it paints nothing.
        child: Material(
          type: MaterialType.transparency,
          child: NotificationBannerHost(
            onOpen: (String route) => unawaited(router.push(route)),
            child: page ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
