// The Operations module's rules (SDD table T-server, Operations): what the developer dashboard may ask AWS,
// when the database may be stopped and started, and the health card. The AWS calls themselves are in
// cloud/cloud_gateway.dart; this file decides whether and when to make them.
//
// The one hard problem here is the stopped database. LCM's tables and Keycloak's tables live on the same
// RDS server. With it stopped, Keycloak cannot check a password and LCM cannot read anyone's role, so no
// sign-in can guard the Start button. The design:
//   - Stop    needs a developer with both keys and a fresh sign-in, and types the server's name to confirm.
//             It is refused unless a start passphrase is configured, so nobody can stop a database that
//             LCM itself could not start again.
//   - Start   is the one dashboard action open without a sign-in. It needs a passphrase that lives in the
//             machine's .env file, is checked without touching the database, and allows few wrong tries.
//             All it can ever do is switch the database back on, which is its normal state.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:serverpod/serverpod.dart';

import '../admin/admin_audit_log.dart';
import '../admin/developer_alerts.dart';
import '../generated/protocol.dart';
import '../shared/lcm_env.dart';
import '../shared/rule_failure.dart';
import 'cloud/cloud_gateway.dart';
import 'cloud/rds_request.dart';

class OpsService {
  OpsService({
    required this.cloudSettings,
    required this.settings,
    this.gateway,
    this.keycloakIssuer,
    this.wrongPassphrasePause = const Duration(seconds: 2),
    http.Client? httpClient,
    DateTime Function()? clock,
  }) : _http = httpClient ?? http.Client(),
       _clock = clock ?? DateTime.now;

  /// The one service the endpoints share. Built from the environment; a test replaces it.
  static OpsService instance = OpsService.fromEnvironment();

  factory OpsService.fromEnvironment() {
    final cloud = CloudSettings.fromEnvironment();
    return OpsService(
      cloudSettings: cloud,
      settings: OpsSettings.fromEnvironment(),
      gateway: cloud == null ? null : AwsCloudGateway(cloud),
      keycloakIssuer: KeycloakSettings.fromEnvironment()?.issuer,
    );
  }

  /// Null on a laptop: the AWS cards then say "not configured".
  final CloudSettings? cloudSettings;
  final OpsSettings settings;
  final CloudGateway? gateway;
  final String? keycloakIssuer;

  /// How long a wrong start passphrase waits before it is answered. A test sets it to nothing.
  final Duration wrongPassphrasePause;
  final http.Client _http;
  final DateTime Function() _clock;

  static const _audit = AdminAuditLog();

  /// When this server process started, for the health card. Dart fills a static field at its first read, so
  /// server.dart sets this as its first step; left alone it would hold the time of the first Health call.
  static DateTime startedAt = DateTime.now().toUtc();

  static const _overviewLife = Duration(seconds: 30);
  static const _costLife = Duration(hours: 24);
  static const _slowLife = Duration(minutes: 10);

  CloudOverview? _overview;
  ({String amount, DateTime readAt})? _cost;
  ({String? commit, DateTime readAt})? _latestCommit;
  ({DateTime? expires, DateTime readAt})? _certificate;

  /// Audit lines for actions taken while the database was off, saved the next time it is back.
  final List<({String action, String detail, DateTime at})> _unsaved = [];

  // -------------------------------------------------------------------------------------------------------
  // Reading AWS
  // -------------------------------------------------------------------------------------------------------

