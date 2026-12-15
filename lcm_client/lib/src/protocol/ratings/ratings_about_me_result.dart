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
import '../ratings/rating_about_me.dart' as _ilfqjkyn;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class RatingsAboutMeResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RatingsAboutMeResult._({
    required this.outcome,
    this.average,
    required this.count,
    required this.items,
    this.nextCursor,
  });

  factory RatingsAboutMeResult({
    required _iwtswu9h.Outcome outcome,
    double? average,
    required int count,
    required List<_ilfqjkyn.RatingAboutMe> items,
    String? nextCursor,
  }) = _RatingsAboutMeResultImpl;

  factory RatingsAboutMeResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return RatingsAboutMeResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      average: (jsonSerialization['average'] as num?)?.toDouble(),
      count: jsonSerialization['count'] as int,
      items: _iuvmid2z.Protocol().deserialize<List<_ilfqjkyn.RatingAboutMe>>(
        jsonSerialization['items'],
      ),
      nextCursor: jsonSerialization['nextCursor'] as String?,
    );
  }

  _iwtswu9h.Outcome outcome;

  double? average;

  int count;

  List<_ilfqjkyn.RatingAboutMe> items;

  String? nextCursor;

  /// Returns a shallow copy of this [RatingsAboutMeResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RatingsAboutMeResult copyWith({
    _iwtswu9h.Outcome? outcome,
    double? average,
    int? count,
    List<_ilfqjkyn.RatingAboutMe>? items,
    String? nextCursor,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RatingsAboutMeResult',
      'outcome': outcome.toJson(),
      if (average != null) 'average': average,
      'count': count,
      'items': items.toJson(valueToJson: (v) => v.toJson()),
      if (nextCursor != null) 'nextCursor': nextCursor,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RatingsAboutMeResult',
      'outcome': outcome.toJsonForProtocol(),
      if (average != null) 'average': average,
      'count': count,
      'items': items.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (nextCursor != null) 'nextCursor': nextCursor,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RatingsAboutMeResultImpl extends RatingsAboutMeResult {
  _RatingsAboutMeResultImpl({
    required _iwtswu9h.Outcome outcome,
    double? average,
    required int count,
    required List<_ilfqjkyn.RatingAboutMe> items,
    String? nextCursor,
  }) : super._(
         outcome: outcome,
         average: average,
         count: count,
         items: items,
         nextCursor: nextCursor,
       );

  /// Returns a shallow copy of this [RatingsAboutMeResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RatingsAboutMeResult copyWith({
    _iwtswu9h.Outcome? outcome,
    Object? average = _Undefined,
    int? count,
    List<_ilfqjkyn.RatingAboutMe>? items,
    Object? nextCursor = _Undefined,
  }) {
    return RatingsAboutMeResult(
      outcome: outcome ?? this.outcome.copyWith(),
      average: average is double? ? average : this.average,
      count: count ?? this.count,
      items: items ?? this.items.map((e0) => e0.copyWith()).toList(),
      nextCursor: nextCursor is String? ? nextCursor : this.nextCursor,
    );
  }
}
