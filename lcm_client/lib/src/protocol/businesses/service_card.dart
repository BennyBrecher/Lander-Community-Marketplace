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

abstract class ServiceCard
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ServiceCard._({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.description,
    this.priceNote,
    this.hours,
    this.area,
    required this.ownerId,
    required this.ownerUsername,
    this.ratingAverage,
    required this.ratingCount,
    required this.status,
    required this.createdAt,
  });

  factory ServiceCard({
    required int id,
    required String name,
    required int categoryId,
    required String description,
    String? priceNote,
    String? hours,
    String? area,
    required int ownerId,
    required String ownerUsername,
    double? ratingAverage,
    required int ratingCount,
    required _ivw3jc13.ServiceStatus status,
    required DateTime createdAt,
  }) = _ServiceCardImpl;

  factory ServiceCard.fromJson(Map<String, dynamic> jsonSerialization) {
    return ServiceCard(
      id: jsonSerialization['id'] as int,
      name: jsonSerialization['name'] as String,
      categoryId: jsonSerialization['categoryId'] as int,
      description: jsonSerialization['description'] as String,
      priceNote: jsonSerialization['priceNote'] as String?,
      hours: jsonSerialization['hours'] as String?,
      area: jsonSerialization['area'] as String?,
      ownerId: jsonSerialization['ownerId'] as int,
      ownerUsername: jsonSerialization['ownerUsername'] as String,
      ratingAverage: (jsonSerialization['ratingAverage'] as num?)?.toDouble(),
      ratingCount: jsonSerialization['ratingCount'] as int,
      status: _ivw3jc13.ServiceStatus.fromJson(
        (jsonSerialization['status'] as String),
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

  int ownerId;

  String ownerUsername;

  double? ratingAverage;

  int ratingCount;

  _ivw3jc13.ServiceStatus status;

  DateTime createdAt;

  /// Returns a shallow copy of this [ServiceCard]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ServiceCard copyWith({
    int? id,
    String? name,
    int? categoryId,
    String? description,
    String? priceNote,
    String? hours,
    String? area,
    int? ownerId,
    String? ownerUsername,
    double? ratingAverage,
    int? ratingCount,
    _ivw3jc13.ServiceStatus? status,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ServiceCard',
      'id': id,
      'name': name,
      'categoryId': categoryId,
      'description': description,
      if (priceNote != null) 'priceNote': priceNote,
      if (hours != null) 'hours': hours,
      if (area != null) 'area': area,
      'ownerId': ownerId,
      'ownerUsername': ownerUsername,
      if (ratingAverage != null) 'ratingAverage': ratingAverage,
      'ratingCount': ratingCount,
      'status': status.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ServiceCard',
      'id': id,
      'name': name,
      'categoryId': categoryId,
      'description': description,
      if (priceNote != null) 'priceNote': priceNote,
      if (hours != null) 'hours': hours,
      if (area != null) 'area': area,
      'ownerId': ownerId,
      'ownerUsername': ownerUsername,
      if (ratingAverage != null) 'ratingAverage': ratingAverage,
      'ratingCount': ratingCount,
      'status': status.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ServiceCardImpl extends ServiceCard {
  _ServiceCardImpl({
    required int id,
    required String name,
    required int categoryId,
    required String description,
    String? priceNote,
    String? hours,
    String? area,
    required int ownerId,
    required String ownerUsername,
    double? ratingAverage,
    required int ratingCount,
    required _ivw3jc13.ServiceStatus status,
    required DateTime createdAt,
  }) : super._(
         id: id,
         name: name,
         categoryId: categoryId,
         description: description,
         priceNote: priceNote,
         hours: hours,
         area: area,
         ownerId: ownerId,
         ownerUsername: ownerUsername,
         ratingAverage: ratingAverage,
         ratingCount: ratingCount,
         status: status,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [ServiceCard]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ServiceCard copyWith({
    int? id,
    String? name,
    int? categoryId,
    String? description,
    Object? priceNote = _Undefined,
    Object? hours = _Undefined,
    Object? area = _Undefined,
    int? ownerId,
    String? ownerUsername,
    Object? ratingAverage = _Undefined,
    int? ratingCount,
    _ivw3jc13.ServiceStatus? status,
    DateTime? createdAt,
  }) {
    return ServiceCard(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      description: description ?? this.description,
      priceNote: priceNote is String? ? priceNote : this.priceNote,
      hours: hours is String? ? hours : this.hours,
      area: area is String? ? area : this.area,
      ownerId: ownerId ?? this.ownerId,
      ownerUsername: ownerUsername ?? this.ownerUsername,
      ratingAverage: ratingAverage is double?
          ? ratingAverage
          : this.ratingAverage,
      ratingCount: ratingCount ?? this.ratingCount,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
