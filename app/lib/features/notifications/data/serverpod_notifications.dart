// The real [NotificationsApi]: the calls of server_notifications.dart through the generated Serverpod client
// (`client.notifications.listMyNotifications`, `markNotificationRead`, `markAllMyNotificationsRead`, and for the
// Settings switches `myNotificationKindsOff` and `setNotificationSetting`). Server build only.
//
// The list and "mark all" carry [noticeLevel]: which kinds of notice this version of LCM can word. The server then
// sends none it could not, counts none it did not send, and leaves those unread on "mark all" (export F).
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_outcome.dart';
import '../../../core/demo/outcome.dart';
import 'server_notification_words.dart';
import 'server_notifications.dart';

class ServerpodNotificationsApi implements NotificationsApi {
  ServerpodNotificationsApi(this._notifications);

  final api.EndpointNotifications _notifications;

  @override
  Future<NotificationsPage> page({String? cursor}) async {
    try {
      final api.NotificationListResult result = await _notifications.listMyNotifications(
        cursor: cursor,
        pageSize: notificationsPageSize,
        level: noticeLevel,
      );
      return switch (outcomeFrom(result.outcome)) {
        Succeeded() => NotificationsPage.page(result.items, nextCursor: result.nextCursor, unread: result.unreadCount),
        final Failed failed => NotificationsPage.failed(failed),
        // A refusal of the student's own list is not something they can fix: it did not load.
        _ => const NotificationsPage.failed(Failed(FailureReason.serviceDown)),
      };
    } on Object catch (error) {
      return NotificationsPage.failed(failureFromError(error));
    }
  }

  @override
  Future<Outcome> markRead(int id) async {
    try {
      return outcomeFrom((await _notifications.markNotificationRead(id)).outcome);
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  @override
  Future<Outcome> markAllRead() async {
    try {
      return outcomeFrom((await _notifications.markAllMyNotificationsRead(level: noticeLevel)).outcome);
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  /// A failure here is silent to the student (the switches keep what this browser holds), so nothing is reported
  /// to the maintenance notice either: a server one release behind does not have this call at all.
  @override
  Future<List<api.NotificationKind>?> kindsOff() async {
    try {
      return await _notifications.myNotificationKindsOff();
    } on Object {
      return null;
    }
  }

  @override
  Future<Outcome> setSwitch(api.NotificationKind kind, {required bool on}) async {
    try {
      return outcomeFrom((await _notifications.setNotificationSetting(kind, on)).outcome);
    } on Object catch (error) {
      return failureFromError(error);
    }
  }
}
