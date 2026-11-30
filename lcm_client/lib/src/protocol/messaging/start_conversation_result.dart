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
import '../messaging/message_view.dart' as _iycnw0wd;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class StartConversationResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  StartConversationResult._({
    required this.outcome,
    this.conversationId,
    this.message,
  });

  factory StartConversationResult({
    required _iwtswu9h.Outcome outcome,
    int? conversationId,
    _iycnw0wd.MessageView? message,
  }) = _StartConversationResultImpl;

  factory StartConversationResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return StartConversationResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      conversationId: jsonSerialization['conversationId'] as int?,
      message: jsonSerialization['message'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_iycnw0wd.MessageView>(
              jsonSerialization['message'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  int? conversationId;

  _iycnw0wd.MessageView? message;

  /// Returns a shallow copy of this [StartConversationResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  StartConversationResult copyWith({
    _iwtswu9h.Outcome? outcome,
    int? conversationId,
    _iycnw0wd.MessageView? message =
        const _UndefinedStartConversationResult$message(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'StartConversationResult',
      'outcome': outcome.toJson(),
      if (conversationId != null) 'conversationId': conversationId,
      if (message != null) 'message': message?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'StartConversationResult',
      'outcome': outcome.toJsonForProtocol(),
      if (conversationId != null) 'conversationId': conversationId,
      if (message != null) 'message': message?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedStartConversationResult$message extends _isc.UndefinedSentinel
    implements _iycnw0wd.MessageView {
  const _UndefinedStartConversationResult$message();
}

class _StartConversationResultImpl extends StartConversationResult {
  _StartConversationResultImpl({
    required _iwtswu9h.Outcome outcome,
    int? conversationId,
    _iycnw0wd.MessageView? message,
  }) : super._(
         outcome: outcome,
         conversationId: conversationId,
         message: message,
       );

  /// Returns a shallow copy of this [StartConversationResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  StartConversationResult copyWith({
    _iwtswu9h.Outcome? outcome,
    Object? conversationId = _Undefined,
    _iycnw0wd.MessageView? message =
        const _UndefinedStartConversationResult$message(),
  }) {
    return StartConversationResult(
      outcome: outcome ?? this.outcome.copyWith(),
      conversationId: conversationId is int?
          ? conversationId
          : this.conversationId,
      message: message is _isc.UndefinedSentinel
          ? this.message?.copyWith()
          : message,
    );
  }
}
