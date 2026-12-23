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
import '../businesses/request_card.dart' as _i1t32y8m;
import '../businesses/request_claim_view.dart' as _imi4s7un;

abstract class RequestDetail
    implements _is.SerializableModel, _is.ProtocolSerialization {
  RequestDetail._({
    required this.request,
    required this.isMine,
    required this.claimedByMe,
    this.claims,
    this.settledWithId,
    this.settledWithUsername,
    this.settledAt,
  });

  factory RequestDetail({
    required _i1t32y8m.RequestCard request,
    required bool isMine,
    required bool claimedByMe,
    List<_imi4s7un.RequestClaimView>? claims,
    int? settledWithId,
    String? settledWithUsername,
    DateTime? settledAt,
  }) = _RequestDetailImpl;

  factory RequestDetail.fromJson(Map<String, dynamic> jsonSerialization) {
    return RequestDetail(
      request: _iayh4srm.Protocol().deserialize<_i1t32y8m.RequestCard>(
        jsonSerialization['request'],
      ),
      isMine: _is.BoolJsonExtension.fromJson(jsonSerialization['isMine']),
      claimedByMe: _is.BoolJsonExtension.fromJson(
        jsonSerialization['claimedByMe'],
      ),
      claims: jsonSerialization['claims'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<List<_imi4s7un.RequestClaimView>>(
              jsonSerialization['claims'],
            ),
      settledWithId: jsonSerialization['settledWithId'] as int?,
      settledWithUsername: jsonSerialization['settledWithUsername'] as String?,
      settledAt: jsonSerialization['settledAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['settledAt']),
    );
  }

  _i1t32y8m.RequestCard request;

  bool isMine;

  bool claimedByMe;

  List<_imi4s7un.RequestClaimView>? claims;

  int? settledWithId;

  String? settledWithUsername;

  DateTime? settledAt;

  /// Returns a shallow copy of this [RequestDetail]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  RequestDetail copyWith({
    _i1t32y8m.RequestCard? request,
    bool? isMine,
    bool? claimedByMe,
    List<_imi4s7un.RequestClaimView>? claims =
        const _is.$UndefinedList<_imi4s7un.RequestClaimView>(),
    int? settledWithId,
    String? settledWithUsername,
    DateTime? settledAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RequestDetail',
      'request': request.toJson(),
      'isMine': isMine,
      'claimedByMe': claimedByMe,
      if (claims != null)
        'claims': claims?.toJson(valueToJson: (v) => v.toJson()),
      if (settledWithId != null) 'settledWithId': settledWithId,
      if (settledWithUsername != null)
        'settledWithUsername': settledWithUsername,
      if (settledAt != null) 'settledAt': settledAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RequestDetail',
      'request': request.toJsonForProtocol(),
      'isMine': isMine,
      'claimedByMe': claimedByMe,
      if (claims != null)
        'claims': claims?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (settledWithId != null) 'settledWithId': settledWithId,
      if (settledWithUsername != null)
        'settledWithUsername': settledWithUsername,
      if (settledAt != null) 'settledAt': settledAt?.toJson(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RequestDetailImpl extends RequestDetail {
  _RequestDetailImpl({
    required _i1t32y8m.RequestCard request,
    required bool isMine,
    required bool claimedByMe,
    List<_imi4s7un.RequestClaimView>? claims,
    int? settledWithId,
    String? settledWithUsername,
    DateTime? settledAt,
  }) : super._(
         request: request,
         isMine: isMine,
         claimedByMe: claimedByMe,
         claims: claims,
         settledWithId: settledWithId,
         settledWithUsername: settledWithUsername,
         settledAt: settledAt,
       );

  /// Returns a shallow copy of this [RequestDetail]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  RequestDetail copyWith({
    _i1t32y8m.RequestCard? request,
    bool? isMine,
    bool? claimedByMe,
    List<_imi4s7un.RequestClaimView>? claims =
        const _is.$UndefinedList<_imi4s7un.RequestClaimView>(),
    Object? settledWithId = _Undefined,
    Object? settledWithUsername = _Undefined,
    DateTime? settledAt = const _is.$UndefinedDateTime(),
  }) {
    return RequestDetail(
      request: request ?? this.request.copyWith(),
      isMine: isMine ?? this.isMine,
      claimedByMe: claimedByMe ?? this.claimedByMe,
      claims: claims is _is.UndefinedSentinel
          ? this.claims?.map((e0) => e0.copyWith()).toList()
          : claims,
      settledWithId: settledWithId is int? ? settledWithId : this.settledWithId,
      settledWithUsername: settledWithUsername is String?
          ? settledWithUsername
          : this.settledWithUsername,
      settledAt: settledAt is _is.UndefinedSentinel
          ? this.settledAt
          : settledAt,
    );
  }
}
