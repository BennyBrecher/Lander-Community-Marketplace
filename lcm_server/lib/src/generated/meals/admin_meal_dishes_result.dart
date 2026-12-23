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
import '../meals/admin_meal_dish_row.dart' as _is0fu03q;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class AdminMealDishesResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  AdminMealDishesResult._({
    required this.outcome,
    required this.dishes,
  });

  factory AdminMealDishesResult({
    required _iwtswu9h.Outcome outcome,
    required List<_is0fu03q.AdminMealDishRow> dishes,
  }) = _AdminMealDishesResultImpl;

  factory AdminMealDishesResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return AdminMealDishesResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      dishes: _iayh4srm.Protocol()
          .deserialize<List<_is0fu03q.AdminMealDishRow>>(
            jsonSerialization['dishes'],
          ),
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_is0fu03q.AdminMealDishRow> dishes;

  /// Returns a shallow copy of this [AdminMealDishesResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AdminMealDishesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_is0fu03q.AdminMealDishRow>? dishes,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminMealDishesResult',
      'outcome': outcome.toJson(),
      'dishes': dishes.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminMealDishesResult',
      'outcome': outcome.toJsonForProtocol(),
      'dishes': dishes.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _AdminMealDishesResultImpl extends AdminMealDishesResult {
  _AdminMealDishesResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_is0fu03q.AdminMealDishRow> dishes,
  }) : super._(
         outcome: outcome,
         dishes: dishes,
       );

  /// Returns a shallow copy of this [AdminMealDishesResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AdminMealDishesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_is0fu03q.AdminMealDishRow>? dishes,
  }) {
    return AdminMealDishesResult(
      outcome: outcome ?? this.outcome.copyWith(),
      dishes: dishes ?? this.dishes.map((e0) => e0.copyWith()).toList(),
    );
  }
}
