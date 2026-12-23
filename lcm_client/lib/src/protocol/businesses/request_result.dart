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
import '../businesses/request_detail.dart' as _im20ir48;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class RequestResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RequestResult._({
    required this.outcome,
    this.request,
  });

  factory RequestResult({
    required _iwtswu9h.Outcome outcome,
    _im20ir48.RequestDetail? request,
  }) = _RequestResultImpl;

  factory RequestResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return RequestResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      request: jsonSerialization['request'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_im20ir48.RequestDetail>(
              jsonSerialization['request'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _im20ir48.RequestDetail? request;

  /// Returns a shallow copy of this [RequestResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RequestResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _im20ir48.RequestDetail? request = const _UndefinedRequestResult$request(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RequestResult',
      'outcome': outcome.toJson(),
      if (request != null) 'request': request?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RequestResult',
      'outcome': outcome.toJsonForProtocol(),
      if (request != null) 'request': request?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _UndefinedRequestResult$request extends _isc.UndefinedSentinel
    implements _im20ir48.RequestDetail {
  const _UndefinedRequestResult$request();
}

class _RequestResultImpl extends RequestResult {
  _RequestResultImpl({
    required _iwtswu9h.Outcome outcome,
    _im20ir48.RequestDetail? request,
  }) : super._(
         outcome: outcome,
         request: request,
       );

  /// Returns a shallow copy of this [RequestResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RequestResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _im20ir48.RequestDetail? request = const _UndefinedRequestResult$request(),
  }) {
    return RequestResult(
      outcome: outcome ?? this.outcome.copyWith(),
      request: request is _isc.UndefinedSentinel
          ? this.request?.copyWith()
          : request,
    );
  }
}
