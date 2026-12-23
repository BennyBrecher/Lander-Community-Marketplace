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
import '../shared/outcome.dart' as _iwtswu9h;

abstract class CreateRequestResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  CreateRequestResult._({
    required this.outcome,
    this.postId,
  });

  factory CreateRequestResult({
    required _iwtswu9h.Outcome outcome,
    int? postId,
  }) = _CreateRequestResultImpl;

  factory CreateRequestResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return CreateRequestResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      postId: jsonSerialization['postId'] as int?,
    );
  }

  _iwtswu9h.Outcome outcome;

  int? postId;

  /// Returns a shallow copy of this [CreateRequestResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CreateRequestResult copyWith({
    _iwtswu9h.Outcome? outcome,
    int? postId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CreateRequestResult',
      'outcome': outcome.toJson(),
      if (postId != null) 'postId': postId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CreateRequestResult',
      'outcome': outcome.toJsonForProtocol(),
      if (postId != null) 'postId': postId,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CreateRequestResultImpl extends CreateRequestResult {
  _CreateRequestResultImpl({
    required _iwtswu9h.Outcome outcome,
    int? postId,
  }) : super._(
         outcome: outcome,
         postId: postId,
       );

  /// Returns a shallow copy of this [CreateRequestResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  CreateRequestResult copyWith({
    _iwtswu9h.Outcome? outcome,
    Object? postId = _Undefined,
  }) {
    return CreateRequestResult(
      outcome: outcome ?? this.outcome.copyWith(),
      postId: postId is int? ? postId : this.postId,
    );
  }
}
