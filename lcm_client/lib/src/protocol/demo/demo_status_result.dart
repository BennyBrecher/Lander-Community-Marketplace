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
import '../demo/demo_status.dart' as _iseanaeb;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class DemoStatusResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DemoStatusResult._({
    required this.outcome,
    this.status,
  });

  factory DemoStatusResult({
    required _iwtswu9h.Outcome outcome,
    _iseanaeb.DemoStatus? status,
  }) = _DemoStatusResultImpl;

  factory DemoStatusResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return DemoStatusResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      status: jsonSerialization['status'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_iseanaeb.DemoStatus>(
              jsonSerialization['status'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _iseanaeb.DemoStatus? status;

  /// Returns a shallow copy of this [DemoStatusResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DemoStatusResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _iseanaeb.DemoStatus? status = const _UndefinedDemoStatusResult$status(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DemoStatusResult',
      'outcome': outcome.toJson(),
      if (status != null) 'status': status?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DemoStatusResult',
      'outcome': outcome.toJsonForProtocol(),
      if (status != null) 'status': status?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _UndefinedDemoStatusResult$status extends _isc.UndefinedSentinel
    implements _iseanaeb.DemoStatus {
  const _UndefinedDemoStatusResult$status();
}

class _DemoStatusResultImpl extends DemoStatusResult {
  _DemoStatusResultImpl({
    required _iwtswu9h.Outcome outcome,
    _iseanaeb.DemoStatus? status,
  }) : super._(
         outcome: outcome,
         status: status,
       );

  /// Returns a shallow copy of this [DemoStatusResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DemoStatusResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _iseanaeb.DemoStatus? status = const _UndefinedDemoStatusResult$status(),
  }) {
    return DemoStatusResult(
      outcome: outcome ?? this.outcome.copyWith(),
      status: status is _isc.UndefinedSentinel
          ? this.status?.copyWith()
          : status,
    );
  }
}
