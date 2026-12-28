// One Looking For post, full screen (SRS 3.7, Claiming A Bounty: "User clicks that LFL which expands to takeover the
// screen to display LFL's info and reveals the 'Claim Bounty' button"). Opened by tapping a note on the Bounty Board,
// or the post's chip in a chat, at its own address /bounty/<id>. The board blurs and dims behind it, and the note
// hangs over it, big, held by two strips of flame tape: the same room as a service's flyer.
//
// What it offers depends on who is looking (SRS 4.1.3, Looking For Listings: "the actions available to the current
// user, such as contacting the requester or managing the request if the user is the owner"):
//   - another student, while it is open: "Claim Bounty", which opens the message sheet; the message goes to the
//     requester tagged as a bounty ("sent with BOUNTY metadata") and tells them;
//   - a student who already claimed it: "Open chat" (their claim is in the Chat Archives);
//   - its owner: who has claimed it, and "Settle Bounty" once someone has (SRS 3.7, Settle A Bounty);
//   - anyone, once it is settled or taken down: a box saying so, and nothing to press.
//
// IN THE STUDENTS' LAPTOP FRAME (core/router/student_frame.dart) the page is TWO pieces of paper side by side over
// the dimmed board, in the middle of the room beside the rail:
//   - the note, no wider than a note reads well at: what is wanted, its status, the details, and the most they would
//     pay beside when it was posted;
//   - a white sheet beside it: who asked (with their rating), the claims, and the one action that fits who is
//     looking, as a button as wide as its words. Its OWNER gets more there (added 2026-12-15): each student who
//     claimed it, with "Open chat" beside them when a chat with them about it exists, and, above them and always
//     in the same place, the controls Account's My Looking For posts offers: Settle Bounty (greyed until someone
//     claims it), then Edit and Take down, which asks first exactly as Account does. The phone's note is as it was.
// The same words, keys and actions as the phone's one note.
//
// THE SERVER BUILD (features/bounties/data/server_bounties.dart) asks the server for the request once per opening:
// until it answers the page says "Loading this request…", and when it did not get through it says so with "Try
// again"; only the server's "not yours to see" is the "off the board" note. A claim IS its first message: Send asks
// the server to claim with those words (claimRequest), and "Open chat" opens the conversation it answered with. The
// requester sees each student who claimed it with "Open chat" beside them. An open request says until when it stays
// up; one closed without settling was taken down or ran out (the server keeps no difference), and its owner can renew
// it for 30 days here. Since export F (2026-12-27) the owner can renew an OPEN request here too, before it runs out
// (LCM warns them three days ahead): on a phone "Renew for 30 days" stands under the line that says until when it
// stays up; on the laptop's sheet it is a quiet button under Settle Bounty, with the owner's other controls.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/leave_page.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/corkboard/board_desk.dart';
import '../../../core/widgets/corkboard/cork_painters.dart';
import '../../../core/widgets/corkboard/cork_pieces.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/message_sheet.dart';
import '../../../core/widgets/rating_line.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/toast.dart';
import '../../auth/data/account.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/session.dart';
import '../../messages/data/conversation.dart';
import '../../messages/data/messages_repository.dart';
import '../../messages/data/server_chat.dart';
import '../../messages/presentation/message_someone.dart';
import '../data/bounties_providers.dart';
import '../data/bounty.dart';
import '../data/bounty_chat.dart';
import '../data/bounty_writes.dart';
import '../data/server_bounties.dart';
import 'bounty_note.dart';
import 'bounty_server_parts.dart';
import 'my_bounties_section.dart' show showTakeDownSheet;

/// The page the router shows at `/bounty/<id>`. See-through, so the blurred board shows behind the note.
class BountyDetailPage extends Page<void> {
  const BountyDetailPage({required this.bountyId, this.frame, super.key, super.name});

  final String bountyId;

  /// Puts the post in the students' laptop frame (the router hands it in: core/router/student_frame.dart). In a
  /// laptop-width window the rail then stays beside the dimmed board; on a phone it changes nothing.
  final Widget Function(Widget note)? frame;

