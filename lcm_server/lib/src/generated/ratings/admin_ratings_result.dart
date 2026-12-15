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
import '../ratings/admin_rating_row.dart' as _i6xnzxkd;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class AdminRatingsResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  AdminRatingsResult._({
    required this.outcome,
    required this.ratings,
    int? total,
  }) : total = total ?? 0;

  factory AdminRatingsResult({
    required _iwtswu9h.Outcome outcome,
    required List<_i6xnzxkd.AdminRatingRow> ratings,
    int? total,
  }) = _AdminRatingsResultImpl;

  factory AdminRatingsResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminRatingsResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      ratings: _iayh4srm.Protocol().deserialize<List<_i6xnzxkd.AdminRatingRow>>(
        jsonSerialization['ratings'],
      ),
      total: jsonSerialization['total'] as int?,
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_i6xnzxkd.AdminRatingRow> ratings;

  int total;

  /// Returns a shallow copy of this [AdminRatingsResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AdminRatingsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_i6xnzxkd.AdminRatingRow>? ratings,
    int? total,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminRatingsResult',
      'outcome': outcome.toJson(),
      'ratings': ratings.toJson(valueToJson: (v) => v.toJson()),
      'total': total,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminRatingsResult',
      'outcome': outcome.toJsonForProtocol(),
      'ratings': ratings.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'total': total,
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _AdminRatingsResultImpl extends AdminRatingsResult {
  _AdminRatingsResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_i6xnzxkd.AdminRatingRow> ratings,
    int? total,
  }) : super._(
         outcome: outcome,
         ratings: ratings,
         total: total,
       );

  /// Returns a shallow copy of this [AdminRatingsResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AdminRatingsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_i6xnzxkd.AdminRatingRow>? ratings,
    int? total,
  }) {
    return AdminRatingsResult(
      outcome: outcome ?? this.outcome.copyWith(),
      ratings: ratings ?? this.ratings.map((e0) => e0.copyWith()).toList(),
      total: total ?? this.total,
    );
  }
}
