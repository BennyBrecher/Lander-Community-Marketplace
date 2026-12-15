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
import '../ratings/rating_basis_kind.dart' as _izkelzbp;

abstract class RatingAboutMe
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RatingAboutMe._({
    required this.id,
    required this.stars,
    this.body,
    required this.createdAt,
    required this.updatedAt,
    required this.basedOnKind,
    required this.basedOnId,
    this.basedOnTitle,
    required this.reported,
  });

  factory RatingAboutMe({
    required int id,
    required int stars,
    String? body,
    required DateTime createdAt,
    required DateTime updatedAt,
    required _izkelzbp.RatingBasisKind basedOnKind,
    required int basedOnId,
    String? basedOnTitle,
    required bool reported,
  }) = _RatingAboutMeImpl;

  factory RatingAboutMe.fromJson(Map<String, dynamic> jsonSerialization) {
    return RatingAboutMe(
      id: jsonSerialization['id'] as int,
      stars: jsonSerialization['stars'] as int,
      body: jsonSerialization['body'] as String?,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      updatedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
      basedOnKind: _izkelzbp.RatingBasisKind.fromJson(
        (jsonSerialization['basedOnKind'] as String),
      ),
      basedOnId: jsonSerialization['basedOnId'] as int,
      basedOnTitle: jsonSerialization['basedOnTitle'] as String?,
      reported: _isc.BoolJsonExtension.fromJson(jsonSerialization['reported']),
    );
  }

  int id;

  int stars;

  String? body;

  DateTime createdAt;

  DateTime updatedAt;

  _izkelzbp.RatingBasisKind basedOnKind;

  int basedOnId;

  String? basedOnTitle;

  bool reported;

  /// Returns a shallow copy of this [RatingAboutMe]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RatingAboutMe copyWith({
    int? id,
    int? stars,
    String? body,
    DateTime? createdAt,
    DateTime? updatedAt,
    _izkelzbp.RatingBasisKind? basedOnKind,
    int? basedOnId,
    String? basedOnTitle,
    bool? reported,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RatingAboutMe',
      'id': id,
      'stars': stars,
      if (body != null) 'body': body,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
      'basedOnKind': basedOnKind.toJson(),
      'basedOnId': basedOnId,
      if (basedOnTitle != null) 'basedOnTitle': basedOnTitle,
      'reported': reported,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RatingAboutMe',
      'id': id,
      'stars': stars,
      if (body != null) 'body': body,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
      'basedOnKind': basedOnKind.toJson(),
      'basedOnId': basedOnId,
      if (basedOnTitle != null) 'basedOnTitle': basedOnTitle,
      'reported': reported,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RatingAboutMeImpl extends RatingAboutMe {
  _RatingAboutMeImpl({
    required int id,
    required int stars,
    String? body,
    required DateTime createdAt,
    required DateTime updatedAt,
    required _izkelzbp.RatingBasisKind basedOnKind,
    required int basedOnId,
    String? basedOnTitle,
    required bool reported,
  }) : super._(
         id: id,
         stars: stars,
         body: body,
         createdAt: createdAt,
         updatedAt: updatedAt,
         basedOnKind: basedOnKind,
         basedOnId: basedOnId,
         basedOnTitle: basedOnTitle,
         reported: reported,
       );

  /// Returns a shallow copy of this [RatingAboutMe]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RatingAboutMe copyWith({
    int? id,
    int? stars,
    Object? body = _Undefined,
    DateTime? createdAt,
    DateTime? updatedAt,
    _izkelzbp.RatingBasisKind? basedOnKind,
    int? basedOnId,
    Object? basedOnTitle = _Undefined,
    bool? reported,
  }) {
    return RatingAboutMe(
      id: id ?? this.id,
      stars: stars ?? this.stars,
      body: body is String? ? body : this.body,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      basedOnKind: basedOnKind ?? this.basedOnKind,
      basedOnId: basedOnId ?? this.basedOnId,
      basedOnTitle: basedOnTitle is String? ? basedOnTitle : this.basedOnTitle,
      reported: reported ?? this.reported,
    );
  }
}
