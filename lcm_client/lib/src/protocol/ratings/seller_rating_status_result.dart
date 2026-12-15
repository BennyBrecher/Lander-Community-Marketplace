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
import '../ratings/seller_rating_status.dart' as _i0w3zruo;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class SellerRatingStatusResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SellerRatingStatusResult._({
    required this.outcome,
    this.status,
  });

  factory SellerRatingStatusResult({
    required _iwtswu9h.Outcome outcome,
    _i0w3zruo.SellerRatingStatus? status,
  }) = _SellerRatingStatusResultImpl;

  factory SellerRatingStatusResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return SellerRatingStatusResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      status: jsonSerialization['status'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_i0w3zruo.SellerRatingStatus>(
              jsonSerialization['status'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _i0w3zruo.SellerRatingStatus? status;

  /// Returns a shallow copy of this [SellerRatingStatusResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SellerRatingStatusResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _i0w3zruo.SellerRatingStatus? status =
        const _UndefinedSellerRatingStatusResult$status(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SellerRatingStatusResult',
      'outcome': outcome.toJson(),
      if (status != null) 'status': status?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SellerRatingStatusResult',
      'outcome': outcome.toJsonForProtocol(),
      if (status != null) 'status': status?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _UndefinedSellerRatingStatusResult$status extends _isc.UndefinedSentinel
    implements _i0w3zruo.SellerRatingStatus {
  const _UndefinedSellerRatingStatusResult$status();
}

class _SellerRatingStatusResultImpl extends SellerRatingStatusResult {
  _SellerRatingStatusResultImpl({
    required _iwtswu9h.Outcome outcome,
    _i0w3zruo.SellerRatingStatus? status,
  }) : super._(
         outcome: outcome,
         status: status,
       );

  /// Returns a shallow copy of this [SellerRatingStatusResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SellerRatingStatusResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _i0w3zruo.SellerRatingStatus? status =
        const _UndefinedSellerRatingStatusResult$status(),
  }) {
    return SellerRatingStatusResult(
      outcome: outcome ?? this.outcome.copyWith(),
      status: status is _isc.UndefinedSentinel
          ? this.status?.copyWith()
          : status,
    );
  }
}
