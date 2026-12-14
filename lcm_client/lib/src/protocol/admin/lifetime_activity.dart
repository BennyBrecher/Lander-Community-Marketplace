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
import '../admin/daily_count.dart' as _ixa3brl2;

abstract class LifetimeActivity
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  LifetimeActivity._({
    this.collegeId,
    this.collegeName,
    this.countingSince,
    required this.days,
    required this.signUps,
    required this.listings,
    required this.messages,
  });

  factory LifetimeActivity({
    int? collegeId,
    String? collegeName,
    DateTime? countingSince,
    required List<_ixa3brl2.DailyCount> days,
    required int signUps,
    required int listings,
    required int messages,
  }) = _LifetimeActivityImpl;

  factory LifetimeActivity.fromJson(Map<String, dynamic> jsonSerialization) {
    return LifetimeActivity(
      collegeId: jsonSerialization['collegeId'] as int?,
      collegeName: jsonSerialization['collegeName'] as String?,
      countingSince: jsonSerialization['countingSince'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['countingSince'],
            ),
      days: _iuvmid2z.Protocol().deserialize<List<_ixa3brl2.DailyCount>>(
        jsonSerialization['days'],
      ),
      signUps: jsonSerialization['signUps'] as int,
      listings: jsonSerialization['listings'] as int,
      messages: jsonSerialization['messages'] as int,
    );
  }

  int? collegeId;

  String? collegeName;

  DateTime? countingSince;

  List<_ixa3brl2.DailyCount> days;

  int signUps;

  int listings;

  int messages;

  /// Returns a shallow copy of this [LifetimeActivity]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LifetimeActivity copyWith({
    int? collegeId,
    String? collegeName,
    DateTime? countingSince = const _isc.$UndefinedDateTime(),
    List<_ixa3brl2.DailyCount>? days,
    int? signUps,
    int? listings,
    int? messages,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LifetimeActivity',
      if (collegeId != null) 'collegeId': collegeId,
      if (collegeName != null) 'collegeName': collegeName,
      if (countingSince != null) 'countingSince': countingSince?.toJson(),
      'days': days.toJson(valueToJson: (v) => v.toJson()),
      'signUps': signUps,
      'listings': listings,
      'messages': messages,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LifetimeActivity',
      if (collegeId != null) 'collegeId': collegeId,
      if (collegeName != null) 'collegeName': collegeName,
      if (countingSince != null) 'countingSince': countingSince?.toJson(),
      'days': days.toJson(valueToJson: (v) => v.toJsonForProtocol()),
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

class _Undefined {}

class _LifetimeActivityImpl extends LifetimeActivity {
  _LifetimeActivityImpl({
    int? collegeId,
    String? collegeName,
    DateTime? countingSince,
    required List<_ixa3brl2.DailyCount> days,
    required int signUps,
    required int listings,
    required int messages,
  }) : super._(
         collegeId: collegeId,
         collegeName: collegeName,
         countingSince: countingSince,
         days: days,
         signUps: signUps,
         listings: listings,
         messages: messages,
       );

  /// Returns a shallow copy of this [LifetimeActivity]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LifetimeActivity copyWith({
    Object? collegeId = _Undefined,
    Object? collegeName = _Undefined,
    DateTime? countingSince = const _isc.$UndefinedDateTime(),
    List<_ixa3brl2.DailyCount>? days,
    int? signUps,
    int? listings,
    int? messages,
  }) {
    return LifetimeActivity(
      collegeId: collegeId is int? ? collegeId : this.collegeId,
      collegeName: collegeName is String? ? collegeName : this.collegeName,
      countingSince: countingSince is _isc.UndefinedSentinel
          ? this.countingSince
          : countingSince,
      days: days ?? this.days.map((e0) => e0.copyWith()).toList(),
      signUps: signUps ?? this.signUps,
      listings: listings ?? this.listings,
      messages: messages ?? this.messages,
    );
  }
}
