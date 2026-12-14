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

abstract class AccountView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AccountView._({
    required this.id,
    required this.collegeId,
    required this.collegeName,
    this.viewingCollegeId,
    this.viewingCollegeName,
    required this.username,
    required this.email,
    this.major,
    this.avatarUrl,
    required this.role,
    this.onboardingCompletedAt,
    required this.ratingSum,
    required this.ratingCount,
  });

  factory AccountView({
    required int id,
    required int collegeId,
    required String collegeName,
    int? viewingCollegeId,
    String? viewingCollegeName,
    required String username,
    required String email,
    String? major,
    String? avatarUrl,
    required _iwvmmj6n.StudentRole role,
    DateTime? onboardingCompletedAt,
    required int ratingSum,
    required int ratingCount,
  }) = _AccountViewImpl;

  factory AccountView.fromJson(Map<String, dynamic> jsonSerialization) {
    return AccountView(
      id: jsonSerialization['id'] as int,
      collegeId: jsonSerialization['collegeId'] as int,
      collegeName: jsonSerialization['collegeName'] as String,
      viewingCollegeId: jsonSerialization['viewingCollegeId'] as int?,
      viewingCollegeName: jsonSerialization['viewingCollegeName'] as String?,
      username: jsonSerialization['username'] as String,
      email: jsonSerialization['email'] as String,
      major: jsonSerialization['major'] as String?,
      avatarUrl: jsonSerialization['avatarUrl'] as String?,
      role: _iwvmmj6n.StudentRole.fromJson(
        (jsonSerialization['role'] as String),
      ),
      onboardingCompletedAt: jsonSerialization['onboardingCompletedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['onboardingCompletedAt'],
            ),
      ratingSum: jsonSerialization['ratingSum'] as int,
      ratingCount: jsonSerialization['ratingCount'] as int,
    );
  }

  int id;

  int collegeId;

  String collegeName;

  int? viewingCollegeId;

  String? viewingCollegeName;

  String username;

  String email;

  String? major;

  String? avatarUrl;

  _iwvmmj6n.StudentRole role;

  DateTime? onboardingCompletedAt;

  int ratingSum;

  int ratingCount;

  /// Returns a shallow copy of this [AccountView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AccountView copyWith({
    int? id,
    int? collegeId,
    String? collegeName,
    int? viewingCollegeId,
    String? viewingCollegeName,
    String? username,
    String? email,
    String? major,
    String? avatarUrl,
    _iwvmmj6n.StudentRole? role,
    DateTime? onboardingCompletedAt = const _isc.$UndefinedDateTime(),
    int? ratingSum,
    int? ratingCount,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AccountView',
      'id': id,
      'collegeId': collegeId,
      'collegeName': collegeName,
      if (viewingCollegeId != null) 'viewingCollegeId': viewingCollegeId,
      if (viewingCollegeName != null) 'viewingCollegeName': viewingCollegeName,
      'username': username,
      'email': email,
      if (major != null) 'major': major,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      'role': role.toJson(),
      if (onboardingCompletedAt != null)
        'onboardingCompletedAt': onboardingCompletedAt?.toJson(),
      'ratingSum': ratingSum,
      'ratingCount': ratingCount,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AccountView',
      'id': id,
      'collegeId': collegeId,
      'collegeName': collegeName,
      if (viewingCollegeId != null) 'viewingCollegeId': viewingCollegeId,
      if (viewingCollegeName != null) 'viewingCollegeName': viewingCollegeName,
      'username': username,
      'email': email,
      if (major != null) 'major': major,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      'role': role.toJson(),
      if (onboardingCompletedAt != null)
        'onboardingCompletedAt': onboardingCompletedAt?.toJson(),
      'ratingSum': ratingSum,
      'ratingCount': ratingCount,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AccountViewImpl extends AccountView {
  _AccountViewImpl({
    required int id,
    required int collegeId,
    required String collegeName,
    int? viewingCollegeId,
    String? viewingCollegeName,
    required String username,
    required String email,
    String? major,
    String? avatarUrl,
    required _iwvmmj6n.StudentRole role,
    DateTime? onboardingCompletedAt,
    required int ratingSum,
    required int ratingCount,
  }) : super._(
         id: id,
         collegeId: collegeId,
         collegeName: collegeName,
         viewingCollegeId: viewingCollegeId,
         viewingCollegeName: viewingCollegeName,
         username: username,
         email: email,
         major: major,
         avatarUrl: avatarUrl,
         role: role,
         onboardingCompletedAt: onboardingCompletedAt,
         ratingSum: ratingSum,
         ratingCount: ratingCount,
       );

  /// Returns a shallow copy of this [AccountView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AccountView copyWith({
    int? id,
    int? collegeId,
    String? collegeName,
    Object? viewingCollegeId = _Undefined,
    Object? viewingCollegeName = _Undefined,
    String? username,
    String? email,
    Object? major = _Undefined,
    Object? avatarUrl = _Undefined,
    _iwvmmj6n.StudentRole? role,
    DateTime? onboardingCompletedAt = const _isc.$UndefinedDateTime(),
    int? ratingSum,
    int? ratingCount,
  }) {
    return AccountView(
      id: id ?? this.id,
      collegeId: collegeId ?? this.collegeId,
      collegeName: collegeName ?? this.collegeName,
      viewingCollegeId: viewingCollegeId is int?
          ? viewingCollegeId
          : this.viewingCollegeId,
      viewingCollegeName: viewingCollegeName is String?
          ? viewingCollegeName
          : this.viewingCollegeName,
      username: username ?? this.username,
      email: email ?? this.email,
      major: major is String? ? major : this.major,
      avatarUrl: avatarUrl is String? ? avatarUrl : this.avatarUrl,
      role: role ?? this.role,
      onboardingCompletedAt: onboardingCompletedAt is _isc.UndefinedSentinel
          ? this.onboardingCompletedAt
          : onboardingCompletedAt,
      ratingSum: ratingSum ?? this.ratingSum,
      ratingCount: ratingCount ?? this.ratingCount,
    );
  }
}
