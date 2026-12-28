// Shared helpers for the integration tests: making students and signing test calls in as them.
import 'dart:async';
import 'dart:io';

import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/listings/auction_rules.dart';
import 'package:lcm_server/src/notifications/push_job_queue.dart';
import 'package:lcm_server/src/ratings/ratings_service.dart';
import 'package:lcm_server/src/shared/rate_limiter.dart';
import 'package:lcm_server/src/shared/schema_extras.dart';
import 'package:serverpod/serverpod.dart';

import 'test_tools/serverpod_test_tools.dart';

/// The PostgreSQL major version production (RDS) runs. Every test run has to be on this one, and
/// postgres_version_test.dart fails the run when it is not. When RDS moves up, change it here, in
/// tool/postgres18.sh and in .github/workflows/tests.yml together.
const productionPostgresMajor = 18;

/// Which PostgreSQL the integration tests run on: always one that is ALREADY RUNNING, never one Serverpod starts
/// by itself (Serverpod 4.1 can only start version 16).
///
/// On a laptop that is the PostgreSQL 18 of `bash tool/postgres18.sh test`, on the port config/test.yaml names;
/// nothing has to be set. Anywhere else (GitHub's workflow tests.yml, a PostgreSQL 18 in Docker) name the database
/// with these environment variables before `dart test`:
///   LCM_TEST_PG_PORT      its port (setting this is what switches the tests over)
///   LCM_TEST_PG_HOST      its address; localhost if left out
///   LCM_TEST_PG_USER      a login that may create databases; postgres if left out
///   LCM_TEST_PG_PASSWORD  that login's password
ServerpodConfig Function(ServerpodConfig)? get testDatabase {
  final port = int.tryParse(Platform.environment['LCM_TEST_PG_PORT'] ?? '');
  if (port == null) {
    _requireLocalPostgres();
    return null;
  }
  return (config) => config.copyWith(
    database: PostgresDatabaseConfig(
      host: Platform.environment['LCM_TEST_PG_HOST'] ?? 'localhost',
      port: port,
      user: Platform.environment['LCM_TEST_PG_USER'] ?? 'postgres',
      password: Platform.environment['LCM_TEST_PG_PASSWORD'] ?? '',
      name: config.database?.name ?? 'lcm_test',
    ),
  );
}

/// [testDatabase] with the pool cut to [connections]. Never null: on a laptop testDatabase is null (config/test.yaml
/// names the database) and on GitHub it is a function; this covers both. PostgresDatabaseConfig has no copyWith, so
/// every field is handed over by name.
///
/// Hand it 2 or more. With 1 the test server never starts: Serverpod 4.1.2 holds one connection while it applies the
/// migrations on another. For "one connection only", use 2 and keep one taken with [holdRow] on a spare row.
ServerpodConfig Function(ServerpodConfig) testDatabaseWithPool(
  int connections,
) {
  final usual = testDatabase;
  return (config) {
    final base = usual == null ? config : usual(config);
    final db = base.database!;
    return base.copyWith(
      database: PostgresDatabaseConfig(
        host: db.host,
        port: db.port,
        user: db.user,
        password: db.password,
        name: db.name,
        requireSsl: db.requireSsl,
        isUnixSocket: db.isUnixSocket,
        searchPaths: db.searchPaths,
        maxConnectionCount: connections,
      ),
    );
  };
}

var _localPostgresAnswered = false;

/// Stops a test file before it starts when nothing listens on the port config/test.yaml names, with a sentence
/// that says what to run. Without this the run ends in a bare "connection refused" for every test.
void _requireLocalPostgres() {
  if (_localPostgresAnswered) return;
  final port = _portInTestConfig();
  try {
    RawSynchronousSocket.connectSync('localhost', port).closeSync();
  } on SocketException {
    throw StateError(
      'PostgreSQL $productionPostgresMajor is not running on port $port. Run the tests with '
      '"bash tool/postgres18.sh test": it starts PostgreSQL $productionPostgresMajor, runs dart test and stops it.',
    );
  }
  _localPostgresAnswered = true;
}

/// The "port:" under "database:" in config/test.yaml, the file Serverpod reads for a test run.
int _portInTestConfig() {
  var inDatabase = false;
  for (final line in File('config/test.yaml').readAsLinesSync()) {
    if (line.startsWith('database:')) {
      inDatabase = true;
    } else if (line.isNotEmpty &&
        !line.startsWith(' ') &&
        !line.startsWith('#')) {
      inDatabase = false;
    } else if (inDatabase && line.trim().startsWith('port:')) {
      return int.parse(line.trim().substring('port:'.length).trim());
    }
  }
  throw StateError('config/test.yaml names no database port.');
}

/// A student row plus a session builder whose calls arrive signed in as that student.
class TestStudent {
  TestStudent(this.row, this.calls);

  final Student row;
  final TestSessionBuilder calls;

  int get id => row.id!;
}

var _counter = 0;

/// A fresh Keycloak-style user ID.
String newUserId() => const Uuid().v4();

