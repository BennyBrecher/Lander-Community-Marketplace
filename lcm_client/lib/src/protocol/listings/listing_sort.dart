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

enum ListingSort implements _isc.SerializableModel {
  relevance,
  newest,
  price_low_to_high,
  price_high_to_low;

  static ListingSort fromJson(String name) {
    switch (name) {
      case 'relevance':
        return ListingSort.relevance;
      case 'newest':
        return ListingSort.newest;
      case 'price_low_to_high':
        return ListingSort.price_low_to_high;
      case 'price_high_to_low':
        return ListingSort.price_high_to_low;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "ListingSort"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