  /// Everything the dashboard shows about AWS. Answers from memory for half a minute unless [refresh].
  Future<CloudOverview> overview({bool refresh = false}) async {
    final now = _clock().toUtc();
    final cloud = cloudSettings;
    final aws = gateway;
    if (cloud == null || aws == null) {
      return CloudOverview(
        configured: false,
        stopAllowed: false,
        queues: [
          for (final key in _queueKeys)
            QueueFigures(
              key: key,
              configured: false,
              waiting: 0,
              inFlight: 0,
              delayed: 0,
              deadLetterConfigured: false,
            ),
        ],
        fetchedAt: now,
      );
    }
    final held = _overview;
    if (!refresh &&
        held != null &&
        now.difference(held.fetchedAt) < _overviewLife) {
      return held;
    }

    // The parts are read at the same time, and each fails alone.
    final (database, email, machine, alarms, storage, queues) = await (
      _part(() => _database(aws, cloud)),
      _part(aws.emailStatus),
      _part(aws.machineHealth),
      _part(aws.alarms),
      cloud.photoBucket == null
          ? Future.value((null, null))
          : _part(() => aws.photoStorage(cloud.photoBucket!)),
      Future.wait([
        _queue(
          aws,
          _queueKeys[0],
          cloud.notificationQueueUrl,
          cloud.notificationDeadLetterUrl,
        ),
        _queue(
          aws,
          _queueKeys[1],
          cloud.imageQueueUrl,
          cloud.imageDeadLetterUrl,
        ),
      ]),
    ).wait;

    return _overview = CloudOverview(
      configured: true,
      region: cloud.region,
      stopAllowed: settings.startPassphrase != null,
      database: database.$1,
      databaseError: database.$2,
      email: email.$1,
      emailError: email.$2,
      machine: machine.$1,
      machineError: machine.$2,
      alarms: alarms.$1,
      alarmsError: alarms.$2,
      storage: storage.$1,
      storageError: storage.$2,
      queues: queues,
      fetchedAt: now,
    );
  }

  /// The two job queues, in the order the overview lists them.
  static const _queueKeys = ['notification', 'image'];

  /// One job queue and its dead-letter queue. A queue whose address is not set is not asked at all; a reading
  /// that fails leaves its figures empty and says why in [QueueFigures.problem].
  Future<QueueFigures> _queue(
    CloudGateway aws,
    String key,
    String? url,
    String? deadLetterUrl,
  ) async {
    Future<(QueueReading?, String?)> read(String? address) => address == null
        ? Future.value((null, null))
        : _part(() => aws.queueReading(address));
    final (main, deadLetter) = await (read(url), read(deadLetterUrl)).wait;
    final problems = [
      ?main.$2,
      if (deadLetter.$2 != null) 'Its dead-letter queue: ${deadLetter.$2}',
    ];
    return QueueFigures(
      key: key,
      configured: url != null,
      waiting: main.$1?.waiting ?? 0,
      inFlight: main.$1?.inFlight ?? 0,
      delayed: main.$1?.delayed ?? 0,
      oldestAgeSeconds: main.$1?.oldestAgeSeconds,
      deadLetterConfigured: deadLetterUrl != null,
      deadLetterWaiting: deadLetter.$1?.waiting,
      problem: problems.isEmpty ? null : problems.join(' '),
    );
  }

  Future<DatabasePower> _database(CloudGateway aws, CloudSettings cloud) async {
    final power = await aws.sendToRds(_request(cloud).describe().build());
    // A stopped server reports nothing to CloudWatch, and these two figures are extras: never fail on them.
    try {
      final readings = await aws.databaseReadings(cloud.databaseInstanceId);
      return power.copyWith(
        freeStorageBytes: readings.freeStorageBytes,
        connections: readings.connections,
      );
    } on Exception {
      return power;
    }
  }

  RdsRequestBuilder _request(CloudSettings cloud) =>
      RdsRequestBuilder().onInstance(cloud.databaseInstanceId);

  /// Runs one reading with a time limit. Answers (value, null) or (null, why it failed).
  Future<(T?, String?)> _part<T>(Future<T> Function() read) async {
    try {
      return (await read().timeout(const Duration(seconds: 12)), null);
    } on TimeoutException {
      return (null, 'AWS did not answer in time.');
    } catch (error) {
      return (null, _plain(error));
    }
  }

  /// Runs one AWS call of an action. If AWS refuses or does not answer, the developer is told why in words
  /// instead of a bare "Didn't go through". Only a caller who already passed the gate reaches this.
  Future<T> _aws<T>(Future<T> Function() call) async {
    try {
      return await call().timeout(const Duration(seconds: 20));
    } on RuleFailure {
      rethrow;
    } on TimeoutException {
      throw RuleFailure.temporary('AWS did not answer in time.');
    } catch (error) {
      throw RuleFailure.temporary(_plain(error));
    }
  }

