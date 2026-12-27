// "N students are looking for this": what a seller is shown when the listing they posted may answer open Looking For
// requests of other students (features/bounties/data/request_matches.dart), with one tap to message each of them.
//
// TWO WAYS IN, ONE LIST.
//   - Right after a NEW listing is posted, its own page opens as it always did, and that IS the confirmation; once
//     the page has arrived, the list opens over it by itself, once. Posting is never held up by it: the listing was
//     already posted, the list is asked for afterwards, and if nobody is looking, or the asking fails, nothing is
//     shown at all.
//   - Because that list appears once and "Not now" closes it, the seller's own listing page keeps a QUIET LINE,
//     "2 students may be looking for this", which opens the same list again. It is asked for when the page opens,
//     and shows nothing when there are none.
// Both are [LookingForThisLine]: the line, and (when the page says the listing was just posted) the opening by itself.
// The page knows nothing of requests: the router hands it the line (AGENTS.md rule 7), and the page tells the line a
// listing's id and title, nothing more.
//
// THE LIST ([LookingForThisSheet]). Each request shows who asked, what they asked for, one line of its details and
// the most they would pay, and ONE action: "Message <name>". That opens the app's message sheet with a short first
// line already written that names the listing, for the seller to change or send as it is. Sending goes through the
// claim path (bounty_writes.dart, [LookingForWrites.claim]): answering a request IS its first chat message. When the
// message sheet closes the list comes back, and the row now says "Message sent" and offers "Open chat". A request the
// seller answered before says "You already messaged them". "Not now" closes the list ("Done" once a message went).
//
// On a phone the list is a sheet from the bottom, as tall as what it holds; in a laptop-width window (1024 and wider)
// it is a dialog in the middle of the window, its buttons as wide as their words (the dashboards' dialog).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_simulation.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/message_sheet.dart';
import '../../../core/widgets/sheet_measure.dart';
import '../../../core/widgets/student_desk.dart';
import '../../messages/data/conversation.dart';
import '../../messages/data/messages_repository.dart';
import '../../messages/presentation/message_someone.dart';
import '../data/bounty.dart';
import '../data/bounty_chat.dart';
import '../data/bounty_writes.dart';
import '../data/practice_match_alerts.dart';
import '../data/request_matches.dart';
import 'sheet_row_action.dart';

/// What the line on the seller's page says: "One student may be looking for this", "3 students may be looking for
/// this". "May": the match is LCM's guess.
String lookingForThisLineWords(int count) =>
    count == 1 ? 'One student may be looking for this' : '$count students may be looking for this';

/// The list's title: "One student is looking for this", "3 students are looking for this".
String lookingForThisTitle(int count) =>
    count == 1 ? 'One student is looking for this' : '$count students are looking for this';

/// The sentence under the title. [justPosted]: the list opened by itself after posting, so it first says the post
/// went through. [allAnswered]: the seller has messaged every student on the list, so it no longer asks them to.
String lookingForThisWords(
  AnswerableThing thing,
  int count, {
  required bool justPosted,
  bool allAnswered = false,
}) {
  final String what = thing.kind == BountyKind.item ? 'listing' : 'service';
  final String who = count == 1 ? 'this student' : 'these students';
  final String next = allAnswered
      ? (count == 1 ? 'You have messaged them.' : 'You have messaged all of them.')
      : (count == 1 ? 'Message them to offer it.' : 'Message any of them to offer it.');
  return justPosted
      ? 'Your $what is posted. It may be what $who asked for on the Bounty Board. $next'
      : 'Your $what may be what $who asked for on the Bounty Board. $next';
}

/// The first line of the seller's message, already in the box: it names the thing, and asks.
String offerWordsFor(AnswerableThing thing) => thing.kind == BountyKind.item
    ? 'Hi, I have “${thing.title}” listed on LCM. Is it what you are looking for?'
    : 'Hi, I run “${thing.title}” on LCM. Is it what you are looking for?';

/// The line for a LISTING, in the shape its page asks for (listings/presentation/listing_detail_screen.dart): the
/// router hands the page this function, and the page calls it with the listing's id, title and description.
Widget listingRequestsLine({
  required String id,
  required String title,
  required String details,
  required bool announce,
  required VoidCallback onAnnounced,
  required EdgeInsets padding,
}) =>
    LookingForThisLine(
      key: ValueKey<String>('requests-for-$id'),
      thing: (kind: BountyKind.item, id: id, title: title, details: details),
      announce: announce,
      onAnnounced: onAnnounced,
      padding: padding,
    );

