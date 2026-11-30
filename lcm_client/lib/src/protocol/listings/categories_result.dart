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
import 'package:lcm_client/src/protocol/protocol.dart' as _iuvmid2z;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../listings/category_view.dart' as _ittme8qs;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class CategoriesResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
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
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      categories: _iuvmid2z.Protocol()
          .deserialize<List<_ittme8qs.CategoryView>>(
            jsonSerialization['categories'],
          ),
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_ittme8qs.CategoryView> categories;

  /// Returns a shallow copy of this [CategoriesResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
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
    return _isc.SerializationManager.encode(this);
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
  @_isc.useResult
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
