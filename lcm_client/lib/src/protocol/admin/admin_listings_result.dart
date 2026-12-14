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
import '../admin/admin_listing_row.dart' as _ikq8dpd6;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class AdminListingsResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AdminListingsResult._({
    required this.outcome,
    required this.listings,
    int? total,
  }) : total = total ?? 0;

  factory AdminListingsResult({
    required _iwtswu9h.Outcome outcome,
    required List<_ikq8dpd6.AdminListingRow> listings,
    int? total,
  }) = _AdminListingsResultImpl;

  factory AdminListingsResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminListingsResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      listings: _iuvmid2z.Protocol()
          .deserialize<List<_ikq8dpd6.AdminListingRow>>(
            jsonSerialization['listings'],
          ),
      total: jsonSerialization['total'] as int?,
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_ikq8dpd6.AdminListingRow> listings;

  int total;

  /// Returns a shallow copy of this [AdminListingsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AdminListingsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ikq8dpd6.AdminListingRow>? listings,
    int? total,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminListingsResult',
      'outcome': outcome.toJson(),
      'listings': listings.toJson(valueToJson: (v) => v.toJson()),
      'total': total,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminListingsResult',
      'outcome': outcome.toJsonForProtocol(),
      'listings': listings.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'total': total,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AdminListingsResultImpl extends AdminListingsResult {
  _AdminListingsResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_ikq8dpd6.AdminListingRow> listings,
    int? total,
  }) : super._(
         outcome: outcome,
         listings: listings,
         total: total,
       );

  /// Returns a shallow copy of this [AdminListingsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AdminListingsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ikq8dpd6.AdminListingRow>? listings,
    int? total,
  }) {
    return AdminListingsResult(
      outcome: outcome ?? this.outcome.copyWith(),
      listings: listings ?? this.listings.map((e0) => e0.copyWith()).toList(),
      total: total ?? this.total,
    );
  }
}
