// One conversation, full screen over the tabs (SRS 3.5, Continuing A conversation: the chat "expands ... to fully
// takeover the screen where he can reread the whole chat history and also be prompted for text input"). Spec 4.14,
// added by the SRS on 2026-10-25 (slice 4).
//
// Top to bottom: the header with the other student's name; under it, a glass chip naming what the conversation is
// about ("Item · Desk lamp"), which opens it (SRS 4.1.3, Conversations: "show that context"); the messages, oldest at
// the top and the NEWEST AT THE BOTTOM, next to the text box (SRS 4.1.3); and the text box with its Send button.
//
// Message status (SRS 4.1.3; 4.4): a message is "Sending…" until LCM accepts it, then "Sent". One that fails stays
// in the chat with its words, a red sentence saying why, and "Try again". When the other student is simulated, one
// calm line at the very top of the chat says so (not a label on every bubble). Since slice 5 the very top also gives
// the other student's rating, when anyone has rated them (SRS 3.7: "the user's ratings will display their new
// rating"; plan 2.5).
//
// In a chat about an item, a quiet banner under the subject chip tells the student who bought it that they may rate
// its seller ("You bought this. Rate <seller>."), and shows their rating after (features/auth/presentation/
// seller_rating_banner.dart). It shows nothing to anyone else. The ask to rate a seller opens the chat with the
// rating sheet ([ConversationScreen.rateSellerOf]).
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/demo/demo_simulation.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/glass/glass.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/leave_page.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/chrome_backing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/rating_line.dart';
import '../../../core/widgets/toast.dart';
import '../../auth/data/people.dart';
import '../../auth/data/ratings.dart';
import '../../auth/presentation/seller_rating_banner.dart';
import '../data/chat_message.dart';
import '../data/conversation.dart';
import '../data/messages_repository.dart';
import '../data/server_chat.dart';
import 'message_someone.dart';

