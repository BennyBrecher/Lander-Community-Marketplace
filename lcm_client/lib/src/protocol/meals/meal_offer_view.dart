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
import '../meals/meal_offer_state.dart' as _iet6zjtf;
import '../meals/meal_type.dart' as _ikheoiie;

abstract class MealOfferView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MealOfferView._({
    required this.id,
    required this.type,
    required this.day,
    required this.giverId,
    required this.giverUsername,
    required this.postedAt,
    required this.releaseAt,
    required this.state,
    this.claimerId,
    this.claimerUsername,
    this.claimedAt,
    this.conversationId,
    this.dishId,
    this.dishName,
    this.pairedOfferId,
  });

  factory MealOfferView({
    required int id,
    required _ikheoiie.MealType type,
    required String day,
    required int giverId,
    required String giverUsername,
    required DateTime postedAt,
    required DateTime releaseAt,
    required _iet6zjtf.MealOfferState state,
    int? claimerId,
    String? claimerUsername,
    DateTime? claimedAt,
    int? conversationId,
    int? dishId,
    String? dishName,
    int? pairedOfferId,
  }) = _MealOfferViewImpl;

  factory MealOfferView.fromJson(Map<String, dynamic> jsonSerialization) {
    return MealOfferView(
      id: jsonSerialization['id'] as int,
      type: _ikheoiie.MealType.fromJson((jsonSerialization['type'] as String)),
      day: jsonSerialization['day'] as String,
      giverId: jsonSerialization['giverId'] as int,
      giverUsername: jsonSerialization['giverUsername'] as String,
      postedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['postedAt'],
      ),
      releaseAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['releaseAt'],
      ),
      state: _iet6zjtf.MealOfferState.fromJson(
        (jsonSerialization['state'] as String),
      ),
      claimerId: jsonSerialization['claimerId'] as int?,
      claimerUsername: jsonSerialization['claimerUsername'] as String?,
      claimedAt: jsonSerialization['claimedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['claimedAt']),
      conversationId: jsonSerialization['conversationId'] as int?,
      dishId: jsonSerialization['dishId'] as int?,
      dishName: jsonSerialization['dishName'] as String?,
      pairedOfferId: jsonSerialization['pairedOfferId'] as int?,
    );
  }

  int id;

  _ikheoiie.MealType type;

  String day;

  int giverId;

  String giverUsername;

  DateTime postedAt;

  DateTime releaseAt;

  _iet6zjtf.MealOfferState state;

  int? claimerId;

  String? claimerUsername;

  DateTime? claimedAt;

  int? conversationId;

  int? dishId;

  String? dishName;

  int? pairedOfferId;

  /// Returns a shallow copy of this [MealOfferView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MealOfferView copyWith({
    int? id,
    _ikheoiie.MealType? type,
    String? day,
    int? giverId,
    String? giverUsername,
    DateTime? postedAt,
    DateTime? releaseAt,
    _iet6zjtf.MealOfferState? state,
    int? claimerId,
    String? claimerUsername,
    DateTime? claimedAt = const _isc.$UndefinedDateTime(),
    int? conversationId,
    int? dishId,
    String? dishName,
    int? pairedOfferId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MealOfferView',
      'id': id,
      'type': type.toJson(),
      'day': day,
      'giverId': giverId,
      'giverUsername': giverUsername,
      'postedAt': postedAt.toJson(),
      'releaseAt': releaseAt.toJson(),
      'state': state.toJson(),
      if (claimerId != null) 'claimerId': claimerId,
      if (claimerUsername != null) 'claimerUsername': claimerUsername,
      if (claimedAt != null) 'claimedAt': claimedAt?.toJson(),
      if (conversationId != null) 'conversationId': conversationId,
      if (dishId != null) 'dishId': dishId,
      if (dishName != null) 'dishName': dishName,
      if (pairedOfferId != null) 'pairedOfferId': pairedOfferId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MealOfferView',
      'id': id,
      'type': type.toJson(),
      'day': day,
      'giverId': giverId,
      'giverUsername': giverUsername,
      'postedAt': postedAt.toJson(),
      'releaseAt': releaseAt.toJson(),
      'state': state.toJson(),
      if (claimerId != null) 'claimerId': claimerId,
      if (claimerUsername != null) 'claimerUsername': claimerUsername,
      if (claimedAt != null) 'claimedAt': claimedAt?.toJson(),
      if (conversationId != null) 'conversationId': conversationId,
      if (dishId != null) 'dishId': dishId,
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

class _MealOfferViewImpl extends MealOfferView {
  _MealOfferViewImpl({
    required int id,
    required _ikheoiie.MealType type,
    required String day,
    required int giverId,
    required String giverUsername,
    required DateTime postedAt,
    required DateTime releaseAt,
    required _iet6zjtf.MealOfferState state,
    int? claimerId,
    String? claimerUsername,
    DateTime? claimedAt,
    int? conversationId,
    int? dishId,
    String? dishName,
    int? pairedOfferId,
  }) : super._(
         id: id,
         type: type,
         day: day,
         giverId: giverId,
         giverUsername: giverUsername,
         postedAt: postedAt,
         releaseAt: releaseAt,
         state: state,
         claimerId: claimerId,
         claimerUsername: claimerUsername,
         claimedAt: claimedAt,
         conversationId: conversationId,
         dishId: dishId,
         dishName: dishName,
         pairedOfferId: pairedOfferId,
       );

  /// Returns a shallow copy of this [MealOfferView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MealOfferView copyWith({
    int? id,
    _ikheoiie.MealType? type,
    String? day,
    int? giverId,
    String? giverUsername,
    DateTime? postedAt,
    DateTime? releaseAt,
    _iet6zjtf.MealOfferState? state,
    Object? claimerId = _Undefined,
    Object? claimerUsername = _Undefined,
    DateTime? claimedAt = const _isc.$UndefinedDateTime(),
    Object? conversationId = _Undefined,
    Object? dishId = _Undefined,
    Object? dishName = _Undefined,
    Object? pairedOfferId = _Undefined,
  }) {
    return MealOfferView(
      id: id ?? this.id,
      type: type ?? this.type,
      day: day ?? this.day,
      giverId: giverId ?? this.giverId,
      giverUsername: giverUsername ?? this.giverUsername,
      postedAt: postedAt ?? this.postedAt,
      releaseAt: releaseAt ?? this.releaseAt,
      state: state ?? this.state,
      claimerId: claimerId is int? ? claimerId : this.claimerId,
      claimerUsername: claimerUsername is String?
          ? claimerUsername
          : this.claimerUsername,
      claimedAt: claimedAt is _isc.UndefinedSentinel
          ? this.claimedAt
          : claimedAt,
      conversationId: conversationId is int?
          ? conversationId
          : this.conversationId,
      dishId: dishId is int? ? dishId : this.dishId,
      dishName: dishName is String? ? dishName : this.dishName,
      pairedOfferId: pairedOfferId is int? ? pairedOfferId : this.pairedOfferId,
    );
  }
}
