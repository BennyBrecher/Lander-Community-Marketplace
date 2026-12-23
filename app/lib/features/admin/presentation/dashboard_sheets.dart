// The sheet every dashboard action that needs a second look goes through: stopping the database, closing an
// account, deleting a student or a listing, clearing the demo college.
//
// It always works the same way, top to bottom:
//   1. WHAT WILL HAPPEN, in plain sentences, before anything is pressed. For an action the server tells every
//      developer about by email afterwards (a delete, a role change, closing an account, stopping the database,
//      emptying the test-data college, resetting the all-time chart), the last of them says so.
//   2. For a delete, WHAT WOULD BE REMOVED: the server runs the delete, counts, and undoes it (a "preview"), and the
//      sheet lists the counts ("3 listings, 2 conversations and 14 messages").
//   3. For the dangerous ones, a box to TYPE A CONFIRMATION in (the database server's name, the student's username,
//      the listing's title, the words "clear test data"). The button stays grey until what is typed matches. The
//      server checks the same words again.
//   4. The button. A refusal is shown in the server's own sentence and the sheet stays open; when the server asks
//      for a fresh sign-in, the sheet offers "Sign in again".
//   5. After a delete, WHAT WAS REMOVED, and the server's note when something needs a follow-up.
//
// THE KEYBOARD. A glass sheet stays where it is when the keyboard comes up, so the keyboard covers its lower part.
// Every dashboard sheet therefore scrolls ([DashSheetBody]) with that much extra room at its end, and a box being
// typed in asks for its button to stay in view above the keyboard with it ([DashTextBox.clearBelow]).
//
// Nothing on it is glass: it sits ON glass (spec 3.4).
//
// ON THE DESKTOP LAYOUT the same content opens as a DIALOG in the middle of the window instead of a sheet from the
// bottom edge ([showDashSheet] chooses): the same words, the same keys, the same rules. What a mouse and a keyboard
// add: the box to type in has the keyboard at once, Enter presses the main button when it is not grey, Escape (or a
// click outside) cancels, and the two buttons sit side by side at the dialog's foot ([DashSheetButtons]).
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart' show LogicalKeyboardKey, TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_info.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../data/admin_api.dart';
import '../data/admin_models.dart';
import '../data/admin_words.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/dashboard/dashboard_sheets.dart';
import 'dashboard_parts.dart';

/// The words a typed confirmation's box shows while it is empty. Not the words to type: a box that already shows
/// them looks filled in.
const String dashTypeHere = 'Type it here';

/// What a sheet keeps in view under a box being typed in, besides the keyboard: the gap, the button, "Cancel", and
/// the sheet's bottom padding.
const double _buttonAndCancel = AppSpace.s16 + 56 + AppSpace.s8 + AppMetrics.minTapTarget + AppSpace.s24;

/// How tall a sheet with these words rests, in points: just tall enough for its words, its button and "Cancel",
/// with room for one sentence above the button should the server refuse. Never more than [dashSheetTall] of the
/// screen (the sheet scrolls, and can be pulled up, when it needs more).
///
/// [typed] is true for a sheet with a typed confirmation, [preview] for one that shows what a delete would remove.
/// On a phone such a sheet rests at [dashSheetTall], so its box and button have room above the on-screen keyboard;
/// on a laptop there is no such keyboard, and the sheet is only as tall as what is on it.
double dashSheetHeightFor(
  BuildContext context, {
  required String title,
  required List<String> lines,
  bool permanent = false,
  bool typed = false,
  bool preview = false,
}) {
  final Size screen = MediaQuery.sizeOf(context);
  final bool onScreenKeyboard =
      defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android;
  if (onScreenKeyboard && (typed || preview)) return screen.height * dashSheetTall;
  final TextScaler scaler = MediaQuery.textScalerOf(context);
  final TextStyle base = DefaultTextStyle.of(context).style;
  final double width = math.min(screen.width - 2 * AppSpace.s8, dashSheetMaxOuterWidth) - 2 * AppSpace.s24;
  double heightOf(String words, TextStyle style) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: words, style: base.merge(style)),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout(maxWidth: width);
    final double height = painter.height;
    painter.dispose();
    return height;
  }

  double height = AppSpace.s20 + AppSpace.s16 + heightOf(title, AppType.title3) + AppSpace.s8;
  for (final String line in lines) {
    height += heightOf(line, AppType.subhead) + AppSpace.s8;
  }
  if (permanent) height += heightOf(permanentWords, AppType.subheadStrong) + AppSpace.s8;
  // A preview of up to three lines; the label, the words to type and the box.
  if (preview) height += 3 * scaler.scale(AppType.subhead.fontSize!) * AppType.subhead.height! + AppSpace.s12;
  if (typed) height += 3 * AppSpace.s8 + 2 * scaler.scale(AppType.subhead.fontSize!) * AppType.subhead.height! + 56;
  // One refusal of two lines, and the gap under it.
  height += 2 * scaler.scale(AppType.footnote.fontSize!) * AppType.footnote.height! + AppSpace.s12;
  height += _buttonAndCancel + MediaQuery.paddingOf(context).bottom;
  return math.min(height, screen.height * dashSheetTall);
}

