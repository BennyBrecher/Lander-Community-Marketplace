// The Account page's Looking For section (SRS 3.7, Settle A Bounty: "LFL owner goes to his account page where he will
// see all of his LFL posts which each have an intuitive button-icon next to them titled 'Settle Bounty'"; SRS 4.1.4,
// owner management: "the Looking For requests they own, along with each entry's current status ... the editing and
// delisting controls that apply").
//
// "Post what you're looking for", then each of the student's requests: what kind, the title, the status word, how
// many claims, and the controls that apply. Open: Settle Bounty (once someone has claimed it), Edit, Take down.
// Settled: who it was settled with and the stars given. Taken down: just that. Built by the Bounty Board and handed to
// the Account page by the router, so the Account page itself imports no feature's data (it is a "frame").
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/toast.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../../auth/data/ratings.dart';
import '../data/bounties_providers.dart';
import '../data/bounty.dart';
import '../data/bounty_writes.dart';
import 'bounty_note.dart';

/// The status word's colours: green while open, grey once closed.
BadgeTone bountyStatusTone(BountyStatus status) =>
    status == BountyStatus.open ? BadgeTone.active : BadgeTone.sold;

class MyBountiesSection extends ConsumerWidget {
  const MyBountiesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Bounty> mine = ref.watch(myBountiesProvider);
    return GroupedPanel(
      key: const Key('account-requests'),
      label: 'My Looking For posts',
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
      dividers: true,
      note: 'A request stays up until you settle it or take it down.',
      children: <Widget>[
        _PostRow(
          onTap: () {
            playHaptic(ref, Haptic.selection);
            unawaited(context.push(RoutePaths.newBounty));
          },
        ),
        if (mine.isEmpty)
          const _QuietRow(key: Key('account-no-requests'), text: 'No requests yet. Yours will show here.')
        else
          for (final Bounty b in mine)
            _MyBountyRow(
              bounty: b,
              onOpen: () => unawaited(context.push(RoutePaths.bounty(b.id))),
              onSettle: () {
                playHaptic(ref, Haptic.medium);
                unawaited(context.push(RoutePaths.settleBounty(b.id)));
              },
              onEdit: () {
                playHaptic(ref, Haptic.selection);
                unawaited(context.push(RoutePaths.editBounty(b.id)));
              },
              onTakeDown: () => unawaited(showTakeDownSheet(context, ref, b)),
            ),
      ],
    );
  }
}

/// Asks once more before taking [b] down, and takes it down on Confirm. Completes with true once it is down.
Future<bool> showTakeDownSheet(BuildContext context, WidgetRef ref, Bounty b) async {
  final bool down = await showConfirmSheet(
    context,
    title: 'Take down “${b.title}”?',
    message: 'It leaves the Bounty Board at once and takes no more claims. Chats about it stay in Chat Archives.',
    confirmLabel: 'Take down',
    cancelLabel: 'Keep it up',
    notDone: 'Not taken down',
    onConfirm: () => ref.read(bountyWritesProvider).takeDown(b.id),
    confirmKey: const Key('bounty-take-down-confirm'),
    cancelKey: const Key('bounty-take-down-cancel'),
  );
  if (down && context.mounted) {
    showLcmToast(context, message: 'Taken down. It is off the Bounty Board.', bottomGap: toastGapWithoutTabBar);
  }
  return down;
}

