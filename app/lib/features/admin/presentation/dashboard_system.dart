// The developer dashboard's cards about the system itself: Health, then AWS (the database server, email, the
// machine, the alarms, the photo bucket) and this month's cost.
//
// The five AWS cards show parts of ONE answer (data/admin_providers.dart, cloudOverviewProvider). Each part arrives
// as a value or as a sentence saying why it could not be read; a part's sentence is shown inside that part's card,
// and the other cards keep working. A server started without its AWS settings (a laptop) says so calmly: that is
// not an error.
//
// THE COST IS NEVER READ BY ITSELF. AWS bills one cent for each fresh reading, so the cost card does nothing until
// its button is pressed, and the button says what a press may cost.
import 'dart:async';

import 'package:flutter/services.dart' show TextInputAction, TextInputType;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/haptics.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import 'dashboard_parts.dart';
import 'dashboard_sheets.dart';

/// The one calm sentence for a server with no AWS settings.
const String cloudNotConfiguredWords =
    'This server was started without its AWS settings, so there is nothing to read here. That is normal on a laptop.';

/// What a card says when AWS answered but held neither a reading nor a reason for this part.
const String cloudNoReadingWords = 'AWS gave no reading for this part.';

/// How often the database card reads AWS again while the database is between two states (stopping, starting).
const Duration databaseWatchEvery = Duration(seconds: 3);

/// What the database card says in place of "Stop database" on a machine with no start passphrase set. The server
/// would refuse the Stop anyway (nothing could start the database again), so the card says so before anyone types a
/// confirmation.
const String stopSwitchedOffWords =
    'Stop is switched off: no start passphrase is set on the machine, so LCM could not start the database again. '
    'See step 27 of the setup guide.';

// ─── Health ───────────────────────────────────────────────────────────────────────────────────────────────────────

class HealthCard extends ConsumerStatefulWidget {
  const HealthCard({super.key});

  @override
  ConsumerState<HealthCard> createState() => _HealthCardState();
}

/// What both layouts of Health share: the one answer, and reading it again.
abstract class HealthCore<W extends ConsumerStatefulWidget> extends DashLoadState<W, SystemHealth> {
  @override
  Future<AdminAnswer<SystemHealth>> fetch() => ref.read(adminApiProvider).health();
}

/// Health's facts, in three groups. The phone's card lists them one after the other; the desktop layout gives each
/// group a panel of its own. Both show exactly these, in this order.
///
/// The server program itself: when it started, and whether it is the newest build.
List<Widget> healthServerFacts(SystemHealth h, DateTime now) {
  final BuildFreshness fresh = buildFreshness(h);
  final String? deployed = h.deployedCommit;
  final String? latest = h.latestCommit;
  return <Widget>[
    DashFact(label: 'Server started', value: agoWithExact(h.serverStartedAt, now)),
    DashFact(
      key: const Key('dash-health-build'),
      label: 'Build',
      value: switch (fresh) {
        BuildFreshness.upToDate => '${freshnessWords(fresh)} (${shortCommit(deployed!)})',
        BuildFreshness.newerOnGitHub =>
          '${freshnessWords(fresh)} (running ${shortCommit(deployed!)}, newest ${shortCommit(latest!)})',
        BuildFreshness.unknown => freshnessWords(fresh),
      },
    ),
  ];
}

/// The database, as the server program reaches it.
List<Widget> healthDatabaseFacts(SystemHealth h) => <Widget>[
  DashFact(
    key: const Key('dash-health-database'),
    label: 'Database',
    value: h.databaseOk ? (h.databaseMs == null ? 'Answering' : 'Answering in ${h.databaseMs} ms') : 'Not answering',
  ),
  if (h.databaseVersion != null) DashFact(label: 'Database version', value: 'PostgreSQL ${h.databaseVersion}'),
  if (h.databaseSizeBytes != null) DashFact(label: 'Database size', value: bytesWords(h.databaseSizeBytes!)),
  // A "table change" is a migration: a dated change to the database's tables. This is the newest one applied.
  if (h.migrationVersion != null)
    DashFact(
      key: const Key('dash-health-table-change'),
      label: 'Newest table change',
      value: _tableChangeWords(h.migrationVersion!),
      phoneValue: _tableChangeWords(h.migrationVersion!, phone: true),
    ),
];

