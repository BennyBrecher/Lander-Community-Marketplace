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
import '../admin/admin_service_row.dart' as _iq8a8gjt;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class AdminServicesResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AdminServicesResult._({
    required this.outcome,
    required this.services,
    int? total,
  }) : total = total ?? 0;

  factory AdminServicesResult({
    required _iwtswu9h.Outcome outcome,
    required List<_iq8a8gjt.AdminServiceRow> services,
    int? total,
  }) = _AdminServicesResultImpl;

  factory AdminServicesResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminServicesResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      services: _iuvmid2z.Protocol()
          .deserialize<List<_iq8a8gjt.AdminServiceRow>>(
            jsonSerialization['services'],
          ),
      total: jsonSerialization['total'] as int?,
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_iq8a8gjt.AdminServiceRow> services;

  int total;

  /// Returns a shallow copy of this [AdminServicesResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AdminServicesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_iq8a8gjt.AdminServiceRow>? services,
    int? total,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminServicesResult',
      'outcome': outcome.toJson(),
      'services': services.toJson(valueToJson: (v) => v.toJson()),
      'total': total,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminServicesResult',
      'outcome': outcome.toJsonForProtocol(),
      'services': services.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'total': total,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AdminServicesResultImpl extends AdminServicesResult {
  _AdminServicesResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_iq8a8gjt.AdminServiceRow> services,
    int? total,
  }) : super._(
         outcome: outcome,
         services: services,
         total: total,
       );

  /// Returns a shallow copy of this [AdminServicesResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AdminServicesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_iq8a8gjt.AdminServiceRow>? services,
    int? total,
  }) {
    return AdminServicesResult(
      outcome: outcome ?? this.outcome.copyWith(),
      services: services ?? this.services.map((e0) => e0.copyWith()).toList(),
      total: total ?? this.total,
    );
  }
}
