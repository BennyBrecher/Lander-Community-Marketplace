// Shared helpers for the integration tests: making students and signing test calls in as them.
import 'dart:io';

import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/shared/rate_limiter.dart';
import 'package:lcm_server/src/shared/schema_extras.dart';
import 'package:serverpod/serverpod.dart';

import 'test_tools/serverpod_test_tools.dart';

/// Which PostgreSQL the integration tests run on.
///
/// With nothing set, Serverpod starts its own PostgreSQL for the tests. That one is version 16, the only version
/// Serverpod 4.1 ships. RDS runs version 18, so the same tests can be pointed at any PostgreSQL that is already
/// running by setting these environment variables before `dart test`:
///   LCM_TEST_PG_PORT      its port (setting this is what switches the tests over)
///   LCM_TEST_PG_HOST      its address; localhost if left out
///   LCM_TEST_PG_USER      a login that may create databases; postgres if left out
///   LCM_TEST_PG_PASSWORD  that login's password
/// GitHub runs the tests this way against the official postgres:18 image on every push
/// (.github/workflows/tests.yml), so a green run there means the tests passed on the version RDS runs.
ServerpodConfig Function(ServerpodConfig)? get testDatabase {
  final port = int.tryParse(Platform.environment['LCM_TEST_PG_PORT'] ?? '');
  if (port == null) return null;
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
TestSessionBuilder signedInAs(TestSessionBuilder builder, String userId) =>
    builder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(userId, {}),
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