/// The line for a SERVICE, on its owner's own look at its page (businesses/presentation/business_flyer.dart), handed over
/// the same way. It never opens by itself: a service comes onto the board when staff approve it, not when its owner is
/// looking.
Widget serviceRequestsLine({
  required String id,
  required String name,
  required String details,
  required EdgeInsets padding,
}) =>
    LookingForThisLine(
      key: ValueKey<String>('requests-for-$id'),
      thing: (kind: BountyKind.service, id: id, title: name, details: details),
      padding: padding,
    );

/// The quiet line on the seller's own page, and the list it opens. See the top of this file.
class LookingForThisLine extends ConsumerStatefulWidget {
  const LookingForThisLine({
    required this.thing,
    this.announce = false,
    this.onAnnounced,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  /// The student's own listing (or service), as plain values.
  final AnswerableThing thing;

  /// True when the thing was posted a moment ago: the list then opens by itself once, when there is anyone on it.
  final bool announce;

  /// Called when the list has opened by itself, so the page stops asking for that.
  final VoidCallback? onAnnounced;

  /// Around the line when it shows. When there is nobody looking the line takes no room at all, margin included.
  final EdgeInsets padding;

  @override
  ConsumerState<LookingForThisLine> createState() => _LookingForThisLineState();
}

class _LookingForThisLineState extends ConsumerState<LookingForThisLine> {
  /// The chats begun from the list while this page is open: the request's id, and the conversation its message is in.
  final Map<String, String> _sent = <String, String>{};

  /// True once the list has opened by itself (or is about to): it does so once.
  bool _announced = false;

  /// True while the list or its message sheet is open, so a second tap opens nothing twice.
  bool _open = false;

  /// The page this line sits on, and its arrival (a slide or a fade) while the list waits for that to end.
  ModalRoute<Object?>? _page;
  Animation<double>? _arriving;

  @override
  void initState() {
    super.initState();
    // The practice copy: the students whose requests it may answer hear of it (the server does this by itself).
    if (widget.announce && !usesServer) unawaited(ref.read(practiceMatchAlertsProvider).posted(widget.thing));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _page = ModalRoute.of(context);
  }

  @override
  void dispose() {
    _arriving?.removeStatusListener(_arrived);
    super.dispose();
  }

  /// Opens the list by itself once the page it sits on has arrived, so the seller first sees the listing they posted.
  void _announceWhenArrived() {
    final Animation<double>? arriving = _page?.animation;
    if (arriving == null || arriving.isCompleted) {
      _announce();
      return;
    }
    _arriving = arriving..addStatusListener(_arrived);
  }

  void _arrived(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _arriving?.removeStatusListener(_arrived);
    _arriving = null;
    _announce();
  }

  /// The list, opened by itself. Not when the seller has already moved on (another page or a sheet is over this one
  /// by the time the answer came): the list never lands on top of something else, and the line stays for later.
  void _announce() {
    if (!mounted || !(_page?.isCurrent ?? true)) return;
    unawaited(_show(justPosted: true));
  }

  /// Shows the list; a row's message button closes it for the message sheet, and it comes back when that closes.
  Future<void> _show({required bool justPosted}) async {
    if (_open) return;
    // The list as it stands now: the rows keep their places while the seller works down them.
    final List<RequestMatch> matches =
        ref.read(requestMatchesProvider(widget.thing)).value ?? const <RequestMatch>[];
    if (matches.isEmpty) return;
    _open = true;
    final int sentBefore = _sent.length;
    try {
      while (true) {
        if (!mounted) return;
        final RequestsChoice? choice = await showLookingForThisSheet(
          context,
          thing: widget.thing,
          matches: matches,
          sent: Map<String, String>.unmodifiable(_sent),
          justPosted: justPosted,
        );
        if (!mounted || choice == null) return;
        final String? chat = choice.chatId;
        if (chat != null) {
          unawaited(context.push(RoutePaths.chat(chat)));
          return;
        }
        final RequestMatch? match = choice.match;
        if (match == null || !await _message(match)) return;
      }
    } finally {
      _open = false;
      // The server build: asked again, so the next opening knows which requests were answered. (The practice copy's
      // answer follows its own requests.)
      if (usesServer && mounted && _sent.length != sentBefore) {
        ref.invalidate(requestMatchesProvider(widget.thing));
      }
    }
  }

  /// The message sheet to the student who asked, with the line that names the thing already written. Send claims
  /// the request with those words. True when the list should come back: the sheet was closed (sent or not); false
  /// when the seller went on to the chat.
  Future<bool> _message(RequestMatch match) async {
    final Bounty b = match.request;
    final GoRouter router = GoRouter.of(context);
    final LookingForWrites writes = ref.read(lookingForWritesProvider);
    playHaptic(ref, Haptic.medium);
    bool wentToChat = false;
    await showMessageSheet(
      context,
      to: b.ownerName,
      about: subjectLine(bountyChatSubject(b)),
      note: usesServer
          ? '${b.ownerName} gets your message on LCM. Their answer shows in your Chats.'
          : demoPeerNote(
              b.ownerId,
              b.ownerName,
              repliesOn: ref.read(simulatedStudentsProvider),
              laptop: isDesktopWidth(context),
            ),
      initialText: offerWordsFor(widget.thing),
      onSend: (String text) async {
        final Outcome outcome = await writes.claim(b.id, text: text);
        if (outcome case Succeeded(:final String id?)) _sent[b.id] = id;
        return outcome;
      },
      onOpenChat: (String id) {
        wentToChat = true;
        unawaited(router.push(RoutePaths.chat(id)));
      },
    );
    return mounted && !wentToChat;
  }

  @override
  Widget build(BuildContext context) {
    final List<RequestMatch> matches =
        ref.watch(requestMatchesProvider(widget.thing)).value ?? const <RequestMatch>[];
    // Nobody looking, still asking, or the asking failed: no line, and no room kept for one.
    if (matches.isEmpty) return const SizedBox.shrink();
    if (widget.announce && !_announced) {
      _announced = true;
      // After this frame: a sheet may not be opened while the page is still being drawn.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onAnnounced?.call();
        _announceWhenArrived();
      });
    }
    final String words = lookingForThisLineWords(matches.length);
    void open() {
      playHaptic(ref, Haptic.selection);
      unawaited(_show(justPosted: false));
    }

    return Padding(
      padding: widget.padding,
      child: Align(
        alignment: Alignment.centerLeft,
        child: StudentDesk.of(context)
            // The laptop: a quiet button, as wide as its words.
            ? DeskButton(
                key: const Key('requests-line'),
                label: words,
                icon: AppIcons.lookingFor,
                semantics: '$words. Opens the list',
                onTap: open,
              )
            : Semantics(
                button: true,
                label: '$words. Opens the list',
                excludeSemantics: true,
                child: GestureDetector(
                  key: const Key('requests-line'),
                  behavior: HitTestBehavior.opaque,
                  onTap: open,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(AppIcons.lookingFor, size: AppMetrics.discIcon, color: AppColors.brandBlueBright),
                        const SizedBox(width: AppSpace.s8),
                        Flexible(
                          child: Text(
                            words,
                            style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright),
                          ),
                        ),
                        const SizedBox(width: AppSpace.s2),
                        const Icon(AppIcons.chevron, size: AppMetrics.discIcon, color: AppColors.brandBlueBright),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// What the seller chose on the list: to message the student who posted [match], or to open the chat [chatId] with
/// one they already messaged.
@immutable
class RequestsChoice {
  const RequestsChoice.message(RequestMatch this.match) : chatId = null;
  const RequestsChoice.openChat(String this.chatId) : match = null;

  final RequestMatch? match;
  final String? chatId;
}

/// Opens the list of [matches] for [thing]. [sent]: the requests messaged from this list already (request id to
/// conversation id). Completes with what the seller chose, or null for "Not now" (or the list closed).
Future<RequestsChoice?> showLookingForThisSheet(
  BuildContext context, {
  required AnswerableThing thing,
  required List<RequestMatch> matches,
  Map<String, String> sent = const <String, String>{},
  bool justPosted = false,
}) {
  Widget sheet(BuildContext sheetContext) => LookingForThisSheet(
        thing: thing,
        matches: matches,
        sent: sent,
        justPosted: justPosted,
        onChoose: (RequestsChoice choice) => Navigator.of(sheetContext).pop(choice),
        onClose: () => Navigator.of(sheetContext).pop(),
      );
  // In a laptop-width window: a dialog in the middle of it.
  if (isDesktopWidth(context)) return showDeskDialog<RequestsChoice>(context, builder: sheet);
  return showLcmGlassSheet<RequestsChoice>(
    context: context,
    halfHeight: LookingForThisSheet.restingHeight(
      context,
      thing: thing,
      matches: matches,
      sent: sent,
      justPosted: justPosted,
    ),
    builder: sheet,
  );
}

class LookingForThisSheet extends ConsumerWidget {
  const LookingForThisSheet({
    required this.thing,
    required this.matches,
    required this.onChoose,
    required this.onClose,
    this.sent = const <String, String>{},
    this.justPosted = false,
    super.key,
  });

  final AnswerableThing thing;
  final List<RequestMatch> matches;
  final Map<String, String> sent;
  final bool justPosted;
  final ValueChanged<RequestsChoice> onChoose;
  final VoidCallback onClose;

  /// The height the phone's sheet rests at: about what it holds ([SheetMeasure]), so one request is not a tall sheet
  /// that is mostly empty, and five still leave "Not now" in view (the rows scroll above it).
  static double restingHeight(
    BuildContext context, {
    required AnswerableThing thing,
    required List<RequestMatch> matches,
    required Map<String, String> sent,
    required bool justPosted,
  }) {
    final SheetMeasure m = SheetMeasure(context);
    // A row's words run beside the avatar, inside the row's own margins.
    final double wordsWidth = m.width - 2 * AppSpace.s16 - _RequestRow.textInset + AppSpace.s16;
    double rows = 0;
    for (final RequestMatch match in matches) {
      final bool answered = match.claimedByMe || sent.containsKey(match.request.id);
      final double title = m.text(match.request.title, AppType.subheadStrong, width: wordsWidth);
      rows += AppSpace.s12 +
          (title > 2 * m.line(AppType.subheadStrong) ? 2 * m.line(AppType.subheadStrong) : title) +
          2 * m.line(AppType.footnote) +
          (answered ? AppSpace.s4 + m.line(AppType.footnoteStrong) : 0) +
          AppMetrics.minTapTarget +
          AppSpace.s4 +
          1;
    }
    final double content = AppSpace.s20 +
        AppSpace.s16 +
        m.text(lookingForThisTitle(matches.length), AppType.title3) +
        AppSpace.s8 +
        m.text(lookingForThisWords(thing, matches.length, justPosted: justPosted), AppType.subhead) +
        AppSpace.s16 +
        rows +
        AppSpace.s12 +
        AppMetrics.minTapTarget +
        AppSpace.s24;
    return m.restingHeight(content);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final int n = matches.length;
    // True in the laptop's dialog: no drag handle to stay clear of, buttons for a mouse.
    final bool dialog = DashDesktop.of(context);
    // The seller's chats about these requests, for "Open chat" beside one they answered before.
    final List<Conversation> chats = ref.watch(chatArchiveProvider).all;
    String? chatAbout(Bounty b) =>
        sent[b.id] ??
        chats
            .where((Conversation c) => c.subject.kind == ChatSubjectKind.lookingFor && c.subject.id == b.id)
            .firstOrNull
            ?.id;

    final Widget rows = Column(
      children: <Widget>[
        for (int i = 0; i < n; i++) ...<Widget>[
          if (i > 0)
            const Padding(
              padding: EdgeInsets.only(left: _RequestRow.textInset),
              child: SizedBox(height: 1, width: double.infinity, child: ColoredBox(color: AppColors.separator)),
            ),
          _RequestRow(
            match: matches[i],
            sentNow: sent.containsKey(matches[i].request.id),
            chatId: chatAbout(matches[i].request),
            onMessage: () => onChoose(RequestsChoice.message(matches[i])),
            onOpenChat: (String id) => onChoose(RequestsChoice.openChat(id)),
          ),
        ],
      ],
    );
    // What scrolls: the title, the sentence and the rows. The button under it never does.
    final Widget top = SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(header: true, child: Text(lookingForThisTitle(n), style: AppType.title3)),
          const SizedBox(height: AppSpace.s8),
          Text(
            lookingForThisWords(
              thing,
              n,
              justPosted: justPosted,
              allAnswered: matches.every((RequestMatch m) => m.claimedByMe || sent.containsKey(m.request.id)),
            ),
            key: const Key('requests-words'),
            style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
          ),
          const SizedBox(height: AppSpace.s16),
          if (dialog)
            // The dialog is white itself, so there the rows sit on the page's pale colour.
            ClipRSuperellipse(
              borderRadius: const BorderRadius.all(Radius.circular(AppRadius.panel)),
              child: ColoredBox(color: AppColors.canvas, child: rows),
            )
          else
            DecoratedBox(
              decoration: const ShapeDecoration(
                color: AppColors.surface,
                shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
              ),
              child: rows,
            ),
        ],
      ),
    );
    // "Not now" until a message went from this list; after that there is nothing put off, so it says "Done".
    final String closeWords = sent.isEmpty ? 'Not now' : 'Done';
    return Padding(
      key: const Key('requests-for-this'),
      // The top 20 points of a sheet hold its drag handle.
      padding: dialog
          ? const EdgeInsets.all(AppDesk.dialogPadding)
          : const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Flexible(child: top),
          SizedBox(height: dialog ? AppSpace.s24 : AppSpace.s12),
          if (dialog)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                DeskButton(
                  key: const Key('requests-not-now'),
                  label: closeWords,
                  kind: DeskButtonKind.plain,
                  height: DeskButton.dialogHeight,
                  onTap: onClose,
                ),
              ],
            )
          else
            Semantics(
              button: true,
              label: closeWords,
              excludeSemantics: true,
              child: GestureDetector(
                key: const Key('requests-not-now'),
                behavior: HitTestBehavior.opaque,
                onTap: onClose,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                  child: Center(
                    child: Text(
                      closeWords,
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

/// One request: who asked (their initials in a disc), what they asked for, one line of its details, the most they
/// would pay and their name; then whether the seller has messaged them, and the one action.
class _RequestRow extends StatelessWidget {
  const _RequestRow({
    required this.match,
    required this.sentNow,
    required this.chatId,
    required this.onMessage,
    required this.onOpenChat,
  });

  final RequestMatch match;

  /// True when the seller messaged this student from the list a moment ago.
  final bool sentNow;

  /// The seller's chat about this request, when there is one to open.
  final String? chatId;
  final VoidCallback onMessage;
  final ValueChanged<String> onOpenChat;

  /// Where the row's words start: the row's margin, the disc and the gap after it.
  static const double textInset = AppSpace.s16 + 40 + AppSpace.s12;

  @override
  Widget build(BuildContext context) {
    final Bounty b = match.request;
    final bool answered = sentNow || match.claimedByMe;
    final String? chat = chatId;
    // The laptop's small button has no tap area around it, as the phone's pill has: it gets the room as a gap.
    final bool dialog = DashDesktop.of(context);
    return Padding(
      key: Key('request-match-${b.id}'),
      padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s12, AppSpace.s16, AppSpace.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ExcludeSemantics(child: AccountAvatar(initials: initialsFromName(b.ownerName), size: 40)),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(b.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppType.subheadStrong),
                      Text(b.details, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.footnote),
                      Text(
                        '${b.budgetWords} · Asked by ${b.ownerName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.footnote.copyWith(color: AppColors.ink),
                      ),
                    ],
                  ),
                ),
                if (answered) ...<Widget>[
                  const SizedBox(height: AppSpace.s4),
                  Row(
                    key: Key('request-match-sent-${b.id}'),
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(AppIcons.done, size: AppSpace.s16, color: AppColors.success),
                      const SizedBox(width: AppSpace.s4),
                      Flexible(
                        child: Text(
                          sentNow ? 'Message sent' : 'You already messaged them',
                          style: AppType.footnoteStrong.copyWith(color: AppColors.success),
                        ),
                      ),
                    ],
                  ),
                ],
                if (dialog) const SizedBox(height: AppSpace.s8),
                if (!answered)
                  SheetRowAction(
                    key: Key('request-match-message-${b.id}'),
                    label: 'Message ${b.ownerName}',
                    icon: AppIcons.message,
                    semantics: 'Message ${b.ownerName} about ${b.title}',
                    onTap: onMessage,
                  )
                else if (chat != null)
                  SheetRowAction(
                    key: Key('request-match-chat-${b.id}'),
                    label: 'Open chat',
                    icon: AppIcons.message,
                    semantics: 'Open chat with ${b.ownerName}',
                    onTap: () => onOpenChat(chat),
                  )
                else if (!dialog)
                  const SizedBox(height: AppSpace.s8),
                if (dialog) const SizedBox(height: AppSpace.s8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
