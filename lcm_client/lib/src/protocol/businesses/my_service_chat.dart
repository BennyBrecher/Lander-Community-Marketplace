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

abstract class MyServiceChat
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MyServiceChat._({
    required this.conversationId,
    required this.serviceId,
    required this.serviceName,
    required this.otherUsername,
    required this.lastMessageAt,
    required this.fromOther,
  });

  factory MyServiceChat({
    required int conversationId,
    required int serviceId,
    required String serviceName,
    required String otherUsername,
    required DateTime lastMessageAt,
    required bool fromOther,
  }) = _MyServiceChatImpl;

  factory MyServiceChat.fromJson(Map<String, dynamic> jsonSerialization) {
    return MyServiceChat(
      conversationId: jsonSerialization['conversationId'] as int,
      serviceId: jsonSerialization['serviceId'] as int,
      serviceName: jsonSerialization['serviceName'] as String,
      otherUsername: jsonSerialization['otherUsername'] as String,
      lastMessageAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['lastMessageAt'],
      ),
      fromOther: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['fromOther'],
      ),
    );
  }

  int conversationId;

  int serviceId;

  String serviceName;

  String otherUsername;

  DateTime lastMessageAt;

  bool fromOther;

  /// Returns a shallow copy of this [MyServiceChat]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MyServiceChat copyWith({
    int? conversationId,
    int? serviceId,
    String? serviceName,
    String? otherUsername,
    DateTime? lastMessageAt,
    bool? fromOther,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MyServiceChat',
      'conversationId': conversationId,
      'serviceId': serviceId,
      'serviceName': serviceName,
      'otherUsername': otherUsername,
      'lastMessageAt': lastMessageAt.toJson(),
      'fromOther': fromOther,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MyServiceChat',
      'conversationId': conversationId,
      'serviceId': serviceId,
      'serviceName': serviceName,
      'otherUsername': otherUsername,
      'lastMessageAt': lastMessageAt.toJson(),
      'fromOther': fromOther,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _MyServiceChatImpl extends MyServiceChat {
  _MyServiceChatImpl({
    required int conversationId,
    required int serviceId,
    required String serviceName,
    required String otherUsername,
    required DateTime lastMessageAt,
    required bool fromOther,
  }) : super._(
         conversationId: conversationId,
         serviceId: serviceId,
         serviceName: serviceName,
         otherUsername: otherUsername,
         lastMessageAt: lastMessageAt,
         fromOther: fromOther,
       );

  /// Returns a shallow copy of this [MyServiceChat]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MyServiceChat copyWith({
    int? conversationId,
    int? serviceId,
    String? serviceName,
    String? otherUsername,
    DateTime? lastMessageAt,
    bool? fromOther,
  }) {
    return MyServiceChat(
      conversationId: conversationId ?? this.conversationId,
      serviceId: serviceId ?? this.serviceId,
      serviceName: serviceName ?? this.serviceName,
      otherUsername: otherUsername ?? this.otherUsername,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      fromOther: fromOther ?? this.fromOther,
    );
  }
}
