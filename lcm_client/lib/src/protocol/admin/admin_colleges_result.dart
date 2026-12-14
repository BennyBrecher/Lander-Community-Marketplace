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
import '../admin/admin_college_row.dart' as _itohr7k2;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class AdminCollegesResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AdminCollegesResult._({
    required this.outcome,
    required this.colleges,
  });

  factory AdminCollegesResult({
    required _iwtswu9h.Outcome outcome,
    required List<_itohr7k2.AdminCollegeRow> colleges,
  }) = _AdminCollegesResultImpl;

  factory AdminCollegesResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminCollegesResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      colleges: _iuvmid2z.Protocol()
          .deserialize<List<_itohr7k2.AdminCollegeRow>>(
            jsonSerialization['colleges'],
          ),
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_itohr7k2.AdminCollegeRow> colleges;

  /// Returns a shallow copy of this [AdminCollegesResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AdminCollegesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_itohr7k2.AdminCollegeRow>? colleges,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminCollegesResult',
      'outcome': outcome.toJson(),
      'colleges': colleges.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminCollegesResult',
      'outcome': outcome.toJsonForProtocol(),
      'colleges': colleges.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AdminCollegesResultImpl extends AdminCollegesResult {
  _AdminCollegesResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_itohr7k2.AdminCollegeRow> colleges,
  }) : super._(
         outcome: outcome,
         colleges: colleges,
       );

  /// Returns a shallow copy of this [AdminCollegesResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AdminCollegesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_itohr7k2.AdminCollegeRow>? colleges,
  }) {
    return AdminCollegesResult(
      outcome: outcome ?? this.outcome.copyWith(),
      colleges: colleges ?? this.colleges.map((e0) => e0.copyWith()).toList(),
    );
  }
}
