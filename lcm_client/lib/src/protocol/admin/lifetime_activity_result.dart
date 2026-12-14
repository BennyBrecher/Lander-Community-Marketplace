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
import '../admin/lifetime_activity.dart' as _iysmqzzn;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class LifetimeActivityResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  LifetimeActivityResult._({
    required this.outcome,
    this.activity,
  });

  factory LifetimeActivityResult({
    required _iwtswu9h.Outcome outcome,
    _iysmqzzn.LifetimeActivity? activity,
  }) = _LifetimeActivityResultImpl;

  factory LifetimeActivityResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return LifetimeActivityResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      activity: jsonSerialization['activity'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_iysmqzzn.LifetimeActivity>(
              jsonSerialization['activity'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _iysmqzzn.LifetimeActivity? activity;

  /// Returns a shallow copy of this [LifetimeActivityResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LifetimeActivityResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _iysmqzzn.LifetimeActivity? activity =
        const _UndefinedLifetimeActivityResult$activity(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LifetimeActivityResult',
      'outcome': outcome.toJson(),
      if (activity != null) 'activity': activity?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LifetimeActivityResult',
      'outcome': outcome.toJsonForProtocol(),
      if (activity != null) 'activity': activity?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _UndefinedLifetimeActivityResult$activity extends _isc.UndefinedSentinel
    implements _iysmqzzn.LifetimeActivity {
  const _UndefinedLifetimeActivityResult$activity();
}

class _LifetimeActivityResultImpl extends LifetimeActivityResult {
  _LifetimeActivityResultImpl({
    required _iwtswu9h.Outcome outcome,
    _iysmqzzn.LifetimeActivity? activity,
  }) : super._(
         outcome: outcome,
         activity: activity,
       );

  /// Returns a shallow copy of this [LifetimeActivityResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LifetimeActivityResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _iysmqzzn.LifetimeActivity? activity =
        const _UndefinedLifetimeActivityResult$activity(),
  }) {
    return LifetimeActivityResult(
      outcome: outcome ?? this.outcome.copyWith(),
      activity: activity is _isc.UndefinedSentinel
          ? this.activity?.copyWith()
          : activity,
    );
  }
}
