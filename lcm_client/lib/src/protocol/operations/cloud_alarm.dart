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

abstract class CloudAlarm
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  CloudAlarm._({
    required this.name,
    required this.state,
    this.reason,
  });

  factory CloudAlarm({
    required String name,
    required String state,
    String? reason,
  }) = _CloudAlarmImpl;

  factory CloudAlarm.fromJson(Map<String, dynamic> jsonSerialization) {
    return CloudAlarm(
      name: jsonSerialization['name'] as String,
      state: jsonSerialization['state'] as String,
      reason: jsonSerialization['reason'] as String?,
    );
  }

  String name;

  String state;

  String? reason;

  /// Returns a shallow copy of this [CloudAlarm]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CloudAlarm copyWith({
    String? name,
    String? state,
    String? reason,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CloudAlarm',
      'name': name,
      'state': state,
      if (reason != null) 'reason': reason,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CloudAlarm',
      'name': name,
      'state': state,
      if (reason != null) 'reason': reason,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CloudAlarmImpl extends CloudAlarm {
  _CloudAlarmImpl({
    required String name,
    required String state,
    String? reason,
  }) : super._(
         name: name,
         state: state,
         reason: reason,
       );

  /// Returns a shallow copy of this [CloudAlarm]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  CloudAlarm copyWith({
    String? name,
    String? state,
    Object? reason = _Undefined,
  }) {
    return CloudAlarm(
      name: name ?? this.name,
      state: state ?? this.state,
      reason: reason is String? ? reason : this.reason,
    );
  }
}
