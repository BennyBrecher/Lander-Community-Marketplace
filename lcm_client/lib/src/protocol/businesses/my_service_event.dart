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
import '../notifications/notification_kind.dart' as _i3vvuwh4;

abstract class MyServiceEvent
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MyServiceEvent._({
    required this.kind,
    required this.serviceId,
    required this.serviceName,
    required this.at,
  });

  factory MyServiceEvent({
    required _i3vvuwh4.NotificationKind kind,
    required int serviceId,
    required String serviceName,
    required DateTime at,
  }) = _MyServiceEventImpl;

  factory MyServiceEvent.fromJson(Map<String, dynamic> jsonSerialization) {
    return MyServiceEvent(
      kind: _i3vvuwh4.NotificationKind.fromJson(
        (jsonSerialization['kind'] as String),
      ),
      serviceId: jsonSerialization['serviceId'] as int,
      serviceName: jsonSerialization['serviceName'] as String,
      at: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['at']),
    );
  }

  _i3vvuwh4.NotificationKind kind;

  int serviceId;

  String serviceName;

  DateTime at;

  /// Returns a shallow copy of this [MyServiceEvent]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MyServiceEvent copyWith({
    _i3vvuwh4.NotificationKind? kind,
    int? serviceId,
    String? serviceName,
    DateTime? at,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MyServiceEvent',
      'kind': kind.toJson(),
      'serviceId': serviceId,
      'serviceName': serviceName,
      'at': at.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MyServiceEvent',
      'kind': kind.toJson(),
      'serviceId': serviceId,
      'serviceName': serviceName,
      'at': at.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _MyServiceEventImpl extends MyServiceEvent {
  _MyServiceEventImpl({
    required _i3vvuwh4.NotificationKind kind,
    required int serviceId,
    required String serviceName,
    required DateTime at,
  }) : super._(
         kind: kind,
         serviceId: serviceId,
         serviceName: serviceName,
         at: at,
       );

  /// Returns a shallow copy of this [MyServiceEvent]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MyServiceEvent copyWith({
    _i3vvuwh4.NotificationKind? kind,
    int? serviceId,
    String? serviceName,
    DateTime? at,
  }) {
    return MyServiceEvent(
      kind: kind ?? this.kind,
      serviceId: serviceId ?? this.serviceId,
      serviceName: serviceName ?? this.serviceName,
      at: at ?? this.at,
    );
  }
}
