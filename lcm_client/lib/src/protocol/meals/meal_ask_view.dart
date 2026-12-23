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
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../meals/meal_ask_state.dart' as _iznsrsm7;
import '../meals/meal_type.dart' as _ikheoiie;

abstract class MealAskView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MealAskView._({
    required this.id,
    required this.type,
    required this.day,
    required this.askerId,
    required this.askerUsername,
    this.dishId,
    this.dishName,
    this.note,
    required this.postedAt,
    required this.releaseAt,
    required this.state,
    this.offerId,
  });

  factory MealAskView({
    required int id,
    required _ikheoiie.MealType type,
    required String day,
    required int askerId,
    required String askerUsername,
    int? dishId,
    String? dishName,
    String? note,
    required DateTime postedAt,
    required DateTime releaseAt,
    required _iznsrsm7.MealAskState state,
    int? offerId,
  }) = _MealAskViewImpl;

  factory MealAskView.fromJson(Map<String, dynamic> jsonSerialization) {
    return MealAskView(
      id: jsonSerialization['id'] as int,
      type: _ikheoiie.MealType.fromJson((jsonSerialization['type'] as String)),
      day: jsonSerialization['day'] as String,
      askerId: jsonSerialization['askerId'] as int,
      askerUsername: jsonSerialization['askerUsername'] as String,
      dishId: jsonSerialization['dishId'] as int?,
      dishName: jsonSerialization['dishName'] as String?,
      note: jsonSerialization['note'] as String?,
      postedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['postedAt'],
      ),
      releaseAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['releaseAt'],
      ),
      state: _iznsrsm7.MealAskState.fromJson(
        (jsonSerialization['state'] as String),
      ),
      offerId: jsonSerialization['offerId'] as int?,
    );
  }

  int id;

  _ikheoiie.MealType type;

  String day;

  int askerId;

  String askerUsername;

  int? dishId;

  String? dishName;

  String? note;

  DateTime postedAt;

  DateTime releaseAt;

  _iznsrsm7.MealAskState state;

  int? offerId;

  /// Returns a shallow copy of this [MealAskView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MealAskView copyWith({
    int? id,
    _ikheoiie.MealType? type,
    String? day,
    int? askerId,
    String? askerUsername,
    int? dishId,
    String? dishName,
    String? note,
    DateTime? postedAt,
    DateTime? releaseAt,
    _iznsrsm7.MealAskState? state,
    int? offerId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MealAskView',
      'id': id,
      'type': type.toJson(),
      'day': day,
      'askerId': askerId,
      'askerUsername': askerUsername,
      if (dishId != null) 'dishId': dishId,
      if (dishName != null) 'dishName': dishName,
      if (note != null) 'note': note,
      'postedAt': postedAt.toJson(),
      'releaseAt': releaseAt.toJson(),
      'state': state.toJson(),
      if (offerId != null) 'offerId': offerId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MealAskView',
      'id': id,
      'type': type.toJson(),
      'day': day,
      'askerId': askerId,
      'askerUsername': askerUsername,
      if (dishId != null) 'dishId': dishId,
      if (dishName != null) 'dishName': dishName,
      if (note != null) 'note': note,
      'postedAt': postedAt.toJson(),
      'releaseAt': releaseAt.toJson(),
      'state': state.toJson(),
      if (offerId != null) 'offerId': offerId,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MealAskViewImpl extends MealAskView {
  _MealAskViewImpl({
    required int id,
    required _ikheoiie.MealType type,
    required String day,
    required int askerId,
    required String askerUsername,
    int? dishId,
    String? dishName,
    String? note,
    required DateTime postedAt,
    required DateTime releaseAt,
    required _iznsrsm7.MealAskState state,
    int? offerId,
  }) : super._(
         id: id,
         type: type,
         day: day,
         askerId: askerId,
         askerUsername: askerUsername,
         dishId: dishId,
         dishName: dishName,
         note: note,
         postedAt: postedAt,
         releaseAt: releaseAt,
         state: state,
         offerId: offerId,
       );

  /// Returns a shallow copy of this [MealAskView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MealAskView copyWith({
    int? id,
    _ikheoiie.MealType? type,
    String? day,
    int? askerId,
    String? askerUsername,
    Object? dishId = _Undefined,
    Object? dishName = _Undefined,
    Object? note = _Undefined,
    DateTime? postedAt,
    DateTime? releaseAt,
    _iznsrsm7.MealAskState? state,
    Object? offerId = _Undefined,
  }) {
    return MealAskView(
      id: id ?? this.id,
      type: type ?? this.type,
      day: day ?? this.day,
      askerId: askerId ?? this.askerId,
      askerUsername: askerUsername ?? this.askerUsername,
      dishId: dishId is int? ? dishId : this.dishId,
      dishName: dishName is String? ? dishName : this.dishName,
      note: note is String? ? note : this.note,
      postedAt: postedAt ?? this.postedAt,
      releaseAt: releaseAt ?? this.releaseAt,
      state: state ?? this.state,
      offerId: offerId is int? ? offerId : this.offerId,
    );
  }
}
