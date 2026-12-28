// One LCM account: who they are (username, college, school email, major, picture) and what kind of user they are
// (a student, or one of the two admin kinds of SRS 2.3 C). Value-equal so Riverpod can tell a real change from a
// fresh copy. The password is NOT here; see password_hash.dart.
import 'dart:convert';

import 'package:flutter/foundation.dart';

/// The kinds of user (SRS 2.3, User classes). A Business Owner is not a role of its own: it is a student who owns
/// an approved service, worked out from the services themselves (SRS 3.4).
enum AccountRole {
  /// A Lander student or recent alumnus (SRS 2.3 A and B). Every account the wizard makes is one.
  student('Student'),

  /// College staff: sees and manages the data of their own college ("tenant") only (SRS 2.3 C).
  collegeStaff('College staff'),

  /// A developer: sees and manages every college's data (SRS 2.3 C).
  developer('Developer');

  const AccountRole(this.label);

  /// The words the admin dashboard's header uses: "College staff".
  final String label;

  /// True for college staff only: they use the dashboard INSTEAD of the student app (SRS 2.3 C). A developer is a
  /// student with the developer dashboard added (the owner's decision of 2026-12-17: "full regular student
  /// capabilities PLUS dev stuff"), so this is false for them.
  bool get usesDashboardOnly => this == AccountRole.collegeStaff;

  /// True for the two kinds who may open a dashboard and review services: college staff and developers.
  bool get mayOpenDashboard => this != AccountRole.student;
}

@immutable
class Account {
  const Account({
    required this.id,
    required this.username,
    required this.tenantId,
    required this.email,
    required this.major,
    this.name,
    this.classYear,
    this.photo,
    this.role = AccountRole.student,
  });

  /// Rebuilds an account from what [toJson] wrote.
  factory Account.fromJson(Map<String, Object?> json) {
    final String? photo = json['photo'] as String?;
    return Account(
      id: json['id']! as String,
      username: json['username']! as String,
      tenantId: json['tenant']! as String,
      email: json['email']! as String,
      major: json['major']! as String,
      name: json['name'] as String?,
      classYear: json['classYear'] as int?,
      photo: photo == null ? null : base64Decode(photo),
      role: AccountRole.values.asNameMap()[json['role']] ?? AccountRole.student,
    );
  }

  /// Never changes and never shown: what the session, and later each listing's owner, point at.
  final String id;

  /// The unique name chosen in the wizard ("yoni.adler"). Unique within a college, capitals ignored.
  final String username;

  /// Which college ("lander"): see tenants.dart.
  final String tenantId;

  /// The school email given in the wizard, kept as typed but trimmed and in small letters.
  final String email;

  final String major;

  /// A real name, when one is known. The SRS wizard does not ask for one (open question 1), so a new student has
  /// none and appears by their username; the demo people have one.
  final String? name;

  /// The year they graduate. The wizard does not ask (open question 2), so it is hidden when missing.
  final int? classYear;

  /// The profile picture as the bytes of a JPEG, shrunk to 512 pixels on its longest side. Null = initials.
  final Uint8List? photo;

  /// Student, college staff or developer. Every account the wizard makes is a student; the two admin kinds exist
  /// only as demo sign-ins for now (demo_accounts.dart).
  final AccountRole role;

  /// What other people see: the real name if there is one, otherwise the username.
  String get displayName => name ?? username;

  /// True when this account may see and manage the data of the college [tenantId] from the admin dashboard
  /// (SRS 2.3 C; 4.1.4, administrative context): a developer may for every college, college staff only for their
  /// own, a student for none.
  bool administers(String tenantId) => switch (role) {
        AccountRole.developer => true,
        AccountRole.collegeStaff => tenantId == this.tenantId,
        AccountRole.student => false,
      };

  /// A copy with the picture replaced ([photo] null removes it).
  Account withPhoto(Uint8List? photo) => Account(
        id: id,
        username: username,
        tenantId: tenantId,
        email: email,
        major: major,
        name: name,
        classYear: classYear,
        photo: photo,
        role: role,
      );

  /// A copy with another major; the very same account when it is the one it has.
  Account withMajor(String major) => major == this.major
      ? this
      : Account(
          id: id,
          username: username,
          tenantId: tenantId,
          email: email,
          major: major,
          name: name,
          classYear: classYear,
          photo: photo,
          role: role,
        );

  /// The account as plain values for the phone's storage (the picture as base64 text).
  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'username': username,
        'tenant': tenantId,
        'email': email,
        'major': major,
        'name': ?name,
        'classYear': ?classYear,
        if (photo != null) 'photo': base64Encode(photo!),
        if (role != AccountRole.student) 'role': role.name,
      };

  // Two pictures count as the same when they are the very same bytes in memory (comparing a 50,000-byte picture
  // byte by byte on every redraw would be slow; a newly chosen picture always brings new bytes).
  @override
  bool operator ==(Object other) =>
      other is Account &&
      other.id == id &&
      other.username == username &&
      other.tenantId == tenantId &&
      other.email == email &&
      other.major == major &&
      other.name == name &&
      other.classYear == classYear &&
      identical(other.photo, photo) &&
      other.role == role;

  @override
  int get hashCode =>
      Object.hash(id, username, tenantId, email, major, name, classYear, identityHashCode(photo), role);
}
