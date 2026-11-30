// Turns the tokens into the theme Flutter's own widgets read. It holds no colour of its own: see app_tokens.dart.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// The one theme. LCM is light-only in the first build (spec 2.7: dark mode comes later), so there is no dark twin.
///
/// Flutter ships two widget families: Material (Google's look) and Cupertino (Apple's look). LCM draws its own
/// controls, but a few stock widgets (text fields, switches, the text-selection handles) still read these values.
ThemeData buildAppTheme() {
  const ColorScheme scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.brandBlue,
    onPrimary: AppColors.white,
    secondary: AppColors.brandFlame,
    onSecondary: AppColors.brandBlueDeep,
    error: AppColors.danger,
    onError: AppColors.white,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.inkSecondary,
    outline: AppColors.fieldBorder,
    outlineVariant: AppColors.separator,
  );

  return ThemeData(
    brightness: Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.canvas,
    canvasColor: AppColors.canvas,
    dividerColor: AppColors.separator,
    splashFactory: NoSplash.splashFactory, // no Material ink ripple: an iPhone app does not have one
    highlightColor: AppColors.transparent,
    textTheme: const TextTheme(
      displaySmall: AppType.display,
      headlineMedium: AppType.title1,
      headlineSmall: AppType.title2,
      titleLarge: AppType.title3,
      titleMedium: AppType.headline,
      bodyLarge: AppType.body,
      bodyMedium: AppType.subhead,
      bodySmall: AppType.footnote,
      labelLarge: AppType.headline,
      labelMedium: AppType.caption,
      labelSmall: AppType.kicker,
    ),
    iconTheme: const IconThemeData(color: AppColors.ink, size: AppMetrics.chromeIcon),
    // Every platform gets the iPhone's page slide (a new page comes in from the right and can be swiped back).
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    cupertinoOverrideTheme: const CupertinoThemeData(
      brightness: Brightness.light,
      primaryColor: AppColors.brandBlue,
      scaffoldBackgroundColor: AppColors.canvas,
      textTheme: CupertinoTextThemeData(
        primaryColor: AppColors.brandBlue,
        textStyle: AppType.body,
        navTitleTextStyle: AppType.headline,
      ),
    ),
  );
}
