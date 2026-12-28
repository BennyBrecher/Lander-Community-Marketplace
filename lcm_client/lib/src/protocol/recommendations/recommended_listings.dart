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

abstract class RecommendedListings
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RecommendedListings._({
    required this.cards,
    required this.personal,
    required this.now,
  });

  factory RecommendedListings({
    required List<_ixp6yiou.ListingCard> cards,
    required bool personal,
    required DateTime now,
  }) = _RecommendedListingsImpl;

  factory RecommendedListings.fromJson(Map<String, dynamic> jsonSerialization) {
    return RecommendedListings(
      cards: _iuvmid2z.Protocol().deserialize<List<_ixp6yiou.ListingCard>>(
        jsonSerialization['cards'],
      ),
      personal: _isc.BoolJsonExtension.fromJson(jsonSerialization['personal']),
      now: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['now']),
    );
  }

  List<_ixp6yiou.ListingCard> cards;

  bool personal;

  DateTime now;

  /// Returns a shallow copy of this [RecommendedListings]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RecommendedListings copyWith({
    List<_ixp6yiou.ListingCard>? cards,
    bool? personal,
    DateTime? now,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RecommendedListings',
      'cards': cards.toJson(valueToJson: (v) => v.toJson()),
      'personal': personal,
      'now': now.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RecommendedListings',
      'cards': cards.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'personal': personal,
      'now': now.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _RecommendedListingsImpl extends RecommendedListings {
  _RecommendedListingsImpl({
    required List<_ixp6yiou.ListingCard> cards,
    required bool personal,
    required DateTime now,
  }) : super._(
         cards: cards,
         personal: personal,
         now: now,
       );

  /// Returns a shallow copy of this [RecommendedListings]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RecommendedListings copyWith({
    List<_ixp6yiou.ListingCard>? cards,
    bool? personal,
    DateTime? now,
  }) {
    return RecommendedListings(
      cards: cards ?? this.cards.map((e0) => e0.copyWith()).toList(),
      personal: personal ?? this.personal,
      now: now ?? this.now,
    );
  }
}
