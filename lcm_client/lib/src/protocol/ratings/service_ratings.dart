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
import '../ratings/rating_refusal.dart' as _isiqvz7s;
import '../ratings/rating_view.dart' as _it3kyx5p;

abstract class ServiceRatings
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ServiceRatings._({
    required this.serviceId,
    this.average,
    required this.count,
    required this.ratings,
    this.nextCursor,
    this.mine,
    this.mineRemovedReason,
    required this.mayRate,
    this.refusal,
    required this.mayReport,
  });

  factory ServiceRatings({
    required int serviceId,
    double? average,
    required int count,
    required List<_it3kyx5p.RatingView> ratings,
    String? nextCursor,
    _it3kyx5p.RatingView? mine,
    String? mineRemovedReason,
    required bool mayRate,
    _isiqvz7s.RatingRefusal? refusal,
    required bool mayReport,
  }) = _ServiceRatingsImpl;

  factory ServiceRatings.fromJson(Map<String, dynamic> jsonSerialization) {
    return ServiceRatings(
      serviceId: jsonSerialization['serviceId'] as int,
      average: (jsonSerialization['average'] as num?)?.toDouble(),
      count: jsonSerialization['count'] as int,
      ratings: _iuvmid2z.Protocol().deserialize<List<_it3kyx5p.RatingView>>(
        jsonSerialization['ratings'],
      ),
      nextCursor: jsonSerialization['nextCursor'] as String?,
      mine: jsonSerialization['mine'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_it3kyx5p.RatingView>(
              jsonSerialization['mine'],
            ),
      mineRemovedReason: jsonSerialization['mineRemovedReason'] as String?,
      mayRate: _isc.BoolJsonExtension.fromJson(jsonSerialization['mayRate']),
      refusal: jsonSerialization['refusal'] == null
          ? null
          : _isiqvz7s.RatingRefusal.fromJson(
              (jsonSerialization['refusal'] as String),
            ),
      mayReport: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['mayReport'],
      ),
    );
  }

  int serviceId;

  double? average;

  int count;

  List<_it3kyx5p.RatingView> ratings;

  String? nextCursor;

  _it3kyx5p.RatingView? mine;

  String? mineRemovedReason;

  bool mayRate;

  _isiqvz7s.RatingRefusal? refusal;

  bool mayReport;

  /// Returns a shallow copy of this [ServiceRatings]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ServiceRatings copyWith({
    int? serviceId,
    double? average,
    int? count,
    List<_it3kyx5p.RatingView>? ratings,
    String? nextCursor,
    _it3kyx5p.RatingView? mine = const _UndefinedServiceRatings$mine(),
    String? mineRemovedReason,
    bool? mayRate,
    _isiqvz7s.RatingRefusal? refusal,
    bool? mayReport,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ServiceRatings',
      'serviceId': serviceId,
      if (average != null) 'average': average,
      'count': count,
      'ratings': ratings.toJson(valueToJson: (v) => v.toJson()),
      if (nextCursor != null) 'nextCursor': nextCursor,
      if (mine != null) 'mine': mine?.toJson(),
      if (mineRemovedReason != null) 'mineRemovedReason': mineRemovedReason,
      'mayRate': mayRate,
      if (refusal != null) 'refusal': refusal?.toJson(),
      'mayReport': mayReport,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ServiceRatings',
      'serviceId': serviceId,
      if (average != null) 'average': average,
      'count': count,
      'ratings': ratings.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (nextCursor != null) 'nextCursor': nextCursor,
      if (mine != null) 'mine': mine?.toJsonForProtocol(),
      if (mineRemovedReason != null) 'mineRemovedReason': mineRemovedReason,
      'mayRate': mayRate,
      if (refusal != null) 'refusal': refusal?.toJson(),
      'mayReport': mayReport,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedServiceRatings$mine extends _isc.UndefinedSentinel
    implements _it3kyx5p.RatingView {
  const _UndefinedServiceRatings$mine();
}

class _ServiceRatingsImpl extends ServiceRatings {
  _ServiceRatingsImpl({
    required int serviceId,
    double? average,
    required int count,
    required List<_it3kyx5p.RatingView> ratings,
    String? nextCursor,
    _it3kyx5p.RatingView? mine,
    String? mineRemovedReason,
    required bool mayRate,
    _isiqvz7s.RatingRefusal? refusal,
    required bool mayReport,
  }) : super._(
         serviceId: serviceId,
         average: average,
         count: count,
         ratings: ratings,
         nextCursor: nextCursor,
         mine: mine,
         mineRemovedReason: mineRemovedReason,
         mayRate: mayRate,
         refusal: refusal,
         mayReport: mayReport,
       );

  /// Returns a shallow copy of this [ServiceRatings]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ServiceRatings copyWith({
    int? serviceId,
    Object? average = _Undefined,
    int? count,
    List<_it3kyx5p.RatingView>? ratings,
    Object? nextCursor = _Undefined,
    _it3kyx5p.RatingView? mine = const _UndefinedServiceRatings$mine(),
    Object? mineRemovedReason = _Undefined,
    bool? mayRate,
    Object? refusal = _Undefined,
    bool? mayReport,
  }) {
    return ServiceRatings(
      serviceId: serviceId ?? this.serviceId,
      average: average is double? ? average : this.average,
      count: count ?? this.count,
      ratings: ratings ?? this.ratings.map((e0) => e0.copyWith()).toList(),
      nextCursor: nextCursor is String? ? nextCursor : this.nextCursor,
      mine: mine is _isc.UndefinedSentinel ? this.mine?.copyWith() : mine,
      mineRemovedReason: mineRemovedReason is String?
          ? mineRemovedReason
          : this.mineRemovedReason,
      mayRate: mayRate ?? this.mayRate,
      refusal: refusal is _isiqvz7s.RatingRefusal? ? refusal : this.refusal,
      mayReport: mayReport ?? this.mayReport,
    );
  }
}
