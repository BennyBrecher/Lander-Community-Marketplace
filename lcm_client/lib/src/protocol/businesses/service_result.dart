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
import '../businesses/service_detail.dart' as _ie02xyjn;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class ServiceResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ServiceResult._({
    required this.outcome,
    this.service,
    this.spotlightMinRatings,
  });

  factory ServiceResult({
    required _iwtswu9h.Outcome outcome,
    _ie02xyjn.ServiceDetail? service,
    int? spotlightMinRatings,
  }) = _ServiceResultImpl;

  factory ServiceResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return ServiceResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      service: jsonSerialization['service'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_ie02xyjn.ServiceDetail>(
              jsonSerialization['service'],
            ),
      spotlightMinRatings: jsonSerialization['spotlightMinRatings'] as int?,
    );
  }

  _iwtswu9h.Outcome outcome;

  _ie02xyjn.ServiceDetail? service;

  int? spotlightMinRatings;

  /// Returns a shallow copy of this [ServiceResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ServiceResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ie02xyjn.ServiceDetail? service = const _UndefinedServiceResult$service(),
    int? spotlightMinRatings,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ServiceResult',
      'outcome': outcome.toJson(),
      if (service != null) 'service': service?.toJson(),
      if (spotlightMinRatings != null)
        'spotlightMinRatings': spotlightMinRatings,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ServiceResult',
      'outcome': outcome.toJsonForProtocol(),
      if (service != null) 'service': service?.toJsonForProtocol(),
      if (spotlightMinRatings != null)
        'spotlightMinRatings': spotlightMinRatings,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedServiceResult$service extends _isc.UndefinedSentinel
    implements _ie02xyjn.ServiceDetail {
  const _UndefinedServiceResult$service();
}

class _ServiceResultImpl extends ServiceResult {
  _ServiceResultImpl({
    required _iwtswu9h.Outcome outcome,
    _ie02xyjn.ServiceDetail? service,
    int? spotlightMinRatings,
  }) : super._(
         outcome: outcome,
         service: service,
         spotlightMinRatings: spotlightMinRatings,
       );

  /// Returns a shallow copy of this [ServiceResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ServiceResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ie02xyjn.ServiceDetail? service = const _UndefinedServiceResult$service(),
    Object? spotlightMinRatings = _Undefined,
  }) {
    return ServiceResult(
      outcome: outcome ?? this.outcome.copyWith(),
      service: service is _isc.UndefinedSentinel
          ? this.service?.copyWith()
          : service,
      spotlightMinRatings: spotlightMinRatings is int?
          ? spotlightMinRatings
          : this.spotlightMinRatings,
    );
  }
}
