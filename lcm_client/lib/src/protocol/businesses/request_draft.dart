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

abstract class RequestDraft
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RequestDraft._({
    required this.title,
    this.categoryId,
    required this.details,
    this.budgetCents,
  });

  factory RequestDraft({
    required String title,
    int? categoryId,
    required String details,
    int? budgetCents,
  }) = _RequestDraftImpl;

  factory RequestDraft.fromJson(Map<String, dynamic> jsonSerialization) {
    return RequestDraft(
      title: jsonSerialization['title'] as String,
      categoryId: jsonSerialization['categoryId'] as int?,
      details: jsonSerialization['details'] as String,
      budgetCents: jsonSerialization['budgetCents'] as int?,
    );
  }

  String title;

  int? categoryId;

  String details;

  int? budgetCents;

  /// Returns a shallow copy of this [RequestDraft]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RequestDraft copyWith({
    String? title,
    int? categoryId,
    String? details,
    int? budgetCents,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RequestDraft',
      'title': title,
      if (categoryId != null) 'categoryId': categoryId,
      'details': details,
      if (budgetCents != null) 'budgetCents': budgetCents,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RequestDraft',
      'title': title,
      if (categoryId != null) 'categoryId': categoryId,
      'details': details,
      if (budgetCents != null) 'budgetCents': budgetCents,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RequestDraftImpl extends RequestDraft {
  _RequestDraftImpl({
    required String title,
    int? categoryId,
    required String details,
    int? budgetCents,
  }) : super._(
         title: title,
         categoryId: categoryId,
         details: details,
         budgetCents: budgetCents,
       );

  /// Returns a shallow copy of this [RequestDraft]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RequestDraft copyWith({
    String? title,
    Object? categoryId = _Undefined,
    String? details,
    Object? budgetCents = _Undefined,
  }) {
    return RequestDraft(
      title: title ?? this.title,
      categoryId: categoryId is int? ? categoryId : this.categoryId,
      details: details ?? this.details,
      budgetCents: budgetCents is int? ? budgetCents : this.budgetCents,
    );
  }
}
