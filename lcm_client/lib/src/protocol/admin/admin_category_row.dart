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
import '../listings/category_kind.dart' as _i8fxw2h0;

abstract class AdminCategoryRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AdminCategoryRow._({
    required this.id,
    this.parentId,
    required this.kind,
    required this.slug,
    required this.name,
    required this.sortOrder,
    required this.freeOnly,
    required this.retired,
    this.retiredAt,
    required this.uses,
    required this.protected,
  });

  factory AdminCategoryRow({
    required int id,
    int? parentId,
    required _i8fxw2h0.CategoryKind kind,
    required String slug,
    required String name,
    required int sortOrder,
    required bool freeOnly,
    required bool retired,
    DateTime? retiredAt,
    required int uses,
    required bool protected,
  }) = _AdminCategoryRowImpl;

  factory AdminCategoryRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminCategoryRow(
      id: jsonSerialization['id'] as int,
      parentId: jsonSerialization['parentId'] as int?,
      kind: _i8fxw2h0.CategoryKind.fromJson(
        (jsonSerialization['kind'] as String),
      ),
      slug: jsonSerialization['slug'] as String,
      name: jsonSerialization['name'] as String,
      sortOrder: jsonSerialization['sortOrder'] as int,
      freeOnly: _isc.BoolJsonExtension.fromJson(jsonSerialization['freeOnly']),
      retired: _isc.BoolJsonExtension.fromJson(jsonSerialization['retired']),
      retiredAt: jsonSerialization['retiredAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['retiredAt']),
      uses: jsonSerialization['uses'] as int,
      protected: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['protected'],
      ),
    );
  }

  int id;

  int? parentId;

  _i8fxw2h0.CategoryKind kind;

  String slug;

  String name;

  int sortOrder;

  bool freeOnly;

  bool retired;

  DateTime? retiredAt;

  int uses;

  bool protected;

  /// Returns a shallow copy of this [AdminCategoryRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AdminCategoryRow copyWith({
    int? id,
    int? parentId,
    _i8fxw2h0.CategoryKind? kind,
    String? slug,
    String? name,
    int? sortOrder,
    bool? freeOnly,
    bool? retired,
    DateTime? retiredAt = const _isc.$UndefinedDateTime(),
    int? uses,
    bool? protected,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminCategoryRow',
      'id': id,
      if (parentId != null) 'parentId': parentId,
      'kind': kind.toJson(),
      'slug': slug,
      'name': name,
      'sortOrder': sortOrder,
      'freeOnly': freeOnly,
      'retired': retired,
      if (retiredAt != null) 'retiredAt': retiredAt?.toJson(),
      'uses': uses,
      'protected': protected,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminCategoryRow',
      'id': id,
      if (parentId != null) 'parentId': parentId,
      'kind': kind.toJson(),
      'slug': slug,
      'name': name,
      'sortOrder': sortOrder,
      'freeOnly': freeOnly,
      'retired': retired,
      if (retiredAt != null) 'retiredAt': retiredAt?.toJson(),
      'uses': uses,
      'protected': protected,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AdminCategoryRowImpl extends AdminCategoryRow {
  _AdminCategoryRowImpl({
    required int id,
    int? parentId,
    required _i8fxw2h0.CategoryKind kind,
    required String slug,
    required String name,
    required int sortOrder,
    required bool freeOnly,
    required bool retired,
    DateTime? retiredAt,
    required int uses,
    required bool protected,
  }) : super._(
         id: id,
         parentId: parentId,
         kind: kind,
         slug: slug,
         name: name,
         sortOrder: sortOrder,
         freeOnly: freeOnly,
         retired: retired,
         retiredAt: retiredAt,
         uses: uses,
         protected: protected,
       );

  /// Returns a shallow copy of this [AdminCategoryRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AdminCategoryRow copyWith({
    int? id,
    Object? parentId = _Undefined,
    _i8fxw2h0.CategoryKind? kind,
    String? slug,
    String? name,
    int? sortOrder,
    bool? freeOnly,
    bool? retired,
    DateTime? retiredAt = const _isc.$UndefinedDateTime(),
    int? uses,
    bool? protected,
  }) {
    return AdminCategoryRow(
      id: id ?? this.id,
      parentId: parentId is int? ? parentId : this.parentId,
      kind: kind ?? this.kind,
      slug: slug ?? this.slug,
      name: name ?? this.name,
      sortOrder: sortOrder ?? this.sortOrder,
      freeOnly: freeOnly ?? this.freeOnly,
      retired: retired ?? this.retired,
      retiredAt: retiredAt is _isc.UndefinedSentinel
          ? this.retiredAt
          : retiredAt,
      uses: uses ?? this.uses,
      protected: protected ?? this.protected,
    );
  }
}
