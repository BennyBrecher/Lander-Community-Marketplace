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
import '../businesses/service_card.dart' as _ibvzqxhp;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class ServiceSearchResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ServiceSearchResult._({
    required this.outcome,
    required this.items,
    this.nextCursor,
    this.spotlight,
    this.spotlightMinRatings,
  });

  factory ServiceSearchResult({
    required _iwtswu9h.Outcome outcome,
    required List<_ibvzqxhp.ServiceCard> items,
    String? nextCursor,
    _ibvzqxhp.ServiceCard? spotlight,
    int? spotlightMinRatings,
  }) = _ServiceSearchResultImpl;

  factory ServiceSearchResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return ServiceSearchResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      items: _iuvmid2z.Protocol().deserialize<List<_ibvzqxhp.ServiceCard>>(
        jsonSerialization['items'],
      ),
      nextCursor: jsonSerialization['nextCursor'] as String?,
      spotlight: jsonSerialization['spotlight'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_ibvzqxhp.ServiceCard>(
              jsonSerialization['spotlight'],
            ),
      spotlightMinRatings: jsonSerialization['spotlightMinRatings'] as int?,
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_ibvzqxhp.ServiceCard> items;

  String? nextCursor;

  _ibvzqxhp.ServiceCard? spotlight;

  int? spotlightMinRatings;

  /// Returns a shallow copy of this [ServiceSearchResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ServiceSearchResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ibvzqxhp.ServiceCard>? items,
    String? nextCursor,
    _ibvzqxhp.ServiceCard? spotlight =
        const _UndefinedServiceSearchResult$spotlight(),
    int? spotlightMinRatings,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ServiceSearchResult',
      'outcome': outcome.toJson(),
      'items': items.toJson(valueToJson: (v) => v.toJson()),
      if (nextCursor != null) 'nextCursor': nextCursor,
      if (spotlight != null) 'spotlight': spotlight?.toJson(),
      if (spotlightMinRatings != null)
        'spotlightMinRatings': spotlightMinRatings,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ServiceSearchResult',
      'outcome': outcome.toJsonForProtocol(),
      'items': items.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (nextCursor != null) 'nextCursor': nextCursor,
      if (spotlight != null) 'spotlight': spotlight?.toJsonForProtocol(),
      if (spotlightMinRatings != null)
        'spotlightMinRatings': spotlightMinRatings,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedServiceSearchResult$spotlight extends _isc.UndefinedSentinel
    implements _ibvzqxhp.ServiceCard {
  const _UndefinedServiceSearchResult$spotlight();
}

class _ServiceSearchResultImpl extends ServiceSearchResult {
  _ServiceSearchResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_ibvzqxhp.ServiceCard> items,
    String? nextCursor,
    _ibvzqxhp.ServiceCard? spotlight,
    int? spotlightMinRatings,
  }) : super._(
         outcome: outcome,
         items: items,
         nextCursor: nextCursor,
         spotlight: spotlight,
         spotlightMinRatings: spotlightMinRatings,
       );

  /// Returns a shallow copy of this [ServiceSearchResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ServiceSearchResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ibvzqxhp.ServiceCard>? items,
    Object? nextCursor = _Undefined,
    _ibvzqxhp.ServiceCard? spotlight =
        const _UndefinedServiceSearchResult$spotlight(),
    Object? spotlightMinRatings = _Undefined,
  }) {
    return ServiceSearchResult(
      outcome: outcome ?? this.outcome.copyWith(),
      items: items ?? this.items.map((e0) => e0.copyWith()).toList(),
      nextCursor: nextCursor is String? ? nextCursor : this.nextCursor,
      spotlight: spotlight is _isc.UndefinedSentinel
          ? this.spotlight?.copyWith()
          : spotlight,
      spotlightMinRatings: spotlightMinRatings is int?
          ? spotlightMinRatings
          : this.spotlightMinRatings,
    );
  }
}
