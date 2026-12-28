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
import '../businesses/my_service_day.dart' as _ih4gwpg4;
import '../businesses/service_status.dart' as _ivw3jc13;

abstract class MyServiceRow
    implements _is.SerializableModel, _is.ProtocolSerialization {
  MyServiceRow._({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.categoryName,
    required this.status,
    this.reviewNote,
    required this.createdAt,
    this.reviewedAt,
    this.unlistedAt,
    this.deleteAfter,
    this.takenDownByStaff,
    this.priceNote,
    this.hours,
    this.area,
    this.contactNote,
    required this.viewsTotal,
    required this.views14,
    required this.bookmarksTotal,
    required this.bookmarks14,
    required this.chatsTotal,
    required this.chats14,
    required this.awaitingReply,
    this.ratingAverage,
    int? ratingCount,
    int? ratings14,
    required this.days,
  }) : ratingCount = ratingCount ?? 0,
       ratings14 = ratings14 ?? 0;

  factory MyServiceRow({
    required int id,
    required String name,
    required int categoryId,
    required String categoryName,
    required _ivw3jc13.ServiceStatus status,
    String? reviewNote,
    required DateTime createdAt,
    DateTime? reviewedAt,
    DateTime? unlistedAt,
    DateTime? deleteAfter,
    bool? takenDownByStaff,
    String? priceNote,
    String? hours,
    String? area,
    String? contactNote,
    required int viewsTotal,
    required int views14,
    required int bookmarksTotal,
    required int bookmarks14,
    required int chatsTotal,
    required int chats14,
    required int awaitingReply,
    double? ratingAverage,
    int? ratingCount,
    int? ratings14,
    required List<_ih4gwpg4.MyServiceDay> days,
  }) = _MyServiceRowImpl;

  factory MyServiceRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return MyServiceRow(
      id: jsonSerialization['id'] as int,
      name: jsonSerialization['name'] as String,
      categoryId: jsonSerialization['categoryId'] as int,
      categoryName: jsonSerialization['categoryName'] as String,
      status: _ivw3jc13.ServiceStatus.fromJson(
        (jsonSerialization['status'] as String),
      ),
      reviewNote: jsonSerialization['reviewNote'] as String?,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      reviewedAt: jsonSerialization['reviewedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['reviewedAt']),
      unlistedAt: jsonSerialization['unlistedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['unlistedAt']),
      deleteAfter: jsonSerialization['deleteAfter'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['deleteAfter'],
            ),
      takenDownByStaff: jsonSerialization['takenDownByStaff'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(
              jsonSerialization['takenDownByStaff'],
            ),
      priceNote: jsonSerialization['priceNote'] as String?,
      hours: jsonSerialization['hours'] as String?,
      area: jsonSerialization['area'] as String?,
      contactNote: jsonSerialization['contactNote'] as String?,
      viewsTotal: jsonSerialization['viewsTotal'] as int,
      views14: jsonSerialization['views14'] as int,
      bookmarksTotal: jsonSerialization['bookmarksTotal'] as int,
      bookmarks14: jsonSerialization['bookmarks14'] as int,
      chatsTotal: jsonSerialization['chatsTotal'] as int,
      chats14: jsonSerialization['chats14'] as int,
      awaitingReply: jsonSerialization['awaitingReply'] as int,
      ratingAverage: (jsonSerialization['ratingAverage'] as num?)?.toDouble(),
      ratingCount: jsonSerialization['ratingCount'] as int?,
      ratings14: jsonSerialization['ratings14'] as int?,
      days: _iayh4srm.Protocol().deserialize<List<_ih4gwpg4.MyServiceDay>>(
        jsonSerialization['days'],
      ),
    );
  }

  int id;

  String name;

  int categoryId;

  String categoryName;

  _ivw3jc13.ServiceStatus status;

  String? reviewNote;

  DateTime createdAt;

  DateTime? reviewedAt;

  DateTime? unlistedAt;

  DateTime? deleteAfter;

  bool? takenDownByStaff;

  String? priceNote;

  String? hours;

  String? area;

  String? contactNote;

  int viewsTotal;

  int views14;

  int bookmarksTotal;

  int bookmarks14;

  int chatsTotal;

  int chats14;

  int awaitingReply;

  double? ratingAverage;

  int ratingCount;

  int ratings14;

  List<_ih4gwpg4.MyServiceDay> days;

  /// Returns a shallow copy of this [MyServiceRow]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  MyServiceRow copyWith({
    int? id,
    String? name,
    int? categoryId,
    String? categoryName,
    _ivw3jc13.ServiceStatus? status,
    String? reviewNote,
    DateTime? createdAt,
    DateTime? reviewedAt = const _is.$UndefinedDateTime(),
    DateTime? unlistedAt = const _is.$UndefinedDateTime(),
    DateTime? deleteAfter = const _is.$UndefinedDateTime(),
    bool? takenDownByStaff,
    String? priceNote,
    String? hours,
    String? area,
    String? contactNote,
    int? viewsTotal,
    int? views14,
    int? bookmarksTotal,
    int? bookmarks14,
    int? chatsTotal,
    int? chats14,
    int? awaitingReply,
    double? ratingAverage,
    int? ratingCount,
    int? ratings14,
    List<_ih4gwpg4.MyServiceDay>? days,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MyServiceRow',
      'id': id,
      'name': name,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'status': status.toJson(),
      if (reviewNote != null) 'reviewNote': reviewNote,
      'createdAt': createdAt.toJson(),
      if (reviewedAt != null) 'reviewedAt': reviewedAt?.toJson(),
      if (unlistedAt != null) 'unlistedAt': unlistedAt?.toJson(),
      if (deleteAfter != null) 'deleteAfter': deleteAfter?.toJson(),
      if (takenDownByStaff != null) 'takenDownByStaff': takenDownByStaff,
      if (priceNote != null) 'priceNote': priceNote,
      if (hours != null) 'hours': hours,
      if (area != null) 'area': area,
      if (contactNote != null) 'contactNote': contactNote,
      'viewsTotal': viewsTotal,
      'views14': views14,
      'bookmarksTotal': bookmarksTotal,
      'bookmarks14': bookmarks14,
      'chatsTotal': chatsTotal,
      'chats14': chats14,
      'awaitingReply': awaitingReply,
      if (ratingAverage != null) 'ratingAverage': ratingAverage,
      'ratingCount': ratingCount,
      'ratings14': ratings14,
      'days': days.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MyServiceRow',
      'id': id,
      'name': name,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'status': status.toJson(),
      if (reviewNote != null) 'reviewNote': reviewNote,
      'createdAt': createdAt.toJson(),
      if (reviewedAt != null) 'reviewedAt': reviewedAt?.toJson(),
      if (unlistedAt != null) 'unlistedAt': unlistedAt?.toJson(),
      if (deleteAfter != null) 'deleteAfter': deleteAfter?.toJson(),
      if (takenDownByStaff != null) 'takenDownByStaff': takenDownByStaff,
      if (priceNote != null) 'priceNote': priceNote,
      if (hours != null) 'hours': hours,
      if (area != null) 'area': area,
      if (contactNote != null) 'contactNote': contactNote,
      'viewsTotal': viewsTotal,
      'views14': views14,
      'bookmarksTotal': bookmarksTotal,
      'bookmarks14': bookmarks14,
      'chatsTotal': chatsTotal,
      'chats14': chats14,
      'awaitingReply': awaitingReply,
      if (ratingAverage != null) 'ratingAverage': ratingAverage,
      'ratingCount': ratingCount,
      'ratings14': ratings14,
      'days': days.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MyServiceRowImpl extends MyServiceRow {
  _MyServiceRowImpl({
    required int id,
    required String name,
    required int categoryId,
    required String categoryName,
    required _ivw3jc13.ServiceStatus status,
    String? reviewNote,
    required DateTime createdAt,
    DateTime? reviewedAt,
    DateTime? unlistedAt,
    DateTime? deleteAfter,
    bool? takenDownByStaff,
    String? priceNote,
    String? hours,
    String? area,
    String? contactNote,
    required int viewsTotal,
    required int views14,
    required int bookmarksTotal,
    required int bookmarks14,
    required int chatsTotal,
    required int chats14,
    required int awaitingReply,
    double? ratingAverage,
    int? ratingCount,
    int? ratings14,
    required List<_ih4gwpg4.MyServiceDay> days,
  }) : super._(
         id: id,
         name: name,
         categoryId: categoryId,
         categoryName: categoryName,
         status: status,
         reviewNote: reviewNote,
         createdAt: createdAt,
         reviewedAt: reviewedAt,
         unlistedAt: unlistedAt,
         deleteAfter: deleteAfter,
         takenDownByStaff: takenDownByStaff,
         priceNote: priceNote,
         hours: hours,
         area: area,
         contactNote: contactNote,
         viewsTotal: viewsTotal,
         views14: views14,
         bookmarksTotal: bookmarksTotal,
         bookmarks14: bookmarks14,
         chatsTotal: chatsTotal,
         chats14: chats14,
         awaitingReply: awaitingReply,
         ratingAverage: ratingAverage,
         ratingCount: ratingCount,
         ratings14: ratings14,
         days: days,
       );

  /// Returns a shallow copy of this [MyServiceRow]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  MyServiceRow copyWith({
    int? id,
    String? name,
    int? categoryId,
    String? categoryName,
    _ivw3jc13.ServiceStatus? status,
    Object? reviewNote = _Undefined,
    DateTime? createdAt,
    DateTime? reviewedAt = const _is.$UndefinedDateTime(),
    DateTime? unlistedAt = const _is.$UndefinedDateTime(),
    DateTime? deleteAfter = const _is.$UndefinedDateTime(),
    Object? takenDownByStaff = _Undefined,
    Object? priceNote = _Undefined,
    Object? hours = _Undefined,
    Object? area = _Undefined,
    Object? contactNote = _Undefined,
    int? viewsTotal,
    int? views14,
    int? bookmarksTotal,
    int? bookmarks14,
    int? chatsTotal,
    int? chats14,
    int? awaitingReply,
    Object? ratingAverage = _Undefined,
    int? ratingCount,
    int? ratings14,
    List<_ih4gwpg4.MyServiceDay>? days,
  }) {
    return MyServiceRow(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      status: status ?? this.status,
      reviewNote: reviewNote is String? ? reviewNote : this.reviewNote,
      createdAt: createdAt ?? this.createdAt,
      reviewedAt: reviewedAt is _is.UndefinedSentinel
          ? this.reviewedAt
          : reviewedAt,
      unlistedAt: unlistedAt is _is.UndefinedSentinel
          ? this.unlistedAt
          : unlistedAt,
      deleteAfter: deleteAfter is _is.UndefinedSentinel
          ? this.deleteAfter
          : deleteAfter,
      takenDownByStaff: takenDownByStaff is bool?
          ? takenDownByStaff
          : this.takenDownByStaff,
      priceNote: priceNote is String? ? priceNote : this.priceNote,
      hours: hours is String? ? hours : this.hours,
      area: area is String? ? area : this.area,
      contactNote: contactNote is String? ? contactNote : this.contactNote,
      viewsTotal: viewsTotal ?? this.viewsTotal,
      views14: views14 ?? this.views14,
      bookmarksTotal: bookmarksTotal ?? this.bookmarksTotal,
      bookmarks14: bookmarks14 ?? this.bookmarks14,
      chatsTotal: chatsTotal ?? this.chatsTotal,
      chats14: chats14 ?? this.chats14,
      awaitingReply: awaitingReply ?? this.awaitingReply,
      ratingAverage: ratingAverage is double?
          ? ratingAverage
          : this.ratingAverage,
      ratingCount: ratingCount ?? this.ratingCount,
      ratings14: ratings14 ?? this.ratings14,
      days: days ?? this.days.map((e0) => e0.copyWith()).toList(),
    );
  }
}
