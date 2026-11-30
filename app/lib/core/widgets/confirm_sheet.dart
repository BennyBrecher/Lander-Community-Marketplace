// The sheet that asks once more before something is taken away ("Delete this listing?"). SRS 3.2: pressing delete
// "will ask the user to again confirm", and the student then presses Confirm.
//
// It knows nothing about listings: it takes the words to show and a function that does the work and answers with
// an Outcome. So the services (slice 3) and the chats (slice 4) can use the same sheet. When the work fails, the
// sheet stays open, says why in red, and the button becomes "Try again" (SRS 4.1.1, request feedback).
//
// Nothing on it is glass: it sits ON glass (spec 3.4).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../demo/outcome.dart';
import '../glass/lcm_glass.dart';
import '../theme/app_tokens.dart';
import 'error_line.dart';
import 'haptics.dart';
import 'main_button.dart';

/// Opens the sheet. Completes with true once [onConfirm] answered Succeeded (the sheet has closed by then), and with
/// false when the student kept the thing or closed the sheet.
///
/// [notDone] starts the failure sentence ("Not deleted: no connection. ..."). [confirmKey] and [cancelKey] are for
/// tests.
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  required String notDone,
  required FutureOr<Outcome> Function() onConfirm,
  Key? confirmKey,
  Key? cancelKey,
}) async {
  final bool? done = await showLcmGlassSheet<bool>(
    context: context,
    // A fixed height in points, so the two buttons sit at the same place on every phone.
    halfHeight: 360,
    builder: (BuildContext sheetContext) => ConfirmSheet(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      notDone: notDone,
      onConfirm: onConfirm,
      confirmKey: confirmKey,
      cancelKey: cancelKey,
    ),
  );
  return done ?? false;
}

class ConfirmSheet extends ConsumerStatefulWidget {
  const ConfirmSheet({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.notDone,
    required this.onConfirm,
    this.confirmKey,
    this.cancelKey,
    super.key,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final String notDone;
  /// Does the work. It may answer at once (the demo's in-memory writes) or later (a request to the server).
  final FutureOr<Outcome> Function() onConfirm;
  final Key? confirmKey;
  final Key? cancelKey;

  @override
  ConsumerState<ConfirmSheet> createState() => _ConfirmSheetState();
}

class _ConfirmSheetState extends ConsumerState<ConfirmSheet> {
  /// The red sentence after a failed try, or null.
  String? _problem;

  /// False once LCM said the student may not do this at all: trying again would only fail the same way.
  bool _canRetry = true;

  /// True between pressing Confirm and the answer, so a second press does not send the request twice.
  bool _waiting = false;

  Future<void> _confirm() async {
    if (_waiting) return;
    final FutureOr<Outcome> answer = widget.onConfirm();
    final Outcome outcome;
    if (answer is Outcome) {
      outcome = answer;
    } else {
      _waiting = true;
      outcome = await answer;
      _waiting = false;
      if (!mounted) return;
    }
    switch (outcome) {
      case Succeeded():
        playHaptic(ref, Haptic.success);
        Navigator.of(context).pop(true);
      case final Failed failed:
        playHaptic(ref, Haptic.error);
        setState(() => _problem = failed.sentence(widget.notDone));
      case NotAllowed(:final String reason):
        playHaptic(ref, Haptic.error);
        setState(() {
          _problem = reason;
          _canRetry = false;
        });
      case Invalid(:final Map<String, String> problems):
        playHaptic(ref, Haptic.error);
        setState(() => _problem = problems.values.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? problem = _problem;
    // Scrolls, so at large text sizes the buttons are still reachable inside the sheet's fixed height.
    return SingleChildScrollView(
      // The top 20 points of a sheet hold its drag handle.
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(header: true, child: Text(widget.title, style: AppType.title3)),
          const SizedBox(height: AppSpace.s8),
          Text(widget.message, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
          const SizedBox(height: AppSpace.s24),
          if (problem != null) ...<Widget>[
            Center(child: ErrorLine(problem, key: const Key('confirm-problem'), centred: true)),
            const SizedBox(height: AppSpace.s12),
          ],
          MainButton(
            key: widget.confirmKey,
            label: problem != null && _canRetry ? 'Try again' : widget.confirmLabel,
            danger: true,
            onPressed: _canRetry ? _confirm : null,
          ),
          const SizedBox(height: AppSpace.s8),
          Semantics(
            button: true,
            label: widget.cancelLabel,
            excludeSemantics: true,
            child: GestureDetector(
              key: widget.cancelKey,
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).pop(false),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                child: Center(
                  child: Text(
                    widget.cancelLabel,
                    style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
