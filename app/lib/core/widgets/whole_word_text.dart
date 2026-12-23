// Text that is never cut in the middle of a word. When it does not fit in its lines, whole words are dropped
// from the end and "…" is added: "Sony WH-1000XM4 noise-cancelling…", never "noise-cancel…".
//
// Flutter's own `TextOverflow.ellipsis` cuts wherever the space runs out, even mid-word. The design spec's
// acceptance check for a listing card is "nothing is cut mid-word", so cards use this widget for titles.
import 'package:flutter/widgets.dart';

class WholeWordText extends StatelessWidget {
  const WholeWordText(this.text, {required this.style, required this.maxLines, this.textAlign, super.key});

  final String text;
  final TextStyle style;
  final int maxLines;
  final TextAlign? textAlign;

  /// The longest run of whole words from [text] that fits in [maxLines] lines of [maxWidth], with "…" on the
  /// end when any word had to go. A plain function so a test can check it without drawing anything.
  static String fit(
    String text, {
    required TextStyle style,
    required int maxLines,
    required double maxWidth,
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    bool fits(String candidate) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: candidate, style: style),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: maxLines,
      )..layout(maxWidth: maxWidth);
      final bool ok = !painter.didExceedMaxLines;
      painter.dispose();
      return ok;
    }

    if (fits(text)) return text;
    final List<String> words = text.split(' ');
    for (int keep = words.length - 1; keep > 0; keep--) {
      String kept = words.take(keep).join(' ');
      // One or two words left over after a comma read as a broken thought ("Standing fan, 16…"), so the
      // cut moves back to the comma ("Standing fan…").
      final int comma = kept.lastIndexOf(', ');
      if (comma > 0 && kept.substring(comma + 2).split(' ').length <= 2) kept = kept.substring(0, comma);
      // Punctuation left hanging before the "…" looks like a mistake, so it goes too.
      kept = kept.replaceAll(RegExp(r'[\s,;:·—+&(-]+$'), '');
      if (kept.isEmpty) continue;
      final String candidate = '$kept…';
      if (fits(candidate)) return candidate;
    }
    // Not even the first word fits (a very narrow space or very large text): let Flutter do what it can.
    return text;
  }

  /// The text size to draw [text] at so that no word of it is broken across two lines: [textScaler] itself while
  /// every word fits on a line [maxWidth] wide, and otherwise the largest size at which the longest word does (never
  /// under [smallest] times the unscaled size). For a heading at the phone's largest text sizes, where one long word
  /// is wider than the page and Flutter would break it anywhere ("Recommen" / "ded"); the heading still wraps between
  /// its words.
  static TextScaler scalerForWholeWords(
    String text, {
    required TextStyle style,
    required double maxWidth,
    required TextScaler textScaler,
    double smallest = 1,
  }) {
    if (!maxWidth.isFinite || maxWidth <= 0) return textScaler;
    final List<String> words = text.split(RegExp(r'\s+')).where((String w) => w.isNotEmpty).toList();
    double widest(TextScaler scaler) {
      double most = 0;
      for (final String word in words) {
        final TextPainter painter = TextPainter(
          text: TextSpan(text: word, style: style),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
          maxLines: 1,
        )..layout();
        if (painter.width > most) most = painter.width;
        painter.dispose();
      }
      return most;
    }

    if (widest(textScaler) <= maxWidth) return textScaler;
    final double unscaled = widest(TextScaler.noScaling);
    if (unscaled <= 0) return textScaler;
    // The gaps between letters do not grow with the size, so the first guess can be a little off: step down until
    // the longest word fits.
    double factor = maxWidth / unscaled;
    while (factor > smallest && widest(TextScaler.linear(factor)) > maxWidth) {
      factor -= 0.02;
    }
    return TextScaler.linear(factor < smallest ? smallest : factor);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final TextScaler scaler = MediaQuery.textScalerOf(context);
        // Measure with the same font the Text below will be drawn in: the page's default style with ours on top.
        final TextStyle measured = DefaultTextStyle.of(context).style.merge(style);
        final String shown = constraints.maxWidth.isFinite
            ? fit(text, style: measured, maxLines: maxLines, maxWidth: constraints.maxWidth, textScaler: scaler)
            : text;
        return Text(
          shown,
          style: style,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
          // A screen reader always gets the whole title.
          semanticsLabel: text,
        );
      },
    );
  }
}