/// A table change's name is the moment it was made, in UTC to the thousandth of a second ("20261130065632039"):
/// the name, and that moment in words beside it ("20261130065632039 (30 Nov 2026, 6:56 AM UTC)"; 2026-12-17: the bare
/// number said nothing). A name that is not such a moment is shown as it is. On a [phone] the moment goes on a line of
/// its own under the name, held together, so neither is broken.
String _tableChangeWords(String name, {bool phone = false}) {
  final RegExpMatch? m = RegExp(r'^(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})(\d{3})$').firstMatch(name);
  if (m == null) return name;
  final List<int> p = <int>[for (int i = 1; i <= 7; i++) int.parse(m.group(i)!)];
  final DateTime at = DateTime.utc(p[0], p[1], p[2], p[3], p[4], p[5], p[6]);
  // A month 13 or an hour 25 is no moment: DateTime would roll it over into the next.
  if (at.month != p[1] || at.day != p[2] || at.hour != p[3] || at.minute != p[4] || at.second != p[5]) return name;
  if (phone) return '$name\n(${'${exactTime(at)} UTC'.replaceAll(' ', '\u00A0')})';
  return '$name (${exactTime(at)} UTC)';
}

/// The sign-in server, and the certificate that makes the site's address start with https.
List<Widget> healthSignInFacts(SystemHealth h, DateTime now) {
  final DateTime? certificate = h.certificateExpiresAt;
  return <Widget>[
    DashFact(
      label: 'Sign-in server (Keycloak)',
      value: h.keycloakOk ? (h.keycloakMs == null ? 'Answering' : 'Answering in ${h.keycloakMs} ms') : 'Not answering',
    ),
    DashFact(
      label: 'HTTPS certificate',
      value: certificate == null ? 'Unknown' : 'Runs out ${agoWithExact(certificate, now)}',
    ),
  ];
}

