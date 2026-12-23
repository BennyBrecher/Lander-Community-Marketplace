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
import '../matching/matching_fill_report.dart' as _ijjghq1i;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class MatchingFillResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  MatchingFillResult._({
    required this.outcome,
    this.report,
  });

  factory MatchingFillResult({
    required _iwtswu9h.Outcome outcome,
    _ijjghq1i.MatchingFillReport? report,
  }) = _MatchingFillResultImpl;

  factory MatchingFillResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return MatchingFillResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      report: jsonSerialization['report'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_ijjghq1i.MatchingFillReport>(
              jsonSerialization['report'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _ijjghq1i.MatchingFillReport? report;

  /// Returns a shallow copy of this [MatchingFillResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  MatchingFillResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ijjghq1i.MatchingFillReport? report =
        const _UndefinedMatchingFillResult$report(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MatchingFillResult',
      'outcome': outcome.toJson(),
      if (report != null) 'report': report?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MatchingFillResult',
      'outcome': outcome.toJsonForProtocol(),
      if (report != null) 'report': report?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _UndefinedMatchingFillResult$report extends _is.UndefinedSentinel
    implements _ijjghq1i.MatchingFillReport {
  const _UndefinedMatchingFillResult$report();
}

class _MatchingFillResultImpl extends MatchingFillResult {
  _MatchingFillResultImpl({
    required _iwtswu9h.Outcome outcome,
    _ijjghq1i.MatchingFillReport? report,
  }) : super._(
         outcome: outcome,
         report: report,
       );

  /// Returns a shallow copy of this [MatchingFillResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  MatchingFillResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ijjghq1i.MatchingFillReport? report =
        const _UndefinedMatchingFillResult$report(),
  }) {
    return MatchingFillResult(
      outcome: outcome ?? this.outcome.copyWith(),
      report: report is _is.UndefinedSentinel
          ? this.report?.copyWith()
          : report,
    );
  }
}
