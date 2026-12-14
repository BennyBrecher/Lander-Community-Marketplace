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
import 'package:lcm_server/src/generated/protocol.dart' as _iayh4srm;
import 'package:serverpod/serverpod.dart' as _is;
import '../admin/admin_request_row.dart' as _iw57ozos;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class AdminRequestsResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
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
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      requests: _iayh4srm.Protocol()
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
  @_is.useResult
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
    return _is.SerializationManager.encode(this);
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
  @_is.useResult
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
