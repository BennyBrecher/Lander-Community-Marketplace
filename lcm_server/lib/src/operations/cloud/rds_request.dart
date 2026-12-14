// One request to the RDS management API, and the BUILDER that assembles it (SDD 6.5; course constraint C2).
//
// The RDS management API is how a program asks AWS about a database server and tells AWS to start or stop
// it. It is a different door from the database's own: SQL goes to the database on port 5432, while these
// requests go to AWS over HTTPS and are answered even when the database is switched off.
//
// Why a builder. A request is made of parts that depend on each other: which action, on which server, and
// for a snapshot (a saved copy of the whole database) a name with rules of its own. The builder collects the
// parts one call at a time, and build() checks them together and hands back a finished request that can no
// longer change. A request that breaks AWS's rules is refused here, with a sentence that says which rule,
// before anything is sent.
//
//   final request = RdsRequestBuilder()
//       .onInstance('lcm-prod')
//       .stop()
//       .savingSnapshot('lcm-prod-before-stop-20261202')
//       .build();
//
// RdsRequest's own constructor is private, so the builder is the only way to make one, and
// CloudGateway.sendToRds accepts nothing else.

/// What a request asks AWS to do with the database server.
enum RdsAction {
  /// Report the server's status and settings. Changes nothing (AWS: DescribeDBInstances).
  describe,

  /// Switch a stopped server on (AWS: StartDBInstance). It takes a few minutes to become available.
  start,

  /// Switch a running server off (AWS: StopDBInstance). The data stays; AWS switches it back on by itself
  /// after seven days.
  stop,

  /// Save a copy of the whole database now (AWS: CreateDBSnapshot).
  snapshot,
}

/// A finished request: every part present and already checked. Made only by [RdsRequestBuilder].
class RdsRequest {
  const RdsRequest._({
    required this.action,
    required this.instanceId,
    this.snapshotId,
  });

  final RdsAction action;

  /// The database server's name in AWS (its "DB instance identifier"): lcm-prod.
  final String instanceId;

  /// The name of the snapshot to make: required for [RdsAction.snapshot], optional for [RdsAction.stop]
  /// (a copy saved just before stopping), absent otherwise.
  final String? snapshotId;

  /// AWS's own name for the action, as it appears in AWS's logs and permission policies.
  String get awsActionName => switch (action) {
    RdsAction.describe => 'DescribeDBInstances',
    RdsAction.start => 'StartDBInstance',
    RdsAction.stop => 'StopDBInstance',
    RdsAction.snapshot => 'CreateDBSnapshot',
  };

  @override
  String toString() =>
      'RdsRequest($awsActionName on $instanceId'
      '${snapshotId == null ? '' : ', snapshot $snapshotId'})';
}

/// The request could not be built: [message] says which part is missing or breaks which rule.
class RdsRequestError implements Exception {
  const RdsRequestError(this.message);

  final String message;

  @override
  String toString() => 'RdsRequestError: $message';
}

/// Collects the parts of an [RdsRequest] step by step. Each step returns the builder itself, so the steps
/// chain; [build] checks everything and returns the request.
class RdsRequestBuilder {
  String? _instanceId;
  RdsAction? _action;
  String? _snapshotId;

  /// Which database server the request is about.
  RdsRequestBuilder onInstance(String instanceId) {
    _instanceId = instanceId.trim();
    return this;
  }

  RdsRequestBuilder describe() => _choose(RdsAction.describe);

  RdsRequestBuilder start() => _choose(RdsAction.start);

  RdsRequestBuilder stop() => _choose(RdsAction.stop);

  RdsRequestBuilder snapshot() => _choose(RdsAction.snapshot);

  /// Names the snapshot: the one a snapshot request makes, or the one a stop request saves first.
  RdsRequestBuilder savingSnapshot(String snapshotId) {
    _snapshotId = snapshotId.trim();
    return this;
  }

  RdsRequestBuilder _choose(RdsAction action) {
    if (_action != null && _action != action) {
      throw RdsRequestError(
        'This request already says ${_action!.name}; one request does one '
        'thing.',
      );
    }
    _action = action;
    return this;
  }

  /// Checks the parts together and returns the finished request, or throws [RdsRequestError].
  RdsRequest build() {
    final action = _action;
    if (action == null) {
      throw const RdsRequestError(
        'No action was chosen: call describe, start, stop or snapshot.',
      );
    }
    final instanceId = _instanceId;
    if (instanceId == null || instanceId.isEmpty) {
      throw const RdsRequestError(
        'No database server was named: call onInstance.',
      );
    }
    _checkName(instanceId, what: 'The database server name', longest: 63);

    final snapshotId = _snapshotId;
    switch (action) {
      case RdsAction.snapshot:
        if (snapshotId == null || snapshotId.isEmpty) {
          throw const RdsRequestError(
            'A snapshot request needs a snapshot name: call savingSnapshot.',
          );
        }
      case RdsAction.stop:
        break;
      case RdsAction.describe:
      case RdsAction.start:
        if (snapshotId != null) {
          throw RdsRequestError(
            'A ${action.name} request makes no snapshot, so it takes no '
            'snapshot name.',
          );
        }
    }
    if (snapshotId != null) {
      _checkName(snapshotId, what: 'The snapshot name', longest: 255);
      if (snapshotId.toLowerCase().startsWith('rds:')) {
        throw const RdsRequestError(
          'A snapshot name may not begin with "rds:"; AWS keeps that for '
          'its own automatic snapshots.',
        );
      }
    }
    return RdsRequest._(
      action: action,
      instanceId: instanceId,
      snapshotId: snapshotId,
    );
  }

  /// AWS's naming rule for database servers and snapshots: letters, digits and hyphens; a letter first; no
  /// hyphen at the end and no two hyphens in a row.
  static void _checkName(
    String name, {
    required String what,
    required int longest,
  }) {
    if (name.length > longest) {
      throw RdsRequestError('$what is longer than $longest characters.');
    }
    if (!RegExp(r'^[A-Za-z][A-Za-z0-9-]*$').hasMatch(name)) {
      throw RdsRequestError(
        '$what must begin with a letter and hold only letters, digits and '
        'hyphens.',
      );
    }
    if (name.endsWith('-') || name.contains('--')) {
      throw RdsRequestError(
        '$what may not end with a hyphen or hold two hyphens in a row.',
      );
    }
  }
}