/// The sentence every permanent action's sheet carries.
const String permanentWords = 'This is permanent. It cannot be undone.';

/// The sentence the sheet of an action carries when the server emails every developer once it is done, so nobody
/// on the team learns of it by surprise.
const String developersEmailedWords = 'Every developer gets an email about this.';

/// Turns the answer of a call that only changes something (null = it worked) into the kind the sheet expects.
AdminAnswer<bool> answerOf(AdminProblem? problem) =>
    problem == null ? const AdminGot<bool>(true) : AdminRefused<bool>(problem);

/// Opens the sheet. Completes with what [onConfirm] fetched once it worked (the sheet has closed by then), or null
/// when it was closed without doing anything.
///
/// [lines] say what will happen. [typeThis] is the exact text that must be typed, when the action needs a typed
/// confirmation, and [typeWhat] names it ("the student's username"). [preview] fetches what a delete would remove.
/// [doneLines] turns the result into the sentences shown afterwards; without it the sheet closes at once.
/// [permanent] adds the sentence that it cannot be undone; [danger] (or [permanent]) paints the button red.
/// [cancelLabel] words "Cancel" another way ("Keep it").
/// [emailsDevelopers] adds [developersEmailedWords] after [lines]. [keyPrefix] starts every key on the sheet, for
/// tests.
Future<T?> showDashActionSheet<T extends Object>(
  BuildContext context, {
  required String title,
  required List<String> lines,
  required String confirmLabel,
  required Future<AdminAnswer<T>> Function(String typed) onConfirm,
  required String keyPrefix,
  String? typeThis,
  String? typeWhat,
  bool typeIgnoresCase = false,
  Future<AdminAnswer<PurgeReport>> Function()? preview,
  String previewLead = 'This would remove',
  List<String> Function(T result)? doneLines,
  bool permanent = false,
  bool danger = false,
  bool emailsDevelopers = false,
  String cancelLabel = 'Cancel',
}) => showDashSheet<T>(
  context,
  // As tall as its words need, so a two-sentence question is not a nearly empty sheet over the whole page; tall on a
  // phone when there is something to type, for the keyboard.
  height: dashSheetHeightFor(
    context,
    title: title,
    lines: <String>[...lines, if (emailsDevelopers) developersEmailedWords],
    permanent: permanent,
    typed: typeThis != null,
    preview: preview != null,
  ),
  builder: (BuildContext sheetContext) => _ActionSheet<T>(
    title: title,
    lines: <String>[...lines, if (emailsDevelopers) developersEmailedWords],
    confirmLabel: confirmLabel,
    onConfirm: onConfirm,
    keyPrefix: keyPrefix,
    typeThis: typeThis,
    typeWhat: typeWhat,
    typeIgnoresCase: typeIgnoresCase,
    preview: preview,
    previewLead: previewLead,
    doneLines: doneLines,
    permanent: permanent,
    danger: danger || permanent,
    cancelLabel: cancelLabel,
  ),
);

class _ActionSheet<T extends Object> extends ConsumerStatefulWidget {
  const _ActionSheet({
    required this.title,
    required this.lines,
    required this.confirmLabel,
    required this.onConfirm,
    required this.keyPrefix,
    required this.typeThis,
    required this.typeWhat,
    required this.typeIgnoresCase,
    required this.preview,
    required this.previewLead,
    required this.doneLines,
    required this.permanent,
    required this.danger,
    required this.cancelLabel,
  });

