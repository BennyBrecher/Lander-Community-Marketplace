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

abstract class AuctionView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AuctionView._({
    required this.id,
    required this.startingPriceCents,
    required this.minIncrementCents,
    required this.endsAt,
    required this.status,
    this.currentBidCents,
    required this.minimumNextBidCents,
    required this.bidCount,
    required this.iAmLeading,
  });

  factory AuctionView({
    required int id,
    required int startingPriceCents,
    required int minIncrementCents,
    required DateTime endsAt,
    required _i99aqxbt.AuctionStatus status,
    int? currentBidCents,
    required int minimumNextBidCents,
    required int bidCount,
    required bool iAmLeading,
  }) = _AuctionViewImpl;

  factory AuctionView.fromJson(Map<String, dynamic> jsonSerialization) {
    return AuctionView(
      id: jsonSerialization['id'] as int,
      startingPriceCents: jsonSerialization['startingPriceCents'] as int,
      minIncrementCents: jsonSerialization['minIncrementCents'] as int,
      endsAt: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['endsAt']),
      status: _i99aqxbt.AuctionStatus.fromJson(
        (jsonSerialization['status'] as String),
      ),
      currentBidCents: jsonSerialization['currentBidCents'] as int?,
      minimumNextBidCents: jsonSerialization['minimumNextBidCents'] as int,
      bidCount: jsonSerialization['bidCount'] as int,
      iAmLeading: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['iAmLeading'],
      ),
    );
  }

  int id;

  int startingPriceCents;

  int minIncrementCents;

  DateTime endsAt;

  _i99aqxbt.AuctionStatus status;

  int? currentBidCents;

  int minimumNextBidCents;

  int bidCount;

  bool iAmLeading;

  /// Returns a shallow copy of this [AuctionView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AuctionView copyWith({
    int? id,
    int? startingPriceCents,
    int? minIncrementCents,
    DateTime? endsAt,
    _i99aqxbt.AuctionStatus? status,
    int? currentBidCents,
    int? minimumNextBidCents,
    int? bidCount,
    bool? iAmLeading,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AuctionView',
      'id': id,
      'startingPriceCents': startingPriceCents,
      'minIncrementCents': minIncrementCents,
      'endsAt': endsAt.toJson(),
      'status': status.toJson(),
      if (currentBidCents != null) 'currentBidCents': currentBidCents,
      'minimumNextBidCents': minimumNextBidCents,
      'bidCount': bidCount,
      'iAmLeading': iAmLeading,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AuctionView',
      'id': id,
      'startingPriceCents': startingPriceCents,
      'minIncrementCents': minIncrementCents,
      'endsAt': endsAt.toJson(),
      'status': status.toJson(),
      if (currentBidCents != null) 'currentBidCents': currentBidCents,
      'minimumNextBidCents': minimumNextBidCents,
      'bidCount': bidCount,
      'iAmLeading': iAmLeading,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AuctionViewImpl extends AuctionView {
  _AuctionViewImpl({
    required int id,
    required int startingPriceCents,
    required int minIncrementCents,
    required DateTime endsAt,
    required _i99aqxbt.AuctionStatus status,
    int? currentBidCents,
    required int minimumNextBidCents,
    required int bidCount,
    required bool iAmLeading,
  }) : super._(
         id: id,
         startingPriceCents: startingPriceCents,
         minIncrementCents: minIncrementCents,
         endsAt: endsAt,
         status: status,
         currentBidCents: currentBidCents,
         minimumNextBidCents: minimumNextBidCents,
         bidCount: bidCount,
         iAmLeading: iAmLeading,
       );

  /// Returns a shallow copy of this [AuctionView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AuctionView copyWith({
    int? id,
    int? startingPriceCents,
    int? minIncrementCents,
    DateTime? endsAt,
    _i99aqxbt.AuctionStatus? status,
    Object? currentBidCents = _Undefined,
    int? minimumNextBidCents,
    int? bidCount,
    bool? iAmLeading,
  }) {
    return AuctionView(
      id: id ?? this.id,
      startingPriceCents: startingPriceCents ?? this.startingPriceCents,
      minIncrementCents: minIncrementCents ?? this.minIncrementCents,
      endsAt: endsAt ?? this.endsAt,
      status: status ?? this.status,
      currentBidCents: currentBidCents is int?
          ? currentBidCents
          : this.currentBidCents,
      minimumNextBidCents: minimumNextBidCents ?? this.minimumNextBidCents,
      bidCount: bidCount ?? this.bidCount,
      iAmLeading: iAmLeading ?? this.iAmLeading,
    );
  }
}
