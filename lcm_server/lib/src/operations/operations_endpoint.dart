// The public part of the Operations endpoints (SDD table T-api): getSystemStatus, behind the "Are We Online"
// page. The developer-only database start, stop and record tools are not built yet.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';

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
}