  final String title;
  final List<String> lines;
  final String confirmLabel;
  final Future<AdminAnswer<T>> Function(String typed) onConfirm;
  final String keyPrefix;
  final String? typeThis;
  final String? typeWhat;
  final bool typeIgnoresCase;
  final Future<AdminAnswer<PurgeReport>> Function()? preview;
  final String previewLead;
  final List<String> Function(T result)? doneLines;

  /// True adds "This is permanent. It cannot be undone."
  final bool permanent;

  /// True paints the button red: the action takes something away, even if it can be put back.
  final bool danger;

  /// The words of "Cancel", for a sheet that says it its own way ("Keep it").
  final String cancelLabel;

  @override
  ConsumerState<_ActionSheet<T>> createState() => _ActionSheetState<T>();
}

class _ActionSheetState<T extends Object> extends ConsumerState<_ActionSheet<T>> {
  final TextEditingController _typed = TextEditingController();

  /// The preview's answer; null while it is on its way (or when the action has none).
  AdminAnswer<PurgeReport>? _preview;

  /// The refusal of the last try, or null.
  AdminProblem? _problem;

  /// True between pressing the button and the answer, so a second press does not send the request twice.
  bool _waiting = false;

  /// Set once the action worked and there is something to say about it: the sheet then shows that, and Done.
  T? _result;

  /// True after "Sign in again" in the demo build, where no page is left: the sheet says to press the button again.
  bool _signedInAgain = false;

  /// Where the keyboard is while it is on no button and in no box of a desktop dialog, so Enter still reaches the
  /// dialog. A phone's sheet never uses it.
  final FocusNode _dialogFocus = FocusNode(skipTraversal: true);

  @override
  void initState() {
    super.initState();
    if (widget.preview != null) unawaited(_loadPreview());
  }

  @override
  void dispose() {
    _typed.dispose();
    _dialogFocus.dispose();
    super.dispose();
  }

  Future<void> _loadPreview() async {
    setState(() => _preview = null);
    final AdminAnswer<PurgeReport> answer = await widget.preview!();
    if (mounted) setState(() => _preview = answer);
  }

  bool get _typedMatches {
    final String? wanted = widget.typeThis;
    if (wanted == null) return true;
    final String typed = _typed.text.trim();
    return widget.typeIgnoresCase ? typed.toLowerCase() == wanted.toLowerCase() : typed == wanted;
  }

  /// The button works once what must be typed is typed, the preview (if any) has been seen, and the server has not
  /// said "you may not do this at all".
  bool get _canPress =>
      !_waiting &&
      _typedMatches &&
      (widget.preview == null || _preview is AdminGot<PurgeReport>) &&
      _problem?.kind != AdminProblemKind.notAllowed;

  Future<void> _confirm() async {
    if (!_canPress) return;
    setState(() {
      _waiting = true;
      _signedInAgain = false;
    });
    final AdminAnswer<T> answer = await widget.onConfirm(_typed.text.trim());
    if (!mounted) return;
    switch (answer) {
      case AdminGot<T>(:final T value):
        playHaptic(ref, Haptic.success);
        if (widget.doneLines == null) {
          Navigator.of(context).pop(value);
        } else {
          setState(() {
            _waiting = false;
            _problem = null;
            _result = value;
          });
          // The box that had the keyboard is gone with the question: hand the keyboard back to the dialog, so
          // Enter presses "Done".
          if (DashDesktop.at(context)) _dialogFocus.requestFocus();
        }
      case AdminRefused<T>(:final AdminProblem problem):
        playHaptic(ref, Haptic.error);
        setState(() {
          _waiting = false;
          _problem = problem;
        });
    }
  }

  Future<void> _signInAgain() async {
    await signInAgain(ref);
    // In the server build the browser has left for the sign-in page by now. In the demo build nothing left: the
    // stand-in now counts the sign-in as fresh, and the button can be pressed again.
    if (mounted) {
      setState(() {
        _problem = null;
        _signedInAgain = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final T? result = _result;
    final bool desktop = DashDesktop.of(context);
    final Widget body = DashSheetBody(children: result == null ? _asking(desktop) : _done(result));
    if (!desktop) return body;
    // In a desktop dialog Enter presses the main button, whichever it is right now. (A button the keyboard is ON
    // answers Enter itself, so Enter on "Cancel" still cancels.)
    void onEnter() {
      if (result != null) {
        Navigator.of(context).pop(result);
      } else if (_problem?.kind == AdminProblemKind.signInAgain) {
        unawaited(_signInAgain());
      } else {
        unawaited(_confirm());
      }
    }

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.enter): onEnter,
        const SingleActivator(LogicalKeyboardKey.numpadEnter): onEnter,
      },
      // With a box to type in, the box takes the keyboard; with none, the dialog itself does.
      child: Focus(focusNode: _dialogFocus, autofocus: widget.typeThis == null, child: body),
    );
  }

