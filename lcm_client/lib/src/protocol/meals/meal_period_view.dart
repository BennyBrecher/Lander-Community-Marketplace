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
import '../meals/meal_type.dart' as _ikheoiie;

abstract class MealPeriodView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MealPeriodView._({
    required this.type,
    required this.releaseAt,
    required this.open,
  });

  factory MealPeriodView({
    required _ikheoiie.MealType type,
    required DateTime releaseAt,
    required bool open,
  }) = _MealPeriodViewImpl;

  factory MealPeriodView.fromJson(Map<String, dynamic> jsonSerialization) {
    return MealPeriodView(
      type: _ikheoiie.MealType.fromJson((jsonSerialization['type'] as String)),
      releaseAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['releaseAt'],
      ),
      open: _isc.BoolJsonExtension.fromJson(jsonSerialization['open']),
    );
  }

  _ikheoiie.MealType type;

  DateTime releaseAt;

  bool open;

  /// Returns a shallow copy of this [MealPeriodView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MealPeriodView copyWith({
    _ikheoiie.MealType? type,
    DateTime? releaseAt,
    bool? open,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MealPeriodView',
      'type': type.toJson(),
      'releaseAt': releaseAt.toJson(),
      'open': open,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MealPeriodView',
      'type': type.toJson(),
      'releaseAt': releaseAt.toJson(),
      'open': open,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _MealPeriodViewImpl extends MealPeriodView {
  _MealPeriodViewImpl({
    required _ikheoiie.MealType type,
    required DateTime releaseAt,
    required bool open,
  }) : super._(
         type: type,
         releaseAt: releaseAt,
         open: open,
       );

  /// Returns a shallow copy of this [MealPeriodView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MealPeriodView copyWith({
    _ikheoiie.MealType? type,
    DateTime? releaseAt,
    bool? open,
  }) {
    return MealPeriodView(
      type: type ?? this.type,
      releaseAt: releaseAt ?? this.releaseAt,
      open: open ?? this.open,
    );
  }
}
