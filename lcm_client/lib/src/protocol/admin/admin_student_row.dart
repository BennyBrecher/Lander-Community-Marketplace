/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../accounts/student_role.dart' as _iwvmmj6n;

abstract class AdminStudentRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AdminStudentRow._({
    required this.id,
    required this.username,
    required this.email,
    required this.collegeId,
    required this.collegeName,
    required this.role,
    required this.onboarded,
    required this.closed,
    required this.seed,
    required this.listings,
    required this.createdAt,
  });

  factory AdminStudentRow({
    required int id,
    required String username,
    required String email,
    required int collegeId,
    required String collegeName,
    required _iwvmmj6n.StudentRole role,
    required bool onboarded,
    required bool closed,
    required bool seed,
    required int listings,
    required DateTime createdAt,
  }) = _AdminStudentRowImpl;

  factory AdminStudentRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminStudentRow(
      id: jsonSerialization['id'] as int,
      username: jsonSerialization['username'] as String,
      email: jsonSerialization['email'] as String,
      collegeId: jsonSerialization['collegeId'] as int,
      collegeName: jsonSerialization['collegeName'] as String,
      role: _iwvmmj6n.StudentRole.fromJson(
        (jsonSerialization['role'] as String),
      ),
      onboarded: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['onboarded'],
      ),
      closed: _isc.BoolJsonExtension.fromJson(jsonSerialization['closed']),
      seed: _isc.BoolJsonExtension.fromJson(jsonSerialization['seed']),
      listings: jsonSerialization['listings'] as int,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  int id;

  String username;

  String email;

  int collegeId;

  String collegeName;

  _iwvmmj6n.StudentRole role;

  bool onboarded;

  bool closed;

  bool seed;

  int listings;

  DateTime createdAt;

  /// Returns a shallow copy of this [AdminStudentRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AdminStudentRow copyWith({
    int? id,
    String? username,
    String? email,
    int? collegeId,
    String? collegeName,
    _iwvmmj6n.StudentRole? role,
    bool? onboarded,
    bool? closed,
    bool? seed,
    int? listings,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminStudentRow',
      'id': id,
      'username': username,
      'email': email,
      'collegeId': collegeId,
      'collegeName': collegeName,
      'role': role.toJson(),
      'onboarded': onboarded,
      'closed': closed,
      'seed': seed,
      'listings': listings,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminStudentRow',
      'id': id,
      'username': username,
      'email': email,
      'collegeId': collegeId,
      'collegeName': collegeName,
      'role': role.toJson(),
      'onboarded': onboarded,
      'closed': closed,
      'seed': seed,
      'listings': listings,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AdminStudentRowImpl extends AdminStudentRow {
  _AdminStudentRowImpl({
    required int id,
    required String username,
    required String email,
    required int collegeId,
    required String collegeName,
    required _iwvmmj6n.StudentRole role,
    required bool onboarded,
    required bool closed,
    required bool seed,
    required int listings,
    required DateTime createdAt,
  }) : super._(
         id: id,
         username: username,
         email: email,
         collegeId: collegeId,
         collegeName: collegeName,
         role: role,
         onboarded: onboarded,
         closed: closed,
         seed: seed,
         listings: listings,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [AdminStudentRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AdminStudentRow copyWith({
    int? id,
    String? username,
    String? email,
    int? collegeId,
    String? collegeName,
    _iwvmmj6n.StudentRole? role,
    bool? onboarded,
    bool? closed,
    bool? seed,
    int? listings,
    DateTime? createdAt,
  }) {
    return AdminStudentRow(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      collegeId: collegeId ?? this.collegeId,
      collegeName: collegeName ?? this.collegeName,
      role: role ?? this.role,
      onboarded: onboarded ?? this.onboarded,
      closed: closed ?? this.closed,
      seed: seed ?? this.seed,
      listings: listings ?? this.listings,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
