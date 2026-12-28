// An email address as an account page shows it: on one line when it fits, and otherwise on two, broken after the "@"
// and nowhere else. Flutter breaks a word that is too long for its line wherever the room ends, which cut a long school
// address inside a word on a small iPhone ("...@student.touro.e" / "du", seen 2026-12-27).
import 'package:flutter/widgets.dart';

import 'whole_word_text.dart';

class EmailText extends StatelessWidget {
  const EmailText(this.email, {required this.style, this.textAlign, super.key});

  final String email;
  final TextStyle style;
  final TextAlign? textAlign;

  /// The smallest an address is drawn, times its own size, when the part before the "@" is wider than the line alone.
  static const double _smallest = 0.6;

  /// [email] as it is drawn in [maxWidth]: whole, or with a line break after its "@". A plain function so a test can
  /// check it without drawing anything.
  static String broken(
    String email, {
    required TextStyle style,
    required double maxWidth,
    required TextScaler textScaler,
  }) {
    final int at = email.indexOf('@');
    if (at < 0 || !maxWidth.isFinite) return email;
    final TextPainter painter = TextPainter(
      text: TextSpan(text: email, style: style),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    final bool fits = painter.width <= maxWidth;
    painter.dispose();
    return fits ? email : '${email.substring(0, at + 1)}\n${email.substring(at + 1)}';
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints room) {
        final TextScaler scaler = MediaQuery.textScalerOf(context);
        // Measured with the font it is drawn in: the page's default style with ours on top.
        final TextStyle measured = DefaultTextStyle.of(context).style.merge(style);
        final String shown = broken(email, style: measured, maxWidth: room.maxWidth, textScaler: scaler);
        return Text(
          shown,
          style: style,
          textAlign: textAlign,
          // Half an address that is wider than the line alone is drawn a little smaller, never cut in the middle.
          textScaler: WholeWordText.scalerForWholeWords(
            shown,
            style: measured,
            maxWidth: room.maxWidth,
            textScaler: scaler,
            smallest: _smallest,
          ),
          // A screen reader says the address as it is.
          semanticsLabel: email,
        );
      },
    );
  }
}
