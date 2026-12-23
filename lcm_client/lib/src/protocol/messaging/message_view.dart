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
import '../messaging/message_kind.dart' as _ic1a4zzs;

abstract class MessageView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MessageView._({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.body,
    required this.createdAt,
    _ic1a4zzs.MessageKind? kind,
  }) : kind = kind ?? _ic1a4zzs.MessageKind.text;

  factory MessageView({
    required int id,
    required int conversationId,
    required int senderId,
    required String body,
    required DateTime createdAt,
    _ic1a4zzs.MessageKind? kind,
  }) = _MessageViewImpl;

  factory MessageView.fromJson(Map<String, dynamic> jsonSerialization) {
    return MessageView(
      id: jsonSerialization['id'] as int,
      conversationId: jsonSerialization['conversationId'] as int,
      senderId: jsonSerialization['senderId'] as int,
      body: jsonSerialization['body'] as String,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      kind: jsonSerialization['kind'] == null
          ? null
          : _ic1a4zzs.MessageKind.fromJson(
              (jsonSerialization['kind'] as String),
            ),
    );
  }

  int id;

  int conversationId;

  int senderId;

  String body;

  DateTime createdAt;

  _ic1a4zzs.MessageKind kind;

  /// Returns a shallow copy of this [MessageView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MessageView copyWith({
    int? id,
    int? conversationId,
    int? senderId,
    String? body,
    DateTime? createdAt,
    _ic1a4zzs.MessageKind? kind,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MessageView',
      'id': id,
      'conversationId': conversationId,
      'senderId': senderId,
      'body': body,
      'createdAt': createdAt.toJson(),
      'kind': kind.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MessageView',
      'id': id,
      'conversationId': conversationId,
      'senderId': senderId,
      'body': body,
      'createdAt': createdAt.toJson(),
      'kind': kind.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _MessageViewImpl extends MessageView {
  _MessageViewImpl({
    required int id,
    required int conversationId,
    required int senderId,
    required String body,
    required DateTime createdAt,
    _ic1a4zzs.MessageKind? kind,
  }) : super._(
         id: id,
         conversationId: conversationId,
         senderId: senderId,
         body: body,
         createdAt: createdAt,
         kind: kind,
       );

  /// Returns a shallow copy of this [MessageView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MessageView copyWith({
    int? id,
    int? conversationId,
    int? senderId,
    String? body,
    DateTime? createdAt,
    _ic1a4zzs.MessageKind? kind,
  }) {
    return MessageView(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      senderId: senderId ?? this.senderId,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      kind: kind ?? this.kind,
    );
  }
}
