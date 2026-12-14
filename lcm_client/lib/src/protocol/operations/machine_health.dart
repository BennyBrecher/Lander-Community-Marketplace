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
import 'package:serverpod_client/serverpod_client.dart' as _isc;

abstract class MachineHealth
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MachineHealth._({
    this.instanceId,
    this.statusCheckFailed,
    this.cpuCreditBalance,
    this.cpuPercent,
  });

  factory MachineHealth({
    String? instanceId,
    bool? statusCheckFailed,
    double? cpuCreditBalance,
    double? cpuPercent,
  }) = _MachineHealthImpl;

  factory MachineHealth.fromJson(Map<String, dynamic> jsonSerialization) {
    return MachineHealth(
      instanceId: jsonSerialization['instanceId'] as String?,
      statusCheckFailed: jsonSerialization['statusCheckFailed'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['statusCheckFailed'],
            ),
      cpuCreditBalance: (jsonSerialization['cpuCreditBalance'] as num?)
          ?.toDouble(),
      cpuPercent: (jsonSerialization['cpuPercent'] as num?)?.toDouble(),
    );
  }

  String? instanceId;

  bool? statusCheckFailed;

  double? cpuCreditBalance;

  double? cpuPercent;

  /// Returns a shallow copy of this [MachineHealth]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MachineHealth copyWith({
    String? instanceId,
    bool? statusCheckFailed,
    double? cpuCreditBalance,
    double? cpuPercent,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MachineHealth',
      if (instanceId != null) 'instanceId': instanceId,
      if (statusCheckFailed != null) 'statusCheckFailed': statusCheckFailed,
      if (cpuCreditBalance != null) 'cpuCreditBalance': cpuCreditBalance,
      if (cpuPercent != null) 'cpuPercent': cpuPercent,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MachineHealth',
      if (instanceId != null) 'instanceId': instanceId,
      if (statusCheckFailed != null) 'statusCheckFailed': statusCheckFailed,
      if (cpuCreditBalance != null) 'cpuCreditBalance': cpuCreditBalance,
      if (cpuPercent != null) 'cpuPercent': cpuPercent,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MachineHealthImpl extends MachineHealth {
  _MachineHealthImpl({
    String? instanceId,
    bool? statusCheckFailed,
    double? cpuCreditBalance,
    double? cpuPercent,
  }) : super._(
         instanceId: instanceId,
         statusCheckFailed: statusCheckFailed,
         cpuCreditBalance: cpuCreditBalance,
         cpuPercent: cpuPercent,
       );

  /// Returns a shallow copy of this [MachineHealth]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MachineHealth copyWith({
    Object? instanceId = _Undefined,
    Object? statusCheckFailed = _Undefined,
    Object? cpuCreditBalance = _Undefined,
    Object? cpuPercent = _Undefined,
  }) {
    return MachineHealth(
      instanceId: instanceId is String? ? instanceId : this.instanceId,
      statusCheckFailed: statusCheckFailed is bool?
          ? statusCheckFailed
          : this.statusCheckFailed,
      cpuCreditBalance: cpuCreditBalance is double?
          ? cpuCreditBalance
          : this.cpuCreditBalance,
      cpuPercent: cpuPercent is double? ? cpuPercent : this.cpuPercent,
    );
  }
}
