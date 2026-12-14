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
import '../businesses/my_service_day.dart' as _ih4gwpg4;

abstract class MyBusinessHistory
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MyBusinessHistory._({
    this.serviceId,
    this.countingSince,
    required this.days,
    required this.views,
    required this.bookmarks,
    required this.chats,
  });

  factory MyBusinessHistory({
    int? serviceId,
    DateTime? countingSince,
    required List<_ih4gwpg4.MyServiceDay> days,
    required int views,
    required int bookmarks,
    required int chats,
  }) = _MyBusinessHistoryImpl;

  factory MyBusinessHistory.fromJson(Map<String, dynamic> jsonSerialization) {
    return MyBusinessHistory(
      serviceId: jsonSerialization['serviceId'] as int?,
      countingSince: jsonSerialization['countingSince'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['countingSince'],
            ),
      days: _iuvmid2z.Protocol().deserialize<List<_ih4gwpg4.MyServiceDay>>(
        jsonSerialization['days'],
      ),
      views: jsonSerialization['views'] as int,
      bookmarks: jsonSerialization['bookmarks'] as int,
      chats: jsonSerialization['chats'] as int,
    );
  }

  int? serviceId;

  DateTime? countingSince;

  List<_ih4gwpg4.MyServiceDay> days;

  int views;

  int bookmarks;

  int chats;

  /// Returns a shallow copy of this [MyBusinessHistory]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MyBusinessHistory copyWith({
    int? serviceId,
    DateTime? countingSince = const _isc.$UndefinedDateTime(),
    List<_ih4gwpg4.MyServiceDay>? days,
    int? views,
    int? bookmarks,
    int? chats,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MyBusinessHistory',
      if (serviceId != null) 'serviceId': serviceId,
      if (countingSince != null) 'countingSince': countingSince?.toJson(),
      'days': days.toJson(valueToJson: (v) => v.toJson()),
      'views': views,
      'bookmarks': bookmarks,
      'chats': chats,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MyBusinessHistory',
      if (serviceId != null) 'serviceId': serviceId,
      if (countingSince != null) 'countingSince': countingSince?.toJson(),
      'days': days.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'views': views,
      'bookmarks': bookmarks,
      'chats': chats,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MyBusinessHistoryImpl extends MyBusinessHistory {
  _MyBusinessHistoryImpl({
    int? serviceId,
    DateTime? countingSince,
    required List<_ih4gwpg4.MyServiceDay> days,
    required int views,
    required int bookmarks,
    required int chats,
  }) : super._(
         serviceId: serviceId,
         countingSince: countingSince,
         days: days,
         views: views,
         bookmarks: bookmarks,
         chats: chats,
       );

  /// Returns a shallow copy of this [MyBusinessHistory]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MyBusinessHistory copyWith({
    Object? serviceId = _Undefined,
    DateTime? countingSince = const _isc.$UndefinedDateTime(),
    List<_ih4gwpg4.MyServiceDay>? days,
    int? views,
    int? bookmarks,
    int? chats,
  }) {
    return MyBusinessHistory(
      serviceId: serviceId is int? ? serviceId : this.serviceId,
      countingSince: countingSince is _isc.UndefinedSentinel
          ? this.countingSince
          : countingSince,
      days: days ?? this.days.map((e0) => e0.copyWith()).toList(),
      views: views ?? this.views,
      bookmarks: bookmarks ?? this.bookmarks,
      chats: chats ?? this.chats,
    );
  }
}
