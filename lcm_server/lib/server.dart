// The starting point of LCM's server: builds the Serverpod server with Keycloak sign-in, starts it, starts its
// three timers (the meaning vectors' filler, the auctions' closer, the hourly clean-up) and puts the database
// extras in place (bin/main.dart calls run).
import 'dart:io';

import 'src/admin/activity_service.dart';
import 'src/generated/serverpod.dart';
import 'src/listings/auction_closer.dart';
import 'src/matching/embedding_store.dart';
import 'src/operations/ops_service.dart';
import 'src/shared/auth/keycloak_auth.dart';
import 'src/shared/auth/keycloak_token_verifier.dart';
import 'src/shared/housekeeper.dart';
import 'src/shared/lcm_env.dart';
import 'src/shared/schema_extras.dart';

Future<void> run(List<String> args) async {
  // The health card's "Server started": taken here, before the first request can arrive.
  OpsService.startedAt = DateTime.now().toUtc();

  final pod = Serverpod(
    args,
    // Every call's token goes through LCM's own check of Keycloak's signature (SDD decision D6).
    authenticationHandler: KeycloakAuth.handle,
  );

  final keycloak = KeycloakSettings.fromEnvironment();
  if (keycloak == null) {
    if (pod.runMode == ServerpodRunMode.production) {
      stderr.writeln(
        'LCM_KEYCLOAK_ISSUER is not set. The server cannot check sign-ins '
        'without it, so it will not start.',
      );
      exit(1);
    }
    stderr.writeln(
      'LCM_KEYCLOAK_ISSUER is not set: every sign-in will be refused. Set it '
      'to the Keycloak realm address to sign in.',
    );
  } else {
    KeycloakAuth.verifier = KeycloakTokenVerifier(settings: keycloak);
  }

  await pod.start();
  await _keepQueryTextOutOfLogs(pod);
  // The meaning vectors' filler: first run shortly after the start, then every ten minutes, in the background.
  // It returns at once and never holds up the start or /readyz.
  EmbeddingKeeper.startSweeps(pod);
  // The auctions' closer: every minute it closes the auctions whose deadline has come. It needs no embedder.
  AuctionCloser.start(pod);
  // The hourly clean-up: it deletes what is past its date. Its first run, 90 seconds from now, only counts and
  // prints what it would delete; the first delete comes an hour later (src/shared/housekeeper.dart).
  Housekeeper.start(pod);

  // The search table, the check constraints and the starting rows (see schema_extras.dart). A request that
  // needs them and arrives before this finishes waits for this same run.
  final session = await pod.createSession();
  try {
    await SchemaExtras.ensure(session);
  } catch (error, stackTrace) {
    session.log(
      'The database extras could not be applied: ${error.runtimeType}. '
      'The next request that needs them will try again.',
      level: LogLevel.error,
      exception: error,
      stackTrace: stackTrace,
    );
  }
  // Write down the finished days of the lifetime activity chart that are not written yet.
  try {
    await const ActivityService().settle(session);
  } catch (error, stackTrace) {
    session.log(
      'The lifetime activity could not be settled: ${error.runtimeType}. '
      'The next dashboard read will try again.',
      level: LogLevel.error,
      exception: error,
      stackTrace: stackTrace,
    );
  } finally {
    await session.close();
  }
}

/// Serverpod can log the text of a slow or failed database statement. A statement that saves a chat message
/// contains that message, and LCM's rule is that logs never hold message text (SDD 10.4), so those two logs
/// are switched off. Slow statements are still found the way SDD 9.2 describes: PostgreSQL's own slow-query log.
Future<void> _keepQueryTextOutOfLogs(Serverpod pod) async {
  final settings = pod.runtimeSettings;
  final logs = settings.logSettings;
  if (!logs.logAllQueries && !logs.logSlowQueries && !logs.logFailedQueries) {
    return;
  }
  await pod.updateRuntimeSettings(
    settings.copyWith(
      logSettings: logs.copyWith(
        logAllQueries: false,
        logSlowQueries: false,
        logFailedQueries: false,
      ),
    ),
  );
}
