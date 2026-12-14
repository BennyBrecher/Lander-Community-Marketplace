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
import '../businesses/looking_for_status.dart' as _ism5fxxf;

abstract class AdminRequestRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AdminRequestRow._({
    required this.id,
    required this.title,
    required this.collegeId,
    required this.collegeName,
    required this.requesterId,
    required this.requesterUsername,
    required this.categoryName,
    required this.status,
    this.budgetCents,
    required this.claims,
    required this.conversations,
    required this.expiresAt,
    required this.createdAt,
  });

  factory AdminRequestRow({
    required int id,
    required String title,
    required int collegeId,
    required String collegeName,
    required int requesterId,
    required String requesterUsername,
    required String categoryName,
    required _ism5fxxf.LookingForStatus status,
    int? budgetCents,
    required int claims,
    required int conversations,
    required DateTime expiresAt,
    required DateTime createdAt,
  }) = _AdminRequestRowImpl;

  factory AdminRequestRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminRequestRow(
      id: jsonSerialization['id'] as int,
      title: jsonSerialization['title'] as String,
      collegeId: jsonSerialization['collegeId'] as int,
      collegeName: jsonSerialization['collegeName'] as String,
      requesterId: jsonSerialization['requesterId'] as int,
      requesterUsername: jsonSerialization['requesterUsername'] as String,
      categoryName: jsonSerialization['categoryName'] as String,
      status: _ism5fxxf.LookingForStatus.fromJson(
        (jsonSerialization['status'] as String),
      ),
      budgetCents: jsonSerialization['budgetCents'] as int?,
      claims: jsonSerialization['claims'] as int,
      conversations: jsonSerialization['conversations'] as int,
      expiresAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['expiresAt'],
      ),
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  int id;

  String title;

  int collegeId;

  String collegeName;

  int requesterId;

  String requesterUsername;

  String categoryName;

  _ism5fxxf.LookingForStatus status;

  int? budgetCents;

  int claims;

  int conversations;

  DateTime expiresAt;

  DateTime createdAt;

  /// Returns a shallow copy of this [AdminRequestRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AdminRequestRow copyWith({
    int? id,
    String? title,
    int? collegeId,
    String? collegeName,
    int? requesterId,
    String? requesterUsername,
    String? categoryName,
    _ism5fxxf.LookingForStatus? status,
    int? budgetCents,
    int? claims,
    int? conversations,
    DateTime? expiresAt,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminRequestRow',
      'id': id,
      'title': title,
      'collegeId': collegeId,
      'collegeName': collegeName,
      'requesterId': requesterId,
      'requesterUsername': requesterUsername,
      'categoryName': categoryName,
      'status': status.toJson(),
      if (budgetCents != null) 'budgetCents': budgetCents,
      'claims': claims,
      'conversations': conversations,
      'expiresAt': expiresAt.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminRequestRow',
      'id': id,
      'title': title,
      'collegeId': collegeId,
      'collegeName': collegeName,
      'requesterId': requesterId,
      'requesterUsername': requesterUsername,
      'categoryName': categoryName,
      'status': status.toJson(),
      if (budgetCents != null) 'budgetCents': budgetCents,
      'claims': claims,
      'conversations': conversations,
      'expiresAt': expiresAt.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AdminRequestRowImpl extends AdminRequestRow {
  _AdminRequestRowImpl({
    required int id,
    required String title,
    required int collegeId,
    required String collegeName,
    required int requesterId,
    required String requesterUsername,
    required String categoryName,
    required _ism5fxxf.LookingForStatus status,
    int? budgetCents,
    required int claims,
    required int conversations,
    required DateTime expiresAt,
    required DateTime createdAt,
  }) : super._(
         id: id,
         title: title,
         collegeId: collegeId,
         collegeName: collegeName,
         requesterId: requesterId,
         requesterUsername: requesterUsername,
         categoryName: categoryName,
         status: status,
         budgetCents: budgetCents,
         claims: claims,
         conversations: conversations,
         expiresAt: expiresAt,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [AdminRequestRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AdminRequestRow copyWith({
    int? id,
    String? title,
    int? collegeId,
    String? collegeName,
    int? requesterId,
    String? requesterUsername,
    String? categoryName,
    _ism5fxxf.LookingForStatus? status,
    Object? budgetCents = _Undefined,
    int? claims,
    int? conversations,
    DateTime? expiresAt,
    DateTime? createdAt,
  }) {
    return AdminRequestRow(
      id: id ?? this.id,
      title: title ?? this.title,
      collegeId: collegeId ?? this.collegeId,
      collegeName: collegeName ?? this.collegeName,
      requesterId: requesterId ?? this.requesterId,
      requesterUsername: requesterUsername ?? this.requesterUsername,
      categoryName: categoryName ?? this.categoryName,
      status: status ?? this.status,
      budgetCents: budgetCents is int? ? budgetCents : this.budgetCents,
      claims: claims ?? this.claims,
      conversations: conversations ?? this.conversations,
      expiresAt: expiresAt ?? this.expiresAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
