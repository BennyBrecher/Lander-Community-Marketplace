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
import '../meals/meal_type.dart' as _ikheoiie;

abstract class AdminMealDishRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AdminMealDishRow._({
    required this.id,
    required this.collegeId,
    required this.type,
    required this.name,
    required this.weekdays,
    required this.active,
    required this.sortOrder,
  });

  factory AdminMealDishRow({
    required int id,
    required int collegeId,
    required _ikheoiie.MealType type,
    required String name,
    required List<int> weekdays,
    required bool active,
    required int sortOrder,
  }) = _AdminMealDishRowImpl;

  factory AdminMealDishRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminMealDishRow(
      id: jsonSerialization['id'] as int,
      collegeId: jsonSerialization['collegeId'] as int,
      type: _ikheoiie.MealType.fromJson((jsonSerialization['type'] as String)),
      name: jsonSerialization['name'] as String,
      weekdays: _iuvmid2z.Protocol().deserialize<List<int>>(
        jsonSerialization['weekdays'],
      ),
      active: _isc.BoolJsonExtension.fromJson(jsonSerialization['active']),
      sortOrder: jsonSerialization['sortOrder'] as int,
    );
  }

  int id;

  int collegeId;

  _ikheoiie.MealType type;

  String name;

  List<int> weekdays;

  bool active;

  int sortOrder;

  /// Returns a shallow copy of this [AdminMealDishRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AdminMealDishRow copyWith({
    int? id,
    int? collegeId,
    _ikheoiie.MealType? type,
    String? name,
    List<int>? weekdays,
    bool? active,
    int? sortOrder,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminMealDishRow',
      'id': id,
      'collegeId': collegeId,
      'type': type.toJson(),
      'name': name,
      'weekdays': weekdays.toJson(),
      'active': active,
      'sortOrder': sortOrder,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminMealDishRow',
      'id': id,
      'collegeId': collegeId,
      'type': type.toJson(),
      'name': name,
      'weekdays': weekdays.toJson(),
      'active': active,
      'sortOrder': sortOrder,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AdminMealDishRowImpl extends AdminMealDishRow {
  _AdminMealDishRowImpl({
    required int id,
    required int collegeId,
    required _ikheoiie.MealType type,
    required String name,
    required List<int> weekdays,
    required bool active,
    required int sortOrder,
  }) : super._(
         id: id,
         collegeId: collegeId,
         type: type,
         name: name,
         weekdays: weekdays,
         active: active,
         sortOrder: sortOrder,
       );

  /// Returns a shallow copy of this [AdminMealDishRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AdminMealDishRow copyWith({
    int? id,
    int? collegeId,
    _ikheoiie.MealType? type,
    String? name,
    List<int>? weekdays,
    bool? active,
    int? sortOrder,
  }) {
    return AdminMealDishRow(
      id: id ?? this.id,
      collegeId: collegeId ?? this.collegeId,
      type: type ?? this.type,
      name: name ?? this.name,
      weekdays: weekdays ?? this.weekdays.map((e0) => e0).toList(),
      active: active ?? this.active,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}
