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

enum RatingRefusal implements _isc.SerializableModel {
  not_onboarded,
  own_service,
  chat_first,
  removed,
  not_found,
  not_closed,
  self,
  canceled;

  static RatingRefusal fromJson(String name) {
    switch (name) {
      case 'not_onboarded':
        return RatingRefusal.not_onboarded;
      case 'own_service':
        return RatingRefusal.own_service;
      case 'chat_first':
        return RatingRefusal.chat_first;
      case 'removed':
        return RatingRefusal.removed;
      case 'not_found':
        return RatingRefusal.not_found;
      case 'not_closed':
        return RatingRefusal.not_closed;
      case 'self':
        return RatingRefusal.self;
      case 'canceled':
        return RatingRefusal.canceled;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "RatingRefusal"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