  @override
  Route<void> createRoute(BuildContext context) => _BountyRoute(this);
}

/// The route that shows a post. Like the flyer's, it never lets Flutter re-wrap it when the message sheet opens over
/// it (`canTransitionTo` is false): the glass close button must not be rebuilt in one go (see StillPage in
/// core/router/app_router.dart).
class _BountyRoute extends PageRoute<void> {
  _BountyRoute(BountyDetailPage page) : super(settings: page);

  BountyDetailPage get _page => settings as BountyDetailPage;

  @override
  bool get opaque => false;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) => false;

  @override
  Duration get transitionDuration => AppMotion.travel;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final Widget note = BountyDetail(bountyId: _page.bountyId);
    return _page.frame?.call(note) ?? note;
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final CurvedAnimation eased = CurvedAnimation(parent: animation, curve: AppMotion.travelCurve);
    // In a laptop-width window the page holds the rail too, which must stay still: it only fades.
    if (MediaQuery.disableAnimationsOf(context) || (_page.frame != null && isDesktopWidth(context))) {
      return FadeTransition(opacity: eased, child: child);
    }
    // The note grows the last few percent into place as it fades in: it "expands to take over the screen".
    return FadeTransition(
      opacity: eased,
      child: ScaleTransition(scale: Tween<double>(begin: 0.9, end: 1).animate(eased), child: child),
    );
  }
}

class BountyDetail extends ConsumerWidget {
  const BountyDetail({required this.bountyId, super.key});

  final String bountyId;

  /// Claim Bounty: the message sheet to the requester, about this post, tagged as a bounty. The claim is recorded
  /// first, when Send is pressed (bounty_writes.dart); if the post was settled in the meantime, the sheet says so and
  /// nothing is sent (SRS 6.2).
  void _claim(BuildContext context, WidgetRef ref, Bounty b) {
    playHaptic(ref, Haptic.medium);
    if (usesServer) {
      // The server build: the claim IS the first message. Send asks the server to claim with these words; its answer
      // names the conversation, which "Open chat" opens. A retry of the same words reuses the request, so a claim
      // whose answer was lost is never made twice.
      final GoRouter router = GoRouter.of(context);
      unawaited(
        showMessageSheet(
          context,
          to: b.ownerName,
          about: subjectLine(bountyChatSubject(b)),
          note: '${b.ownerName} gets your message on LCM. Their answer shows in your Chats.',
          onSend: (String text) => ref.read(lookingForWritesProvider).claim(b.id, text: text),
          onOpenChat: (String id) => unawaited(router.push(RoutePaths.chat(id))),
          heading: 'Claim Bounty',
          sentTitle: 'Claim sent',
        ),
      );
      return;
    }
    showMessageSheetTo(
      context,
      peerId: b.ownerId,
      peerName: b.ownerName,
      subject: bountyChatSubject(b),
      bounty: true,
      beforeSend: () => ref.read(bountyWritesProvider).claim(b.id),
    );
  }

  /// Renew, on the owner's own request, open or closed without settling: on the board for 30
  /// days from now. It asks nothing first (nothing is lost by it); the toast says what happened.
  Future<void> _renew(BuildContext context, WidgetRef ref, Bounty b) async {
    playHaptic(ref, Haptic.medium);
    final Outcome outcome = await ref.read(lookingForWritesProvider).renew(b.id);
    if (!context.mounted) return;
    playHaptic(ref, outcome.succeeded ? Haptic.success : Haptic.error);
    showLcmToast(
      context,
      message: bountyRenewedWords(outcome, wasOpen: b.isOpen),
      bottomGap: toastGapWithoutTabBar,
    );
  }

