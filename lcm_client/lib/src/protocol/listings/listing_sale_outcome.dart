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

enum ListingSaleOutcome implements _isc.SerializableModel {
  sold_to_student,
  sold_to_someone_else,
  did_not_sell;

  static ListingSaleOutcome fromJson(String name) {
    switch (name) {
      case 'sold_to_student':
        return ListingSaleOutcome.sold_to_student;
      case 'sold_to_someone_else':
        return ListingSaleOutcome.sold_to_someone_else;
      case 'did_not_sell':
        return ListingSaleOutcome.did_not_sell;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "ListingSaleOutcome"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
