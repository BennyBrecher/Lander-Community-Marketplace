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
import '../shared/outcome.dart' as _iwtswu9h;

abstract class DatabaseActionResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DatabaseActionResult._({
    required this.outcome,
    this.status,
  });

  factory DatabaseActionResult({
    required _iwtswu9h.Outcome outcome,
    String? status,
  }) = _DatabaseActionResultImpl;

  factory DatabaseActionResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return DatabaseActionResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      status: jsonSerialization['status'] as String?,
    );
  }

  _iwtswu9h.Outcome outcome;

  String? status;

  /// Returns a shallow copy of this [DatabaseActionResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DatabaseActionResult copyWith({
    _iwtswu9h.Outcome? outcome,
    String? status,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DatabaseActionResult',
      'outcome': outcome.toJson(),
      if (status != null) 'status': status,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DatabaseActionResult',
      'outcome': outcome.toJsonForProtocol(),
      if (status != null) 'status': status,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DatabaseActionResultImpl extends DatabaseActionResult {
  _DatabaseActionResultImpl({
    required _iwtswu9h.Outcome outcome,
    String? status,
  }) : super._(
         outcome: outcome,
         status: status,
       );

  /// Returns a shallow copy of this [DatabaseActionResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DatabaseActionResult copyWith({
    _iwtswu9h.Outcome? outcome,
    Object? status = _Undefined,
  }) {
    return DatabaseActionResult(
      outcome: outcome ?? this.outcome.copyWith(),
      status: status is String? ? status : this.status,
    );
  }
}
