// The Chats tab, the SRS's "Chat Archives" (SRS 3.5, Accessing Previous Messages): every conversation the signed-in
// student has, newest first, with a PINNED group above the rest. Spec 4.14, added by the SRS on 2026-10-25 (slice 4).
//
// Each row: who the other student is, what the conversation is about ("Item · Desk lamp"), the newest message, when,
// and how many are unread. Tapping a row opens the conversation over the tabs. Swiping a row left shows Pin (or
// Unpin) and Delete; holding a row ("selecting" it, SRS 3.5) opens the same two choices in a sheet; VoiceOver offers
// them as actions on the row. Delete asks twice (SRS 3.5, Deleting A conversation: "will ask to confirm a second
// time") and takes the conversation out of this student's archive only; the other student keeps theirs.
import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/demo/outcome.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/count_badge.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/tab_page.dart';
import '../../../core/widgets/toast.dart';
import '../data/chat_message.dart';
import '../data/conversation.dart';
import '../data/messages_repository.dart';
import 'message_someone.dart';
import 'swipe_actions.dart';

class ChatsScreen extends ConsumerWidget {
  const ChatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ChatArchive archive = ref.watch(chatArchiveProvider);
    if (archive.isEmpty) {
      return const TabPage(
        slivers: <Widget>[
          TabPageCentre(
            child: EmptyState(
              key: Key('chats-empty'),
              icon: AppIcons.chatsOff,
              title: 'No conversations yet',
              message: 'Message a seller from an item, or a student from their service, and the chat is kept here.',
            ),
          ),
        ],
      );
    }
    return TabPage(
      slivers: <Widget>[
        SliverList.list(
          children: <Widget>[
            if (archive.pinned.isNotEmpty) ...<Widget>[
              _ChatGroup(key: const Key('chats-pinned'), label: 'Pinned', chats: archive.pinned),
              const SizedBox(height: AppSpace.groupGap),
            ],
            _ChatGroup(
              key: const Key('chats-all'),
              label: archive.pinned.isEmpty ? 'Newest first' : 'Everything else, newest first',
              chats: archive.others,
            ),
          ],
        ),
      ],
    );
  }
}

/// One group of rows on a white panel, with its small capital label above. A group with no rows is not drawn.
class _ChatGroup extends StatelessWidget {
  const _ChatGroup({required this.label, required this.chats, super.key});

  final String label;
  final List<Conversation> chats;

