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
// A STATUS LINE (a message nobody typed, which LCM wrote itself: data/chat_message.dart) sits in the thread where a
// bubble would, in its place by time, and scrolls with the messages; but it is no bubble and on neither side: a
// small centred line of plain text on the page itself ([_StatusLine]). Benny, 2026-12-13: "just text that looks
// built into the background ... if you scroll by itll move up with the rest".
//
// In a chat about an item, a quiet banner under the subject chip tells the student who bought it that they may rate
// its seller ("You bought this. Rate <seller>."), and shows their rating after (features/auth/presentation/
// seller_rating_banner.dart). It shows nothing to anyone else. The ask to rate a seller opens the chat with the
// rating sheet ([ConversationScreen.rateSellerOf]).
//
// IN THE STUDENTS' LAPTOP FRAME the conversation is the right-hand pane of Chats' two panes (chats_desk.dart), with
// Chat Archives' list still on screen beside it. Top to bottom of the pane: a header with the other student (their
// disc, name and rating) and what the chat is about, as a link that opens it; the buyer's banner, when there is one;
// the messages, their bubbles kept to a width a line reads well at; and at the pane's foot the text box with a Send
// button as wide as its word. With a keyboard, Enter sends and Shift+Enter starts a new line. Sending, a failed
// message's "Try again", the statuses and every sentence are the phone's own code.
//
// Two things the pane does its own way. The buyer's banner is only as wide as its sentence and its "Rate" (or
// "Change"), against the pane's left edge under the header, so the link stands right after the words and not at the
// far end of a line the width of the pane. And the line between messages says the DAY: the first message of each
// day is always given its line, with the day before the time ("Today, 2:05 PM", "Yesterday, 9:40 AM", "Mon 30 Nov,
// 2:05 AM"; [chatDayAndTime]), and the lines after it that day are the time alone. A chat is read back days later on
// a laptop, and "2:05 AM" alone does not say which night.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart' show HardwareKeyboard, KeyDownEvent, KeyEvent, LogicalKeyboardKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/live_link.dart';
import '../../../core/demo/demo_simulation.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/glass/glass.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/leave_page.dart';
import '../../../core/router/open_route.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/chrome_backing.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/rating_line.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/toast.dart';
import '../../auth/data/people.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/sales.dart';
import '../../auth/presentation/seller_rating_banner.dart';
import '../data/chat_message.dart';
import '../data/conversation.dart';
import '../data/messages_repository.dart';
import '../data/server_chat.dart';
import 'chats_desk.dart';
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

  /// The laptop's two panes only: another conversation was opened in this page's place (a click in the list beside
  /// it). The page is now about that one: it is the one being read, and nothing typed for the other is kept.
  @override
  void didUpdateWidget(ConversationScreen old) {
    super.didUpdateWidget(old);
    if (old.conversationId == widget.conversationId) return;
    _store.viewing = widget.conversationId;
    _text.clear();
    _bannerHeight = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(messagesWritesProvider).markRead(widget.conversationId);
      // The keyboard goes from the list's row to the text box, as it does when a conversation's page first opens.
      if (_laptopKeyboard) _focus.requestFocus();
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
    // Server build: watching the first opens the conversation's live stream and fetches its history; the second says
    // what to show while that stream is down (SDD tables T-uirules, "Live updates", and T-cc1). The demo build opens
    // nothing, and the second is always null.
    ref.watch(conversationLiveProvider(widget.conversationId));
    final LiveTrouble? linkTrouble = ref.watch(conversationLinkTroubleProvider(widget.conversationId));
    // The laptop's two panes: the list stays, and this page fills the pane beside it.
    final bool desk = StudentDesk.of(context);
    if (chat == null && desk) {
      return ChatsDesk(
        openId: widget.conversationId,
        pane: const ChatsDeskMessage(
          key: Key('chat-gone'),
          icon: AppIcons.chatsOff,
          title: 'This chat is not in your archive',
          message: 'You deleted it. The other student keeps their copy until they delete it too.',
        ),
      );
    }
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
    // The listing whose seller the reader may be asked to rate: the item the chat is about, or the listing the other
    // student sold them through their Looking For request. Null: no buyer's banner at all.
    // The practice copy keeps its sales on this phone, so a request chat asks them (the server build's chat names
    // the listing itself; its list of sales here is empty).
    final String? ratesSellerOf = chat.subject.ratesSellerOf ??
        (chat.subject.kind == ChatSubjectKind.lookingFor
            ? saleThroughChat(ref.watch(demoSalesProvider), chatId: chat.id, buyerId: chat.ownerId)
            : null);
    final bool buyerBanner = ratesSellerOf != null;
    if (buyerBanner || desk) _measureBanner();

    // The list is built bottom first (a "reversed" list), so it opens at the newest message and stays there as
    // new ones arrive. Item 0 is the newest message; the last item is the line at the top of the chat.
    final List<ChatMessage> newestFirst = chat.messages.reversed.toList();
    final ChatMessage? lastMine =
        chat.messages.lastWhereOrNull((ChatMessage m) => m.senderId == chat.ownerId && !m.statusLine);

    /// The messages, newest at the bottom. [bubble] is the widest a bubble grows and [side] the margin each side of
    /// the column (null: the phone's own). [top] is the room kept above the first line of the chat. The other
    /// student's rating is that first line on the phone; the laptop's pane has it in its header ([ratingOnTop]).
    Widget messages({required double top, double? bubble, double? side, bool ratingOnTop = true}) => CustomScrollView(
          key: const Key('chat-messages'),
          reverse: true,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: <Widget>[
            const SliverPadding(padding: EdgeInsets.only(bottom: AppSpace.s12)),
            // The list is upside down, so this is the line just above the message box.
            if (linkTrouble != null) SliverToBoxAdapter(child: _LiveTroubleLine(linkTrouble)),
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
                  // After a gap; and in the laptop's pane, whose line says the day, wherever the day changes.
                  showTime: above == null ||
                      m.at.difference(above.at) > chatTimeGap ||
                      (bubble != null && !_sameDay(m.at, above.at)),
                  showDay: bubble != null && (above == null || !_sameDay(m.at, above.at)),
                  showStatus: m.id == lastMine?.id,
                  now: now,
                  onRetry: () => _retry(m),
                  maxWidth: bubble,
                  side: side,
                );
              },
            ),
            if (simulated)
              SliverToBoxAdapter(
                child: _SimulatedNote(name: chat.peerName, repliesOn: repliesOn),
              ),
            // The list is upside down, so this sits above the demo note: the first line of the chat.
            if (peerRating != null && ratingOnTop)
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
            SliverPadding(padding: EdgeInsets.only(top: top)),
          ],
        );

    if (desk) {
      final double gutter = deskGutter(context);
      return ChatsDesk(
        openId: chat.id,
        // Keyed by the conversation: going to another one starts the pane afresh (its place in the messages, the
        // buyer's banner), while the list beside it stays as it is.
        pane: Column(
          key: ValueKey<String>('chat-pane-${chat.id}'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _DeskHeader(chat: chat, rating: peerRating),
            const SizedBox(height: 1, child: ColoredBox(color: AppColors.separator)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // The buyer's banner stays in the pane, over the messages: nothing for anyone who did not buy the
                  // item.
                  if (buyerBanner)
                    KeyedSubtree(
                      key: _bannerBox,
                      // As wide as its sentence and its link, no wider (and never wider than the pane, where the
                      // sentence takes a second line): the banner puts its link at its own right end, so a banner
                      // the width of the pane left "Rate" hundreds of points from the words it belongs to.
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: IntrinsicWidth(
                          child: SellerRatingBanner(
                            listingId: ratesSellerOf,
                            keyPrefix: 'chat-seller-rating',
                            openRating: widget.rateSellerOf == ratesSellerOf,
                            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, 0),
                            // Its toast floats a little above the message box at the pane's foot.
                            toastGap: _composerHeight + gutter + AppSpace.s8,
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints room) => messages(
                        top: AppSpace.s8,
                        ratingOnTop: false,
                        // A bubble: most of the pane, but never a line too long to read.
                        bubble: math.min(room.maxWidth * _DeskPane.bubbleShare, _DeskPane.bubbleMost),
                        // In a very wide pane the two sides of the chat stay within reach of each other.
                        side: math.max(AppSpace.s20, (room.maxWidth - _DeskPane.columnMost) / 2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 1, child: ColoredBox(color: AppColors.separator)),
            _DeskComposer(
              key: _composerBox,
              controller: _text,
              focus: _focus,
              onChanged: () => setState(() {}),
              onSend: _send,
            ),
          ],
        ),
      );
    }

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
          if (buyerBanner)
            Positioned(
              top: subjectRowBottom,
              left: 0,
              right: 0,
              child: KeyedSubtree(
                key: _bannerBox,
                child: SellerRatingBanner(
                  listingId: ratesSellerOf,
                  keyPrefix: 'chat-seller-rating',
                  openRating: widget.rateSellerOf == ratesSellerOf,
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
            Expanded(child: messages(top: subjectRowBottom + _bannerHeight + AppSpace.s8)),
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

/// The day and the time of [at], seen from [now], for the line over a day's first message in the laptop's pane:
/// "Today, 2:05 PM", "Yesterday, 9:40 AM", then the day with its weekday ("Mon 30 Nov, 2:05 AM"), and with its year
/// once that is not this year ("Mon 30 Nov 2025, 2:05 AM").
String chatDayAndTime(DateTime at, DateTime now) {
  final String time = chatClockTime(at);
  final int daysAgo = DateTime(now.year, now.month, now.day).difference(DateTime(at.year, at.month, at.day)).inDays;
  if (daysAgo == 0) return 'Today, $time';
  if (daysAgo == 1) return 'Yesterday, $time';
  const List<String> weekdays = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final String day = '${weekdays[at.weekday - 1]} ${shortDay(at)}';
  return at.year == now.year ? '$day, $time' : '$day ${at.year}, $time';
}

/// True when [a] and [b] are moments of the same day.
bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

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
      ChatSubjectKind.other => subject.icon ?? AppIcons.about,
    };
    return Semantics(
      button: true,
      label: 'About ${subjectLine(subject)}. Opens it.',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('chat-subject'),
        behavior: HitTestBehavior.opaque,
        onTap: () => openRoute(GoRouter.of(context), subject.route),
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
/// none sent meanwhile is missed, because the app then asks for everything newer than the last message it holds. On a
/// network that blocks live connections for good it says that instead.
class _LiveTroubleLine extends StatelessWidget {
  const _LiveTroubleLine(this.trouble);

  final LiveTrouble trouble;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const Key('chat-reconnecting'),
      padding: const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s8, AppSpace.gutter, AppSpace.s4),
      child: Semantics(
        liveRegion: true,
        child: Text(
          switch (trouble) {
            LiveTrouble.reconnecting => 'Reconnecting… New messages show as soon as the connection is back.',
            LiveTrouble.unavailable =>
              'Live updates are unavailable on this network. Reload to see new\u00A0messages.',
          },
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
    this.showDay = false,
    this.maxWidth,
    this.side,
    super.key,
  });

  final ChatMessage message;
  final bool mine;
  final bool showTime;

  /// The laptop's pane only: true for the first message of its day, whose line says the day before the time.
  final bool showDay;

  /// The widest the bubble grows. Null: the phone's share of the screen's width.
  final double? maxWidth;

  /// The margin each side of the message. Null: the phone's.
  final double? side;

  /// True for the student's own latest message, the one whose "Sending…" or "Sent" is shown.
  final bool showStatus;
  final DateTime now;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ChatMessage m = message;
    if (m.statusLine) {
      return _StatusLine(
        key: Key('chat-status-line-${m.id}'),
        message: m,
        // Its own words say when ("Claimed 6:42 PM"), so it gets no time line of its own; in the laptop's pane the
        // first line of a day still says which day.
        dayLine: showDay ? chatDayAndTime(m.at, now) : null,
        side: side,
      );
    }
    final bool failed = m.status == MessageStatus.failed;
    // The laptop's pane says how wide a bubble may be; the phone's is a share of the screen.
    final bool pane = this.maxWidth != null;
    final double maxWidth = this.maxWidth ?? MediaQuery.sizeOf(context).width * AppCards.bubbleMaxShare;
    // In the pane the words are set a size smaller, as the rest of that pane is.
    final TextStyle words = pane ? AppType.subhead.copyWith(color: AppColors.ink) : AppType.body;
    final String status = switch (m.status) {
      MessageStatus.sending => 'Sending…',
      MessageStatus.sent => 'Sent',
      MessageStatus.failed => 'Not sent',
    };

    final Widget bubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s8),
      decoration: ShapeDecoration(
        // The pane is white, where the phone's white bubble would not show: there the other student's is the page's
        // pale colour (still with its hairline).
        color: mine ? AppColors.bubbleMine : (pane ? AppColors.canvas : AppColors.bubbleTheirs),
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
          Text(m.text, style: words),
        ],
      ),
    );

    // The message is read as one sentence; a failed one's reason and its "Try again" are read after it, on their own
    // (2026-12-17: they were inside the sentence's group, so a screen reader never reached "Try again").
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: side ?? AppSpace.gutter, vertical: AppSpace.s2),
      child: Column(
        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            // No "." added after a message that already ends a sentence (round 4 R14).
            label: spokenJoin(
              <String>[
                '${mine ? 'You' : 'They'} wrote: ${m.text}',
                chatTimeSpoken(m.at, now),
                if (mine && (showStatus || failed)) status,
              ],
              closed: true,
            ),
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: <Widget>[
                if (showTime)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s12, bottom: AppSpace.s8),
                    child: Center(
                      child: Text(
                        // In the laptop's pane a day's first line says the day too; the phone's line is the time
                        // alone, as it was.
                        showDay ? chatDayAndTime(m.at, now) : chatClockTime(m.at),
                        key: Key('chat-time-${m.id}'),
                        style: AppType.footnote,
                      ),
                    ),
                  ),
                bubble,
              ],
            ),
          ),
          if (failed) ...<Widget>[
            const SizedBox(height: AppSpace.s4),
            ErrorLine(
              Failed(m.failure ?? FailureReason.noConnection).sentence('Not sent'),
              key: Key('chat-failed-${m.id}'),
            ),
            Semantics(
              container: true,
              button: true,
              label: 'Try again',
              // The press itself, so a screen reader's double tap sends it again (the words under it are left out).
              onTap: onRetry,
              excludeSemantics: true,
              child: GestureDetector(
                key: Key('chat-retry-${m.id}'),
                behavior: HitTestBehavior.opaque,
                onTap: onRetry,
                // A stop for the Tab key, pressed by Enter and Space, with the ring while the keyboard is on it.
                child: KeyboardReach(
                  onPressed: onRetry,
                  ringRadius: AppRadius.thumb,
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
            ),
          ] else if (mine && showStatus)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s2),
              // Said already, at the end of the message's sentence.
              child: ExcludeSemantics(
                child: Text(status, key: Key('chat-status-${m.id}'), style: AppType.caption),
              ),
            ),
        ],
      ),
    );
  }
}

