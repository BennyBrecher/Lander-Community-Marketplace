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
import '../businesses/my_service_chat.dart' as _irfzry50;
import '../businesses/my_service_event.dart' as _ic9q2ma8;
import '../businesses/my_service_row.dart' as _i1t7emz3;

abstract class MyBusiness
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MyBusiness._({
    required this.services,
    required this.inbox,
    required this.events,
    this.ratingAverage,
    required this.ratingCount,
    required this.unlistedDays,
  });

  factory MyBusiness({
    required List<_i1t7emz3.MyServiceRow> services,
    required List<_irfzry50.MyServiceChat> inbox,
    required List<_ic9q2ma8.MyServiceEvent> events,
    double? ratingAverage,
    required int ratingCount,
    required int unlistedDays,
  }) = _MyBusinessImpl;

  factory MyBusiness.fromJson(Map<String, dynamic> jsonSerialization) {
    return MyBusiness(
      services: _iuvmid2z.Protocol().deserialize<List<_i1t7emz3.MyServiceRow>>(
        jsonSerialization['services'],
      ),
      inbox: _iuvmid2z.Protocol().deserialize<List<_irfzry50.MyServiceChat>>(
        jsonSerialization['inbox'],
      ),
      events: _iuvmid2z.Protocol().deserialize<List<_ic9q2ma8.MyServiceEvent>>(
        jsonSerialization['events'],
      ),
      ratingAverage: (jsonSerialization['ratingAverage'] as num?)?.toDouble(),
      ratingCount: jsonSerialization['ratingCount'] as int,
      unlistedDays: jsonSerialization['unlistedDays'] as int,
    );
  }

  List<_i1t7emz3.MyServiceRow> services;

  List<_irfzry50.MyServiceChat> inbox;

  List<_ic9q2ma8.MyServiceEvent> events;

  double? ratingAverage;

  int ratingCount;

  int unlistedDays;

  /// Returns a shallow copy of this [MyBusiness]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MyBusiness copyWith({
    List<_i1t7emz3.MyServiceRow>? services,
    List<_irfzry50.MyServiceChat>? inbox,
    List<_ic9q2ma8.MyServiceEvent>? events,
    double? ratingAverage,
    int? ratingCount,
    int? unlistedDays,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MyBusiness',
      'services': services.toJson(valueToJson: (v) => v.toJson()),
      'inbox': inbox.toJson(valueToJson: (v) => v.toJson()),
      'events': events.toJson(valueToJson: (v) => v.toJson()),
      if (ratingAverage != null) 'ratingAverage': ratingAverage,
      'ratingCount': ratingCount,
      'unlistedDays': unlistedDays,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MyBusiness',
      'services': services.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'inbox': inbox.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'events': events.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (ratingAverage != null) 'ratingAverage': ratingAverage,
      'ratingCount': ratingCount,
      'unlistedDays': unlistedDays,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MyBusinessImpl extends MyBusiness {
  _MyBusinessImpl({
    required List<_i1t7emz3.MyServiceRow> services,
    required List<_irfzry50.MyServiceChat> inbox,
    required List<_ic9q2ma8.MyServiceEvent> events,
    double? ratingAverage,
    required int ratingCount,
    required int unlistedDays,
  }) : super._(
         services: services,
         inbox: inbox,
         events: events,
         ratingAverage: ratingAverage,
         ratingCount: ratingCount,
         unlistedDays: unlistedDays,
       );

  /// Returns a shallow copy of this [MyBusiness]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MyBusiness copyWith({
    List<_i1t7emz3.MyServiceRow>? services,
    List<_irfzry50.MyServiceChat>? inbox,
    List<_ic9q2ma8.MyServiceEvent>? events,
    Object? ratingAverage = _Undefined,
    int? ratingCount,
    int? unlistedDays,
  }) {
    return MyBusiness(
      services: services ?? this.services.map((e0) => e0.copyWith()).toList(),
      inbox: inbox ?? this.inbox.map((e0) => e0.copyWith()).toList(),
      events: events ?? this.events.map((e0) => e0.copyWith()).toList(),
      ratingAverage: ratingAverage is double?
          ? ratingAverage
          : this.ratingAverage,
      ratingCount: ratingCount ?? this.ratingCount,
      unlistedDays: unlistedDays ?? this.unlistedDays,
    );
  }
}
