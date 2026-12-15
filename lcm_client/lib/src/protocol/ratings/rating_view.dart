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

abstract class RatingView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RatingView._({
    required this.id,
    required this.stars,
    this.body,
    required this.createdAt,
    required this.updatedAt,
    required this.reported,
  });

  factory RatingView({
    required int id,
    required int stars,
    String? body,
    required DateTime createdAt,
    required DateTime updatedAt,
    required bool reported,
  }) = _RatingViewImpl;

  factory RatingView.fromJson(Map<String, dynamic> jsonSerialization) {
    return RatingView(
      id: jsonSerialization['id'] as int,
      stars: jsonSerialization['stars'] as int,
      body: jsonSerialization['body'] as String?,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      updatedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
      reported: _isc.BoolJsonExtension.fromJson(jsonSerialization['reported']),
    );
  }

  int id;

  int stars;

  String? body;

  DateTime createdAt;

  DateTime updatedAt;

  bool reported;

  /// Returns a shallow copy of this [RatingView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RatingView copyWith({
    int? id,
    int? stars,
    String? body,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? reported,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RatingView',
      'id': id,
      'stars': stars,
      if (body != null) 'body': body,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
      'reported': reported,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RatingView',
      'id': id,
      'stars': stars,
      if (body != null) 'body': body,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
      'reported': reported,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RatingViewImpl extends RatingView {
  _RatingViewImpl({
    required int id,
    required int stars,
    String? body,
    required DateTime createdAt,
    required DateTime updatedAt,
    required bool reported,
  }) : super._(
         id: id,
         stars: stars,
         body: body,
         createdAt: createdAt,
         updatedAt: updatedAt,
         reported: reported,
       );

  /// Returns a shallow copy of this [RatingView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RatingView copyWith({
    int? id,
    int? stars,
    Object? body = _Undefined,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? reported,
  }) {
    return RatingView(
      id: id ?? this.id,
      stars: stars ?? this.stars,
      body: body is String? ? body : this.body,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      reported: reported ?? this.reported,
    );
  }
}
