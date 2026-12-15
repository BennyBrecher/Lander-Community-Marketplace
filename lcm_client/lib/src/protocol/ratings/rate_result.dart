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
import '../shared/outcome.dart' as _iwtswu9h;

abstract class RateResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RateResult._({
    required this.outcome,
    this.refusal,
    this.rating,
  });

  factory RateResult({
    required _iwtswu9h.Outcome outcome,
    _isiqvz7s.RatingRefusal? refusal,
    _it3kyx5p.RatingView? rating,
  }) = _RateResultImpl;

  factory RateResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return RateResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      refusal: jsonSerialization['refusal'] == null
          ? null
          : _isiqvz7s.RatingRefusal.fromJson(
              (jsonSerialization['refusal'] as String),
            ),
      rating: jsonSerialization['rating'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_it3kyx5p.RatingView>(
              jsonSerialization['rating'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _isiqvz7s.RatingRefusal? refusal;

  _it3kyx5p.RatingView? rating;

  /// Returns a shallow copy of this [RateResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RateResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _isiqvz7s.RatingRefusal? refusal,
    _it3kyx5p.RatingView? rating = const _UndefinedRateResult$rating(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RateResult',
      'outcome': outcome.toJson(),
      if (refusal != null) 'refusal': refusal?.toJson(),
      if (rating != null) 'rating': rating?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RateResult',
      'outcome': outcome.toJsonForProtocol(),
      if (refusal != null) 'refusal': refusal?.toJson(),
      if (rating != null) 'rating': rating?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedRateResult$rating extends _isc.UndefinedSentinel
    implements _it3kyx5p.RatingView {
  const _UndefinedRateResult$rating();
}

class _RateResultImpl extends RateResult {
  _RateResultImpl({
    required _iwtswu9h.Outcome outcome,
    _isiqvz7s.RatingRefusal? refusal,
    _it3kyx5p.RatingView? rating,
  }) : super._(
         outcome: outcome,
         refusal: refusal,
         rating: rating,
       );

  /// Returns a shallow copy of this [RateResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RateResult copyWith({
    _iwtswu9h.Outcome? outcome,
    Object? refusal = _Undefined,
    _it3kyx5p.RatingView? rating = const _UndefinedRateResult$rating(),
  }) {
    return RateResult(
      outcome: outcome ?? this.outcome.copyWith(),
      refusal: refusal is _isiqvz7s.RatingRefusal? ? refusal : this.refusal,
      rating: rating is _isc.UndefinedSentinel
          ? this.rating?.copyWith()
          : rating,
    );
  }
}
