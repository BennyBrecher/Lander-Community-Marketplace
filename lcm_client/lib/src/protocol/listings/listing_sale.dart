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
import '../listings/listing_sale_outcome.dart' as _i364aauf;

abstract class ListingSale
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ListingSale._({
    required this.listingId,
    this.outcome,
    this.buyerId,
    this.buyerUsername,
    this.markedAt,
    required this.locked,
  });

  factory ListingSale({
    required int listingId,
    _i364aauf.ListingSaleOutcome? outcome,
    int? buyerId,
    String? buyerUsername,
    DateTime? markedAt,
    required bool locked,
  }) = _ListingSaleImpl;

  factory ListingSale.fromJson(Map<String, dynamic> jsonSerialization) {
    return ListingSale(
      listingId: jsonSerialization['listingId'] as int,
      outcome: jsonSerialization['outcome'] == null
          ? null
          : _i364aauf.ListingSaleOutcome.fromJson(
              (jsonSerialization['outcome'] as String),
            ),
      buyerId: jsonSerialization['buyerId'] as int?,
      buyerUsername: jsonSerialization['buyerUsername'] as String?,
      markedAt: jsonSerialization['markedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['markedAt']),
      locked: _isc.BoolJsonExtension.fromJson(jsonSerialization['locked']),
    );
  }

  int listingId;

  _i364aauf.ListingSaleOutcome? outcome;

  int? buyerId;

  String? buyerUsername;

  DateTime? markedAt;

  bool locked;

  /// Returns a shallow copy of this [ListingSale]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ListingSale copyWith({
    int? listingId,
    _i364aauf.ListingSaleOutcome? outcome,
    int? buyerId,
    String? buyerUsername,
    DateTime? markedAt = const _isc.$UndefinedDateTime(),
    bool? locked,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ListingSale',
      'listingId': listingId,
      if (outcome != null) 'outcome': outcome?.toJson(),
      if (buyerId != null) 'buyerId': buyerId,
      if (buyerUsername != null) 'buyerUsername': buyerUsername,
      if (markedAt != null) 'markedAt': markedAt?.toJson(),
      'locked': locked,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ListingSale',
      'listingId': listingId,
      if (outcome != null) 'outcome': outcome?.toJson(),
      if (buyerId != null) 'buyerId': buyerId,
      if (buyerUsername != null) 'buyerUsername': buyerUsername,
      if (markedAt != null) 'markedAt': markedAt?.toJson(),
      'locked': locked,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ListingSaleImpl extends ListingSale {
  _ListingSaleImpl({
    required int listingId,
    _i364aauf.ListingSaleOutcome? outcome,
    int? buyerId,
    String? buyerUsername,
    DateTime? markedAt,
    required bool locked,
  }) : super._(
         listingId: listingId,
         outcome: outcome,
         buyerId: buyerId,
         buyerUsername: buyerUsername,
         markedAt: markedAt,
         locked: locked,
       );

  /// Returns a shallow copy of this [ListingSale]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ListingSale copyWith({
    int? listingId,
    Object? outcome = _Undefined,
    Object? buyerId = _Undefined,
    Object? buyerUsername = _Undefined,
    DateTime? markedAt = const _isc.$UndefinedDateTime(),
    bool? locked,
  }) {
    return ListingSale(
      listingId: listingId ?? this.listingId,
      outcome: outcome is _i364aauf.ListingSaleOutcome?
          ? outcome
          : this.outcome,
      buyerId: buyerId is int? ? buyerId : this.buyerId,
      buyerUsername: buyerUsername is String?
          ? buyerUsername
          : this.buyerUsername,
      markedAt: markedAt is _isc.UndefinedSentinel ? this.markedAt : markedAt,
      locked: locked ?? this.locked,
    );
  }
}
