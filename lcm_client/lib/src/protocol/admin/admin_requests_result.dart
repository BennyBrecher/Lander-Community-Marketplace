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
import '../admin/admin_request_row.dart' as _iw57ozos;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class AdminRequestsResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AdminRequestsResult._({
    required this.outcome,
    required this.requests,
    int? total,
  }) : total = total ?? 0;

  factory AdminRequestsResult({
    required _iwtswu9h.Outcome outcome,
    required List<_iw57ozos.AdminRequestRow> requests,
    int? total,
  }) = _AdminRequestsResultImpl;

  factory AdminRequestsResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminRequestsResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      requests: _iuvmid2z.Protocol()
          .deserialize<List<_iw57ozos.AdminRequestRow>>(
            jsonSerialization['requests'],
          ),
      total: jsonSerialization['total'] as int?,
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_iw57ozos.AdminRequestRow> requests;

  int total;

  /// Returns a shallow copy of this [AdminRequestsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AdminRequestsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_iw57ozos.AdminRequestRow>? requests,
    int? total,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminRequestsResult',
      'outcome': outcome.toJson(),
      'requests': requests.toJson(valueToJson: (v) => v.toJson()),
      'total': total,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminRequestsResult',
      'outcome': outcome.toJsonForProtocol(),
      'requests': requests.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'total': total,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AdminRequestsResultImpl extends AdminRequestsResult {
  _AdminRequestsResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_iw57ozos.AdminRequestRow> requests,
    int? total,
  }) : super._(
         outcome: outcome,
         requests: requests,
         total: total,
       );

  /// Returns a shallow copy of this [AdminRequestsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AdminRequestsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_iw57ozos.AdminRequestRow>? requests,
    int? total,
  }) {
    return AdminRequestsResult(
      outcome: outcome ?? this.outcome.copyWith(),
      requests: requests ?? this.requests.map((e0) => e0.copyWith()).toList(),
      total: total ?? this.total,
    );
  }
}
