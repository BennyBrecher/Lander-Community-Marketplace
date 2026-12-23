// What a row of Chat Archives says and does, for BOTH layouts: the phone's list (chats_screen.dart) and the list in
// the laptop's two panes (chats_desk.dart). The words of a row ([ChatRowWords]); pinning and unpinning ([togglePin]);
// deleting, which asks twice (SRS 3.5, Deleting A conversation: "will ask to confirm a second time"); and the two
// choices holding a row opens ([showChatChoices]). In a laptop-width window the questions and the choices open as
// dialogs in the middle of the window; on a phone they are sheets.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/outcome.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart' show spokenJoin;
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/toast.dart';
import '../data/chat_message.dart';
import '../data/conversation.dart';
import '../data/messages_repository.dart';
import 'message_someone.dart';

/// What a row of Chat Archives says about a conversation: the newest message as one line, when it was written, and
/// the whole row as a screen reader says it. The phone's row and the laptop's are built from the same words.
@immutable
class ChatRowWords {
  const ChatRowWords._({required this.preview, required this.when, required this.spoken, required this.failed});

  factory ChatRowWords.of(Conversation c, DateTime now) {
    final ChatMessage? latest = c.latest;
    // A status line (LCM's own, chat_message.dart) is nobody's words: it is shown as it is, never as "You: ...".
    final bool mine = latest != null && !latest.statusLine && latest.senderId == c.ownerId;
    final bool failed = latest?.status == MessageStatus.failed;
    final String preview = latest == null
        ? ''
        : failed
            ? 'Not sent: ${latest.text}'
            : mine
                ? 'You: ${latest.text}'
                : latest.text;
    return ChatRowWords._(
      preview: preview,
      when: latest == null ? '' : chatTimeShort(latest.at, now),
      // No "." added after a part that already ends a sentence (round 4 R14).
      spoken: spokenJoin(<String>[
        c.peerName,
        'about ${subjectLine(c.subject)}',
        if (preview.isNotEmpty) preview,
        if (latest != null) chatTimeSpoken(latest.at, now),
        if (c.unread > 0) '${c.unread} unread',
        if (c.pinned) 'pinned',
      ]),
      failed: failed,
    );
  }

  /// "You: Sure, until Sunday evening.", "Not sent: ...", or the other student's words.
  final String preview;

  /// "1d", "24 Nov"; empty for a conversation with no message.
  final String when;
  final String spoken;

  /// True when the newest message did not get through: the preview is drawn in red.
  final bool failed;
}

/// Pins or unpins [c]. A failure (the demo connection) is said in a toast with Try again.
Future<void> togglePin(BuildContext context, WidgetRef ref, Conversation c) async {
  final MessagesWrites writes = ref.read(messagesWritesProvider);
  final Outcome outcome = await (c.pinned ? writes.unpin(c.id) : writes.pin(c.id));
  if (!context.mounted) return;
  if (outcome.succeeded) {
    playHaptic(ref, Haptic.selection);
    return;
  }
  final String sentence = switch (outcome) {
    final Failed failed => failed.sentence(c.pinned ? 'Not unpinned' : 'Not pinned'),
    NotAllowed(:final String reason) => reason,
    Invalid(:final Map<String, String> problems) => problems.values.first,
    Succeeded() => '',
  };
  if (!context.mounted) return;
  playHaptic(ref, Haptic.error);
  showLcmToast(
    context,
    message: sentence,
    actionLabel: outcome is Failed ? 'Try again' : null,
    onAction: outcome is Failed ? () => unawaited(togglePin(context, ref, c)) : null,
  );
}

