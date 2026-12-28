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
import '../listings/listing_card.dart' as _ixp6yiou;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class ListingSearchResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ListingSearchResult._({
    required this.outcome,
    required this.items,
    this.nextCursor,
    this.now,
  });

  factory ListingSearchResult({
    required _iwtswu9h.Outcome outcome,
    required List<_ixp6yiou.ListingCard> items,
    String? nextCursor,
    DateTime? now,
  }) = _ListingSearchResultImpl;

  factory ListingSearchResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return ListingSearchResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      items: _iuvmid2z.Protocol().deserialize<List<_ixp6yiou.ListingCard>>(
        jsonSerialization['items'],
      ),
      nextCursor: jsonSerialization['nextCursor'] as String?,
      now: jsonSerialization['now'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['now']),
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_ixp6yiou.ListingCard> items;

  String? nextCursor;

  DateTime? now;

  /// Returns a shallow copy of this [ListingSearchResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ListingSearchResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ixp6yiou.ListingCard>? items,
    String? nextCursor,
    DateTime? now = const _isc.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ListingSearchResult',
      'outcome': outcome.toJson(),
      'items': items.toJson(valueToJson: (v) => v.toJson()),
      if (nextCursor != null) 'nextCursor': nextCursor,
      if (now != null) 'now': now?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ListingSearchResult',
      'outcome': outcome.toJsonForProtocol(),
      'items': items.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (nextCursor != null) 'nextCursor': nextCursor,
      if (now != null) 'now': now?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ListingSearchResultImpl extends ListingSearchResult {
  _ListingSearchResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_ixp6yiou.ListingCard> items,
    String? nextCursor,
    DateTime? now,
  }) : super._(
         outcome: outcome,
         items: items,
         nextCursor: nextCursor,
         now: now,
       );

  /// Returns a shallow copy of this [ListingSearchResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ListingSearchResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ixp6yiou.ListingCard>? items,
    Object? nextCursor = _Undefined,
    DateTime? now = const _isc.$UndefinedDateTime(),
  }) {
    return ListingSearchResult(
      outcome: outcome ?? this.outcome.copyWith(),
      items: items ?? this.items.map((e0) => e0.copyWith()).toList(),
      nextCursor: nextCursor is String? ? nextCursor : this.nextCursor,
      now: now is _isc.UndefinedSentinel ? this.now : now,
    );
  }
}
