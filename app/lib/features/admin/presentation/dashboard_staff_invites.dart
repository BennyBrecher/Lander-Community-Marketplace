// The developer dashboard's College staff section: invite a member of a college's staff, and follow each invitation
// (the owner's decision of 2026-12-20: "they should skip the wizard and the whole regular signup process and can
// instead only become staff by being invited by devs").
//
// A developer gives a college, the person's name and their email. The server makes their sign-in and emails them a
// link to set a password; at their first sign-in they land on the staff dashboard, never in the students' wizard.
// The list shows every invitation, newest first, with "Send again" while it waits or once it expired, and
// "Withdraw" until it is accepted.
//
// ONE CORE, TWO LAYOUTS, as on the other record pages: [StaffInvitesCore] holds the answer and what each action does;
// the phone's card (here) and the desktop's table (dashboard_desktop_staff.dart) only draw. The form is ONE sheet,
// which the desktop layout opens as a dialog.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/dashboard/dashboard_sheets.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/haptics.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';
import 'dashboard_desktop_records.dart';
import 'dashboard_parts.dart';
import 'dashboard_records.dart';
import 'dashboard_sheets.dart';

/// What the list says while there is no invitation at all.
const String staffInvitesEmptyWords = 'No staff invitation yet.';

/// The words of the button that opens the form, and the form's title.
const String inviteStaffWords = 'Invite college staff';

/// The sentence at the top of the section.
const String staffInvitesLeadWords =
    "College staff join LCM only by a developer's invitation. They never see the students' sign-up.";

/// The chip of an invitation's state: green once accepted, yellow while it waits, grey once it is over.
Widget staffInviteChip(StaffInviteRow i) => DashChip(
  staffInviteStateWords(i.state),
  key: Key('dash-invite-state-${i.id}'),
  tone: switch (i.state) {
    StaffInviteState.accepted => DashTone.good,
    StaffInviteState.waiting => DashTone.waiting,
    StaffInviteState.expired || StaffInviteState.withdrawn => DashTone.quiet,
  },
);

/// When its email last went out ("2 days ago"), or that it never did.
String staffInviteSentWords(StaffInviteRow i, DateTime now) =>
    i.lastSentAt == null ? staffInviteNotSentWords : agoWords(i.lastSentAt!, now);

/// When a waiting invitation's link stops working ("27 Dec"); null for the others.
String? staffInviteExpiresWords(StaffInviteRow i) => i.state == StaffInviteState.waiting ? shortDay(i.expiresAt) : null;

/// What both layouts of the invitations share: the answer, the form, and what each action on an invitation does.
abstract class StaffInvitesCore<W extends ConsumerStatefulWidget> extends DashLoadState<W, List<StaffInviteRow>> {
  @override
  Future<AdminAnswer<List<StaffInviteRow>>> fetch() => ref.read(adminApiProvider).staffInvites();

  /// An invitation changed: this list, and the pages that show its traces (the activity log), read again.
  void _changed() {
    ref.read(dashChangesProvider.notifier).note();
    unawaited(reload());
  }

  /// Opens the form. Once an invitation was made, says so (or the server's follow-up sentence) and reads the list.
  Future<void> invite() async {
    playHaptic(ref, Haptic.selection);
    final StaffInviteDone? done = await showDashSheet<StaffInviteDone>(
      context,
      riseWithKeyboard: true,
      builder: (_) => const _InviteStaffSheet(),
    );
    if (done == null || !mounted) return;
    dashToast(context, ref, problem: null, done: done.note ?? 'Invited ${done.invite.name}. The email is on its way.');
    _changed();
  }

  /// "Send again", while it waits or once it expired; null for the others.
  DashDo? sendAgainAction(StaffInviteRow i) => !i.maySendAgain
      ? null
      : DashDo(
          key: Key('dash-invite-resend-${i.id}'),
          label: 'Send again',
          semantics: 'Send the invitation of ${i.name} again',
          onTap: () => unawaited(_sendAgain(i)),
        );

  /// "Withdraw", until it is accepted; null for the others.
  DashDo? withdrawAction(StaffInviteRow i) => !i.mayWithdraw
      ? null
      : DashDo(
          key: Key('dash-invite-withdraw-${i.id}'),
          label: 'Withdraw',
          semantics: 'Withdraw the invitation of ${i.name}',
          icon: AppIcons.takeDown,
          colour: AppColors.danger,
          onTap: () => unawaited(_withdraw(i)),
        );

