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

abstract class MyServiceDay
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MyServiceDay._({
    required this.day,
    required this.views,
    required this.bookmarks,
    required this.chats,
  });

  factory MyServiceDay({
    required DateTime day,
    required int views,
    required int bookmarks,
    required int chats,
  }) = _MyServiceDayImpl;

  factory MyServiceDay.fromJson(Map<String, dynamic> jsonSerialization) {
    return MyServiceDay(
      day: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['day']),
      views: jsonSerialization['views'] as int,
      bookmarks: jsonSerialization['bookmarks'] as int,
      chats: jsonSerialization['chats'] as int,
    );
  }

  DateTime day;

  int views;

  int bookmarks;

  int chats;

  /// Returns a shallow copy of this [MyServiceDay]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MyServiceDay copyWith({
    DateTime? day,
    int? views,
    int? bookmarks,
    int? chats,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MyServiceDay',
      'day': day.toJson(),
      'views': views,
      'bookmarks': bookmarks,
      'chats': chats,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MyServiceDay',
      'day': day.toJson(),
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

class _MyServiceDayImpl extends MyServiceDay {
  _MyServiceDayImpl({
    required DateTime day,
    required int views,
    required int bookmarks,
    required int chats,
  }) : super._(
         day: day,
         views: views,
         bookmarks: bookmarks,
         chats: chats,
       );

  /// Returns a shallow copy of this [MyServiceDay]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MyServiceDay copyWith({
    DateTime? day,
    int? views,
    int? bookmarks,
    int? chats,
  }) {
    return MyServiceDay(
      day: day ?? this.day,
      views: views ?? this.views,
      bookmarks: bookmarks ?? this.bookmarks,
      chats: chats ?? this.chats,
    );
  }
}