  List<Widget> _asking(bool desktop) {
    final String p = widget.keyPrefix;
    final AdminProblem? problem = _problem;
    final bool wrongTyping = problem?.kind == AdminProblemKind.invalid && problem?.field == confirmField;
    final String? typeThis = widget.typeThis;
    final bool mustSignIn = problem?.kind == AdminProblemKind.signInAgain;
    final String confirmWords = _waiting
        ? 'Working…'
        : (problem != null && problem.canRetry ? 'Try again' : widget.confirmLabel);
    return <Widget>[
      Semantics(
        header: true,
        child: Text(widget.title, key: Key('$p-title'), style: AppType.title3),
      ),
      const SizedBox(height: AppSpace.s8),
      for (final String line in widget.lines)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.s8),
          child: Text(line, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
        ),
      if (widget.permanent)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.s8),
          child: Text(
            permanentWords,
            key: Key('$p-permanent'),
            style: AppType.subheadStrong.copyWith(color: AppColors.danger),
          ),
        ),
      if (widget.preview != null) ..._previewPart(p),
      if (typeThis != null) ...<Widget>[
        const SizedBox(height: AppSpace.s8),
        FormFieldLabel('Type ${widget.typeWhat ?? 'this'} to confirm', required: true),
        // The words to type, shown so they can be read off (and selected, in a browser).
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.s8),
          child: Text(typeThis, key: Key('$p-type-this'), style: AppType.subheadStrong),
        ),
        DashTextBox(
          key: Key('$p-typed'),
          controller: _typed,
          placeholder: dashTypeHere,
          error: wrongTyping,
          action: TextInputAction.done,
          // The button and "Cancel" stay in view above the keyboard while the words are typed.
          clearBelow: _buttonAndCancel,
          // In a desktop dialog the box has the keyboard from the start, and Enter in it presses the button (which
          // does nothing while it is grey). A phone's "done" key only puts the keyboard away, as before.
          deskAutofocus: true,
          onSubmitted: desktop ? (_) => unawaited(_confirm()) : null,
          onChanged: (_) => setState(() {
            // A fresh try at the words clears the sentence about the last one.
            if (wrongTyping) _problem = null;
          }),
        ),
      ],
      const SizedBox(height: AppSpace.s16),
      if (_signedInAgain)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.s12),
          child: Text(
            appIsDemo
                ? 'Demo build: that counts as signing in again. Press the button once more.'
                : 'Signed in again. Press the button once more.',
            key: Key('$p-signed-in-again'),
            textAlign: desktop ? TextAlign.start : TextAlign.center,
            style: AppType.footnote,
          ),
        ),
      if (problem != null) ...<Widget>[
        // A phone centres the sentence over its full-width button; a dialog's words all start at the left.
        if (desktop)
          ErrorLine(problem.sentence, key: Key('$p-problem'))
        else
          Center(child: ErrorLine(problem.sentence, key: Key('$p-problem'), centred: true)),
        const SizedBox(height: AppSpace.s12),
      ],
      if (mustSignIn && !desktop) ...<Widget>[
        MainButton(key: Key('$p-sign-in-again'), label: 'Sign in again', onPressed: () => unawaited(_signInAgain())),
        const SizedBox(height: AppSpace.s8),
      ],
      if (mustSignIn) ...<Widget>[
        Text(
          appIsDemo
              ? 'In the real app this signs you out and opens the sign-in page, then brings you back to this page.'
              : 'This signs you out and opens the sign-in page. After you sign in you come back to this page, and can '
                    'do this again.',
          textAlign: desktop ? TextAlign.start : TextAlign.center,
          style: AppType.footnote,
        ),
        if (desktop) const SizedBox(height: AppSpace.s8),
      ],
      if (desktop)
        // The dialog's foot: "Cancel" and the one main button, side by side at the right.
        DashSheetButtons(
          mainKey: Key(mustSignIn ? '$p-sign-in-again' : '$p-confirm'),
          label: mustSignIn ? 'Sign in again' : confirmWords,
          danger: widget.danger && !mustSignIn,
          onPressed: mustSignIn ? () => unawaited(_signInAgain()) : (_canPress ? () => unawaited(_confirm()) : null),
          cancelKey: Key('$p-cancel'),
          cancelLabel: widget.cancelLabel,
          onCancel: () => Navigator.of(context).pop(),
        )
      else ...<Widget>[
        if (!mustSignIn)
          MainButton(
            key: Key('$p-confirm'),
            label: confirmWords,
            danger: widget.danger,
            onPressed: _canPress ? () => unawaited(_confirm()) : null,
          ),
        const SizedBox(height: AppSpace.s8),
        DashSheetLink(key: Key('$p-cancel'), label: widget.cancelLabel, onTap: () => Navigator.of(context).pop()),
      ],
    ];
  }

  List<Widget> _previewPart(String p) {
    final AdminAnswer<PurgeReport>? preview = _preview;
    return <Widget>[
      const SizedBox(height: AppSpace.s4),
      switch (preview) {
        null => DashLoading(key: Key('$p-preview-loading'), words: 'Counting what this would remove…'),
        AdminGot<PurgeReport>(:final PurgeReport value) => Text(
          '${widget.previewLead} ${purgeWords(value.counts)}.',
          key: Key('$p-preview'),
          style: AppType.subheadStrong,
        ),
        AdminRefused<PurgeReport>(:final AdminProblem problem) => DashProblem(
          problem,
          keyPrefix: '$p-preview',
          onRetry: () => unawaited(_loadPreview()),
        ),
      },
      const SizedBox(height: AppSpace.s8),
    ];
  }

  List<Widget> _done(T result) {
    final String p = widget.keyPrefix;
    return <Widget>[
      Semantics(
        header: true,
        child: Text('Done', key: Key('$p-done-title'), style: AppType.title3),
      ),
      const SizedBox(height: AppSpace.s8),
      for (final String line in widget.doneLines!(result))
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.s8),
          child: Text(line, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
        ),
      const SizedBox(height: AppSpace.s16),
      DashSheetButtons(mainKey: Key('$p-done'), label: 'Done', onPressed: () => Navigator.of(context).pop(result)),
    ];
  }
}

