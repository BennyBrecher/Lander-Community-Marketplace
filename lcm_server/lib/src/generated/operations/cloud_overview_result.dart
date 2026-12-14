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
import '../operations/cloud_overview.dart' as _izurmvnj;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class CloudOverviewResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  CloudOverviewResult._({
    required this.outcome,
    this.overview,
  });

  factory CloudOverviewResult({
    required _iwtswu9h.Outcome outcome,
    _izurmvnj.CloudOverview? overview,
  }) = _CloudOverviewResultImpl;

  factory CloudOverviewResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return CloudOverviewResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      overview: jsonSerialization['overview'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_izurmvnj.CloudOverview>(
              jsonSerialization['overview'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _izurmvnj.CloudOverview? overview;

  /// Returns a shallow copy of this [CloudOverviewResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  CloudOverviewResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _izurmvnj.CloudOverview? overview =
        const _UndefinedCloudOverviewResult$overview(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CloudOverviewResult',
      'outcome': outcome.toJson(),
      if (overview != null) 'overview': overview?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CloudOverviewResult',
      'outcome': outcome.toJsonForProtocol(),
      if (overview != null) 'overview': overview?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _UndefinedCloudOverviewResult$overview extends _is.UndefinedSentinel
    implements _izurmvnj.CloudOverview {
  const _UndefinedCloudOverviewResult$overview();
}

class _CloudOverviewResultImpl extends CloudOverviewResult {
  _CloudOverviewResultImpl({
    required _iwtswu9h.Outcome outcome,
    _izurmvnj.CloudOverview? overview,
  }) : super._(
         outcome: outcome,
         overview: overview,
       );

  /// Returns a shallow copy of this [CloudOverviewResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  CloudOverviewResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _izurmvnj.CloudOverview? overview =
        const _UndefinedCloudOverviewResult$overview(),
  }) {
    return CloudOverviewResult(
      outcome: outcome ?? this.outcome.copyWith(),
      overview: overview is _is.UndefinedSentinel
          ? this.overview?.copyWith()
          : overview,
    );
  }
}