  /// An AWS error as one short sentence. AWS's own text names the missing permission, which is exactly what
  /// a developer needs to see; it holds no student data.
  String _plain(Object error) {
    final text = error.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.contains('credentials for signing request is null')) {
      return 'This server has no AWS credentials. On the EC2 machine they '
          'come from the machine\'s role: check that lcm-ec2-role is still '
          'attached and that the metadata hop limit is 2.';
    }
    if (text.contains('AccessDenied') || text.contains('not authorized')) {
      final clipped = text.length > 260 ? '${text.substring(0, 260)}...' : text;
      return 'AWS refused this reading. The machine\'s role lacks a '
          'permission. AWS said: $clipped';
    }
    return text.length > 200 ? '${text.substring(0, 200)}...' : text;
  }

  // -------------------------------------------------------------------------------------------------------
  // Stopping and starting the database
  // -------------------------------------------------------------------------------------------------------

  /// Stops the database server. [typedName] must be the server's own name, typed by the developer.
  Future<String> stopDatabase(
    Session session, {
    required Student actor,
    required String typedName,
  }) async {
    final (aws, cloud) = _configured();
    if (settings.startPassphrase == null) {
      throw RuleFailure.forbidden(
        'Stopping is switched off: no start passphrase is set on the '
        'machine (LCM_OPS_START_PASSPHRASE), so LCM could not start the '
        'database again.',
      );
    }
    if (typedName.trim() != cloud.databaseInstanceId) {
      throw RuleFailure.invalid(
        'confirm',
        'Type the database server\'s name exactly to stop it.',
      );
    }
    final now = await _aws(
      () => aws.sendToRds(_request(cloud).describe().build()),
    );
    if (now.status != 'available') {
      throw RuleFailure.forbidden(
        'The database is "${now.status}" right now. It can be stopped only '
        'while it is available.',
      );
    }
    // The line is saved BEFORE the stop is sent: afterwards there is no database to save it in.
    await _audit.record(
      session,
      actor: actor,
      action: 'database.stop',
      detail: 'Stopped ${cloud.databaseInstanceId} from the dashboard.',
    );
    final after = await _aws(
      () => aws.sendToRds(_request(cloud).stop().build()),
    );
    _overview = null;
    session.log(
      'Database stop sent by student ${actor.id}.',
      level: LogLevel.warning,
    );
    await DeveloperAlerts.tell(
      session,
      actor: actor,
      subject: 'stopped the database ${cloud.databaseInstanceId}',
      what:
          'Stopped the database server ${cloud.databaseInstanceId}. LCM is '
          'down until it is started again from the status page.',
    );
    return after.status;
  }

  /// Starts a stopped database server from the public status page. Needs the passphrase, not a sign-in.
  /// Calling it while the server is already starting or running changes nothing and answers its status.
  Future<String> startDatabase(Session session, String passphrase) async {
    final expected = settings.startPassphrase;
    if (expected == null) {
      throw RuleFailure.forbidden(
        'Starting from here is switched off on this server.',
      );
    }
    _passphraseLimiter.check(_clock());
    if (!_sameText(passphrase, expected)) {
      _passphraseLimiter.wrong(_clock());
      // The same pause for every wrong try, so guessing is slow whatever the guess.
      await Future<void>.delayed(wrongPassphrasePause);
      throw RuleFailure.forbidden('That passphrase is not right.');
    }
    final (aws, cloud) = _configured();
    final now = await _aws(
      () => aws.sendToRds(_request(cloud).describe().build()),
    );
    if (now.status != 'stopped') return now.status;

    final after = await _aws(
      () => aws.sendToRds(_request(cloud).start().build()),
    );
    _overview = null;
    final at = _clock().toUtc();
    session.log(
      'Database start sent from the status page.',
      level: LogLevel.warning,
    );
    _unsaved.add((
      action: 'database.start',
      detail:
          'Started ${cloud.databaseInstanceId} from the status page with '
          'the passphrase.',
      at: at,
    ));
    return after.status;
  }

  /// Saves a copy of the whole database now, named with the time.
  Future<String> snapshotDatabase(
    Session session, {
    required Student actor,
  }) async {
    final (aws, cloud) = _configured();
    final t = _clock().toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    final name =
        '${cloud.databaseInstanceId}-manual-${t.year}${two(t.month)}'
        '${two(t.day)}-${two(t.hour)}${two(t.minute)}${two(t.second)}';
    final after = await _aws(
      () => aws.sendToRds(
        _request(cloud).snapshot().savingSnapshot(name).build(),
      ),
    );
    await _audit.record(
      session,
      actor: actor,
      action: 'database.snapshot',
      detail: 'Started the snapshot $name.',
    );
    _overview = null;
    return after.status;
  }

  /// Asks SES to send [address] a confirmation link, so sandbox mail can reach it.
  Future<void> addTesterEmail(
    Session session, {
    required Student actor,
    required String address,
  }) async {
    final (aws, _) = _configured();
    final clean = address.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(clean) ||
        clean.length > 254) {
      throw RuleFailure.invalid('address', 'That is not an email address.');
    }
    await _aws(() => aws.addEmailIdentity(clean));
    await _audit.record(
      session,
      actor: actor,
      action: 'email.add_tester',
      // The address itself is not written to the log, only where it is.
      detail: 'Asked SES to verify one address at ${clean.split('@').last}.',
    );
    _overview = null;
  }

  /// This month's AWS charges so far. A reading is kept for a day because each one costs a cent; [refresh]
  /// asks AWS again anyway.
  Future<({String amount, DateTime readAt})> monthCost({
    bool refresh = false,
  }) async {
    final (aws, _) = _configured();
    final held = _cost;
    final now = _clock().toUtc();
    if (!refresh && held != null && now.difference(held.readAt) < _costLife) {
      return held;
    }
    final amount = await _aws(aws.monthToDateCost);
    return _cost = (amount: amount, readAt: now);
  }

  /// Saves the audit lines of actions taken while the database was off. Called by the dashboard's reads;
  /// a failure keeps the lines for the next try.
  Future<void> saveWaitingAuditLines(Session session) async {
    if (_unsaved.isEmpty) return;
    final waiting = List.of(_unsaved);
    try {
      for (final line in waiting) {
        await AdminAudit.db.insertRow(
          session,
          AdminAudit(
            actorId: 0,
            actorName: 'status page',
            action: line.action,
            detail: line.detail,
            createdAt: line.at,
          ),
        );
        _unsaved.remove(line);
      }
    } on Exception {
      // Still no database; keep what is left.
    }
  }

  (CloudGateway, CloudSettings) _configured() {
    final aws = gateway;
    final cloud = cloudSettings;
    if (aws == null || cloud == null) {
      throw RuleFailure.forbidden(
        'This server was started without its AWS settings, so it cannot '
        'reach AWS.',
      );
    }
    return (aws, cloud);
  }

  final _PassphraseLimiter _passphraseLimiter = _PassphraseLimiter();

  /// Compares two texts in the same time whether they differ early or late, so the time a wrong guess takes
  /// says nothing about how close it was.
  static bool _sameText(String a, String b) {
    final x = utf8.encode(a);
    final y = utf8.encode(b);
    var different = x.length ^ y.length;
    for (var i = 0; i < y.length; i++) {
      different |= (i < x.length ? x[i] : 0) ^ y[i];
    }
    return different == 0;
  }

  // -------------------------------------------------------------------------------------------------------
  // Health
  // -------------------------------------------------------------------------------------------------------

  Future<SystemHealth> health(Session session) async {
    final (database, keycloak, latest, certificate) = await (
      _databaseHealth(session),
      _keycloakHealth(),
      _newestCommit(),
      _certificateEnd(),
    ).wait;
    return SystemHealth(
      serverStartedAt: startedAt,
      deployedCommit: settings.deployedCommit,
      latestCommit: latest,
      databaseOk: database.ms != null,
      databaseMs: database.ms,
      databaseVersion: database.version,
      databaseSizeBytes: database.sizeBytes,
      migrationVersion: database.migration,
      keycloakOk: keycloak != null,
      keycloakMs: keycloak,
      certificateExpiresAt: certificate,
    );
  }

  Future<({int? ms, String? version, int? sizeBytes, String? migration})>
  _databaseHealth(Session session) async {
    try {
      final watch = Stopwatch()..start();
      await session.db.unsafeQuery('SELECT 1', timeoutInSeconds: 3);
      final ms = watch.elapsedMilliseconds;
      final rows = await session.db.unsafeQuery(
        "SELECT current_setting('server_version'), "
        'pg_database_size(current_database()), '
        "(SELECT version FROM serverpod_migrations WHERE module = 'lcm')",
        timeoutInSeconds: 5,
      );
      final row = rows.first;
      return (
        ms: ms,
        version: row[0] as String?,
        sizeBytes: (row[1] as num?)?.toInt(),
        migration: row[2] as String?,
      );
    } catch (_) {
      return (ms: null, version: null, sizeBytes: null, migration: null);
    }
  }

  /// How long Keycloak took to answer its realm's public page, or null when it did not.
  Future<int?> _keycloakHealth() async {
    final issuer = keycloakIssuer;
    if (issuer == null) return null;
    try {
      final watch = Stopwatch()..start();
      final response = await _http
          .get(Uri.parse('$issuer/.well-known/openid-configuration'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200 ? watch.elapsedMilliseconds : null;
    } on Exception {
      return null;
    }
  }

  /// The newest commit on GitHub's main branch. GitHub allows 60 unsigned questions an hour from one
  /// address, so the answer is kept for ten minutes.
  Future<String?> _newestCommit() async {
    final held = _latestCommit;
    final now = _clock().toUtc();
    if (held != null && now.difference(held.readAt) < _slowLife) {
      return held.commit;
    }
    String? commit;
    try {
      final response = await _http
          .get(
            Uri.parse('https://api.github.com/repos/$_repository/commits/main'),
            headers: const {
              'Accept': 'application/vnd.github.sha',
              'User-Agent': 'lcm-server',
            },
          )
          .timeout(const Duration(seconds: 5));
      final body = response.body.trim();
      if (response.statusCode == 200 &&
          RegExp(r'^[0-9a-f]{40}$').hasMatch(body)) {
        commit = body;
      }
    } on Exception {
      commit = null;
    }
    _latestCommit = (commit: commit, readAt: now);
    return commit;
  }

  /// LCM's public repository, the one the images are built from.
  static const _repository = 'BennyBrecher/Lander-Community-Marketplace';

  /// When the site's HTTPS certificate ends, read by opening a connection to the site as a browser would.
  Future<DateTime?> _certificateEnd() async {
    final host = settings.siteHost;
    if (host == null) return null;
    final held = _certificate;
    final now = _clock().toUtc();
    if (held != null && now.difference(held.readAt) < _slowLife) {
      return held.expires;
    }
    DateTime? expires;
    try {
      final socket = await SecureSocket.connect(
        host,
        443,
        timeout: const Duration(seconds: 5),
      );
      expires = socket.peerCertificate?.endValidity.toUtc();
      socket.destroy();
    } on Exception {
      expires = null;
    }
    _certificate = (expires: expires, readAt: now);
    return expires;
  }
}

/// Allows a handful of wrong passphrases, then refuses every try for a while.
///
/// The count is for the whole server, not per visitor: behind Caddy every visitor arrives from the same
/// private address. That means a stranger hammering the status page could keep Start locked. The fallback is
/// the AWS console, and nothing here can be damaged by it.
class _PassphraseLimiter {
  static const _window = Duration(minutes: 15);
  static const _allowed = 8;

  final List<DateTime> _wrong = [];

  void check(DateTime now) {
    _wrong.removeWhere((time) => now.difference(time) > _window);
    if (_wrong.length >= _allowed) {
      throw RuleFailure.temporary(
        'Too many wrong passphrases. Wait fifteen minutes, or start the '
        'database from the AWS console.',
      );
    }
  }

  void wrong(DateTime now) => _wrong.add(now);
}
