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
import 'package:lcm_client/src/protocol/protocol.dart' as _iuvmid2z;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../admin/admin_access.dart' as _iuh290en;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class AdminAccessResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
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
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      access: jsonSerialization['access'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_iuh290en.AdminAccess>(
              jsonSerialization['access'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _iuh290en.AdminAccess? access;

  /// Returns a shallow copy of this [AdminAccessResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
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
    return _isc.SerializationManager.encode(this);
  }
}

class _UndefinedAdminAccessResult$access extends _isc.UndefinedSentinel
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
  @_isc.useResult
  @override
  AdminAccessResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _iuh290en.AdminAccess? access = const _UndefinedAdminAccessResult$access(),
  }) {
    return AdminAccessResult(
      outcome: outcome ?? this.outcome.copyWith(),
      access: access is _isc.UndefinedSentinel
          ? this.access?.copyWith()
          : access,
    );
  }
}