/// A status line in the thread: words LCM wrote itself (data/chat_message.dart), so no bubble and no side. A small
/// centred line of plain text on the page, in its place among the messages, scrolling with them.
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.message, this.dayLine, this.side, super.key});

  final ChatMessage message;

  /// The laptop's pane only: the day and time over a day's first line, or null.
  final String? dayLine;

  /// The margin each side of the thread. Null: the phone's.
  final double? side;

  /// The widest the line runs, so it stays a short centred line in a wide pane.
  static const double mostWidth = 440;

  @override
  Widget build(BuildContext context) {
    final String? day = dayLine;
    return Padding(
      // Wider margins than a bubble's, so the line never reaches either side of the thread.
      padding: EdgeInsets.symmetric(horizontal: (side ?? AppSpace.gutter) + AppSpace.s20, vertical: AppSpace.s2),
      child: Column(
        children: <Widget>[
          if (day != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s12),
              child: Text(day, key: Key('chat-time-${message.id}'), style: AppType.footnote),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: mostWidth),
              child: Text(message.text, textAlign: TextAlign.center, style: AppType.footnote),
            ),
          ),
        ],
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

/// True on a computer with a keyboard of its own (a Mac, Windows, Linux), false on a phone or a tablet. There the
/// laptop's text box takes the keyboard by itself; on a tablet it waits to be touched, so the on-screen keyboard
/// does not jump up over the chat.
bool get _laptopKeyboard => switch (defaultTargetPlatform) {
      TargetPlatform.macOS || TargetPlatform.windows || TargetPlatform.linux => true,
      TargetPlatform.iOS || TargetPlatform.android || TargetPlatform.fuchsia => false,
    };