class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen({required this.conversationId, this.rateSellerOf, super.key});

  final String conversationId;

  /// The listing whose seller's rating sheet opens by itself, when the chat is about it and the student may rate
  /// them (the ask to rate a seller leads here). Null opens nothing.
  final String? rateSellerOf;

  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> {
  final TextEditingController _text = TextEditingController();
  final FocusNode _focus = FocusNode();

  /// Kept so the page can say "I am no longer on screen" when it closes (a widget may not read providers then).
  late final MessagesStore _store = ref.read(messagesStoreProvider.notifier);

  /// The buyer's banner under the subject chip, and its height as last drawn (0 while it shows nothing), so the
  /// messages can be scrolled clear of it.
  final GlobalKey _bannerBox = GlobalKey();
  double _bannerHeight = 0;

  /// The message box and Send at the bottom, and their height as last drawn with the room under them, so the
  /// banner's toast ("Rating saved.") floats clear of them.
  final GlobalKey _composerBox = GlobalKey();
  double _composerHeight = 0;

  /// Reads the banner's and the message box's drawn heights once this frame is laid out, and makes room for them if
  /// they changed.
  void _measureBanner() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final double height = _bannerBox.currentContext?.size?.height ?? 0;
        final double composer = _composerBox.currentContext?.size?.height ?? 0;
        if ((height - _bannerHeight).abs() > 0.5 || (composer - _composerHeight).abs() > 0.5) {
          setState(() {
            _bannerHeight = height;
            _composerHeight = composer;
          });
        }
      });

  @override
  void initState() {
    super.initState();
    // While this page is open, a new message in it is read at once: no count, no banner.
    _store.viewing = widget.conversationId;
    // Marking read changes the store, which a page may not do while it is being built: so just after.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(messagesWritesProvider).markRead(widget.conversationId);
    });
  }

  @override
  void dispose() {
    if (_store.viewing == widget.conversationId) _store.viewing = null;
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _send() {
    final String words = _text.text.trim();
    if (words.isEmpty) return;
    final SendAttempt attempt = ref.read(messagesWritesProvider).sendIn(widget.conversationId, words);
    if (attempt.messageId == null) {
      // Refused before anything was written: say why, and keep the words in the box.
      unawaited(attempt.outcome.then(_explain));
      return;
    }
    playHaptic(ref, Haptic.light);
    // The words now live in the chat as a "Sending…" message (and stay there if it fails), so the box is cleared.
    _text.clear();
    setState(() {});
    unawaited(attempt.outcome.then(_afterSend));
  }

  void _retry(ChatMessage message) {
    playHaptic(ref, Haptic.light);
    unawaited(ref.read(messagesWritesProvider).retry(widget.conversationId, message.id).outcome.then(_afterSend));
  }

  void _afterSend(Outcome outcome) {
    if (!mounted) return;
    playHaptic(ref, outcome.succeeded ? Haptic.success : Haptic.error);
    // A message that did not get through stays in the chat as "Not sent" and says why itself. One LCM REFUSED
    // (too long, or the student may not write here) has left the chat, so the reason is said here.
    if (outcome is Invalid || outcome is NotAllowed) _explain(outcome);
  }

  void _explain(Outcome outcome) {
    if (!mounted) return;
    final String? why = switch (outcome) {
      NotAllowed(:final String reason) => reason,
      Invalid(:final Map<String, String> problems) => problems.values.first,
      final Failed failed => failed.sentence('Not sent'),
      Succeeded() => null,
    };
    if (why != null) showLcmToast(context, message: why);
  }

  @override
  Widget build(BuildContext context) {
    final Conversation? chat = ref.watch(conversationProvider(widget.conversationId));
    // Server build: watching the first opens the conversation's live stream and fetches its history; the second is
    // true while that stream is down (SDD table T-uirules, "Live updates"). The demo build opens nothing, and the
    // second is always false.
    ref.watch(conversationLiveProvider(widget.conversationId));
    final bool reconnecting = ref.watch(conversationReconnectingProvider(widget.conversationId));
    if (chat == null) {
      return const PushedPage(
        title: 'Chat',
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(top: AppSpace.s56),
              child: EmptyState(
                key: Key('chat-gone'),
                icon: AppIcons.chatsOff,
                title: 'This chat is not in your archive',
                message: 'You deleted it. The other student keeps their copy until they delete it too.',
              ),
            ),
          ),
        ],
      );
    }

    final EdgeInsets safe = MediaQuery.paddingOf(context);
    // The keyboard's height, read here, above the page frame, which hides it from what is inside.
    final double keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final double subjectRowBottom = PushedPage.headerBottom(context) + AppMetrics.secondRowHeight;
    final DateTime now = ref.watch(chatsNowProvider);
    final bool simulated = isSimulatedPerson(chat.peerId);
    final bool repliesOn = ref.watch(simulatedStudentsProvider);
    final RatingSummary? peerRating = ref.watch(ratingSummaryProvider(chat.peerId));
    final bool aboutItem = chat.subject.kind == ChatSubjectKind.item;
    if (aboutItem) _measureBanner();

    // The list is built bottom first (a "reversed" list), so it opens at the newest message and stays there as
    // new ones arrive. Item 0 is the newest message; the last item is the line at the top of the chat.
    final List<ChatMessage> newestFirst = chat.messages.reversed.toList();
    final ChatMessage? lastMine =
        chat.messages.lastWhereOrNull((ChatMessage m) => m.senderId == chat.ownerId);

    return GlassSchemeScope(
      scheme: GlassScheme.light,
      child: GlassScaffold(
        backgroundColor: AppColors.canvas,
        statusBarStyle: GlassStatusBarStyle.dark,
        edgeFade: false,
        // The text box rides up with the keyboard.
        resizeToAvoidBottomInset: true,
        bodyOverlays: <Widget>[
          Positioned.fill(child: IgnorePointer(child: ChromeBacking(topCover: subjectRowBottom))),
          // What the conversation is about, fixed under the header (SRS 4.1.3).
          Positioned(
            top: PushedPage.headerBottom(context),
            left: 0,
            right: 0,
            height: AppMetrics.secondRowHeight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.chromeInset,
                AppMetrics.secondRowTopGap,
                AppSpace.chromeInset,
                AppMetrics.secondRowBottomGap,
              ),
              child: GlassIsolationScope(
                isolated: true,
                child: Center(child: _SubjectChip(subject: chat.subject)),
              ),
            ),
          ),
          // The buyer's banner, under the chip: nothing at all for anyone who did not buy the item.
          if (aboutItem)
            Positioned(
              top: subjectRowBottom,
              left: 0,
              right: 0,
              child: KeyedSubtree(
                key: _bannerBox,
                child: SellerRatingBanner(
                  listingId: chat.subject.id,
                  keyPrefix: 'chat-seller-rating',
                  openRating: widget.rateSellerOf == chat.subject.id,
                  padding: const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s4, AppSpace.gutter, 0),
                  // Its toast floats a little above the message box and Send (and the keyboard, when it is up).
                  toastGap: _composerHeight + keyboard + AppSpace.s8 - safe.bottom,
                ),
              ),
            ),
        ],
        appBar: LcmGlassHeader(
          title: chat.peerName,
          leading: LcmGlassIconButton(
            key: const Key('page-back'),
            label: 'Back',
            icon: AppIcons.back,
            onPressed: () => leavePage(context, orElse: RoutePaths.chats),
          ),
        ),
        body: Column(
          children: <Widget>[
            Expanded(
              child: CustomScrollView(
                key: const Key('chat-messages'),
                reverse: true,
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: <Widget>[
                  const SliverPadding(padding: EdgeInsets.only(bottom: AppSpace.s12)),
                  // The list is upside down, so this is the line just above the message box.
                  if (reconnecting) const SliverToBoxAdapter(child: _ReconnectingLine()),
                  SliverList.builder(
                    itemCount: newestFirst.length,
                    itemBuilder: (BuildContext context, int i) {
                      final ChatMessage m = newestFirst[i];
                      // The message written before this one (it sits above it), for the time line between them.
                      final ChatMessage? above = i + 1 < newestFirst.length ? newestFirst[i + 1] : null;
                      return _MessageItem(
                        key: Key('chat-message-${m.id}'),
                        message: m,
                        mine: m.senderId == chat.ownerId,
                        showTime: above == null || m.at.difference(above.at) > chatTimeGap,
                        showStatus: m.id == lastMine?.id,
                        now: now,
                        onRetry: () => _retry(m),
                      );
                    },
                  ),
                  if (simulated)
                    SliverToBoxAdapter(
                      child: _SimulatedNote(name: chat.peerName, repliesOn: repliesOn),
                    ),
                  // The list is upside down, so this sits above the demo note: the first line of the chat.
                  if (peerRating != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s8, AppSpace.gutter, 0),
                        child: Center(
                          child: RatingLine(
                            key: const Key('chat-peer-rating'),
                            words: '${chat.peerName} · ${peerRating.words}',
                            spoken: '${chat.peerName}. ${peerRating.spoken}',
                          ),
                        ),
                      ),
                    ),
                  SliverPadding(padding: EdgeInsets.only(top: subjectRowBottom + _bannerHeight + AppSpace.s8)),
                ],
              ),
            ),
            _Composer(
              key: _composerBox,
              controller: _text,
              focus: _focus,
              bottomGap: (keyboard > 0 ? 0 : safe.bottom) + AppSpace.s8,
              onChanged: () => setState(() {}),
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }
}

