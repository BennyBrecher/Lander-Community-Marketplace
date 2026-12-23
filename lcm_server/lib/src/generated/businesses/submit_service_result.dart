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
import '../shared/outcome.dart' as _iwtswu9h;

abstract class SubmitServiceResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  SubmitServiceResult._({
    required this.outcome,
    this.serviceId,
  });

  factory SubmitServiceResult({
    required _iwtswu9h.Outcome outcome,
    int? serviceId,
  }) = _SubmitServiceResultImpl;

  factory SubmitServiceResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return SubmitServiceResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      serviceId: jsonSerialization['serviceId'] as int?,
    );
  }

  _iwtswu9h.Outcome outcome;

  int? serviceId;

  /// Returns a shallow copy of this [SubmitServiceResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  SubmitServiceResult copyWith({
    _iwtswu9h.Outcome? outcome,
    int? serviceId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SubmitServiceResult',
      'outcome': outcome.toJson(),
      if (serviceId != null) 'serviceId': serviceId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SubmitServiceResult',
      'outcome': outcome.toJsonForProtocol(),
      if (serviceId != null) 'serviceId': serviceId,
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SubmitServiceResultImpl extends SubmitServiceResult {
  _SubmitServiceResultImpl({
    required _iwtswu9h.Outcome outcome,
    int? serviceId,
  }) : super._(
         outcome: outcome,
         serviceId: serviceId,
       );

  /// Returns a shallow copy of this [SubmitServiceResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  SubmitServiceResult copyWith({
    _iwtswu9h.Outcome? outcome,
    Object? serviceId = _Undefined,
  }) {
    return SubmitServiceResult(
      outcome: outcome ?? this.outcome.copyWith(),
      serviceId: serviceId is int? ? serviceId : this.serviceId,
    );
  }
}
