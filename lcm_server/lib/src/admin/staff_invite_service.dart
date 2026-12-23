// College staff join LCM only by a developer's invitation (the owner's decision, 2026-12-20). They never use
// Keycloak's Register page and never the student sign-up wizard.
//
// The walk, start to end:
//   1. A developer gives a college, a name and an email on the dashboard ([invite]).
//   2. The server makes the person's Keycloak sign-in (the email is the username, no password yet) and asks
//      Keycloak to email them its link to set a password and confirm the email.
//   3. The person sets a password and signs in. At that first sign-in Accounts finds no profile, asks [accept],
//      and gets a college_staff profile with the wizard already marked done.
// How long the link works is a rule on the Rules page (staff.invite_days), not a constant.
//
// At most one LIVE invitation per email (live: not accepted, not withdrawn, not expired). Two developers
// inviting the same email at once take turns on an advisory lock named for the email, so the second one finds
// the first one's row.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_service.dart';
import '../shared/auth/token_claims.dart';
import '../shared/rule_failure.dart';
import 'admin_audit_log.dart';
import 'keycloak_admin.dart';

/// Said when Keycloak made the sign-in but could not send the email (its mail server failed, or it did not
/// answer); the dashboard then offers "Send again".
const staffInviteEmailNotSent =
    'The invitation is saved, but the email could not be sent.';

/// Said when Keycloak made the sign-in but refused the request to email it, for a reason that is not the mail
/// server (a 4xx: a redirect address the client does not allow, say). Keycloak's own reason is kept, so nobody
/// goes looking at the mail server.
String staffInviteEmailRefused(String? reason) =>
    'The invitation is saved, but Keycloak refused to send the email'
    '${reason == null ? '.' : ': $reason'} This is a setting in Keycloak, '
    'not the mail server.';

/// The note or refusal for a failed invitation email: refused by Keycloak, not let in, or not sent.
String _emailFailure(KeycloakAdminFailure failure, {required bool saved}) {
  if (failure.noPermission) return failure.message;
  if (failure.refused) {
    return saved
        ? staffInviteEmailRefused(failure.reason)
        : 'Keycloak refused to send the email'
              '${failure.reason == null ? '.' : ': ${failure.reason}'} This is '
              'a setting in Keycloak, not the mail server.';
  }
  return saved
      ? staffInviteEmailNotSent
      : 'The email could not be sent. Try again in a minute.';
}

/// The refusal of a one-word name.
const staffInviteNeedsFullName = "Give the person's first and last name.";

class StaffInviteService {
  const StaffInviteService();

  static const _audit = AdminAuditLog();
  static const _settings = SettingsService();

  /// The clock invitations are dated and judged by; a test replaces it.
  static DateTime Function() clock = DateTime.now;

  static final _emailShape = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Where an invitation stands at [now].
  static StaffInviteStatus statusOf(StaffInvite invite, DateTime now) {
    if (invite.acceptedAt != null) return StaffInviteStatus.accepted;
    if (invite.revokedAt != null) return StaffInviteStatus.withdrawn;
    if (!invite.expiresAt.isAfter(now)) return StaffInviteStatus.expired;
    return StaffInviteStatus.waiting;
  }

  // -------------------------------------------------------------------------------------------------------
  // The developer's side
  // -------------------------------------------------------------------------------------------------------

