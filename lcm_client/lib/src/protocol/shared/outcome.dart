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
import '../shared/outcome_code.dart' as _i60rk365;

abstract class Outcome
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  Outcome._({
    required this.code,
    this.reason,
    this.field,
  });

  factory Outcome({
    required _i60rk365.OutcomeCode code,
    String? reason,
    String? field,
  }) = _OutcomeImpl;

  factory Outcome.fromJson(Map<String, dynamic> jsonSerialization) {
    return Outcome(
      code: _i60rk365.OutcomeCode.fromJson(
        (jsonSerialization['code'] as String),
      ),
      reason: jsonSerialization['reason'] as String?,
      field: jsonSerialization['field'] as String?,
    );
  }

  _i60rk365.OutcomeCode code;

  String? reason;

  String? field;

  /// Returns a shallow copy of this [Outcome]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Outcome copyWith({
    _i60rk365.OutcomeCode? code,
    String? reason,
    String? field,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Outcome',
      'code': code.toJson(),
      if (reason != null) 'reason': reason,
      if (field != null) 'field': field,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Outcome',
      'code': code.toJson(),
      if (reason != null) 'reason': reason,
      if (field != null) 'field': field,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _OutcomeImpl extends Outcome {
  _OutcomeImpl({
    required _i60rk365.OutcomeCode code,
    String? reason,
    String? field,
  }) : super._(
         code: code,
         reason: reason,
         field: field,
       );

  /// Returns a shallow copy of this [Outcome]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Outcome copyWith({
    _i60rk365.OutcomeCode? code,
    Object? reason = _Undefined,
    Object? field = _Undefined,
  }) {
    return Outcome(
      code: code ?? this.code,
      reason: reason is String? ? reason : this.reason,
      field: field is String? ? field : this.field,
    );
  }
}
