// The developer dashboard's last two cards: the test-data college (the server's code calls it the demo college),
// and the activity log.
//
// THE TEST-DATA COLLEGE is a separate college filled with made-up sellers and a cleaned copy of old marketplace posts,
// so search can be shown at full size without touching a real college's data. A developer can load it, clear it,
// and BROWSE it: while browsing, the normal app (Home, search, listing pages) shows the test-data college's listings,
// read only, and the server refuses posting and chat with a plain sentence. Home shows a banner with the way back
// (browsing_banner.dart).
//
// THE ACTIVITY LOG is the dashboards' own record: one line for every change made from them, newest first, fifty at
// a time.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/haptics.dart';
import '../../auth/data/server_session.dart';
import '../data/admin_api.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import 'dashboard_parts.dart';
import '../../../core/widgets/dashboard/dashboard_practice.dart';
import 'dashboard_sheets.dart';

/// Tells the rest of the app that the college being browsed changed: what the signed-in person may open is asked
/// again, and in the server build their profile is fetched again, which is what Home's banner and the fetched
/// listings follow (features/auth/data/session.dart, browsingCollegeNameProvider).
void browsingChanged(WidgetRef ref) {
  unawaited(ref.read(adminAccessProvider.notifier).load());
  if (usesServer) unawaited(ref.read(serverSessionProvider.notifier).refreshProfile());
}

// ─── The test-data college ─────────────────────────────────────────────────────────────────────────────────────────────

/// The quiet sentence under the test-data college's card.
const String demoNoteWords = 'Made-up sellers and listings in a college of their own, for showing search at full size.';

class DemoCollegeCard extends ConsumerStatefulWidget {
  const DemoCollegeCard({super.key});

  @override
  ConsumerState<DemoCollegeCard> createState() => _DemoCollegeCardState();
}

class _DemoCollegeCardState extends DashLoadState<DemoCollegeCard, DemoCollegeStatus> {
  @override
  Future<AdminAnswer<DemoCollegeStatus>> fetch() => ref.read(adminApiProvider).demoStatus();

  /// Shows the status an action answered with, and lets the cards that count things read again.
  void _show(DemoCollegeStatus status) {
    setState(() => answer = AdminGot<DemoCollegeStatus>(status));
    ref.read(dashChangesProvider.notifier).note();
  }

  Future<void> _load(DemoCollegeStatus now) async {
    playHaptic(ref, Haptic.selection);
    final DemoCollegeStatus? status = await showDashActionSheet<DemoCollegeStatus>(
      context,
      keyPrefix: 'dash-demo-load',
      title: 'Load the test-data college?',
      lines: <String>[
        'This creates the test-data college if it is not there yet, and loads ${plural(now.seedListings, 'listing')} '
            'into it from made-up sellers.',
        "It is a separate college: no real college's students ever see these listings, and nothing of theirs "
            'changes.',
      ],
      confirmLabel: 'Load the listings',
      onConfirm: (String _, String _) => ref.read(adminApiProvider).populateDemo(),
    );
    if (status == null || !mounted) return;
    _show(status);
    dashToast(
      context,
      ref,
      problem: null,
      done: 'Loaded ${plural(status.listings, 'listing')} into the test-data college.',
    );
  }

  Future<void> _browse(DemoCollegeStatus now) async {
    playHaptic(ref, Haptic.selection);
    final DemoCollegeStatus? status = await showDashActionSheet<DemoCollegeStatus>(
      context,
      keyPrefix: 'dash-demo-browse',
      title: 'Browse the test-data college?',
      lines: const <String>[
        "Home, search and listing pages will show the test-data college's listings instead of your own college's.",
        'It is read only: the server refuses posting and chat while you browse.',
        'A banner on Home takes you back to your own college. So does this card.',
      ],
      confirmLabel: 'Browse the test-data college',
      onConfirm: (String _, String _) => ref.read(adminApiProvider).setViewingCollege(now.collegeId),
    );
    if (status == null || !mounted) return;
    _show(status);
    browsingChanged(ref);
    dashToast(context, ref, problem: null, done: 'You are browsing the test-data college, read only.');
  }