  Future<void> _sendAgain(StaffInviteRow i) async {
    playHaptic(ref, Haptic.selection);
    final AdminAnswer<StaffInviteDone> answer = await ref.read(adminApiProvider).resendStaffInvite(i.id);
    if (!mounted) return;
    dashToast(
      context,
      ref,
      problem: answer.problemOrNull,
      done: answer.valueOrNull?.note ?? 'Sent the invitation of ${i.name} again.',
    );
    _changed();
  }

  Future<void> _withdraw(StaffInviteRow i) async {
    playHaptic(ref, Haptic.selection);
    final StaffInviteDone? done = await showDashActionSheet<StaffInviteDone>(
      context,
      keyPrefix: 'dash-withdraw-invite',
      title: 'Withdraw this invitation?',
      lines: const <String>['The link in the email stops working.'],
      confirmLabel: 'Withdraw',
      cancelLabel: 'Keep it',
      danger: true,
      onConfirm: (String _, String _) => ref.read(adminApiProvider).withdrawStaffInvite(i.id),
    );
    if (done == null || !mounted) return;
    dashToast(context, ref, problem: null, done: done.note ?? 'Withdrew the invitation of ${i.name}.');
    _changed();
  }
}

// ─── The phone's card ─────────────────────────────────────────────────────────────────────────────────────────────

class StaffInvitesCard extends ConsumerStatefulWidget {
  const StaffInvitesCard({super.key});

  @override
  ConsumerState<StaffInvitesCard> createState() => _StaffInvitesCardState();
}

class _StaffInvitesCardState extends StaffInvitesCore<StaffInvitesCard> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    return DashCard(
      key: const Key('dash-staff'),
      label: 'College staff',
      note: staffInvitesLeadWords,
      children: <Widget>[
        DashActions(
          children: <Widget>[
            DashAction(
              key: const Key('dash-staff-invite'),
              label: inviteStaffWords,
              icon: AppIcons.staffInvite,
              onTap: () => unawaited(invite()),
            ),
          ],
        ),
        ...rowsWhenLoaded('dash-invites', (List<StaffInviteRow> invites) {
          final List<StaffInviteRow> shown = _showAll ? invites : invites.take(dashRowsAtFirst).toList();
          return <Widget>[
            if (invites.isEmpty) const DashQuiet(staffInvitesEmptyWords, key: Key('dash-invites-empty')),
            for (final StaffInviteRow i in shown) _row(i, now),
            if (invites.length > shown.length)
              DashShowMore(hidden: invites.length - shown.length, onTap: () => setState(() => _showAll = true)),
          ];
        }),
      ],
    );
  }

  Widget _row(StaffInviteRow i, DateTime now) {
    final List<DashDo> actions = <DashDo>[?sendAgainAction(i), ?withdrawAction(i)];
    final String? expires = staffInviteExpiresWords(i);
    return Padding(
      key: Key('dash-invite-${i.id}'),
      padding: actions.isEmpty ? dashRowPadding : dashRowEndingInActions,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[Text(i.name, style: AppType.subheadStrong), staffInviteChip(i)],
          ),
          Text(i.email, style: AppType.footnote),
          Text('${i.collegeName} · invited by ${i.invitedByName}', style: AppType.footnote),
          Text(
            i.lastSentAt == null ? staffInviteNotSentWords : 'Last sent ${staffInviteSentWords(i, now)}',
            style: AppType.footnote,
          ),
          if (expires != null) Text('Expires $expires', style: AppType.footnote),
          if (actions.isNotEmpty) DashActions(children: <Widget>[for (final DashDo a in actions) a.asAction()]),
        ],
      ),
    );
  }
}

// ─── The form ─────────────────────────────────────────────────────────────────────────────────────────────────────

class _InviteStaffSheet extends ConsumerStatefulWidget {
  const _InviteStaffSheet();

  @override
  ConsumerState<_InviteStaffSheet> createState() => _InviteStaffSheetState();
}

