// Which app may be sent which kind of notice.
//
// An app that is not reloaded keeps the words it was built with, and one kind it does not know used to fail its
// whole bell. So a new app says its notice level when it asks for the bell's list, an app from before export F
// says nothing (which counts as 0), and the server leaves out the kinds above that level.
import '../generated/protocol.dart';

abstract final class NoticeLevels {
  /// The level of an app built from this version of LCM. The app says it in its own constant, noticeLevel
  /// (app/lib/features/notifications/data/server_notification_words.dart).
  static const int current = 1;

  /// The lowest level an app needs to read [kind]: 0 for the kinds that existed before levels did, 1 for the six
  /// of export F. [NotificationKind.unknown] is 1 too, so a row the server itself cannot read never reaches an
  /// old app, which would fail on it.
  static int of(NotificationKind kind) => switch (kind) {
    NotificationKind.message ||
    NotificationKind.bookmark ||
    NotificationKind.bounty_claim ||
    NotificationKind.outbid ||
    NotificationKind.auction_won ||
    NotificationKind.auction_closed ||
    NotificationKind.auction_canceled ||
    NotificationKind.service_reviewed ||
    NotificationKind.service_rated ||
    NotificationKind.student_rated ||
    NotificationKind.rating_removed ||
    NotificationKind.rating_ask ||
    NotificationKind.request_match ||
    NotificationKind.meal_claimed ||
    NotificationKind.meal_released ||
    NotificationKind.meal_offered ||
    NotificationKind.meal_given_to_you ||
    NotificationKind.meal_trade_paired ||
    NotificationKind.meal_trade_canceled => 0,
    NotificationKind.bounty_settled ||
    NotificationKind.staff_took_down ||
    NotificationKind.staff_deleted ||
    NotificationKind.request_expiring ||
    NotificationKind.rating_report_kept ||
    NotificationKind.rating_report_removed ||
    NotificationKind.unknown => 1,
  };
}
