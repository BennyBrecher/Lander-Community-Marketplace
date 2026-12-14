// The public part of the Operations endpoints (SDD table T-api): getSystemStatus and startDatabase, behind
// the status page. Both must work exactly when sign-in does not, so neither asks for one. Everything else
// about operations needs a developer and lives in admin/admin_endpoint.dart.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../shared/guard.dart';
import '../shared/rule_failure.dart';
import 'ops_service.dart';

class OperationsEndpoint extends Endpoint {
  /// Anyone may ask, signed in or not: the status page must work exactly when sign-in may not.
  @override
  bool get requireLogin => false;

  /// Whether the API answered (it did, or this reply would not exist) and whether it can reach its database.
  /// The database check is one trivial query with a three-second limit.
  Future<SystemStatus> getSystemStatus(Session session) async {
    var databaseOk = false;
    try {
      await session.db.unsafeQuery('SELECT 1', timeoutInSeconds: 3);
      databaseOk = true;
    } catch (error) {
      session.log(
        'getSystemStatus: database check failed: ${error.runtimeType}',
        level: LogLevel.warning,
      );
    }
    return SystemStatus(
      apiOk: true,
      databaseOk: databaseOk,
      checkedAt: DateTime.now().toUtc(),
    );
  }

  /// Starts a stopped database server. It asks for the start passphrase instead of a sign-in, because
  /// while the database is stopped nobody can sign in (ops_service.dart explains). Answers the database
  /// server's status: "starting" right after, "available" a few minutes later. Calling it again while the
  /// server is starting or running changes nothing.
  Future<DatabaseActionResult> startDatabase(
    Session session,
    String passphrase,
  ) => guard(
    session,
    'startDatabase',
    onFailure: (outcome) => DatabaseActionResult(outcome: outcome),
    body: () async => DatabaseActionResult(
      outcome: successOutcome(),
      status: await OpsService.instance.startDatabase(session, passphrase),
    ),
  );
}