/// "Post what you're looking for": a whole row in link blue, like "Create Service" (the page's one main button is
/// "Post a listing", spec 4.7).
class _PostRow extends StatelessWidget {
  const _PostRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: "Post what you're looking for",
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('account-post-request'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppCards.formRow),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              children: <Widget>[
                const Icon(AppIcons.postRequest, size: AppMetrics.discIcon, color: AppColors.brandBlueBright),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Text(
                    "Post what you're looking for",
                    style: AppType.headline.copyWith(color: AppColors.brandBlueBright),
                  ),
                ),
                const Icon(AppIcons.chevron, size: AppSpace.s24, color: AppColors.inkTertiary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One of the student's requests: its kind, title, status word and claims, then the controls that apply.
class _MyBountyRow extends StatelessWidget {
  const _MyBountyRow({
    required this.bounty,
    required this.onOpen,
    required this.onSettle,
    required this.onEdit,
    required this.onTakeDown,
  });

  final Bounty bounty;
  final VoidCallback onOpen;
  final VoidCallback onSettle;
  final VoidCallback onEdit;
  final VoidCallback onTakeDown;

  /// One sentence on where the request stands.
  static String explain(Bounty b) => switch (b.status) {
        BountyStatus.open when b.claims.isEmpty => 'On the Bounty Board. No claims yet.',
        BountyStatus.open =>
          'On the Bounty Board. Claimed by ${b.claims.map((BountyClaim c) => c.claimantName).join(', ')}.',
        BountyStatus.settled => b.stars == null
            ? 'Settled with ${b.settledWithName}. No rating was added.'
            : 'Settled with ${b.settledWithName}. You gave ${starsInWords(b.stars!)}.',
        BountyStatus.takenDown => 'Taken down. It is off the Bounty Board.',
      };

  @override
  Widget build(BuildContext context) {
    final Bounty b = bounty;
    return Column(
      key: Key('account-request-${b.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          button: true,
          label: '${b.title}, ${b.kind.label}, ${b.status.label}. ${explain(b)}',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpace.s12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox.square(
                    dimension: 40,
                    child: DecoratedBox(
                      decoration: const ShapeDecoration(color: AppColors.emblemFill, shape: CircleBorder()),
                      child: Icon(bountyKindIcon(b.kind), size: 22, color: AppColors.brandBlue),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        WholeWordText(b.title, maxLines: 2, style: AppType.subheadStrong),
                        const SizedBox(height: AppSpace.s4),
                        LcmBadge(
                          key: Key('account-request-status-${b.id}'),
                          label: b.status.label,
                          tone: bountyStatusTone(b.status),
                        ),
                        const SizedBox(height: AppSpace.s4),
                        Text(explain(b), style: AppType.footnote),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // The controls that apply (SRS 4.1.4), at the row's right-hand end.
        if (b.isOpen)
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpace.s16,
            children: <Widget>[
              if (b.claims.isNotEmpty)
                _RowAction(
                  key: Key('account-request-settle-${b.id}'),
                  label: 'Settle Bounty',
                  semantics: 'Settle Bounty: ${b.title}',
                  icon: AppIcons.settle,
                  colour: AppColors.brandBlueBright,
                  onTap: onSettle,
                ),
              _RowAction(
                key: Key('account-request-edit-${b.id}'),
                label: 'Edit',
                semantics: 'Edit ${b.title}',
                icon: AppIcons.edit,
                colour: AppColors.brandBlueBright,
                onTap: onEdit,
              ),
              _RowAction(
                key: Key('account-request-take-down-${b.id}'),
                label: 'Take down',
                semantics: 'Take down ${b.title}',
                icon: AppIcons.takeDown,
                colour: AppColors.danger,
                onTap: onTakeDown,
              ),
            ],
          )
        else
          const SizedBox(height: AppSpace.s12),
      ],
    );
  }
}

/// A small text button with an icon and a 44 tap area.
class _RowAction extends StatelessWidget {
  const _RowAction({
    required this.label,
    required this.semantics,
    required this.icon,
    required this.colour,
    required this.onTap,
    super.key,
  });

  final String label;
  final String semantics;
  final IconData icon;
  final Color colour;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget, minWidth: AppMetrics.minTapTarget),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: AppSpace.s16, color: colour),
              const SizedBox(width: AppSpace.s4),
              Text(label, style: AppType.subheadStrong.copyWith(color: colour)),
            ],
          ),
        ),
      ),
    );
  }
}

/// One quiet sentence filling a panel row.
class _QuietRow extends StatelessWidget {
  const _QuietRow({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppCards.formRow),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
        child: Text(text, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
      ),
    );
  }
}
