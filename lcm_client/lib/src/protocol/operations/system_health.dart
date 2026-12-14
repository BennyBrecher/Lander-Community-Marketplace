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

abstract class SystemHealth
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SystemHealth._({
    required this.serverStartedAt,
    this.deployedCommit,
    this.latestCommit,
    required this.databaseOk,
    this.databaseMs,
    this.databaseVersion,
    this.databaseSizeBytes,
    this.migrationVersion,
    required this.keycloakOk,
    this.keycloakMs,
    this.certificateExpiresAt,
  });

  factory SystemHealth({
    required DateTime serverStartedAt,
    String? deployedCommit,
    String? latestCommit,
    required bool databaseOk,
    int? databaseMs,
    String? databaseVersion,
    int? databaseSizeBytes,
    String? migrationVersion,
    required bool keycloakOk,
    int? keycloakMs,
    DateTime? certificateExpiresAt,
  }) = _SystemHealthImpl;

  factory SystemHealth.fromJson(Map<String, dynamic> jsonSerialization) {
    return SystemHealth(
      serverStartedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['serverStartedAt'],
      ),
      deployedCommit: jsonSerialization['deployedCommit'] as String?,
      latestCommit: jsonSerialization['latestCommit'] as String?,
      databaseOk: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['databaseOk'],
      ),
      databaseMs: jsonSerialization['databaseMs'] as int?,
      databaseVersion: jsonSerialization['databaseVersion'] as String?,
      databaseSizeBytes: jsonSerialization['databaseSizeBytes'] as int?,
      migrationVersion: jsonSerialization['migrationVersion'] as String?,
      keycloakOk: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['keycloakOk'],
      ),
      keycloakMs: jsonSerialization['keycloakMs'] as int?,
      certificateExpiresAt: jsonSerialization['certificateExpiresAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['certificateExpiresAt'],
            ),
    );
  }

  DateTime serverStartedAt;

  String? deployedCommit;

  String? latestCommit;

  bool databaseOk;

  int? databaseMs;

  String? databaseVersion;

  int? databaseSizeBytes;

  String? migrationVersion;

  bool keycloakOk;

  int? keycloakMs;

  DateTime? certificateExpiresAt;

  /// Returns a shallow copy of this [SystemHealth]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SystemHealth copyWith({
    DateTime? serverStartedAt,
    String? deployedCommit,
    String? latestCommit,
    bool? databaseOk,
    int? databaseMs,
    String? databaseVersion,
    int? databaseSizeBytes,
    String? migrationVersion,
    bool? keycloakOk,
    int? keycloakMs,
    DateTime? certificateExpiresAt = const _isc.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SystemHealth',
      'serverStartedAt': serverStartedAt.toJson(),
      if (deployedCommit != null) 'deployedCommit': deployedCommit,
      if (latestCommit != null) 'latestCommit': latestCommit,
      'databaseOk': databaseOk,
      if (databaseMs != null) 'databaseMs': databaseMs,
      if (databaseVersion != null) 'databaseVersion': databaseVersion,
      if (databaseSizeBytes != null) 'databaseSizeBytes': databaseSizeBytes,
      if (migrationVersion != null) 'migrationVersion': migrationVersion,
      'keycloakOk': keycloakOk,
      if (keycloakMs != null) 'keycloakMs': keycloakMs,
      if (certificateExpiresAt != null)
        'certificateExpiresAt': certificateExpiresAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SystemHealth',
      'serverStartedAt': serverStartedAt.toJson(),
      if (deployedCommit != null) 'deployedCommit': deployedCommit,
      if (latestCommit != null) 'latestCommit': latestCommit,
      'databaseOk': databaseOk,
      if (databaseMs != null) 'databaseMs': databaseMs,
      if (databaseVersion != null) 'databaseVersion': databaseVersion,
      if (databaseSizeBytes != null) 'databaseSizeBytes': databaseSizeBytes,
      if (migrationVersion != null) 'migrationVersion': migrationVersion,
      'keycloakOk': keycloakOk,
      if (keycloakMs != null) 'keycloakMs': keycloakMs,
      if (certificateExpiresAt != null)
        'certificateExpiresAt': certificateExpiresAt?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SystemHealthImpl extends SystemHealth {
  _SystemHealthImpl({
    required DateTime serverStartedAt,
    String? deployedCommit,
    String? latestCommit,
    required bool databaseOk,
    int? databaseMs,
    String? databaseVersion,
    int? databaseSizeBytes,
    String? migrationVersion,
    required bool keycloakOk,
    int? keycloakMs,
    DateTime? certificateExpiresAt,
  }) : super._(
         serverStartedAt: serverStartedAt,
         deployedCommit: deployedCommit,
         latestCommit: latestCommit,
         databaseOk: databaseOk,
         databaseMs: databaseMs,
         databaseVersion: databaseVersion,
         databaseSizeBytes: databaseSizeBytes,
         migrationVersion: migrationVersion,
         keycloakOk: keycloakOk,
         keycloakMs: keycloakMs,
         certificateExpiresAt: certificateExpiresAt,
       );

  /// Returns a shallow copy of this [SystemHealth]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SystemHealth copyWith({
    DateTime? serverStartedAt,
    Object? deployedCommit = _Undefined,
    Object? latestCommit = _Undefined,
    bool? databaseOk,
    Object? databaseMs = _Undefined,
    Object? databaseVersion = _Undefined,
    Object? databaseSizeBytes = _Undefined,
    Object? migrationVersion = _Undefined,
    bool? keycloakOk,
    Object? keycloakMs = _Undefined,
    DateTime? certificateExpiresAt = const _isc.$UndefinedDateTime(),
  }) {
    return SystemHealth(
      serverStartedAt: serverStartedAt ?? this.serverStartedAt,
      deployedCommit: deployedCommit is String?
          ? deployedCommit
          : this.deployedCommit,
      latestCommit: latestCommit is String? ? latestCommit : this.latestCommit,
      databaseOk: databaseOk ?? this.databaseOk,
      databaseMs: databaseMs is int? ? databaseMs : this.databaseMs,
      databaseVersion: databaseVersion is String?
          ? databaseVersion
          : this.databaseVersion,
      databaseSizeBytes: databaseSizeBytes is int?
          ? databaseSizeBytes
          : this.databaseSizeBytes,
      migrationVersion: migrationVersion is String?
          ? migrationVersion
          : this.migrationVersion,
      keycloakOk: keycloakOk ?? this.keycloakOk,
      keycloakMs: keycloakMs is int? ? keycloakMs : this.keycloakMs,
      certificateExpiresAt: certificateExpiresAt is _isc.UndefinedSentinel
          ? this.certificateExpiresAt
          : certificateExpiresAt,
    );
  }
}
