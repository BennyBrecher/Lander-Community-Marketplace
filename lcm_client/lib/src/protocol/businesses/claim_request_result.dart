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

abstract class ClaimRequestResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ClaimRequestResult._({
    required this.outcome,
    this.postId,
    this.conversationId,
    this.message,
  });

  factory ClaimRequestResult({
    required _iwtswu9h.Outcome outcome,
    int? postId,
    int? conversationId,
    _iycnw0wd.MessageView? message,
  }) = _ClaimRequestResultImpl;

  factory ClaimRequestResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return ClaimRequestResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      postId: jsonSerialization['postId'] as int?,
      conversationId: jsonSerialization['conversationId'] as int?,
      message: jsonSerialization['message'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_iycnw0wd.MessageView>(
              jsonSerialization['message'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  int? postId;

  int? conversationId;

  _iycnw0wd.MessageView? message;

  /// Returns a shallow copy of this [ClaimRequestResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ClaimRequestResult copyWith({
    _iwtswu9h.Outcome? outcome,
    int? postId,
    int? conversationId,
    _iycnw0wd.MessageView? message =
        const _UndefinedClaimRequestResult$message(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ClaimRequestResult',
      'outcome': outcome.toJson(),
      if (postId != null) 'postId': postId,
      if (conversationId != null) 'conversationId': conversationId,
      if (message != null) 'message': message?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ClaimRequestResult',
      'outcome': outcome.toJsonForProtocol(),
      if (postId != null) 'postId': postId,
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

class _UndefinedClaimRequestResult$message extends _isc.UndefinedSentinel
    implements _iycnw0wd.MessageView {
  const _UndefinedClaimRequestResult$message();
}

class _ClaimRequestResultImpl extends ClaimRequestResult {
  _ClaimRequestResultImpl({
    required _iwtswu9h.Outcome outcome,
    int? postId,
    int? conversationId,
    _iycnw0wd.MessageView? message,
  }) : super._(
         outcome: outcome,
         postId: postId,
         conversationId: conversationId,
         message: message,
       );

  /// Returns a shallow copy of this [ClaimRequestResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ClaimRequestResult copyWith({
    _iwtswu9h.Outcome? outcome,
    Object? postId = _Undefined,
    Object? conversationId = _Undefined,
    _iycnw0wd.MessageView? message =
        const _UndefinedClaimRequestResult$message(),
  }) {
    return ClaimRequestResult(
      outcome: outcome ?? this.outcome.copyWith(),
      postId: postId is int? ? postId : this.postId,
      conversationId: conversationId is int?
          ? conversationId
          : this.conversationId,
      message: message is _isc.UndefinedSentinel
          ? this.message?.copyWith()
          : message,
    );
  }
}
