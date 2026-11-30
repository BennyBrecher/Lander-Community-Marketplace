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

abstract class LcmFailure
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  LcmFailure._({
    required this.code,
    required this.reason,
  });

  factory LcmFailure({
    required _i60rk365.OutcomeCode code,
    required String reason,
  }) = _LcmFailureImpl;

  factory LcmFailure.fromJson(Map<String, dynamic> jsonSerialization) {
    return LcmFailure(
      code: _i60rk365.OutcomeCode.fromJson(
        (jsonSerialization['code'] as String),
      ),
      reason: jsonSerialization['reason'] as String,
    );
  }

  _i60rk365.OutcomeCode code;

  String reason;

  /// Returns a shallow copy of this [LcmFailure]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LcmFailure copyWith({
    _i60rk365.OutcomeCode? code,
    String? reason,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LcmFailure',
      'code': code.toJson(),
      'reason': reason,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LcmFailure',
      'code': code.toJson(),
      'reason': reason,
    };
  }

  @override
  String toString() {
    return 'LcmFailure(code: $code, reason: $reason)';
  }
}

class _LcmFailureImpl extends LcmFailure {
  _LcmFailureImpl({
    required _i60rk365.OutcomeCode code,
    required String reason,
  }) : super._(
         code: code,
         reason: reason,
       );

  /// Returns a shallow copy of this [LcmFailure]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LcmFailure copyWith({
    _i60rk365.OutcomeCode? code,
    String? reason,
  }) {
    return LcmFailure(
      code: code ?? this.code,
      reason: reason ?? this.reason,
    );
  }
}