  @override
  Widget build(BuildContext context) {
    if (chats.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.chromeInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(left: AppSpace.s4, bottom: AppSpace.s8),
            child: Semantics(header: true, child: Text(label.toUpperCase(), style: AppType.kicker)),
          ),
          // Clipped to the panel's corners, so the swipe buttons behind a row stay inside the panel.
          ClipRSuperellipse(
            borderRadius: const BorderRadius.all(Radius.circular(AppRadius.panel)),
            child: ColoredBox(
              color: AppColors.surface,
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < chats.length; i++) ...<Widget>[
                    if (i > 0)
                      const Padding(
                        padding: EdgeInsets.only(left: AppSpace.s16 + AppCards.chatAvatar + AppSpace.s12),
                        child: SizedBox(
                          height: 1,
                          width: double.infinity,
                          child: ColoredBox(color: AppColors.separator),
                        ),
                      ),
                    ChatRow(key: Key('chat-row-${chats[i].id}'), conversation: chats[i]),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One conversation in Chat Archives.
class ChatRow extends ConsumerWidget {
  const ChatRow({required this.conversation, super.key});

  final Conversation conversation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Conversation c = conversation;
    final DateTime now = ref.watch(chatsNowProvider);
    final ChatMessage? latest = c.latest;
    final bool mine = latest != null && latest.senderId == c.ownerId;
    final bool failed = latest?.status == MessageStatus.failed;
    final String preview = latest == null
        ? ''
        : failed
            ? 'Not sent: ${latest.text}'
            : mine
                ? 'You: ${latest.text}'
                : latest.text;
    final String when = latest == null ? '' : chatTimeShort(latest.at, now);
    final String spoken = <String>[
      c.peerName,
      'about ${subjectLine(c.subject)}',
      if (preview.isNotEmpty) preview,
      if (latest != null) chatTimeSpoken(latest.at, now),
      if (c.unread > 0) '${c.unread} unread',
      if (c.pinned) 'pinned',
    ].join('. ');

    void open() {
      playHaptic(ref, Haptic.selection);
      unawaited(context.push(RoutePaths.chat(c.id)));
    }

    return Semantics(
      button: true,
      label: spoken,
      onTap: open,
      customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
        CustomSemanticsAction(label: c.pinned ? 'Unpin' : 'Pin'): () => togglePin(context, ref, c),
        const CustomSemanticsAction(label: 'Delete'): () => unawaited(confirmDeleteChat(context, ref, c)),
      },
      child: SwipeActions(
        actions: <SwipeAction>[
          SwipeAction(
            key: Key('chat-${c.pinned ? 'unpin' : 'pin'}-${c.id}'),
            label: c.pinned ? 'Unpin' : 'Pin',
            icon: c.pinned ? AppIcons.unpin : AppIcons.pin,
            background: AppColors.pinAction,
            foreground: AppColors.brandBlueDeep,
            onTap: () => togglePin(context, ref, c),
          ),
          SwipeAction(
            key: Key('chat-delete-${c.id}'),
            label: 'Delete',
            icon: AppIcons.delete,
            background: AppColors.deleteAction,
            foreground: AppColors.white,
            onTap: () => unawaited(confirmDeleteChat(context, ref, c)),
          ),
        ],
        child: ExcludeSemantics(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: open,
            onLongPress: () => unawaited(_showChatChoices(context, ref, c)),
            child: ColoredBox(
              color: AppColors.surface,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppCards.chatRow),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
                  child: Row(
                    children: <Widget>[
                      AccountAvatar(initials: initialsFromName(c.peerName), size: AppCards.chatAvatar),
                      const SizedBox(width: AppSpace.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    c.peerName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppType.headline,
                                  ),
                                ),
                                if (c.pinned) ...<Widget>[
                                  const Icon(AppIcons.pinned, size: AppSpace.s16, color: AppColors.inkSecondary),
                                  const SizedBox(width: AppSpace.s4),
                                ],
                                Text(when, style: AppType.footnote),
                              ],
                            ),
                            const SizedBox(height: AppSpace.s2),
                            Text(
                              subjectLine(c.subject),
                              key: Key('chat-subject-${c.id}'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.footnoteStrong.copyWith(color: AppColors.inkSecondary),
                            ),
                            const SizedBox(height: AppSpace.s2),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    preview,
                                    key: Key('chat-preview-${c.id}'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppType.subhead.copyWith(
                                      color: failed ? AppColors.danger : AppColors.inkSecondary,
                                      fontWeight: c.unread > 0 ? FontWeight.w600 : null,
                                    ),
                                  ),
                                ),
                                if (c.unread > 0) ...<Widget>[
                                  const SizedBox(width: AppSpace.s8),
                                  CountBadge(key: Key('chat-unread-${c.id}'), count: c.unread),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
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
  final bool first = await showConfirmSheet(
    context,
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

/// Holding a row ("selecting" it, SRS 3.5): a sheet with the same two choices the swipe shows.
Future<void> _showChatChoices(BuildContext context, WidgetRef ref, Conversation c) async {
  playHaptic(ref, Haptic.medium);
  final String? choice = await showLcmGlassSheet<String>(
    context: context,
    halfHeight: 300,
    builder: (BuildContext sheetContext) => _ChatChoices(
      conversation: c,
      onChoose: (String picked) => Navigator.of(sheetContext).pop(picked),
    ),
  );
  if (!context.mounted || choice == null) return;
  if (choice == 'pin') togglePin(context, ref, c);
  if (choice == 'delete') await confirmDeleteChat(context, ref, c);
}

class _ChatChoices extends StatelessWidget {
  const _ChatChoices({required this.conversation, required this.onChoose});

  final Conversation conversation;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    final Conversation c = conversation;
    return SingleChildScrollView(
      // The top 20 points of a sheet hold its drag handle.
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24),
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
