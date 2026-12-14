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

abstract class AdminServiceRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AdminServiceRow._({
    required this.id,
    required this.name,
    required this.collegeId,
    required this.collegeName,
    required this.ownerId,
    required this.ownerUsername,
    required this.categoryName,
    required this.status,
    required this.conversations,
    this.reviewNote,
    this.unlistedAt,
    required this.createdAt,
  });

  factory AdminServiceRow({
    required int id,
    required String name,
    required int collegeId,
    required String collegeName,
    required int ownerId,
    required String ownerUsername,
    required String categoryName,
    required _ivw3jc13.ServiceStatus status,
    required int conversations,
    String? reviewNote,
    DateTime? unlistedAt,
    required DateTime createdAt,
  }) = _AdminServiceRowImpl;

  factory AdminServiceRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminServiceRow(
      id: jsonSerialization['id'] as int,
      name: jsonSerialization['name'] as String,
      collegeId: jsonSerialization['collegeId'] as int,
      collegeName: jsonSerialization['collegeName'] as String,
      ownerId: jsonSerialization['ownerId'] as int,
      ownerUsername: jsonSerialization['ownerUsername'] as String,
      categoryName: jsonSerialization['categoryName'] as String,
      status: _ivw3jc13.ServiceStatus.fromJson(
        (jsonSerialization['status'] as String),
      ),
      conversations: jsonSerialization['conversations'] as int,
      reviewNote: jsonSerialization['reviewNote'] as String?,
      unlistedAt: jsonSerialization['unlistedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['unlistedAt'],
            ),
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  int id;

  String name;

  int collegeId;

  String collegeName;

  int ownerId;

  String ownerUsername;

  String categoryName;

  _ivw3jc13.ServiceStatus status;

  int conversations;

  String? reviewNote;

  DateTime? unlistedAt;

  DateTime createdAt;

  /// Returns a shallow copy of this [AdminServiceRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AdminServiceRow copyWith({
    int? id,
    String? name,
    int? collegeId,
    String? collegeName,
    int? ownerId,
    String? ownerUsername,
    String? categoryName,
    _ivw3jc13.ServiceStatus? status,
    int? conversations,
    String? reviewNote,
    DateTime? unlistedAt = const _isc.$UndefinedDateTime(),
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminServiceRow',
      'id': id,
      'name': name,
      'collegeId': collegeId,
      'collegeName': collegeName,
      'ownerId': ownerId,
      'ownerUsername': ownerUsername,
      'categoryName': categoryName,
      'status': status.toJson(),
      'conversations': conversations,
      if (reviewNote != null) 'reviewNote': reviewNote,
      if (unlistedAt != null) 'unlistedAt': unlistedAt?.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminServiceRow',
      'id': id,
      'name': name,
      'collegeId': collegeId,
      'collegeName': collegeName,
      'ownerId': ownerId,
      'ownerUsername': ownerUsername,
      'categoryName': categoryName,
      'status': status.toJson(),
      'conversations': conversations,
      if (reviewNote != null) 'reviewNote': reviewNote,
      if (unlistedAt != null) 'unlistedAt': unlistedAt?.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AdminServiceRowImpl extends AdminServiceRow {
  _AdminServiceRowImpl({
    required int id,
    required String name,
    required int collegeId,
    required String collegeName,
    required int ownerId,
    required String ownerUsername,
    required String categoryName,
    required _ivw3jc13.ServiceStatus status,
    required int conversations,
    String? reviewNote,
    DateTime? unlistedAt,
    required DateTime createdAt,
  }) : super._(
         id: id,
         name: name,
         collegeId: collegeId,
         collegeName: collegeName,
         ownerId: ownerId,
         ownerUsername: ownerUsername,
         categoryName: categoryName,
         status: status,
         conversations: conversations,
         reviewNote: reviewNote,
         unlistedAt: unlistedAt,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [AdminServiceRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AdminServiceRow copyWith({
    int? id,
    String? name,
    int? collegeId,
    String? collegeName,
    int? ownerId,
    String? ownerUsername,
    String? categoryName,
    _ivw3jc13.ServiceStatus? status,
    int? conversations,
    Object? reviewNote = _Undefined,
    DateTime? unlistedAt = const _isc.$UndefinedDateTime(),
    DateTime? createdAt,
  }) {
    return AdminServiceRow(
      id: id ?? this.id,
      name: name ?? this.name,
      collegeId: collegeId ?? this.collegeId,
      collegeName: collegeName ?? this.collegeName,
      ownerId: ownerId ?? this.ownerId,
      ownerUsername: ownerUsername ?? this.ownerUsername,
      categoryName: categoryName ?? this.categoryName,
      status: status ?? this.status,
      conversations: conversations ?? this.conversations,
      reviewNote: reviewNote is String? ? reviewNote : this.reviewNote,
      unlistedAt: unlistedAt is _isc.UndefinedSentinel
          ? this.unlistedAt
          : unlistedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
