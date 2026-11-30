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
import 'package:lcm_server/src/generated/protocol.dart' as _iayh4srm;
import 'package:serverpod/serverpod.dart' as _is;
import '../messaging/message_view.dart' as _iycnw0wd;

abstract class ConversationEvent
    implements _is.SerializableModel, _is.ProtocolSerialization {
  ConversationEvent._({
    required this.conversationId,
    required this.message,
  });

  factory ConversationEvent({
    required int conversationId,
    required _iycnw0wd.MessageView message,
  }) = _ConversationEventImpl;

  factory ConversationEvent.fromJson(Map<String, dynamic> jsonSerialization) {
    return ConversationEvent(
      conversationId: jsonSerialization['conversationId'] as int,
      message: _iayh4srm.Protocol().deserialize<_iycnw0wd.MessageView>(
        jsonSerialization['message'],
      ),
    );
  }

  int conversationId;

  _iycnw0wd.MessageView message;

  /// Returns a shallow copy of this [ConversationEvent]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ConversationEvent copyWith({
    int? conversationId,
    _iycnw0wd.MessageView? message,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ConversationEvent',
      'conversationId': conversationId,
      'message': message.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ConversationEvent',
      'conversationId': conversationId,
      'message': message.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _ConversationEventImpl extends ConversationEvent {
  _ConversationEventImpl({
    required int conversationId,
    required _iycnw0wd.MessageView message,
  }) : super._(
         conversationId: conversationId,
         message: message,
       );

  /// Returns a shallow copy of this [ConversationEvent]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ConversationEvent copyWith({
    int? conversationId,
    _iycnw0wd.MessageView? message,
  }) {
    return ConversationEvent(
      conversationId: conversationId ?? this.conversationId,
      message: message ?? this.message.copyWith(),
    );
  }
}
