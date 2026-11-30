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

abstract class CategoryView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  CategoryView._({
    required this.id,
    this.parentId,
    required this.kind,
    required this.slug,
    required this.name,
    required this.sortOrder,
    required this.freeOnly,
  });

  factory CategoryView({
    required int id,
    int? parentId,
    required _i8fxw2h0.CategoryKind kind,
    required String slug,
    required String name,
    required int sortOrder,
    required bool freeOnly,
  }) = _CategoryViewImpl;

  factory CategoryView.fromJson(Map<String, dynamic> jsonSerialization) {
    return CategoryView(
      id: jsonSerialization['id'] as int,
      parentId: jsonSerialization['parentId'] as int?,
      kind: _i8fxw2h0.CategoryKind.fromJson(
        (jsonSerialization['kind'] as String),
      ),
      slug: jsonSerialization['slug'] as String,
      name: jsonSerialization['name'] as String,
      sortOrder: jsonSerialization['sortOrder'] as int,
      freeOnly: _isc.BoolJsonExtension.fromJson(jsonSerialization['freeOnly']),
    );
  }

  int id;

  int? parentId;

  _i8fxw2h0.CategoryKind kind;

  String slug;

  String name;

  int sortOrder;

  bool freeOnly;

  /// Returns a shallow copy of this [CategoryView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CategoryView copyWith({
    int? id,
    int? parentId,
    _i8fxw2h0.CategoryKind? kind,
    String? slug,
    String? name,
    int? sortOrder,
    bool? freeOnly,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CategoryView',
      'id': id,
      if (parentId != null) 'parentId': parentId,
      'kind': kind.toJson(),
      'slug': slug,
      'name': name,
      'sortOrder': sortOrder,
      'freeOnly': freeOnly,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CategoryView',
      'id': id,
      if (parentId != null) 'parentId': parentId,
      'kind': kind.toJson(),
      'slug': slug,
      'name': name,
      'sortOrder': sortOrder,
      'freeOnly': freeOnly,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CategoryViewImpl extends CategoryView {
  _CategoryViewImpl({
    required int id,
    int? parentId,
    required _i8fxw2h0.CategoryKind kind,
    required String slug,
    required String name,
    required int sortOrder,
    required bool freeOnly,
  }) : super._(
         id: id,
         parentId: parentId,
         kind: kind,
         slug: slug,
         name: name,
         sortOrder: sortOrder,
         freeOnly: freeOnly,
       );

  /// Returns a shallow copy of this [CategoryView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  CategoryView copyWith({
    int? id,
    Object? parentId = _Undefined,
    _i8fxw2h0.CategoryKind? kind,
    String? slug,
    String? name,
    int? sortOrder,
    bool? freeOnly,
  }) {
    return CategoryView(
      id: id ?? this.id,
      parentId: parentId is int? ? parentId : this.parentId,
      kind: kind ?? this.kind,
      slug: slug ?? this.slug,
      name: name ?? this.name,
      sortOrder: sortOrder ?? this.sortOrder,
      freeOnly: freeOnly ?? this.freeOnly,
    );
  }
}
