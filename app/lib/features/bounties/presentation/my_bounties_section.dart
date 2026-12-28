// The Account page's Looking For section (SRS 3.7, Settle A Bounty: "LFL owner goes to his account page where he will
// see all of his LFL posts which each have an intuitive button-icon next to them titled 'Settle Bounty'"; SRS 4.1.4,
// owner management: "the Looking For requests they own, along with each entry's current status ... the editing and
// delisting controls that apply").
//
// "Post what you're looking for", then each of the student's requests: what kind, the title, the status word, how
// many claims, and the controls that apply. Open: Settle Bounty (once someone has claimed it), Edit, Take down.
// Settled: who it was settled with and the stars given. Taken down: just that. Built by the Bounty Board and handed to
// the Account page by the router, so the Account page itself imports no feature's data (it is a "frame").
//
// IN THE STUDENTS' LAPTOP FRAME (core/router/student_frame.dart; the Account page's right-hand column) the requests
// are a TABLE ([_MyBountiesTable]), drawn as the Account page's other boxes are (DeskGroup): "Post what you're
// looking for" as a button at the end of the section's own heading line, then one row a request: the request (its
// icon and its title open it), its state as a word, where it stands under the title, and the controls that apply at
// the row's end on ONE line that never changes shape: Settle Bounty, Edit, and Take down kept apart in red. Settle
// Bounty is there, greyed, before anyone claims the request, so when the claim arrives nothing moves under the
// pointer (until 2026-12-15 it was put in above the other two, and a click meant for Take down opened Settle). The
// same rows, words, keys and actions as the phone's list; "Take down?" is a dialog there. Only in a room too narrow for
// any table (and on a phone) is it the list.
//
// THE SERVER BUILD (features/bounties/data/server_bounties.dart): the requests are the server's, every state. Until
// the first answer the section says "Loading your requests…"; when they did not load it says so with "Try again". A
// request closed without settling is "Closed" (taken down or ran out: the server keeps no difference), and Renew puts
// it back on the board for 30 days; an open one says until when it stays up, and since export F (2026-12-27) has
// Renew too, between Edit and Take down, so its owner can keep it up before it runs out. A request written in the
// practice copy ends after 30 days as well, and reads the same (data/practice_expiry.dart).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/desk_group_table.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/toast.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../../auth/data/ratings.dart';
import '../data/bounties_providers.dart';
import '../data/bounty.dart';
import '../data/bounty_writes.dart';
import '../data/server_bounties.dart';
import 'bounty_note.dart';
import 'bounty_server_parts.dart';

/// The status word's colours: green while open, grey once closed.
BadgeTone bountyStatusTone(BountyStatus status) =>
    status == BountyStatus.open ? BadgeTone.active : BadgeTone.sold;

class MyBountiesSection extends ConsumerWidget {
  const MyBountiesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Bounty> mine = ref.watch(myBountiesProvider);
    // The server build: whether the list is still on its way, or why it did not come. (The practice copy fetches
    // nothing.)
    final BountyListState? fetched = usesServer ? ref.watch(serverMyBountiesProvider) : null;
    final bool desk = StudentDesk.of(context);
    final Widget? waiting = mine.isNotEmpty || fetched == null
        ? null
        : fetched.failure != null
            ? BountyTrouble(
                key: const Key('account-requests-not-loaded'),
                retryKey: const Key('account-requests-retry'),
                title: 'Your requests did not load',
                failure: fetched.failure!,
                onRetry: () => unawaited(ref.read(serverMyBountiesProvider.notifier).refresh()),
                desk: desk,
              )
            : fetched.loading
                ? const BountyLoadingLine('Loading your requests…', key: Key('account-requests-loading'))
                : null;
    void post() {
      playHaptic(ref, Haptic.selection);
      unawaited(context.push(RoutePaths.newBounty));
    }

    void open(Bounty b) => unawaited(context.push(RoutePaths.bounty(b.id)));
    void settle(Bounty b) {
      playHaptic(ref, Haptic.medium);
      unawaited(context.push(RoutePaths.settleBounty(b.id)));
    }

    void edit(Bounty b) {
      playHaptic(ref, Haptic.selection);
      unawaited(context.push(RoutePaths.editBounty(b.id)));
    }