/// The sentences shown after a delete: what went, whether the sign-in went too, and the server's note if it left
/// one.
List<String> purgeDoneLines(PurgeReport report) => <String>[
  'Removed ${purgeWords(report.counts)}.',
  if (report.loginRemoved == true) 'Their sign-in was removed too.',
  if (report.loginRemoved == false && report.note == null) 'Their sign-in was not removed.',
  ?report.note,
];

/// One field of a small form sheet: its label, its box, and the server's sentence under it when it was refused.
class DashFormField extends StatelessWidget {
  const DashFormField({
    required this.label,
    required this.controller,
    required this.placeholder,
    required this.fieldKey,
    this.problem,
    this.helper,
    this.onChanged,
    this.onSubmitted,
    this.deskAutofocus = false,
    this.clearBelow = AppSpace.s20,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final String placeholder;
  final Key fieldKey;

  /// What Enter in the box does (a desktop dialog sends its form), and whether the box has the keyboard as soon as
  /// a desktop dialog opens. See [DashTextBox].
  final ValueChanged<String>? onSubmitted;
  final bool deskAutofocus;

  /// What must stay in view under the box while it is typed in (see [DashTextBox.clearBelow]).
  final double clearBelow;

  /// The sentence under the box, or null.
  final String? problem;

  /// A quiet line under the box saying what belongs in it.
  final String? helper;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.s16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FormFieldLabel(label, required: true),
        DashTextBox(
          key: fieldKey,
          controller: controller,
          placeholder: placeholder,
          // Announced by its label, not by its grey example (2026-12-20).
          semanticsLabel: label,
          error: problem != null,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          deskAutofocus: deskAutofocus,
          clearBelow: clearBelow,
        ),
        if (problem != null) ...<Widget>[const SizedBox(height: AppSpace.s8), ErrorLine(problem!)],
        if (helper != null && problem == null) ...<Widget>[
          const SizedBox(height: AppSpace.s4),
          Text(helper!, style: AppType.footnote),
        ],
      ],
    ),
  );
}
