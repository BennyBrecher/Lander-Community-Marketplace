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
import '../matching/matching_status.dart' as _ihwazr7k;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class MatchingStatusResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MatchingStatusResult._({
    required this.outcome,
    this.status,
  });

  factory MatchingStatusResult({
    required _iwtswu9h.Outcome outcome,
    _ihwazr7k.MatchingStatus? status,
  }) = _MatchingStatusResultImpl;

  factory MatchingStatusResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return MatchingStatusResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      status: jsonSerialization['status'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_ihwazr7k.MatchingStatus>(
              jsonSerialization['status'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _ihwazr7k.MatchingStatus? status;

  /// Returns a shallow copy of this [MatchingStatusResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MatchingStatusResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ihwazr7k.MatchingStatus? status =
        const _UndefinedMatchingStatusResult$status(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MatchingStatusResult',
      'outcome': outcome.toJson(),
      if (status != null) 'status': status?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MatchingStatusResult',
      'outcome': outcome.toJsonForProtocol(),
      if (status != null) 'status': status?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _UndefinedMatchingStatusResult$status extends _isc.UndefinedSentinel
    implements _ihwazr7k.MatchingStatus {
  const _UndefinedMatchingStatusResult$status();
}

class _MatchingStatusResultImpl extends MatchingStatusResult {
  _MatchingStatusResultImpl({
    required _iwtswu9h.Outcome outcome,
    _ihwazr7k.MatchingStatus? status,
  }) : super._(
         outcome: outcome,
         status: status,
       );

  /// Returns a shallow copy of this [MatchingStatusResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MatchingStatusResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ihwazr7k.MatchingStatus? status =
        const _UndefinedMatchingStatusResult$status(),
  }) {
    return MatchingStatusResult(
      outcome: outcome ?? this.outcome.copyWith(),
      status: status is _isc.UndefinedSentinel
          ? this.status?.copyWith()
          : status,
    );
  }
}