/// Two messages further apart than this get the time written between them.
const Duration chatTimeGap = Duration(minutes: 30);

/// "2:05 PM": the time of day of [at], for the line between messages.
String chatClockTime(DateTime at) {
  final int hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final String minutes = at.minute.toString().padLeft(2, '0');
  return '$hour:$minutes ${at.hour < 12 ? 'AM' : 'PM'}';
}

/// The glass chip under the header: what the conversation is about. Tapping it opens the item or service.
class _SubjectChip extends StatelessWidget {
  const _SubjectChip({required this.subject});

  final ChatSubject subject;

  @override
  Widget build(BuildContext context) {
    final IconData icon = switch (subject.kind) {
      ChatSubjectKind.item => AppIcons.items,
      ChatSubjectKind.service => AppIcons.services,
      ChatSubjectKind.lookingFor => AppIcons.bountiesOff,
    };
    return Semantics(
      button: true,
      label: 'About ${subjectLine(subject)}. Opens it.',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('chat-subject'),
        behavior: HitTestBehavior.opaque,
        onTap: () => unawaited(context.push(subject.route)),
        child: LcmGlassSurface(
          tier: GlassTier.chrome,
          radius: lcmPillRadius,
          height: AppMetrics.controlSize,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
          // Text inside chrome stops growing at 130 %, so a long title never pushes the chip off the screen.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppType.chromeMaxTextScale,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: AppMetrics.discIcon, color: AppColors.ink),
                const SizedBox(width: AppSpace.s8),
                Flexible(
                  child: Text(
                    subjectLine(subject),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.subheadStrong,
                  ),
                ),
                const SizedBox(width: AppSpace.s4),
                const Icon(AppIcons.chevron, size: AppMetrics.discIcon, color: AppColors.ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The line that says the live connection is down (server build): new messages show again once it is back, and
/// none sent meanwhile is missed, because the app then asks for everything newer than the last message it holds.
class _ReconnectingLine extends StatelessWidget {
  const _ReconnectingLine();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const Key('chat-reconnecting'),
      padding: const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s8, AppSpace.gutter, AppSpace.s4),
      child: Semantics(
        liveRegion: true,
        child: Text(
          'Reconnecting… New messages show as soon as the connection is back.',
          style: AppType.footnote.copyWith(color: AppColors.inkSecondary),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// The one calm line, at the top of a chat with a simulated student, that says so.
class _SimulatedNote extends StatelessWidget {
  const _SimulatedNote({required this.name, required this.repliesOn});

  final String name;
  final bool repliesOn;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s40, AppSpace.s8, AppSpace.s40, AppSpace.s16),
      child: Column(
        key: const Key('chat-simulated-note'),
        children: <Widget>[
          const ExcludeSemantics(child: Icon(AppIcons.demoData, size: AppSpace.s20, color: AppColors.inkSecondary)),
          const SizedBox(height: AppSpace.s4),
          Text(
            repliesOn
                ? 'Demo: $name is a simulated student. Their answers come by themselves, a few seconds after yours.'
                : 'Demo: $name is a simulated student. Their answers are switched off in Settings.',
            textAlign: TextAlign.center,
            style: AppType.footnote,
          ),
        ],
      ),
    );
  }
}

/// One message: its bubble, the time above it when there was a gap, and under it its status ("Sending…", "Sent")
/// or, when it failed, why and "Try again".
class _MessageItem extends StatelessWidget {
  const _MessageItem({
    required this.message,
    required this.mine,
    required this.showTime,
    required this.showStatus,
    required this.now,
    required this.onRetry,
    super.key,
  });

  final ChatMessage message;
  final bool mine;
  final bool showTime;

  /// True for the student's own latest message, the one whose "Sending…" or "Sent" is shown.
  final bool showStatus;
  final DateTime now;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ChatMessage m = message;
    final bool failed = m.status == MessageStatus.failed;
    final double maxWidth = MediaQuery.sizeOf(context).width * AppCards.bubbleMaxShare;
    final String status = switch (m.status) {
      MessageStatus.sending => 'Sending…',
      MessageStatus.sent => 'Sent',
      MessageStatus.failed => 'Not sent',
    };

    final Widget bubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s8),
      decoration: ShapeDecoration(
        color: mine ? AppColors.bubbleMine : AppColors.bubbleTheirs,
        shape: RoundedSuperellipseBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppCards.bubbleRadius)),
          // A white bubble needs a hairline to stand off the pale page; a failed one is outlined in red.
          side: failed
              ? const BorderSide(color: AppColors.danger, width: 1.5)
              : mine
                  ? BorderSide.none
                  : const BorderSide(color: AppColors.separator),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (m.bounty) ...<Widget>[
            const LcmBadge(label: 'Bounty', tone: BadgeTone.pending),
            const SizedBox(height: AppSpace.s4),
          ],
          Text(m.text, style: AppType.body),
        ],
      ),
    );

    return Semantics(
      label: '${mine ? 'You' : 'They'} wrote: ${m.text}. ${chatTimeSpoken(m.at, now)}.'
          '${mine && (showStatus || failed) ? ' $status.' : ''}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter, vertical: AppSpace.s2),
        child: Column(
          crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: <Widget>[
            if (showTime)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s12, bottom: AppSpace.s8),
                child: Center(child: Text(chatClockTime(m.at), style: AppType.footnote)),
              ),
            bubble,
            if (failed) ...<Widget>[
              const SizedBox(height: AppSpace.s4),
              ErrorLine(
                Failed(m.failure ?? FailureReason.noConnection).sentence('Not sent'),
                key: Key('chat-failed-${m.id}'),
              ),
              Semantics(
                button: true,
                label: 'Try again',
                child: GestureDetector(
                  key: Key('chat-retry-${m.id}'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onRetry,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(AppIcons.retry, size: AppSpace.s16, color: AppColors.brandBlueBright),
                        const SizedBox(width: AppSpace.s4),
                        Text('Try again', style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
                      ],
                    ),
                  ),
                ),
              ),
            ] else if (mine && showStatus)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s2),
                child: Text(status, key: Key('chat-status-${m.id}'), style: AppType.caption),
              ),
          ],
        ),
      ),
    );
  }
}

