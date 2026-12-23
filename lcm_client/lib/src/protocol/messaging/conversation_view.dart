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
import '../messaging/conversation_context_kind.dart' as _iv56mrk0;
import '../messaging/message_kind.dart' as _ic1a4zzs;

abstract class ConversationView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ConversationView._({
    required this.id,
    required this.contextKind,
    required this.contextId,
    this.contextTitle,
    required this.contextAvailable,
    required this.otherStudentId,
    required this.otherUsername,
    required this.lastMessageAt,
    this.lastMessagePreview,
    this.lastMessageSenderId,
    this.lastMessageKind,
    required this.unreadCount,
    this.pinnedAt,
    this.saleListingId,
  });

  factory ConversationView({
    required int id,
    required _iv56mrk0.ConversationContextKind contextKind,
    required int contextId,
    String? contextTitle,
    required bool contextAvailable,
    required int otherStudentId,
    required String otherUsername,
    required DateTime lastMessageAt,
    String? lastMessagePreview,
    int? lastMessageSenderId,
    _ic1a4zzs.MessageKind? lastMessageKind,
    required int unreadCount,
    DateTime? pinnedAt,
    int? saleListingId,
  }) = _ConversationViewImpl;

  factory ConversationView.fromJson(Map<String, dynamic> jsonSerialization) {
    return ConversationView(
      id: jsonSerialization['id'] as int,
      contextKind: _iv56mrk0.ConversationContextKind.fromJson(
        (jsonSerialization['contextKind'] as String),
      ),
      contextId: jsonSerialization['contextId'] as int,
      contextTitle: jsonSerialization['contextTitle'] as String?,
      contextAvailable: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['contextAvailable'],
      ),
      otherStudentId: jsonSerialization['otherStudentId'] as int,
      otherUsername: jsonSerialization['otherUsername'] as String,
      lastMessageAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['lastMessageAt'],
      ),
      lastMessagePreview: jsonSerialization['lastMessagePreview'] as String?,
      lastMessageSenderId: jsonSerialization['lastMessageSenderId'] as int?,
      lastMessageKind: jsonSerialization['lastMessageKind'] == null
          ? null
          : _ic1a4zzs.MessageKind.fromJson(
              (jsonSerialization['lastMessageKind'] as String),
            ),
      unreadCount: jsonSerialization['unreadCount'] as int,
      pinnedAt: jsonSerialization['pinnedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['pinnedAt']),
      saleListingId: jsonSerialization['saleListingId'] as int?,
    );
  }

  int id;

  _iv56mrk0.ConversationContextKind contextKind;

  int contextId;

  String? contextTitle;

  bool contextAvailable;

  int otherStudentId;

  String otherUsername;

  DateTime lastMessageAt;

  String? lastMessagePreview;

  int? lastMessageSenderId;

  _ic1a4zzs.MessageKind? lastMessageKind;

  int unreadCount;

  DateTime? pinnedAt;

  int? saleListingId;

  /// Returns a shallow copy of this [ConversationView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ConversationView copyWith({
    int? id,
    _iv56mrk0.ConversationContextKind? contextKind,
    int? contextId,
    String? contextTitle,
    bool? contextAvailable,
    int? otherStudentId,
    String? otherUsername,
    DateTime? lastMessageAt,
    String? lastMessagePreview,
    int? lastMessageSenderId,
    _ic1a4zzs.MessageKind? lastMessageKind,
    int? unreadCount,
    DateTime? pinnedAt = const _isc.$UndefinedDateTime(),
    int? saleListingId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ConversationView',
      'id': id,
      'contextKind': contextKind.toJson(),
      'contextId': contextId,
      if (contextTitle != null) 'contextTitle': contextTitle,
      'contextAvailable': contextAvailable,
      'otherStudentId': otherStudentId,
      'otherUsername': otherUsername,
      'lastMessageAt': lastMessageAt.toJson(),
      if (lastMessagePreview != null) 'lastMessagePreview': lastMessagePreview,
      if (lastMessageSenderId != null)
        'lastMessageSenderId': lastMessageSenderId,
      if (lastMessageKind != null) 'lastMessageKind': lastMessageKind?.toJson(),
      'unreadCount': unreadCount,
      if (pinnedAt != null) 'pinnedAt': pinnedAt?.toJson(),
      if (saleListingId != null) 'saleListingId': saleListingId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ConversationView',
      'id': id,
      'contextKind': contextKind.toJson(),
      'contextId': contextId,
      if (contextTitle != null) 'contextTitle': contextTitle,
      'contextAvailable': contextAvailable,
      'otherStudentId': otherStudentId,
      'otherUsername': otherUsername,
      'lastMessageAt': lastMessageAt.toJson(),
      if (lastMessagePreview != null) 'lastMessagePreview': lastMessagePreview,
      if (lastMessageSenderId != null)
        'lastMessageSenderId': lastMessageSenderId,
      if (lastMessageKind != null) 'lastMessageKind': lastMessageKind?.toJson(),
      'unreadCount': unreadCount,
      if (pinnedAt != null) 'pinnedAt': pinnedAt?.toJson(),
      if (saleListingId != null) 'saleListingId': saleListingId,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ConversationViewImpl extends ConversationView {
  _ConversationViewImpl({
    required int id,
    required _iv56mrk0.ConversationContextKind contextKind,
    required int contextId,
    String? contextTitle,
    required bool contextAvailable,
    required int otherStudentId,
    required String otherUsername,
    required DateTime lastMessageAt,
    String? lastMessagePreview,
    int? lastMessageSenderId,
    _ic1a4zzs.MessageKind? lastMessageKind,
    required int unreadCount,
    DateTime? pinnedAt,
    int? saleListingId,
  }) : super._(
         id: id,
         contextKind: contextKind,
         contextId: contextId,
         contextTitle: contextTitle,
         contextAvailable: contextAvailable,
         otherStudentId: otherStudentId,
         otherUsername: otherUsername,
         lastMessageAt: lastMessageAt,
         lastMessagePreview: lastMessagePreview,
         lastMessageSenderId: lastMessageSenderId,
         lastMessageKind: lastMessageKind,
         unreadCount: unreadCount,
         pinnedAt: pinnedAt,
         saleListingId: saleListingId,
       );

  /// Returns a shallow copy of this [ConversationView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ConversationView copyWith({
    int? id,
    _iv56mrk0.ConversationContextKind? contextKind,
    int? contextId,
    Object? contextTitle = _Undefined,
    bool? contextAvailable,
    int? otherStudentId,
    String? otherUsername,
    DateTime? lastMessageAt,
    Object? lastMessagePreview = _Undefined,
    Object? lastMessageSenderId = _Undefined,
    Object? lastMessageKind = _Undefined,
    int? unreadCount,
    DateTime? pinnedAt = const _isc.$UndefinedDateTime(),
    Object? saleListingId = _Undefined,
  }) {
    return ConversationView(
      id: id ?? this.id,
      contextKind: contextKind ?? this.contextKind,
      contextId: contextId ?? this.contextId,
      contextTitle: contextTitle is String? ? contextTitle : this.contextTitle,
      contextAvailable: contextAvailable ?? this.contextAvailable,
      otherStudentId: otherStudentId ?? this.otherStudentId,
      otherUsername: otherUsername ?? this.otherUsername,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      lastMessagePreview: lastMessagePreview is String?
          ? lastMessagePreview
          : this.lastMessagePreview,
      lastMessageSenderId: lastMessageSenderId is int?
          ? lastMessageSenderId
          : this.lastMessageSenderId,
      lastMessageKind: lastMessageKind is _ic1a4zzs.MessageKind?
          ? lastMessageKind
          : this.lastMessageKind,
      unreadCount: unreadCount ?? this.unreadCount,
      pinnedAt: pinnedAt is _isc.UndefinedSentinel ? this.pinnedAt : pinnedAt,
      saleListingId: saleListingId is int? ? saleListingId : this.saleListingId,
    );
  }
}
