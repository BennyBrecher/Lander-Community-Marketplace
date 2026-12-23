// The Chats tab, the SRS's "Chat Archives" (SRS 3.5, Accessing Previous Messages): every conversation the signed-in
// student has, newest first, with a PINNED group above the rest. Spec 4.14, added by the SRS on 2026-10-25 (slice 4).
//
// Each row: who the other student is, what the conversation is about ("Item · Desk lamp"), the newest message, when,
// and how many are unread. Tapping a row opens the conversation over the tabs. Swiping a row left shows Pin (or
// Unpin) and Delete; holding a row ("selecting" it, SRS 3.5) opens the same two choices in a sheet; VoiceOver offers
// them as actions on the row. Delete asks twice (SRS 3.5, Deleting A conversation: "will ask to confirm a second
// time") and takes the conversation out of this student's archive only; the other student keeps theirs.
//
// In the students' laptop frame the tab is two panes instead (chats_desk.dart): this list down the left and the open
// conversation beside it. The words of a row, pinning and the two questions before a delete are the same code in
// both layouts (chat_row_actions.dart); there the questions open as dialogs.
import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/count_badge.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/tab_page.dart';
import '../data/conversation.dart';
import '../data/messages_repository.dart';
import 'chat_row_actions.dart';
import 'chats_desk.dart';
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
    // The laptop's two panes: the list, and beside it room for the conversation a click opens.
    if (StudentDesk.of(context)) return const ChatsDesk(pane: ChatsDeskNoneOpen());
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
    final ChatRowWords words = ChatRowWords.of(c, ref.watch(chatsNowProvider));
    final String preview = words.preview;
    final String when = words.when;
    final String spoken = words.spoken;
    final bool failed = words.failed;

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
            onLongPress: () => unawaited(showChatChoices(context, ref, c)),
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
