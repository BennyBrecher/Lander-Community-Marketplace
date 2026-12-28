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
import '../ratings/rating_refusal.dart' as _isiqvz7s;
import '../ratings/rating_view.dart' as _it3kyx5p;

abstract class SellerRatingStatus
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SellerRatingStatus._({
    required this.listingId,
    required this.sellerId,
    required this.sellerUsername,
    required this.mayRate,
    this.refusal,
    this.mine,
    this.mineRemovedReason,
    this.byAuction,
  });

  factory SellerRatingStatus({
    required int listingId,
    required int sellerId,
    required String sellerUsername,
    required bool mayRate,
    _isiqvz7s.RatingRefusal? refusal,
    _it3kyx5p.RatingView? mine,
    String? mineRemovedReason,
    bool? byAuction,
  }) = _SellerRatingStatusImpl;

  factory SellerRatingStatus.fromJson(Map<String, dynamic> jsonSerialization) {
    return SellerRatingStatus(
      listingId: jsonSerialization['listingId'] as int,
      sellerId: jsonSerialization['sellerId'] as int,
      sellerUsername: jsonSerialization['sellerUsername'] as String,
      mayRate: _isc.BoolJsonExtension.fromJson(jsonSerialization['mayRate']),
      refusal: jsonSerialization['refusal'] == null
          ? null
          : _isiqvz7s.RatingRefusal.fromJson(
              (jsonSerialization['refusal'] as String),
            ),
      mine: jsonSerialization['mine'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_it3kyx5p.RatingView>(
              jsonSerialization['mine'],
            ),
      mineRemovedReason: jsonSerialization['mineRemovedReason'] as String?,
      byAuction: jsonSerialization['byAuction'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['byAuction']),
    );
  }

  int listingId;

  int sellerId;

  String sellerUsername;

  bool mayRate;

  _isiqvz7s.RatingRefusal? refusal;

  _it3kyx5p.RatingView? mine;

  String? mineRemovedReason;

  bool? byAuction;

  /// Returns a shallow copy of this [SellerRatingStatus]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SellerRatingStatus copyWith({
    int? listingId,
    int? sellerId,
    String? sellerUsername,
    bool? mayRate,
    _isiqvz7s.RatingRefusal? refusal,
    _it3kyx5p.RatingView? mine = const _UndefinedSellerRatingStatus$mine(),
    String? mineRemovedReason,
    bool? byAuction,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SellerRatingStatus',
      'listingId': listingId,
      'sellerId': sellerId,
      'sellerUsername': sellerUsername,
      'mayRate': mayRate,
      if (refusal != null) 'refusal': refusal?.toJson(),
      if (mine != null) 'mine': mine?.toJson(),
      if (mineRemovedReason != null) 'mineRemovedReason': mineRemovedReason,
      if (byAuction != null) 'byAuction': byAuction,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SellerRatingStatus',
      'listingId': listingId,
      'sellerId': sellerId,
      'sellerUsername': sellerUsername,
      'mayRate': mayRate,
      if (refusal != null) 'refusal': refusal?.toJson(),
      if (mine != null) 'mine': mine?.toJsonForProtocol(),
      if (mineRemovedReason != null) 'mineRemovedReason': mineRemovedReason,
      if (byAuction != null) 'byAuction': byAuction,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedSellerRatingStatus$mine extends _isc.UndefinedSentinel
    implements _it3kyx5p.RatingView {
  const _UndefinedSellerRatingStatus$mine();
}

class _SellerRatingStatusImpl extends SellerRatingStatus {
  _SellerRatingStatusImpl({
    required int listingId,
    required int sellerId,
    required String sellerUsername,
    required bool mayRate,
    _isiqvz7s.RatingRefusal? refusal,
    _it3kyx5p.RatingView? mine,
    String? mineRemovedReason,
    bool? byAuction,
  }) : super._(
         listingId: listingId,
         sellerId: sellerId,
         sellerUsername: sellerUsername,
         mayRate: mayRate,
         refusal: refusal,
         mine: mine,
         mineRemovedReason: mineRemovedReason,
         byAuction: byAuction,
       );

  /// Returns a shallow copy of this [SellerRatingStatus]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SellerRatingStatus copyWith({
    int? listingId,
    int? sellerId,
    String? sellerUsername,
    bool? mayRate,
    Object? refusal = _Undefined,
    _it3kyx5p.RatingView? mine = const _UndefinedSellerRatingStatus$mine(),
    Object? mineRemovedReason = _Undefined,
    Object? byAuction = _Undefined,
  }) {
    return SellerRatingStatus(
      listingId: listingId ?? this.listingId,
      sellerId: sellerId ?? this.sellerId,
      sellerUsername: sellerUsername ?? this.sellerUsername,
      mayRate: mayRate ?? this.mayRate,
      refusal: refusal is _isiqvz7s.RatingRefusal? ? refusal : this.refusal,
      mine: mine is _isc.UndefinedSentinel ? this.mine?.copyWith() : mine,
      mineRemovedReason: mineRemovedReason is String?
          ? mineRemovedReason
          : this.mineRemovedReason,
      byAuction: byAuction is bool? ? byAuction : this.byAuction,
    );
  }
}
