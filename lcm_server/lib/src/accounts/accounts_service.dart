// The Accounts module's rules: linking a Keycloak user to an LCM profile, checking the school email against the
// college's list, recording onboarding (SDD table T-server, Accounts). It owns the student and college tables.
import 'package:serverpod/serverpod.dart';

import '../admin/staff_invite_service.dart';
import '../generated/protocol.dart';
import '../shared/auth/keycloak_auth.dart';
import '../shared/rule_failure.dart';
import '../shared/schema_extras.dart';
import 'majors_service.dart';
import 'school_email.dart';

/// The longest major the profile keeps.
const maxMajorLength = 80;

/// Which college's marketplace a student is looking at.
extension StudentMarket on Student {
  /// The college whose listings this student reads. It is their own college, with one exception: a
  /// developer who chose to browse another college (the demo college) from the dashboard. A student's own
  /// college never comes from the request (SDD 5.4); this choice is a column only a developer call can set.
  int get marketCollegeId => role == StudentRole.developer
      ? (viewingCollegeId ?? collegeId)
      : collegeId;

  /// True while a developer is browsing a college that is not their own.
  bool get isViewingAnotherCollege => marketCollegeId != collegeId;

  /// True for anyone who does what a student does on LCM: meals, Looking For posts and claims, services and
  /// bookmarks. A developer is a full student plus the developer tools (the owner's decision, 2026-12-17); college
  /// staff are not students and stay refused. The one rule those five places call, so they cannot drift apart.
  bool get usesMarketAsStudent =>
      role == StudentRole.student || role == StudentRole.developer;
}

class AccountsService {
  const AccountsService();

  static const _majors = MajorsService();

  /// The profile of the student making this request.
  ///
  /// The student is found by the token's user ID, never by anything in the request (SDD 6.1). The first call
  /// from a new Keycloak user creates the profile, and only when Keycloak says the email was verified and the
  /// email's domain belongs to a college (constraint C5, decision D6), or a developer's staff invitation made
  /// the sign-in (admin/staff_invite_service.dart). Any other case is refused as forbidden.
  Future<Student> currentStudent(Session session, {Transaction? tx}) async {
    final keycloakUserId = _keycloakUserId(session);

    final existing = await Student.db.findFirstRow(
      session,
      where: (t) => t.keycloakUserId.equals(keycloakUserId),
      transaction: tx,
    );
    if (existing != null) {
      if (existing.deletedAt != null) {
        throw RuleFailure.forbidden('This account is closed.');
      }
      return existing;
    }
    return _createProfile(session, keycloakUserId, tx);
  }

  /// [currentStudent], plus the rule of SDD 7.4: an account that has not finished the wizard can browse but
  /// cannot list, bid, claim or chat. Every marketplace write calls this, because the app's redirect to the
  /// wizard binds only the app, not an agent or a direct call.
  Future<Student> onboardedStudent(Session session, {Transaction? tx}) async {
    final student = await currentStudent(session, tx: tx);
    if (student.onboardingCompletedAt == null) {
      throw RuleFailure.forbidden(Reasons.onboardingNeeded);
    }
    if (student.isViewingAnotherCollege) {
      // A developer browsing another college only looks. Nothing they do there may be written into it.
      throw RuleFailure.forbidden(
        'You are browsing another college. Switch back to your own college '
        'to post or chat.',
      );
    }
    return student;
  }

  /// Keycloak's user ID from the verified token. Keycloak's IDs are UUIDs; anything else is not a sign-in LCM
  /// knows.
  UuidValue _keycloakUserId(Session session) {
    final identifier = session.authenticated?.userIdentifier;
    if (identifier == null) throw RuleFailure.forbidden(Reasons.signInNeeded);
    try {
      return UuidValue.withValidation(identifier);
    } on FormatException {
      throw RuleFailure.forbidden(Reasons.signInNeeded);
    }
  }

