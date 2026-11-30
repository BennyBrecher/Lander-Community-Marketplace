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
import '../shared/outcome.dart' as _iwtswu9h;

abstract class SendMessageResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  SendMessageResult._({
    required this.outcome,
    this.message,
  });

  factory SendMessageResult({
    required _iwtswu9h.Outcome outcome,
    _iycnw0wd.MessageView? message,
  }) = _SendMessageResultImpl;

  factory SendMessageResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return SendMessageResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      message: jsonSerialization['message'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_iycnw0wd.MessageView>(
              jsonSerialization['message'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _iycnw0wd.MessageView? message;

  /// Returns a shallow copy of this [SendMessageResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  SendMessageResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _iycnw0wd.MessageView? message =
        const _UndefinedSendMessageResult$message(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SendMessageResult',
      'outcome': outcome.toJson(),
      if (message != null) 'message': message?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SendMessageResult',
      'outcome': outcome.toJsonForProtocol(),
      if (message != null) 'message': message?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _UndefinedSendMessageResult$message extends _is.UndefinedSentinel
    implements _iycnw0wd.MessageView {
  const _UndefinedSendMessageResult$message();
}

class _SendMessageResultImpl extends SendMessageResult {
  _SendMessageResultImpl({
    required _iwtswu9h.Outcome outcome,
    _iycnw0wd.MessageView? message,
  }) : super._(
         outcome: outcome,
         message: message,
       );

  /// Returns a shallow copy of this [SendMessageResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  SendMessageResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _iycnw0wd.MessageView? message =
        const _UndefinedSendMessageResult$message(),
  }) {
    return SendMessageResult(
      outcome: outcome ?? this.outcome.copyWith(),
      message: message is _is.UndefinedSentinel
          ? this.message?.copyWith()
          : message,
    );
  }
}
