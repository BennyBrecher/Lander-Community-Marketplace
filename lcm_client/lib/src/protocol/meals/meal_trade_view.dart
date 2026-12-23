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
import '../meals/meal_trade_state.dart' as _iegzzons;
import '../meals/meal_type.dart' as _ikheoiie;

abstract class MealTradeView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MealTradeView._({
    required this.id,
    required this.type,
    required this.day,
    required this.ownerId,
    required this.ownerUsername,
    required this.haveDishId,
    required this.haveDishName,
    this.wantDishId,
    this.wantDishName,
    required this.postedAt,
    required this.releaseAt,
    required this.state,
    this.partnerId,
    this.partnerUsername,
    this.giveOfferId,
    this.getOfferId,
  });

  factory MealTradeView({
    required int id,
    required _ikheoiie.MealType type,
    required String day,
    required int ownerId,
    required String ownerUsername,
    required int haveDishId,
    required String haveDishName,
    int? wantDishId,
    String? wantDishName,
    required DateTime postedAt,
    required DateTime releaseAt,
    required _iegzzons.MealTradeState state,
    int? partnerId,
    String? partnerUsername,
    int? giveOfferId,
    int? getOfferId,
  }) = _MealTradeViewImpl;

  factory MealTradeView.fromJson(Map<String, dynamic> jsonSerialization) {
    return MealTradeView(
      id: jsonSerialization['id'] as int,
      type: _ikheoiie.MealType.fromJson((jsonSerialization['type'] as String)),
      day: jsonSerialization['day'] as String,
      ownerId: jsonSerialization['ownerId'] as int,
      ownerUsername: jsonSerialization['ownerUsername'] as String,
      haveDishId: jsonSerialization['haveDishId'] as int,
      haveDishName: jsonSerialization['haveDishName'] as String,
      wantDishId: jsonSerialization['wantDishId'] as int?,
      wantDishName: jsonSerialization['wantDishName'] as String?,
      postedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['postedAt'],
      ),
      releaseAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['releaseAt'],
      ),
      state: _iegzzons.MealTradeState.fromJson(
        (jsonSerialization['state'] as String),
      ),
      partnerId: jsonSerialization['partnerId'] as int?,
      partnerUsername: jsonSerialization['partnerUsername'] as String?,
      giveOfferId: jsonSerialization['giveOfferId'] as int?,
      getOfferId: jsonSerialization['getOfferId'] as int?,
    );
  }

  int id;

  _ikheoiie.MealType type;

  String day;

  int ownerId;

  String ownerUsername;

  int haveDishId;

  String haveDishName;

  int? wantDishId;

  String? wantDishName;

  DateTime postedAt;

  DateTime releaseAt;

  _iegzzons.MealTradeState state;

  int? partnerId;

  String? partnerUsername;

  int? giveOfferId;

  int? getOfferId;

  /// Returns a shallow copy of this [MealTradeView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MealTradeView copyWith({
    int? id,
    _ikheoiie.MealType? type,
    String? day,
    int? ownerId,
    String? ownerUsername,
    int? haveDishId,
    String? haveDishName,
    int? wantDishId,
    String? wantDishName,
    DateTime? postedAt,
    DateTime? releaseAt,
    _iegzzons.MealTradeState? state,
    int? partnerId,
    String? partnerUsername,
    int? giveOfferId,
    int? getOfferId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MealTradeView',
      'id': id,
      'type': type.toJson(),
      'day': day,
      'ownerId': ownerId,
      'ownerUsername': ownerUsername,
      'haveDishId': haveDishId,
      'haveDishName': haveDishName,
      if (wantDishId != null) 'wantDishId': wantDishId,
      if (wantDishName != null) 'wantDishName': wantDishName,
      'postedAt': postedAt.toJson(),
      'releaseAt': releaseAt.toJson(),
      'state': state.toJson(),
      if (partnerId != null) 'partnerId': partnerId,
      if (partnerUsername != null) 'partnerUsername': partnerUsername,
      if (giveOfferId != null) 'giveOfferId': giveOfferId,
      if (getOfferId != null) 'getOfferId': getOfferId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MealTradeView',
      'id': id,
      'type': type.toJson(),
      'day': day,
      'ownerId': ownerId,
      'ownerUsername': ownerUsername,
      'haveDishId': haveDishId,
      'haveDishName': haveDishName,
      if (wantDishId != null) 'wantDishId': wantDishId,
      if (wantDishName != null) 'wantDishName': wantDishName,
      'postedAt': postedAt.toJson(),
      'releaseAt': releaseAt.toJson(),
      'state': state.toJson(),
      if (partnerId != null) 'partnerId': partnerId,
      if (partnerUsername != null) 'partnerUsername': partnerUsername,
      if (giveOfferId != null) 'giveOfferId': giveOfferId,
      if (getOfferId != null) 'getOfferId': getOfferId,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MealTradeViewImpl extends MealTradeView {
  _MealTradeViewImpl({
    required int id,
    required _ikheoiie.MealType type,
    required String day,
    required int ownerId,
    required String ownerUsername,
    required int haveDishId,
    required String haveDishName,
    int? wantDishId,
    String? wantDishName,
    required DateTime postedAt,
    required DateTime releaseAt,
    required _iegzzons.MealTradeState state,
    int? partnerId,
    String? partnerUsername,
    int? giveOfferId,
    int? getOfferId,
  }) : super._(
         id: id,
         type: type,
         day: day,
         ownerId: ownerId,
         ownerUsername: ownerUsername,
         haveDishId: haveDishId,
         haveDishName: haveDishName,
         wantDishId: wantDishId,
         wantDishName: wantDishName,
         postedAt: postedAt,
         releaseAt: releaseAt,
         state: state,
         partnerId: partnerId,
         partnerUsername: partnerUsername,
         giveOfferId: giveOfferId,
         getOfferId: getOfferId,
       );

  /// Returns a shallow copy of this [MealTradeView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MealTradeView copyWith({
    int? id,
    _ikheoiie.MealType? type,
    String? day,
    int? ownerId,
    String? ownerUsername,
    int? haveDishId,
    String? haveDishName,
    Object? wantDishId = _Undefined,
    Object? wantDishName = _Undefined,
    DateTime? postedAt,
    DateTime? releaseAt,
    _iegzzons.MealTradeState? state,
    Object? partnerId = _Undefined,
    Object? partnerUsername = _Undefined,
    Object? giveOfferId = _Undefined,
    Object? getOfferId = _Undefined,
  }) {
    return MealTradeView(
      id: id ?? this.id,
      type: type ?? this.type,
      day: day ?? this.day,
      ownerId: ownerId ?? this.ownerId,
      ownerUsername: ownerUsername ?? this.ownerUsername,
      haveDishId: haveDishId ?? this.haveDishId,
      haveDishName: haveDishName ?? this.haveDishName,
      wantDishId: wantDishId is int? ? wantDishId : this.wantDishId,
      wantDishName: wantDishName is String? ? wantDishName : this.wantDishName,
      postedAt: postedAt ?? this.postedAt,
      releaseAt: releaseAt ?? this.releaseAt,
      state: state ?? this.state,
      partnerId: partnerId is int? ? partnerId : this.partnerId,
      partnerUsername: partnerUsername is String?
          ? partnerUsername
          : this.partnerUsername,
      giveOfferId: giveOfferId is int? ? giveOfferId : this.giveOfferId,
      getOfferId: getOfferId is int? ? getOfferId : this.getOfferId,
    );
  }
}
