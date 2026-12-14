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

abstract class QueueFigures
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  QueueFigures._({
    required this.key,
    required this.configured,
    required this.waiting,
    required this.inFlight,
    required this.delayed,
    this.oldestAgeSeconds,
    required this.deadLetterConfigured,
    this.deadLetterWaiting,
    this.problem,
  });

  factory QueueFigures({
    required String key,
    required bool configured,
    required int waiting,
    required int inFlight,
    required int delayed,
    int? oldestAgeSeconds,
    required bool deadLetterConfigured,
    int? deadLetterWaiting,
    String? problem,
  }) = _QueueFiguresImpl;

  factory QueueFigures.fromJson(Map<String, dynamic> jsonSerialization) {
    return QueueFigures(
      key: jsonSerialization['key'] as String,
      configured: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['configured'],
      ),
      waiting: jsonSerialization['waiting'] as int,
      inFlight: jsonSerialization['inFlight'] as int,
      delayed: jsonSerialization['delayed'] as int,
      oldestAgeSeconds: jsonSerialization['oldestAgeSeconds'] as int?,
      deadLetterConfigured: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['deadLetterConfigured'],
      ),
      deadLetterWaiting: jsonSerialization['deadLetterWaiting'] as int?,
      problem: jsonSerialization['problem'] as String?,
    );
  }

  String key;

  bool configured;

  int waiting;

  int inFlight;

  int delayed;

  int? oldestAgeSeconds;

  bool deadLetterConfigured;

  int? deadLetterWaiting;

  String? problem;

  /// Returns a shallow copy of this [QueueFigures]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  QueueFigures copyWith({
    String? key,
    bool? configured,
    int? waiting,
    int? inFlight,
    int? delayed,
    int? oldestAgeSeconds,
    bool? deadLetterConfigured,
    int? deadLetterWaiting,
    String? problem,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'QueueFigures',
      'key': key,
      'configured': configured,
      'waiting': waiting,
      'inFlight': inFlight,
      'delayed': delayed,
      if (oldestAgeSeconds != null) 'oldestAgeSeconds': oldestAgeSeconds,
      'deadLetterConfigured': deadLetterConfigured,
      if (deadLetterWaiting != null) 'deadLetterWaiting': deadLetterWaiting,
      if (problem != null) 'problem': problem,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'QueueFigures',
      'key': key,
      'configured': configured,
      'waiting': waiting,
      'inFlight': inFlight,
      'delayed': delayed,
      if (oldestAgeSeconds != null) 'oldestAgeSeconds': oldestAgeSeconds,
      'deadLetterConfigured': deadLetterConfigured,
      if (deadLetterWaiting != null) 'deadLetterWaiting': deadLetterWaiting,
      if (problem != null) 'problem': problem,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _QueueFiguresImpl extends QueueFigures {
  _QueueFiguresImpl({
    required String key,
    required bool configured,
    required int waiting,
    required int inFlight,
    required int delayed,
    int? oldestAgeSeconds,
    required bool deadLetterConfigured,
    int? deadLetterWaiting,
    String? problem,
  }) : super._(
         key: key,
         configured: configured,
         waiting: waiting,
         inFlight: inFlight,
         delayed: delayed,
         oldestAgeSeconds: oldestAgeSeconds,
         deadLetterConfigured: deadLetterConfigured,
         deadLetterWaiting: deadLetterWaiting,
         problem: problem,
       );

  /// Returns a shallow copy of this [QueueFigures]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  QueueFigures copyWith({
    String? key,
    bool? configured,
    int? waiting,
    int? inFlight,
    int? delayed,
    Object? oldestAgeSeconds = _Undefined,
    bool? deadLetterConfigured,
    Object? deadLetterWaiting = _Undefined,
    Object? problem = _Undefined,
  }) {
    return QueueFigures(
      key: key ?? this.key,
      configured: configured ?? this.configured,
      waiting: waiting ?? this.waiting,
      inFlight: inFlight ?? this.inFlight,
      delayed: delayed ?? this.delayed,
      oldestAgeSeconds: oldestAgeSeconds is int?
          ? oldestAgeSeconds
          : this.oldestAgeSeconds,
      deadLetterConfigured: deadLetterConfigured ?? this.deadLetterConfigured,
      deadLetterWaiting: deadLetterWaiting is int?
          ? deadLetterWaiting
          : this.deadLetterWaiting,
      problem: problem is String? ? problem : this.problem,
    );
  }
}
