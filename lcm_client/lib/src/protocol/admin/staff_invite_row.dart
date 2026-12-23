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
import '../admin/staff_invite_status.dart' as _i1ysgnec;

abstract class StaffInviteRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  StaffInviteRow._({
    required this.id,
    required this.collegeId,
    required this.collegeName,
    required this.name,
    required this.email,
    required this.status,
    required this.invitedByName,
    required this.createdAt,
    required this.expiresAt,
    this.lastSentAt,
    required this.sendCount,
    this.acceptedAt,
    this.revokedAt,
  });

  factory StaffInviteRow({
    required int id,
    required int collegeId,
    required String collegeName,
    required String name,
    required String email,
    required _i1ysgnec.StaffInviteStatus status,
    required String invitedByName,
    required DateTime createdAt,
    required DateTime expiresAt,
    DateTime? lastSentAt,
    required int sendCount,
    DateTime? acceptedAt,
    DateTime? revokedAt,
  }) = _StaffInviteRowImpl;

  factory StaffInviteRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return StaffInviteRow(
      id: jsonSerialization['id'] as int,
      collegeId: jsonSerialization['collegeId'] as int,
      collegeName: jsonSerialization['collegeName'] as String,
      name: jsonSerialization['name'] as String,
      email: jsonSerialization['email'] as String,
      status: _i1ysgnec.StaffInviteStatus.fromJson(
        (jsonSerialization['status'] as String),
      ),
      invitedByName: jsonSerialization['invitedByName'] as String,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      expiresAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['expiresAt'],
      ),
      lastSentAt: jsonSerialization['lastSentAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['lastSentAt'],
            ),
      sendCount: jsonSerialization['sendCount'] as int,
      acceptedAt: jsonSerialization['acceptedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['acceptedAt'],
            ),
      revokedAt: jsonSerialization['revokedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['revokedAt']),
    );
  }

  int id;

  int collegeId;

  String collegeName;

  String name;

  String email;

  _i1ysgnec.StaffInviteStatus status;

  String invitedByName;

  DateTime createdAt;

  DateTime expiresAt;

  DateTime? lastSentAt;

  int sendCount;

  DateTime? acceptedAt;

  DateTime? revokedAt;

  /// Returns a shallow copy of this [StaffInviteRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  StaffInviteRow copyWith({
    int? id,
    int? collegeId,
    String? collegeName,
    String? name,
    String? email,
    _i1ysgnec.StaffInviteStatus? status,
    String? invitedByName,
    DateTime? createdAt,
    DateTime? expiresAt,
    DateTime? lastSentAt = const _isc.$UndefinedDateTime(),
    int? sendCount,
    DateTime? acceptedAt = const _isc.$UndefinedDateTime(),
    DateTime? revokedAt = const _isc.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'StaffInviteRow',
      'id': id,
      'collegeId': collegeId,
      'collegeName': collegeName,
      'name': name,
      'email': email,
      'status': status.toJson(),
      'invitedByName': invitedByName,
      'createdAt': createdAt.toJson(),
      'expiresAt': expiresAt.toJson(),
      if (lastSentAt != null) 'lastSentAt': lastSentAt?.toJson(),
      'sendCount': sendCount,
      if (acceptedAt != null) 'acceptedAt': acceptedAt?.toJson(),
      if (revokedAt != null) 'revokedAt': revokedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'StaffInviteRow',
      'id': id,
      'collegeId': collegeId,
      'collegeName': collegeName,
      'name': name,
      'email': email,
      'status': status.toJson(),
      'invitedByName': invitedByName,
      'createdAt': createdAt.toJson(),
      'expiresAt': expiresAt.toJson(),
      if (lastSentAt != null) 'lastSentAt': lastSentAt?.toJson(),
      'sendCount': sendCount,
      if (acceptedAt != null) 'acceptedAt': acceptedAt?.toJson(),
      if (revokedAt != null) 'revokedAt': revokedAt?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _StaffInviteRowImpl extends StaffInviteRow {
  _StaffInviteRowImpl({
    required int id,
    required int collegeId,
    required String collegeName,
    required String name,
    required String email,
    required _i1ysgnec.StaffInviteStatus status,
    required String invitedByName,
    required DateTime createdAt,
    required DateTime expiresAt,
    DateTime? lastSentAt,
    required int sendCount,
    DateTime? acceptedAt,
    DateTime? revokedAt,
  }) : super._(
         id: id,
         collegeId: collegeId,
         collegeName: collegeName,
         name: name,
         email: email,
         status: status,
         invitedByName: invitedByName,
         createdAt: createdAt,
         expiresAt: expiresAt,
         lastSentAt: lastSentAt,
         sendCount: sendCount,
         acceptedAt: acceptedAt,
         revokedAt: revokedAt,
       );

  /// Returns a shallow copy of this [StaffInviteRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  StaffInviteRow copyWith({
    int? id,
    int? collegeId,
    String? collegeName,
    String? name,
    String? email,
    _i1ysgnec.StaffInviteStatus? status,
    String? invitedByName,
    DateTime? createdAt,
    DateTime? expiresAt,
    DateTime? lastSentAt = const _isc.$UndefinedDateTime(),
    int? sendCount,
    DateTime? acceptedAt = const _isc.$UndefinedDateTime(),
    DateTime? revokedAt = const _isc.$UndefinedDateTime(),
  }) {
    return StaffInviteRow(
      id: id ?? this.id,
      collegeId: collegeId ?? this.collegeId,
      collegeName: collegeName ?? this.collegeName,
      name: name ?? this.name,
      email: email ?? this.email,
      status: status ?? this.status,
      invitedByName: invitedByName ?? this.invitedByName,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      lastSentAt: lastSentAt is _isc.UndefinedSentinel
          ? this.lastSentAt
          : lastSentAt,
      sendCount: sendCount ?? this.sendCount,
      acceptedAt: acceptedAt is _isc.UndefinedSentinel
          ? this.acceptedAt
          : acceptedAt,
      revokedAt: revokedAt is _isc.UndefinedSentinel
          ? this.revokedAt
          : revokedAt,
    );
  }
}
