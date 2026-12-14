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
import '../admin/admin_category_row.dart' as _iukq3b7j;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class AdminCategoriesResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  AdminCategoriesResult._({
    required this.outcome,
    required this.categories,
  });

  factory AdminCategoriesResult({
    required _iwtswu9h.Outcome outcome,
    required List<_iukq3b7j.AdminCategoryRow> categories,
  }) = _AdminCategoriesResultImpl;

  factory AdminCategoriesResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return AdminCategoriesResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      categories: _iayh4srm.Protocol()
          .deserialize<List<_iukq3b7j.AdminCategoryRow>>(
            jsonSerialization['categories'],
          ),
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_iukq3b7j.AdminCategoryRow> categories;

  /// Returns a shallow copy of this [AdminCategoriesResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AdminCategoriesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_iukq3b7j.AdminCategoryRow>? categories,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminCategoriesResult',
      'outcome': outcome.toJson(),
      'categories': categories.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminCategoriesResult',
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

class _AdminCategoriesResultImpl extends AdminCategoriesResult {
  _AdminCategoriesResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_iukq3b7j.AdminCategoryRow> categories,
  }) : super._(
         outcome: outcome,
         categories: categories,
       );

  /// Returns a shallow copy of this [AdminCategoriesResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AdminCategoriesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_iukq3b7j.AdminCategoryRow>? categories,
  }) {
    return AdminCategoriesResult(
      outcome: outcome ?? this.outcome.copyWith(),
      categories:
          categories ?? this.categories.map((e0) => e0.copyWith()).toList(),
    );
  }
}
