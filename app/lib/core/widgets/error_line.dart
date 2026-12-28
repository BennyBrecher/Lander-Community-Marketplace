// The line that says what went wrong: an error icon AND a sentence in red, never colour alone (spec 7). It sits
// under a field that was rejected ("Give the item a name."), or above a button whose request failed ("Not posted:
// LCM did not answer. Your entries are kept. Try again."). SRS 4.1.1: form feedback and request feedback.
//
// VoiceOver reads it out as soon as it appears (a "live region"). The login screen and the wizard use it too,
// through GateError (features/auth/presentation/gate_parts.dart).
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

class ErrorLine extends StatelessWidget {
  const ErrorLine(this.message, {this.centred = false, super.key});

  final String message;

  /// True centres the line (above a button at the bottom of a page or sheet); false starts it at the left (under a
  /// field).
  final bool centred;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: centred ? MainAxisSize.min : MainAxisSize.max,
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(AppIcons.error, size: AppSpace.s16, color: AppColors.danger),
        ),
        const SizedBox(width: AppSpace.s4 + AppSpace.s2),
        Flexible(
          fit: centred ? FlexFit.loose : FlexFit.tight,
          child: Semantics(
            liveRegion: true,
            child: Text(
              message,
              textAlign: centred ? TextAlign.center : TextAlign.start,
              style: AppType.footnote.copyWith(color: AppColors.danger),
            ),
          ),
        ),
      ],
    );
  }
}