/// The sizes of the laptop's pane.
abstract final class _DeskPane {
  /// A bubble takes at most this share of the pane's width, and never more than [bubbleMost] points.
  static const double bubbleShare = 0.72;
  static const double bubbleMost = 520;

  /// The widest the column of messages (and the text box under it) runs, in the middle of a very wide pane.
  static const double columnMost = 880;

  /// The other student's disc in the header.
  static const double avatar = 40;

  /// The text box: one line tall at rest, growing to this many as more is typed.
  static const int boxLines = 6;
}

/// The head of the laptop's pane: who the conversation is with (their disc, name and rating) and, under the name,
/// what it is about, as a link that opens it.
class _DeskHeader extends StatelessWidget {
  const _DeskHeader({required this.chat, required this.rating});

  final Conversation chat;
  final RatingSummary? rating;

  @override
  Widget build(BuildContext context) {
    final RatingSummary? rating = this.rating;
    final ChatSubject subject = chat.subject;
    final IconData icon = switch (subject.kind) {
      ChatSubjectKind.item => AppIcons.items,
      ChatSubjectKind.service => AppIcons.services,
      ChatSubjectKind.lookingFor => AppIcons.bountiesOff,
      ChatSubjectKind.other => subject.icon ?? AppIcons.about,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
      child: Row(
        children: <Widget>[
          ExcludeSemantics(
            child: AccountAvatar(initials: initialsFromName(chat.peerName), size: _DeskPane.avatar),
          ),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // Wrap, not Row: in a narrow pane a long name keeps its line and the rating drops under it.
                Wrap(
                  spacing: AppSpace.s12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Semantics(
                      header: true,
                      child: Text(chat.peerName, key: const Key('chat-peer-name'), style: AppType.headline),
                    ),
                    if (rating != null)
                      RatingLine(key: const Key('chat-peer-rating'), words: rating.words, spoken: rating.spoken),
                  ],
                ),
                const SizedBox(height: AppSpace.s2),
                // What the conversation is about (SRS 4.1.3): the phone's chip, here a link under the name. Set
                // back by its own inner margin, so its words start under the name.
                Transform.translate(
                  offset: const Offset(-AppSpace.s8, 0),
                  child: DeskPressable(
                    key: const Key('chat-subject'),
                    onTap: () => openRoute(GoRouter.of(context), subject.route),
                    semantics: 'About ${subjectLine(subject)}. Opens it.',
                    ringRadius: AppRadius.tag,
                    builder: (BuildContext context, DeskStates s) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s2),
                      decoration: ShapeDecoration(
                        color: s.pressed
                            ? AppColors.surfaceSunken
                            : (s.hovered ? AppColors.quietFill : AppColors.transparent),
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(AppRadius.tag)),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(icon, size: AppSpace.s16, color: AppColors.brandBlueBright),
                          const SizedBox(width: AppSpace.s4 + AppSpace.s2),
                          Flexible(
                            child: Text(
                              subjectLine(subject),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.footnoteStrong.copyWith(color: AppColors.brandBlueBright),
                            ),
                          ),
                          const SizedBox(width: AppSpace.s2),
                          const Icon(AppIcons.chevron, size: AppSpace.s16, color: AppColors.brandBlueBright),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The text box and "Send" at the foot of the laptop's pane. The box is one line tall and grows as more is typed;
/// its outline darkens under the mouse and turns bright blue while it is being typed in, as the dashboards' boxes do.
///
/// With a keyboard: ENTER SENDS, and Shift+Enter starts a new line (the phone's Return key starts a new line, and its
/// round button sends). Enter is left alone while a keyboard for another script is still putting a word together.
/// On a laptop the box takes the keyboard as soon as the conversation opens, so an answer can be typed at once; on a
/// tablet it waits to be touched, so the on-screen keyboard does not jump up over the chat.
class _DeskComposer extends StatefulWidget {
  const _DeskComposer({
    required this.controller,
    required this.focus,
    required this.onChanged,
    required this.onSend,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final VoidCallback onChanged;
  final VoidCallback onSend;

  @override
  State<_DeskComposer> createState() => _DeskComposerState();
}

class _DeskComposerState extends State<_DeskComposer> {
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    widget.focus.addListener(_redraw);
  }

  @override
  void dispose() {
    widget.focus.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    final bool enter =
        event.logicalKey == LogicalKeyboardKey.enter || event.logicalKey == LogicalKeyboardKey.numpadEnter;
    if (event is! KeyDownEvent || !enter) return KeyEventResult.ignored;
    // Shift+Enter is the box's own: a new line. So is Enter while a word is still being put together.
    if (HardwareKeyboard.instance.isShiftPressed || widget.controller.value.composing.isValid) {
      return KeyEventResult.ignored;
    }
    // Enter with nothing typed does nothing, and adds no empty line either.
    if (widget.controller.text.trim().isNotEmpty) widget.onSend();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final bool empty = widget.controller.text.trim().isEmpty;
    final bool typing = widget.focus.hasFocus;
    final BorderSide outline = typing
        ? const BorderSide(color: AppColors.brandBlueBright, width: AppDesk.focusRing)
        : BorderSide(color: _hovered ? AppColors.inkSecondary : AppColors.fieldBorder);
    return ColoredBox(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _DeskPane.columnMost),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Expanded(
                  child: MouseRegion(
                    onEnter: (_) => setState(() => _hovered = true),
                    onExit: (_) => setState(() => _hovered = false),
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: AppColors.surface,
                        shape: RoundedSuperellipseBorder(
                          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.field)),
                          side: outline,
                        ),
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: DeskButton.dialogHeight),
                        child: Focus(
                          // Hears the keys before the box does, so Enter can send instead of starting a line.
                          canRequestFocus: false,
                          skipTraversal: true,
                          onKeyEvent: _key,
                          child: CupertinoTextField(
                            key: const Key('chat-box'),
                            controller: widget.controller,
                            focusNode: widget.focus,
                            autofocus: _laptopKeyboard,
                            onChanged: (_) => widget.onChanged(),
                            placeholder: 'Message',
                            placeholderStyle: AppType.subhead.copyWith(color: AppColors.inkTertiary),
                            style: AppType.subhead.copyWith(color: AppColors.ink),
                            cursorColor: AppColors.brandBlue,
                            minLines: 1,
                            maxLines: _DeskPane.boxLines,
                            textCapitalization: TextCapitalization.sentences,
                            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
                            // No box of its own: the white box around it is the box.
                            decoration: null,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.s12),
                // The pane's one main action: solid Lander blue (spec 2.4), greyed while the box is empty.
                DeskButton(
                  key: const Key('chat-send'),
                  label: 'Send',
                  kind: DeskButtonKind.filled,
                  height: DeskButton.dialogHeight,
                  tooltip: 'Enter sends. Shift+Enter starts a new line.',
                  onTap: empty ? null : widget.onSend,
                ),
              ],
            ),
          ),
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
