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

abstract class ServiceDraft
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ServiceDraft._({
    required this.name,
    this.categoryId,
    required this.description,
    required this.priceNote,
    required this.hours,
    required this.area,
  });

  factory ServiceDraft({
    required String name,
    int? categoryId,
    required String description,
    required String priceNote,
    required String hours,
    required String area,
  }) = _ServiceDraftImpl;

  factory ServiceDraft.fromJson(Map<String, dynamic> jsonSerialization) {
    return ServiceDraft(
      name: jsonSerialization['name'] as String,
      categoryId: jsonSerialization['categoryId'] as int?,
      description: jsonSerialization['description'] as String,
      priceNote: jsonSerialization['priceNote'] as String,
      hours: jsonSerialization['hours'] as String,
      area: jsonSerialization['area'] as String,
    );
  }

  String name;

  int? categoryId;

  String description;

  String priceNote;

  String hours;

  String area;

  /// Returns a shallow copy of this [ServiceDraft]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ServiceDraft copyWith({
    String? name,
    int? categoryId,
    String? description,
    String? priceNote,
    String? hours,
    String? area,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ServiceDraft',
      'name': name,
      if (categoryId != null) 'categoryId': categoryId,
      'description': description,
      'priceNote': priceNote,
      'hours': hours,
      'area': area,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ServiceDraft',
      'name': name,
      if (categoryId != null) 'categoryId': categoryId,
      'description': description,
      'priceNote': priceNote,
      'hours': hours,
      'area': area,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ServiceDraftImpl extends ServiceDraft {
  _ServiceDraftImpl({
    required String name,
    int? categoryId,
    required String description,
    required String priceNote,
    required String hours,
    required String area,
  }) : super._(
         name: name,
         categoryId: categoryId,
         description: description,
         priceNote: priceNote,
         hours: hours,
         area: area,
       );

  /// Returns a shallow copy of this [ServiceDraft]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ServiceDraft copyWith({
    String? name,
    Object? categoryId = _Undefined,
    String? description,
    String? priceNote,
    String? hours,
    String? area,
  }) {
    return ServiceDraft(
      name: name ?? this.name,
      categoryId: categoryId is int? ? categoryId : this.categoryId,
      description: description ?? this.description,
      priceNote: priceNote ?? this.priceNote,
      hours: hours ?? this.hours,
      area: area ?? this.area,
    );
  }
}
