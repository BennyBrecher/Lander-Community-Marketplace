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
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../demo/outcome.dart';
import '../glass/lcm_glass.dart';
import '../theme/app_tokens.dart';
import 'error_line.dart';
import 'haptics.dart';
import 'main_button.dart';

/// Opens the message sheet. [to] is who it is for ("Dov Brenner"); [about] is one line of context ("Item · 24-inch
/// Dell monitor"); [note] is the quiet demo line above the button ("Demo: Dov Brenner is a simulated student ...").
/// [onSend] sends the words and answers once LCM accepted or refused them; a [Succeeded] carries the conversation's
/// id, which [onOpenChat] opens. [heading] replaces "Message Dov Brenner" and [sentTitle] "Message sent" (a Looking
/// For claim says "Claim Bounty" and "Claim sent", slice 5).
Future<void> showMessageSheet(
  BuildContext context, {
  required String to,
  required String about,
  required String note,
  required Future<Outcome> Function(String text) onSend,
  ValueChanged<String>? onOpenChat,
  String? heading,
  String sentTitle = 'Message sent',
}) {
  return showLcmGlassSheet<void>(
    context: context,
    // Tall enough that the box and the Send button sit above the keyboard (which takes the bottom 344 points
    // of the reference phone), and no taller.
    halfHeight: 0.72,
    builder: (BuildContext sheetContext) => MessageSheet(
      to: to,
      about: about,
      note: note,
      onSend: onSend,
      heading: heading,
      sentTitle: sentTitle,
      onOpenChat: onOpenChat == null
          ? null
          : (String id) {
              // Close the sheet first, then open the chat from the page underneath.
              Navigator.of(sheetContext).maybePop();
              onOpenChat(id);
            },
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
    super.key,
  });

  final String to;
  final String about;
  final String note;
  final Future<Outcome> Function(String text) onSend;
  final ValueChanged<String>? onOpenChat;

  /// The sheet's title; "Message [to]" when left out.
  final String? heading;

  /// The title once LCM accepted the message.
  final String sentTitle;

  @override
  ConsumerState<MessageSheet> createState() => _MessageSheetState();
}

class _MessageSheetState extends ConsumerState<MessageSheet> {
  final TextEditingController _text = TextEditingController();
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
    // The words stay in the box unless it worked (SRS 4.4: unsent text is kept for the retry).
    setState(() {
      _sending = false;
      _outcome = outcome;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Outcome? outcome = _outcome;
    if (outcome is Succeeded) {
      final ValueChanged<String>? open = widget.onOpenChat;
      final String? id = outcome.id;
      return Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s32, AppSpace.s24, AppSpace.s24),
        child: SheetConfirmation(
          title: widget.sentTitle,
          message: 'It is in your Chat Archives, and ${widget.to} has been told.',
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s32, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(widget.heading ?? 'Message ${widget.to}', style: AppType.title3),
          ),
          const SizedBox(height: AppSpace.s4),
          Text(widget.about, key: const Key('message-about'), style: AppType.footnote),
          const SizedBox(height: AppSpace.s16),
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
          MainButton(
            key: const Key('message-send'),
            label: _sending
                ? 'Sending…'
                : outcome is Failed
                    ? 'Try again'
                    : 'Send',
            onPressed: empty || _sending || !canRetry ? null : () => unawaited(_send()),
          ),
        ],
      ),
    );
  }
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

  @override
  Widget build(BuildContext context) {
    final String? action = actionLabel;
    return Column(
      key: const Key('sheet-confirmation'),
      // In the middle of the sheet, top to bottom.
      mainAxisAlignment: MainAxisAlignment.center,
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
        if (action == null)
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
