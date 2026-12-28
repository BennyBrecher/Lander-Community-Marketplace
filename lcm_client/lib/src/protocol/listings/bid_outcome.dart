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
import '../shared/outcome.dart' as _iwtswu9h;

abstract class BidOutcome
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  BidOutcome._({
    required this.outcome,
    this.auction,
    required this.now,
    this.bidId,
  });

  factory BidOutcome({
    required _iwtswu9h.Outcome outcome,
    _iiwmf1ea.AuctionView? auction,
    required DateTime now,
    int? bidId,
  }) = _BidOutcomeImpl;

  factory BidOutcome.fromJson(Map<String, dynamic> jsonSerialization) {
    return BidOutcome(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      auction: jsonSerialization['auction'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_iiwmf1ea.AuctionView>(
              jsonSerialization['auction'],
            ),
      now: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['now']),
      bidId: jsonSerialization['bidId'] as int?,
    );
  }

  _iwtswu9h.Outcome outcome;

  _iiwmf1ea.AuctionView? auction;

  DateTime now;

  int? bidId;

  /// Returns a shallow copy of this [BidOutcome]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  BidOutcome copyWith({
    _iwtswu9h.Outcome? outcome,
    _iiwmf1ea.AuctionView? auction = const _UndefinedBidOutcome$auction(),
    DateTime? now,
    int? bidId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'BidOutcome',
      'outcome': outcome.toJson(),
      if (auction != null) 'auction': auction?.toJson(),
      'now': now.toJson(),
      if (bidId != null) 'bidId': bidId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'BidOutcome',
      'outcome': outcome.toJsonForProtocol(),
      if (auction != null) 'auction': auction?.toJsonForProtocol(),
      'now': now.toJson(),
      if (bidId != null) 'bidId': bidId,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedBidOutcome$auction extends _isc.UndefinedSentinel
    implements _iiwmf1ea.AuctionView {
  const _UndefinedBidOutcome$auction();
}

class _BidOutcomeImpl extends BidOutcome {
  _BidOutcomeImpl({
    required _iwtswu9h.Outcome outcome,
    _iiwmf1ea.AuctionView? auction,
    required DateTime now,
    int? bidId,
  }) : super._(
         outcome: outcome,
         auction: auction,
         now: now,
         bidId: bidId,
       );

  /// Returns a shallow copy of this [BidOutcome]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  BidOutcome copyWith({
    _iwtswu9h.Outcome? outcome,
    _iiwmf1ea.AuctionView? auction = const _UndefinedBidOutcome$auction(),
    DateTime? now,
    Object? bidId = _Undefined,
  }) {
    return BidOutcome(
      outcome: outcome ?? this.outcome.copyWith(),
      auction: auction is _isc.UndefinedSentinel
          ? this.auction?.copyWith()
          : auction,
      now: now ?? this.now,
      bidId: bidId is int? ? bidId : this.bidId,
    );
  }
}
