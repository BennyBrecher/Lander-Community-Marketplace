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

abstract class DatabasePower
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DatabasePower._({
    required this.instanceId,
    required this.status,
    this.engineVersion,
    this.instanceClass,
    this.allocatedGb,
    this.freeStorageBytes,
    this.connections,
    this.latestRestorableTime,
    this.backupRetentionDays,
    this.deletionProtection,
  });

  factory DatabasePower({
    required String instanceId,
    required String status,
    String? engineVersion,
    String? instanceClass,
    int? allocatedGb,
    int? freeStorageBytes,
    int? connections,
    DateTime? latestRestorableTime,
    int? backupRetentionDays,
    bool? deletionProtection,
  }) = _DatabasePowerImpl;

  factory DatabasePower.fromJson(Map<String, dynamic> jsonSerialization) {
    return DatabasePower(
      instanceId: jsonSerialization['instanceId'] as String,
      status: jsonSerialization['status'] as String,
      engineVersion: jsonSerialization['engineVersion'] as String?,
      instanceClass: jsonSerialization['instanceClass'] as String?,
      allocatedGb: jsonSerialization['allocatedGb'] as int?,
      freeStorageBytes: jsonSerialization['freeStorageBytes'] as int?,
      connections: jsonSerialization['connections'] as int?,
      latestRestorableTime: jsonSerialization['latestRestorableTime'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['latestRestorableTime'],
            ),
      backupRetentionDays: jsonSerialization['backupRetentionDays'] as int?,
      deletionProtection: jsonSerialization['deletionProtection'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['deletionProtection'],
            ),
    );
  }

  String instanceId;

  String status;

  String? engineVersion;

  String? instanceClass;

  int? allocatedGb;

  int? freeStorageBytes;

  int? connections;

  DateTime? latestRestorableTime;

  int? backupRetentionDays;

  bool? deletionProtection;

  /// Returns a shallow copy of this [DatabasePower]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DatabasePower copyWith({
    String? instanceId,
    String? status,
    String? engineVersion,
    String? instanceClass,
    int? allocatedGb,
    int? freeStorageBytes,
    int? connections,
    DateTime? latestRestorableTime = const _isc.$UndefinedDateTime(),
    int? backupRetentionDays,
    bool? deletionProtection,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DatabasePower',
      'instanceId': instanceId,
      'status': status,
      if (engineVersion != null) 'engineVersion': engineVersion,
      if (instanceClass != null) 'instanceClass': instanceClass,
      if (allocatedGb != null) 'allocatedGb': allocatedGb,
      if (freeStorageBytes != null) 'freeStorageBytes': freeStorageBytes,
      if (connections != null) 'connections': connections,
      if (latestRestorableTime != null)
        'latestRestorableTime': latestRestorableTime?.toJson(),
      if (backupRetentionDays != null)
        'backupRetentionDays': backupRetentionDays,
      if (deletionProtection != null) 'deletionProtection': deletionProtection,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DatabasePower',
      'instanceId': instanceId,
      'status': status,
      if (engineVersion != null) 'engineVersion': engineVersion,
      if (instanceClass != null) 'instanceClass': instanceClass,
      if (allocatedGb != null) 'allocatedGb': allocatedGb,
      if (freeStorageBytes != null) 'freeStorageBytes': freeStorageBytes,
      if (connections != null) 'connections': connections,
      if (latestRestorableTime != null)
        'latestRestorableTime': latestRestorableTime?.toJson(),
      if (backupRetentionDays != null)
        'backupRetentionDays': backupRetentionDays,
      if (deletionProtection != null) 'deletionProtection': deletionProtection,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DatabasePowerImpl extends DatabasePower {
  _DatabasePowerImpl({
    required String instanceId,
    required String status,
    String? engineVersion,
    String? instanceClass,
    int? allocatedGb,
    int? freeStorageBytes,
    int? connections,
    DateTime? latestRestorableTime,
    int? backupRetentionDays,
    bool? deletionProtection,
  }) : super._(
         instanceId: instanceId,
         status: status,
         engineVersion: engineVersion,
         instanceClass: instanceClass,
         allocatedGb: allocatedGb,
         freeStorageBytes: freeStorageBytes,
         connections: connections,
         latestRestorableTime: latestRestorableTime,
         backupRetentionDays: backupRetentionDays,
         deletionProtection: deletionProtection,
       );

  /// Returns a shallow copy of this [DatabasePower]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DatabasePower copyWith({
    String? instanceId,
    String? status,
    Object? engineVersion = _Undefined,
    Object? instanceClass = _Undefined,
    Object? allocatedGb = _Undefined,
    Object? freeStorageBytes = _Undefined,
    Object? connections = _Undefined,
    DateTime? latestRestorableTime = const _isc.$UndefinedDateTime(),
    Object? backupRetentionDays = _Undefined,
    Object? deletionProtection = _Undefined,
  }) {
    return DatabasePower(
      instanceId: instanceId ?? this.instanceId,
      status: status ?? this.status,
      engineVersion: engineVersion is String?
          ? engineVersion
          : this.engineVersion,
      instanceClass: instanceClass is String?
          ? instanceClass
          : this.instanceClass,
      allocatedGb: allocatedGb is int? ? allocatedGb : this.allocatedGb,
      freeStorageBytes: freeStorageBytes is int?
          ? freeStorageBytes
          : this.freeStorageBytes,
      connections: connections is int? ? connections : this.connections,
      latestRestorableTime: latestRestorableTime is _isc.UndefinedSentinel
          ? this.latestRestorableTime
          : latestRestorableTime,
      backupRetentionDays: backupRetentionDays is int?
          ? backupRetentionDays
          : this.backupRetentionDays,
      deletionProtection: deletionProtection is bool?
          ? deletionProtection
          : this.deletionProtection,
    );
  }
}
