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
import '../admin/college_summary.dart' as _ik78bfku;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class CollegeSummaryResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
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
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      summary: jsonSerialization['summary'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_ik78bfku.CollegeSummary>(
              jsonSerialization['summary'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _ik78bfku.CollegeSummary? summary;

  /// Returns a shallow copy of this [CollegeSummaryResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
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
    return _isc.SerializationManager.encode(this);
  }
}

class _UndefinedCollegeSummaryResult$summary extends _isc.UndefinedSentinel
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
  @_isc.useResult
  @override
  CollegeSummaryResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ik78bfku.CollegeSummary? summary =
        const _UndefinedCollegeSummaryResult$summary(),
  }) {
    return CollegeSummaryResult(
      outcome: outcome ?? this.outcome.copyWith(),
      summary: summary is _isc.UndefinedSentinel
          ? this.summary?.copyWith()
          : summary,
    );
  }
}
