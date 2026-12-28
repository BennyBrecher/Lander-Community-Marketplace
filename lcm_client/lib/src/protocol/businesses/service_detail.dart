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
import '../businesses/service_status.dart' as _ivw3jc13;

abstract class ServiceDetail
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ServiceDetail._({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.description,
    this.priceNote,
    this.hours,
    this.area,
    this.contactNote,
    required this.ownerId,
    required this.ownerUsername,
    this.ratingAverage,
    required this.ratingCount,
    required this.status,
    required this.isMine,
    required this.bookmarked,
    this.reviewNote,
    this.unlistedAt,
    this.deleteAfter,
    this.takenDownByStaff,
    required this.createdAt,
  });

  factory ServiceDetail({
    required int id,
    required String name,
    required int categoryId,
    required String description,
    String? priceNote,
    String? hours,
    String? area,
    String? contactNote,
    required int ownerId,
    required String ownerUsername,
    double? ratingAverage,
    required int ratingCount,
    required _ivw3jc13.ServiceStatus status,
    required bool isMine,
    required bool bookmarked,
    String? reviewNote,
    DateTime? unlistedAt,
    DateTime? deleteAfter,
    bool? takenDownByStaff,
    required DateTime createdAt,
  }) = _ServiceDetailImpl;

  factory ServiceDetail.fromJson(Map<String, dynamic> jsonSerialization) {
    return ServiceDetail(
      id: jsonSerialization['id'] as int,
      name: jsonSerialization['name'] as String,
      categoryId: jsonSerialization['categoryId'] as int,
      description: jsonSerialization['description'] as String,
      priceNote: jsonSerialization['priceNote'] as String?,
      hours: jsonSerialization['hours'] as String?,
      area: jsonSerialization['area'] as String?,
      contactNote: jsonSerialization['contactNote'] as String?,
      ownerId: jsonSerialization['ownerId'] as int,
      ownerUsername: jsonSerialization['ownerUsername'] as String,
      ratingAverage: (jsonSerialization['ratingAverage'] as num?)?.toDouble(),
      ratingCount: jsonSerialization['ratingCount'] as int,
      status: _ivw3jc13.ServiceStatus.fromJson(
        (jsonSerialization['status'] as String),
      ),
      isMine: _isc.BoolJsonExtension.fromJson(jsonSerialization['isMine']),
      bookmarked: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['bookmarked'],
      ),
      reviewNote: jsonSerialization['reviewNote'] as String?,
      unlistedAt: jsonSerialization['unlistedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['unlistedAt'],
            ),
      deleteAfter: jsonSerialization['deleteAfter'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['deleteAfter'],
            ),
      takenDownByStaff: jsonSerialization['takenDownByStaff'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['takenDownByStaff'],
            ),
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  int id;

  String name;

  int categoryId;

  String description;

  String? priceNote;

  String? hours;

  String? area;

  String? contactNote;

  int ownerId;

  String ownerUsername;

  double? ratingAverage;

  int ratingCount;

  _ivw3jc13.ServiceStatus status;

  bool isMine;

  bool bookmarked;

  String? reviewNote;

  DateTime? unlistedAt;

  DateTime? deleteAfter;

  bool? takenDownByStaff;

  DateTime createdAt;

  /// Returns a shallow copy of this [ServiceDetail]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ServiceDetail copyWith({
    int? id,
    String? name,
    int? categoryId,
    String? description,
    String? priceNote,
    String? hours,
    String? area,
    String? contactNote,
    int? ownerId,
    String? ownerUsername,
    double? ratingAverage,
    int? ratingCount,
    _ivw3jc13.ServiceStatus? status,
    bool? isMine,
    bool? bookmarked,
    String? reviewNote,
    DateTime? unlistedAt = const _isc.$UndefinedDateTime(),
    DateTime? deleteAfter = const _isc.$UndefinedDateTime(),
    bool? takenDownByStaff,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ServiceDetail',
      'id': id,
      'name': name,
      'categoryId': categoryId,
      'description': description,
      if (priceNote != null) 'priceNote': priceNote,
      if (hours != null) 'hours': hours,
      if (area != null) 'area': area,
      if (contactNote != null) 'contactNote': contactNote,
      'ownerId': ownerId,
      'ownerUsername': ownerUsername,
      if (ratingAverage != null) 'ratingAverage': ratingAverage,
      'ratingCount': ratingCount,
      'status': status.toJson(),
      'isMine': isMine,
      'bookmarked': bookmarked,
      if (reviewNote != null) 'reviewNote': reviewNote,
      if (unlistedAt != null) 'unlistedAt': unlistedAt?.toJson(),
      if (deleteAfter != null) 'deleteAfter': deleteAfter?.toJson(),
      if (takenDownByStaff != null) 'takenDownByStaff': takenDownByStaff,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ServiceDetail',
      'id': id,
      'name': name,
      'categoryId': categoryId,
      'description': description,
      if (priceNote != null) 'priceNote': priceNote,
      if (hours != null) 'hours': hours,
      if (area != null) 'area': area,
      if (contactNote != null) 'contactNote': contactNote,
      'ownerId': ownerId,
      'ownerUsername': ownerUsername,
      if (ratingAverage != null) 'ratingAverage': ratingAverage,
      'ratingCount': ratingCount,
      'status': status.toJson(),
      'isMine': isMine,
      'bookmarked': bookmarked,
      if (reviewNote != null) 'reviewNote': reviewNote,
      if (unlistedAt != null) 'unlistedAt': unlistedAt?.toJson(),
      if (deleteAfter != null) 'deleteAfter': deleteAfter?.toJson(),
      if (takenDownByStaff != null) 'takenDownByStaff': takenDownByStaff,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ServiceDetailImpl extends ServiceDetail {
  _ServiceDetailImpl({
    required int id,
    required String name,
    required int categoryId,
    required String description,
    String? priceNote,
    String? hours,
    String? area,
    String? contactNote,
    required int ownerId,
    required String ownerUsername,
    double? ratingAverage,
    required int ratingCount,
    required _ivw3jc13.ServiceStatus status,
    required bool isMine,
    required bool bookmarked,
    String? reviewNote,
    DateTime? unlistedAt,
    DateTime? deleteAfter,
    bool? takenDownByStaff,
    required DateTime createdAt,
  }) : super._(
         id: id,
         name: name,
         categoryId: categoryId,
         description: description,
         priceNote: priceNote,
         hours: hours,
         area: area,
         contactNote: contactNote,
         ownerId: ownerId,
         ownerUsername: ownerUsername,
         ratingAverage: ratingAverage,
         ratingCount: ratingCount,
         status: status,
         isMine: isMine,
         bookmarked: bookmarked,
         reviewNote: reviewNote,
         unlistedAt: unlistedAt,
         deleteAfter: deleteAfter,
         takenDownByStaff: takenDownByStaff,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [ServiceDetail]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ServiceDetail copyWith({
    int? id,
    String? name,
    int? categoryId,
    String? description,
    Object? priceNote = _Undefined,
    Object? hours = _Undefined,
    Object? area = _Undefined,
    Object? contactNote = _Undefined,
    int? ownerId,
    String? ownerUsername,
    Object? ratingAverage = _Undefined,
    int? ratingCount,
    _ivw3jc13.ServiceStatus? status,
    bool? isMine,
    bool? bookmarked,
    Object? reviewNote = _Undefined,
    DateTime? unlistedAt = const _isc.$UndefinedDateTime(),
    DateTime? deleteAfter = const _isc.$UndefinedDateTime(),
    Object? takenDownByStaff = _Undefined,
    DateTime? createdAt,
  }) {
    return ServiceDetail(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      description: description ?? this.description,
      priceNote: priceNote is String? ? priceNote : this.priceNote,
      hours: hours is String? ? hours : this.hours,
      area: area is String? ? area : this.area,
      contactNote: contactNote is String? ? contactNote : this.contactNote,
      ownerId: ownerId ?? this.ownerId,
      ownerUsername: ownerUsername ?? this.ownerUsername,
      ratingAverage: ratingAverage is double?
          ? ratingAverage
          : this.ratingAverage,
      ratingCount: ratingCount ?? this.ratingCount,
      status: status ?? this.status,
      isMine: isMine ?? this.isMine,
      bookmarked: bookmarked ?? this.bookmarked,
      reviewNote: reviewNote is String? ? reviewNote : this.reviewNote,
      unlistedAt: unlistedAt is _isc.UndefinedSentinel
          ? this.unlistedAt
          : unlistedAt,
      deleteAfter: deleteAfter is _isc.UndefinedSentinel
          ? this.deleteAfter
          : deleteAfter,
      takenDownByStaff: takenDownByStaff is bool?
          ? takenDownByStaff
          : this.takenDownByStaff,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
