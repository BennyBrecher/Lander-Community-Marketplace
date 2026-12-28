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
import '../admin/admin_major_row.dart' as _irgy8gyx;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class AdminMajorsResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  AdminMajorsResult._({
    required this.outcome,
    required this.majors,
  });

  factory AdminMajorsResult({
    required _iwtswu9h.Outcome outcome,
    required List<_irgy8gyx.AdminMajorRow> majors,
  }) = _AdminMajorsResultImpl;

  factory AdminMajorsResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminMajorsResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      majors: _iayh4srm.Protocol().deserialize<List<_irgy8gyx.AdminMajorRow>>(
        jsonSerialization['majors'],
      ),
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_irgy8gyx.AdminMajorRow> majors;

  /// Returns a shallow copy of this [AdminMajorsResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AdminMajorsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_irgy8gyx.AdminMajorRow>? majors,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminMajorsResult',
      'outcome': outcome.toJson(),
      'majors': majors.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminMajorsResult',
      'outcome': outcome.toJsonForProtocol(),
      'majors': majors.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _AdminMajorsResultImpl extends AdminMajorsResult {
  _AdminMajorsResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_irgy8gyx.AdminMajorRow> majors,
  }) : super._(
         outcome: outcome,
         majors: majors,
       );

  /// Returns a shallow copy of this [AdminMajorsResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AdminMajorsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_irgy8gyx.AdminMajorRow>? majors,
  }) {
    return AdminMajorsResult(
      outcome: outcome ?? this.outcome.copyWith(),
      majors: majors ?? this.majors.map((e0) => e0.copyWith()).toList(),
    );
  }
}