  Future<void> _goBack() async {
    final AdminAnswer<DemoCollegeStatus> result = await ref.read(adminApiProvider).setViewingCollege(null);
    if (!mounted) return;
    dashToast(context, ref, problem: result.problemOrNull, done: 'You are back in your own college.');
    final DemoCollegeStatus? status = result.valueOrNull;
    if (status == null) return;
    _show(status);
    browsingChanged(ref);
  }

  Future<void> _clear() async {
    playHaptic(ref, Haptic.selection);
    final DemoCollegeStatus? status = await showDashActionSheet<DemoCollegeStatus>(
      context,
      keyPrefix: 'dash-demo-clear',
      title: 'Clear the test-data college?',
      lines: const <String>[
        'This removes every made-up seller and every listing of the test-data college.',
        'The college itself stays, empty, and can be loaded again. No real college is touched.',
      ],
      typeThis: clearDemoWord,
      typeWhat: 'these words',
      typeIgnoresCase: true,
      confirmLabel: 'Clear the test-data college',
      permanent: true,
      emailsDevelopers: true,
      onConfirm: (String typed, String _) => ref.read(adminApiProvider).clearDemo(typed),
    );
    if (status == null || !mounted) return;
    _show(status);
    dashToast(context, ref, problem: null, done: 'The test-data college is empty.');
  }

  @override
  Widget build(BuildContext context) => DashCard(
    key: const Key('dash-demo'),
    label: 'Test-data college',
    // On the desktop layout this card is alone on the "Test-data college" page, whose header already says so.
    deskTitle: '',
    note: demoNoteWords,
    children: rowsWhenLoaded('dash-demo', (DemoCollegeStatus s) {
      final bool exists = s.collegeId != null;
      final bool loaded = s.listings > 0 || s.sellers > 0;
      return <Widget>[
        // Demo build only: what the two buttons do in a practice copy, where there is no real server to load.
        if (!usesServer) const DashQuiet(practiceTestDataWords, key: Key('dash-demo-practice')),
        if (!exists)
          const DashQuiet('The test-data college has not been created yet.', key: Key('dash-demo-none'))
        else ...<Widget>[
          DashFact(label: 'College', value: s.collegeName ?? 'Test-data college'),
          DashFact(key: const Key('dash-demo-sellers'), label: 'Made-up sellers', value: countWords(s.sellers)),
          DashFact(key: const Key('dash-demo-listings'), label: 'Listings loaded', value: countWords(s.listings)),
        ],
        // What a load would put in: the listings in the seed (the file the demo content is loaded from, built into
        // the server) and that file's version.
        DashFact(label: 'Ready to load', value: '${plural(s.seedListings, 'listing')} (${s.seedVersion})'),
        if (s.viewing)
          Padding(
            key: const Key('dash-demo-viewing'),
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              children: <Widget>[
                const DashChip('Browsing', tone: DashTone.waiting),
                const SizedBox(width: AppSpace.s8),
                Expanded(
                  child: Text(
                    'You are browsing the test-data college. Home, search and listing pages show its listings, read only.',
                    style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                  ),
                ),
              ],
            ),
          ),
        DashActions(
          children: <Widget>[
            if (!loaded)
              DashAction(
                key: const Key('dash-demo-load'),
                label: 'Load the test-data college',
                onTap: () => unawaited(_load(s)),
              ),
            if (exists && !s.viewing)
              DashAction(
                key: const Key('dash-demo-browse'),
                label: 'Browse the test-data college',
                onTap: () => unawaited(_browse(s)),
              ),
            if (s.viewing)
              DashAction(
                key: const Key('dash-demo-back'),
                label: 'Back to my college',
                onTap: () => unawaited(_goBack()),
              ),
          ],
        ),
        // Clearing is the one permanent action here: last, on a row of its own, in red.
        if (loaded)
          DashDangerLine(
            actionKey: const Key('dash-demo-clear'),
            label: 'Clear the test-data college…',
            icon: AppIcons.delete,
            onTap: () => unawaited(_clear()),
          ),
      ];
    }),
  );
}

// ─── The activity log ─────────────────────────────────────────────────────────────────────────────────────────────

/// How many lines the server answers with at a time.
const int auditPageSize = 50;

class ActivityLogCard extends ConsumerStatefulWidget {
  const ActivityLogCard({super.key});

