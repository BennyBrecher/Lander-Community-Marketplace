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
import '../meals/meal_ask_view.dart' as _i9tofrd9;
import '../meals/meal_dish_view.dart' as _izd7sj3v;
import '../meals/meal_offer_view.dart' as _i5n2857y;
import '../meals/meal_period_view.dart' as _i19dt8gn;
import '../meals/meal_trade_view.dart' as _ibrgw9f2;
import '../meals/meal_type.dart' as _ikheoiie;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class MealsTodayResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MealsTodayResult._({
    required this.outcome,
    required this.now,
    required this.day,
    required this.periods,
    required this.offers,
    required this.myOffers,
    required this.myClaims,
    this.menu,
    this.asks,
    this.trades,
    this.myAsks,
    this.myTrades,
    this.nextMealType,
    this.nextMealDay,
  });

  factory MealsTodayResult({
    required _iwtswu9h.Outcome outcome,
    required DateTime now,
    required String day,
    required List<_i19dt8gn.MealPeriodView> periods,
    required List<_i5n2857y.MealOfferView> offers,
    required List<_i5n2857y.MealOfferView> myOffers,
    required List<_i5n2857y.MealOfferView> myClaims,
    List<_izd7sj3v.MealDishView>? menu,
    List<_i9tofrd9.MealAskView>? asks,
    List<_ibrgw9f2.MealTradeView>? trades,
    List<_i9tofrd9.MealAskView>? myAsks,
    List<_ibrgw9f2.MealTradeView>? myTrades,
    _ikheoiie.MealType? nextMealType,
    String? nextMealDay,
  }) = _MealsTodayResultImpl;

  factory MealsTodayResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return MealsTodayResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      now: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['now']),
      day: jsonSerialization['day'] as String,
      periods: _iuvmid2z.Protocol().deserialize<List<_i19dt8gn.MealPeriodView>>(
        jsonSerialization['periods'],
      ),
      offers: _iuvmid2z.Protocol().deserialize<List<_i5n2857y.MealOfferView>>(
        jsonSerialization['offers'],
      ),
      myOffers: _iuvmid2z.Protocol().deserialize<List<_i5n2857y.MealOfferView>>(
        jsonSerialization['myOffers'],
      ),
      myClaims: _iuvmid2z.Protocol().deserialize<List<_i5n2857y.MealOfferView>>(
        jsonSerialization['myClaims'],
      ),
      menu: jsonSerialization['menu'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<List<_izd7sj3v.MealDishView>>(
              jsonSerialization['menu'],
            ),
      asks: jsonSerialization['asks'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<List<_i9tofrd9.MealAskView>>(
              jsonSerialization['asks'],
            ),
      trades: jsonSerialization['trades'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<List<_ibrgw9f2.MealTradeView>>(
              jsonSerialization['trades'],
            ),
      myAsks: jsonSerialization['myAsks'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<List<_i9tofrd9.MealAskView>>(
              jsonSerialization['myAsks'],
            ),
      myTrades: jsonSerialization['myTrades'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<List<_ibrgw9f2.MealTradeView>>(
              jsonSerialization['myTrades'],
            ),
      nextMealType: jsonSerialization['nextMealType'] == null
          ? null
          : _ikheoiie.MealType.fromJson(
              (jsonSerialization['nextMealType'] as String),
            ),
      nextMealDay: jsonSerialization['nextMealDay'] as String?,
    );
  }

  _iwtswu9h.Outcome outcome;

  DateTime now;

  String day;

  List<_i19dt8gn.MealPeriodView> periods;

  List<_i5n2857y.MealOfferView> offers;

  List<_i5n2857y.MealOfferView> myOffers;

  List<_i5n2857y.MealOfferView> myClaims;

  List<_izd7sj3v.MealDishView>? menu;

  List<_i9tofrd9.MealAskView>? asks;

  List<_ibrgw9f2.MealTradeView>? trades;

  List<_i9tofrd9.MealAskView>? myAsks;

  List<_ibrgw9f2.MealTradeView>? myTrades;

  _ikheoiie.MealType? nextMealType;

  String? nextMealDay;

  /// Returns a shallow copy of this [MealsTodayResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MealsTodayResult copyWith({
    _iwtswu9h.Outcome? outcome,
    DateTime? now,
    String? day,
    List<_i19dt8gn.MealPeriodView>? periods,
    List<_i5n2857y.MealOfferView>? offers,
    List<_i5n2857y.MealOfferView>? myOffers,
    List<_i5n2857y.MealOfferView>? myClaims,
    List<_izd7sj3v.MealDishView>? menu =
        const _isc.$UndefinedList<_izd7sj3v.MealDishView>(),
    List<_i9tofrd9.MealAskView>? asks =
        const _isc.$UndefinedList<_i9tofrd9.MealAskView>(),
    List<_ibrgw9f2.MealTradeView>? trades =
        const _isc.$UndefinedList<_ibrgw9f2.MealTradeView>(),
    List<_i9tofrd9.MealAskView>? myAsks =
        const _isc.$UndefinedList<_i9tofrd9.MealAskView>(),
    List<_ibrgw9f2.MealTradeView>? myTrades =
        const _isc.$UndefinedList<_ibrgw9f2.MealTradeView>(),
    _ikheoiie.MealType? nextMealType,
    String? nextMealDay,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MealsTodayResult',
      'outcome': outcome.toJson(),
      'now': now.toJson(),
      'day': day,
      'periods': periods.toJson(valueToJson: (v) => v.toJson()),
      'offers': offers.toJson(valueToJson: (v) => v.toJson()),
      'myOffers': myOffers.toJson(valueToJson: (v) => v.toJson()),
      'myClaims': myClaims.toJson(valueToJson: (v) => v.toJson()),
      if (menu != null) 'menu': menu?.toJson(valueToJson: (v) => v.toJson()),
      if (asks != null) 'asks': asks?.toJson(valueToJson: (v) => v.toJson()),
      if (trades != null)
        'trades': trades?.toJson(valueToJson: (v) => v.toJson()),
      if (myAsks != null)
        'myAsks': myAsks?.toJson(valueToJson: (v) => v.toJson()),
      if (myTrades != null)
        'myTrades': myTrades?.toJson(valueToJson: (v) => v.toJson()),
      if (nextMealType != null) 'nextMealType': nextMealType?.toJson(),
      if (nextMealDay != null) 'nextMealDay': nextMealDay,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MealsTodayResult',
      'outcome': outcome.toJsonForProtocol(),
      'now': now.toJson(),
      'day': day,
      'periods': periods.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'offers': offers.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'myOffers': myOffers.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'myClaims': myClaims.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (menu != null)
        'menu': menu?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (asks != null)
        'asks': asks?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (trades != null)
        'trades': trades?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (myAsks != null)
        'myAsks': myAsks?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (myTrades != null)
        'myTrades': myTrades?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (nextMealType != null) 'nextMealType': nextMealType?.toJson(),
      if (nextMealDay != null) 'nextMealDay': nextMealDay,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MealsTodayResultImpl extends MealsTodayResult {
  _MealsTodayResultImpl({
    required _iwtswu9h.Outcome outcome,
    required DateTime now,
    required String day,
    required List<_i19dt8gn.MealPeriodView> periods,
    required List<_i5n2857y.MealOfferView> offers,
    required List<_i5n2857y.MealOfferView> myOffers,
    required List<_i5n2857y.MealOfferView> myClaims,
    List<_izd7sj3v.MealDishView>? menu,
    List<_i9tofrd9.MealAskView>? asks,
    List<_ibrgw9f2.MealTradeView>? trades,
    List<_i9tofrd9.MealAskView>? myAsks,
    List<_ibrgw9f2.MealTradeView>? myTrades,
    _ikheoiie.MealType? nextMealType,
    String? nextMealDay,
  }) : super._(
         outcome: outcome,
         now: now,
         day: day,
         periods: periods,
         offers: offers,
         myOffers: myOffers,
         myClaims: myClaims,
         menu: menu,
         asks: asks,
         trades: trades,
         myAsks: myAsks,
         myTrades: myTrades,
         nextMealType: nextMealType,
         nextMealDay: nextMealDay,
       );

  /// Returns a shallow copy of this [MealsTodayResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MealsTodayResult copyWith({
    _iwtswu9h.Outcome? outcome,
    DateTime? now,
    String? day,
    List<_i19dt8gn.MealPeriodView>? periods,
    List<_i5n2857y.MealOfferView>? offers,
    List<_i5n2857y.MealOfferView>? myOffers,
    List<_i5n2857y.MealOfferView>? myClaims,
    List<_izd7sj3v.MealDishView>? menu =
        const _isc.$UndefinedList<_izd7sj3v.MealDishView>(),
    List<_i9tofrd9.MealAskView>? asks =
        const _isc.$UndefinedList<_i9tofrd9.MealAskView>(),
    List<_ibrgw9f2.MealTradeView>? trades =
        const _isc.$UndefinedList<_ibrgw9f2.MealTradeView>(),
    List<_i9tofrd9.MealAskView>? myAsks =
        const _isc.$UndefinedList<_i9tofrd9.MealAskView>(),
    List<_ibrgw9f2.MealTradeView>? myTrades =
        const _isc.$UndefinedList<_ibrgw9f2.MealTradeView>(),
    Object? nextMealType = _Undefined,
    Object? nextMealDay = _Undefined,
  }) {
    return MealsTodayResult(
      outcome: outcome ?? this.outcome.copyWith(),
      now: now ?? this.now,
      day: day ?? this.day,
      periods: periods ?? this.periods.map((e0) => e0.copyWith()).toList(),
      offers: offers ?? this.offers.map((e0) => e0.copyWith()).toList(),
      myOffers: myOffers ?? this.myOffers.map((e0) => e0.copyWith()).toList(),
      myClaims: myClaims ?? this.myClaims.map((e0) => e0.copyWith()).toList(),
      menu: menu is _isc.UndefinedSentinel
          ? this.menu?.map((e0) => e0.copyWith()).toList()
          : menu,
      asks: asks is _isc.UndefinedSentinel
          ? this.asks?.map((e0) => e0.copyWith()).toList()
          : asks,
      trades: trades is _isc.UndefinedSentinel
          ? this.trades?.map((e0) => e0.copyWith()).toList()
          : trades,
      myAsks: myAsks is _isc.UndefinedSentinel
          ? this.myAsks?.map((e0) => e0.copyWith()).toList()
          : myAsks,
      myTrades: myTrades is _isc.UndefinedSentinel
          ? this.myTrades?.map((e0) => e0.copyWith()).toList()
          : myTrades,
      nextMealType: nextMealType is _ikheoiie.MealType?
          ? nextMealType
          : this.nextMealType,
      nextMealDay: nextMealDay is String? ? nextMealDay : this.nextMealDay,
    );
  }
}
