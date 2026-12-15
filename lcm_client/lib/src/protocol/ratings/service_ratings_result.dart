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
import '../ratings/service_ratings.dart' as _i3fti8ft;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class ServiceRatingsResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ServiceRatingsResult._({
    required this.outcome,
    this.ratings,
  });

  factory ServiceRatingsResult({
    required _iwtswu9h.Outcome outcome,
    _i3fti8ft.ServiceRatings? ratings,
  }) = _ServiceRatingsResultImpl;

  factory ServiceRatingsResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return ServiceRatingsResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      ratings: jsonSerialization['ratings'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_i3fti8ft.ServiceRatings>(
              jsonSerialization['ratings'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _i3fti8ft.ServiceRatings? ratings;

  /// Returns a shallow copy of this [ServiceRatingsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ServiceRatingsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _i3fti8ft.ServiceRatings? ratings =
        const _UndefinedServiceRatingsResult$ratings(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ServiceRatingsResult',
      'outcome': outcome.toJson(),
      if (ratings != null) 'ratings': ratings?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ServiceRatingsResult',
      'outcome': outcome.toJsonForProtocol(),
      if (ratings != null) 'ratings': ratings?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _UndefinedServiceRatingsResult$ratings extends _isc.UndefinedSentinel
    implements _i3fti8ft.ServiceRatings {
  const _UndefinedServiceRatingsResult$ratings();
}

class _ServiceRatingsResultImpl extends ServiceRatingsResult {
  _ServiceRatingsResultImpl({
    required _iwtswu9h.Outcome outcome,
    _i3fti8ft.ServiceRatings? ratings,
  }) : super._(
         outcome: outcome,
         ratings: ratings,
       );

  /// Returns a shallow copy of this [ServiceRatingsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ServiceRatingsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _i3fti8ft.ServiceRatings? ratings =
        const _UndefinedServiceRatingsResult$ratings(),
  }) {
    return ServiceRatingsResult(
      outcome: outcome ?? this.outcome.copyWith(),
      ratings: ratings is _isc.UndefinedSentinel
          ? this.ratings?.copyWith()
          : ratings,
    );
  }
}
