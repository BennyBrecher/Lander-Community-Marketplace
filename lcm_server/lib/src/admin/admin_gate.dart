// Who may use the staff and developer dashboards. Every dashboard call starts here.
//
// The dashboard's screens ship inside the same app every student downloads, so hiding a screen protects
// nothing. What protects LCM is this file: the server decides, on every call, from two things the caller
// cannot write:
//
//   key one   the role column of LCM's own student table. No endpoint lets a student set it; only a
//             developer can change someone's role, and nobody can change their own.
//   key two   the lcm-developer role in Keycloak, carried inside the signed sign-in token. It is given by
//             hand with a Keycloak admin command, never from LCM's dashboard.
//
// A developer needs BOTH keys. They live in two different systems with two different ways in, so one
// mistake or one stolen password in either does not open the developer tools. College staff need only key
// one, because all staff can do is read their own college's figures and review its services.
//
// The actions that cannot be undone (stopping the database, deleting a student) also need a FRESH sign-in:
// the password typed within the last few minutes, not a browser tab left open since the morning.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../shared/auth/keycloak_auth.dart';
import '../shared/lcm_env.dart';
import '../shared/rule_failure.dart';

/// The name of key two: a realm role in Keycloak.
const developerRealmRole = 'lcm-developer';

class AdminGate {
  const AdminGate();

  static const _accounts = AccountsService();

  /// The dashboard's safety settings. Read from the environment once; a test replaces it.
  static OpsSettings settings = OpsSettings.fromEnvironment();

  /// The clock the fresh-sign-in rule reads; a test replaces it.
  static DateTime Function() clock = DateTime.now;

  /// Tests only. The test tools sign a call in without a real token, so a test says here when that sign-in
  /// "happened". Null in production, where the time comes from the token and nowhere else.
  static DateTime? Function(Session session)? signInTimeForTests;

  /// The sentence and marker the app recognises to offer "Sign in again".
  static const freshSignInField = 'sign_in';
  static const freshSignInReason =
      'For safety, sign in again to do this: this action needs a password '
      'typed in the last few minutes.';

  /// True when this call's sign-in token carries Keycloak's lcm-developer role.
  bool hasDeveloperToken(Session session) =>
      session.authenticated?.scopes.contains(Scope(developerRealmRole)) ??
      false;

  /// The caller, if they are college staff or a developer; refused otherwise.
  Future<Student> staff(Session session) async {
    final student = await _accounts.currentStudent(session);
    if (student.role == StudentRole.college_staff) return student;
    if (student.role == StudentRole.developer && hasDeveloperToken(session)) {
      return student;
    }
    throw RuleFailure.forbidden();
  }

  /// The caller, if they hold both developer keys; refused otherwise.
  Future<Student> developer(Session session) async {
    final student = await _accounts.currentStudent(session);
    if (student.role != StudentRole.developer) throw RuleFailure.forbidden();
    if (!hasDeveloperToken(session)) {
      // Said only to someone who already holds key one, so it tells an outsider nothing.
      throw RuleFailure.forbidden(
        'Your LCM account is a developer, but this sign-in does not carry '
        'Keycloak\'s $developerRealmRole role. Both are needed.',
      );
    }
    return student;
  }

  /// [developer], plus a password typed within the last few minutes.
  Future<Student> freshDeveloper(Session session) async {
    final student = await developer(session);
    final minutes = settings.freshSignInMinutes;
    if (minutes <= 0) return student;
    final signedInAt =
        KeycloakAuth.claimsOf(session)?.authenticatedAt ??
        signInTimeForTests?.call(session);
    final fresh =
        signedInAt != null &&
        clock().toUtc().difference(signedInAt.toUtc()) <=
            Duration(minutes: minutes);
    if (!fresh) {
      throw RuleFailure(
        Outcome(
          code: OutcomeCode.forbidden,
          reason: freshSignInReason,
          field: freshSignInField,
        ),
      );
    }
    return student;
  }

  /// What the caller may open, for the app to decide which dashboard to offer. Any signed-in student may
  /// ask; a plain student is simply told they are one.
  Future<AdminAccess> accessOf(Session session) async {
    final student = await _accounts.currentStudent(session);
    final token = hasDeveloperToken(session);
    final developer = student.role == StudentRole.developer && token;
    final college = await College.db.findById(session, student.collegeId);
    final viewingId = developer ? student.viewingCollegeId : null;
    final viewing = viewingId == null
        ? null
        : await College.db.findById(session, viewingId);
    return AdminAccess(
      role: student.role,
      tokenHasDeveloperRole: token,
      developer: developer,
      staff: developer || student.role == StudentRole.college_staff,
      collegeId: student.collegeId,
      collegeName: college?.name ?? '',
      viewingCollegeId: viewing?.id,
      viewingCollegeName: viewing?.name,
    );
  }
}
