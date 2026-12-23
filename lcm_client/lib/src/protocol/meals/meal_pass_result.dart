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
import '../meals/meal_pass_view.dart' as _i460qs3w;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class MealPassResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MealPassResult._({
    required this.outcome,
    required this.now,
    this.pass,
  });

  factory MealPassResult({
    required _iwtswu9h.Outcome outcome,
    required DateTime now,
    _i460qs3w.MealPassView? pass,
  }) = _MealPassResultImpl;

  factory MealPassResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return MealPassResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      now: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['now']),
      pass: jsonSerialization['pass'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_i460qs3w.MealPassView>(
              jsonSerialization['pass'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  DateTime now;

  _i460qs3w.MealPassView? pass;

  /// Returns a shallow copy of this [MealPassResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MealPassResult copyWith({
    _iwtswu9h.Outcome? outcome,
    DateTime? now,
    _i460qs3w.MealPassView? pass = const _UndefinedMealPassResult$pass(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MealPassResult',
      'outcome': outcome.toJson(),
      'now': now.toJson(),
      if (pass != null) 'pass': pass?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MealPassResult',
      'outcome': outcome.toJsonForProtocol(),
      'now': now.toJson(),
      if (pass != null) 'pass': pass?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _UndefinedMealPassResult$pass extends _isc.UndefinedSentinel
    implements _i460qs3w.MealPassView {
  const _UndefinedMealPassResult$pass();
}

class _MealPassResultImpl extends MealPassResult {
  _MealPassResultImpl({
    required _iwtswu9h.Outcome outcome,
    required DateTime now,
    _i460qs3w.MealPassView? pass,
  }) : super._(
         outcome: outcome,
         now: now,
         pass: pass,
       );

  /// Returns a shallow copy of this [MealPassResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MealPassResult copyWith({
    _iwtswu9h.Outcome? outcome,
    DateTime? now,
    _i460qs3w.MealPassView? pass = const _UndefinedMealPassResult$pass(),
  }) {
    return MealPassResult(
      outcome: outcome ?? this.outcome.copyWith(),
      now: now ?? this.now,
      pass: pass is _isc.UndefinedSentinel ? this.pass?.copyWith() : pass,
    );
  }
}