    void takeDown(Bounty b) => unawaited(showTakeDownSheet(context, ref, b));
    Future<void> renew(Bounty b) async {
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

    final Widget list = GroupedPanel(
      key: const Key('account-requests'),
      label: sectionLabel,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
      dividers: true,
      note: sectionNote,
      children: <Widget>[
        _PostRow(onTap: post),
        if (waiting != null)
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppCards.formRow),
            child: Padding(padding: const EdgeInsets.symmetric(vertical: AppSpace.s12), child: waiting),
          )
        else if (mine.isEmpty)
          const _QuietRow(key: Key('account-no-requests'), text: noRequestsWords)
        else
          for (final Bounty b in mine)
            _MyBountyRow(
              bounty: b,
              onOpen: () => open(b),
              onSettle: () => settle(b),
              onEdit: () => edit(b),
              onTakeDown: () => takeDown(b),
              onRenew: () => unawaited(renew(b)),
            ),
      ],
    );
    // A phone, and any page outside the students' laptop frame: the list, as ever.
    if (!desk) return list;
    // The laptop: a table when the page gives the section the room for one, the list when it does not.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints room) => room.maxWidth < tableFrom
          ? list
          : _MyBountiesTable(
              bounties: mine,
              waiting: waiting,
              onPost: post,
              onOpen: open,
              onSettle: settle,
              onEdit: edit,
              onTakeDown: takeDown,
              onRenew: (Bounty b) => unawaited(renew(b)),
            ),
    );
  }

  /// The section's name, the sentence under it and what it says while the student has no request.
  static const String sectionLabel = 'My Looking For posts';
  static const String sectionNote =
      'A request stays up for 30 days, or until you settle it or take it down. Renew starts its 30 days again.';
  static const String noRequestsWords = 'No requests yet. Yours will show here.';

  /// The narrowest room the table is drawn in: under it its columns would squeeze each other's words. (The Account
  /// page's column is about 600 wide in the narrowest laptop window.)
  static const double tableFrom = 520;
}

/// The student's requests as a table, in the students' laptop frame. See the top of this file.
class _MyBountiesTable extends StatelessWidget {
  const _MyBountiesTable({
    required this.bounties,
    required this.waiting,
    required this.onPost,
    required this.onOpen,
    required this.onSettle,
    required this.onEdit,
    required this.onTakeDown,
    required this.onRenew,
  });

  final List<Bounty> bounties;

  /// The server build's "Loading…" or "did not load" line, shown instead of the rows, or null.
  final Widget? waiting;
  final VoidCallback onPost;
  final ValueChanged<Bounty> onOpen;
  final ValueChanged<Bounty> onSettle;
  final ValueChanged<Bounty> onEdit;
  final ValueChanged<Bounty> onTakeDown;
  final ValueChanged<Bounty> onRenew;

  /// As wide as "Taken down" needs as a status word; and as Settle Bounty, Edit, the upright line and Take down need
  /// side by side.
  static const double _stateWidth = 96;
  static const double _actionsWidth = 300;

  /// The narrowest section that keeps the buttons in a column at the rows' end: the titles keep about 200 points.
  static const double _actionsUnderBelow = 680;

  /// What Renew adds to both, on a table with an open request that can be renewed: the button and the gap
  /// before it.
  static const double _renewWidth = 80;

  static const List<DeskGroupColumn> _columns = <DeskGroupColumn>[
    DeskGroupColumn('Request'),
    DeskGroupColumn('State', width: _stateWidth),
  ];

  @override
  Widget build(BuildContext context) {
    // The Account page's own group: its name above its box in small capitals, with what the section is for at the
    // line's end; the box set in as far as every box of the page is; the quiet sentence under it.
    return LayoutBuilder(builder: (BuildContext context, BoxConstraints room) => _table(room.maxWidth));
  }

