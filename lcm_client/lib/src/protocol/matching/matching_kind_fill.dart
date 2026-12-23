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

abstract class MatchingKindFill
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MatchingKindFill._({
    required this.kind,
    required this.checked,
    required this.embedded,
    required this.failed,
  });

  factory MatchingKindFill({
    required _i4tsqzk0.EmbeddingKind kind,
    required int checked,
    required int embedded,
    required int failed,
  }) = _MatchingKindFillImpl;

  factory MatchingKindFill.fromJson(Map<String, dynamic> jsonSerialization) {
    return MatchingKindFill(
      kind: _i4tsqzk0.EmbeddingKind.fromJson(
        (jsonSerialization['kind'] as String),
      ),
      checked: jsonSerialization['checked'] as int,
      embedded: jsonSerialization['embedded'] as int,
      failed: jsonSerialization['failed'] as int,
    );
  }

  _i4tsqzk0.EmbeddingKind kind;

  int checked;

  int embedded;

  int failed;

  /// Returns a shallow copy of this [MatchingKindFill]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MatchingKindFill copyWith({
    _i4tsqzk0.EmbeddingKind? kind,
    int? checked,
    int? embedded,
    int? failed,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MatchingKindFill',
      'kind': kind.toJson(),
      'checked': checked,
      'embedded': embedded,
      'failed': failed,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MatchingKindFill',
      'kind': kind.toJson(),
      'checked': checked,
      'embedded': embedded,
      'failed': failed,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _MatchingKindFillImpl extends MatchingKindFill {
  _MatchingKindFillImpl({
    required _i4tsqzk0.EmbeddingKind kind,
    required int checked,
    required int embedded,
    required int failed,
  }) : super._(
         kind: kind,
         checked: checked,
         embedded: embedded,
         failed: failed,
       );

  /// Returns a shallow copy of this [MatchingKindFill]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MatchingKindFill copyWith({
    _i4tsqzk0.EmbeddingKind? kind,
    int? checked,
    int? embedded,
    int? failed,
  }) {
    return MatchingKindFill(
      kind: kind ?? this.kind,
      checked: checked ?? this.checked,
      embedded: embedded ?? this.embedded,
      failed: failed ?? this.failed,
    );
  }
}
