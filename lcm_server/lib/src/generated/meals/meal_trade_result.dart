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
import '../meals/meal_offer_view.dart' as _i5n2857y;
import '../meals/meal_trade_view.dart' as _ibrgw9f2;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class MealTradeResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  MealTradeResult._({
    required this.outcome,
    required this.now,
    this.trade,
    this.received,
    this.given,
  });

  factory MealTradeResult({
    required _iwtswu9h.Outcome outcome,
    required DateTime now,
    _ibrgw9f2.MealTradeView? trade,
    _i5n2857y.MealOfferView? received,
    _i5n2857y.MealOfferView? given,
  }) = _MealTradeResultImpl;

  factory MealTradeResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return MealTradeResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      now: _is.DateTimeJsonExtension.fromJson(jsonSerialization['now']),
      trade: jsonSerialization['trade'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_ibrgw9f2.MealTradeView>(
              jsonSerialization['trade'],
            ),
      received: jsonSerialization['received'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_i5n2857y.MealOfferView>(
              jsonSerialization['received'],
            ),
      given: jsonSerialization['given'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_i5n2857y.MealOfferView>(
              jsonSerialization['given'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  DateTime now;

  _ibrgw9f2.MealTradeView? trade;

  _i5n2857y.MealOfferView? received;

  _i5n2857y.MealOfferView? given;

  /// Returns a shallow copy of this [MealTradeResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  MealTradeResult copyWith({
    _iwtswu9h.Outcome? outcome,
    DateTime? now,
    _ibrgw9f2.MealTradeView? trade = const _UndefinedMealTradeResult$trade(),
    _i5n2857y.MealOfferView? received =
        const _UndefinedMealTradeResult$received(),
    _i5n2857y.MealOfferView? given = const _UndefinedMealTradeResult$received(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MealTradeResult',
      'outcome': outcome.toJson(),
      'now': now.toJson(),
      if (trade != null) 'trade': trade?.toJson(),
      if (received != null) 'received': received?.toJson(),
      if (given != null) 'given': given?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MealTradeResult',
      'outcome': outcome.toJsonForProtocol(),
      'now': now.toJson(),
      if (trade != null) 'trade': trade?.toJsonForProtocol(),
      if (received != null) 'received': received?.toJsonForProtocol(),
      if (given != null) 'given': given?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _UndefinedMealTradeResult$trade extends _is.UndefinedSentinel
    implements _ibrgw9f2.MealTradeView {
  const _UndefinedMealTradeResult$trade();
}

class _UndefinedMealTradeResult$received extends _is.UndefinedSentinel
    implements _i5n2857y.MealOfferView {
  const _UndefinedMealTradeResult$received();
}

class _MealTradeResultImpl extends MealTradeResult {
  _MealTradeResultImpl({
    required _iwtswu9h.Outcome outcome,
    required DateTime now,
    _ibrgw9f2.MealTradeView? trade,
    _i5n2857y.MealOfferView? received,
    _i5n2857y.MealOfferView? given,
  }) : super._(
         outcome: outcome,
         now: now,
         trade: trade,
         received: received,
         given: given,
       );

  /// Returns a shallow copy of this [MealTradeResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  MealTradeResult copyWith({
    _iwtswu9h.Outcome? outcome,
    DateTime? now,
    _ibrgw9f2.MealTradeView? trade = const _UndefinedMealTradeResult$trade(),
    _i5n2857y.MealOfferView? received =
        const _UndefinedMealTradeResult$received(),
    _i5n2857y.MealOfferView? given = const _UndefinedMealTradeResult$received(),
  }) {
    return MealTradeResult(
      outcome: outcome ?? this.outcome.copyWith(),
      now: now ?? this.now,
      trade: trade is _is.UndefinedSentinel ? this.trade?.copyWith() : trade,
      received: received is _is.UndefinedSentinel
          ? this.received?.copyWith()
          : received,
      given: given is _is.UndefinedSentinel ? this.given?.copyWith() : given,
    );
  }
}