  /// The table in a section [width] wide. Where the buttons' column would squeeze the titles ([_actionsUnderBelow]),
  /// the buttons go on a line of their own under each request's words instead: the same line on every row, claim or
  /// not.
  Widget _table(double width) {
    // One width for every row of the table, so the buttons stand in one column.
    final double renew = bounties.any((Bounty b) => b.isOpen && b.canRenew) ? _renewWidth : 0;
    final bool below = width < _actionsUnderBelow + renew;
    final double actionsWidth = below ? 0 : _actionsWidth + renew;
    return DeskGroup(
      key: const Key('account-requests'),
      label: MyBountiesSection.sectionLabel,
      trailing: DeskButton(
        key: const Key('account-post-request'),
        label: "Post what you're looking for",
        icon: AppIcons.postRequest,
        onTap: onPost,
      ),
      note: MyBountiesSection.sectionNote,
      dividerInset: 0,
      children: <Widget>[
        if (waiting != null)
          DeskGroupRow(minHeight: AppDesk.tableRow, child: waiting!)
        else if (bounties.isEmpty)
          const DeskGroupRow(
            minHeight: AppDesk.tableRow,
            child: Text(
              MyBountiesSection.noRequestsWords,
              key: Key('account-no-requests'),
              style: AppType.footnote,
            ),
          )
        else ...<Widget>[
          DeskGroupTableHead(
            key: const Key('account-requests-head'),
            columns: _columns,
            actionsWidth: actionsWidth,
          ),
          for (final Bounty b in bounties)
            DeskGroupTableRow(
              key: Key('account-request-${b.id}'),
              columns: _columns,
              actionsWidth: actionsWidth,
              cells: <Widget>[
                DeskGroupNameCell(
                  key: Key('account-request-open-${b.id}'),
                  picture: DecoratedBox(
                    decoration: const ShapeDecoration(color: AppColors.emblemFill, shape: CircleBorder()),
                    child: Icon(bountyKindIcon(b.kind), size: 18, color: AppColors.brandBlue),
                  ),
                  name: b.title,
                  spoken: '${b.title}, ${b.kind.label}, ${bountyStatusWords(b)}. ${_MyBountyRow.explain(b)}',
                  onOpen: () => onOpen(b),
                ),
                LcmBadge(
                  key: Key('account-request-status-${b.id}'),
                  label: bountyStatusWords(b),
                  tone: bountyStatusTone(b.status),
                ),
              ],
              // Under the title, across the columns: where the request stands.
              underInset: DeskGroupNameCell.inset,
              under: <Widget>[
                Text(_MyBountyRow.explain(b), style: AppType.footnote),
                if (below && _actions(b) != null)
                  Padding(padding: const EdgeInsets.only(top: AppSpace.s8), child: _actions(b)),
              ],
              // The controls that apply (SRS 4.1.4): none once it is settled or taken down. One line, the same with
              // or without a claim: Settle Bounty, Edit and (kept apart, in red) Take down.
              actions: below ? null : _actions(b),
            ),
        ],
      ],
    );
  }

