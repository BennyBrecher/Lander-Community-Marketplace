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
import '../meals/meal_offer_view.dart' as _i5n2857y;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class MealOfferResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MealOfferResult._({
    required this.outcome,
    required this.now,
    this.offer,
  });

  factory MealOfferResult({
    required _iwtswu9h.Outcome outcome,
    required DateTime now,
    _i5n2857y.MealOfferView? offer,
  }) = _MealOfferResultImpl;

  factory MealOfferResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return MealOfferResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      now: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['now']),
      offer: jsonSerialization['offer'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_i5n2857y.MealOfferView>(
              jsonSerialization['offer'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  DateTime now;

  _i5n2857y.MealOfferView? offer;

  /// Returns a shallow copy of this [MealOfferResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MealOfferResult copyWith({
    _iwtswu9h.Outcome? outcome,
    DateTime? now,
    _i5n2857y.MealOfferView? offer = const _UndefinedMealOfferResult$offer(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MealOfferResult',
      'outcome': outcome.toJson(),
      'now': now.toJson(),
      if (offer != null) 'offer': offer?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MealOfferResult',
      'outcome': outcome.toJsonForProtocol(),
      'now': now.toJson(),
      if (offer != null) 'offer': offer?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _UndefinedMealOfferResult$offer extends _isc.UndefinedSentinel
    implements _i5n2857y.MealOfferView {
  const _UndefinedMealOfferResult$offer();
}

class _MealOfferResultImpl extends MealOfferResult {
  _MealOfferResultImpl({
    required _iwtswu9h.Outcome outcome,
    required DateTime now,
    _i5n2857y.MealOfferView? offer,
  }) : super._(
         outcome: outcome,
         now: now,
         offer: offer,
       );

  /// Returns a shallow copy of this [MealOfferResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MealOfferResult copyWith({
    _iwtswu9h.Outcome? outcome,
    DateTime? now,
    _i5n2857y.MealOfferView? offer = const _UndefinedMealOfferResult$offer(),
  }) {
    return MealOfferResult(
      outcome: outcome ?? this.outcome.copyWith(),
      now: now ?? this.now,
      offer: offer is _isc.UndefinedSentinel ? this.offer?.copyWith() : offer,
    );
  }
}
