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
import '../listings/auction_view.dart' as _iiwmf1ea;
import '../listings/listing_condition.dart' as _iwr4nkao;
import '../listings/listing_status.dart' as _im2ghcvf;
import '../listings/sale_format.dart' as _ii4pdk42;

abstract class ListingDetail
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ListingDetail._({
    required this.id,
    required this.title,
    required this.description,
    required this.categorySlug,
    required this.condition,
    required this.saleFormat,
    required this.status,
    this.priceCents,
    this.auction,
    required this.photoUrls,
    required this.sellerId,
    required this.sellerUsername,
    required this.sellerRatingSum,
    required this.sellerRatingCount,
    required this.isMine,
    this.unlistedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ListingDetail({
    required int id,
    required String title,
    required String description,
    required String categorySlug,
    required _iwr4nkao.ListingCondition condition,
    required _ii4pdk42.SaleFormat saleFormat,
    required _im2ghcvf.ListingStatus status,
    int? priceCents,
    _iiwmf1ea.AuctionView? auction,
    required List<String> photoUrls,
    required int sellerId,
    required String sellerUsername,
    required int sellerRatingSum,
    required int sellerRatingCount,
    required bool isMine,
    DateTime? unlistedAt,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _ListingDetailImpl;

  factory ListingDetail.fromJson(Map<String, dynamic> jsonSerialization) {
    return ListingDetail(
      id: jsonSerialization['id'] as int,
      title: jsonSerialization['title'] as String,
      description: jsonSerialization['description'] as String,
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
      auction: jsonSerialization['auction'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_iiwmf1ea.AuctionView>(
              jsonSerialization['auction'],
            ),
      photoUrls: _iuvmid2z.Protocol().deserialize<List<String>>(
        jsonSerialization['photoUrls'],
      ),
      sellerId: jsonSerialization['sellerId'] as int,
      sellerUsername: jsonSerialization['sellerUsername'] as String,
      sellerRatingSum: jsonSerialization['sellerRatingSum'] as int,
      sellerRatingCount: jsonSerialization['sellerRatingCount'] as int,
      isMine: _isc.BoolJsonExtension.fromJson(jsonSerialization['isMine']),
      unlistedAt: jsonSerialization['unlistedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['unlistedAt'],
            ),
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      updatedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
    );
  }

  int id;

  String title;

  String description;

  String categorySlug;

  _iwr4nkao.ListingCondition condition;

  _ii4pdk42.SaleFormat saleFormat;

  _im2ghcvf.ListingStatus status;

  int? priceCents;

  _iiwmf1ea.AuctionView? auction;

  List<String> photoUrls;

  int sellerId;

  String sellerUsername;

  int sellerRatingSum;

  int sellerRatingCount;

  bool isMine;

  DateTime? unlistedAt;

  DateTime createdAt;

  DateTime updatedAt;

  /// Returns a shallow copy of this [ListingDetail]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ListingDetail copyWith({
    int? id,
    String? title,
    String? description,
    String? categorySlug,
    _iwr4nkao.ListingCondition? condition,
    _ii4pdk42.SaleFormat? saleFormat,
    _im2ghcvf.ListingStatus? status,
    int? priceCents,
    _iiwmf1ea.AuctionView? auction = const _UndefinedListingDetail$auction(),
    List<String>? photoUrls,
    int? sellerId,
    String? sellerUsername,
    int? sellerRatingSum,
    int? sellerRatingCount,
    bool? isMine,
    DateTime? unlistedAt = const _isc.$UndefinedDateTime(),
    DateTime? createdAt,
    DateTime? updatedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ListingDetail',
      'id': id,
      'title': title,
      'description': description,
      'categorySlug': categorySlug,
      'condition': condition.toJson(),
      'saleFormat': saleFormat.toJson(),
      'status': status.toJson(),
      if (priceCents != null) 'priceCents': priceCents,
      if (auction != null) 'auction': auction?.toJson(),
      'photoUrls': photoUrls.toJson(),
      'sellerId': sellerId,
      'sellerUsername': sellerUsername,
      'sellerRatingSum': sellerRatingSum,
      'sellerRatingCount': sellerRatingCount,
      'isMine': isMine,
      if (unlistedAt != null) 'unlistedAt': unlistedAt?.toJson(),
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ListingDetail',
      'id': id,
      'title': title,
      'description': description,
      'categorySlug': categorySlug,
      'condition': condition.toJson(),
      'saleFormat': saleFormat.toJson(),
      'status': status.toJson(),
      if (priceCents != null) 'priceCents': priceCents,
      if (auction != null) 'auction': auction?.toJsonForProtocol(),
      'photoUrls': photoUrls.toJson(),
      'sellerId': sellerId,
      'sellerUsername': sellerUsername,
      'sellerRatingSum': sellerRatingSum,
      'sellerRatingCount': sellerRatingCount,
      'isMine': isMine,
      if (unlistedAt != null) 'unlistedAt': unlistedAt?.toJson(),
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedListingDetail$auction extends _isc.UndefinedSentinel
    implements _iiwmf1ea.AuctionView {
  const _UndefinedListingDetail$auction();
}

class _ListingDetailImpl extends ListingDetail {
  _ListingDetailImpl({
    required int id,
    required String title,
    required String description,
    required String categorySlug,
    required _iwr4nkao.ListingCondition condition,
    required _ii4pdk42.SaleFormat saleFormat,
    required _im2ghcvf.ListingStatus status,
    int? priceCents,
    _iiwmf1ea.AuctionView? auction,
    required List<String> photoUrls,
    required int sellerId,
    required String sellerUsername,
    required int sellerRatingSum,
    required int sellerRatingCount,
    required bool isMine,
    DateTime? unlistedAt,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : super._(
         id: id,
         title: title,
         description: description,
         categorySlug: categorySlug,
         condition: condition,
         saleFormat: saleFormat,
         status: status,
         priceCents: priceCents,
         auction: auction,
         photoUrls: photoUrls,
         sellerId: sellerId,
         sellerUsername: sellerUsername,
         sellerRatingSum: sellerRatingSum,
         sellerRatingCount: sellerRatingCount,
         isMine: isMine,
         unlistedAt: unlistedAt,
         createdAt: createdAt,
         updatedAt: updatedAt,
       );

  /// Returns a shallow copy of this [ListingDetail]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ListingDetail copyWith({
    int? id,
    String? title,
    String? description,
    String? categorySlug,
    _iwr4nkao.ListingCondition? condition,
    _ii4pdk42.SaleFormat? saleFormat,
    _im2ghcvf.ListingStatus? status,
    Object? priceCents = _Undefined,
    _iiwmf1ea.AuctionView? auction = const _UndefinedListingDetail$auction(),
    List<String>? photoUrls,
    int? sellerId,
    String? sellerUsername,
    int? sellerRatingSum,
    int? sellerRatingCount,
    bool? isMine,
    DateTime? unlistedAt = const _isc.$UndefinedDateTime(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ListingDetail(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      categorySlug: categorySlug ?? this.categorySlug,
      condition: condition ?? this.condition,
      saleFormat: saleFormat ?? this.saleFormat,
      status: status ?? this.status,
      priceCents: priceCents is int? ? priceCents : this.priceCents,
      auction: auction is _isc.UndefinedSentinel
          ? this.auction?.copyWith()
          : auction,
      photoUrls: photoUrls ?? this.photoUrls.map((e0) => e0).toList(),
      sellerId: sellerId ?? this.sellerId,
      sellerUsername: sellerUsername ?? this.sellerUsername,
      sellerRatingSum: sellerRatingSum ?? this.sellerRatingSum,
      sellerRatingCount: sellerRatingCount ?? this.sellerRatingCount,
      isMine: isMine ?? this.isMine,
      unlistedAt: unlistedAt is _isc.UndefinedSentinel
          ? this.unlistedAt
          : unlistedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