/// Deletes [c] from the signed-in student's Chat Archives after asking TWICE (SRS 3.5: "will ask to confirm a
/// second time to fully delete just in case accidental deletion"). The other student keeps their copy. Completes
/// with true once it is gone.
Future<bool> confirmDeleteChat(BuildContext context, WidgetRef ref, Conversation c) async {
  // In a laptop-width window both questions are dialogs.
  final bool asDialog = isDesktopWidth(context);
  final bool first = await showConfirmSheet(
    context,
    asDialog: asDialog,
    title: 'Delete this conversation?',
    message: 'It leaves your Chat Archives. ${c.peerName} keeps their own copy until they delete it too.',
    confirmLabel: 'Delete',
    cancelLabel: 'Keep it',
    notDone: 'Not deleted',
    // The first question only asks: nothing is sent yet.
    onConfirm: () => const Succeeded(),
    confirmKey: const Key('chat-delete-confirm'),
    cancelKey: const Key('chat-delete-cancel'),
  );
  if (!first || !context.mounted) return false;
  return showConfirmSheet(
    context,
    asDialog: asDialog,
    title: 'Delete for good?',
    message: 'Asking a second time in case it was an accident. The messages cannot be brought back to your archive.',
    confirmLabel: 'Delete for good',
    cancelLabel: 'Keep it',
    notDone: 'Not deleted',
    onConfirm: () => ref.read(messagesWritesProvider).delete(c.id),
    confirmKey: const Key('chat-delete-final'),
    cancelKey: const Key('chat-delete-final-cancel'),
  );
}

/// Holding a row ("selecting" it, SRS 3.5): a sheet with the same two choices the swipe shows (a dialog in a
/// laptop-width window, where it is what a finger on a touch screen gets; a mouse has the two buttons on the row).
/// Completes with true once the conversation was deleted.
Future<bool> showChatChoices(BuildContext context, WidgetRef ref, Conversation c) async {
  playHaptic(ref, Haptic.medium);
  Widget choices(BuildContext sheetContext) => _ChatChoices(
        conversation: c,
        onChoose: (String picked) => Navigator.of(sheetContext).pop(picked),
      );
  final String? choice = isDesktopWidth(context)
      ? await showDeskDialog<String>(context, builder: choices)
      : await showLcmGlassSheet<String>(context: context, halfHeight: 300, builder: choices);
  if (!context.mounted || choice == null) return false;
  if (choice == 'pin') togglePin(context, ref, c);
  if (choice == 'delete') return confirmDeleteChat(context, ref, c);
  return false;
}

class _ChatChoices extends StatelessWidget {
  const _ChatChoices({required this.conversation, required this.onChoose});

  final Conversation conversation;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    final Conversation c = conversation;
    return SingleChildScrollView(
      // The top 20 points of a sheet hold its drag handle; a laptop's dialog has none, only its own margin.
      padding: DashDesktop.of(context)
          ? const EdgeInsets.all(AppDesk.dialogPadding)
          : const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(header: true, child: Text('Chat with ${c.peerName}', style: AppType.title3)),
          const SizedBox(height: AppSpace.s4),
          Text(subjectLine(c.subject), style: AppType.footnote),
          const SizedBox(height: AppSpace.s16),
          _ChoiceRow(
            key: const Key('chat-choice-pin'),
            icon: c.pinned ? AppIcons.unpin : AppIcons.pin,
            label: c.pinned ? 'Unpin' : 'Pin to the top',
            colour: AppColors.ink,
            onTap: () => onChoose('pin'),
          ),
          _ChoiceRow(
            key: const Key('chat-choice-delete'),
            icon: AppIcons.delete,
            label: 'Delete conversation',
            colour: AppColors.danger,
            onTap: () => onChoose('delete'),
          ),
        ],
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.icon, required this.label, required this.colour, required this.onTap, super.key});

  final IconData icon;
  final String label;
  final Color colour;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppCards.formRow),
          child: Row(
            children: <Widget>[
              Icon(icon, size: AppMetrics.chromeIcon, color: colour),
              const SizedBox(width: AppSpace.s12),
              Expanded(child: Text(label, style: AppType.headline.copyWith(color: colour))),
            ],
          ),
        ),
      ),
    );
  }
}
