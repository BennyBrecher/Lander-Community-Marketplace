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
import '../businesses/answer_target_kind.dart' as _iu8fvgcj;
import '../businesses/service_card.dart' as _ibvzqxhp;
import '../listings/listing_card.dart' as _ixp6yiou;

abstract class AnswerEntry
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AnswerEntry._({
    required this.kind,
    this.listing,
    this.service,
    required this.score,
    this.closeness,
  });

  factory AnswerEntry({
    required _iu8fvgcj.AnswerTargetKind kind,
    _ixp6yiou.ListingCard? listing,
    _ibvzqxhp.ServiceCard? service,
    required int score,
    double? closeness,
  }) = _AnswerEntryImpl;

  factory AnswerEntry.fromJson(Map<String, dynamic> jsonSerialization) {
    return AnswerEntry(
      kind: _iu8fvgcj.AnswerTargetKind.fromJson(
        (jsonSerialization['kind'] as String),
      ),
      listing: jsonSerialization['listing'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_ixp6yiou.ListingCard>(
              jsonSerialization['listing'],
            ),
      service: jsonSerialization['service'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_ibvzqxhp.ServiceCard>(
              jsonSerialization['service'],
            ),
      score: jsonSerialization['score'] as int,
      closeness: (jsonSerialization['closeness'] as num?)?.toDouble(),
    );
  }

  _iu8fvgcj.AnswerTargetKind kind;

  _ixp6yiou.ListingCard? listing;

  _ibvzqxhp.ServiceCard? service;

  int score;

  double? closeness;

  /// Returns a shallow copy of this [AnswerEntry]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AnswerEntry copyWith({
    _iu8fvgcj.AnswerTargetKind? kind,
    _ixp6yiou.ListingCard? listing = const _UndefinedAnswerEntry$listing(),
    _ibvzqxhp.ServiceCard? service = const _UndefinedAnswerEntry$service(),
    int? score,
    double? closeness,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AnswerEntry',
      'kind': kind.toJson(),
      if (listing != null) 'listing': listing?.toJson(),
      if (service != null) 'service': service?.toJson(),
      'score': score,
      if (closeness != null) 'closeness': closeness,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AnswerEntry',
      'kind': kind.toJson(),
      if (listing != null) 'listing': listing?.toJsonForProtocol(),
      if (service != null) 'service': service?.toJsonForProtocol(),
      'score': score,
      if (closeness != null) 'closeness': closeness,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedAnswerEntry$listing extends _isc.UndefinedSentinel
    implements _ixp6yiou.ListingCard {
  const _UndefinedAnswerEntry$listing();
}

class _UndefinedAnswerEntry$service extends _isc.UndefinedSentinel
    implements _ibvzqxhp.ServiceCard {
  const _UndefinedAnswerEntry$service();
}

class _AnswerEntryImpl extends AnswerEntry {
  _AnswerEntryImpl({
    required _iu8fvgcj.AnswerTargetKind kind,
    _ixp6yiou.ListingCard? listing,
    _ibvzqxhp.ServiceCard? service,
    required int score,
    double? closeness,
  }) : super._(
         kind: kind,
         listing: listing,
         service: service,
         score: score,
         closeness: closeness,
       );

  /// Returns a shallow copy of this [AnswerEntry]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AnswerEntry copyWith({
    _iu8fvgcj.AnswerTargetKind? kind,
    _ixp6yiou.ListingCard? listing = const _UndefinedAnswerEntry$listing(),
    _ibvzqxhp.ServiceCard? service = const _UndefinedAnswerEntry$service(),
    int? score,
    Object? closeness = _Undefined,
  }) {
    return AnswerEntry(
      kind: kind ?? this.kind,
      listing: listing is _isc.UndefinedSentinel
          ? this.listing?.copyWith()
          : listing,
      service: service is _isc.UndefinedSentinel
          ? this.service?.copyWith()
          : service,
      score: score ?? this.score,
      closeness: closeness is double? ? closeness : this.closeness,
    );
  }
}
