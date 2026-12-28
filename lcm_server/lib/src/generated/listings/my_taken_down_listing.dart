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
import '../listings/listing_card.dart' as _ixp6yiou;
import '../listings/listing_sale.dart' as _ivrvkc0o;

abstract class MyTakenDownListing
    implements _is.SerializableModel, _is.ProtocolSerialization {
  MyTakenDownListing._({
    required this.listing,
    required this.takenDownAt,
    required this.sale,
    this.deleteAfter,
    this.takenDownByStaff,
  });

  factory MyTakenDownListing({
    required _ixp6yiou.ListingCard listing,
    required DateTime takenDownAt,
    required _ivrvkc0o.ListingSale sale,
    DateTime? deleteAfter,
    bool? takenDownByStaff,
  }) = _MyTakenDownListingImpl;

  factory MyTakenDownListing.fromJson(Map<String, dynamic> jsonSerialization) {
    return MyTakenDownListing(
      listing: _iayh4srm.Protocol().deserialize<_ixp6yiou.ListingCard>(
        jsonSerialization['listing'],
      ),
      takenDownAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['takenDownAt'],
      ),
      sale: _iayh4srm.Protocol().deserialize<_ivrvkc0o.ListingSale>(
        jsonSerialization['sale'],
      ),
      deleteAfter: jsonSerialization['deleteAfter'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['deleteAfter'],
            ),
      takenDownByStaff: jsonSerialization['takenDownByStaff'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(
              jsonSerialization['takenDownByStaff'],
            ),
    );
  }

  _ixp6yiou.ListingCard listing;

  DateTime takenDownAt;

  _ivrvkc0o.ListingSale sale;

  DateTime? deleteAfter;

  bool? takenDownByStaff;

  /// Returns a shallow copy of this [MyTakenDownListing]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  MyTakenDownListing copyWith({
    _ixp6yiou.ListingCard? listing,
    DateTime? takenDownAt,
    _ivrvkc0o.ListingSale? sale,
    DateTime? deleteAfter = const _is.$UndefinedDateTime(),
    bool? takenDownByStaff,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MyTakenDownListing',
      'listing': listing.toJson(),
      'takenDownAt': takenDownAt.toJson(),
      'sale': sale.toJson(),
      if (deleteAfter != null) 'deleteAfter': deleteAfter?.toJson(),
      if (takenDownByStaff != null) 'takenDownByStaff': takenDownByStaff,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MyTakenDownListing',
      'listing': listing.toJsonForProtocol(),
      'takenDownAt': takenDownAt.toJson(),
      'sale': sale.toJsonForProtocol(),
      if (deleteAfter != null) 'deleteAfter': deleteAfter?.toJson(),
      if (takenDownByStaff != null) 'takenDownByStaff': takenDownByStaff,
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MyTakenDownListingImpl extends MyTakenDownListing {
  _MyTakenDownListingImpl({
    required _ixp6yiou.ListingCard listing,
    required DateTime takenDownAt,
    required _ivrvkc0o.ListingSale sale,
    DateTime? deleteAfter,
    bool? takenDownByStaff,
  }) : super._(
         listing: listing,
         takenDownAt: takenDownAt,
         sale: sale,
         deleteAfter: deleteAfter,
         takenDownByStaff: takenDownByStaff,
       );

  /// Returns a shallow copy of this [MyTakenDownListing]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  MyTakenDownListing copyWith({
    _ixp6yiou.ListingCard? listing,
    DateTime? takenDownAt,
    _ivrvkc0o.ListingSale? sale,
    DateTime? deleteAfter = const _is.$UndefinedDateTime(),
    Object? takenDownByStaff = _Undefined,
  }) {
    return MyTakenDownListing(
      listing: listing ?? this.listing.copyWith(),
      takenDownAt: takenDownAt ?? this.takenDownAt,
      sale: sale ?? this.sale.copyWith(),
      deleteAfter: deleteAfter is _is.UndefinedSentinel
          ? this.deleteAfter
          : deleteAfter,
      takenDownByStaff: takenDownByStaff is bool?
          ? takenDownByStaff
          : this.takenDownByStaff,
    );
  }
}
