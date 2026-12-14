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

abstract class CostResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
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
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      monthToDateUsd: jsonSerialization['monthToDateUsd'] as String?,
      readAt: jsonSerialization['readAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['readAt']),
    );
  }

  _iwtswu9h.Outcome outcome;

  String? monthToDateUsd;

  DateTime? readAt;

  /// Returns a shallow copy of this [CostResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CostResult copyWith({
    _iwtswu9h.Outcome? outcome,
    String? monthToDateUsd,
    DateTime? readAt = const _isc.$UndefinedDateTime(),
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
    return _isc.SerializationManager.encode(this);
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
  @_isc.useResult
  @override
  CostResult copyWith({
    _iwtswu9h.Outcome? outcome,
    Object? monthToDateUsd = _Undefined,
    DateTime? readAt = const _isc.$UndefinedDateTime(),
  }) {
    return CostResult(
      outcome: outcome ?? this.outcome.copyWith(),
      monthToDateUsd: monthToDateUsd is String?
          ? monthToDateUsd
          : this.monthToDateUsd,
      readAt: readAt is _isc.UndefinedSentinel ? this.readAt : readAt,
    );
  }
}