class _InviteStaffSheetState extends ConsumerState<_InviteStaffSheet> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();

  /// The college chosen; null until the developer picks one, when the first real college stands in.
  String? _college;
  AdminProblem? _problem;
  bool _waiting = false;

  @override
  void initState() {
    super.initState();
    // The colleges are usually read already (the dashboard keeps them); if not, now.
    if (ref.read(adminCollegesProvider) == null) {
      unawaited(Future<void>.microtask(() => ref.read(adminCollegesProvider.notifier).load()));
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  /// The college the invitation is for: the one picked, or the first real college.
  String? _collegeChosen(List<CollegeRow> real) => _college ?? real.firstOrNull?.id;

  Future<void> _send(String? collegeId) async {
    if (_waiting) return;
    if (collegeId == null) return;
    setState(() => _waiting = true);
    final AdminAnswer<StaffInviteDone> answer = await ref
        .read(adminApiProvider)
        .inviteStaff(collegeId: collegeId, name: _name.text, email: _email.text);
    if (!mounted) return;
    switch (answer) {
      case AdminGot<StaffInviteDone>(:final StaffInviteDone value):
        playHaptic(ref, Haptic.success);
        Navigator.of(context).pop(value);
      case AdminRefused<StaffInviteDone>(:final AdminProblem problem):
        playHaptic(ref, Haptic.error);
        setState(() {
          _waiting = false;
          _problem = problem;
        });
    }
  }

  /// The server's sentence for [field], when its refusal named that entry.
  String? _under(String field) =>
      _problem?.kind == AdminProblemKind.invalid && _problem?.field == field ? _problem!.sentence : null;

  void _typed(String _) {
    if (_problem != null) setState(() => _problem = null);
  }

  void _pick(String? id) {
    if (id == null) return;
    setState(() {
      _college = id;
      if (_under('collegeId') != null) _problem = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<CollegeRow> real = <CollegeRow>[
      for (final CollegeRow c in ref.watch(adminCollegesProvider)?.valueOrNull ?? const <CollegeRow>[])
        if (!c.isDemo) c,
    ];
    final String? college = _collegeChosen(real);
    final AdminProblem? problem = _problem;
    // A refusal that names one of the entries shows under it; any other shows above the button.
    final bool underAField = <String>['name', 'email', 'collegeId'].any((String f) => _under(f) != null);
    final bool desktop = DashDesktop.of(context);
    final bool mayPress = !_waiting && college != null && problem?.kind != AdminProblemKind.notAllowed;
    // In a desktop dialog Enter in either box sends the form.
    final ValueChanged<String>? enter = desktop && mayPress ? (_) => unawaited(_send(college)) : null;
    return DashSheetBody(
      children: <Widget>[
        Semantics(header: true, child: const Text(inviteStaffWords, style: AppType.title3)),
        const SizedBox(height: AppSpace.s16),
        FormFieldLabel('College', required: true),
        if (desktop)
          Row(
            children: <Widget>[
              DeskCollegeMenu(
                keyPrefix: 'dash-invite',
                selected: college,
                all: false,
                realOnly: true,
                onChanged: _pick,
              ),
            ],
          )
        else
          DashCollegeChips(keyPrefix: 'dash-invite', selected: college, all: false, realOnly: true, onChanged: _pick),
        if (_under('collegeId') case final String sentence) ...<Widget>[
          const SizedBox(height: AppSpace.s8),
          ErrorLine(sentence, key: const Key('dash-invite-college-problem')),
        ],
        const SizedBox(height: AppSpace.s16),
        DashFormField(
          label: 'Name',
          controller: _name,
          placeholder: 'Their first and last name',
          fieldKey: const Key('dash-invite-name'),
          problem: _under('name'),
          onChanged: _typed,
          deskAutofocus: true,
          onSubmitted: enter,
        ),
        DashFormField(
          label: 'Email',
          controller: _email,
          placeholder: 'name@college.edu',
          fieldKey: const Key('dash-invite-email'),
          problem: _under('email'),
          onChanged: _typed,
          onSubmitted: enter,
          clearBelow: AppSpace.s40 + 56 + AppSpace.s8 + AppMetrics.minTapTarget + AppSpace.s24,
        ),
        Text(
          staffInviteFormNoteWords,
          key: const Key('dash-invite-note'),
          style: AppType.footnote.copyWith(color: AppColors.inkSecondary),
        ),
        const SizedBox(height: AppSpace.s16),
        if (problem != null && !underAField) ...<Widget>[
          if (desktop)
            ErrorLine(problem.sentence, key: const Key('dash-invite-problem'))
          else
            Center(child: ErrorLine(problem.sentence, key: const Key('dash-invite-problem'), centred: true)),
          const SizedBox(height: AppSpace.s12),
        ],
        DashSheetButtons(
          mainKey: const Key('dash-invite-submit'),
          label: _waiting ? 'Sending…' : 'Send invitation',
          onPressed: mayPress ? () => unawaited(_send(college)) : null,
          cancelKey: const Key('dash-invite-cancel'),
          onCancel: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
