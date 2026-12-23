// The message sheet: a panel that slides up with a box to write to someone. Listings use it for "Message seller";
// the services corkboard uses it for "Message" on a business flyer. Spec 4.6, changed by the SRS on 2026-10-25
// (slice 4).
//
// It takes PLAIN VALUES (who the message is to, one line saying what it is about, a demo note) and a function that
// sends. That is on purpose: because it knows nothing about listings, businesses or chats, every feature can use it
// and none has to import another (AGENTS.md rule 7, "two kinds of data, never mixed").
//
// Since slice 4 Send really sends, in the phone's memory (features/messages/presentation/message_someone.dart wires
// it to the Chat Archives). The sheet follows the SRS's message rules: the button says "Sending…" until LCM answers
// and the sheet never says "sent" before that (SRS 4.4, Message exchange); a failure keeps the words in the box,
// says why in red and turns the button into "Try again" (SRS 4.1.3, Message status; 4.4, Connection failure); success
// says where the message is and offers "Open chat".
//
// In a laptop-width window it is a dialog in the middle of the window (the dashboards' dialog): as tall as what it
// holds, "Cancel" and Send side by side at its foot, each as wide as its words. The words, the keys and what the
// buttons do are the same.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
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
import 'sheet_measure.dart';

/// Opens the message sheet. [to] is who it is for ("Dov Brenner"); [about] is one line of context ("Item · 24-inch
/// Dell monitor"); [note] is the quiet demo line above the button ("Demo: Dov Brenner is a simulated student ...").
/// [onSend] sends the words and answers once LCM accepted or refused them; a [Succeeded] carries the conversation's
/// id, which [onOpenChat] opens. [heading] replaces "Message Dov Brenner" and [sentTitle] "Message sent" (a Looking
/// For claim says "Claim Bounty" and "Claim sent", slice 5). [initialText] is already in the box when the sheet
/// opens, for the student to change or send as it is (a seller answering a Looking For request starts with a line
/// that names their listing).
Future<void> showMessageSheet(
  BuildContext context, {
  required String to,
  required String about,
  required String note,
  required Future<Outcome> Function(String text) onSend,
  ValueChanged<String>? onOpenChat,
  String? heading,
  String sentTitle = 'Message sent',
  String initialText = '',
}) {
  Widget sheet(BuildContext sheetContext, {ValueChanged<Succeeded>? onSent}) => MessageSheet(
        to: to,
        about: about,
        note: note,
        onSend: onSend,
        heading: heading,
        sentTitle: sentTitle,
        initialText: initialText,
        onSent: onSent,
        onOpenChat: onOpenChat == null
            ? null
            : (String id) {
                // Close the sheet first, then open the chat from the page underneath.
                Navigator.of(sheetContext).maybePop();
                onOpenChat(id);
              },
      );
  // In a laptop-width window: a dialog in the middle of it.
  if (isDesktopWidth(context)) return showDeskDialog<void>(context, builder: (BuildContext c) => sheet(c));
  return _showOnPhone(context, sheet: sheet, to: to, sentTitle: sentTitle, onOpenChat: onOpenChat);
}

