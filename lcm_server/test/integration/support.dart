// Shared helpers for the integration tests: making students and signing test calls in as them.
import 'dart:io';

import 'package:lcm_server/src/generated/protocol.dart';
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

/// An auction draft ending tomorrow.
ListingDraft auctionDraft({String title = 'Desk lamp'}) => ListingDraft(
  title: title,
  description: 'Works fine.',
  categorySlug: 'textbooks',
  condition: ListingCondition.good,
  saleFormat: SaleFormat.auction,
  startingPriceCents: 1000,
  minIncrementCents: 100,
  auctionEndsAt: DateTime.now().toUtc().add(const Duration(days: 1)),
  photoIds: [],
);

/// A fresh request ID.
String requestId() => const Uuid().v4();

/// Starts every test with empty rate-limit counts.
void resetRateLimits() => RateLimiter.instance = RateLimiter();