  /// The requester opens the chat a student's claim began, [id]. Chat Archives reads its list again first, so the
  /// conversation is there when its page opens.
  void _openClaimChat(BuildContext context, WidgetRef ref, String id) {
    playHaptic(ref, Haptic.light);
    if (ref.exists(serverChatProvider)) unawaited(ref.read(serverChatProvider).refreshList());
    unawaited(context.push(RoutePaths.chat(id)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final Bounty? b = ref.watch(bountyByIdProvider(bountyId));
    // The server build, while nothing is held: whether the server's answer is on its way, did not come, or said no.
    final BountyLookup? lookup = usesServer && b == null ? ref.watch(bountyOpeningProvider(bountyId)) : null;
    final Account? me = ref.watch(currentAccountProvider);
    // The signed-in student's chat about this post, if they have one (after claiming it).
    final Conversation? myChat = b == null
        ? null
        : ref.watch(chatArchiveProvider).all.where(
              (Conversation c) => c.subject.kind == ChatSubjectKind.lookingFor && c.subject.id == b.id,
            ).firstOrNull;
    // The chat a student's claim began, to open from beside their name: the server names it; in the practice copy
    // it is the requester's chat with that student about this post, when there is one.
    final List<Conversation> chats = usesServer ? const <Conversation>[] : ref.watch(chatArchiveProvider).all;
    String? claimChat(BountyClaim c, Bounty b) =>
        c.conversationId ??
        chats
            .where(
              (Conversation x) =>
                  x.subject.kind == ChatSubjectKind.lookingFor && x.subject.id == b.id && x.peerId == c.claimantId,
            )
            .firstOrNull
            ?.id;
    // The laptop's two pieces of paper (see the top of this file).
    final bool desk = StudentDesk.of(context);
    final double gutter = desk ? deskGutter(context) : AppSpace.chromeInset;

    Widget note(Bounty b, _NotePart part) => _BigNote(
          bounty: b,
          part: part,
          mine: me != null && b.ownerId == me.id,
          claimedByMe: me != null && b.claimedBy(me.id),
          settledWithMe: me != null && b.settledWithId == me.id,
          myChat: myChat,
          now: ref.watch(bountiesNowProvider),
          onClaim: () => _claim(context, ref, b),
          onOpenChat: myChat == null ? null : () => context.push(RoutePaths.chat(myChat.id)),
          onSettle: () {
            playHaptic(ref, Haptic.medium);
            context.push(RoutePaths.settleBounty(b.id));
          },
          onRenew: () => unawaited(_renew(context, ref, b)),
          onOpenClaimChat: (String id) => _openClaimChat(context, ref, id),
          chatWith: (BountyClaim c) => claimChat(c, b),
          onEdit: () {
            playHaptic(ref, Haptic.selection);
            unawaited(context.push(RoutePaths.editBounty(b.id)));
          },
          onTakeDown: () => unawaited(showTakeDownSheet(context, ref, b)),
        );
    // What shows instead of the note while there is none: loading, did not come, or off the board.
    final Widget missing = switch (lookup?.step) {
      BountyLookupStep.loading => const _WaitingNote(),
      BountyLookupStep.failed => _WaitingNote(
          failure: lookup!.failure,
          onRetry: () => unawaited(ref.read(bountyOpeningProvider(bountyId).notifier).retry()),
          desk: desk,
        ),
      _ => const _GoneNote(),
    };

    // Escape closes the post, as the close button does.
    return ClosesOnEscape(
      onClose: () => leavePage(context, orElse: RoutePaths.bounties),
      child: Stack(
        children: <Widget>[
          // The board, blurred and dimmed. Tapping it closes the post.
          Positioned.fill(
            child: Semantics(
              button: true,
              label: 'Close',
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => leavePage(context, orElse: RoutePaths.bounties),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: const ColoredBox(color: AppBoard.flyerDim),
                ),
              ),
            ),
          ),
          Positioned(
            left: gutter,
            right: gutter,
            top: safe.top + AppMetrics.headerHeight + AppSpace.s16,
            bottom: safe.bottom + gutter,
            child: Align(
              // The laptop's two papers hang from the top of the room, as a service's do: centred, a sheet that grows
              // (a claim arriving) would move everything on both papers under the pointer.
              alignment: desk && b != null ? Alignment.topCenter : Alignment.center,
              child: b == null
                  ? (desk
                      ? ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: AppDesk.dialogWidth),
                          child: missing,
                        )
                      : missing)
                  : desk
                      // Their widths come from the room they are given (never from the window: the rail has taken
                      // part of it). Top edges level; the note scrolls inside itself if it is taller than the room.
                      ? LayoutBuilder(
                          builder: (BuildContext context, BoxConstraints room) {
                            final BoardPairWidths widths =
                                BoardPairWidths.forRoom(room.maxWidth, mainMost: _BigNote.deskMost);
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                SizedBox(width: widths.main, child: note(b, _NotePart.note)),
                                const SizedBox(width: BoardPairWidths.gap),
                                SizedBox(width: widths.side, child: note(b, _NotePart.side)),
                              ],
                            );
                          },
                        )
                      : note(b, _NotePart.whole),
            ),
          ),
          Positioned(
            top: safe.top + (desk ? AppSpace.s12 : AppSpace.s2),
            right: gutter,
            child: LcmGlassIconButton(
              key: const Key('bounty-close'),
              label: 'Close',
              icon: AppIcons.close,
              scheme: GlassScheme.board,
              onPressed: () => leavePage(context, orElse: RoutePaths.bounties),
            ),
          ),
        ],
      ),
    );
  }
}

