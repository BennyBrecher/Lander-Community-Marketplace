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

abstract class ReviewServiceRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ReviewServiceRow._({
    required this.id,
    required this.name,
    required this.description,
    required this.ownerUsername,
    required this.collegeId,
    required this.collegeName,
    required this.categoryName,
    required this.createdAt,
    this.priceNote,
    this.hours,
    this.area,
    this.contactNote,
  });

  factory ReviewServiceRow({
    required int id,
    required String name,
    required String description,
    required String ownerUsername,
    required int collegeId,
    required String collegeName,
    required String categoryName,
    required DateTime createdAt,
    String? priceNote,
    String? hours,
    String? area,
    String? contactNote,
  }) = _ReviewServiceRowImpl;

  factory ReviewServiceRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return ReviewServiceRow(
      id: jsonSerialization['id'] as int,
      name: jsonSerialization['name'] as String,
      description: jsonSerialization['description'] as String,
      ownerUsername: jsonSerialization['ownerUsername'] as String,
      collegeId: jsonSerialization['collegeId'] as int,
      collegeName: jsonSerialization['collegeName'] as String,
      categoryName: jsonSerialization['categoryName'] as String,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      priceNote: jsonSerialization['priceNote'] as String?,
      hours: jsonSerialization['hours'] as String?,
      area: jsonSerialization['area'] as String?,
      contactNote: jsonSerialization['contactNote'] as String?,
    );
  }

  int id;

  String name;

  String description;

  String ownerUsername;

  int collegeId;

  String collegeName;

  String categoryName;

  DateTime createdAt;

  String? priceNote;

  String? hours;

  String? area;

  String? contactNote;

  /// Returns a shallow copy of this [ReviewServiceRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ReviewServiceRow copyWith({
    int? id,
    String? name,
    String? description,
    String? ownerUsername,
    int? collegeId,
    String? collegeName,
    String? categoryName,
    DateTime? createdAt,
    String? priceNote,
    String? hours,
    String? area,
    String? contactNote,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ReviewServiceRow',
      'id': id,
      'name': name,
      'description': description,
      'ownerUsername': ownerUsername,
      'collegeId': collegeId,
      'collegeName': collegeName,
      'categoryName': categoryName,
      'createdAt': createdAt.toJson(),
      if (priceNote != null) 'priceNote': priceNote,
      if (hours != null) 'hours': hours,
      if (area != null) 'area': area,
      if (contactNote != null) 'contactNote': contactNote,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ReviewServiceRow',
      'id': id,
      'name': name,
      'description': description,
      'ownerUsername': ownerUsername,
      'collegeId': collegeId,
      'collegeName': collegeName,
      'categoryName': categoryName,
      'createdAt': createdAt.toJson(),
      if (priceNote != null) 'priceNote': priceNote,
      if (hours != null) 'hours': hours,
      if (area != null) 'area': area,
      if (contactNote != null) 'contactNote': contactNote,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ReviewServiceRowImpl extends ReviewServiceRow {
  _ReviewServiceRowImpl({
    required int id,
    required String name,
    required String description,
    required String ownerUsername,
    required int collegeId,
    required String collegeName,
    required String categoryName,
    required DateTime createdAt,
    String? priceNote,
    String? hours,
    String? area,
    String? contactNote,
  }) : super._(
         id: id,
         name: name,
         description: description,
         ownerUsername: ownerUsername,
         collegeId: collegeId,
         collegeName: collegeName,
         categoryName: categoryName,
         createdAt: createdAt,
         priceNote: priceNote,
         hours: hours,
         area: area,
         contactNote: contactNote,
       );

  /// Returns a shallow copy of this [ReviewServiceRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ReviewServiceRow copyWith({
    int? id,
    String? name,
    String? description,
    String? ownerUsername,
    int? collegeId,
    String? collegeName,
    String? categoryName,
    DateTime? createdAt,
    Object? priceNote = _Undefined,
    Object? hours = _Undefined,
    Object? area = _Undefined,
    Object? contactNote = _Undefined,
  }) {
    return ReviewServiceRow(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      ownerUsername: ownerUsername ?? this.ownerUsername,
      collegeId: collegeId ?? this.collegeId,
      collegeName: collegeName ?? this.collegeName,
      categoryName: categoryName ?? this.categoryName,
      createdAt: createdAt ?? this.createdAt,
      priceNote: priceNote is String? ? priceNote : this.priceNote,
      hours: hours is String? ? hours : this.hours,
      area: area is String? ? area : this.area,
      contactNote: contactNote is String? ? contactNote : this.contactNote,
    );
  }
}
