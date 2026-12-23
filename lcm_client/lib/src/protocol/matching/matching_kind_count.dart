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
import '../matching/embedding_kind.dart' as _i4tsqzk0;

abstract class MatchingKindCount
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MatchingKindCount._({
    required this.kind,
    required this.current,
    required this.outOfDate,
    required this.missing,
  });

  factory MatchingKindCount({
    required _i4tsqzk0.EmbeddingKind kind,
    required int current,
    required int outOfDate,
    required int missing,
  }) = _MatchingKindCountImpl;

  factory MatchingKindCount.fromJson(Map<String, dynamic> jsonSerialization) {
    return MatchingKindCount(
      kind: _i4tsqzk0.EmbeddingKind.fromJson(
        (jsonSerialization['kind'] as String),
      ),
      current: jsonSerialization['current'] as int,
      outOfDate: jsonSerialization['outOfDate'] as int,
      missing: jsonSerialization['missing'] as int,
    );
  }

  _i4tsqzk0.EmbeddingKind kind;

  int current;

  int outOfDate;

  int missing;

  /// Returns a shallow copy of this [MatchingKindCount]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MatchingKindCount copyWith({
    _i4tsqzk0.EmbeddingKind? kind,
    int? current,
    int? outOfDate,
    int? missing,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MatchingKindCount',
      'kind': kind.toJson(),
      'current': current,
      'outOfDate': outOfDate,
      'missing': missing,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MatchingKindCount',
      'kind': kind.toJson(),
      'current': current,
      'outOfDate': outOfDate,
      'missing': missing,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _MatchingKindCountImpl extends MatchingKindCount {
  _MatchingKindCountImpl({
    required _i4tsqzk0.EmbeddingKind kind,
    required int current,
    required int outOfDate,
    required int missing,
  }) : super._(
         kind: kind,
         current: current,
         outOfDate: outOfDate,
         missing: missing,
       );

  /// Returns a shallow copy of this [MatchingKindCount]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MatchingKindCount copyWith({
    _i4tsqzk0.EmbeddingKind? kind,
    int? current,
    int? outOfDate,
    int? missing,
  }) {
    return MatchingKindCount(
      kind: kind ?? this.kind,
      current: current ?? this.current,
      outOfDate: outOfDate ?? this.outOfDate,
      missing: missing ?? this.missing,
    );
  }
}
