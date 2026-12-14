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
import '../operations/cloud_alarm.dart' as _ierys50i;
import '../operations/database_power.dart' as _i7g0bxb9;
import '../operations/email_service_status.dart' as _irj8il11;
import '../operations/machine_health.dart' as _i0bbztds;
import '../operations/photo_storage.dart' as _ia9oxf1d;
import '../operations/queue_figures.dart' as _i6o137mz;

abstract class CloudOverview
    implements _is.SerializableModel, _is.ProtocolSerialization {
  CloudOverview._({
    required this.configured,
    this.region,
    required this.stopAllowed,
    this.database,
    this.databaseError,
    this.email,
    this.emailError,
    this.machine,
    this.machineError,
    this.alarms,
    this.alarmsError,
    this.storage,
    this.storageError,
    required this.queues,
    required this.fetchedAt,
  });

  factory CloudOverview({
    required bool configured,
    String? region,
    required bool stopAllowed,
    _i7g0bxb9.DatabasePower? database,
    String? databaseError,
    _irj8il11.EmailServiceStatus? email,
    String? emailError,
    _i0bbztds.MachineHealth? machine,
    String? machineError,
    List<_ierys50i.CloudAlarm>? alarms,
    String? alarmsError,
    _ia9oxf1d.PhotoStorage? storage,
    String? storageError,
    required List<_i6o137mz.QueueFigures> queues,
    required DateTime fetchedAt,
  }) = _CloudOverviewImpl;

  factory CloudOverview.fromJson(Map<String, dynamic> jsonSerialization) {
    return CloudOverview(
      configured: _is.BoolJsonExtension.fromJson(
        jsonSerialization['configured'],
      ),
      region: jsonSerialization['region'] as String?,
      stopAllowed: _is.BoolJsonExtension.fromJson(
        jsonSerialization['stopAllowed'],
      ),
      database: jsonSerialization['database'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_i7g0bxb9.DatabasePower>(
              jsonSerialization['database'],
            ),
      databaseError: jsonSerialization['databaseError'] as String?,
      email: jsonSerialization['email'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_irj8il11.EmailServiceStatus>(
              jsonSerialization['email'],
            ),
      emailError: jsonSerialization['emailError'] as String?,
      machine: jsonSerialization['machine'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_i0bbztds.MachineHealth>(
              jsonSerialization['machine'],
            ),
      machineError: jsonSerialization['machineError'] as String?,
      alarms: jsonSerialization['alarms'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<List<_ierys50i.CloudAlarm>>(
              jsonSerialization['alarms'],
            ),
      alarmsError: jsonSerialization['alarmsError'] as String?,
      storage: jsonSerialization['storage'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_ia9oxf1d.PhotoStorage>(
              jsonSerialization['storage'],
            ),
      storageError: jsonSerialization['storageError'] as String?,
      queues: _iayh4srm.Protocol().deserialize<List<_i6o137mz.QueueFigures>>(
        jsonSerialization['queues'],
      ),
      fetchedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['fetchedAt'],
      ),
    );
  }

  bool configured;

  String? region;

  bool stopAllowed;

  _i7g0bxb9.DatabasePower? database;

  String? databaseError;

  _irj8il11.EmailServiceStatus? email;

  String? emailError;

  _i0bbztds.MachineHealth? machine;

  String? machineError;

  List<_ierys50i.CloudAlarm>? alarms;

  String? alarmsError;

  _ia9oxf1d.PhotoStorage? storage;

  String? storageError;

  List<_i6o137mz.QueueFigures> queues;

  DateTime fetchedAt;

  /// Returns a shallow copy of this [CloudOverview]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  CloudOverview copyWith({
    bool? configured,
    String? region,
    bool? stopAllowed,
    _i7g0bxb9.DatabasePower? database =
        const _UndefinedCloudOverview$database(),
    String? databaseError,
    _irj8il11.EmailServiceStatus? email = const _UndefinedCloudOverview$email(),
    String? emailError,
    _i0bbztds.MachineHealth? machine = const _UndefinedCloudOverview$machine(),
    String? machineError,
    List<_ierys50i.CloudAlarm>? alarms =
        const _is.$UndefinedList<_ierys50i.CloudAlarm>(),
    String? alarmsError,
    _ia9oxf1d.PhotoStorage? storage = const _UndefinedCloudOverview$storage(),
    String? storageError,
    List<_i6o137mz.QueueFigures>? queues,
    DateTime? fetchedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CloudOverview',
      'configured': configured,
      if (region != null) 'region': region,
      'stopAllowed': stopAllowed,
      if (database != null) 'database': database?.toJson(),
      if (databaseError != null) 'databaseError': databaseError,
      if (email != null) 'email': email?.toJson(),
      if (emailError != null) 'emailError': emailError,
      if (machine != null) 'machine': machine?.toJson(),
      if (machineError != null) 'machineError': machineError,
      if (alarms != null)
        'alarms': alarms?.toJson(valueToJson: (v) => v.toJson()),
      if (alarmsError != null) 'alarmsError': alarmsError,
      if (storage != null) 'storage': storage?.toJson(),
      if (storageError != null) 'storageError': storageError,
      'queues': queues.toJson(valueToJson: (v) => v.toJson()),
      'fetchedAt': fetchedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CloudOverview',
      'configured': configured,
      if (region != null) 'region': region,
      'stopAllowed': stopAllowed,
      if (database != null) 'database': database?.toJsonForProtocol(),
      if (databaseError != null) 'databaseError': databaseError,
      if (email != null) 'email': email?.toJsonForProtocol(),
      if (emailError != null) 'emailError': emailError,
      if (machine != null) 'machine': machine?.toJsonForProtocol(),
      if (machineError != null) 'machineError': machineError,
      if (alarms != null)
        'alarms': alarms?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (alarmsError != null) 'alarmsError': alarmsError,
      if (storage != null) 'storage': storage?.toJsonForProtocol(),
      if (storageError != null) 'storageError': storageError,
      'queues': queues.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'fetchedAt': fetchedAt.toJson(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedCloudOverview$database extends _is.UndefinedSentinel
    implements _i7g0bxb9.DatabasePower {
  const _UndefinedCloudOverview$database();
}

class _UndefinedCloudOverview$email extends _is.UndefinedSentinel
    implements _irj8il11.EmailServiceStatus {
  const _UndefinedCloudOverview$email();
}

class _UndefinedCloudOverview$machine extends _is.UndefinedSentinel
    implements _i0bbztds.MachineHealth {
  const _UndefinedCloudOverview$machine();
}

class _UndefinedCloudOverview$storage extends _is.UndefinedSentinel
    implements _ia9oxf1d.PhotoStorage {
  const _UndefinedCloudOverview$storage();
}

class _CloudOverviewImpl extends CloudOverview {
  _CloudOverviewImpl({
    required bool configured,
    String? region,
    required bool stopAllowed,
    _i7g0bxb9.DatabasePower? database,
    String? databaseError,
    _irj8il11.EmailServiceStatus? email,
    String? emailError,
    _i0bbztds.MachineHealth? machine,
    String? machineError,
    List<_ierys50i.CloudAlarm>? alarms,
    String? alarmsError,
    _ia9oxf1d.PhotoStorage? storage,
    String? storageError,
    required List<_i6o137mz.QueueFigures> queues,
    required DateTime fetchedAt,
  }) : super._(
         configured: configured,
         region: region,
         stopAllowed: stopAllowed,
         database: database,
         databaseError: databaseError,
         email: email,
         emailError: emailError,
         machine: machine,
         machineError: machineError,
         alarms: alarms,
         alarmsError: alarmsError,
         storage: storage,
         storageError: storageError,
         queues: queues,
         fetchedAt: fetchedAt,
       );

  /// Returns a shallow copy of this [CloudOverview]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  CloudOverview copyWith({
    bool? configured,
    Object? region = _Undefined,
    bool? stopAllowed,
    _i7g0bxb9.DatabasePower? database =
        const _UndefinedCloudOverview$database(),
    Object? databaseError = _Undefined,
    _irj8il11.EmailServiceStatus? email = const _UndefinedCloudOverview$email(),
    Object? emailError = _Undefined,
    _i0bbztds.MachineHealth? machine = const _UndefinedCloudOverview$machine(),
    Object? machineError = _Undefined,
    List<_ierys50i.CloudAlarm>? alarms =
        const _is.$UndefinedList<_ierys50i.CloudAlarm>(),
    Object? alarmsError = _Undefined,
    _ia9oxf1d.PhotoStorage? storage = const _UndefinedCloudOverview$storage(),
    Object? storageError = _Undefined,
    List<_i6o137mz.QueueFigures>? queues,
    DateTime? fetchedAt,
  }) {
    return CloudOverview(
      configured: configured ?? this.configured,
      region: region is String? ? region : this.region,
      stopAllowed: stopAllowed ?? this.stopAllowed,
      database: database is _is.UndefinedSentinel
          ? this.database?.copyWith()
          : database,
      databaseError: databaseError is String?
          ? databaseError
          : this.databaseError,
      email: email is _is.UndefinedSentinel ? this.email?.copyWith() : email,
      emailError: emailError is String? ? emailError : this.emailError,
      machine: machine is _is.UndefinedSentinel
          ? this.machine?.copyWith()
          : machine,
      machineError: machineError is String? ? machineError : this.machineError,
      alarms: alarms is _is.UndefinedSentinel
          ? this.alarms?.map((e0) => e0.copyWith()).toList()
          : alarms,
      alarmsError: alarmsError is String? ? alarmsError : this.alarmsError,
      storage: storage is _is.UndefinedSentinel
          ? this.storage?.copyWith()
          : storage,
      storageError: storageError is String? ? storageError : this.storageError,
      queues: queues ?? this.queues.map((e0) => e0.copyWith()).toList(),
      fetchedAt: fetchedAt ?? this.fetchedAt,
    );
  }
}
