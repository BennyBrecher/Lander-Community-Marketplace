// The six notification switches of the Settings page, and the kinds of notice each one covers. The app files the
// same kinds under the same switches (app/lib/features/notifications/data/server_notification_words.dart).
import '../generated/protocol.dart';

enum NotificationGroups {
  messages({
    NotificationKind.message,
    NotificationKind.meal_claimed,
    NotificationKind.meal_released,
    NotificationKind.meal_given_to_you,
    NotificationKind.meal_trade_paired,
    NotificationKind.meal_trade_canceled,
  }),
  bookmarks({NotificationKind.bookmark}),
  staffDecisions({
    NotificationKind.service_reviewed,
    NotificationKind.staff_took_down,
    NotificationKind.staff_deleted,
  }),
  lookingFor({
    NotificationKind.bounty_claim,
    NotificationKind.bounty_settled,
    NotificationKind.request_match,
    NotificationKind.meal_offered,
    NotificationKind.request_expiring,
  }),
  ratings({
    NotificationKind.service_rated,
    NotificationKind.student_rated,
    NotificationKind.rating_removed,
    NotificationKind.rating_ask,
    NotificationKind.rating_report_kept,
    NotificationKind.rating_report_removed,
  }),
  auctions({
    NotificationKind.outbid,
    NotificationKind.auction_won,
    NotificationKind.auction_closed,
    NotificationKind.auction_canceled,
  });

  const NotificationGroups(this.kinds);

  /// The kinds this switch covers.
  final Set<NotificationKind> kinds;

  /// The switch that covers [kind]. Null only for [NotificationKind.unknown], which belongs to no switch.
  static NotificationGroups? of(NotificationKind kind) {
    for (final group in values) {
      if (group.kinds.contains(kind)) return group;
    }
    return null;
  }
}
