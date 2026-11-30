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

abstract class CreateListingResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  CreateListingResult._({
    required this.outcome,
    this.listingId,
  });

  factory CreateListingResult({
    required _iwtswu9h.Outcome outcome,
    int? listingId,
  }) = _CreateListingResultImpl;

  factory CreateListingResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return CreateListingResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      listingId: jsonSerialization['listingId'] as int?,
    );
  }

  _iwtswu9h.Outcome outcome;

  int? listingId;

  /// Returns a shallow copy of this [CreateListingResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CreateListingResult copyWith({
    _iwtswu9h.Outcome? outcome,
    int? listingId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CreateListingResult',
      'outcome': outcome.toJson(),
      if (listingId != null) 'listingId': listingId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CreateListingResult',
      'outcome': outcome.toJsonForProtocol(),
      if (listingId != null) 'listingId': listingId,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CreateListingResultImpl extends CreateListingResult {
  _CreateListingResultImpl({
    required _iwtswu9h.Outcome outcome,
    int? listingId,
  }) : super._(
         outcome: outcome,
         listingId: listingId,
       );

  /// Returns a shallow copy of this [CreateListingResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  CreateListingResult copyWith({
    _iwtswu9h.Outcome? outcome,
    Object? listingId = _Undefined,
  }) {
    return CreateListingResult(
      outcome: outcome ?? this.outcome.copyWith(),
      listingId: listingId is int? ? listingId : this.listingId,
    );
  }
}
