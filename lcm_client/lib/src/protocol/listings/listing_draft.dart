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
import '../listings/listing_condition.dart' as _iwr4nkao;
import '../listings/sale_format.dart' as _ii4pdk42;

abstract class ListingDraft
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ListingDraft._({
    required this.title,
    required this.description,
    required this.categorySlug,
    required this.condition,
    required this.saleFormat,
    this.priceCents,
    this.startingPriceCents,
    this.minIncrementCents,
    this.auctionEndsAt,
    required this.photoIds,
    this.majors,
  });

  factory ListingDraft({
    required String title,
    required String description,
    required String categorySlug,
    required _iwr4nkao.ListingCondition condition,
    required _ii4pdk42.SaleFormat saleFormat,
    int? priceCents,
    int? startingPriceCents,
    int? minIncrementCents,
    DateTime? auctionEndsAt,
    required List<int> photoIds,
    List<String>? majors,
  }) = _ListingDraftImpl;

  factory ListingDraft.fromJson(Map<String, dynamic> jsonSerialization) {
    return ListingDraft(
      title: jsonSerialization['title'] as String,
      description: jsonSerialization['description'] as String,
      categorySlug: jsonSerialization['categorySlug'] as String,
      condition: _iwr4nkao.ListingCondition.fromJson(
        (jsonSerialization['condition'] as String),
      ),
      saleFormat: _ii4pdk42.SaleFormat.fromJson(
        (jsonSerialization['saleFormat'] as String),
      ),
      priceCents: jsonSerialization['priceCents'] as int?,
      startingPriceCents: jsonSerialization['startingPriceCents'] as int?,
      minIncrementCents: jsonSerialization['minIncrementCents'] as int?,
      auctionEndsAt: jsonSerialization['auctionEndsAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['auctionEndsAt'],
            ),
      photoIds: _iuvmid2z.Protocol().deserialize<List<int>>(
        jsonSerialization['photoIds'],
      ),
      majors: jsonSerialization['majors'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<List<String>>(
              jsonSerialization['majors'],
            ),
    );
  }

  String title;

  String description;

  String categorySlug;

  _iwr4nkao.ListingCondition condition;

  _ii4pdk42.SaleFormat saleFormat;

  int? priceCents;

  int? startingPriceCents;

  int? minIncrementCents;

  DateTime? auctionEndsAt;

  List<int> photoIds;

  List<String>? majors;

  /// Returns a shallow copy of this [ListingDraft]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ListingDraft copyWith({
    String? title,
    String? description,
    String? categorySlug,
    _iwr4nkao.ListingCondition? condition,
    _ii4pdk42.SaleFormat? saleFormat,
    int? priceCents,
    int? startingPriceCents,
    int? minIncrementCents,
    DateTime? auctionEndsAt = const _isc.$UndefinedDateTime(),
    List<int>? photoIds,
    List<String>? majors = const _isc.$UndefinedList<String>(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ListingDraft',
      'title': title,
      'description': description,
      'categorySlug': categorySlug,
      'condition': condition.toJson(),
      'saleFormat': saleFormat.toJson(),
      if (priceCents != null) 'priceCents': priceCents,
      if (startingPriceCents != null) 'startingPriceCents': startingPriceCents,
      if (minIncrementCents != null) 'minIncrementCents': minIncrementCents,
      if (auctionEndsAt != null) 'auctionEndsAt': auctionEndsAt?.toJson(),
      'photoIds': photoIds.toJson(),
      if (majors != null) 'majors': majors?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ListingDraft',
      'title': title,
      'description': description,
      'categorySlug': categorySlug,
      'condition': condition.toJson(),
      'saleFormat': saleFormat.toJson(),
      if (priceCents != null) 'priceCents': priceCents,
      if (startingPriceCents != null) 'startingPriceCents': startingPriceCents,
      if (minIncrementCents != null) 'minIncrementCents': minIncrementCents,
      if (auctionEndsAt != null) 'auctionEndsAt': auctionEndsAt?.toJson(),
      'photoIds': photoIds.toJson(),
      if (majors != null) 'majors': majors?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ListingDraftImpl extends ListingDraft {
  _ListingDraftImpl({
    required String title,
    required String description,
    required String categorySlug,
    required _iwr4nkao.ListingCondition condition,
    required _ii4pdk42.SaleFormat saleFormat,
    int? priceCents,
    int? startingPriceCents,
    int? minIncrementCents,
    DateTime? auctionEndsAt,
    required List<int> photoIds,
    List<String>? majors,
  }) : super._(
         title: title,
         description: description,
         categorySlug: categorySlug,
         condition: condition,
         saleFormat: saleFormat,
         priceCents: priceCents,
         startingPriceCents: startingPriceCents,
         minIncrementCents: minIncrementCents,
         auctionEndsAt: auctionEndsAt,
         photoIds: photoIds,
         majors: majors,
       );

  /// Returns a shallow copy of this [ListingDraft]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ListingDraft copyWith({
    String? title,
    String? description,
    String? categorySlug,
    _iwr4nkao.ListingCondition? condition,
    _ii4pdk42.SaleFormat? saleFormat,
    Object? priceCents = _Undefined,
    Object? startingPriceCents = _Undefined,
    Object? minIncrementCents = _Undefined,
    DateTime? auctionEndsAt = const _isc.$UndefinedDateTime(),
    List<int>? photoIds,
    List<String>? majors = const _isc.$UndefinedList<String>(),
  }) {
    return ListingDraft(
      title: title ?? this.title,
      description: description ?? this.description,
      categorySlug: categorySlug ?? this.categorySlug,
      condition: condition ?? this.condition,
      saleFormat: saleFormat ?? this.saleFormat,
      priceCents: priceCents is int? ? priceCents : this.priceCents,
      startingPriceCents: startingPriceCents is int?
          ? startingPriceCents
          : this.startingPriceCents,
      minIncrementCents: minIncrementCents is int?
          ? minIncrementCents
          : this.minIncrementCents,
      auctionEndsAt: auctionEndsAt is _isc.UndefinedSentinel
          ? this.auctionEndsAt
          : auctionEndsAt,
      photoIds: photoIds ?? this.photoIds.map((e0) => e0).toList(),
      majors: majors is _isc.UndefinedSentinel
          ? this.majors?.map((e0) => e0).toList()
          : majors,
    );
  }
}
