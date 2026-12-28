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
import 'package:lcm_client/src/protocol/protocol.dart' as _iuvmid2z;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../listings/auction_view.dart' as _iiwmf1ea;
import '../meals/meal_offer_view.dart' as _i5n2857y;
import '../notifications/notification_kind.dart' as _i3vvuwh4;
import '../notifications/notification_subject_kind.dart' as _ihhhn8yx;

abstract class NotificationView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  NotificationView._({
    required this.id,
    required this.kind,
    required this.subjectKind,
    required this.subjectId,
    this.subjectTitle,
    this.actorId,
    this.actorUsername,
    required this.createdAt,
    this.readAt,
    this.requestId,
    this.requestTitle,
    this.meal,
    this.auction,
    this.conversationId,
    this.subjectEndsAt,
    this.staffReason,
  });

  factory NotificationView({
    required int id,
    required _i3vvuwh4.NotificationKind kind,
    required _ihhhn8yx.NotificationSubjectKind subjectKind,
    required int subjectId,
    String? subjectTitle,
    int? actorId,
    String? actorUsername,
    required DateTime createdAt,
    DateTime? readAt,
    int? requestId,
    String? requestTitle,
    _i5n2857y.MealOfferView? meal,
    _iiwmf1ea.AuctionView? auction,
    int? conversationId,
    DateTime? subjectEndsAt,
    String? staffReason,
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
      subjectTitle: jsonSerialization['subjectTitle'] as String?,
      actorId: jsonSerialization['actorId'] as int?,
      actorUsername: jsonSerialization['actorUsername'] as String?,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      readAt: jsonSerialization['readAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['readAt']),
      requestId: jsonSerialization['requestId'] as int?,
      requestTitle: jsonSerialization['requestTitle'] as String?,
      meal: jsonSerialization['meal'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_i5n2857y.MealOfferView>(
              jsonSerialization['meal'],
            ),
      auction: jsonSerialization['auction'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_iiwmf1ea.AuctionView>(
              jsonSerialization['auction'],
            ),
      conversationId: jsonSerialization['conversationId'] as int?,
      subjectEndsAt: jsonSerialization['subjectEndsAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['subjectEndsAt'],
            ),
      staffReason: jsonSerialization['staffReason'] as String?,
    );
  }

  int id;

  _i3vvuwh4.NotificationKind kind;

  _ihhhn8yx.NotificationSubjectKind subjectKind;

  int subjectId;

  String? subjectTitle;

  int? actorId;

  String? actorUsername;

  DateTime createdAt;

  DateTime? readAt;

  int? requestId;

  String? requestTitle;

  _i5n2857y.MealOfferView? meal;

  _iiwmf1ea.AuctionView? auction;

  int? conversationId;

  DateTime? subjectEndsAt;

  String? staffReason;

  /// Returns a shallow copy of this [NotificationView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  NotificationView copyWith({
    int? id,
    _i3vvuwh4.NotificationKind? kind,
    _ihhhn8yx.NotificationSubjectKind? subjectKind,
    int? subjectId,
    String? subjectTitle,
    int? actorId,
    String? actorUsername,
    DateTime? createdAt,
    DateTime? readAt = const _isc.$UndefinedDateTime(),
    int? requestId,
    String? requestTitle,
    _i5n2857y.MealOfferView? meal = const _UndefinedNotificationView$meal(),
    _iiwmf1ea.AuctionView? auction = const _UndefinedNotificationView$auction(),
    int? conversationId,
    DateTime? subjectEndsAt = const _isc.$UndefinedDateTime(),
    String? staffReason,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NotificationView',
      'id': id,
      'kind': kind.toJson(),
      'subjectKind': subjectKind.toJson(),
      'subjectId': subjectId,
      if (subjectTitle != null) 'subjectTitle': subjectTitle,
      if (actorId != null) 'actorId': actorId,
      if (actorUsername != null) 'actorUsername': actorUsername,
      'createdAt': createdAt.toJson(),
      if (readAt != null) 'readAt': readAt?.toJson(),
      if (requestId != null) 'requestId': requestId,
      if (requestTitle != null) 'requestTitle': requestTitle,
      if (meal != null) 'meal': meal?.toJson(),
      if (auction != null) 'auction': auction?.toJson(),
      if (conversationId != null) 'conversationId': conversationId,
      if (subjectEndsAt != null) 'subjectEndsAt': subjectEndsAt?.toJson(),
      if (staffReason != null) 'staffReason': staffReason,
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
      if (subjectTitle != null) 'subjectTitle': subjectTitle,
      if (actorId != null) 'actorId': actorId,
      if (actorUsername != null) 'actorUsername': actorUsername,
      'createdAt': createdAt.toJson(),
      if (readAt != null) 'readAt': readAt?.toJson(),
      if (requestId != null) 'requestId': requestId,
      if (requestTitle != null) 'requestTitle': requestTitle,
      if (meal != null) 'meal': meal?.toJsonForProtocol(),
      if (auction != null) 'auction': auction?.toJsonForProtocol(),
      if (conversationId != null) 'conversationId': conversationId,
      if (subjectEndsAt != null) 'subjectEndsAt': subjectEndsAt?.toJson(),
      if (staffReason != null) 'staffReason': staffReason,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedNotificationView$meal extends _isc.UndefinedSentinel
    implements _i5n2857y.MealOfferView {
  const _UndefinedNotificationView$meal();
}

class _UndefinedNotificationView$auction extends _isc.UndefinedSentinel
    implements _iiwmf1ea.AuctionView {
  const _UndefinedNotificationView$auction();
}

class _NotificationViewImpl extends NotificationView {
  _NotificationViewImpl({
    required int id,
    required _i3vvuwh4.NotificationKind kind,
    required _ihhhn8yx.NotificationSubjectKind subjectKind,
    required int subjectId,
    String? subjectTitle,
    int? actorId,
    String? actorUsername,
    required DateTime createdAt,
    DateTime? readAt,
    int? requestId,
    String? requestTitle,
    _i5n2857y.MealOfferView? meal,
    _iiwmf1ea.AuctionView? auction,
    int? conversationId,
    DateTime? subjectEndsAt,
    String? staffReason,
  }) : super._(
         id: id,
         kind: kind,
         subjectKind: subjectKind,
         subjectId: subjectId,
         subjectTitle: subjectTitle,
         actorId: actorId,
         actorUsername: actorUsername,
         createdAt: createdAt,
         readAt: readAt,
         requestId: requestId,
         requestTitle: requestTitle,
         meal: meal,
         auction: auction,
         conversationId: conversationId,
         subjectEndsAt: subjectEndsAt,
         staffReason: staffReason,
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
    Object? subjectTitle = _Undefined,
    Object? actorId = _Undefined,
    Object? actorUsername = _Undefined,
    DateTime? createdAt,
    DateTime? readAt = const _isc.$UndefinedDateTime(),
    Object? requestId = _Undefined,
    Object? requestTitle = _Undefined,
    _i5n2857y.MealOfferView? meal = const _UndefinedNotificationView$meal(),
    _iiwmf1ea.AuctionView? auction = const _UndefinedNotificationView$auction(),
    Object? conversationId = _Undefined,
    DateTime? subjectEndsAt = const _isc.$UndefinedDateTime(),
    Object? staffReason = _Undefined,
  }) {
    return NotificationView(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      subjectKind: subjectKind ?? this.subjectKind,
      subjectId: subjectId ?? this.subjectId,
      subjectTitle: subjectTitle is String? ? subjectTitle : this.subjectTitle,
      actorId: actorId is int? ? actorId : this.actorId,
      actorUsername: actorUsername is String?
          ? actorUsername
          : this.actorUsername,
      createdAt: createdAt ?? this.createdAt,
      readAt: readAt is _isc.UndefinedSentinel ? this.readAt : readAt,
      requestId: requestId is int? ? requestId : this.requestId,
      requestTitle: requestTitle is String? ? requestTitle : this.requestTitle,
      meal: meal is _isc.UndefinedSentinel ? this.meal?.copyWith() : meal,
      auction: auction is _isc.UndefinedSentinel
          ? this.auction?.copyWith()
          : auction,
      conversationId: conversationId is int?
          ? conversationId
          : this.conversationId,
      subjectEndsAt: subjectEndsAt is _isc.UndefinedSentinel
          ? this.subjectEndsAt
          : subjectEndsAt,
      staffReason: staffReason is String? ? staffReason : this.staffReason,
    );
  }
}
