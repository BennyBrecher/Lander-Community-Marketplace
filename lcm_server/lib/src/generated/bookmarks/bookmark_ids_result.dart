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
import '../shared/outcome.dart' as _iwtswu9h;

abstract class BookmarkIdsResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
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
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      listingIds: _iayh4srm.Protocol().deserialize<List<int>>(
        jsonSerialization['listingIds'],
      ),
      serviceIds: _iayh4srm.Protocol().deserialize<List<int>>(
        jsonSerialization['serviceIds'],
      ),
    );
  }

  _iwtswu9h.Outcome outcome;

  List<int> listingIds;

  List<int> serviceIds;

  /// Returns a shallow copy of this [BookmarkIdsResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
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
    return _is.SerializationManager.encode(this);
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
  @_is.useResult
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
