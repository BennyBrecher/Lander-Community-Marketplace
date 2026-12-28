// The sheet that asks once more before something is taken away ("Delete this listing?"). SRS 3.2: pressing delete
// "will ask the user to again confirm", and the student then presses Confirm.
//
// It knows nothing about listings: it takes the words to show and a function that does the work and answers with
// an Outcome. So the services (slice 3) and the chats (slice 4) can use the same sheet. When the work fails, the
// sheet stays open, says why in red, and the button becomes "Try again" (SRS 4.1.1, request feedback).
//
// On a phone the sheet is as tall as what it holds: it ends one bottom margin (24 points) under its last button, on
// every phone, with no empty panel under it ([ConfirmSheet.fittedHeight]). A sheet's height is set as it opens and
// cannot grow afterwards, so a red sentence takes the grey sentence's place and keeps its room: the two buttons stay
// where they were, and nothing is pushed under the sheet's edge.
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
/// [notDone] starts the failure sentence ("Not deleted: LCM did not answer. ..."). [confirmKey] and [cancelKey] are for
/// tests. [asDialog] true opens it as a dashboard's desktop dialog, false as the sheet; left out, it is a dialog
/// exactly when it is opened from inside a dashboard's desktop layout. [quoteLine] and [quoteText] say which thing
/// the question is about, between the question and [message] (a rating's "4 stars, Very good" line and its text), in a
/// quiet tinted box. The sheet is as tall as what it holds, so all of it shows without scrolling and nothing is left
/// empty under the buttons. [safeFirst] (true unless a caller says otherwise) opens the dialog with the keyboard just
/// before [cancelLabel]'s button, so the first Tab lands on the safe choice and Enter keeps the thing ("Keep editing",
/// "Keep it"; 2026-12-17: every confirm dialog, not only "Discard changes?").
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
  bool safeFirst = true,
  GlassScheme? scheme,
  bool danger = true,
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
        safeFirst: safeFirst,
        danger: danger,
      );
  // A dialog when it is asked from inside a dashboard's desktop layout, or when the page that asks says so (a page
  // that stands above its own desktop layout cannot be found inside it).
  final bool? done = asDialog ?? DashDesktop.at(context)
      ? await showDeskDialog<bool>(context, builder: sheet)
      : await showLcmGlassSheet<bool>(
          context: context,
          // The sheet's colours: the page's own unless the caller names some (a meal's sheet over the Bounty Board
          // is the light one, as everywhere else).
          scheme: scheme,
          // As tall as what it holds at this phone's width and text size, whatever the question's length. (It was a
          // fixed 360 points, which left up to 130 points of empty panel under the last button.)
          panelHeight: ConfirmSheet.fittedHeight(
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
    this.safeFirst = true,
    this.danger = true,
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

  /// True opens the dialog with the keyboard just before the cancel button (see [showConfirmSheet]).
  final bool safeFirst;

  /// True (the default) paints the confirm button red: for what loses something (Delete, Cancel trade). False keeps it
  /// the app's blue, for a step that gives or trades ("Give my meal", "Trade").
  final bool danger;

  /// The height of the sheet's panel on a phone: what it holds, part by part as [build] lays it out, at this phone's
  /// width and text size ([SheetMeasure]), ending with the 24-point margin under its last button. Also for a sheet
  /// laid out the same way with words of its own (the Account page's "Sign out of LCM?").
  static double fittedHeight(
    BuildContext context, {
    required String title,
    required String message,
    String? quoteLine,
    String? quoteText,
  }) {
    final SheetMeasure m = SheetMeasure(context);
    final bool quoted = quoteLine != null || quoteText != null;
    final double content = AppSpace.s20 +
        AppSpace.s16 +
        m.text(title, AppType.title3) +
        AppSpace.s8 +
        (quoted ? QuoteBox.heightIn(m, line: quoteLine, text: quoteText) + AppSpace.s8 : 0) +
        m.text(message, AppType.subhead) +
        AppSpace.s24 +
        m.buttons +
        AppSpace.s24;
    return m.fittedHeight(content);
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

  /// The phone sheet's own scroll: a red sentence longer than the grey one it replaces makes the sheet's content a
  /// little taller than the sheet, and the buttons are then brought back into view.
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// After a red sentence showed: scrolls to the buttons if they no longer fit. (In the dialog nothing listens.)
  void _keepButtonsInView() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
      });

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
        setState(() => _problem = failed.confirmSentence(widget.notDone));
        _keepButtonsInView();
      case NotAllowed(:final String reason):
        playHaptic(ref, Haptic.error);
        setState(() {
          _problem = reason;
          _canRetry = false;
        });
        _keepButtonsInView();
      case Invalid(:final Map<String, String> problems):
        playHaptic(ref, Haptic.error);
        setState(() => _problem = problems.values.first);
        _keepButtonsInView();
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
            danger: widget.danger,
            onPressed: _canRetry ? () => unawaited(_confirm()) : null,
            cancelKey: widget.cancelKey,
            cancelLabel: widget.cancelLabel,
            onCancel: () => Navigator.of(context).pop(false),
            cancelFirst: widget.safeFirst,
          ),
        ],
      );
    }
    final Widget message = Text(widget.message, style: AppType.subhead.copyWith(color: AppColors.inkSecondary));
    // Scrolls, so at the largest text sizes (where the sheet stops at its share of the screen) the buttons are still
    // reachable.
    return SingleChildScrollView(
      controller: _scroll,
      // The top 20 points of a sheet hold its drag handle.
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(header: true, child: Text(widget.title, style: AppType.title3)),
          const SizedBox(height: AppSpace.s8),
          ..._quote(),
          if (problem == null)
            message
          else
            // The red sentence in the grey one's place. The grey one is still laid out (not drawn, not read out), so
            // the place is at least as tall as it was and the buttons do not move.
            Stack(
              children: <Widget>[
                Visibility(
                  visible: false,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: message,
                ),
                ErrorLine(problem, key: const Key('confirm-problem')),
              ],
            ),
          const SizedBox(height: AppSpace.s24),
          MainButton(
            key: widget.confirmKey,
            label: confirmWords,
            danger: widget.danger,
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
