// The desktop layout's College staff page: the invitations as a table, and "Invite college staff" in the page's
// header, which opens the form as a dialog. Developers only. The answer, the form and each action live in the core
// the phone's card stands on too (dashboard_staff_invites.dart); this page only draws.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../data/admin_models.dart';
import '../data/admin_words.dart';
import 'dashboard_desktop_records.dart';
import 'dashboard_screen.dart';
import 'dashboard_staff_invites.dart';

class DeskStaffPage extends ConsumerStatefulWidget {
  const DeskStaffPage({super.key});

  @override
  ConsumerState<DeskStaffPage> createState() => _DeskStaffPageState();
}

class _DeskStaffPageState extends StaffInvitesCore<DeskStaffPage> {
  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    final List<StaffInviteRow> invites = answer?.valueOrNull ?? const <StaffInviteRow>[];
    return DeskPage(
      title: DashSection.staff.label,
      sentence: staffInvitesLeadWords,
      scrolls: false,
      actions: <Widget>[
        DeskButton(
          key: const Key('dash-staff-invite'),
          label: inviteStaffWords,
          icon: AppIcons.staffInvite,
          kind: DeskButtonKind.filled,
          colour: AppColors.brandBlue,
          onTap: () => unawaited(invite()),
        ),
      ],
      child: KeyedSubtree(
        key: const Key('dash-staff'),
        child: DeskTable<StaffInviteRow>(
          rows: invites,
          rowKey: (StaffInviteRow i) => Key('dash-invite-${i.id}'),
          above: DeskToolbar(
            count: answer?.valueOrNull == null ? null : plural(invites.length, 'invitation'),
            children: const <Widget>[],
          ),
          instead: deskInsteadOfRows<List<StaffInviteRow>>(
            answer,
            keyPrefix: 'dash-invites',
            onRetry: () => unawaited(reload()),
            isEmpty: (List<StaffInviteRow> all) => all.isEmpty,
            emptyWords: staffInvitesEmptyWords,
          ),
          columns: <DeskColumn<StaffInviteRow>>[
            DeskColumn<StaffInviteRow>(
              label: 'Person',
              flex: 4,
              // A long email wraps to a second line like the College column, never cut (P17).
              // The name wraps to a second line instead of being cut (at 1024), and the email breaks only after "@"
              // and "." (C14, round 3).
              cell: (_, StaffInviteRow i) =>
                  DeskTwoLines(first: i.name, second: emailBreaks(i.email), firstLines: 2, secondLines: 2),
            ),
            // A college's whole name, on two lines when it needs them ("Lander College for Men"), never cut.
            DeskColumn<StaffInviteRow>(
              label: 'College',
              flex: 3,
              cell: (_, StaffInviteRow i) =>
                  Text(i.collegeName, key: Key('dash-invite-college-name-${i.id}'), maxLines: 2, style: DeskClip.plain),
            ),
            DeskColumn<StaffInviteRow>(label: 'Status', width: 104, cell: (_, StaffInviteRow i) => staffInviteChip(i)),
            DeskColumn<StaffInviteRow>(
              label: 'Invited by',
              width: 120,
              cell: (_, StaffInviteRow i) => _plain(i.invitedByName),
            ),
            DeskColumn<StaffInviteRow>(
              label: 'Last sent',
              width: 120,
              cell: (_, StaffInviteRow i) => _plain(staffInviteSentWords(i, now)),
            ),
            DeskColumn<StaffInviteRow>(
              label: 'Expires',
              width: 88,
              cell: (_, StaffInviteRow i) => _plain(staffInviteExpiresWords(i) ?? ''),
            ),
            DeskColumn<StaffInviteRow>(
              label: 'Actions',
              width: 148,
              end: true,
              cell: (_, StaffInviteRow i) => DeskRowActions(
                soft: <Widget>[if (sendAgainAction(i) case final DashDo again?) again.asButton()],
                danger: withdrawAction(i)?.asIconButton(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A plain cell: one line of ink, cut with "…" and a tooltip when it does not fit.
Widget _plain(String words) => DeskClip(words, style: DeskClip.plain);
