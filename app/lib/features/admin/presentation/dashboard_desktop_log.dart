// The desktop layout's activity log: the dashboards' own record as a table (when, who, what, which college), newest
// first, fifty lines at a time. It stands on the same core as the phone's card (dashboard_demo_log.dart,
// ActivityLogCore), which fetches the newest page and the older ones after it.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/app_tokens.dart';
import '../data/admin_models.dart';
import '../data/admin_words.dart';
import 'dashboard_demo_log.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'dashboard_desktop_records.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import 'dashboard_parts.dart';
import 'dashboard_screen.dart';

/// The columns of a table of log lines. The Overview's "Newest activity" uses them too, so a line reads the same
/// in both places.
List<DeskColumn<AuditEntry>> deskLogColumns(DateTime now) => <DeskColumn<AuditEntry>>[
  DeskColumn<AuditEntry>(
    label: 'When',
    width: 160,
    // How long ago, and under it the exact moment (the phone writes the two on one line, in brackets).
    cell: (_, AuditEntry e) => DeskTwoLines(first: agoWords(e.at, now), second: exactTime(e.at)),
  ),
  DeskColumn<AuditEntry>(
    label: 'Who',
    width: 148,
    cell: (_, AuditEntry e) => DeskClip(e.actorName, style: DeskClip.plain),
  ),
  DeskColumn<AuditEntry>(
    label: 'What',
    cell: (_, AuditEntry e) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(auditActionWords(e.action), style: DeskClip.strong),
        if ((e.detail ?? '').isNotEmpty) Text(e.detail!, style: AppType.footnote),
      ],
    ),
  ),
  DeskColumn<AuditEntry>(
    label: 'College',
    width: 136,
    cell: (_, AuditEntry e) => DeskClip(e.collegeName ?? '', style: DeskClip.plain),
  ),
];

class DeskLogPage extends ConsumerStatefulWidget {
  const DeskLogPage({super.key});

  @override
  ConsumerState<DeskLogPage> createState() => _DeskLogPageState();
}

class _DeskLogPageState extends ActivityLogCore<DeskLogPage> {
  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    readAgainWhenItChanges();
    final List<AuditEntry>? newest = answer?.valueOrNull;
    final List<AuditEntry> lines = <AuditEntry>[...?newest, ...older];
    final AdminProblem? problem = olderProblem;
    return DeskPage(
      title: DashSection.log.label,
      sentence: logNoteWords,
      scrolls: false,
      actions: <Widget>[
        if (newest != null)
          DeskButton(
            key: const Key('dash-log-refresh'),
            label: 'Refresh',
            icon: AppIcons.retry,
            onTap: () => unawaited(reload()),
          ),
      ],
      child: KeyedSubtree(
        key: const Key('dash-log'),
        child: DeskTable<AuditEntry>(
          top: true,
          rows: lines,
          rowKey: (AuditEntry e) => Key('dash-log-${e.id}'),
          columns: deskLogColumns(now),
          instead: deskInsteadOfRows<List<AuditEntry>>(
            answer,
            keyPrefix: 'dash-log',
            onRetry: () => unawaited(reload()),
            isEmpty: (List<AuditEntry> all) => all.isEmpty,
            emptyWords: logEmptyWords,
          ),
          // Under the last line: what went wrong fetching older ones, and the button that fetches them.
          below: problem == null && !(lines.isNotEmpty && mayHaveOlder)
              ? null
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppDesk.tableSide),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (problem != null) DashProblem(problem, keyPrefix: 'dash-log-older'),
                      if (lines.isNotEmpty && mayHaveOlder)
                        DashAction(
                          key: const Key('dash-log-older'),
                          label: olderWords,
                          onTap: loadingOlder ? null : () => unawaited(showOlder(lines.last.id)),
                        ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
