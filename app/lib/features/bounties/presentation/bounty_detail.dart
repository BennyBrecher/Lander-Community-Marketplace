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
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/leave_page.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/corkboard/cork_painters.dart';
import '../../../core/widgets/corkboard/cork_pieces.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/rating_line.dart';
import '../../auth/data/account.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/session.dart';
import '../../messages/data/conversation.dart';
import '../../messages/data/messages_repository.dart';
import '../../messages/presentation/message_someone.dart';
import '../data/bounties_providers.dart';
import '../data/bounty.dart';
import '../data/bounty_chat.dart';
import '../data/bounty_writes.dart';
import 'bounty_note.dart';

/// The page the router shows at `/bounty/<id>`. See-through, so the blurred board shows behind the note.
class BountyDetailPage extends Page<void> {
  const BountyDetailPage({required this.bountyId, super.key, super.name});

  final String bountyId;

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
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      BountyDetail(bountyId: _page.bountyId);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final CurvedAnimation eased = CurvedAnimation(parent: animation, curve: AppMotion.travelCurve);
    if (MediaQuery.disableAnimationsOf(context)) return FadeTransition(opacity: eased, child: child);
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
    showMessageSheetTo(
      context,
      peerId: b.ownerId,
      peerName: b.ownerName,
      subject: bountyChatSubject(b),
      bounty: true,
      beforeSend: () => ref.read(bountyWritesProvider).claim(b.id),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final Bounty? b = ref.watch(bountyByIdProvider(bountyId));
    final Account? me = ref.watch(currentAccountProvider);
    // The signed-in student's chat about this post, if they have one (after claiming it).
    final Conversation? myChat = b == null
        ? null
        : ref.watch(chatArchiveProvider).all.where(
              (Conversation c) => c.subject.kind == ChatSubjectKind.lookingFor && c.subject.id == b.id,
            ).firstOrNull;

    return Stack(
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
          left: AppSpace.chromeInset,
          right: AppSpace.chromeInset,
          top: safe.top + AppMetrics.headerHeight + AppSpace.s16,
          bottom: safe.bottom + AppSpace.chromeInset,
          child: Align(
            alignment: Alignment.center,
            child: b == null
                ? const _GoneNote()
                : _BigNote(
                    bounty: b,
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
                  ),
          ),
        ),
        Positioned(
          top: safe.top + AppSpace.s2,
          right: AppSpace.chromeInset,
          child: LcmGlassIconButton(
            key: const Key('bounty-close'),
            label: 'Close',
            icon: AppIcons.close,
            scheme: GlassScheme.board,
            onPressed: () => leavePage(context, orElse: RoutePaths.bounties),
          ),
        ),
      ],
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

/// The note itself, big: what is wanted, its status, the details, the most they would pay, who asked, and the one
/// action that fits who is looking. It scrolls inside if it is taller than the screen.
class _BigNote extends ConsumerWidget {
  const _BigNote({
    required this.bounty,
    required this.mine,
    required this.claimedByMe,
    required this.settledWithMe,
    required this.myChat,
    required this.now,
    required this.onClaim,
    required this.onOpenChat,
    required this.onSettle,
  });

  final Bounty bounty;
  final bool mine;
  final bool claimedByMe;
  final bool settledWithMe;
  final Conversation? myChat;
  final DateTime now;
  final VoidCallback onClaim;
  final VoidCallback? onOpenChat;
  final VoidCallback onSettle;

  static const Size tapeSize = Size(72, 22);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Bounty b = bounty;
    final RatingSummary? ownerRating = ref.watch(ratingSummaryProvider(b.ownerId));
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
                      label: b.status.label,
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
                // The student who posted it reads their own request: "you", not "they".
                _Fact(
                  label: mine ? "Most you'd pay" : "Most they'd pay",
                  value: b.budgetWords,
                  valueKey: const Key('bounty-detail-budget'),
                ),
                const SizedBox(height: AppSpace.s12),
                _Fact(label: 'Posted', value: postedAgo(b.postedAt, now), valueKey: const Key('bounty-detail-posted')),
                const SizedBox(height: AppSpace.s12),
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
                const SizedBox(height: AppSpace.s24),
                ..._actions(),
              ],
            ),
          ),
        ),
        Positioned(left: AppSpace.s12, top: -tapeSize.height / 2 + AppSpace.s2, child: _tape(-8)),
        Positioned(right: AppSpace.s12, top: -tapeSize.height / 2 + AppSpace.s2, child: _tape(6)),
      ],
    );
  }

  /// The one thing to do here, by who is looking and where the post stands.
  List<Widget> _actions() {
    final Bounty b = bounty;
    if (!b.isOpen) {
      final String detail = switch (b.status) {
        BountyStatus.settled when mine => b.stars == null
            ? 'You settled it with ${b.settledWithName}, with no rating. It is off the Bounty Board.'
            : 'You settled it with ${b.settledWithName} and gave ${starsInWords(b.stars!)}. It is off the Bounty '
                'Board.',
        BountyStatus.settled when settledWithMe => b.stars == null
            ? '${b.ownerName} settled it with you. It is off the Bounty Board.'
            : '${b.ownerName} settled it with you and gave you ${starsInWords(b.stars!)}. It is off the Bounty '
                'Board.',
        BountyStatus.settled => 'It is off the Bounty Board and takes no more claims.',
        _ => '${mine ? 'You' : b.ownerName} took it down. It is off the Bounty Board.',
      };
      return <Widget>[
        _Box(
          key: const Key('bounty-detail-closed'),
          title: b.status == BountyStatus.settled ? 'Settled' : 'Taken down',
          detail: detail,
        ),
      ];
    }
    if (mine) {
      if (b.claims.isEmpty) {
        return const <Widget>[
          _Box(
            key: Key('bounty-detail-no-claims'),
            title: 'No claims yet',
            detail: 'When a student claims it, you are told, and their message is in your Chat Archives.',
          ),
        ];
      }
      return <Widget>[
        Text(
          'Claimed by ${b.claims.map((BountyClaim c) => c.claimantName).join(', ')}.',
          key: const Key('bounty-detail-claimants'),
          style: AppType.subhead,
        ),
        const SizedBox(height: AppSpace.s12),
        MainButton(key: const Key('bounty-settle'), label: 'Settle Bounty', height: 52, onPressed: onSettle),
      ];
    }
    if (claimedByMe) {
      return <Widget>[
        const _Box(
          key: Key('bounty-detail-claimed'),
          title: 'You claimed this',
          detail: 'Your message is in your Chat Archives. Keep talking there to sort out the details.',
        ),
        if (onOpenChat != null) ...<Widget>[
          const SizedBox(height: AppSpace.s12),
          MainButton(key: const Key('bounty-open-chat'), label: 'Open chat', height: 52, onPressed: onOpenChat),
        ],
      ];
    }
    return <Widget>[
      MainButton(key: const Key('bounty-claim'), label: 'Claim Bounty', height: 52, onPressed: onClaim),
    ];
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

/// A soft white box on the note: a title in bold and one sentence.
class _Box extends StatelessWidget {
  const _Box({required this.title, required this.detail, super.key});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.s12),
      decoration: const ShapeDecoration(
        color: AppColors.surface,
        shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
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
