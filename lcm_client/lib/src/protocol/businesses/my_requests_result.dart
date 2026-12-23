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
import '../businesses/request_card.dart' as _i1t32y8m;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class MyRequestsResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MyRequestsResult._({
    required this.outcome,
    required this.items,
  });

  factory MyRequestsResult({
    required _iwtswu9h.Outcome outcome,
    required List<_i1t32y8m.RequestCard> items,
  }) = _MyRequestsResultImpl;

  factory MyRequestsResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return MyRequestsResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      items: _iuvmid2z.Protocol().deserialize<List<_i1t32y8m.RequestCard>>(
        jsonSerialization['items'],
      ),
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_i1t32y8m.RequestCard> items;

  /// Returns a shallow copy of this [MyRequestsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MyRequestsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_i1t32y8m.RequestCard>? items,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MyRequestsResult',
      'outcome': outcome.toJson(),
      'items': items.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MyRequestsResult',
      'outcome': outcome.toJsonForProtocol(),
      'items': items.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _MyRequestsResultImpl extends MyRequestsResult {
  _MyRequestsResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_i1t32y8m.RequestCard> items,
  }) : super._(
         outcome: outcome,
         items: items,
       );

  /// Returns a shallow copy of this [MyRequestsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MyRequestsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_i1t32y8m.RequestCard>? items,
  }) {
    return MyRequestsResult(
      outcome: outcome ?? this.outcome.copyWith(),
      items: items ?? this.items.map((e0) => e0.copyWith()).toList(),
    );
  }
}
