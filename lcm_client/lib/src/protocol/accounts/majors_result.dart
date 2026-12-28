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
import '../accounts/major_view.dart' as _i385zm9p;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class MajorsResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MajorsResult._({
    required this.outcome,
    required this.majors,
  });

  factory MajorsResult({
    required _iwtswu9h.Outcome outcome,
    required List<_i385zm9p.MajorView> majors,
  }) = _MajorsResultImpl;

  factory MajorsResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return MajorsResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      majors: _iuvmid2z.Protocol().deserialize<List<_i385zm9p.MajorView>>(
        jsonSerialization['majors'],
      ),
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_i385zm9p.MajorView> majors;

  /// Returns a shallow copy of this [MajorsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MajorsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_i385zm9p.MajorView>? majors,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MajorsResult',
      'outcome': outcome.toJson(),
      'majors': majors.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MajorsResult',
      'outcome': outcome.toJsonForProtocol(),
      'majors': majors.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _MajorsResultImpl extends MajorsResult {
  _MajorsResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_i385zm9p.MajorView> majors,
  }) : super._(
         outcome: outcome,
         majors: majors,
       );

  /// Returns a shallow copy of this [MajorsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MajorsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_i385zm9p.MajorView>? majors,
  }) {
    return MajorsResult(
      outcome: outcome ?? this.outcome.copyWith(),
      majors: majors ?? this.majors.map((e0) => e0.copyWith()).toList(),
    );
  }
}
