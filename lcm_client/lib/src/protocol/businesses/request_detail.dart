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
import '../businesses/request_card.dart' as _i1t32y8m;
import '../businesses/request_claim_view.dart' as _imi4s7un;

abstract class RequestDetail
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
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
      request: _iuvmid2z.Protocol().deserialize<_i1t32y8m.RequestCard>(
        jsonSerialization['request'],
      ),
      isMine: _isc.BoolJsonExtension.fromJson(jsonSerialization['isMine']),
      claimedByMe: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['claimedByMe'],
      ),
      claims: jsonSerialization['claims'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<List<_imi4s7un.RequestClaimView>>(
              jsonSerialization['claims'],
            ),
      settledWithId: jsonSerialization['settledWithId'] as int?,
      settledWithUsername: jsonSerialization['settledWithUsername'] as String?,
      settledAt: jsonSerialization['settledAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['settledAt']),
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
  @_isc.useResult
  RequestDetail copyWith({
    _i1t32y8m.RequestCard? request,
    bool? isMine,
    bool? claimedByMe,
    List<_imi4s7un.RequestClaimView>? claims =
        const _isc.$UndefinedList<_imi4s7un.RequestClaimView>(),
    int? settledWithId,
    String? settledWithUsername,
    DateTime? settledAt = const _isc.$UndefinedDateTime(),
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
    return _isc.SerializationManager.encode(this);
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
  @_isc.useResult
  @override
  RequestDetail copyWith({
    _i1t32y8m.RequestCard? request,
    bool? isMine,
    bool? claimedByMe,
    List<_imi4s7un.RequestClaimView>? claims =
        const _isc.$UndefinedList<_imi4s7un.RequestClaimView>(),
    Object? settledWithId = _Undefined,
    Object? settledWithUsername = _Undefined,
    DateTime? settledAt = const _isc.$UndefinedDateTime(),
  }) {
    return RequestDetail(
      request: request ?? this.request.copyWith(),
      isMine: isMine ?? this.isMine,
      claimedByMe: claimedByMe ?? this.claimedByMe,
      claims: claims is _isc.UndefinedSentinel
          ? this.claims?.map((e0) => e0.copyWith()).toList()
          : claims,
      settledWithId: settledWithId is int? ? settledWithId : this.settledWithId,
      settledWithUsername: settledWithUsername is String?
          ? settledWithUsername
          : this.settledWithUsername,
      settledAt: settledAt is _isc.UndefinedSentinel
          ? this.settledAt
          : settledAt,
    );
  }
}