/// The phone's two steps: the sheet to write in, then, once LCM accepted the message, a sheet as tall as the tick,
/// its two lines and its buttons. (The sheet to write in is tall enough for the box above the keyboard; the answer
/// shown in it floated in about 600 points of panel.)
Future<void> _showOnPhone(
  BuildContext context, {
  required Widget Function(BuildContext sheetContext, {ValueChanged<Succeeded>? onSent}) sheet,
  required String to,
  required String sentTitle,
  required ValueChanged<String>? onOpenChat,
}) async {
  final Succeeded? sent = await showLcmGlassSheet<Succeeded>(
    context: context,
    // Tall enough that the box and the Send button sit above the keyboard (which takes the bottom 344 points
    // of the reference phone), and no taller.
    halfHeight: 0.72,
    builder: (BuildContext sheetContext) =>
        sheet(sheetContext, onSent: (Succeeded outcome) => Navigator.of(sheetContext).pop(outcome)),
  );
  if (sent == null || !context.mounted) return;
  final String? id = sent.id;
  final bool canOpen = onOpenChat != null && id != null;
  final String message = MessageSheet.sentWords(to);
  await showLcmGlassSheet<void>(
    context: context,
    panelHeight: SheetConfirmation.fittedHeight(context, title: sentTitle, message: message, withAction: canOpen),
    builder: (BuildContext sheetContext) => Padding(
      padding: MessageSheet.phoneMargin,
      child: SheetConfirmation(
        title: sentTitle,
        message: message,
        onDone: () => Navigator.of(sheetContext).maybePop(),
        actionLabel: canOpen ? 'Open chat' : null,
        onAction: canOpen
            ? () {
                // Close the sheet first, then open the chat from the page underneath.
                Navigator.of(sheetContext).maybePop();
                onOpenChat(id);
              }
            : null,
      ),
    ),
  );
}

class MessageSheet extends ConsumerStatefulWidget {
  const MessageSheet({
    required this.to,
    required this.about,
    required this.note,
    required this.onSend,
    this.onOpenChat,
    this.heading,
    this.sentTitle = 'Message sent',
    this.initialText = '',
    this.onSent,
    super.key,
  });

  /// The sheet's margin on a phone; the top 20 points of a sheet hold its drag handle.
  static const EdgeInsets phoneMargin = EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s32, AppSpace.s24, AppSpace.s24);

  /// The sentence under "Message sent".
  static String sentWords(String to) => 'It is in your Chat Archives, and $to has been told.';

  final String to;
  final String about;
  final String note;
  final Future<Outcome> Function(String text) onSend;
  final ValueChanged<String>? onOpenChat;

  /// The sheet's title; "Message [to]" when left out.
  final String? heading;

  /// The title once LCM accepted the message.
  final String sentTitle;

  /// The words already in the box when the sheet opens (empty: the box starts empty). The student may change them.
  final String initialText;

  /// Called once LCM accepted the message, in place of showing the answer in this sheet (the phone shows it in a
  /// sheet of its own, as tall as it).
  final ValueChanged<Succeeded>? onSent;

  @override
  ConsumerState<MessageSheet> createState() => _MessageSheetState();
}

class _MessageSheetState extends ConsumerState<MessageSheet> {
  // The box starts with the words handed in, the cursor after the last of them.
  late final TextEditingController _text = TextEditingController(text: widget.initialText);
  final FocusNode _focus = FocusNode();

  /// True from pressing Send until LCM answers.
  bool _sending = false;

