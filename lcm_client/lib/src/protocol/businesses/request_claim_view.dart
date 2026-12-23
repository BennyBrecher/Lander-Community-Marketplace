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

abstract class RequestClaimView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RequestClaimView._({
    required this.claimantId,
    required this.claimantUsername,
    required this.conversationId,
    required this.createdAt,
  });

  factory RequestClaimView({
    required int claimantId,
    required String claimantUsername,
    required int conversationId,
    required DateTime createdAt,
  }) = _RequestClaimViewImpl;

  factory RequestClaimView.fromJson(Map<String, dynamic> jsonSerialization) {
    return RequestClaimView(
      claimantId: jsonSerialization['claimantId'] as int,
      claimantUsername: jsonSerialization['claimantUsername'] as String,
      conversationId: jsonSerialization['conversationId'] as int,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  int claimantId;

  String claimantUsername;

  int conversationId;

  DateTime createdAt;

  /// Returns a shallow copy of this [RequestClaimView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RequestClaimView copyWith({
    int? claimantId,
    String? claimantUsername,
    int? conversationId,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RequestClaimView',
      'claimantId': claimantId,
      'claimantUsername': claimantUsername,
      'conversationId': conversationId,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RequestClaimView',
      'claimantId': claimantId,
      'claimantUsername': claimantUsername,
      'conversationId': conversationId,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _RequestClaimViewImpl extends RequestClaimView {
  _RequestClaimViewImpl({
    required int claimantId,
    required String claimantUsername,
    required int conversationId,
    required DateTime createdAt,
  }) : super._(
         claimantId: claimantId,
         claimantUsername: claimantUsername,
         conversationId: conversationId,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [RequestClaimView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RequestClaimView copyWith({
    int? claimantId,
    String? claimantUsername,
    int? conversationId,
    DateTime? createdAt,
  }) {
    return RequestClaimView(
      claimantId: claimantId ?? this.claimantId,
      claimantUsername: claimantUsername ?? this.claimantUsername,
      conversationId: conversationId ?? this.conversationId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