  Future<Student> _createProfile(
    Session session,
    UuidValue keycloakUserId,
    Transaction? tx,
  ) async {
    final claims = KeycloakAuth.claimsOf(session);
    final email = claims?.email;
    if (claims == null || email == null || !email.contains('@')) {
      throw RuleFailure.forbidden(
        'LCM has no profile for this sign-in. Sign in again with your '
        'school email.',
      );
    }
    if (!claims.emailVerified) {
      throw RuleFailure.forbidden(
        'Verify your school email first: open the link in the email LCM '
        'sent you.',
      );
    }

    // College staff join only by a developer's invitation, never by the school-email rule below: a sign-in an
    // invitation made becomes a college_staff profile here, with no wizard to go through.
    final staff = await const StaffInviteService().accept(
      session,
      keycloakUserId,
      claims,
      tx: tx,
    );
    if (staff != null) return staff;

    await SchemaExtras.ensure(session);
    final domain = domainOfEmail(email);
    final school = domain == null ? null : schoolDomainOf(domain);
    if (school == null) {
      // Not a school's address at all (gmail.com, a look-alike domain).
      throw RuleFailure.forbidden(
        'LCM is for college students. Sign up with your school email, one '
        'ending in .edu.',
      );
    }
    // The demo college is not a place anyone signs up into, so it is neither matched nor named here.
    final colleges = await College.db.find(
      session,
      where: (t) => t.isDemo.equals(false),
      transaction: tx,
    );
    final college = colleges
        .where((c) => c.emailDomains.any((d) => schoolDomainOf(d) == school))
        .firstOrNull;
    if (college == null) {
      // A real school, but not one LCM has a marketplace for. Nobody is placed in another college's marketplace,
      // and no college is created by signing up: a college joins LCM when the team adds its row (SDD decision
      // D18). The answer names the colleges LCM serves, as D18 says.
      final served = colleges.map((c) => c.name).toList()..sort();
      throw RuleFailure.forbidden(
        'LCM is not at your college yet. Right now it serves: '
        '${served.join(', ')}.',
      );
    }

    final localPart = email.substring(0, email.lastIndexOf('@'));
    final username = (claims.preferredUsername?.isNotEmpty ?? false)
        ? claims.preferredUsername!
        : localPart;
    try {
      return await Student.db.insertRow(
        session,
        Student(
          collegeId: college.id!,
          keycloakUserId: keycloakUserId,
          email: email,
          username: username,
        ),
        transaction: tx,
      );
    } on DatabaseException {
      // Two first calls from the same new student raced; the other one created the row.
      final created = await Student.db.findFirstRow(
        session,
        where: (t) => t.keycloakUserId.equals(keycloakUserId),
      );
      if (created != null) return created;
      rethrow;
    }
  }

  /// Finishes the wizard: saves the major (and a profile picture, once Photos can supply one) and unlocks
  /// listing, bidding, claiming and chat. Calling it again changes nothing and still answers with the profile.
  Future<Student> completeOnboarding(
    Session session, {
    required String major,
    int? avatarPhotoId,
  }) async {
    final student = await currentStudent(session);
    if (student.onboardingCompletedAt != null) return student;
    final cleanMajor = _validMajor(major);
    await _checkAvatar(session, student, avatarPhotoId);
    await SchemaExtras.ensure(session);
    return session.db.transaction((tx) async {
      await _majors.holdList(session, tx);
      final current = await _lockProfile(session, tx, student);
      if (current.onboardingCompletedAt != null) return current;
      // Only these three columns are written. updateRow without a column list writes every column from the
      // copy read above, which would undo any change another request saved in between.
      return Student.db.updateRow(
        session,
        current.copyWith(
          major: await _majors.settleForStudent(
            session,
            tx,
            cleanMajor,
            saved: current.major,
          ),
          avatarPhotoId: avatarPhotoId,
          onboardingCompletedAt: DateTime.now().toUtc(),
        ),
        columns: (t) => [t.major, t.avatarPhotoId, t.onboardingCompletedAt],
        transaction: tx,
      );
    });
  }

