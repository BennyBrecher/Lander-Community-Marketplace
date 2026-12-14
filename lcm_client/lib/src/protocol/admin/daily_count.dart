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

abstract class DailyCount
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DailyCount._({
    required this.day,
    required this.signUps,
    required this.listings,
    required this.messages,
  });

  factory DailyCount({
    required DateTime day,
    required int signUps,
    required int listings,
    required int messages,
  }) = _DailyCountImpl;

  factory DailyCount.fromJson(Map<String, dynamic> jsonSerialization) {
    return DailyCount(
      day: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['day']),
      signUps: jsonSerialization['signUps'] as int,
      listings: jsonSerialization['listings'] as int,
      messages: jsonSerialization['messages'] as int,
    );
  }

  DateTime day;

  int signUps;

  int listings;

  int messages;

  /// Returns a shallow copy of this [DailyCount]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DailyCount copyWith({
    DateTime? day,
    int? signUps,
    int? listings,
    int? messages,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DailyCount',
      'day': day.toJson(),
      'signUps': signUps,
      'listings': listings,
      'messages': messages,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DailyCount',
      'day': day.toJson(),
      'signUps': signUps,
      'listings': listings,
      'messages': messages,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _DailyCountImpl extends DailyCount {
  _DailyCountImpl({
    required DateTime day,
    required int signUps,
    required int listings,
    required int messages,
  }) : super._(
         day: day,
         signUps: signUps,
         listings: listings,
         messages: messages,
       );

  /// Returns a shallow copy of this [DailyCount]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DailyCount copyWith({
    DateTime? day,
    int? signUps,
    int? listings,
    int? messages,
  }) {
    return DailyCount(
      day: day ?? this.day,
      signUps: signUps ?? this.signUps,
      listings: listings ?? this.listings,
      messages: messages ?? this.messages,
    );
  }
}
