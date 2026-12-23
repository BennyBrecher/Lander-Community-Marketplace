// The real [NotificationsApi]: the bell's calls of server_notifications.dart through the generated Serverpod client
// (`client.notifications.listMyNotifications`, `markNotificationRead`, `markAllMyNotificationsRead`, and
// `client.lookingFor.listMyRequests`, asked only to tell the two kinds of "bounty_claim" apart). Server build only.
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_outcome.dart';
import '../../../core/demo/outcome.dart';
import 'server_notifications.dart';

class ServerpodNotificationsApi implements NotificationsApi {
  ServerpodNotificationsApi(this._notifications, this._lookingFor);

  final api.EndpointNotifications _notifications;
  final api.EndpointLookingFor _lookingFor;

  @override
  Future<NotificationsPage> page({String? cursor}) async {
    try {
      final api.NotificationListResult result =
          await _notifications.listMyNotifications(cursor: cursor, pageSize: notificationsPageSize);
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
      return outcomeFrom((await _notifications.markAllMyNotificationsRead()).outcome);
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  @override
  Future<Set<int>?> myRequestIds() async {
    try {
      final api.MyRequestsResult result = await _lookingFor.listMyRequests();
      if (outcomeFrom(result.outcome) is! Succeeded) return null;
      return <int>{for (final api.RequestCard card in result.items) card.id};
    } on Object catch (error) {
      failureFromError(error);
      return null;
    }
  }
}
