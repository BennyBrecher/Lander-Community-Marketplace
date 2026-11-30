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

enum ListingCondition implements _isc.SerializableModel {
  brand_new,
  like_new,
  good,
  fair,
  worn;

  static ListingCondition fromJson(String name) {
    switch (name) {
      case 'brand_new':
        return ListingCondition.brand_new;
      case 'like_new':
        return ListingCondition.like_new;
      case 'good':
        return ListingCondition.good;
      case 'fair':
        return ListingCondition.fair;
      case 'worn':
        return ListingCondition.worn;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "ListingCondition"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
