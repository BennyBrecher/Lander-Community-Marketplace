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
import '../admin/admin_student_row.dart' as _ivpfraac;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class AdminStudentsResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AdminStudentsResult._({
    required this.outcome,
    required this.students,
    int? total,
  }) : total = total ?? 0;

  factory AdminStudentsResult({
    required _iwtswu9h.Outcome outcome,
    required List<_ivpfraac.AdminStudentRow> students,
    int? total,
  }) = _AdminStudentsResultImpl;

  factory AdminStudentsResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminStudentsResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      students: _iuvmid2z.Protocol()
          .deserialize<List<_ivpfraac.AdminStudentRow>>(
            jsonSerialization['students'],
          ),
      total: jsonSerialization['total'] as int?,
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_ivpfraac.AdminStudentRow> students;

  int total;

  /// Returns a shallow copy of this [AdminStudentsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AdminStudentsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ivpfraac.AdminStudentRow>? students,
    int? total,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminStudentsResult',
      'outcome': outcome.toJson(),
      'students': students.toJson(valueToJson: (v) => v.toJson()),
      'total': total,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminStudentsResult',
      'outcome': outcome.toJsonForProtocol(),
      'students': students.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'total': total,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AdminStudentsResultImpl extends AdminStudentsResult {
  _AdminStudentsResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_ivpfraac.AdminStudentRow> students,
    int? total,
  }) : super._(
         outcome: outcome,
         students: students,
         total: total,
       );

  /// Returns a shallow copy of this [AdminStudentsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AdminStudentsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ivpfraac.AdminStudentRow>? students,
    int? total,
  }) {
    return AdminStudentsResult(
      outcome: outcome ?? this.outcome.copyWith(),
      students: students ?? this.students.map((e0) => e0.copyWith()).toList(),
      total: total ?? this.total,
    );
  }
}
