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
import '../meals/meal_ask_view.dart' as _i9tofrd9;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class MealAskResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  MealAskResult._({
    required this.outcome,
    required this.now,
    this.ask,
  });

  factory MealAskResult({
    required _iwtswu9h.Outcome outcome,
    required DateTime now,
    _i9tofrd9.MealAskView? ask,
  }) = _MealAskResultImpl;

  factory MealAskResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return MealAskResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      now: _is.DateTimeJsonExtension.fromJson(jsonSerialization['now']),
      ask: jsonSerialization['ask'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_i9tofrd9.MealAskView>(
              jsonSerialization['ask'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  DateTime now;

  _i9tofrd9.MealAskView? ask;

  /// Returns a shallow copy of this [MealAskResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  MealAskResult copyWith({
    _iwtswu9h.Outcome? outcome,
    DateTime? now,
    _i9tofrd9.MealAskView? ask = const _UndefinedMealAskResult$ask(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MealAskResult',
      'outcome': outcome.toJson(),
      'now': now.toJson(),
      if (ask != null) 'ask': ask?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MealAskResult',
      'outcome': outcome.toJsonForProtocol(),
      'now': now.toJson(),
      if (ask != null) 'ask': ask?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _UndefinedMealAskResult$ask extends _is.UndefinedSentinel
    implements _i9tofrd9.MealAskView {
  const _UndefinedMealAskResult$ask();
}

class _MealAskResultImpl extends MealAskResult {
  _MealAskResultImpl({
    required _iwtswu9h.Outcome outcome,
    required DateTime now,
    _i9tofrd9.MealAskView? ask,
  }) : super._(
         outcome: outcome,
         now: now,
         ask: ask,
       );

  /// Returns a shallow copy of this [MealAskResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  MealAskResult copyWith({
    _iwtswu9h.Outcome? outcome,
    DateTime? now,
    _i9tofrd9.MealAskView? ask = const _UndefinedMealAskResult$ask(),
  }) {
    return MealAskResult(
      outcome: outcome ?? this.outcome.copyWith(),
      now: now ?? this.now,
      ask: ask is _is.UndefinedSentinel ? this.ask?.copyWith() : ask,
    );
  }
}
