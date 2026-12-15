// A quoted rating inside a question (Report this rating? Remove this rating?): its line in bold ("4 stars, Very good ·
// Dec 2026") and the student's words under it, in a quiet tinted box, so the student's words never read as one
// paragraph with the app's own sentence under them.
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import '../util/words.dart';
import 'sheet_measure.dart';

class QuoteBox extends StatelessWidget {
  const QuoteBox({this.line, this.text, super.key});

  /// The bold line, or null.
  final String? line;

  /// The quoted words under it, or null.
  final String? text;

  /// The room inside the box around its words.
  static const double padding = AppSpace.s12;

  /// The box's height in a sheet [m] measures (core/widgets/sheet_measure.dart).
  static double heightIn(SheetMeasure m, {String? line, String? text}) =>
      2 * padding +
      (line == null ? 0 : m.text(line, AppType.subheadStrong, width: m.width - 2 * padding)) +
      (text == null ? 0 : m.text(keepLastTwo(text), AppType.subhead, width: m.width - 2 * padding));

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(padding),
        decoration: const ShapeDecoration(
          color: AppColors.surfaceSunken,
          shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (line != null) Text(line!, style: AppType.subheadStrong),
            // A rating's own words: their last two kept together, so the last word never stands alone on a line.
            if (text != null) Text(keepLastTwo(text!), style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
          ],
        ),
      );
}
