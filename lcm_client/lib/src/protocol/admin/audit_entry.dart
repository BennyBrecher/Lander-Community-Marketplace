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

abstract class AuditEntry
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AuditEntry._({
    required this.id,
    required this.at,
    required this.actorName,
    required this.action,
    this.targetKind,
    this.targetId,
    this.collegeName,
    this.detail,
  });

  factory AuditEntry({
    required int id,
    required DateTime at,
    required String actorName,
    required String action,
    String? targetKind,
    int? targetId,
    String? collegeName,
    String? detail,
  }) = _AuditEntryImpl;

  factory AuditEntry.fromJson(Map<String, dynamic> jsonSerialization) {
    return AuditEntry(
      id: jsonSerialization['id'] as int,
      at: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['at']),
      actorName: jsonSerialization['actorName'] as String,
      action: jsonSerialization['action'] as String,
      targetKind: jsonSerialization['targetKind'] as String?,
      targetId: jsonSerialization['targetId'] as int?,
      collegeName: jsonSerialization['collegeName'] as String?,
      detail: jsonSerialization['detail'] as String?,
    );
  }

  int id;

  DateTime at;

  String actorName;

  String action;

  String? targetKind;

  int? targetId;

  String? collegeName;

  String? detail;

  /// Returns a shallow copy of this [AuditEntry]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AuditEntry copyWith({
    int? id,
    DateTime? at,
    String? actorName,
    String? action,
    String? targetKind,
    int? targetId,
    String? collegeName,
    String? detail,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AuditEntry',
      'id': id,
      'at': at.toJson(),
      'actorName': actorName,
      'action': action,
      if (targetKind != null) 'targetKind': targetKind,
      if (targetId != null) 'targetId': targetId,
      if (collegeName != null) 'collegeName': collegeName,
      if (detail != null) 'detail': detail,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AuditEntry',
      'id': id,
      'at': at.toJson(),
      'actorName': actorName,
      'action': action,
      if (targetKind != null) 'targetKind': targetKind,
      if (targetId != null) 'targetId': targetId,
      if (collegeName != null) 'collegeName': collegeName,
      if (detail != null) 'detail': detail,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AuditEntryImpl extends AuditEntry {
  _AuditEntryImpl({
    required int id,
    required DateTime at,
    required String actorName,
    required String action,
    String? targetKind,
    int? targetId,
    String? collegeName,
    String? detail,
  }) : super._(
         id: id,
         at: at,
         actorName: actorName,
         action: action,
         targetKind: targetKind,
         targetId: targetId,
         collegeName: collegeName,
         detail: detail,
       );

  /// Returns a shallow copy of this [AuditEntry]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AuditEntry copyWith({
    int? id,
    DateTime? at,
    String? actorName,
    String? action,
    Object? targetKind = _Undefined,
    Object? targetId = _Undefined,
    Object? collegeName = _Undefined,
    Object? detail = _Undefined,
  }) {
    return AuditEntry(
      id: id ?? this.id,
      at: at ?? this.at,
      actorName: actorName ?? this.actorName,
      action: action ?? this.action,
      targetKind: targetKind is String? ? targetKind : this.targetKind,
      targetId: targetId is int? ? targetId : this.targetId,
      collegeName: collegeName is String? ? collegeName : this.collegeName,
      detail: detail is String? ? detail : this.detail,
    );
  }
}
