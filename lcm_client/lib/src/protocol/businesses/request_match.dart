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

abstract class RequestMatch
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RequestMatch._({
    required this.request,
    required this.score,
    required this.claimedByMe,
  });

  factory RequestMatch({
    required _i1t32y8m.RequestCard request,
    required int score,
    required bool claimedByMe,
  }) = _RequestMatchImpl;

  factory RequestMatch.fromJson(Map<String, dynamic> jsonSerialization) {
    return RequestMatch(
      request: _iuvmid2z.Protocol().deserialize<_i1t32y8m.RequestCard>(
        jsonSerialization['request'],
      ),
      score: jsonSerialization['score'] as int,
      claimedByMe: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['claimedByMe'],
      ),
    );
  }

  _i1t32y8m.RequestCard request;

  int score;

  bool claimedByMe;

  /// Returns a shallow copy of this [RequestMatch]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RequestMatch copyWith({
    _i1t32y8m.RequestCard? request,
    int? score,
    bool? claimedByMe,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RequestMatch',
      'request': request.toJson(),
      'score': score,
      'claimedByMe': claimedByMe,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RequestMatch',
      'request': request.toJsonForProtocol(),
      'score': score,
      'claimedByMe': claimedByMe,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _RequestMatchImpl extends RequestMatch {
  _RequestMatchImpl({
    required _i1t32y8m.RequestCard request,
    required int score,
    required bool claimedByMe,
  }) : super._(
         request: request,
         score: score,
         claimedByMe: claimedByMe,
       );

  /// Returns a shallow copy of this [RequestMatch]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RequestMatch copyWith({
    _i1t32y8m.RequestCard? request,
    int? score,
    bool? claimedByMe,
  }) {
    return RequestMatch(
      request: request ?? this.request.copyWith(),
      score: score ?? this.score,
      claimedByMe: claimedByMe ?? this.claimedByMe,
    );
  }
}