  /// The answer to the last press, once there is one.
  Outcome? _outcome;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final String message = _text.text.trim();
    if (message.isEmpty || _sending) return;
    setState(() => _sending = true);
    final Outcome outcome = await widget.onSend(message);
    if (!mounted) return;
    playHaptic(ref, outcome.succeeded ? Haptic.success : Haptic.error);
    if (outcome.succeeded) _focus.unfocus();
    final ValueChanged<Succeeded>? sent = widget.onSent;
    if (outcome is Succeeded && sent != null) return sent(outcome);
    // The words stay in the box unless it worked (SRS 4.4: unsent text is kept for the retry).
    setState(() {
      _sending = false;
      _outcome = outcome;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Outcome? outcome = _outcome;
    // True in the laptop's dialog: no drag handle to stay clear of, as tall as its content, buttons for a mouse.
    final bool dialog = DashDesktop.of(context);
    final EdgeInsets margin = dialog ? const EdgeInsets.all(AppDesk.dialogPadding) : MessageSheet.phoneMargin;
    if (outcome is Succeeded) {
      final ValueChanged<String>? open = widget.onOpenChat;
      final String? id = outcome.id;
      return Padding(
        padding: margin,
        child: SheetConfirmation(
          title: widget.sentTitle,
          message: MessageSheet.sentWords(widget.to),
          onDone: () => Navigator.of(context).maybePop(),
          actionLabel: open == null || id == null ? null : 'Open chat',
          onAction: open == null || id == null ? null : () => open(id),
        ),
      );
    }

    // What went wrong last time, in words, and whether pressing again makes sense.
    final (String? problem, bool canRetry) = switch (outcome) {
      final Failed failed => (failed.sentence('Not sent'), true),
      Invalid(:final Map<String, String> problems) => (problems.values.first, true),
      NotAllowed(:final String reason) => (reason, false),
      Succeeded() || null => (null, true),
    };
    final bool empty = _text.text.trim().isEmpty;
    final String sendLabel = _sending
        ? 'Sending…'
        : outcome is Failed
            ? 'Try again'
            : 'Send';
    final VoidCallback? send = empty || _sending || !canRetry ? null : () => unawaited(_send());

    // The box, the line under it and Send: what stays in view together above the keyboard.
    final List<Widget> foot = <Widget>[
      // A solid white box with an outline: typing never happens on glass.
      Container(
        height: AppCards.messageBox,
        decoration: const ShapeDecoration(
          color: AppColors.surface,
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppRadius.field)),
            side: BorderSide(color: AppColors.fieldBorder),
          ),
        ),
        child: CupertinoTextField(
          key: const Key('message-box'),
          controller: _text,
          focusNode: _focus,
          autofocus: true,
          readOnly: _sending,
          onChanged: (_) => setState(() {}),
          placeholder: 'Write your message',
          placeholderStyle: AppType.body.copyWith(color: AppColors.inkTertiary),
          style: AppType.body,
          cursorColor: AppColors.brandBlue,
          maxLines: null,
          expands: true,
          textAlignVertical: TextAlignVertical.top,
          textCapitalization: TextCapitalization.sentences,
          padding: const EdgeInsets.all(AppSpace.s12),
          // No box of its own: the white box around it is the box.
          decoration: null,
        ),
      ),
      const SizedBox(height: AppSpace.s12),
      if (problem != null)
        Center(child: ErrorLine(problem, key: const Key('message-problem'), centred: true))
      else
        Text(widget.note, key: const Key('message-note'), style: AppType.footnoteStrong),
      const SizedBox(height: AppSpace.s12),
      if (dialog)
        SheetDialogButtons(
          mainKey: const Key('message-send'),
          label: sendLabel,
          onPressed: send,
          cancelKey: const Key('message-cancel'),
          onCancel: () => Navigator.of(context).maybePop(),
        )
      else
        MainButton(key: const Key('message-send'), label: sendLabel, onPressed: send),
    ];
    final List<Widget> head = <Widget>[
      Semantics(
        header: true,
        child: Text(widget.heading ?? 'Message ${widget.to}', style: AppType.title3),
      ),
      const SizedBox(height: AppSpace.s4),
      Text(widget.about, key: const Key('message-about'), style: AppType.footnote),
      const SizedBox(height: AppSpace.s16),
    ];
    if (dialog) {
      return Padding(
        padding: margin,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[...head, ...foot],
        ),
      );
    }
    // On a phone it scrolls, so on a short screen the keyboard never covers Send: with the keyboard up the box, the
    // line under it and Send are brought above it together ([DashKeepInView]), the title a scroll away. Scrolled, the
    // words are cut off under the drag handle (the top 20 points), as a dashboard sheet's are.
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s20),
      child: SingleChildScrollView(
        padding: margin.copyWith(
          top: margin.top - AppSpace.s20,
          bottom: margin.bottom + dashSheetKeyboard(context, ref),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ...head,
            DashKeepInView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: foot,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The foot of a sheet shown as a laptop's dialog: "Cancel" (when there is one) and the one main button, side by
/// side at the right, each as wide as its words and reachable with Tab.
class SheetDialogButtons extends StatelessWidget {
  const SheetDialogButtons({
    required this.mainKey,
    required this.label,
    required this.onPressed,
    this.cancelKey,
    this.onCancel,
    this.cancelLabel = 'Cancel',
    super.key,
  });

  final Key mainKey;
  final String label;

  /// Null greys the main button out.
  final VoidCallback? onPressed;
  final Key? cancelKey;

  /// Null leaves "Cancel" out.
  final VoidCallback? onCancel;
  final String cancelLabel;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          if (onCancel != null) ...<Widget>[
            DeskButton(
              key: cancelKey,
              label: cancelLabel,
              kind: DeskButtonKind.plain,
              height: DeskButton.dialogHeight,
              onTap: onCancel,
            ),
            const SizedBox(width: AppSpace.s12),
          ],
          Flexible(
            child: DeskButton(
              key: mainKey,
              label: label,
              kind: DeskButtonKind.filled,
              height: DeskButton.dialogHeight,
              onTap: onPressed,
            ),
          ),
        ],
      );
}

