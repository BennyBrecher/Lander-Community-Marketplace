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

enum NotificationKind implements _isc.SerializableModel {
  message,
  bookmark,
  bounty_claim,
  outbid,
  auction_won,
  auction_closed,
  auction_canceled,
  service_reviewed,
  service_rated,
  student_rated,
  rating_removed,
  rating_ask,
  request_match,
  meal_claimed,
  meal_released,
  meal_offered,
  meal_given_to_you,
  meal_trade_paired,
  meal_trade_canceled,
  bounty_settled,
  staff_took_down,
  staff_deleted,
  request_expiring,
  rating_report_kept,
  rating_report_removed,
  unknown;

  static NotificationKind fromJson(String name) {
    switch (name) {
      case 'message':
        return NotificationKind.message;
      case 'bookmark':
        return NotificationKind.bookmark;
      case 'bounty_claim':
        return NotificationKind.bounty_claim;
      case 'outbid':
        return NotificationKind.outbid;
      case 'auction_won':
        return NotificationKind.auction_won;
      case 'auction_closed':
        return NotificationKind.auction_closed;
      case 'auction_canceled':
        return NotificationKind.auction_canceled;
      case 'service_reviewed':
        return NotificationKind.service_reviewed;
      case 'service_rated':
        return NotificationKind.service_rated;
      case 'student_rated':
        return NotificationKind.student_rated;
      case 'rating_removed':
        return NotificationKind.rating_removed;
      case 'rating_ask':
        return NotificationKind.rating_ask;
      case 'request_match':
        return NotificationKind.request_match;
      case 'meal_claimed':
        return NotificationKind.meal_claimed;
      case 'meal_released':
        return NotificationKind.meal_released;
      case 'meal_offered':
        return NotificationKind.meal_offered;
      case 'meal_given_to_you':
        return NotificationKind.meal_given_to_you;
      case 'meal_trade_paired':
        return NotificationKind.meal_trade_paired;
      case 'meal_trade_canceled':
        return NotificationKind.meal_trade_canceled;
      case 'bounty_settled':
        return NotificationKind.bounty_settled;
      case 'staff_took_down':
        return NotificationKind.staff_took_down;
      case 'staff_deleted':
        return NotificationKind.staff_deleted;
      case 'request_expiring':
        return NotificationKind.request_expiring;
      case 'rating_report_kept':
        return NotificationKind.rating_report_kept;
      case 'rating_report_removed':
        return NotificationKind.rating_report_removed;
      case 'unknown':
        return NotificationKind.unknown;
      default:
        return NotificationKind.unknown;
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
