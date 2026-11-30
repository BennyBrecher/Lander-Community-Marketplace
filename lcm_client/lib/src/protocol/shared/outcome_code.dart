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

enum OutcomeCode implements _isc.SerializableModel {
  success,
  invalid_input,
  forbidden,
  price_changed,
  auction_closed,
  temporary_failure,
  approval_required;

  static OutcomeCode fromJson(String name) {
    switch (name) {
      case 'success':
        return OutcomeCode.success;
      case 'invalid_input':
        return OutcomeCode.invalid_input;
      case 'forbidden':
        return OutcomeCode.forbidden;
      case 'price_changed':
        return OutcomeCode.price_changed;
      case 'auction_closed':
        return OutcomeCode.auction_closed;
      case 'temporary_failure':
        return OutcomeCode.temporary_failure;
      case 'approval_required':
        return OutcomeCode.approval_required;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "OutcomeCode"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
