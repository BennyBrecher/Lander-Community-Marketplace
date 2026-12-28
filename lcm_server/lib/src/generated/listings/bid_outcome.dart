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
import '../listings/auction_view.dart' as _iiwmf1ea;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class BidOutcome
    implements _is.SerializableModel, _is.ProtocolSerialization {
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
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      auction: jsonSerialization['auction'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_iiwmf1ea.AuctionView>(
              jsonSerialization['auction'],
            ),
      now: _is.DateTimeJsonExtension.fromJson(jsonSerialization['now']),
      bidId: jsonSerialization['bidId'] as int?,
    );
  }

  _iwtswu9h.Outcome outcome;

  _iiwmf1ea.AuctionView? auction;

  DateTime now;

  int? bidId;

  /// Returns a shallow copy of this [BidOutcome]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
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
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedBidOutcome$auction extends _is.UndefinedSentinel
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
  @_is.useResult
  @override
  BidOutcome copyWith({
    _iwtswu9h.Outcome? outcome,
    _iiwmf1ea.AuctionView? auction = const _UndefinedBidOutcome$auction(),
    DateTime? now,
    Object? bidId = _Undefined,
  }) {
    return BidOutcome(
      outcome: outcome ?? this.outcome.copyWith(),
      auction: auction is _is.UndefinedSentinel
          ? this.auction?.copyWith()
          : auction,
      now: now ?? this.now,
      bidId: bidId is int? ? bidId : this.bidId,
    );
  }
}
