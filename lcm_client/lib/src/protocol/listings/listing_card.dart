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
import '../listings/auction_status.dart' as _i99aqxbt;
import '../listings/listing_condition.dart' as _iwr4nkao;
import '../listings/listing_status.dart' as _im2ghcvf;
import '../listings/sale_format.dart' as _ii4pdk42;

abstract class ListingCard
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ListingCard._({
    required this.id,
    required this.title,
    required this.categorySlug,
    required this.condition,
    required this.saleFormat,
    required this.status,
    this.priceCents,
    this.startingPriceCents,
    this.currentBidCents,
    this.auctionEndsAt,
    this.bidCount,
    this.auctionStatus,
    this.coverThumbUrl,
    required this.sellerId,
    required this.createdAt,
    this.majors,
  });

  factory ListingCard({
    required int id,
    required String title,
    required String categorySlug,
    required _iwr4nkao.ListingCondition condition,
    required _ii4pdk42.SaleFormat saleFormat,
    required _im2ghcvf.ListingStatus status,
    int? priceCents,
    int? startingPriceCents,
    int? currentBidCents,
    DateTime? auctionEndsAt,
    int? bidCount,
    _i99aqxbt.AuctionStatus? auctionStatus,
    String? coverThumbUrl,
    required int sellerId,
    required DateTime createdAt,
    List<String>? majors,
  }) = _ListingCardImpl;

  factory ListingCard.fromJson(Map<String, dynamic> jsonSerialization) {
    return ListingCard(
      id: jsonSerialization['id'] as int,
      title: jsonSerialization['title'] as String,
      categorySlug: jsonSerialization['categorySlug'] as String,
      condition: _iwr4nkao.ListingCondition.fromJson(
        (jsonSerialization['condition'] as String),
      ),
      saleFormat: _ii4pdk42.SaleFormat.fromJson(
        (jsonSerialization['saleFormat'] as String),
      ),
      status: _im2ghcvf.ListingStatus.fromJson(
        (jsonSerialization['status'] as String),
      ),
      priceCents: jsonSerialization['priceCents'] as int?,
      startingPriceCents: jsonSerialization['startingPriceCents'] as int?,
      currentBidCents: jsonSerialization['currentBidCents'] as int?,
      auctionEndsAt: jsonSerialization['auctionEndsAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['auctionEndsAt'],
            ),
      bidCount: jsonSerialization['bidCount'] as int?,
      auctionStatus: jsonSerialization['auctionStatus'] == null
          ? null
          : _i99aqxbt.AuctionStatus.fromJson(
              (jsonSerialization['auctionStatus'] as String),
            ),
      coverThumbUrl: jsonSerialization['coverThumbUrl'] as String?,
      sellerId: jsonSerialization['sellerId'] as int,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      majors: jsonSerialization['majors'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<List<String>>(
              jsonSerialization['majors'],
            ),
    );
  }

  int id;

  String title;

  String categorySlug;

  _iwr4nkao.ListingCondition condition;

  _ii4pdk42.SaleFormat saleFormat;

  _im2ghcvf.ListingStatus status;

  int? priceCents;

  int? startingPriceCents;

  int? currentBidCents;

  DateTime? auctionEndsAt;

  int? bidCount;

  _i99aqxbt.AuctionStatus? auctionStatus;

  String? coverThumbUrl;

  int sellerId;

  DateTime createdAt;

  List<String>? majors;

  /// Returns a shallow copy of this [ListingCard]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ListingCard copyWith({
    int? id,
    String? title,
    String? categorySlug,
    _iwr4nkao.ListingCondition? condition,
    _ii4pdk42.SaleFormat? saleFormat,
    _im2ghcvf.ListingStatus? status,
    int? priceCents,
    int? startingPriceCents,
    int? currentBidCents,
    DateTime? auctionEndsAt = const _isc.$UndefinedDateTime(),
    int? bidCount,
    _i99aqxbt.AuctionStatus? auctionStatus,
    String? coverThumbUrl,
    int? sellerId,
    DateTime? createdAt,
    List<String>? majors = const _isc.$UndefinedList<String>(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ListingCard',
      'id': id,
      'title': title,
      'categorySlug': categorySlug,
      'condition': condition.toJson(),
      'saleFormat': saleFormat.toJson(),
      'status': status.toJson(),
      if (priceCents != null) 'priceCents': priceCents,
      if (startingPriceCents != null) 'startingPriceCents': startingPriceCents,
      if (currentBidCents != null) 'currentBidCents': currentBidCents,
      if (auctionEndsAt != null) 'auctionEndsAt': auctionEndsAt?.toJson(),
      if (bidCount != null) 'bidCount': bidCount,
      if (auctionStatus != null) 'auctionStatus': auctionStatus?.toJson(),
      if (coverThumbUrl != null) 'coverThumbUrl': coverThumbUrl,
      'sellerId': sellerId,
      'createdAt': createdAt.toJson(),
      if (majors != null) 'majors': majors?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ListingCard',
      'id': id,
      'title': title,
      'categorySlug': categorySlug,
      'condition': condition.toJson(),
      'saleFormat': saleFormat.toJson(),
      'status': status.toJson(),
      if (priceCents != null) 'priceCents': priceCents,
      if (startingPriceCents != null) 'startingPriceCents': startingPriceCents,
      if (currentBidCents != null) 'currentBidCents': currentBidCents,
      if (auctionEndsAt != null) 'auctionEndsAt': auctionEndsAt?.toJson(),
      if (bidCount != null) 'bidCount': bidCount,
      if (auctionStatus != null) 'auctionStatus': auctionStatus?.toJson(),
      if (coverThumbUrl != null) 'coverThumbUrl': coverThumbUrl,
      'sellerId': sellerId,
      'createdAt': createdAt.toJson(),
      if (majors != null) 'majors': majors?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ListingCardImpl extends ListingCard {
  _ListingCardImpl({
    required int id,
    required String title,
    required String categorySlug,
    required _iwr4nkao.ListingCondition condition,
    required _ii4pdk42.SaleFormat saleFormat,
    required _im2ghcvf.ListingStatus status,
    int? priceCents,
    int? startingPriceCents,
    int? currentBidCents,
    DateTime? auctionEndsAt,
    int? bidCount,
    _i99aqxbt.AuctionStatus? auctionStatus,
    String? coverThumbUrl,
    required int sellerId,
    required DateTime createdAt,
    List<String>? majors,
  }) : super._(
         id: id,
         title: title,
         categorySlug: categorySlug,
         condition: condition,
         saleFormat: saleFormat,
         status: status,
         priceCents: priceCents,
         startingPriceCents: startingPriceCents,
         currentBidCents: currentBidCents,
         auctionEndsAt: auctionEndsAt,
         bidCount: bidCount,
         auctionStatus: auctionStatus,
         coverThumbUrl: coverThumbUrl,
         sellerId: sellerId,
         createdAt: createdAt,
         majors: majors,
       );

  /// Returns a shallow copy of this [ListingCard]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ListingCard copyWith({
    int? id,
    String? title,
    String? categorySlug,
    _iwr4nkao.ListingCondition? condition,
    _ii4pdk42.SaleFormat? saleFormat,
    _im2ghcvf.ListingStatus? status,
    Object? priceCents = _Undefined,
    Object? startingPriceCents = _Undefined,
    Object? currentBidCents = _Undefined,
    DateTime? auctionEndsAt = const _isc.$UndefinedDateTime(),
    Object? bidCount = _Undefined,
    Object? auctionStatus = _Undefined,
    Object? coverThumbUrl = _Undefined,
    int? sellerId,
    DateTime? createdAt,
    List<String>? majors = const _isc.$UndefinedList<String>(),
  }) {
    return ListingCard(
      id: id ?? this.id,
      title: title ?? this.title,
      categorySlug: categorySlug ?? this.categorySlug,
      condition: condition ?? this.condition,
      saleFormat: saleFormat ?? this.saleFormat,
      status: status ?? this.status,
      priceCents: priceCents is int? ? priceCents : this.priceCents,
      startingPriceCents: startingPriceCents is int?
          ? startingPriceCents
          : this.startingPriceCents,
      currentBidCents: currentBidCents is int?
          ? currentBidCents
          : this.currentBidCents,
      auctionEndsAt: auctionEndsAt is _isc.UndefinedSentinel
          ? this.auctionEndsAt
          : auctionEndsAt,
      bidCount: bidCount is int? ? bidCount : this.bidCount,
      auctionStatus: auctionStatus is _i99aqxbt.AuctionStatus?
          ? auctionStatus
          : this.auctionStatus,
      coverThumbUrl: coverThumbUrl is String?
          ? coverThumbUrl
          : this.coverThumbUrl,
      sellerId: sellerId ?? this.sellerId,
      createdAt: createdAt ?? this.createdAt,
      majors: majors is _isc.UndefinedSentinel
          ? this.majors?.map((e0) => e0).toList()
          : majors,
    );
  }
}
