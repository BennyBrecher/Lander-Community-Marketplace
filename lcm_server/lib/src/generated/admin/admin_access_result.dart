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
import 'package:lcm_server/src/generated/protocol.dart' as _iayh4srm;
import 'package:serverpod/serverpod.dart' as _is;
import '../admin/admin_access.dart' as _iuh290en;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class AdminAccessResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  AdminAccessResult._({
    required this.outcome,
    this.access,
  });

  factory AdminAccessResult({
    required _iwtswu9h.Outcome outcome,
    _iuh290en.AdminAccess? access,
  }) = _AdminAccessResultImpl;

  factory AdminAccessResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminAccessResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      access: jsonSerialization['access'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_iuh290en.AdminAccess>(
              jsonSerialization['access'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _iuh290en.AdminAccess? access;

  /// Returns a shallow copy of this [AdminAccessResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AdminAccessResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _iuh290en.AdminAccess? access = const _UndefinedAdminAccessResult$access(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminAccessResult',
      'outcome': outcome.toJson(),
      if (access != null) 'access': access?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminAccessResult',
      'outcome': outcome.toJsonForProtocol(),
      if (access != null) 'access': access?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _UndefinedAdminAccessResult$access extends _is.UndefinedSentinel
    implements _iuh290en.AdminAccess {
  const _UndefinedAdminAccessResult$access();
}

class _AdminAccessResultImpl extends AdminAccessResult {
  _AdminAccessResultImpl({
    required _iwtswu9h.Outcome outcome,
    _iuh290en.AdminAccess? access,
  }) : super._(
         outcome: outcome,
         access: access,
       );

  /// Returns a shallow copy of this [AdminAccessResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AdminAccessResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _iuh290en.AdminAccess? access = const _UndefinedAdminAccessResult$access(),
  }) {
    return AdminAccessResult(
      outcome: outcome ?? this.outcome.copyWith(),
      access: access is _is.UndefinedSentinel
          ? this.access?.copyWith()
          : access,
    );
  }
}
