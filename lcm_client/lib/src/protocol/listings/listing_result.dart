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
import '../listings/listing_detail.dart' as _idi8na97;
import '../ratings/seller_rating_status.dart' as _i0w3zruo;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class ListingResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ListingResult._({
    required this.outcome,
    this.listing,
    bool? unavailable,
    this.sellerRating,
    this.now,
  }) : unavailable = unavailable ?? false;

  factory ListingResult({
    required _iwtswu9h.Outcome outcome,
    _idi8na97.ListingDetail? listing,
    bool? unavailable,
    _i0w3zruo.SellerRatingStatus? sellerRating,
    DateTime? now,
  }) = _ListingResultImpl;

  factory ListingResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return ListingResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      listing: jsonSerialization['listing'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_idi8na97.ListingDetail>(
              jsonSerialization['listing'],
            ),
      unavailable: jsonSerialization['unavailable'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['unavailable']),
      sellerRating: jsonSerialization['sellerRating'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_i0w3zruo.SellerRatingStatus>(
              jsonSerialization['sellerRating'],
            ),
      now: jsonSerialization['now'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['now']),
    );
  }

  _iwtswu9h.Outcome outcome;

  _idi8na97.ListingDetail? listing;

  bool unavailable;

  _i0w3zruo.SellerRatingStatus? sellerRating;

  DateTime? now;

  /// Returns a shallow copy of this [ListingResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ListingResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _idi8na97.ListingDetail? listing = const _UndefinedListingResult$listing(),
    bool? unavailable,
    _i0w3zruo.SellerRatingStatus? sellerRating =
        const _UndefinedListingResult$sellerRating(),
    DateTime? now = const _isc.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ListingResult',
      'outcome': outcome.toJson(),
      if (listing != null) 'listing': listing?.toJson(),
      'unavailable': unavailable,
      if (sellerRating != null) 'sellerRating': sellerRating?.toJson(),
      if (now != null) 'now': now?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ListingResult',
      'outcome': outcome.toJsonForProtocol(),
      if (listing != null) 'listing': listing?.toJsonForProtocol(),
      'unavailable': unavailable,
      if (sellerRating != null)
        'sellerRating': sellerRating?.toJsonForProtocol(),
      if (now != null) 'now': now?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _UndefinedListingResult$listing extends _isc.UndefinedSentinel
    implements _idi8na97.ListingDetail {
  const _UndefinedListingResult$listing();
}

class _UndefinedListingResult$sellerRating extends _isc.UndefinedSentinel
    implements _i0w3zruo.SellerRatingStatus {
  const _UndefinedListingResult$sellerRating();
}

class _ListingResultImpl extends ListingResult {
  _ListingResultImpl({
    required _iwtswu9h.Outcome outcome,
    _idi8na97.ListingDetail? listing,
    bool? unavailable,
    _i0w3zruo.SellerRatingStatus? sellerRating,
    DateTime? now,
  }) : super._(
         outcome: outcome,
         listing: listing,
         unavailable: unavailable,
         sellerRating: sellerRating,
         now: now,
       );

  /// Returns a shallow copy of this [ListingResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ListingResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _idi8na97.ListingDetail? listing = const _UndefinedListingResult$listing(),
    bool? unavailable,
    _i0w3zruo.SellerRatingStatus? sellerRating =
        const _UndefinedListingResult$sellerRating(),
    DateTime? now = const _isc.$UndefinedDateTime(),
  }) {
    return ListingResult(
      outcome: outcome ?? this.outcome.copyWith(),
      listing: listing is _isc.UndefinedSentinel
          ? this.listing?.copyWith()
          : listing,
      unavailable: unavailable ?? this.unavailable,
      sellerRating: sellerRating is _isc.UndefinedSentinel
          ? this.sellerRating?.copyWith()
          : sellerRating,
      now: now is _isc.UndefinedSentinel ? this.now : now,
    );
  }
}