  /// Invites [email] to be staff of [collegeId]. Answers the invitation and, when its email did not go, the
  /// sentence that says so.
  Future<({StaffInviteRow invite, String? note})> invite(
    Session session, {
    required Student actor,
    required int collegeId,
    required String name,
    required String email,
  }) async {
    final cleanName = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleanName.length < 2 || cleanName.length > 80) {
      throw RuleFailure.invalid(
        'name',
        'Give the person\'s name, 2 to 80 characters.',
      );
    }
    // Keycloak's own profile rules want a last name: without one the invited person is stopped on a Keycloak form
    // asking for it. So two words at least: the first word is the first name, the rest the last name ("Mary Ann
    // O'Brien-Smith" is Mary / Ann O'Brien-Smith; apostrophes and hyphens stay as typed).
    final words = cleanName.split(' ');
    if (words.length < 2) {
      throw RuleFailure.invalid('name', staffInviteNeedsFullName);
    }
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.length > 254 || !_emailShape.hasMatch(cleanEmail)) {
      throw RuleFailure.invalid('email', 'That is not an email address.');
    }
    final college = await College.db.findById(session, collegeId);
    if (college == null) {
      throw RuleFailure.invalid('collegeId', 'No such college.');
    }
    if (college.isDemo) {
      throw RuleFailure.invalid(
        'collegeId',
        'Staff join a real college, not the demo college.',
      );
    }
    await _refuseTaken(session, cleanEmail);

    final keycloak = _keycloak();
    final existing = await _asking(() => keycloak.userByEmail(cleanEmail));
    if (existing != null) await _refuseLogin(session, existing.id);

    final String keycloakId;
    try {
      keycloakId = await keycloak.createInvitedUser(
        email: cleanEmail,
        firstName: words.first,
        lastName: words.sublist(1).join(' '),
      );
    } on KeycloakLoginTaken {
      throw RuleFailure.invalid('email', _loginNotByInvitation);
    } on KeycloakAdminFailure catch (failure) {
      throw RuleFailure.temporary(failure.message);
    }

    final days = await _settings.days(session, SettingKeys.staffInviteDays);
    StaffInvite saved;
    try {
      saved = await session.db.transaction((tx) async {
        await _lockEmail(session, tx, cleanEmail);
        await _refuseTaken(session, cleanEmail, tx: tx);
        final row = await StaffInvite.db.insertRow(
          session,
          StaffInvite(
            collegeId: college.id!,
            email: cleanEmail,
            name: cleanName,
            keycloakUserId: UuidValue.withValidation(keycloakId),
            invitedById: actor.id!,
            invitedByName: actor.username,
            createdAt: clock().toUtc(),
            expiresAt: clock().toUtc().add(days),
          ),
          transaction: tx,
        );
        await _audit.record(
          session,
          tx: tx,
          actor: actor,
          action: 'staff.invite',
          targetKind: 'staff_invite',
          targetId: row.id,
          collegeId: college.id,
          detail: 'Invited $cleanName to be staff of ${college.name}.',
        );
        return row;
      });
    } catch (_) {
      // Never leave a sign-in behind without its invitation.
      try {
        await keycloak.deleteUser(keycloakId);
      } on KeycloakAdminFailure {
        // Keycloak did not answer; the sign-in shows under Sign-ins without a profile, to remove by hand.
      }
      rethrow;
    }

    String? note;
    try {
      await keycloak.sendInvitationEmail(keycloakId, lifespan: days);
      saved = await _markSent(session, saved);
    } on KeycloakAdminFailure catch (failure) {
      note = _emailFailure(failure, saved: true);
    }
    return (invite: await _rowOf(session, saved), note: note);
  }

  /// Every invitation, or one college's, newest first.
  Future<List<StaffInviteRow>> list(Session session, {int? collegeId}) async {
    final rows = await StaffInvite.db.find(
      session,
      where: collegeId == null ? null : (t) => t.collegeId.equals(collegeId),
      orderBy: (t) => t.id.desc(),
    );
    final names = {
      for (final college in await College.db.find(session))
        college.id!: college.name,
    };
    final now = clock().toUtc();
    return [for (final row in rows) _view(row, names[row.collegeId], now)];
  }

  /// Emails the link again and moves the expiry out by the rule. Only while waiting or expired.
  Future<StaffInviteRow> resend(
    Session session, {
    required Student actor,
    required int inviteId,
  }) async {
    final invite = await StaffInvite.db.findById(session, inviteId);
    if (invite == null) throw RuleFailure.forbidden('No such invitation.');
    _refuseClosed(invite);
    final keycloak = _keycloak();
    final days = await _settings.days(session, SettingKeys.staffInviteDays);
    try {
      await keycloak.sendInvitationEmail(
        invite.keycloakUserId.uuid,
        lifespan: days,
      );
    } on KeycloakAdminFailure catch (failure) {
      final words = _emailFailure(failure, saved: false);
      throw failure.refused
          ? RuleFailure.forbidden(words)
          : RuleFailure.temporary(words);
    }
    final updated = await session.db.transaction((tx) async {
      final locked = await _lockInvite(session, tx, inviteId);
      _refuseClosed(locked);
      // An expired invitation sent again becomes live; no other live one may exist for the same email.
      await _lockEmail(session, tx, locked.email);
      final live = await _liveFor(session, locked.email, tx: tx);
      if (live != null && live.id != locked.id) {
        throw RuleFailure.invalid(
          'email',
          'This email has a newer waiting invitation. Send that one again.',
        );
      }
      final now = clock().toUtc();
      final row = await StaffInvite.db.updateRow(
        session,
        locked.copyWith(
          expiresAt: now.add(days),
          lastSentAt: now,
          sendCount: locked.sendCount + 1,
        ),
        columns: (t) => [t.expiresAt, t.lastSentAt, t.sendCount],
        transaction: tx,
      );
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'staff.invite_resend',
        targetKind: 'staff_invite',
        targetId: row.id,
        collegeId: row.collegeId,
        detail: 'Sent the staff invitation of ${row.name} again.',
      );
      return row;
    });
    return _rowOf(session, updated);
  }

  /// Withdraws an invitation that was not accepted, and removes its unused sign-in. Answers the invitation
  /// and, when Keycloak could not remove the sign-in, the sentence that says so.
  Future<({StaffInviteRow invite, String? note})> withdraw(
    Session session, {
    required Student actor,
    required int inviteId,
  }) async {
    final keycloak = _keycloak();
    var changed = false;
    final invite = await session.db.transaction((tx) async {
      final locked = await _lockInvite(session, tx, inviteId);
      if (locked.acceptedAt != null) {
        throw RuleFailure.forbidden(
          'This invitation was accepted. Close the staff account instead.',
        );
      }
      if (locked.revokedAt != null) return locked;
      changed = true;
      final row = await StaffInvite.db.updateRow(
        session,
        locked.copyWith(revokedAt: clock().toUtc()),
        columns: (t) => [t.revokedAt],
        transaction: tx,
      );
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'staff.invite_withdraw',
        targetKind: 'staff_invite',
        targetId: row.id,
        collegeId: row.collegeId,
        detail: 'Withdrew the staff invitation of ${row.name}.',
      );
      return row;
    });
    String? note;
    if (changed) {
      // The sign-in was never used: no profile was made from it, or the invitation would be accepted.
      final profile = await Student.db.findFirstRow(
        session,
        where: (t) => t.keycloakUserId.equals(invite.keycloakUserId),
      );
      if (profile == null) {
        try {
          await keycloak.deleteUser(invite.keycloakUserId.uuid);
        } on KeycloakAdminFailure {
          note =
              'The invitation is withdrawn, but its sign-in could not be '
              'removed. Remove it under Sign-ins.';
        }
      }
    }
    return (invite: await _rowOf(session, invite), note: note);
  }

  // -------------------------------------------------------------------------------------------------------
  // The invited person's side: their first sign-in
  // -------------------------------------------------------------------------------------------------------

  /// At the first sign-in of [keycloakUserId], which has no profile yet: when an invitation made this sign-in,
  /// makes the college_staff profile and marks the invitation accepted. Null when no invitation made it, so
  /// the ordinary student path runs. Refuses an expired or withdrawn invitation.
  Future<Student?> accept(
    Session session,
    UuidValue keycloakUserId,
    TokenClaims claims, {
    Transaction? tx,
  }) async {
    final any = await StaffInvite.db.findFirstRow(
      session,
      where: (t) => t.keycloakUserId.equals(keycloakUserId),
      transaction: tx,
    );
    if (any == null) return null;
    if (tx != null) return _accept(session, tx, keycloakUserId, claims);
    return session.db.transaction(
      (tx) => _accept(session, tx, keycloakUserId, claims),
    );
  }

  Future<Student> _accept(
    Session session,
    Transaction tx,
    UuidValue keycloakUserId,
    TokenClaims claims,
  ) async {
    final invites = await StaffInvite.db.find(
      session,
      where: (t) => t.keycloakUserId.equals(keycloakUserId),
      orderBy: (t) => t.id.desc(),
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    // Another first call of the same person may have finished while this one waited for the lock.
    final made = await Student.db.findFirstRow(
      session,
      where: (t) => t.keycloakUserId.equals(keycloakUserId),
      transaction: tx,
    );
    if (made != null) return made;

    final now = clock().toUtc();
    final live = invites
        .where((i) => statusOf(i, now) == StaffInviteStatus.waiting)
        .firstOrNull;
    if (live == null) {
      final newest = invites.first;
      throw RuleFailure.forbidden(switch (statusOf(newest, now)) {
        StaffInviteStatus.withdrawn => Reasons.staffInviteWithdrawn,
        StaffInviteStatus.expired => Reasons.staffInviteExpired,
        // Accepted, yet no profile: the account was deleted since.
        _ => 'This invitation was already used.',
      });
    }

    final username = await _freeUsername(
      session,
      tx,
      live.collegeId,
      _usernameBase(claims.preferredUsername, live.email),
    );
    final student = await Student.db.insertRow(
      session,
      Student(
        collegeId: live.collegeId,
        keycloakUserId: keycloakUserId,
        email: live.email,
        username: username,
        role: StudentRole.college_staff,
        // Staff never see the student wizard.
        onboardingCompletedAt: now,
      ),
      transaction: tx,
    );
    await StaffInvite.db.updateRow(
      session,
      live.copyWith(acceptedAt: now),
      columns: (t) => [t.acceptedAt],
      transaction: tx,
    );
    final college = await College.db.findById(
      session,
      live.collegeId,
      transaction: tx,
    );
    await _audit.record(
      session,
      tx: tx,
      actor: student,
      action: 'staff.invite_accept',
      targetKind: 'staff_invite',
      targetId: live.id,
      collegeId: live.collegeId,
      detail:
          '$username accepted the staff invitation for '
          '${college?.name ?? 'their college'}.',
    );
    return student;
  }

  /// The token's preferred username when it is not an email address (an invited sign-in's username IS its
  /// email, and an email never goes in a username), else the email's part before the @.
  static String _usernameBase(String? preferred, String email) {
    final clean = preferred?.trim() ?? '';
    if (clean.isNotEmpty && !clean.contains('@')) return clean;
    return email.substring(0, email.lastIndexOf('@'));
  }

  /// [base], or [base] with the first number after it that no one in the college has taken.
  Future<String> _freeUsername(
    Session session,
    Transaction tx,
    int collegeId,
    String base,
  ) async {
    final taken = {
      for (final s in await Student.db.find(
        session,
        where: (t) =>
            t.collegeId.equals(collegeId) &
            (t.username.equals(base) | t.username.like('$base%')),
        transaction: tx,
      ))
        s.username,
    };
    if (!taken.contains(base)) return base;
    for (var n = 2; ; n++) {
      final candidate = '$base$n';
      if (!taken.contains(candidate)) return candidate;
    }
  }

  // -------------------------------------------------------------------------------------------------------

  static const _loginNotByInvitation =
      'This email already has an LCM sign-in that no invitation made. Remove '
      'it under Sign-ins first.';

  /// Refuses an email that already has an LCM account or a live invitation.
  Future<void> _refuseTaken(
    Session session,
    String email, {
    Transaction? tx,
  }) async {
    final account = await Student.db.findFirstRow(
      session,
      where: (t) => t.email.equals(email),
      transaction: tx,
    );
    if (account != null) {
      throw RuleFailure.invalid(
        'email',
        'This email already has an LCM account.',
      );
    }
    if (await _liveFor(session, email, tx: tx) != null) {
      throw RuleFailure.invalid(
        'email',
        'This email already has a waiting invitation. Send it again from the '
            'list instead.',
      );
    }
  }

  /// Refuses a Keycloak sign-in that already exists for the email.
  Future<void> _refuseLogin(Session session, String keycloakId) async {
    UuidValue? id;
    try {
      id = UuidValue.withValidation(keycloakId);
    } on FormatException {
      id = null;
    }
    final made = id == null
        ? null
        : await StaffInvite.db.findFirstRow(
            session,
            where: (t) => t.keycloakUserId.equals(id!),
            orderBy: (t) => t.id.desc(),
          );
    if (made != null &&
        statusOf(made, clock().toUtc()) == StaffInviteStatus.expired) {
      throw RuleFailure.invalid(
        'email',
        'This email has an expired invitation. Send it again from the list '
            'instead.',
      );
    }
    throw RuleFailure.invalid('email', _loginNotByInvitation);
  }

  Future<StaffInvite?> _liveFor(
    Session session,
    String email, {
    Transaction? tx,
  }) => StaffInvite.db.findFirstRow(
    session,
    where: (t) =>
        t.email.equals(email) &
        t.acceptedAt.equals(null) &
        t.revokedAt.equals(null) &
        (t.expiresAt > clock().toUtc()),
    transaction: tx,
  );

  void _refuseClosed(StaffInvite invite) {
    switch (statusOf(invite, clock().toUtc())) {
      case StaffInviteStatus.accepted:
        throw RuleFailure.forbidden('This invitation was already accepted.');
      case StaffInviteStatus.withdrawn:
        throw RuleFailure.forbidden(
          'This invitation was withdrawn. Invite the person again instead.',
        );
      case StaffInviteStatus.waiting:
      case StaffInviteStatus.expired:
        return;
    }
  }

  Future<StaffInvite> _markSent(Session session, StaffInvite invite) =>
      StaffInvite.db.updateRow(
        session,
        invite.copyWith(
          lastSentAt: clock().toUtc(),
          sendCount: invite.sendCount + 1,
        ),
        columns: (t) => [t.lastSentAt, t.sendCount],
      );

  /// Makes the invitation writes about one email take turns for the rest of [tx]. The two-number form of the
  /// advisory lock, with a first number no other lock uses (ratings 4117202, match alerts 4117203, meals
  /// 4117204).
  Future<void> _lockEmail(Session session, Transaction tx, String email) =>
      session.db.unsafeExecute(
        'SELECT pg_advisory_xact_lock(4117205, hashtext(@email))',
        parameters: QueryParameters.named({'email': email}),
        transaction: tx,
      );

  Future<StaffInvite> _lockInvite(
    Session session,
    Transaction tx,
    int inviteId,
  ) async {
    final invite = await StaffInvite.db.findById(
      session,
      inviteId,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    if (invite == null) throw RuleFailure.forbidden('No such invitation.');
    return invite;
  }

  Future<StaffInviteRow> _rowOf(Session session, StaffInvite invite) async {
    final college = await College.db.findById(session, invite.collegeId);
    return _view(invite, college?.name, clock().toUtc());
  }

  StaffInviteRow _view(StaffInvite row, String? collegeName, DateTime now) =>
      StaffInviteRow(
        id: row.id!,
        collegeId: row.collegeId,
        collegeName: collegeName ?? '',
        name: row.name,
        email: row.email,
        status: statusOf(row, now),
        invitedByName: row.invitedByName,
        createdAt: row.createdAt,
        expiresAt: row.expiresAt,
        lastSentAt: row.lastSentAt,
        sendCount: row.sendCount,
        acceptedAt: row.acceptedAt,
        revokedAt: row.revokedAt,
      );

  KeycloakAdmin _keycloak() {
    final keycloak = KeycloakAdmin.instance;
    if (keycloak == null) {
      throw RuleFailure.forbidden(
        'This server has no Keycloak admin login configured.',
      );
    }
    return keycloak;
  }

  Future<T> _asking<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on KeycloakAdminFailure catch (failure) {
      throw RuleFailure.temporary(failure.message);
    }
  }
}