  @override
  ConsumerState<ActivityLogCard> createState() => _ActivityLogCardState();
}

/// The quiet sentence under the activity log, and what it says while it is empty.
const String logNoteWords = 'One line for every change made from the staff and developer dashboards. Newest first.';
const String logEmptyWords = 'Nothing has been changed from the dashboards yet.';

/// What both layouts of the activity log share: the newest page, the older pages fetched after it, and fetching
/// one more.
abstract class ActivityLogCore<W extends ConsumerStatefulWidget> extends DashLoadState<W, List<AuditEntry>> {
  /// Older lines fetched with "Show older lines", after the newest page.
  final List<AuditEntry> older = <AuditEntry>[];

  /// False once a page came back short: there is nothing older to ask for.
  bool mayHaveOlder = true;
  bool loadingOlder = false;

  /// What went wrong fetching an older page, shown above its button.
  AdminProblem? olderProblem;

  @override
  Future<AdminAnswer<List<AuditEntry>>> fetch() async {
    final AdminAnswer<List<AuditEntry>> newest = await ref.read(adminApiProvider).auditLog();
    // A fresh first page starts the list again.
    if (newest case AdminGot<List<AuditEntry>>(:final List<AuditEntry> value)) {
      older.clear();
      mayHaveOlder = value.length >= auditPageSize;
      olderProblem = null;
    }
    return newest;
  }

  Future<void> showOlder(String beforeId) async {
    if (loadingOlder) return;
    setState(() => loadingOlder = true);
    final AdminAnswer<List<AuditEntry>> page = await ref.read(adminApiProvider).auditLog(beforeId: beforeId);
    if (!mounted) return;
    setState(() {
      loadingOlder = false;
      olderProblem = page.problemOrNull;
      final List<AuditEntry>? lines = page.valueOrNull;
      if (lines != null) {
        older.addAll(lines);
        mayHaveOlder = lines.length >= auditPageSize;
      }
    });
  }

  /// Call from build: anything changed from another card adds a line here, so the log reads again.
  void readAgainWhenItChanges() => ref.listen<int>(dashChangesProvider, (_, _) => unawaited(reload()));

  /// The words on "Show 50 older lines", and on it while the page is on its way.
  String get olderWords => loadingOlder ? 'Loading…' : 'Show $auditPageSize older lines';

  /// Who did it, for which college, and when, as the pieces of one quiet line.
  static List<String> byLine(AuditEntry e, DateTime now) => <String>[
    'By ${e.actorName}',
    if ((e.collegeName ?? '').isNotEmpty) e.collegeName!,
    agoWithExact(e.at, now),
  ];
}

class _ActivityLogCardState extends ActivityLogCore<ActivityLogCard> {
  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    readAgainWhenItChanges();
    return DashCard(
      key: const Key('dash-log'),
      label: 'Activity log',
      note: logNoteWords,
      children: rowsWhenLoaded('dash-log', (List<AuditEntry> newest) {
        final List<AuditEntry> lines = <AuditEntry>[...newest, ...older];
        return <Widget>[
          if (lines.isEmpty) const DashQuiet(logEmptyWords, key: Key('dash-log-empty')),
          for (final AuditEntry e in lines)
            Padding(
              key: Key('dash-log-${e.id}'),
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(auditActionWords(e.action), style: AppType.subheadStrong),
                  if ((e.detail ?? '').isNotEmpty)
                    Text(e.detail!, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
                  Text(ActivityLogCore.byLine(e, now).join(' · '), style: AppType.footnote),
                ],
              ),
            ),
          if (olderProblem != null) DashProblem(olderProblem!, keyPrefix: 'dash-log-older'),
          DashActions(
            children: <Widget>[
              DashAction(
                key: const Key('dash-log-refresh'),
                label: 'Refresh',
                icon: AppIcons.retry,
                onTap: () => unawaited(reload()),
              ),
              if (lines.isNotEmpty && mayHaveOlder)
                DashAction(
                  key: const Key('dash-log-older'),
                  label: olderWords,
                  onTap: loadingOlder ? null : () => unawaited(showOlder(lines.last.id)),
                ),
            ],
          ),
        ];
      }),
    );
  }
}
