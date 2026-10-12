// The message sheet: a panel that slides up with a box to write to someone. Listings use it for "Message
// seller"; the services corkboard uses it for "Message" on a business flyer.
//
// It takes TWO PLAIN STRINGS (who the message is to, and one line saying what it is about) and nothing else.
// That is on purpose: because it knows nothing about listings or businesses, both features can use it and
// neither has to import the other (AGENTS.md rule 7, "two kinds of data, never mixed"). Spec 4.6.
//
// THERE IS NO BACKEND YET. "Send" does not send anything anywhere: the sheet says so before the button is
// pressed and again after. When the AWS backend arrives, `onSend` is where the real call goes.
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../glass/lcm_glass.dart';
import '../theme/app_tokens.dart';
import 'haptics.dart';
import 'main_button.dart';

/// The sentence every demo sheet carries, so nobody thinks a message, bid or offer really went out.
const String messagesNotDeliveredNotice = 'Demo build — messages are not delivered yet.';

/// Opens the message sheet. [to] is who it is for ("Dov Brenner"); [about] is one line of context
/// ("About: 24-inch Dell monitor"). [onSend] is given the text when Send is pressed; today nothing listens.
Future<void> showMessageSheet(
  BuildContext context, {
  required String to,
  required String about,
  ValueChanged<String>? onSend,
}) {
  return showLcmGlassSheet<void>(
    context: context,
    // Tall enough that the box and the Send button sit above the keyboard (which takes the bottom 344 points
    // of the reference phone), and no taller.
    halfHeight: 0.72,
    builder: (BuildContext context) => MessageSheet(to: to, about: about, onSend: onSend),
  );
}

class MessageSheet extends ConsumerStatefulWidget {
  const MessageSheet({required this.to, required this.about, this.onSend, super.key});

  final String to;
  final String about;
  final ValueChanged<String>? onSend;

  @override
  ConsumerState<MessageSheet> createState() => _MessageSheetState();
}

class _MessageSheetState extends ConsumerState<MessageSheet> {
  final TextEditingController _text = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _sent = false;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _send() {
    final String message = _text.text.trim();
    if (message.isEmpty) return;
    playHaptic(ref, Haptic.success);
    // No backend yet: nothing leaves the phone. The sheet changes to a confirmation that says so.
    widget.onSend?.call(message);
    _focus.unfocus();
    setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s32, AppSpace.s24, AppSpace.s24),
      child: _sent
          ? SheetConfirmation(
              title: 'Message written',
              message: 'Nothing was sent: this demo does not deliver messages yet.',
              onDone: () => Navigator.of(context).maybePop(),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Semantics(
                  header: true,
                  child: Text('Message ${widget.to}', style: AppType.title3),
                ),
                const SizedBox(height: AppSpace.s4),
                Text(widget.about, style: AppType.footnote),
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
                const Text(messagesNotDeliveredNotice, style: AppType.footnoteStrong),
                const SizedBox(height: AppSpace.s12),
                MainButton(
                  key: const Key('message-send'),
                  label: 'Send',
                  onPressed: _text.text.trim().isEmpty ? null : _send,
                ),
              ],
            ),
    );
  }
}

/// What a sheet shows after its button was pressed: a tick, what happened, one sentence, and "Done".
///
/// It exists because a toast must never be the only result of pressing a main button (spec 4.13): the sheet
/// itself changes, so the answer is still there when the student looks up.
class SheetConfirmation extends StatelessWidget {
  const SheetConfirmation({required this.title, required this.message, required this.onDone, super.key});

  final String title;
  final String message;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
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
        MainButton(key: const Key('sheet-done'), label: 'Done', onPressed: onDone),
      ],
    );
  }
}