  /// Changes the major or the profile picture. A null [major] or [avatarPhotoId] leaves that part as it is;
  /// [removeAvatar] goes back to initials. Only what was sent is written: a major read here and written back would
  /// undo a rename the dashboard saved in between.
  Future<Student> updateProfile(
    Session session, {
    String? major,
    int? avatarPhotoId,
    bool removeAvatar = false,
  }) async {
    final student = await currentStudent(session);
    final cleanMajor = major == null ? null : _validMajor(major);
    await _checkAvatar(session, student, avatarPhotoId);
    final avatarSent = removeAvatar || avatarPhotoId != null;
    if (cleanMajor == null && !avatarSent) return student;
    await SchemaExtras.ensure(session);
    return session.db.transaction((tx) async {
      await _majors.holdList(session, tx);
      final current = await _lockProfile(session, tx, student);
      return Student.db.updateRow(
        session,
        current.copyWith(
          major: cleanMajor == null
              ? current.major
              : await _majors.settleForStudent(
                  session,
                  tx,
                  cleanMajor,
                  saved: current.major,
                ),
          avatarPhotoId: removeAvatar ? null : avatarPhotoId,
        ),
        columns: (t) => [
          if (cleanMajor != null) t.major,
          if (avatarSent) t.avatarPhotoId,
        ],
        transaction: tx,
      );
    });
  }

  /// The student's row as it is now, locked for the rest of [tx].
  Future<Student> _lockProfile(
    Session session,
    Transaction tx,
    Student student,
  ) async {
    final current = await Student.db.findById(
      session,
      student.id!,
      transaction: tx,
      lockMode: LockMode.forNoKeyUpdate,
    );
    if (current == null) throw RuleFailure.forbidden();
    return current;
  }

  String _validMajor(String major) {
    final clean = major.trim();
    if (clean.isEmpty) {
      throw RuleFailure.invalid('major', 'Pick your major.');
    }
    if (clean.length > maxMajorLength) {
      throw RuleFailure.invalid(
        'major',
        'A major is at most $maxMajorLength characters.',
      );
    }
    return clean;
  }

  /// A profile picture must be the student's own finished avatar upload.
  Future<void> _checkAvatar(
    Session session,
    Student student,
    int? avatarPhotoId,
  ) async {
    if (avatarPhotoId == null) return;
    final photo = await Photo.db.findById(session, avatarPhotoId);
    if (photo == null ||
        photo.ownerId != student.id ||
        photo.purpose != PhotoPurpose.avatar ||
        photo.status != PhotoStatus.ready) {
      throw RuleFailure.invalid(
        'avatarPhotoId',
        'That picture is not available. Upload it again.',
      );
    }
  }

  /// The profile as the app sees it.
  Future<AccountView> viewOf(Session session, Student student) async {
    final college = await College.db.findById(session, student.collegeId);
    final viewing = student.isViewingAnotherCollege
        ? await College.db.findById(session, student.marketCollegeId)
        : null;
    return AccountView(
      id: student.id!,
      collegeId: student.collegeId,
      collegeName: college?.name ?? '',
      viewingCollegeId: viewing?.id,
      viewingCollegeName: viewing?.name,
      username: student.username,
      email: student.email,
      major: student.major,
      // A link to the picture needs the Photos module's presigned URLs, which are not built yet.
      avatarUrl: null,
      role: student.role,
      onboardingCompletedAt: student.onboardingCompletedAt,
      ratingSum: student.ratingSum,
      ratingCount: student.ratingCount,
    );
  }

  /// Usernames and ratings for a set of students, for other modules to show a name beside a listing or a chat.
  Future<Map<int, Student>> studentsById(
    Session session,
    Set<int> ids, {
    Transaction? tx,
  }) async {
    if (ids.isEmpty) return const {};
    final rows = await Student.db.find(
      session,
      where: (t) => t.id.inSet(ids),
      transaction: tx,
    );
    return {for (final row in rows) row.id!: row};
  }
}
