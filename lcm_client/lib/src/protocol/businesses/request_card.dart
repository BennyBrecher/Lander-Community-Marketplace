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
import '../listings/category_kind.dart' as _i8fxw2h0;

abstract class RequestCard
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RequestCard._({
    required this.id,
    required this.title,
    required this.details,
    required this.budgetCents,
    required this.categoryId,
    required this.categoryKind,
    required this.requesterId,
    required this.requesterUsername,
    required this.status,
    required this.claimCount,
    required this.createdAt,
    required this.expiresAt,
  });

  factory RequestCard({
    required int id,
    required String title,
    required String details,
    required int budgetCents,
    required int categoryId,
    required _i8fxw2h0.CategoryKind categoryKind,
    required int requesterId,
    required String requesterUsername,
    required _ism5fxxf.LookingForStatus status,
    required int claimCount,
    required DateTime createdAt,
    required DateTime expiresAt,
  }) = _RequestCardImpl;

  factory RequestCard.fromJson(Map<String, dynamic> jsonSerialization) {
    return RequestCard(
      id: jsonSerialization['id'] as int,
      title: jsonSerialization['title'] as String,
      details: jsonSerialization['details'] as String,
      budgetCents: jsonSerialization['budgetCents'] as int,
      categoryId: jsonSerialization['categoryId'] as int,
      categoryKind: _i8fxw2h0.CategoryKind.fromJson(
        (jsonSerialization['categoryKind'] as String),
      ),
      requesterId: jsonSerialization['requesterId'] as int,
      requesterUsername: jsonSerialization['requesterUsername'] as String,
      status: _ism5fxxf.LookingForStatus.fromJson(
        (jsonSerialization['status'] as String),
      ),
      claimCount: jsonSerialization['claimCount'] as int,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      expiresAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['expiresAt'],
      ),
    );
  }

  int id;

  String title;

  String details;

  int budgetCents;

  int categoryId;

  _i8fxw2h0.CategoryKind categoryKind;

  int requesterId;

  String requesterUsername;

  _ism5fxxf.LookingForStatus status;

  int claimCount;

  DateTime createdAt;

  DateTime expiresAt;

  /// Returns a shallow copy of this [RequestCard]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RequestCard copyWith({
    int? id,
    String? title,
    String? details,
    int? budgetCents,
    int? categoryId,
    _i8fxw2h0.CategoryKind? categoryKind,
    int? requesterId,
    String? requesterUsername,
    _ism5fxxf.LookingForStatus? status,
    int? claimCount,
    DateTime? createdAt,
    DateTime? expiresAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RequestCard',
      'id': id,
      'title': title,
      'details': details,
      'budgetCents': budgetCents,
      'categoryId': categoryId,
      'categoryKind': categoryKind.toJson(),
      'requesterId': requesterId,
      'requesterUsername': requesterUsername,
      'status': status.toJson(),
      'claimCount': claimCount,
      'createdAt': createdAt.toJson(),
      'expiresAt': expiresAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RequestCard',
      'id': id,
      'title': title,
      'details': details,
      'budgetCents': budgetCents,
      'categoryId': categoryId,
      'categoryKind': categoryKind.toJson(),
      'requesterId': requesterId,
      'requesterUsername': requesterUsername,
      'status': status.toJson(),
      'claimCount': claimCount,
      'createdAt': createdAt.toJson(),
      'expiresAt': expiresAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _RequestCardImpl extends RequestCard {
  _RequestCardImpl({
    required int id,
    required String title,
    required String details,
    required int budgetCents,
    required int categoryId,
    required _i8fxw2h0.CategoryKind categoryKind,
    required int requesterId,
    required String requesterUsername,
    required _ism5fxxf.LookingForStatus status,
    required int claimCount,
    required DateTime createdAt,
    required DateTime expiresAt,
  }) : super._(
         id: id,
         title: title,
         details: details,
         budgetCents: budgetCents,
         categoryId: categoryId,
         categoryKind: categoryKind,
         requesterId: requesterId,
         requesterUsername: requesterUsername,
         status: status,
         claimCount: claimCount,
         createdAt: createdAt,
         expiresAt: expiresAt,
       );

  /// Returns a shallow copy of this [RequestCard]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RequestCard copyWith({
    int? id,
    String? title,
    String? details,
    int? budgetCents,
    int? categoryId,
    _i8fxw2h0.CategoryKind? categoryKind,
    int? requesterId,
    String? requesterUsername,
    _ism5fxxf.LookingForStatus? status,
    int? claimCount,
    DateTime? createdAt,
    DateTime? expiresAt,
  }) {
    return RequestCard(
      id: id ?? this.id,
      title: title ?? this.title,
      details: details ?? this.details,
      budgetCents: budgetCents ?? this.budgetCents,
      categoryId: categoryId ?? this.categoryId,
      categoryKind: categoryKind ?? this.categoryKind,
      requesterId: requesterId ?? this.requesterId,
      requesterUsername: requesterUsername ?? this.requesterUsername,
      status: status ?? this.status,
      claimCount: claimCount ?? this.claimCount,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }
}
