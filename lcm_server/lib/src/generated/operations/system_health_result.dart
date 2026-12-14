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
import '../operations/system_health.dart' as _izakacx8;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class SystemHealthResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  SystemHealthResult._({
    required this.outcome,
    this.health,
  });

  factory SystemHealthResult({
    required _iwtswu9h.Outcome outcome,
    _izakacx8.SystemHealth? health,
  }) = _SystemHealthResultImpl;

  factory SystemHealthResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return SystemHealthResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      health: jsonSerialization['health'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_izakacx8.SystemHealth>(
              jsonSerialization['health'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _izakacx8.SystemHealth? health;

  /// Returns a shallow copy of this [SystemHealthResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  SystemHealthResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _izakacx8.SystemHealth? health =
        const _UndefinedSystemHealthResult$health(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SystemHealthResult',
      'outcome': outcome.toJson(),
      if (health != null) 'health': health?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SystemHealthResult',
      'outcome': outcome.toJsonForProtocol(),
      if (health != null) 'health': health?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _UndefinedSystemHealthResult$health extends _is.UndefinedSentinel
    implements _izakacx8.SystemHealth {
  const _UndefinedSystemHealthResult$health();
}

class _SystemHealthResultImpl extends SystemHealthResult {
  _SystemHealthResultImpl({
    required _iwtswu9h.Outcome outcome,
    _izakacx8.SystemHealth? health,
  }) : super._(
         outcome: outcome,
         health: health,
       );

  /// Returns a shallow copy of this [SystemHealthResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  SystemHealthResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _izakacx8.SystemHealth? health =
        const _UndefinedSystemHealthResult$health(),
  }) {
    return SystemHealthResult(
      outcome: outcome ?? this.outcome.copyWith(),
      health: health is _is.UndefinedSentinel
          ? this.health?.copyWith()
          : health,
    );
  }
}
