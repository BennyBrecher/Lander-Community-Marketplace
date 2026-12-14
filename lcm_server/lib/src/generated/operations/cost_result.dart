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

abstract class CostResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  CostResult._({
    required this.outcome,
    this.monthToDateUsd,
    this.readAt,
  });

  factory CostResult({
    required _iwtswu9h.Outcome outcome,
    String? monthToDateUsd,
    DateTime? readAt,
  }) = _CostResultImpl;

  factory CostResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return CostResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      monthToDateUsd: jsonSerialization['monthToDateUsd'] as String?,
      readAt: jsonSerialization['readAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['readAt']),
    );
  }

  _iwtswu9h.Outcome outcome;

  String? monthToDateUsd;

  DateTime? readAt;

  /// Returns a shallow copy of this [CostResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  CostResult copyWith({
    _iwtswu9h.Outcome? outcome,
    String? monthToDateUsd,
    DateTime? readAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CostResult',
      'outcome': outcome.toJson(),
      if (monthToDateUsd != null) 'monthToDateUsd': monthToDateUsd,
      if (readAt != null) 'readAt': readAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CostResult',
      'outcome': outcome.toJsonForProtocol(),
      if (monthToDateUsd != null) 'monthToDateUsd': monthToDateUsd,
      if (readAt != null) 'readAt': readAt?.toJson(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CostResultImpl extends CostResult {
  _CostResultImpl({
    required _iwtswu9h.Outcome outcome,
    String? monthToDateUsd,
    DateTime? readAt,
  }) : super._(
         outcome: outcome,
         monthToDateUsd: monthToDateUsd,
         readAt: readAt,
       );

  /// Returns a shallow copy of this [CostResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  CostResult copyWith({
    _iwtswu9h.Outcome? outcome,
    Object? monthToDateUsd = _Undefined,
    DateTime? readAt = const _is.$UndefinedDateTime(),
  }) {
    return CostResult(
      outcome: outcome ?? this.outcome.copyWith(),
      monthToDateUsd: monthToDateUsd is String?
          ? monthToDateUsd
          : this.monthToDateUsd,
      readAt: readAt is _is.UndefinedSentinel ? this.readAt : readAt,
    );
  }
}