/// Calls made with this builder arrive as the Keycloak user [userId], as if their token had been verified.
/// [roles] are the Keycloak realm roles the token would carry (lcm-developer is the one LCM reads).
TestSessionBuilder signedInAs(
  TestSessionBuilder builder,
  String userId, {
  Set<String> roles = const {},
}) => builder.copyWith(
  authentication: AuthenticationOverride.authenticationInfo(userId, {
    for (final role in roles) Scope(role),
  }),
);

/// The college every test student joins unless a test makes another.
Future<College> lander(Session session) async {
  await SchemaExtras.ensure(session);
  return (await College.db.findFirstRow(
    session,
    where: (t) => t.shortName.equals(landerShortName),
  ))!;
}

/// Inserts a student and returns it with a signed-in builder. Onboarded unless told otherwise.
Future<TestStudent> makeStudent(
  TestSessionBuilder builder, {
  bool onboarded = true,
  int? collegeId,
}) async {
  final session = builder.build();
  final college = collegeId ?? (await lander(session)).id!;
  final userId = newUserId();
  final n = ++_counter;
  final row = await Student.db.insertRow(
    session,
    Student(
      collegeId: college,
      keycloakUserId: UuidValue.fromString(userId),
      email: 'student$n-${userId.substring(0, 8)}@student.touro.edu',
      username: 'student$n-${userId.substring(0, 8)}',
      major: onboarded ? 'Computer Science' : null,
      onboardingCompletedAt: onboarded ? DateTime.now().toUtc() : null,
    ),
  );
  return TestStudent(row, signedInAs(builder, userId));
}

/// Gives [student] a role in LCM's own table (key one) and, when [withToken], calls that carry Keycloak's
/// lcm-developer role (key two). Returns the student as they now are.
Future<TestStudent> promote(
  TestSessionBuilder builder,
  TestStudent student,
  StudentRole role, {
  bool withToken = true,
}) async {
  final row = (await Student.db.updateById(
    builder.build(),
    student.id,
    columnValues: (t) => [t.role(role)],
  ))!;
  return TestStudent(
    row,
    signedInAs(
      builder,
      row.keycloakUserId.uuid,
      roles: role == StudentRole.developer && withToken
          ? const {'lcm-developer'}
          : const {},
    ),
  );
}

/// A second college, for the tests that check one college cannot see another's things.
Future<College> otherCollege(Session session) async {
  final existing = await College.db.findFirstRow(
    session,
    where: (t) => t.shortName.equals('sample'),
  );
  return existing ??
      await College.db.insertRow(
        session,
        College(
          name: 'Sample College',
          shortName: 'sample',
          emailDomains: ['student.sample.test'],
        ),
      );
}

/// A fixed-price draft in a real category of the seeded taxonomy.
ListingDraft fixedDraft({
  String title = 'Calculus textbook',
  String description = 'Stewart, 8th edition, lightly used.',
  String categorySlug = 'textbooks',
  int priceCents = 2500,
}) => ListingDraft(
  title: title,
  description: description,
  categorySlug: categorySlug,
  condition: ListingCondition.good,
  saleFormat: SaleFormat.fixed,
  priceCents: priceCents,
  photoIds: [],
);

/// An auction draft. By default it starts at $10, rises by $1 and ends a day after AuctionClock.now(), so a draft
/// made after [useMarketClock] moved the clock still ends between one hour and one week from "now".
ListingDraft auctionDraft({
  String title = 'Desk lamp',
  int startingPriceCents = 1000,
  int minIncrementCents = 100,
  DateTime? endsAt,
}) => ListingDraft(
  title: title,
  description: 'Works fine.',
  categorySlug: 'textbooks',
  condition: ListingCondition.good,
  saleFormat: SaleFormat.auction,
  startingPriceCents: startingPriceCents,
  minIncrementCents: minIncrementCents,
  auctionEndsAt: endsAt ?? AuctionClock.now().add(const Duration(days: 1)),
  photoIds: [],
);

/// A fresh request ID.
String requestId() => const Uuid().v4();

/// Starts every test with empty rate-limit counts.
void resetRateLimits() => RateLimiter.instance = RateLimiter();

// ---------------------------------------------------------------------------------------------------------
// Bidding
// ---------------------------------------------------------------------------------------------------------

/// Posts an auction through createListing and returns both ids.
Future<({int listingId, int auctionId})> postAuction(
  TestEndpoints endpoints,
  Session session,
  TestStudent seller, {
  String title = 'Desk lamp',
  int startingPriceCents = 1000,
  int minIncrementCents = 100,
  DateTime? endsAt,
}) async {
  final created = await endpoints.listings.createListing(
    seller.calls,
    auctionDraft(
      title: title,
      startingPriceCents: startingPriceCents,
      minIncrementCents: minIncrementCents,
      endsAt: endsAt,
    ),
    requestId(),
  );
  final listingId = created.listingId;
  if (listingId == null) {
    throw StateError(
      'The auction was not posted: ${created.outcome.code.name}, '
      '${created.outcome.reason}',
    );
  }
  final auction = (await Auction.db.findFirstRow(
    session,
    where: (t) => t.listingId.equals(listingId),
  ))!;
  return (listingId: listingId, auctionId: auction.id!);
}

