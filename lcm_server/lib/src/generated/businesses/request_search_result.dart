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
import '../businesses/request_card.dart' as _i1t32y8m;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class RequestSearchResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  RequestSearchResult._({
    required this.outcome,
    required this.items,
    this.nextCursor,
  });

  factory RequestSearchResult({
    required _iwtswu9h.Outcome outcome,
    required List<_i1t32y8m.RequestCard> items,
    String? nextCursor,
  }) = _RequestSearchResultImpl;

  factory RequestSearchResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return RequestSearchResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      items: _iayh4srm.Protocol().deserialize<List<_i1t32y8m.RequestCard>>(
        jsonSerialization['items'],
      ),
      nextCursor: jsonSerialization['nextCursor'] as String?,
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_i1t32y8m.RequestCard> items;

  String? nextCursor;

  /// Returns a shallow copy of this [RequestSearchResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  RequestSearchResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_i1t32y8m.RequestCard>? items,
    String? nextCursor,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RequestSearchResult',
      'outcome': outcome.toJson(),
      'items': items.toJson(valueToJson: (v) => v.toJson()),
      if (nextCursor != null) 'nextCursor': nextCursor,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RequestSearchResult',
      'outcome': outcome.toJsonForProtocol(),
      'items': items.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (nextCursor != null) 'nextCursor': nextCursor,
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RequestSearchResultImpl extends RequestSearchResult {
  _RequestSearchResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_i1t32y8m.RequestCard> items,
    String? nextCursor,
  }) : super._(
         outcome: outcome,
         items: items,
         nextCursor: nextCursor,
       );

  /// Returns a shallow copy of this [RequestSearchResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  RequestSearchResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_i1t32y8m.RequestCard>? items,
    Object? nextCursor = _Undefined,
  }) {
    return RequestSearchResult(
      outcome: outcome ?? this.outcome.copyWith(),
      items: items ?? this.items.map((e0) => e0.copyWith()).toList(),
      nextCursor: nextCursor is String? ? nextCursor : this.nextCursor,
    );
  }
}
