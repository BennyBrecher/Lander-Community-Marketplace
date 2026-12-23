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
import '../businesses/request_match.dart' as _i4v1cs5u;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class RequestMatchesResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RequestMatchesResult._({
    required this.outcome,
    required this.items,
  });

  factory RequestMatchesResult({
    required _iwtswu9h.Outcome outcome,
    required List<_i4v1cs5u.RequestMatch> items,
  }) = _RequestMatchesResultImpl;

  factory RequestMatchesResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return RequestMatchesResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      items: _iuvmid2z.Protocol().deserialize<List<_i4v1cs5u.RequestMatch>>(
        jsonSerialization['items'],
      ),
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_i4v1cs5u.RequestMatch> items;

  /// Returns a shallow copy of this [RequestMatchesResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RequestMatchesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_i4v1cs5u.RequestMatch>? items,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RequestMatchesResult',
      'outcome': outcome.toJson(),
      'items': items.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RequestMatchesResult',
      'outcome': outcome.toJsonForProtocol(),
      'items': items.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _RequestMatchesResultImpl extends RequestMatchesResult {
  _RequestMatchesResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_i4v1cs5u.RequestMatch> items,
  }) : super._(
         outcome: outcome,
         items: items,
       );

  /// Returns a shallow copy of this [RequestMatchesResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RequestMatchesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_i4v1cs5u.RequestMatch>? items,
  }) {
    return RequestMatchesResult(
      outcome: outcome ?? this.outcome.copyWith(),
      items: items ?? this.items.map((e0) => e0.copyWith()).toList(),
    );
  }
}
