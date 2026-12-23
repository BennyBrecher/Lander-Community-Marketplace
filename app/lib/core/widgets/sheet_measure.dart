// Works out how tall a sheet's content is BEFORE the sheet opens, so a phone sheet can rest at about its content's
// height instead of at a fixed share of the screen (a fixed share left a third of the rating sheet empty).
//
// A sheet's resting height is handed to it as it opens (core/glass/glass_sheet.dart), before anything inside it is
// laid out, so it cannot be read off the drawn content. Instead the sheet adds up its own parts: the fixed heights
// of its buttons and boxes, and the height of each line of words at this phone's width and text size, measured
// with the same font the words are drawn in. Then [restingHeight] leaves room under the last button for a failure's
// sentence, or [fittedHeight] ends one margin under it (the confirm, rating and give-meal sheets, "Is it already on
// LCM?"), and never more than a tall sheet's share of the screen; anything taller scrolls inside the sheet.
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

/// The room left under a sheet's last button ("Cancel"), on top of the sheet's own 24-point bottom margin, where a
/// failure's red sentence fits (the filters and "Did it sell?" sheets): 80 points in all.
const double sheetRoomUnderButtons = AppSpace.s56;

/// The most of the screen's height a sheet rests at (the same share as a dashboard sheet with a box to type in).
const double sheetMostOfScreen = 0.86;

class SheetMeasure {
  /// Measures for a sheet opened from [context]. [maxOuterWidth] is the widest the sheet itself grows (null: as wide
  /// as the screen less 8 points each side); [maxWordsWidth] the widest its words run.
  SheetMeasure(BuildContext context, {double? maxOuterWidth, double? maxWordsWidth})
      : _scaler = MediaQuery.textScalerOf(context),
        _base = DefaultTextStyle.of(context).style,
        _screen = MediaQuery.sizeOf(context),
        width = _wordsWidth(MediaQuery.sizeOf(context).width, maxOuterWidth, maxWordsWidth);

  final TextScaler _scaler;
  final TextStyle _base;
  final Size _screen;

  /// How wide the sheet's words run: the sheet less 24 points each side.
  final double width;

  static double _wordsWidth(double screen, double? maxOuter, double? maxWords) {
    final double sheet = math.min(screen - 2 * AppSpace.s8, maxOuter ?? double.infinity);
    final double words = sheet - 2 * AppSpace.s24;
    return math.max(0, math.min(words, maxWords ?? double.infinity));
  }

  /// The height of [words] in [style], wrapped at [width] (the sheet's words' width unless given).
  double text(String words, TextStyle style, {double? width}) =>
      rich(TextSpan(text: words, style: style), width: width);

  /// The height of [span], wrapped at [width] (the sheet's words' width unless given).
  double rich(InlineSpan span, {double? width}) {
    final TextPainter painter = TextPainter(
      text: TextSpan(style: _base, children: <InlineSpan>[span]),
      textDirection: TextDirection.ltr,
      textScaler: _scaler,
    )..layout(maxWidth: width ?? this.width);
    final double height = painter.height;
    painter.dispose();
    return height;
  }

  /// How wide [words] in [style] are on one line.
  double widthOf(String words, TextStyle style) {
    final TextPainter painter = TextPainter(
      text: TextSpan(style: _base, children: <InlineSpan>[TextSpan(text: words, style: style)]),
      textDirection: TextDirection.ltr,
      textScaler: _scaler,
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }

  /// The height of one line of [style].
  double line(TextStyle style) {
    // A painter's line height is read from its outermost style, so the style goes there.
    final TextPainter painter = TextPainter(
      text: TextSpan(text: ' ', style: _base.merge(style)),
      textDirection: TextDirection.ltr,
      textScaler: _scaler,
    );
    final double height = painter.preferredLineHeight;
    painter.dispose();
    return height;
  }

  /// A form label ("Reason  Required") and the 8 points under it (core/widgets/form_parts.dart).
  double label(String words, {bool required = false}) =>
      rich(
        TextSpan(
          text: words,
          style: AppType.subheadStrong,
          children: <InlineSpan>[if (required) const TextSpan(text: '  Required', style: AppType.footnote)],
        ),
      ) +
      AppSpace.s8;

  /// A phone's box to type in that is [lines] lines tall: the lines, 16 points above and below them, and the 1-point
  /// outline's room each side (core/widgets/dashboard/dashboard_parts.dart, DashTextBox).
  double textBox(int lines) => math.max(AppCards.formRow, lines * line(AppType.body) + 2 * AppSpace.s16) + 2;

  /// A sheet's foot on a phone: its main button, 8 points, and the 44-point "Cancel" under it.
  double get buttons =>
      math.max(56, line(AppType.headline) + 2 * AppSpace.s12) +
      AppSpace.s8 +
      math.max(AppMetrics.minTapTarget, line(AppType.subheadStrong));

  /// The height a sheet holding [content] points rests at: the content, the room under its last button, and never
  /// more than [sheetMostOfScreen] of the screen.
  double restingHeight(double content) =>
      math.min(content + sheetRoomUnderButtons, sheetMostOfScreen * _screen.height);

  /// The height of the panel of a sheet that ends right under its last button (a question with two buttons, which
  /// holds no box to type in): [content], which already ends with the sheet's own 24-point bottom margin, and nothing
  /// more; never more than [sheetMostOfScreen] of the screen. Hand it to the sheet as its `panelHeight`.
  double fittedHeight(double content) => math.min(content, sheetMostOfScreen * _screen.height);
}
