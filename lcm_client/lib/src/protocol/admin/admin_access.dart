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

abstract class AdminAccess
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AdminAccess._({
    required this.role,
    required this.tokenHasDeveloperRole,
    required this.developer,
    required this.staff,
    required this.collegeId,
    required this.collegeName,
    this.viewingCollegeId,
    this.viewingCollegeName,
  });

  factory AdminAccess({
    required _iwvmmj6n.StudentRole role,
    required bool tokenHasDeveloperRole,
    required bool developer,
    required bool staff,
    required int collegeId,
    required String collegeName,
    int? viewingCollegeId,
    String? viewingCollegeName,
  }) = _AdminAccessImpl;

  factory AdminAccess.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminAccess(
      role: _iwvmmj6n.StudentRole.fromJson(
        (jsonSerialization['role'] as String),
      ),
      tokenHasDeveloperRole: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['tokenHasDeveloperRole'],
      ),
      developer: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['developer'],
      ),
      staff: _isc.BoolJsonExtension.fromJson(jsonSerialization['staff']),
      collegeId: jsonSerialization['collegeId'] as int,
      collegeName: jsonSerialization['collegeName'] as String,
      viewingCollegeId: jsonSerialization['viewingCollegeId'] as int?,
      viewingCollegeName: jsonSerialization['viewingCollegeName'] as String?,
    );
  }

  _iwvmmj6n.StudentRole role;

  bool tokenHasDeveloperRole;

  bool developer;

  bool staff;

  int collegeId;

  String collegeName;

  int? viewingCollegeId;

  String? viewingCollegeName;

  /// Returns a shallow copy of this [AdminAccess]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AdminAccess copyWith({
    _iwvmmj6n.StudentRole? role,
    bool? tokenHasDeveloperRole,
    bool? developer,
    bool? staff,
    int? collegeId,
    String? collegeName,
    int? viewingCollegeId,
    String? viewingCollegeName,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminAccess',
      'role': role.toJson(),
      'tokenHasDeveloperRole': tokenHasDeveloperRole,
      'developer': developer,
      'staff': staff,
      'collegeId': collegeId,
      'collegeName': collegeName,
      if (viewingCollegeId != null) 'viewingCollegeId': viewingCollegeId,
      if (viewingCollegeName != null) 'viewingCollegeName': viewingCollegeName,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminAccess',
      'role': role.toJson(),
      'tokenHasDeveloperRole': tokenHasDeveloperRole,
      'developer': developer,
      'staff': staff,
      'collegeId': collegeId,
      'collegeName': collegeName,
      if (viewingCollegeId != null) 'viewingCollegeId': viewingCollegeId,
      if (viewingCollegeName != null) 'viewingCollegeName': viewingCollegeName,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AdminAccessImpl extends AdminAccess {
  _AdminAccessImpl({
    required _iwvmmj6n.StudentRole role,
    required bool tokenHasDeveloperRole,
    required bool developer,
    required bool staff,
    required int collegeId,
    required String collegeName,
    int? viewingCollegeId,
    String? viewingCollegeName,
  }) : super._(
         role: role,
         tokenHasDeveloperRole: tokenHasDeveloperRole,
         developer: developer,
         staff: staff,
         collegeId: collegeId,
         collegeName: collegeName,
         viewingCollegeId: viewingCollegeId,
         viewingCollegeName: viewingCollegeName,
       );

  /// Returns a shallow copy of this [AdminAccess]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AdminAccess copyWith({
    _iwvmmj6n.StudentRole? role,
    bool? tokenHasDeveloperRole,
    bool? developer,
    bool? staff,
    int? collegeId,
    String? collegeName,
    Object? viewingCollegeId = _Undefined,
    Object? viewingCollegeName = _Undefined,
  }) {
    return AdminAccess(
      role: role ?? this.role,
      tokenHasDeveloperRole:
          tokenHasDeveloperRole ?? this.tokenHasDeveloperRole,
      developer: developer ?? this.developer,
      staff: staff ?? this.staff,
      collegeId: collegeId ?? this.collegeId,
      collegeName: collegeName ?? this.collegeName,
      viewingCollegeId: viewingCollegeId is int?
          ? viewingCollegeId
          : this.viewingCollegeId,
      viewingCollegeName: viewingCollegeName is String?
          ? viewingCollegeName
          : this.viewingCollegeName,
    );
  }
}