/// The text box and the round Send button at the bottom of a conversation. Solid, not glass: typing never happens on
/// glass.
class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focus,
    required this.bottomGap,
    required this.onChanged,
    required this.onSend,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focus;

  /// Room under the box: the home bar's strip and a little more, or just a little while the keyboard is up.
  final double bottomGap;
  final VoidCallback onChanged;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final bool empty = controller.text.trim().isEmpty;
    return ColoredBox(
      color: AppColors.canvas,
      child: Padding(
        padding: EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s8, AppSpace.s16, bottomGap),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: Container(
                constraints: const BoxConstraints(minHeight: AppCards.sendButton),
                decoration: const ShapeDecoration(
                  color: AppColors.surface,
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.all(Radius.circular(AppCards.sendButton / 2)),
                    side: BorderSide(color: AppColors.fieldBorder),
                  ),
                ),
                child: CupertinoTextField(
                  key: const Key('chat-box'),
                  controller: controller,
                  focusNode: focus,
                  onChanged: (_) => onChanged(),
                  placeholder: 'Message',
                  placeholderStyle: AppType.body.copyWith(color: AppColors.inkTertiary),
                  style: AppType.body,
                  cursorColor: AppColors.brandBlue,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
                  decoration: null,
                ),
              ),
            ),
            const SizedBox(width: AppSpace.s8),
            Semantics(
              button: true,
              enabled: !empty,
              label: 'Send',
              excludeSemantics: true,
              child: GestureDetector(
                key: const Key('chat-send'),
                behavior: HitTestBehavior.opaque,
                onTap: empty ? null : onSend,
                child: SizedBox.square(
                  dimension: AppCards.sendButton,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      // The page's one main action: solid Lander blue (spec 2.4), greyed while the box is empty.
                      color: empty ? AppColors.disabledFill : AppColors.brandBlue,
                      shape: const CircleBorder(),
                    ),
                    child: Icon(
                      AppIcons.send,
                      size: AppMetrics.chromeIcon,
                      color: empty ? AppColors.inkSecondary : AppColors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension<T> on List<T> {
  /// The last item that passes [test], or null.
  T? lastWhereOrNull(bool Function(T item) test) {
    for (int i = length - 1; i >= 0; i--) {
      if (test(this[i])) return this[i];
    }
    return null;
  }
}
