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
import '../admin/college_summary.dart' as _ik78bfku;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class CollegeSummaryResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  CollegeSummaryResult._({
    required this.outcome,
    this.summary,
  });

  factory CollegeSummaryResult({
    required _iwtswu9h.Outcome outcome,
    _ik78bfku.CollegeSummary? summary,
  }) = _CollegeSummaryResultImpl;

  factory CollegeSummaryResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return CollegeSummaryResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      summary: jsonSerialization['summary'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_ik78bfku.CollegeSummary>(
              jsonSerialization['summary'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _ik78bfku.CollegeSummary? summary;

  /// Returns a shallow copy of this [CollegeSummaryResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  CollegeSummaryResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ik78bfku.CollegeSummary? summary =
        const _UndefinedCollegeSummaryResult$summary(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CollegeSummaryResult',
      'outcome': outcome.toJson(),
      if (summary != null) 'summary': summary?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CollegeSummaryResult',
      'outcome': outcome.toJsonForProtocol(),
      if (summary != null) 'summary': summary?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _UndefinedCollegeSummaryResult$summary extends _is.UndefinedSentinel
    implements _ik78bfku.CollegeSummary {
  const _UndefinedCollegeSummaryResult$summary();
}

class _CollegeSummaryResultImpl extends CollegeSummaryResult {
  _CollegeSummaryResultImpl({
    required _iwtswu9h.Outcome outcome,
    _ik78bfku.CollegeSummary? summary,
  }) : super._(
         outcome: outcome,
         summary: summary,
       );

  /// Returns a shallow copy of this [CollegeSummaryResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  CollegeSummaryResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ik78bfku.CollegeSummary? summary =
        const _UndefinedCollegeSummaryResult$summary(),
  }) {
    return CollegeSummaryResult(
      outcome: outcome ?? this.outcome.copyWith(),
      summary: summary is _is.UndefinedSentinel
          ? this.summary?.copyWith()
          : summary,
    );
  }
}
