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
import '../notifications/notification_kind.dart' as _i3vvuwh4;
import '../notifications/notification_subject_kind.dart' as _ihhhn8yx;

abstract class NotificationView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  NotificationView._({
    required this.id,
    required this.kind,
    required this.subjectKind,
    required this.subjectId,
    this.actorId,
    this.actorUsername,
    required this.createdAt,
    this.readAt,
  });

  factory NotificationView({
    required int id,
    required _i3vvuwh4.NotificationKind kind,
    required _ihhhn8yx.NotificationSubjectKind subjectKind,
    required int subjectId,
    int? actorId,
    String? actorUsername,
    required DateTime createdAt,
    DateTime? readAt,
  }) = _NotificationViewImpl;

  factory NotificationView.fromJson(Map<String, dynamic> jsonSerialization) {
    return NotificationView(
      id: jsonSerialization['id'] as int,
      kind: _i3vvuwh4.NotificationKind.fromJson(
        (jsonSerialization['kind'] as String),
      ),
      subjectKind: _ihhhn8yx.NotificationSubjectKind.fromJson(
        (jsonSerialization['subjectKind'] as String),
      ),
      subjectId: jsonSerialization['subjectId'] as int,
      actorId: jsonSerialization['actorId'] as int?,
      actorUsername: jsonSerialization['actorUsername'] as String?,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      readAt: jsonSerialization['readAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['readAt']),
    );
  }

  int id;

  _i3vvuwh4.NotificationKind kind;

  _ihhhn8yx.NotificationSubjectKind subjectKind;

  int subjectId;

  int? actorId;

  String? actorUsername;

  DateTime createdAt;

  DateTime? readAt;

  /// Returns a shallow copy of this [NotificationView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  NotificationView copyWith({
    int? id,
    _i3vvuwh4.NotificationKind? kind,
    _ihhhn8yx.NotificationSubjectKind? subjectKind,
    int? subjectId,
    int? actorId,
    String? actorUsername,
    DateTime? createdAt,
    DateTime? readAt = const _isc.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NotificationView',
      'id': id,
      'kind': kind.toJson(),
      'subjectKind': subjectKind.toJson(),
      'subjectId': subjectId,
      if (actorId != null) 'actorId': actorId,
      if (actorUsername != null) 'actorUsername': actorUsername,
      'createdAt': createdAt.toJson(),
      if (readAt != null) 'readAt': readAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'NotificationView',
      'id': id,
      'kind': kind.toJson(),
      'subjectKind': subjectKind.toJson(),
      'subjectId': subjectId,
      if (actorId != null) 'actorId': actorId,
      if (actorUsername != null) 'actorUsername': actorUsername,
      'createdAt': createdAt.toJson(),
      if (readAt != null) 'readAt': readAt?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _NotificationViewImpl extends NotificationView {
  _NotificationViewImpl({
    required int id,
    required _i3vvuwh4.NotificationKind kind,
    required _ihhhn8yx.NotificationSubjectKind subjectKind,
    required int subjectId,
    int? actorId,
    String? actorUsername,
    required DateTime createdAt,
    DateTime? readAt,
  }) : super._(
         id: id,
         kind: kind,
         subjectKind: subjectKind,
         subjectId: subjectId,
         actorId: actorId,
         actorUsername: actorUsername,
         createdAt: createdAt,
         readAt: readAt,
       );

  /// Returns a shallow copy of this [NotificationView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  NotificationView copyWith({
    int? id,
    _i3vvuwh4.NotificationKind? kind,
    _ihhhn8yx.NotificationSubjectKind? subjectKind,
    int? subjectId,
    Object? actorId = _Undefined,
    Object? actorUsername = _Undefined,
    DateTime? createdAt,
    DateTime? readAt = const _isc.$UndefinedDateTime(),
  }) {
    return NotificationView(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      subjectKind: subjectKind ?? this.subjectKind,
      subjectId: subjectId ?? this.subjectId,
      actorId: actorId is int? ? actorId : this.actorId,
      actorUsername: actorUsername is String?
          ? actorUsername
          : this.actorUsername,
      createdAt: createdAt ?? this.createdAt,
      readAt: readAt is _isc.UndefinedSentinel ? this.readAt : readAt,
    );
  }
}