/// What a sheet shows after its button was pressed: a tick, what happened, one sentence, and "Done".
///
/// It exists because a toast must never be the only result of pressing a main button (spec 4.13): the sheet
/// itself changes, so the answer is still there when the student looks up. With [actionLabel] the sheet's one main
/// button does the next thing ("Open chat") and Done becomes a quiet text button under it.
class SheetConfirmation extends StatelessWidget {
  const SheetConfirmation({
    required this.title,
    required this.message,
    required this.onDone,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String message;
  final VoidCallback onDone;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// The height of a phone sheet's panel that holds just this, inside [MessageSheet.phoneMargin]: the tick, [title],
  /// [message] and the buttons ("Open chat" and "Done" [withAction], else "Done"), ending one margin under the last.
  static double fittedHeight(
    BuildContext context, {
    required String title,
    required String message,
    required bool withAction,
  }) {
    final SheetMeasure m = SheetMeasure(context);
    final double main = math.max(56, m.line(AppType.headline) + 2 * AppSpace.s12);
    final double content = MessageSheet.phoneMargin.top +
        AppSpace.s8 +
        AppSpace.s56 +
        AppSpace.s16 +
        m.text(title, AppType.title3) +
        AppSpace.s8 +
        m.text(message, AppType.subhead) +
        AppSpace.s24 +
        (withAction ? m.buttons : main) +
        MessageSheet.phoneMargin.bottom;
    return m.fittedHeight(content);
  }

  @override
  Widget build(BuildContext context) {
    final String? action = actionLabel;
    // In the laptop's dialog: as tall as its content, the buttons side by side at the right.
    final bool dialog = DashDesktop.of(context);
    return Column(
      key: const Key('sheet-confirmation'),
      // In the middle of the sheet, top to bottom.
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: dialog ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: AppSpace.s8),
        const ExcludeSemantics(child: Icon(AppIcons.done, size: AppSpace.s56, color: AppColors.success)),
        const SizedBox(height: AppSpace.s16),
        Semantics(
          header: true,
          liveRegion: true, // VoiceOver reads it out as soon as it appears
          child: Text(title, textAlign: TextAlign.center, style: AppType.title3),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(message, textAlign: TextAlign.center, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
        const SizedBox(height: AppSpace.s24),
        if (dialog)
          action == null
              ? SheetDialogButtons(mainKey: const Key('sheet-done'), label: 'Done', onPressed: onDone)
              : SheetDialogButtons(
                  mainKey: const Key('sheet-open-chat'),
                  label: action,
                  onPressed: onAction,
                  cancelKey: const Key('sheet-done'),
                  cancelLabel: 'Done',
                  onCancel: onDone,
                )
        else if (action == null)
          MainButton(key: const Key('sheet-done'), label: 'Done', onPressed: onDone)
        else ...<Widget>[
          MainButton(key: const Key('sheet-open-chat'), label: action, onPressed: onAction),
          const SizedBox(height: AppSpace.s8),
          Semantics(
            button: true,
            label: 'Done',
            excludeSemantics: true,
            child: GestureDetector(
              key: const Key('sheet-done'),
              behavior: HitTestBehavior.opaque,
              onTap: onDone,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                child: Center(
                  child: Text('Done', style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
