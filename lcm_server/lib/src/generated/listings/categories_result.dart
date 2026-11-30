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
import 'package:lcm_server/src/generated/protocol.dart' as _iayh4srm;
import 'package:serverpod/serverpod.dart' as _is;
import '../listings/category_view.dart' as _ittme8qs;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class CategoriesResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  CategoriesResult._({
    required this.outcome,
    required this.categories,
  });

  factory CategoriesResult({
    required _iwtswu9h.Outcome outcome,
    required List<_ittme8qs.CategoryView> categories,
  }) = _CategoriesResultImpl;

  factory CategoriesResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return CategoriesResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      categories: _iayh4srm.Protocol()
          .deserialize<List<_ittme8qs.CategoryView>>(
            jsonSerialization['categories'],
          ),
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_ittme8qs.CategoryView> categories;

  /// Returns a shallow copy of this [CategoriesResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  CategoriesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ittme8qs.CategoryView>? categories,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CategoriesResult',
      'outcome': outcome.toJson(),
      'categories': categories.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CategoriesResult',
      'outcome': outcome.toJsonForProtocol(),
      'categories': categories.toJson(
        valueToJson: (v) => v.toJsonForProtocol(),
      ),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _CategoriesResultImpl extends CategoriesResult {
  _CategoriesResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_ittme8qs.CategoryView> categories,
  }) : super._(
         outcome: outcome,
         categories: categories,
       );

  /// Returns a shallow copy of this [CategoriesResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  CategoriesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ittme8qs.CategoryView>? categories,
  }) {
    return CategoriesResult(
      outcome: outcome ?? this.outcome.copyWith(),
      categories:
          categories ?? this.categories.map((e0) => e0.copyWith()).toList(),
    );
  }
}
