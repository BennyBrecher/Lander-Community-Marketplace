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
import '../listings/sale_candidate.dart' as _i4m8zuod;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class SaleCandidatesResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  SaleCandidatesResult._({
    required this.outcome,
    required this.candidates,
    this.unsoldAllowed,
    this.unsoldFrom,
  });

  factory SaleCandidatesResult({
    required _iwtswu9h.Outcome outcome,
    required List<_i4m8zuod.SaleCandidate> candidates,
    bool? unsoldAllowed,
    DateTime? unsoldFrom,
  }) = _SaleCandidatesResultImpl;

  factory SaleCandidatesResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return SaleCandidatesResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      candidates: _iayh4srm.Protocol()
          .deserialize<List<_i4m8zuod.SaleCandidate>>(
            jsonSerialization['candidates'],
          ),
      unsoldAllowed: jsonSerialization['unsoldAllowed'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(jsonSerialization['unsoldAllowed']),
      unsoldFrom: jsonSerialization['unsoldFrom'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['unsoldFrom']),
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_i4m8zuod.SaleCandidate> candidates;

  bool? unsoldAllowed;

  DateTime? unsoldFrom;

  /// Returns a shallow copy of this [SaleCandidatesResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  SaleCandidatesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_i4m8zuod.SaleCandidate>? candidates,
    bool? unsoldAllowed,
    DateTime? unsoldFrom = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SaleCandidatesResult',
      'outcome': outcome.toJson(),
      'candidates': candidates.toJson(valueToJson: (v) => v.toJson()),
      if (unsoldAllowed != null) 'unsoldAllowed': unsoldAllowed,
      if (unsoldFrom != null) 'unsoldFrom': unsoldFrom?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SaleCandidatesResult',
      'outcome': outcome.toJsonForProtocol(),
      'candidates': candidates.toJson(
        valueToJson: (v) => v.toJsonForProtocol(),
      ),
      if (unsoldAllowed != null) 'unsoldAllowed': unsoldAllowed,
      if (unsoldFrom != null) 'unsoldFrom': unsoldFrom?.toJson(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SaleCandidatesResultImpl extends SaleCandidatesResult {
  _SaleCandidatesResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_i4m8zuod.SaleCandidate> candidates,
    bool? unsoldAllowed,
    DateTime? unsoldFrom,
  }) : super._(
         outcome: outcome,
         candidates: candidates,
         unsoldAllowed: unsoldAllowed,
         unsoldFrom: unsoldFrom,
       );

  /// Returns a shallow copy of this [SaleCandidatesResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  SaleCandidatesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_i4m8zuod.SaleCandidate>? candidates,
    Object? unsoldAllowed = _Undefined,
    DateTime? unsoldFrom = const _is.$UndefinedDateTime(),
  }) {
    return SaleCandidatesResult(
      outcome: outcome ?? this.outcome.copyWith(),
      candidates:
          candidates ?? this.candidates.map((e0) => e0.copyWith()).toList(),
      unsoldAllowed: unsoldAllowed is bool?
          ? unsoldAllowed
          : this.unsoldAllowed,
      unsoldFrom: unsoldFrom is _is.UndefinedSentinel
          ? this.unsoldFrom
          : unsoldFrom,
    );
  }
}
