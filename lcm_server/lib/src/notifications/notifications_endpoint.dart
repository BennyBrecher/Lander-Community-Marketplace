// The Notifications endpoints of SDD table T-api that are built: listMyNotifications, markNotificationRead,
// registerPushSubscription, setNotificationSetting. followAuction waits for the Auctions endpoints. Reading the
// list also creates the "rate this service" asks that are due (ratings/ratings_service.dart).
// Authority: own notifications, settings and subscriptions only.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../ratings/ratings_service.dart';
import '../shared/guard.dart';
import '../shared/rule_failure.dart';
import 'notifications_service.dart';

class NotificationsEndpoint extends Endpoint {
  static const _accounts = AccountsService();
  static const _notifications = NotificationsService();
  static const _ratings = RatingsService();

  @override
  bool get requireLogin => true;

  /// A page of the caller's notifications, newest first, with the unread count for the bell.
  Future<NotificationListResult> listMyNotifications(
    Session session, {
    String? cursor,
    int pageSize = 30,
  }) => guard(
    session,
    'listMyNotifications',
    onFailure: (outcome) =>
        NotificationListResult(outcome: outcome, items: [], unreadCount: 0),
    body: () async {
      final student = await _accounts.currentStudent(session);
      // The "rate this service" asks have no scheduler: the ones now due are created as the list is read.
      if (cursor == null) await _ratings.createDueAsks(session, student);
      final (rows, nextCursor) = await _notifications.page(
        session,
        studentId: student.id!,
        cursor: cursor,
        pageSize: pageSize,
      );
      final actors = await _accounts.studentsById(session, {
        for (final row in rows)
          if (row.actorId != null) row.actorId!,
      });
      return NotificationListResult(
        outcome: successOutcome(),
        items: [
          for (final row in rows)
            NotificationView(
              id: row.id!,
              kind: row.kind,
              subjectKind: row.subjectKind,
              subjectId: row.subjectId,
              actorId: row.actorId,
              actorUsername: actors[row.actorId]?.username,
              createdAt: row.createdAt,
              readAt: row.readAt,
            ),
        ],
        nextCursor: nextCursor,
        unreadCount: await _notifications.unreadCount(session, student.id!),
      );
    },
  );

  /// Marks one of the caller's notifications as read.
  Future<ActionResult> markNotificationRead(
    Session session,
    int notificationId,
  ) => guard(
    session,
    'markNotificationRead',
    onFailure: (outcome) => ActionResult(outcome: outcome),
    body: () async {
      final student = await _accounts.currentStudent(session);
      await _notifications.markRead(
        session,
        studentId: student.id!,
        notificationId: notificationId,
      );
      return ActionResult(outcome: successOutcome());
    },
  );

  /// Stores the Web Push subscription the browser handed the app when the student allowed alerts: the push
  /// service's address for this one browser and its two encryption keys (SDD 6.5, Web Push).
  Future<ActionResult> registerPushSubscription(
    Session session,
    String endpoint,
    String p256dhKey,
    String authKey,
  ) => guard(
    session,
    'registerPushSubscription',
    onFailure: (outcome) => ActionResult(outcome: outcome),
    body: () async {
      final student = await _accounts.currentStudent(session);
      await _notifications.registerSubscription(
        session,
        studentId: student.id!,
        endpoint: endpoint,
        p256dhKey: p256dhKey,
        authKey: authKey,
      );
      return ActionResult(outcome: successOutcome());
    },
  );

  /// Turns push on or off for one kind of notification. The in-app notification is saved either way.
  Future<ActionResult> setNotificationSetting(
    Session session,
    NotificationKind kind,
    bool pushEnabled,
  ) => guard(
    session,
    'setNotificationSetting',
    onFailure: (outcome) => ActionResult(outcome: outcome),
    body: () async {
      final student = await _accounts.currentStudent(session);
      await _notifications.setPushEnabled(
        session,
        studentId: student.id!,
        kind: kind,
        enabled: pushEnabled,
      );
      return ActionResult(outcome: successOutcome());
    },
  );
}
