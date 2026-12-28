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
import '../listings/auction_status.dart' as _i99aqxbt;
import '../listings/listing_status.dart' as _im2ghcvf;
import '../listings/sale_format.dart' as _ii4pdk42;

abstract class AdminListingRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AdminListingRow._({
    required this.id,
    required this.title,
    required this.collegeId,
    required this.collegeName,
    required this.sellerId,
    required this.sellerUsername,
    required this.status,
    required this.saleFormat,
    this.priceCents,
    required this.conversations,
    this.unlistedAt,
    required this.createdAt,
    this.auctionStatus,
    this.bidCount,
    this.auctionEndsAt,
  });

  factory AdminListingRow({
    required int id,
    required String title,
    required int collegeId,
    required String collegeName,
    required int sellerId,
    required String sellerUsername,
    required _im2ghcvf.ListingStatus status,
    required _ii4pdk42.SaleFormat saleFormat,
    int? priceCents,
    required int conversations,
    DateTime? unlistedAt,
    required DateTime createdAt,
    _i99aqxbt.AuctionStatus? auctionStatus,
    int? bidCount,
    DateTime? auctionEndsAt,
  }) = _AdminListingRowImpl;

  factory AdminListingRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminListingRow(
      id: jsonSerialization['id'] as int,
      title: jsonSerialization['title'] as String,
      collegeId: jsonSerialization['collegeId'] as int,
      collegeName: jsonSerialization['collegeName'] as String,
      sellerId: jsonSerialization['sellerId'] as int,
      sellerUsername: jsonSerialization['sellerUsername'] as String,
      status: _im2ghcvf.ListingStatus.fromJson(
        (jsonSerialization['status'] as String),
      ),
      saleFormat: _ii4pdk42.SaleFormat.fromJson(
        (jsonSerialization['saleFormat'] as String),
      ),
      priceCents: jsonSerialization['priceCents'] as int?,
      conversations: jsonSerialization['conversations'] as int,
      unlistedAt: jsonSerialization['unlistedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['unlistedAt'],
            ),
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      auctionStatus: jsonSerialization['auctionStatus'] == null
          ? null
          : _i99aqxbt.AuctionStatus.fromJson(
              (jsonSerialization['auctionStatus'] as String),
            ),
      bidCount: jsonSerialization['bidCount'] as int?,
      auctionEndsAt: jsonSerialization['auctionEndsAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['auctionEndsAt'],
            ),
    );
  }

  int id;

  String title;

  int collegeId;

  String collegeName;

  int sellerId;

  String sellerUsername;

  _im2ghcvf.ListingStatus status;

  _ii4pdk42.SaleFormat saleFormat;

  int? priceCents;

  int conversations;

  DateTime? unlistedAt;

  DateTime createdAt;

  _i99aqxbt.AuctionStatus? auctionStatus;

  int? bidCount;

  DateTime? auctionEndsAt;

  /// Returns a shallow copy of this [AdminListingRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AdminListingRow copyWith({
    int? id,
    String? title,
    int? collegeId,
    String? collegeName,
    int? sellerId,
    String? sellerUsername,
    _im2ghcvf.ListingStatus? status,
    _ii4pdk42.SaleFormat? saleFormat,
    int? priceCents,
    int? conversations,
    DateTime? unlistedAt = const _isc.$UndefinedDateTime(),
    DateTime? createdAt,
    _i99aqxbt.AuctionStatus? auctionStatus,
    int? bidCount,
    DateTime? auctionEndsAt = const _isc.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminListingRow',
      'id': id,
      'title': title,
      'collegeId': collegeId,
      'collegeName': collegeName,
      'sellerId': sellerId,
      'sellerUsername': sellerUsername,
      'status': status.toJson(),
      'saleFormat': saleFormat.toJson(),
      if (priceCents != null) 'priceCents': priceCents,
      'conversations': conversations,
      if (unlistedAt != null) 'unlistedAt': unlistedAt?.toJson(),
      'createdAt': createdAt.toJson(),
      if (auctionStatus != null) 'auctionStatus': auctionStatus?.toJson(),
      if (bidCount != null) 'bidCount': bidCount,
      if (auctionEndsAt != null) 'auctionEndsAt': auctionEndsAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminListingRow',
      'id': id,
      'title': title,
      'collegeId': collegeId,
      'collegeName': collegeName,
      'sellerId': sellerId,
      'sellerUsername': sellerUsername,
      'status': status.toJson(),
      'saleFormat': saleFormat.toJson(),
      if (priceCents != null) 'priceCents': priceCents,
      'conversations': conversations,
      if (unlistedAt != null) 'unlistedAt': unlistedAt?.toJson(),
      'createdAt': createdAt.toJson(),
      if (auctionStatus != null) 'auctionStatus': auctionStatus?.toJson(),
      if (bidCount != null) 'bidCount': bidCount,
      if (auctionEndsAt != null) 'auctionEndsAt': auctionEndsAt?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AdminListingRowImpl extends AdminListingRow {
  _AdminListingRowImpl({
    required int id,
    required String title,
    required int collegeId,
    required String collegeName,
    required int sellerId,
    required String sellerUsername,
    required _im2ghcvf.ListingStatus status,
    required _ii4pdk42.SaleFormat saleFormat,
    int? priceCents,
    required int conversations,
    DateTime? unlistedAt,
    required DateTime createdAt,
    _i99aqxbt.AuctionStatus? auctionStatus,
    int? bidCount,
    DateTime? auctionEndsAt,
  }) : super._(
         id: id,
         title: title,
         collegeId: collegeId,
         collegeName: collegeName,
         sellerId: sellerId,
         sellerUsername: sellerUsername,
         status: status,
         saleFormat: saleFormat,
         priceCents: priceCents,
         conversations: conversations,
         unlistedAt: unlistedAt,
         createdAt: createdAt,
         auctionStatus: auctionStatus,
         bidCount: bidCount,
         auctionEndsAt: auctionEndsAt,
       );

  /// Returns a shallow copy of this [AdminListingRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AdminListingRow copyWith({
    int? id,
    String? title,
    int? collegeId,
    String? collegeName,
    int? sellerId,
    String? sellerUsername,
    _im2ghcvf.ListingStatus? status,
    _ii4pdk42.SaleFormat? saleFormat,
    Object? priceCents = _Undefined,
    int? conversations,
    DateTime? unlistedAt = const _isc.$UndefinedDateTime(),
    DateTime? createdAt,
    Object? auctionStatus = _Undefined,
    Object? bidCount = _Undefined,
    DateTime? auctionEndsAt = const _isc.$UndefinedDateTime(),
  }) {
    return AdminListingRow(
      id: id ?? this.id,
      title: title ?? this.title,
      collegeId: collegeId ?? this.collegeId,
      collegeName: collegeName ?? this.collegeName,
      sellerId: sellerId ?? this.sellerId,
      sellerUsername: sellerUsername ?? this.sellerUsername,
      status: status ?? this.status,
      saleFormat: saleFormat ?? this.saleFormat,
      priceCents: priceCents is int? ? priceCents : this.priceCents,
      conversations: conversations ?? this.conversations,
      unlistedAt: unlistedAt is _isc.UndefinedSentinel
          ? this.unlistedAt
          : unlistedAt,
      createdAt: createdAt ?? this.createdAt,
      auctionStatus: auctionStatus is _i99aqxbt.AuctionStatus?
          ? auctionStatus
          : this.auctionStatus,
      bidCount: bidCount is int? ? bidCount : this.bidCount,
      auctionEndsAt: auctionEndsAt is _isc.UndefinedSentinel
          ? this.auctionEndsAt
          : auctionEndsAt,
    );
  }
}
