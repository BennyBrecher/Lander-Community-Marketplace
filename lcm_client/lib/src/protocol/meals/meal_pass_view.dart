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

abstract class MealPassView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MealPassView._({
    required this.offerId,
    required this.giverId,
    required this.giverUsername,
    required this.receiverId,
    required this.receiverUsername,
    required this.type,
    required this.day,
    required this.claimedAt,
    required this.goodUntil,
    this.dishName,
    this.pairedOfferId,
  });

  factory MealPassView({
    required int offerId,
    required int giverId,
    required String giverUsername,
    required int receiverId,
    required String receiverUsername,
    required _ikheoiie.MealType type,
    required String day,
    required DateTime claimedAt,
    required DateTime goodUntil,
    String? dishName,
    int? pairedOfferId,
  }) = _MealPassViewImpl;

  factory MealPassView.fromJson(Map<String, dynamic> jsonSerialization) {
    return MealPassView(
      offerId: jsonSerialization['offerId'] as int,
      giverId: jsonSerialization['giverId'] as int,
      giverUsername: jsonSerialization['giverUsername'] as String,
      receiverId: jsonSerialization['receiverId'] as int,
      receiverUsername: jsonSerialization['receiverUsername'] as String,
      type: _ikheoiie.MealType.fromJson((jsonSerialization['type'] as String)),
      day: jsonSerialization['day'] as String,
      claimedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['claimedAt'],
      ),
      goodUntil: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['goodUntil'],
      ),
      dishName: jsonSerialization['dishName'] as String?,
      pairedOfferId: jsonSerialization['pairedOfferId'] as int?,
    );
  }

  int offerId;

  int giverId;

  String giverUsername;

  int receiverId;

  String receiverUsername;

  _ikheoiie.MealType type;

  String day;

  DateTime claimedAt;

  DateTime goodUntil;

  String? dishName;

  int? pairedOfferId;

  /// Returns a shallow copy of this [MealPassView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MealPassView copyWith({
    int? offerId,
    int? giverId,
    String? giverUsername,
    int? receiverId,
    String? receiverUsername,
    _ikheoiie.MealType? type,
    String? day,
    DateTime? claimedAt,
    DateTime? goodUntil,
    String? dishName,
    int? pairedOfferId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MealPassView',
      'offerId': offerId,
      'giverId': giverId,
      'giverUsername': giverUsername,
      'receiverId': receiverId,
      'receiverUsername': receiverUsername,
      'type': type.toJson(),
      'day': day,
      'claimedAt': claimedAt.toJson(),
      'goodUntil': goodUntil.toJson(),
      if (dishName != null) 'dishName': dishName,
      if (pairedOfferId != null) 'pairedOfferId': pairedOfferId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MealPassView',
      'offerId': offerId,
      'giverId': giverId,
      'giverUsername': giverUsername,
      'receiverId': receiverId,
      'receiverUsername': receiverUsername,
      'type': type.toJson(),
      'day': day,
      'claimedAt': claimedAt.toJson(),
      'goodUntil': goodUntil.toJson(),
      if (dishName != null) 'dishName': dishName,
      if (pairedOfferId != null) 'pairedOfferId': pairedOfferId,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MealPassViewImpl extends MealPassView {
  _MealPassViewImpl({
    required int offerId,
    required int giverId,
    required String giverUsername,
    required int receiverId,
    required String receiverUsername,
    required _ikheoiie.MealType type,
    required String day,
    required DateTime claimedAt,
    required DateTime goodUntil,
    String? dishName,
    int? pairedOfferId,
  }) : super._(
         offerId: offerId,
         giverId: giverId,
         giverUsername: giverUsername,
         receiverId: receiverId,
         receiverUsername: receiverUsername,
         type: type,
         day: day,
         claimedAt: claimedAt,
         goodUntil: goodUntil,
         dishName: dishName,
         pairedOfferId: pairedOfferId,
       );

  /// Returns a shallow copy of this [MealPassView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MealPassView copyWith({
    int? offerId,
    int? giverId,
    String? giverUsername,
    int? receiverId,
    String? receiverUsername,
    _ikheoiie.MealType? type,
    String? day,
    DateTime? claimedAt,
    DateTime? goodUntil,
    Object? dishName = _Undefined,
    Object? pairedOfferId = _Undefined,
  }) {
    return MealPassView(
      offerId: offerId ?? this.offerId,
      giverId: giverId ?? this.giverId,
      giverUsername: giverUsername ?? this.giverUsername,
      receiverId: receiverId ?? this.receiverId,
      receiverUsername: receiverUsername ?? this.receiverUsername,
      type: type ?? this.type,
      day: day ?? this.day,
      claimedAt: claimedAt ?? this.claimedAt,
      goodUntil: goodUntil ?? this.goodUntil,
      dishName: dishName is String? ? dishName : this.dishName,
      pairedOfferId: pairedOfferId is int? ? pairedOfferId : this.pairedOfferId,
    );
  }
}
