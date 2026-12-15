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
import '../listings/my_taken_down_listing.dart' as _icovp25m;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class MyTakenDownListingsResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MyTakenDownListingsResult._({
    required this.outcome,
    required this.listings,
  });

  factory MyTakenDownListingsResult({
    required _iwtswu9h.Outcome outcome,
    required List<_icovp25m.MyTakenDownListing> listings,
  }) = _MyTakenDownListingsResultImpl;

  factory MyTakenDownListingsResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return MyTakenDownListingsResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      listings: _iuvmid2z.Protocol()
          .deserialize<List<_icovp25m.MyTakenDownListing>>(
            jsonSerialization['listings'],
          ),
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_icovp25m.MyTakenDownListing> listings;

  /// Returns a shallow copy of this [MyTakenDownListingsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MyTakenDownListingsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_icovp25m.MyTakenDownListing>? listings,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MyTakenDownListingsResult',
      'outcome': outcome.toJson(),
      'listings': listings.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MyTakenDownListingsResult',
      'outcome': outcome.toJsonForProtocol(),
      'listings': listings.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _MyTakenDownListingsResultImpl extends MyTakenDownListingsResult {
  _MyTakenDownListingsResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_icovp25m.MyTakenDownListing> listings,
  }) : super._(
         outcome: outcome,
         listings: listings,
       );

  /// Returns a shallow copy of this [MyTakenDownListingsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MyTakenDownListingsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_icovp25m.MyTakenDownListing>? listings,
  }) {
    return MyTakenDownListingsResult(
      outcome: outcome ?? this.outcome.copyWith(),
      listings: listings ?? this.listings.map((e0) => e0.copyWith()).toList(),
    );
  }
}
