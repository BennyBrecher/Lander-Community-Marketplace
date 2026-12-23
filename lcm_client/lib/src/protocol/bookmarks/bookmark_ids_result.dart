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

abstract class BookmarkIdsResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  BookmarkIdsResult._({
    required this.outcome,
    required this.listingIds,
    required this.serviceIds,
  });

  factory BookmarkIdsResult({
    required _iwtswu9h.Outcome outcome,
    required List<int> listingIds,
    required List<int> serviceIds,
  }) = _BookmarkIdsResultImpl;

  factory BookmarkIdsResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return BookmarkIdsResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      listingIds: _iuvmid2z.Protocol().deserialize<List<int>>(
        jsonSerialization['listingIds'],
      ),
      serviceIds: _iuvmid2z.Protocol().deserialize<List<int>>(
        jsonSerialization['serviceIds'],
      ),
    );
  }

  _iwtswu9h.Outcome outcome;

  List<int> listingIds;

  List<int> serviceIds;

  /// Returns a shallow copy of this [BookmarkIdsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  BookmarkIdsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<int>? listingIds,
    List<int>? serviceIds,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'BookmarkIdsResult',
      'outcome': outcome.toJson(),
      'listingIds': listingIds.toJson(),
      'serviceIds': serviceIds.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'BookmarkIdsResult',
      'outcome': outcome.toJsonForProtocol(),
      'listingIds': listingIds.toJson(),
      'serviceIds': serviceIds.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _BookmarkIdsResultImpl extends BookmarkIdsResult {
  _BookmarkIdsResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<int> listingIds,
    required List<int> serviceIds,
  }) : super._(
         outcome: outcome,
         listingIds: listingIds,
         serviceIds: serviceIds,
       );

  /// Returns a shallow copy of this [BookmarkIdsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  BookmarkIdsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<int>? listingIds,
    List<int>? serviceIds,
  }) {
    return BookmarkIdsResult(
      outcome: outcome ?? this.outcome.copyWith(),
      listingIds: listingIds ?? this.listingIds.map((e0) => e0).toList(),
      serviceIds: serviceIds ?? this.serviceIds.map((e0) => e0).toList(),
    );
  }
}