/// One bid through the endpoint, with a fresh request ID unless one is given.
Future<BidOutcome> bid(
  TestEndpoints endpoints,
  TestStudent bidder,
  int auctionId,
  int amountCents, {
  String? request,
}) => endpoints.auction.placeBid(
  bidder.calls,
  auctionId,
  amountCents,
  request ?? requestId(),
);

/// Stops the auctions' clock and the ratings' clock at [now]. [restoreMarketClock] puts both back.
void useMarketClock(DateTime now) {
  AuctionClock.clock = () => now;
  RatingsService.clock = () => now;
}

void restoreMarketClock() {
  AuctionClock.clock = DateTime.now;
  RatingsService.clock = DateTime.now;
}

/// Makes a stored-open auction due without waiting: its deadline goes to [ago] before the real clock, and its
/// creation to 8 days before that deadline, because the table refuses a deadline that is not after the creation.
Future<void> makeDue(
  Session session,
  int auctionId, {
  Duration ago = const Duration(seconds: 1),
}) async {
  final deadline = DateTime.now().toUtc().subtract(ago);
  final moved = await Auction.db.updateWhere(
    session,
    columnValues: (t) => [
      t.createdAt(deadline.subtract(const Duration(days: 8))),
      t.endsAt(deadline),
    ],
    where: (t) => t.id.equals(auctionId) & t.status.equals(AuctionStatus.open),
  );
  if (moved.length != 1) {
    throw StateError('Auction $auctionId is not stored open.');
  }
}

/// Holds one row FOR UPDATE in a transaction of its own until release() is awaited. A second release() does
/// nothing, so a test can also hand it to addTearDown.
Future<HeldRow> holdRow(Session session, String table, int id) async {
  final held = Completer<void>();
  final letGo = Completer<void>();
  final transaction = session.db.transaction<void>((tx) async {
    final rows = await session.db.unsafeQuery(
      'SELECT 1 FROM "$table" WHERE id = @id FOR UPDATE',
      parameters: QueryParameters.named({'id': id}),
      transaction: tx,
    );
    if (rows.isEmpty) throw StateError('No row $id in $table to hold.');
    held.complete();
    await letGo.future;
  });
  // A failure before the row is held is this function's own failure; a later one is release()'s.
  unawaited(
    transaction.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        if (!held.isCompleted) held.completeError(error, stackTrace);
      },
    ),
  );
  await held.future;
  return HeldRow._(letGo, transaction);
}

/// A row held by [holdRow].
class HeldRow {
  HeldRow._(this._letGo, this._transaction);

  final Completer<void> _letGo;
  final Future<void> _transaction;

  /// Commits the holding transaction, which lets the next waiter in.
  Future<void> release() {
    if (!_letGo.isCompleted) _letGo.complete();
    return _transaction;
  }
}

/// Waits until at least [count] sessions of this test's own database are waiting for a lock, asking every 20 ms.
/// Throws after [timeout].
Future<void> waitForLockWaiters(
  Session session,
  int count, {
  Duration timeout = const Duration(seconds: 10),
}) => _poll(
  () async {
    final rows = await session.db.unsafeQuery(
      'SELECT count(*) FROM pg_stat_activity '
      "WHERE datname = current_database() AND wait_event_type = 'Lock'",
    );
    return (rows.first[0] as num) >= count;
  },
  every: const Duration(milliseconds: 20),
  timeout: timeout,
  what: '$count sessions waiting for a lock',
);

/// Waits until [done] answers true, asking every 10 ms. Throws after [timeout]. For stream tests: "wait until each
/// listener holds its first event".
Future<void> waitUntil(
  bool Function() done, {
  Duration timeout = const Duration(seconds: 5),
}) => _poll(
  () async => done(),
  every: const Duration(milliseconds: 10),
  timeout: timeout,
  what: 'the condition of waitUntil',
);

/// As [waitUntil], for a question that needs the database: asks [done] every 20 ms. Throws after [timeout].
Future<void> waitFor(
  Future<bool> Function() done, {
  Duration timeout = const Duration(seconds: 5),
}) => _poll(
  done,
  every: const Duration(milliseconds: 20),
  timeout: timeout,
  what: 'the condition of waitFor',
);

Future<void> _poll(
  Future<bool> Function() done, {
  required Duration every,
  required Duration timeout,
  required String what,
}) async {
  final waited = Stopwatch()..start();
  while (!await done()) {
    if (waited.elapsed >= timeout) {
      throw TimeoutException('Waited in vain for $what', timeout);
    }
    await Future<void>.delayed(every);
  }
}

/// A push queue that keeps what was queued, for NotificationsService.pushQueue.
class RecordingPushQueue implements PushJobQueue {
  final List<PushJob> jobs = [];

  @override
  Future<void> enqueue(Session session, PushJob job) async => jobs.add(job);
}
