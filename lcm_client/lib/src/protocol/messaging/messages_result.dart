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

abstract class MessagesResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MessagesResult._({
    required this.outcome,
    required this.messages,
    this.nextCursor,
  });

  factory MessagesResult({
    required _iwtswu9h.Outcome outcome,
    required List<_iycnw0wd.MessageView> messages,
    String? nextCursor,
  }) = _MessagesResultImpl;

  factory MessagesResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return MessagesResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      messages: _iuvmid2z.Protocol().deserialize<List<_iycnw0wd.MessageView>>(
        jsonSerialization['messages'],
      ),
      nextCursor: jsonSerialization['nextCursor'] as String?,
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_iycnw0wd.MessageView> messages;

  String? nextCursor;

  /// Returns a shallow copy of this [MessagesResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MessagesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_iycnw0wd.MessageView>? messages,
    String? nextCursor,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MessagesResult',
      'outcome': outcome.toJson(),
      'messages': messages.toJson(valueToJson: (v) => v.toJson()),
      if (nextCursor != null) 'nextCursor': nextCursor,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MessagesResult',
      'outcome': outcome.toJsonForProtocol(),
      'messages': messages.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (nextCursor != null) 'nextCursor': nextCursor,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MessagesResultImpl extends MessagesResult {
  _MessagesResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_iycnw0wd.MessageView> messages,
    String? nextCursor,
  }) : super._(
         outcome: outcome,
         messages: messages,
         nextCursor: nextCursor,
       );

  /// Returns a shallow copy of this [MessagesResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MessagesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_iycnw0wd.MessageView>? messages,
    Object? nextCursor = _Undefined,
  }) {
    return MessagesResult(
      outcome: outcome ?? this.outcome.copyWith(),
      messages: messages ?? this.messages.map((e0) => e0.copyWith()).toList(),
      nextCursor: nextCursor is String? ? nextCursor : this.nextCursor,
    );
  }
}
