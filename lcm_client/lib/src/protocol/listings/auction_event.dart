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

abstract class AuctionEvent
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AuctionEvent._({
    required this.auctionId,
    required this.listingId,
    required this.status,
    required this.startingPriceCents,
    required this.minIncrementCents,
    this.currentBidCents,
    required this.minimumNextBidCents,
    required this.bidCount,
    required this.endsAt,
    this.closedAt,
    required this.now,
  });

  factory AuctionEvent({
    required int auctionId,
    required int listingId,
    required _i99aqxbt.AuctionStatus status,
    required int startingPriceCents,
    required int minIncrementCents,
    int? currentBidCents,
    required int minimumNextBidCents,
    required int bidCount,
    required DateTime endsAt,
    DateTime? closedAt,
    required DateTime now,
  }) = _AuctionEventImpl;

  factory AuctionEvent.fromJson(Map<String, dynamic> jsonSerialization) {
    return AuctionEvent(
      auctionId: jsonSerialization['auctionId'] as int,
      listingId: jsonSerialization['listingId'] as int,
      status: _i99aqxbt.AuctionStatus.fromJson(
        (jsonSerialization['status'] as String),
      ),
      startingPriceCents: jsonSerialization['startingPriceCents'] as int,
      minIncrementCents: jsonSerialization['minIncrementCents'] as int,
      currentBidCents: jsonSerialization['currentBidCents'] as int?,
      minimumNextBidCents: jsonSerialization['minimumNextBidCents'] as int,
      bidCount: jsonSerialization['bidCount'] as int,
      endsAt: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['endsAt']),
      closedAt: jsonSerialization['closedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['closedAt']),
      now: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['now']),
    );
  }

  int auctionId;

  int listingId;

  _i99aqxbt.AuctionStatus status;

  int startingPriceCents;

  int minIncrementCents;

  int? currentBidCents;

  int minimumNextBidCents;

  int bidCount;

  DateTime endsAt;

  DateTime? closedAt;

  DateTime now;

  /// Returns a shallow copy of this [AuctionEvent]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AuctionEvent copyWith({
    int? auctionId,
    int? listingId,
    _i99aqxbt.AuctionStatus? status,
    int? startingPriceCents,
    int? minIncrementCents,
    int? currentBidCents,
    int? minimumNextBidCents,
    int? bidCount,
    DateTime? endsAt,
    DateTime? closedAt = const _isc.$UndefinedDateTime(),
    DateTime? now,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AuctionEvent',
      'auctionId': auctionId,
      'listingId': listingId,
      'status': status.toJson(),
      'startingPriceCents': startingPriceCents,
      'minIncrementCents': minIncrementCents,
      if (currentBidCents != null) 'currentBidCents': currentBidCents,
      'minimumNextBidCents': minimumNextBidCents,
      'bidCount': bidCount,
      'endsAt': endsAt.toJson(),
      if (closedAt != null) 'closedAt': closedAt?.toJson(),
      'now': now.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AuctionEvent',
      'auctionId': auctionId,
      'listingId': listingId,
      'status': status.toJson(),
      'startingPriceCents': startingPriceCents,
      'minIncrementCents': minIncrementCents,
      if (currentBidCents != null) 'currentBidCents': currentBidCents,
      'minimumNextBidCents': minimumNextBidCents,
      'bidCount': bidCount,
      'endsAt': endsAt.toJson(),
      if (closedAt != null) 'closedAt': closedAt?.toJson(),
      'now': now.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AuctionEventImpl extends AuctionEvent {
  _AuctionEventImpl({
    required int auctionId,
    required int listingId,
    required _i99aqxbt.AuctionStatus status,
    required int startingPriceCents,
    required int minIncrementCents,
    int? currentBidCents,
    required int minimumNextBidCents,
    required int bidCount,
    required DateTime endsAt,
    DateTime? closedAt,
    required DateTime now,
  }) : super._(
         auctionId: auctionId,
         listingId: listingId,
         status: status,
         startingPriceCents: startingPriceCents,
         minIncrementCents: minIncrementCents,
         currentBidCents: currentBidCents,
         minimumNextBidCents: minimumNextBidCents,
         bidCount: bidCount,
         endsAt: endsAt,
         closedAt: closedAt,
         now: now,
       );

  /// Returns a shallow copy of this [AuctionEvent]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AuctionEvent copyWith({
    int? auctionId,
    int? listingId,
    _i99aqxbt.AuctionStatus? status,
    int? startingPriceCents,
    int? minIncrementCents,
    Object? currentBidCents = _Undefined,
    int? minimumNextBidCents,
    int? bidCount,
    DateTime? endsAt,
    DateTime? closedAt = const _isc.$UndefinedDateTime(),
    DateTime? now,
  }) {
    return AuctionEvent(
      auctionId: auctionId ?? this.auctionId,
      listingId: listingId ?? this.listingId,
      status: status ?? this.status,
      startingPriceCents: startingPriceCents ?? this.startingPriceCents,
      minIncrementCents: minIncrementCents ?? this.minIncrementCents,
      currentBidCents: currentBidCents is int?
          ? currentBidCents
          : this.currentBidCents,
      minimumNextBidCents: minimumNextBidCents ?? this.minimumNextBidCents,
      bidCount: bidCount ?? this.bidCount,
      endsAt: endsAt ?? this.endsAt,
      closedAt: closedAt is _isc.UndefinedSentinel ? this.closedAt : closedAt,
      now: now ?? this.now,
    );
  }
}