class _HealthCardState extends HealthCore<HealthCard> {
  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    return DashCard(
      key: const Key('dash-health'),
      label: 'Health',
      children: rowsWhenLoaded(
        'dash-health',
        (SystemHealth h) => <Widget>[
          ...healthServerFacts(h, now),
          ...healthDatabaseFacts(h),
          ...healthSignInFacts(h, now),
          DashActions(
            alignEnd: true,
            children: <Widget>[
              DashAction(
                key: const Key('dash-health-refresh'),
                label: 'Check again',
                icon: AppIcons.retry,
                onTap: () => unawaited(reload()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── AWS: the shared answer ───────────────────────────────────────────────────────────────────────────────────────

/// The rows of one AWS card: "loading", the whole reading's problem, the calm "not configured" sentence, this
/// part's own error sentence, or [rows] built from the part.
List<Widget> _cloudRows<T extends Object>(
  WidgetRef ref, {
  required String keyPrefix,
  required T? Function(CloudOverview overview) part,
  required String? Function(CloudOverview overview) error,
  required List<Widget> Function(T part, CloudOverview overview) rows,
}) {
  final AdminAnswer<CloudOverview>? answer = ref.watch(cloudOverviewProvider);
  switch (answer) {
    case null:
      return <Widget>[DashLoading(key: Key('$keyPrefix-loading'))];
    case AdminRefused<CloudOverview>(:final AdminProblem problem):
      return <Widget>[
        DashProblem(
          problem,
          keyPrefix: keyPrefix,
          onRetry: () => unawaited(ref.read(cloudOverviewProvider.notifier).load(refresh: true)),
        ),
      ];
    case AdminGot<CloudOverview>(value: final CloudOverview overview):
      if (!overview.configured) {
        return <Widget>[DashQuiet(cloudNotConfiguredWords, key: Key('$keyPrefix-unconfigured'))];
      }
      final T? value = part(overview);
      if (value != null) return rows(value, overview);
      final String? why = error(overview);
      return <Widget>[
        if (why != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
            child: ErrorLine(why, key: Key('$keyPrefix-error')),
          )
        else
          DashQuiet(cloudNoReadingWords, key: Key('$keyPrefix-none')),
      ];
  }
}

/// The one card that stands in for all of AWS on a server that has no AWS settings: a calm sentence, not an error.
class CloudOffCard extends StatelessWidget {
  const CloudOffCard({super.key});

  @override
  Widget build(BuildContext context) => const DashCard(
    key: Key('dash-aws-off'),
    label: 'AWS',
    children: <Widget>[DashQuiet(cloudNotConfiguredWords, key: Key('dash-aws-off-words'))],
  );
}

// ─── AWS: the database ────────────────────────────────────────────────────────────────────────────────────────────

/// How much room the database server has left, in words: "17.2 GB free of 20 GB". Null when AWS gave neither
/// number.
String? databaseStorageWords(DatabasePower db) {
  final int? free = db.freeStorageBytes;
  final int? size = db.allocatedGb;
  if (size == null && free == null) return null;
  return <String>[
    if (free != null) '${bytesWords(free)} free',
    if (size != null) free == null ? '$size GB' : 'of $size GB',
  ].join(' ');
}

class DatabaseCard extends ConsumerStatefulWidget {
  const DatabaseCard({super.key});

  @override
  ConsumerState<DatabaseCard> createState() => _DatabaseCardState();
}

class _DatabaseCardState extends ConsumerState<DatabaseCard> {
  /// True once Stop was sent from this page: the card then says what that means and where Start is.
  bool _stopSent = false;

  /// Reads AWS again a few seconds from now, while the database is between two states.
  Timer? _watch;

  @override
  void dispose() {
    _watch?.cancel();
    super.dispose();
  }

  Future<void> _refresh() => ref.read(cloudOverviewProvider.notifier).load(refresh: true);

  /// While AWS says "stopping", "starting" or "backing-up", look again shortly, so the card follows it by itself.
  void _watchWhileMoving(String status) {
    final bool moving = status != 'available' && status != 'stopped';
    if (!moving) {
      _watch?.cancel();
      _watch = null;
    } else if (!(_watch?.isActive ?? false)) {
      _watch = Timer(databaseWatchEvery, () {
        if (mounted) unawaited(_refresh());
      });
    }
  }

  Future<void> _stop(DatabasePower db) async {
    playHaptic(ref, Haptic.selection);
    final String? status = await showDashActionSheet<String>(
      context,
      keyPrefix: 'dash-stop',
      title: 'Stop the database?',
      lines: <String>[
        'This stops the database server ${db.instanceId}.',
        'While it is stopped, nobody can sign in to LCM or use it, and this dashboard cannot load.',
        'To start it again, open the public status page and type the start passphrase.',
        'AWS starts a stopped database by itself after 7 days.',
      ],
      typeThis: db.instanceId,
      typeWhat: "the database server's name",
      confirmLabel: 'Stop database',
      danger: true,
      emailsDevelopers: true,
      onConfirm: (String typed, String _) => ref.read(adminApiProvider).stopDatabase(typed),
    );
    if (status == null || !mounted) return;
    setState(() => _stopSent = true);
    dashToast(
      context,
      ref,
      problem: null,
      done: 'Stop sent. AWS says the database is ${statusChipWords(status).toLowerCase()}.',
    );
    unawaited(_refresh());
  }

  Future<void> _snapshot() async {
    playHaptic(ref, Haptic.selection);
    final String? status = await showDashActionSheet<String>(
      context,
      keyPrefix: 'dash-snapshot',
      title: 'Save a snapshot now?',
      lines: const <String>[
        'This asks AWS to save a copy of the whole database as it is right now.',
        'LCM keeps working while AWS saves it. The copy stays in AWS until someone deletes it there.',
      ],
      confirmLabel: 'Save snapshot',
      onConfirm: (String _, String _) => ref.read(adminApiProvider).snapshotDatabase(),
    );
    if (status == null || !mounted) return;
    dashToast(
      context,
      ref,
      problem: null,
      done: 'Snapshot started. AWS says the database is ${statusChipWords(status).toLowerCase()}.',
    );
    unawaited(_refresh());
  }

  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    // The watch is set from what AWS last said, every time the card is drawn with a new reading.
    final String? status = ref.watch(cloudOverviewProvider)?.valueOrNull?.database?.status;
    if (status != null) _watchWhileMoving(status);
    // On the desktop layout "Refresh" is the AWS page's own button, at the top right: it reads all of AWS again, not
    // only this panel's part.
    final bool desktop = DashDesktop.of(context);
    return DashCard(
      key: const Key('dash-database'),
      label: 'AWS · Database',
      deskTitle: 'Database',
      children: <Widget>[
        ..._cloudRows<DatabasePower>(
          ref,
          keyPrefix: 'dash-database',
          part: (CloudOverview o) => o.database,
          error: (CloudOverview o) => o.databaseError,
          rows: (DatabasePower db, CloudOverview overview) {
            final String? storage = databaseStorageWords(db);
            final DateTime? restorable = db.latestRestorableTime;
            return <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(db.instanceId, key: const Key('dash-database-name'), style: AppType.headline),
                    ),
                    DashChip(
                      statusChipWords(db.status),
                      key: const Key('dash-database-status'),
                      tone: toneForDatabase(db.status),
                    ),
                  ],
                ),
              ),
              if (db.engineVersion != null || db.instanceClass != null)
                DashFact(
                  label: 'Runs',
                  value: <String>[
                    if (db.engineVersion != null) 'PostgreSQL ${db.engineVersion}',
                    if (db.instanceClass != null) 'on ${db.instanceClass}',
                  ].join(' '),
                ),
              if (storage != null) DashFact(label: 'Storage', value: storage),
              if (db.connections != null) DashFact(label: 'Connections open', value: countWords(db.connections!)),
              if (db.backupRetentionDays != null)
                DashFact(label: 'Backups kept for', value: plural(db.backupRetentionDays!, 'day')),
              if (restorable != null) DashFact(label: 'Newest restore point', value: agoWithExact(restorable, now)),
              if (db.deletionProtection != null)
                DashFact(label: 'Deletion protection', value: db.deletionProtection! ? 'On' : 'Off'),
              DashFact(label: 'Read from AWS', value: agoWords(overview.fetchedAt, now)),
              DashActions(
                children: <Widget>[
                  if (!desktop)
                    DashAction(
                      key: const Key('dash-database-refresh'),
                      label: 'Refresh',
                      icon: AppIcons.retry,
                      onTap: () => unawaited(_refresh()),
                    ),
                  DashAction(
                    key: const Key('dash-database-snapshot'),
                    label: 'Snapshot now',
                    onTap: db.isAvailable ? () => unawaited(_snapshot()) : null,
                  ),
                ],
              ),
              // Stopping takes LCM down for everyone, so it is set apart from the two harmless actions: a row of its
              // own, in red. It is offered only while AWS says "available" (the one state it can be stopped from),
              // and only when the server says it would accept a Stop at all; otherwise the row says why not.
              if (db.isAvailable && overview.stopAllowed)
                DashDangerLine(
                  actionKey: const Key('dash-database-stop'),
                  label: 'Stop database…',
                  onTap: () => unawaited(_stop(db)),
                )
              else if (db.isAvailable)
                const DashQuiet(stopSwitchedOffWords, key: Key('dash-database-stop-off')),
            ];
          },
        ),
        if (_stopSent)
          Padding(
            key: const Key('dash-database-stop-note'),
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Stop was sent from this page. Once the database is down, nobody can sign in and this dashboard '
                  'cannot load. Start it again from the status page.',
                  style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                ),
                DashAction(
                  key: const Key('dash-database-open-status'),
                  label: 'Open the status page',
                  onTap: () => unawaited(context.push(RoutePaths.status)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ─── AWS: email ───────────────────────────────────────────────────────────────────────────────────────────────────

class EmailCard extends ConsumerStatefulWidget {
  const EmailCard({super.key});

  @override
  ConsumerState<EmailCard> createState() => _EmailCardState();
}

class _EmailCardState extends ConsumerState<EmailCard> {
  final TextEditingController _address = TextEditingController();

  /// The server's sentence about the address typed, or null.
  String? _addressProblem;
  bool _sending = false;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _addTester() async {
    if (_sending) return;
    setState(() => _sending = true);
    final AdminProblem? problem = await ref.read(adminApiProvider).addTesterEmail(_address.text);
    if (!mounted) return;
    setState(() {
      _sending = false;
      _addressProblem = problem?.kind == AdminProblemKind.invalid ? problem!.sentence : null;
    });
    if (problem?.kind == AdminProblemKind.invalid) {
      playHaptic(ref, Haptic.error);
      return;
    }
    // The address itself is never put in a toast.
    dashToast(context, ref, problem: problem, done: 'Asked SES to email that address a confirmation link.');
    if (problem == null) {
      _address.clear();
      unawaited(ref.read(cloudOverviewProvider.notifier).load(refresh: true));
    }
  }

  @override
  Widget build(BuildContext context) => DashCard(
    key: const Key('dash-email'),
    label: 'AWS · Email',
    deskTitle: 'Email',
    children: _cloudRows<EmailStatus>(
      ref,
      keyPrefix: 'dash-email',
      part: (CloudOverview o) => o.email,
      error: (CloudOverview o) => o.emailError,
      rows: (EmailStatus email, CloudOverview _) => <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  email.productionAccess
                      ? 'Production: mail reaches any address.'
                      : 'Sandbox: mail reaches confirmed addresses only.',
                  key: const Key('dash-email-mode'),
                  style: AppType.subheadStrong,
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              DashChip(
                email.sendingEnabled ? 'Sending is on' : 'Sending is off',
                tone: email.sendingEnabled ? DashTone.good : DashTone.bad,
              ),
            ],
          ),
        ),
        DashFact(
          label: 'Sent in the last 24 hours',
          value: '${numberWords(email.sentLast24Hours)} of ${numberWords(email.max24HourSend)} allowed',
        ),
        DashFact(label: 'Fastest sending allowed', value: '${numberWords(email.maxSendRate)} a second'),
        // SES calls these the bounce rate and the complaint rate: the share of mail that could not be delivered, and
        // the share a reader marked as spam. The rows say what they mean; short labels keep each on one line.
        DashFact(label: 'Could not be delivered', value: percentWords(email.bounceRate)),
        DashFact(label: 'Marked as spam', value: percentWords(email.complaintRate)),
        for (final EmailIdentity identity in email.identities)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      DashName(identity.name, style: AppType.subheadStrong),
                      Text(identity.isDomain ? 'A whole domain' : 'One address', style: AppType.footnote),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.s8),
                DashChip(
                  identity.verified ? 'Confirmed' : 'Waiting for its owner',
                  tone: identity.verified ? DashTone.good : DashTone.waiting,
                ),
              ],
            ),
          ),
        if (email.productionAccess)
          const DashQuiet('SES is out of its sandbox, so no tester addresses are needed.')
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Text('Add a tester address', style: AppType.subheadStrong),
                const SizedBox(height: AppSpace.s4),
                const Text(
                  'While SES is in its sandbox, LCM can only send to confirmed addresses. This asks SES to email '
                  'the address a link. Once its owner presses the link, LCM can send to it.',
                  style: AppType.footnote,
                ),
                const SizedBox(height: AppSpace.s8),
                DashTextBox(
                  key: const Key('dash-email-address'),
                  controller: _address,
                  placeholder: 'name@school.edu',
                  keyboard: TextInputType.emailAddress,
                  error: _addressProblem != null,
                  action: TextInputAction.done,
                  // Its button stays in view above the keyboard with it.
                  clearBelow: AppSpace.s8 + AppMetrics.minTapTarget + AppSpace.s12,
                  onChanged: (_) {
                    if (_addressProblem != null) setState(() => _addressProblem = null);
                  },
                  onSubmitted: (_) => unawaited(_addTester()),
                ),
                if (_addressProblem != null) ...<Widget>[
                  const SizedBox(height: AppSpace.s8),
                  ErrorLine(_addressProblem!, key: const Key('dash-email-address-problem')),
                ],
                DashActions(
                  alignEnd: true,
                  children: <Widget>[
                    DashAction(
                      key: const Key('dash-email-add'),
                      label: _sending ? 'Asking SES…' : 'Send the confirmation link',
                      onTap: _sending ? null : () => unawaited(_addTester()),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

// ─── AWS: the machine, the alarms, the photo bucket ───────────────────────────────────────────────────────────────

class MachineCard extends ConsumerWidget {
  const MachineCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => DashCard(
    key: const Key('dash-machine'),
    label: 'AWS · Machine',
    deskTitle: 'Machine',
    note: 'LCM runs on this machine, so it is never stopped from here.',
    children: _cloudRows<MachineHealth>(
      ref,
      keyPrefix: 'dash-machine',
      part: (CloudOverview o) => o.machine,
      error: (CloudOverview o) => o.machineError,
      rows: (MachineHealth machine, CloudOverview _) => <Widget>[
        if (machine.instanceId != null) DashFact(label: 'Machine', value: machine.instanceId!),
        DashFact(
          key: const Key('dash-machine-checks'),
          label: "AWS's own status checks",
          value: switch (machine.statusCheckFailed) {
            null => 'Unknown',
            true => 'Failed in the last ten minutes',
            false => 'Passing',
          },
        ),
        // AWS reports this one as a percent already (3.4 means 3.4 %), not as a fraction.
        DashFact(
          label: 'Processor in use',
          value: machine.cpuPercent == null ? 'Unknown' : '${numberWords(machine.cpuPercent!)} %',
        ),
        DashFact(
          label: 'Processor credits saved up',
          value: machine.cpuCreditBalance == null ? 'Unknown' : numberWords(machine.cpuCreditBalance!),
        ),
      ],
    ),
  );
}

class AlarmsCard extends ConsumerWidget {
  const AlarmsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => DashCard(
    key: const Key('dash-alarms'),
    label: 'AWS · Alarms',
    deskTitle: 'Alarms',
    children: _cloudRows<List<CloudAlarm>>(
      ref,
      keyPrefix: 'dash-alarms',
      part: (CloudOverview o) => o.alarms,
      error: (CloudOverview o) => o.alarmsError,
      rows: (List<CloudAlarm> alarms, CloudOverview _) => <Widget>[
        if (alarms.isEmpty) const DashQuiet('No alarms are set up.', key: Key('dash-alarms-empty')),
        for (final CloudAlarm alarm in alarms)
          // As tall as a fact row at least, so the cards of this section keep one rhythm; a one-line alarm sits in
          // the middle of its row, one with a reason starts at the top.
          Container(
            key: Key('dash-alarm-${alarm.name}'),
            constraints: const BoxConstraints(minHeight: AppCards.factRow),
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              crossAxisAlignment: (alarm.reason ?? '').isEmpty ? CrossAxisAlignment.center : CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      DashName(alarm.name, style: AppType.subheadStrong),
                      if ((alarm.reason ?? '').isNotEmpty) Text(alarm.reason!, style: AppType.footnote),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.s8),
                DashChip(
                  alarmStateWords(alarm.state),
                  tone: switch (alarm.state) {
                    'OK' => DashTone.good,
                    'ALARM' => DashTone.bad,
                    _ => DashTone.waiting,
                  },
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class StorageCard extends ConsumerWidget {
  const StorageCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => DashCard(
    key: const Key('dash-storage'),
    label: 'AWS · Photo storage',
    deskTitle: 'Photo storage',
    children: _cloudRows<PhotoStorage>(
      ref,
      keyPrefix: 'dash-storage',
      part: (CloudOverview o) => o.storage,
      error: (CloudOverview o) => o.storageError,
      rows: (PhotoStorage storage, CloudOverview _) => <Widget>[
        DashFact(label: 'Bucket', value: storage.bucket),
        DashFact(
          label: 'Photos kept',
          value: storage.truncated ? '${countWords(storage.objects)} or more' : countWords(storage.objects),
        ),
        DashFact(
          key: const Key('dash-storage-size'),
          label: 'Size',
          value: storage.truncated ? '${bytesWords(storage.bytes)} or more' : bytesWords(storage.bytes),
        ),
        if (storage.truncated)
          const DashQuiet('The bucket holds more files than LCM counts in one go, so these are the least it holds.'),
      ],
    ),
  );
}

// ─── AWS: the job queues ──────────────────────────────────────────────────────────────────────────────────────────

/// The two job queues (AWS's SQS): for each its name and what it carries, how many jobs wait, are being worked on
/// and are held back, how long the oldest has waited, and how many failed five times and sit in its dead-letter
/// queue. A queue that does not exist yet says so in one quiet line; one AWS would not read says why, like the
/// other cards' failed parts.
class QueuesCard extends ConsumerWidget {
  const QueuesCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => DashCard(
    key: const Key('dash-queues'),
    label: 'AWS · Queues',
    deskTitle: 'Queues',
    note: "A job that fails five times is moved to its queue's dead-letter queue, which stays empty when all is well.",
    children: _cloudRows<List<QueueFigures>>(
      ref,
      keyPrefix: 'dash-queues',
      part: (CloudOverview o) => o.queues.isEmpty ? null : o.queues,
      error: (CloudOverview _) => null,
      rows: (List<QueueFigures> queues, CloudOverview _) => <Widget>[
        for (final QueueFigures queue in queues) ..._queueRows(queue),
      ],
    ),
  );

  static List<Widget> _queueRows(QueueFigures queue) {
    final String p = 'dash-queue-${queue.key}';
    final String? problem = queue.problem;
    // A sentence about the dead-letter queue alone means the queue itself was read; any other sentence means its
    // own figures could not be read, so none are shown (zeros would read as "nothing is waiting").
    final bool read = problem == null || problem.startsWith(deadLetterProblemLead);
    final int? failed = queue.deadLetterWaiting;
    return <Widget>[
      // The queue's own row: as tall as a fact row at least, like an alarm's, so the section keeps one rhythm.
      Container(
        key: Key(p),
        constraints: const BoxConstraints(minHeight: AppCards.factRow),
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(queueNameWords(queue.key), style: AppType.subheadStrong),
                  Text(queueCarriesWords(queue.key), style: AppType.footnote),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s8),
            DashChip(
              queueStateWords(queue),
              key: Key('$p-state'),
              tone: !queue.configured
                  ? DashTone.quiet
                  : (problem != null || queue.hasFailedJobs ? DashTone.bad : DashTone.good),
            ),
          ],
        ),
      ),
      if (!queue.configured)
        DashQuiet(queueNotSetUpWords, key: Key('$p-off'))
      else ...<Widget>[
        if (problem != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
            child: ErrorLine(problem, key: Key('$p-error')),
          ),
        if (read) ...<Widget>[
          DashFact(key: Key('$p-waiting'), label: 'Waiting', value: countWords(queue.waiting)),
          DashFact(key: Key('$p-working'), label: 'Being worked on', value: countWords(queue.inFlight)),
          DashFact(key: Key('$p-delayed'), label: 'Delayed', value: countWords(queue.delayed)),
          DashFact(key: Key('$p-oldest'), label: 'Oldest waiting job', value: oldestJobWords(queue)),
        ],
        DashFact(
          key: Key('$p-failed'),
          label: 'In its dead-letter queue',
          value: !queue.deadLetterConfigured
              ? 'Not set up yet'
              : (failed == null ? 'No reading' : plural(failed, 'job')),
        ),
        if (queue.hasFailedJobs)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: ErrorLine(failedJobsWords(failed!), key: Key('$p-failed-warning')),
          ),
      ],
    ];
  }
}

// ─── AWS: this month's cost ───────────────────────────────────────────────────────────────────────────────────────

class CostCard extends ConsumerStatefulWidget {
  const CostCard({super.key});

  @override
  ConsumerState<CostCard> createState() => _CostCardState();
}

class _CostCardState extends ConsumerState<CostCard> {
  /// The last reading's answer. Null until a button is pressed: nothing here is read by itself.
  AdminAnswer<MonthCost>? _answer;
  bool _reading = false;

  Future<void> _read({required bool fresh}) async {
    if (_reading) return;
    playHaptic(ref, Haptic.selection);
    setState(() => _reading = true);
    final AdminAnswer<MonthCost> answer = await ref.read(adminApiProvider).monthCost(refresh: fresh);
    if (mounted) {
      setState(() {
        _reading = false;
        _answer = answer;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    final AdminAnswer<MonthCost>? answer = _answer;
    final MonthCost? cost = answer?.valueOrNull;
    final AdminProblem? problem = answer?.problemOrNull;
    return DashCard(
      key: const Key('dash-cost'),
      label: 'AWS · Cost this month',
      deskTitle: 'Cost this month',
      note:
          'AWS charges one cent for each fresh reading, so LCM never reads this by itself. The server remembers a '
          'reading for a day.',
      children: <Widget>[
        if (cost == null && problem == null)
          const DashQuiet('Not read yet.', key: Key('dash-cost-unread'))
        else if (cost != null) ...<Widget>[
          DashFact(key: const Key('dash-cost-amount'), label: 'So far this month', value: '\$${cost.amountUsd}'),
          DashFact(key: const Key('dash-cost-read-at'), label: 'Read from AWS', value: agoWithExact(cost.readAt, now)),
        ],
        if (problem != null) DashProblem(problem, keyPrefix: 'dash-cost'),
        DashActions(
          children: <Widget>[
            // The first press may cost a cent (when the server holds no reading from the last day), and says so.
            DashAction(
              key: const Key('dash-cost-read'),
              label: _reading
                  ? 'Reading…'
                  : (cost == null
                        ? 'Read the cost (a fresh reading costs 1 cent)'
                        : 'Show the remembered reading (free)'),
              onTap: _reading ? null : () => unawaited(_read(fresh: false)),
            ),
            if (cost != null)
              DashAction(
                key: const Key('dash-cost-fresh'),
                label: 'Ask AWS for a fresh reading (costs 1 cent)',
                onTap: _reading ? null : () => unawaited(_read(fresh: true)),
              ),
          ],
        ),
      ],
    );
  }
}