/// The paper shown when the post cannot be opened: another college's, or someone else's closed post.
class _GoneNote extends StatelessWidget {
  const _GoneNote();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const Key('bounty-gone'),
      decoration: const BoxDecoration(
        color: AppBoard.paperYellow,
        borderRadius: BorderRadius.all(Radius.circular(AppSpace.s4)),
        boxShadow: AppShadows.lift,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(header: true, child: const Text('This request is off the board', style: AppType.title2)),
            const SizedBox(height: AppSpace.s8),
            Text(
              'It was settled or taken down, or it belongs to another college.',
              style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// The server build's paper while the request is on its way ("Loading this request…"), or, with [failure], when it
/// did not come: the plain sentence and "Try again". The same yellow paper as the note.
class _WaitingNote extends StatelessWidget {
  const _WaitingNote({this.failure, this.onRetry, this.desk = false});

  final Failed? failure;
  final VoidCallback? onRetry;
  final bool desk;

  @override
  Widget build(BuildContext context) {
    final Failed? failed = failure;
    return DecoratedBox(
      key: Key(failed == null ? 'bounty-loading' : 'bounty-not-loaded'),
      decoration: const BoxDecoration(
        color: AppBoard.paperYellow,
        borderRadius: BorderRadius.all(Radius.circular(AppSpace.s4)),
        boxShadow: AppShadows.lift,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s24),
        child: failed == null
            ? const BountyLoadingLine('Loading this request…')
            : BountyTrouble(
                retryKey: const Key('bounty-retry'),
                title: 'This request did not load',
                failure: failed,
                onRetry: onRetry ?? () {},
                desk: desk,
              ),
      ),
    );
  }
}

/// Which piece of paper a [_BigNote] draws.
enum _NotePart {
  /// The phone's one note: everything.
  whole,

  /// The laptop's note: the request itself.
  note,

  /// The laptop's white sheet beside the note: who asked, the claims and the action.
  side,
}

/// The note itself, big: what is wanted, its status, the details, the most they would pay, who asked, and the one
/// action that fits who is looking. It scrolls inside if it is taller than the screen.
///
/// On a laptop it is drawn as two pieces ([part]): the request on the note, and who asked, the claims and the action
/// on a white sheet beside it.
class _BigNote extends ConsumerWidget {
  const _BigNote({
    required this.bounty,
    required this.part,
    required this.mine,
    required this.claimedByMe,
    required this.settledWithMe,
    required this.myChat,
    required this.now,
    required this.onClaim,
    required this.onOpenChat,
    required this.onSettle,
    required this.onRenew,
    required this.onOpenClaimChat,
    required this.chatWith,
    required this.onEdit,
    required this.onTakeDown,
  });

  final Bounty bounty;
  final _NotePart part;
  final bool mine;
  final bool claimedByMe;
  final bool settledWithMe;
  final Conversation? myChat;
  final DateTime now;
  final VoidCallback onClaim;
  final VoidCallback? onOpenChat;
  final VoidCallback onSettle;

  /// Renew on the owner's own request (open, or closed without settling).
  final VoidCallback onRenew;

  /// Opens the chat with this id: one a student's claim began.
  final ValueChanged<String> onOpenClaimChat;

  /// The chat a student's claim began, or null when there is none to open.
  final String? Function(BountyClaim claim) chatWith;

  /// The owner's Edit and Take down, on the laptop's sheet: the same as on Account (Take down asks first).
  final VoidCallback onEdit;
  final VoidCallback onTakeDown;

  static const Size tapeSize = Size(72, 22);

  /// The widest the laptop's note is: a sticky note, not a poster.
  static const double deskMost = 600;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Bounty b = bounty;
    final RatingSummary? ownerRating = ref.watch(ratingSummaryProvider(b.ownerId));
    final bool desk = part != _NotePart.whole;
    // Who asked: their initials, their name, and their rating once they have one.
    final List<Widget> askedBy = <Widget>[
      const Text('ASKED BY', style: AppType.kicker),
      const SizedBox(height: AppSpace.s8),
      Row(
        children: <Widget>[
          ExcludeSemantics(child: AccountAvatar(initials: initialsFromName(b.ownerName), size: 40)),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(mine ? '${b.ownerName} (you)' : b.ownerName, style: AppType.body),
                if (ownerRating != null)
                  RatingLine(
                    key: const Key('bounty-detail-owner-rating'),
                    words: ownerRating.words,
                    spoken: ownerRating.spoken,
                  ),
              ],
            ),
          ),
        ],
      ),
    ];
    // The student who posted it reads their own request: "you", not "they".
    final Widget budget = _Fact(
      label: mine ? "Most you'd pay" : "Most they'd pay",
      value: b.budgetWords,
      valueKey: const Key('bounty-detail-budget'),
    );
    final Widget posted =
        _Fact(label: 'Posted', value: postedAgo(b.postedAt, now), valueKey: const Key('bounty-detail-posted'));
    // Until when an open request stays up (null for the practice copy's made-up ones, which have no end).
    final String? until = bountyUntilWords(b, mine: mine);
    final List<Widget> untilLine = <Widget>[
      if (until != null) ...<Widget>[
        const SizedBox(height: AppSpace.s12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.only(top: AppSpace.s2),
              child: Icon(AppIcons.endTime, size: AppSpace.s16, color: AppColors.inkSecondary),
            ),
            const SizedBox(width: AppSpace.s8),
            Expanded(child: Text(until, key: const Key('bounty-detail-until'), style: AppType.footnote)),
          ],
        ),
        // A phone: the owner's Renew stands right under the line that speaks of it, in line with its words, quiet
        // beside the page's one main button. (On the laptop it is on the sheet, with the owner's other controls.)
        if (!desk && mine && b.canRenew)
          Padding(
            padding: const EdgeInsets.only(left: AppSpace.s16 + AppSpace.s8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                button: true,
                label: renewLabel,
                excludeSemantics: true,
                child: GestureDetector(
                  key: const Key('bounty-renew'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onRenew,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppMetrics.minTapTarget,
                      minWidth: AppMetrics.minTapTarget,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        renewLabel,
                        style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ];
    if (part == _NotePart.side) {
      return BoardSidePaper(
        key: const Key('bounty-side'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[...askedBy, const SizedBox(height: AppSpace.s24), ..._actions(desk: true)],
        ),
      );
    }
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        DecoratedBox(
          key: const Key('bounty-detail'),
          decoration: const BoxDecoration(
            color: AppBoard.paperYellow,
            borderRadius: BorderRadius.all(Radius.circular(AppSpace.s4)),
            boxShadow: AppShadows.lift,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s32 + AppSpace.s4, AppSpace.s24, AppSpace.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(bountyKindIcon(b.kind), size: AppSpace.s16, color: AppColors.brandBlue),
                    const SizedBox(width: AppSpace.s4 + AppSpace.s2),
                    Text(
                      'LOOKING FOR · ${b.kind.label.toUpperCase()}',
                      key: const Key('bounty-detail-kind'),
                      style: AppType.kicker.copyWith(color: AppColors.brandBlue),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s4 + AppSpace.s2),
                Semantics(
                  header: true,
                  child: Text(b.title, key: const Key('bounty-detail-title'), style: AppType.title1),
                ),
                const SizedBox(height: AppSpace.s8),
                // Its status, in words (SRS 4.1.3: "a summary and its current status").
                Wrap(
                  spacing: AppSpace.s8,
                  runSpacing: AppSpace.s4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    LcmBadge(
                      key: const Key('bounty-detail-status'),
                      label: bountyStatusWords(b),
                      tone: b.isOpen ? BadgeTone.active : BadgeTone.sold,
                    ),
                    Text(b.claimWords, style: AppType.footnoteStrong),
                  ],
                ),
                const SizedBox(height: AppSpace.s12),
                Text(
                  b.details,
                  key: const Key('bounty-detail-details'),
                  style: AppType.bodyReading.copyWith(color: AppColors.inkSecondary),
                ),
                const SizedBox(height: AppSpace.s16),
                const DottedRule(),
                const SizedBox(height: AppSpace.s16),
                if (desk)
                  // The laptop: the two facts side by side; who asked and the action are on the sheet beside.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: budget),
                      const SizedBox(width: AppSpace.s24),
                      Expanded(child: posted),
                    ],
                  ),
                if (desk) ...untilLine,
                if (!desk) ...<Widget>[
                  budget,
                  const SizedBox(height: AppSpace.s12),
                  posted,
                  ...untilLine,
                  const SizedBox(height: AppSpace.s12),
                  ...askedBy,
                  const SizedBox(height: AppSpace.s24),
                  ..._actions(),
                ],
              ],
            ),
          ),
        ),
        Positioned(left: AppSpace.s12, top: -tapeSize.height / 2 + AppSpace.s2, child: _tape(-8)),
        Positioned(right: AppSpace.s12, top: -tapeSize.height / 2 + AppSpace.s2, child: _tape(6)),
      ],
    );
  }

  /// The one thing to do here, by who is looking and where the post stands. [desk]: on the laptop's white sheet, so
  /// a box is tinted (white on white would not show) and a button is the sheet's own, drawn for a mouse.
  List<Widget> _actions({bool desk = false}) {
    final Bounty b = bounty;
    // The laptop's button is as wide as its words, at the start of the sheet's line.
    Widget button(String key, String label, VoidCallback? onTap) => desk
        ? BoardSideActions(children: <Widget>[BoardPaperButton(key: Key(key), label: label, onTap: onTap)])
        : MainButton(key: Key(key), label: label, height: 52, onPressed: onTap);
    // The server build sends no stars back for a settled request: only the ones given in this visit are known, so
    // "with no rating" would be a guess there.
    const bool server = usesServer;
    if (!b.isOpen) {
      final String detail = switch (b.status) {
        BountyStatus.settled when mine && server && b.stars == null =>
          'You settled it with ${b.settledWithName}. It is off the Bounty Board.',
        BountyStatus.settled when mine => b.stars == null
            ? 'You settled it with ${b.settledWithName}, with no rating. It is off the Bounty Board.'
            : 'You settled it with ${b.settledWithName} and gave ${starsInWords(b.stars!)}. It is off the Bounty '
                'Board.',
        BountyStatus.settled when settledWithMe => b.stars == null
            ? '${b.ownerName} settled it with you. It is off the Bounty Board.'
            : '${b.ownerName} settled it with you and gave you ${starsInWords(b.stars!)}. It is off the Bounty '
                'Board.',
        BountyStatus.settled => 'It is off the Bounty Board and takes no more claims.',
        _ when b.expiresAt != null => bountyClosedWords(b, mine: mine),
        _ => '${mine ? 'You' : b.ownerName} took it down. It is off the Bounty Board.',
      };
      return <Widget>[
        _Box(
          key: const Key('bounty-detail-closed'),
          title: b.status == BountyStatus.settled ? 'Settled' : bountyStatusWords(b),
          detail: detail,
          tinted: desk,
        ),
        if (mine && b.canRenew) ...<Widget>[
          const SizedBox(height: AppSpace.s12),
          button('bounty-renew', renewLabel, onRenew),
        ],
      ];
    }
    if (mine && desk) {
      // The laptop's sheet: the owner's controls first, as on Account and always in the same place, so a claim
      // arriving never moves them under the pointer: Settle Bounty (greyed until someone claims it), Renew for a
      // request that runs out, then Edit and Take down. Under them, who claimed it, each with a
      // way to their chat when there is one.
      return <Widget>[
        BoardSideActions(
          stacked: true,
          children: <Widget>[
            BoardPaperButton(
              key: const Key('bounty-settle'),
              label: 'Settle Bounty',
              semantics: b.claimCount > 0 ? null : 'Settle Bounty. Opens once someone claims it',
              onTap: b.claimCount > 0 ? onSettle : null,
            ),
            // Quiet: Settle Bounty is the sheet's one filled button.
            if (b.canRenew)
              BoardPaperButton(key: const Key('bounty-renew'), label: renewLabel, filled: false, onTap: onRenew),
            DeskRowActions(
              soft: <Widget>[
                DeskButton(
                  key: const Key('bounty-edit'),
                  label: 'Edit',
                  semantics: 'Edit ${b.title}',
                  height: AppDesk.rowControl,
                  onTap: onEdit,
                ),
              ],
              danger: DeskButton(
                key: const Key('bounty-take-down'),
                label: 'Take down',
                semantics: 'Take down ${b.title}',
                colour: AppColors.danger,
                height: AppDesk.rowControl,
                onTap: onTakeDown,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s20),
        if (b.claimCount == 0)
          _Box(
            key: const Key('bounty-detail-no-claims'),
            title: 'No claims yet',
            detail: 'When a student claims it, you are told, and their message is in your Chat Archives.',
            tinted: desk,
          )
        else ...<Widget>[
          Text(
            b.claimCount == 1 ? 'One student claimed it.' : '${b.claimCount} students claimed it.',
            key: const Key('bounty-detail-claimants'),
            style: AppType.subhead,
          ),
          const SizedBox(height: AppSpace.s8),
          for (final BountyClaim c in b.claims)
            _ClaimerRow(
              claim: c,
              desk: desk,
              onOpenChat: switch (chatWith(c)) {
                final String id => () => onOpenClaimChat(id),
                null => null,
              },
            ),
        ],
      ];
    }
    if (mine) {
      if (b.claimCount == 0) {
        return <Widget>[
          _Box(
            key: const Key('bounty-detail-no-claims'),
            title: 'No claims yet',
            detail: 'When a student claims it, you are told, and their message is in your Chat Archives.',
            tinted: desk,
          ),
        ];
      }
      // The server build: each student who claimed it, with "Open chat" to the conversation their claim began.
      if (b.claims.any((BountyClaim c) => c.conversationId != null)) {
        return <Widget>[
          Text(
            b.claimCount == 1 ? 'One student claimed it.' : '${b.claimCount} students claimed it.',
            key: const Key('bounty-detail-claimants'),
            style: AppType.subhead,
          ),
          const SizedBox(height: AppSpace.s8),
          for (final BountyClaim c in b.claims)
            _ClaimerRow(
              claim: c,
              desk: desk,
              onOpenChat: c.conversationId == null ? null : () => onOpenClaimChat(c.conversationId!),
            ),
          const SizedBox(height: AppSpace.s12),
          button('bounty-settle', 'Settle Bounty', onSettle),
        ];
      }
      return <Widget>[
        Text(
          b.claims.isEmpty
              ? '${b.claimWords}.'
              : 'Claimed by ${b.claims.map((BountyClaim c) => c.claimantName).join(', ')}.',
          key: const Key('bounty-detail-claimants'),
          style: AppType.subhead,
        ),
        const SizedBox(height: AppSpace.s12),
        button('bounty-settle', 'Settle Bounty', onSettle),
      ];
    }
    if (claimedByMe) {
      return <Widget>[
        _Box(
          key: const Key('bounty-detail-claimed'),
          title: 'You claimed this',
          detail: 'Your message is in your Chat Archives. Keep talking there to sort out the details.',
          tinted: desk,
        ),
        if (onOpenChat != null) ...<Widget>[
          const SizedBox(height: AppSpace.s12),
          button('bounty-open-chat', 'Open chat', onOpenChat),
        ],
      ];
    }
    return <Widget>[button('bounty-claim', 'Claim Bounty', onClaim)];
  }

  Widget _tape(double degrees) => IgnorePointer(
        child: ExcludeSemantics(
          child: Transform.rotate(
            angle: degrees * math.pi / 180,
            child: CustomPaint(size: tapeSize, painter: const TapePainter(kind: TapeKind.flame)),
          ),
        ),
      );
}

/// The server build: one student who claimed the requester's request, with "Open chat" to the conversation their claim
/// began. On the laptop's sheet the action is a quiet button as wide as its words; on a phone link-blue words with a
/// 44 tap area.
class _ClaimerRow extends StatelessWidget {
  const _ClaimerRow({required this.claim, required this.desk, required this.onOpenChat});

  final BountyClaim claim;
  final bool desk;

  /// Null leaves the way to the chat out: there is no chat to open.
  final VoidCallback? onOpenChat;

  @override
  Widget build(BuildContext context) {
    final String said = 'Open chat with ${claim.claimantName}';
    return ConstrainedBox(
      key: Key('bounty-claimer-${claim.claimantId}'),
      constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
      child: Row(
        children: <Widget>[
          ExcludeSemantics(child: AccountAvatar(initials: initialsFromName(claim.claimantName), size: 32)),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Text(claim.claimantName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.body),
          ),
          const SizedBox(width: AppSpace.s8),
          if (onOpenChat == null)
            const SizedBox.shrink()
          else if (desk)
            DeskButton(
              key: Key('bounty-claimer-chat-${claim.claimantId}'),
              label: 'Open chat',
              icon: AppIcons.message,
              semantics: said,
              height: AppDesk.rowControl,
              onTap: onOpenChat,
            )
          else
            Semantics(
              button: true,
              label: said,
              excludeSemantics: true,
              child: GestureDetector(
                key: Key('bounty-claimer-chat-${claim.claimantId}'),
                behavior: HitTestBehavior.opaque,
                onTap: onOpenChat,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppMetrics.minTapTarget,
                    minWidth: AppMetrics.minTapTarget,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(AppIcons.message, size: AppSpace.s16, color: AppColors.brandBlueBright),
                      const SizedBox(width: AppSpace.s4),
                      Text('Open chat', style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A soft white box on the note: a title in bold and one sentence. [tinted]: on the laptop's white sheet, where it
/// is the page's pale colour instead.
class _Box extends StatelessWidget {
  const _Box({required this.title, required this.detail, this.tinted = false, super.key});

  final String title;
  final String detail;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.s12),
      decoration: ShapeDecoration(
        color: tinted ? AppColors.canvas : AppColors.surface,
        shape: const RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
      ),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: AppType.headline),
            const SizedBox(height: AppSpace.s2),
            Text(detail, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
          ],
        ),
      ),
    );
  }
}

/// A small label in capitals over a value in body type.
class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, required this.valueKey});

  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label.toUpperCase(), style: AppType.kicker),
        const SizedBox(height: AppSpace.s4),
        Text(value, key: valueKey, style: AppType.body),
      ],
    );
  }
}
