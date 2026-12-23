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
import '../meals/meal_type.dart' as _ikheoiie;

abstract class MealDishView
    implements _is.SerializableModel, _is.ProtocolSerialization {
  MealDishView._({
    required this.id,
    required this.type,
    required this.name,
    required this.weekdays,
  });

  factory MealDishView({
    required int id,
    required _ikheoiie.MealType type,
    required String name,
    required List<int> weekdays,
  }) = _MealDishViewImpl;

  factory MealDishView.fromJson(Map<String, dynamic> jsonSerialization) {
    return MealDishView(
      id: jsonSerialization['id'] as int,
      type: _ikheoiie.MealType.fromJson((jsonSerialization['type'] as String)),
      name: jsonSerialization['name'] as String,
      weekdays: _iayh4srm.Protocol().deserialize<List<int>>(
        jsonSerialization['weekdays'],
      ),
    );
  }

  int id;

  _ikheoiie.MealType type;

  String name;

  List<int> weekdays;

  /// Returns a shallow copy of this [MealDishView]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  MealDishView copyWith({
    int? id,
    _ikheoiie.MealType? type,
    String? name,
    List<int>? weekdays,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MealDishView',
      'id': id,
      'type': type.toJson(),
      'name': name,
      'weekdays': weekdays.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MealDishView',
      'id': id,
      'type': type.toJson(),
      'name': name,
      'weekdays': weekdays.toJson(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _MealDishViewImpl extends MealDishView {
  _MealDishViewImpl({
    required int id,
    required _ikheoiie.MealType type,
    required String name,
    required List<int> weekdays,
  }) : super._(
         id: id,
         type: type,
         name: name,
         weekdays: weekdays,
       );

  /// Returns a shallow copy of this [MealDishView]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  MealDishView copyWith({
    int? id,
    _ikheoiie.MealType? type,
    String? name,
    List<int>? weekdays,
  }) {
    return MealDishView(
      id: id ?? this.id,
      type: type ?? this.type,
      name: name ?? this.name,
      weekdays: weekdays ?? this.weekdays.map((e0) => e0).toList(),
    );
  }
}