  /// The controls that apply to [b] (SRS 4.1.4), or null for none. One line, the same with or without a claim:
  /// Settle Bounty, Edit, Renew (a request that runs out) and (kept apart, in red) Take down.
  Widget? _actions(Bounty b) => !b.isOpen
      // A request closed without settling can be put back up.
      ? (b.canRenew
          ? DeskButton(
              key: Key('account-request-renew-${b.id}'),
              label: 'Renew',
              semantics: 'Renew ${b.title} for 30 days',
              icon: AppIcons.retry,
              height: AppDesk.rowControl,
              onTap: () => onRenew(b),
            )
          : null)
      : Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // Always in its place, greyed until someone claims the request: the row's buttons never move
            // under the pointer when a claim arrives.
            DeskButton(
              key: Key('account-request-settle-${b.id}'),
              label: 'Settle Bounty',
              semantics: b.claimCount > 0
                  ? 'Settle Bounty: ${b.title}'
                  : 'Settle Bounty: ${b.title}. Opens once someone claims it',
              tooltip: b.claimCount > 0 ? null : 'Opens once someone claims it',
              icon: AppIcons.settle,
              height: AppDesk.rowControl,
              onTap: b.claimCount > 0 ? () => onSettle(b) : null,
            ),
            const SizedBox(width: AppSpace.s8),
            Flexible(
              child: DeskRowActions(
                soft: <Widget>[
                  DeskButton(
                    key: Key('account-request-edit-${b.id}'),
                    label: 'Edit',
                    semantics: 'Edit ${b.title}',
                    height: AppDesk.rowControl,
                    onTap: () => onEdit(b),
                  ),
                  if (b.canRenew)
                    DeskButton(
                      key: Key('account-request-renew-${b.id}'),
                      label: 'Renew',
                      semantics: 'Renew ${b.title} for 30 days',
                      height: AppDesk.rowControl,
                      onTap: () => onRenew(b),
                    ),
                ],
                danger: DeskButton(
                  key: Key('account-request-take-down-${b.id}'),
                  label: 'Take down',
                  semantics: 'Take down ${b.title}',
                  colour: AppColors.danger,
                  height: AppDesk.rowControl,
                  onTap: () => onTakeDown(b),
                ),
              ),
            ),
          ],
        );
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
    // The practice copy answers at once; the server build asks Serverpod (closeMyRequest).
    onConfirm: () =>
        usesServer ? ref.read(lookingForWritesProvider).takeDown(b.id) : ref.read(bountyWritesProvider).takeDown(b.id),
    confirmKey: const Key('bounty-take-down-confirm'),
    cancelKey: const Key('bounty-take-down-cancel'),
    // In a laptop-width window: a dialog in the middle of it.
    asDialog: isDesktopWidth(context),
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
    required this.onRenew,
  });

  final Bounty bounty;
  final VoidCallback onOpen;
  final VoidCallback onSettle;
  final VoidCallback onEdit;
  final VoidCallback onTakeDown;
  final VoidCallback onRenew;

  /// One sentence on where the request stands. A request written by a student has an end ([Bounty.expiresAt]): their
  /// sentences say until when an open one stays up and that a closed one may have run out, and name who claimed it
  /// only once the names have come (the count comes first, with the list).
  static String explain(Bounty b) {
    final DateTime? until = b.expiresAt;
    if (until == null) {
      return switch (b.status) {
        BountyStatus.open when b.claims.isEmpty => 'On the Bounty Board. No claims yet.',
        BountyStatus.open =>
          'On the Bounty Board. Claimed by ${b.claims.map((BountyClaim c) => c.claimantName).join(', ')}.',
        BountyStatus.settled => b.stars == null
            ? 'Settled with ${b.settledWithName}. No rating was added.'
            : 'Settled with ${b.settledWithName}. You gave ${starsInWords(b.stars!)}.',
        BountyStatus.takenDown => 'Taken down. It is off the Bounty Board.',
      };
    }
    final String upTo = 'On the Bounty Board until ${bountyDay(until)}.';
    return switch (b.status) {
      BountyStatus.open when b.claimCount == 0 => '$upTo No claims yet.',
      BountyStatus.open when b.claims.isEmpty => '$upTo ${b.claimWords}.',
      BountyStatus.open => '$upTo Claimed by ${b.claims.map((BountyClaim c) => c.claimantName).join(', ')}.',
      BountyStatus.settled when b.settledWithName == null => 'Settled. It is off the Bounty Board.',
      // The server sends no stars back, so there "no rating" would be a guess.
      BountyStatus.settled => b.stars == null
          ? 'Settled with ${b.settledWithName}.${usesServer ? '' : ' No rating was added.'}'
          : 'Settled with ${b.settledWithName}. You gave ${starsInWords(b.stars!)}.',
      BountyStatus.takenDown => 'Closed on ${bountyDay(b.closedAt ?? until)}: taken down or ran out. Renew puts it '
          'back for 30 days.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final Bounty b = bounty;
    return Column(
      key: Key('account-request-${b.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          button: true,
          label: '${b.title}, ${b.kind.label}, ${bountyStatusWords(b)}. ${explain(b)}',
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
                          label: bountyStatusWords(b),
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
              if (b.claimCount > 0)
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
              // An open request can be kept up before it runs out.
              if (b.canRenew)
                _RowAction(
                  key: Key('account-request-renew-${b.id}'),
                  label: 'Renew',
                  semantics: 'Renew ${b.title} for 30 days',
                  icon: AppIcons.retry,
                  colour: AppColors.brandBlueBright,
                  onTap: onRenew,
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
        else if (b.canRenew)
          // A request closed without settling can be put back up.
          Wrap(
            alignment: WrapAlignment.end,
            children: <Widget>[
              _RowAction(
                key: Key('account-request-renew-${b.id}'),
                label: 'Renew',
                semantics: 'Renew ${b.title} for 30 days',
                icon: AppIcons.retry,
                colour: AppColors.brandBlueBright,
                onTap: onRenew,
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
