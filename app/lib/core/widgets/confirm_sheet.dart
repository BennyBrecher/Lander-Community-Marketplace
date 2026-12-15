// The sheet that asks once more before something is taken away ("Delete this listing?"). SRS 3.2: pressing delete
// "will ask the user to again confirm", and the student then presses Confirm.
//
// It knows nothing about listings: it takes the words to show and a function that does the work and answers with
// an Outcome. So the services (slice 3) and the chats (slice 4) can use the same sheet. When the work fails, the
// sheet stays open, says why in red, and the button becomes "Try again" (SRS 4.1.1, request feedback).
//
// Nothing on it is glass: it sits ON glass (spec 3.4).
//
// Opened from a dashboard's DESKTOP layout (a student's business dashboard, in a laptop's browser) the same question
// is a dialog in the middle of the window instead, drawn with the dashboards' own dialog pieces: the two buttons
// side by side at its foot, Escape or a click outside to keep the thing. The words, the keys and what the buttons
// do are the same.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../demo/outcome.dart';
import '../glass/lcm_glass.dart';
import '../theme/app_tokens.dart';
import 'dashboard/dashboard_desktop_parts.dart';
import 'dashboard/dashboard_layout.dart';
import 'dashboard/dashboard_sheets.dart';
import 'error_line.dart';
import 'haptics.dart';
import 'main_button.dart';
import 'quote_box.dart';
import 'sheet_measure.dart';

/// Opens the sheet. Completes with true once [onConfirm] answered Succeeded (the sheet has closed by then), and with
/// false when the student kept the thing or closed the sheet.
///
/// [notDone] starts the failure sentence ("Not deleted: no connection. ..."). [confirmKey] and [cancelKey] are for
/// tests. [asDialog] true opens it as a dashboard's desktop dialog, false as the sheet; left out, it is a dialog
/// exactly when it is opened from inside a dashboard's desktop layout. [quoteLine] and [quoteText] say which thing
/// the question is about, between the question and [message] (a rating's "4 stars, Very good" line and its text), in a
/// quiet tinted box; the sheet then rests at its content's height, so they show without scrolling and nothing is left
/// empty under the buttons.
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
  bool? asDialog,
  String? quoteLine,
  String? quoteText,
}) async {
  Widget sheet(BuildContext sheetContext) => ConfirmSheet(
        title: title,
        message: message,
        quoteLine: quoteLine,
        quoteText: quoteText,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        notDone: notDone,
        onConfirm: onConfirm,
        confirmKey: confirmKey,
        cancelKey: cancelKey,
      );
  // A dialog when it is asked from inside a dashboard's desktop layout, or when the page that asks says so (a page
  // that stands above its own desktop layout cannot be found inside it).
  final bool? done = asDialog ?? DashDesktop.at(context)
      ? await showDeskDialog<bool>(context, builder: sheet)
      : await showLcmGlassSheet<bool>(
          context: context,
          // Without a quote, a fixed height in points, so the two buttons sit at the same place on every phone. With
          // one, the height of what it holds (the quote may be a line or a paragraph).
          halfHeight: quoteLine == null && quoteText == null
              ? 360
              : ConfirmSheet.restingHeight(
                  context,
                  title: title,
                  message: message,
                  quoteLine: quoteLine,
                  quoteText: quoteText,
                ),
          builder: sheet,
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
    this.quoteLine,
    this.quoteText,
    super.key,
  });

  final String title;
  final String message;

  /// What the question is about, shown under it: a line in bold and the words under it (either may be left out).
  final String? quoteLine;
  final String? quoteText;
  final String confirmLabel;
  final String cancelLabel;
  final String notDone;
  /// Does the work. It may answer at once (the demo's in-memory writes) or later (a request to the server).
  final FutureOr<Outcome> Function() onConfirm;
  final Key? confirmKey;
  final Key? cancelKey;

  /// The height the sheet rests at on a phone when it carries a quote: its content's height ([SheetMeasure]).
  static double restingHeight(
    BuildContext context, {
    required String title,
    required String message,
    String? quoteLine,
    String? quoteText,
  }) {
    final SheetMeasure m = SheetMeasure(context);
    final double content = AppSpace.s20 +
        AppSpace.s16 +
        m.text(title, AppType.title3) +
        AppSpace.s8 +
        QuoteBox.heightIn(m, line: quoteLine, text: quoteText) +
        AppSpace.s8 +
        m.text(message, AppType.subhead) +
        AppSpace.s24 +
        m.buttons +
        AppSpace.s24;
    return m.restingHeight(content);
  }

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

  /// The quoted thing, as the staff's Remove sheet quotes a rating: its line in bold and its words under it, in a
  /// quiet tinted box, then a gap.
  List<Widget> _quote() {
    final String? line = widget.quoteLine;
    final String? text = widget.quoteText;
    if (line == null && text == null) return const <Widget>[];
    return <Widget>[
      QuoteBox(key: const Key('confirm-quote'), line: line, text: text),
      const SizedBox(height: AppSpace.s8),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final String? problem = _problem;
    final String confirmWords = problem != null && _canRetry ? 'Try again' : widget.confirmLabel;
    // In a dashboard's desktop dialog: the same words from the left, and the two buttons at its foot.
    if (DashDesktop.of(context)) {
      return DashSheetBody(
        children: <Widget>[
          Semantics(header: true, child: Text(widget.title, style: AppType.title3)),
          const SizedBox(height: AppSpace.s8),
          ..._quote(),
          Text(widget.message, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
          const SizedBox(height: AppSpace.s16),
          if (problem != null) ...<Widget>[
            ErrorLine(problem, key: const Key('confirm-problem')),
            const SizedBox(height: AppSpace.s12),
          ],
          DashSheetButtons(
            mainKey: widget.confirmKey ?? const Key('confirm-main'),
            label: confirmWords,
            danger: true,
            onPressed: _canRetry ? () => unawaited(_confirm()) : null,
            cancelKey: widget.cancelKey,
            cancelLabel: widget.cancelLabel,
            onCancel: () => Navigator.of(context).pop(false),
          ),
        ],
      );
    }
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
          ..._quote(),
          Text(widget.message, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
          const SizedBox(height: AppSpace.s24),
          if (problem != null) ...<Widget>[
            Center(child: ErrorLine(problem, key: const Key('confirm-problem'), centred: true)),
            const SizedBox(height: AppSpace.s12),
          ],
          MainButton(
            key: widget.confirmKey,
            label: confirmWords,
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
