// The Notifications module's rules: the in-app notification list, push settings and subscriptions (SDD table
// T-server, Notifications). It owns notification, notification_setting, push_subscription and auction_follow.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../shared/cursor.dart';
import '../shared/rule_failure.dart';
import 'push_job_queue.dart';

class NotificationsService {
  const NotificationsService();

  /// Where push jobs go. server.dart replaces this once the SQS queue exists.
  static PushJobQueue pushQueue = PushNotConfigured();

  /// Saves a notification inside the transaction of the action that caused it, so the two commit together
  /// (SDD decision D10).
  Future<Notification> addInTransaction(
    Session session,
    Transaction tx, {
    required int recipientId,
    required int? actorId,
    required NotificationKind kind,
    required NotificationSubjectKind subjectKind,
    required int subjectId,
  }) => Notification.db.insertRow(
    session,
    Notification(
      recipientId: recipientId,
      actorId: actorId,
      kind: kind,
      subjectKind: subjectKind,
      subjectId: subjectId,
    ),
    transaction: tx,
  );

  /// The same notification for several recipients, saved with one statement inside the transaction of the action
  /// that caused it (a meal was given: every student waiting for one hears of it).
  Future<List<Notification>> addManyInTransaction(
    Session session,
    Transaction tx, {
    required Iterable<int> recipientIds,
    required int? actorId,
    required NotificationKind kind,
    required NotificationSubjectKind subjectKind,
    required int subjectId,
  }) async {
    final rows = [
      for (final recipientId in recipientIds)
        Notification(
          recipientId: recipientId,
          actorId: actorId,
          kind: kind,
          subjectKind: subjectKind,
          subjectId: subjectId,
        ),
    ];
    if (rows.isEmpty) return const [];
    return Notification.db.insert(session, rows, transaction: tx);
  }

  /// [queuePushIfWanted] for many notifications of ONE kind, with one read of the settings instead of one each.
  Future<void> queuePushesIfWanted(
    Session session,
    List<Notification> notifications,
  ) async {
    if (notifications.isEmpty) return;
    final kind = notifications.first.kind;
    assert(notifications.every((n) => n.kind == kind));
    final wanted = {
      for (final setting in await NotificationSetting.db.find(
        session,
        where: (t) =>
            t.studentId.inSet({for (final n in notifications) n.recipientId}) &
            t.kind.equals(kind) &
            t.pushEnabled.equals(true),
      ))
        setting.studentId,
    };
    for (final notification in notifications) {
      if (!wanted.contains(notification.recipientId)) continue;
      await pushQueue.enqueue(
        session,
        PushJob(
          notificationId: notification.id!,
          recipientId: notification.recipientId,
        ),
      );
    }
  }

  /// Called after the commit: queues a push job if the recipient turned push on for this kind. Push is off
  /// until a student turns it on, so a missing setting row means no push.
  Future<void> queuePushIfWanted(
    Session session,
    Notification notification,
  ) async {
    final setting = await NotificationSetting.db.findFirstRow(
      session,
      where: (t) =>
          t.studentId.equals(notification.recipientId) &
          t.kind.equals(notification.kind),
    );
    if (setting == null || !setting.pushEnabled) return;
    await pushQueue.enqueue(
      session,
      PushJob(
        notificationId: notification.id!,
        recipientId: notification.recipientId,
      ),
    );
  }

  /// Marks every unread notification about one subject as read: opening a chat reads its message alerts.
  Future<void> markSubjectRead(
    Session session, {
    required int recipientId,
    required NotificationSubjectKind subjectKind,
    required int subjectId,
    Transaction? tx,
  }) async {
    await Notification.db.updateWhere(
      session,
      columnValues: (t) => [t.readAt(DateTime.now().toUtc())],
      where: (t) =>
          t.recipientId.equals(recipientId) &
          t.subjectKind.equals(subjectKind) &
          t.subjectId.equals(subjectId) &
          t.readAt.equals(null),
      transaction: tx,
      noReturn: true,
    );
  }

  /// One page of the student's notifications, newest first. The cursor is the ID of the last row of the page
  /// before; IDs only grow, so newer notifications never shift a page.
  Future<(List<Notification> rows, String? nextCursor)> page(
    Session session, {
    required int studentId,
    required String? cursor,
    required int pageSize,
  }) async {
    final size = clampPageSize(pageSize);
    final beforeId = cursor == null
        ? null
        : cursorInt(decodeCursor(cursor, parts: 1).single);
    final rows = await Notification.db.find(
      session,
      where: (t) => beforeId == null
          ? t.recipientId.equals(studentId)
          : t.recipientId.equals(studentId) & (t.id < beforeId),
      orderBy: (t) => t.id.desc(),
      limit: size + 1,
    );
    final hasMore = rows.length > size;
    final shown = hasMore ? rows.sublist(0, size) : rows;
    return (shown, hasMore ? encodeCursor([shown.last.id!]) : null);
  }

  /// The number behind the bell's badge.
  Future<int> unreadCount(Session session, int studentId) =>
      Notification.db.count(
        session,
        where: (t) => t.recipientId.equals(studentId) & t.readAt.equals(null),
      );

  /// Marks one of the student's own notifications as read. Someone else's notification is refused.
  Future<void> markRead(
    Session session, {
    required int studentId,
    required int notificationId,
  }) async {
    final notification = await Notification.db.findById(
      session,
      notificationId,
    );
    if (notification == null || notification.recipientId != studentId) {
      throw RuleFailure.forbidden();
    }
    if (notification.readAt != null) return;
    await Notification.db.updateRow(
      session,
      notification.copyWith(readAt: DateTime.now().toUtc()),
    );
  }

  /// Marks every unread notification of the student as read, in one statement on the unread index.
  Future<void> markAllRead(Session session, int studentId) async {
    await Notification.db.updateWhere(
      session,
      columnValues: (t) => [t.readAt(DateTime.now().toUtc())],
      where: (t) => t.recipientId.equals(studentId) & t.readAt.equals(null),
      noReturn: true,
    );
  }

  /// Turns push on or off for one kind of notification. The in-app notification is saved either way.
  Future<void> setPushEnabled(
    Session session, {
    required int studentId,
    required NotificationKind kind,
    required bool enabled,
  }) async {
    await NotificationSetting.db.upsertRow(
      session,
      NotificationSetting(
        studentId: studentId,
        kind: kind,
        pushEnabled: enabled,
      ),
      conflictColumns: (t) => [t.studentId, t.kind],
      updateColumns: (t) => [t.pushEnabled],
    );
  }

  /// Stores a browser's Web Push subscription. The same browser registering again (the endpoint address is
  /// its identity) replaces its keys and comes back to life if it had been revoked.
  Future<void> registerSubscription(
    Session session, {
    required int studentId,
    required String endpoint,
    required String p256dhKey,
    required String authKey,
  }) async {
    final address = Uri.tryParse(endpoint.trim());
    if (address == null || address.scheme != 'https' || address.host.isEmpty) {
      throw RuleFailure.invalid(
        'endpoint',
        'That is not a push address a browser gives out.',
      );
    }
    if (p256dhKey.trim().isEmpty || authKey.trim().isEmpty) {
      throw RuleFailure.invalid('keys', 'The subscription keys are missing.');
    }
    if (endpoint.length > 2000 ||
        p256dhKey.length > 500 ||
        authKey.length > 500) {
      throw RuleFailure.invalid('endpoint', 'That subscription is too long.');
    }
    await PushSubscription.db.upsertRow(
      session,
      PushSubscription(
        studentId: studentId,
        endpoint: endpoint.trim(),
        p256dhKey: p256dhKey.trim(),
        authKey: authKey.trim(),
        failureCount: 0,
        revokedAt: null,
      ),
      conflictColumns: (t) => [t.endpoint],
      updateColumns: (t) => [
        t.studentId,
        t.p256dhKey,
        t.authKey,
        t.failureCount,
        t.revokedAt,
      ],
    );
  }

  /// Removes an auction's followers when the auction row itself is removed (a seller changed the listing's
  /// format before any bid). Followers belong to this module, so Listings asks instead of deleting them itself.
  Future<void> removeAuctionFollows(
    Session session,
    Transaction tx,
    int auctionId,
  ) async {
    await AuctionFollow.db.deleteWhere(
      session,
      where: (t) => t.auctionId.equals(auctionId),
      transaction: tx,
    );
  }

  /// Makes [studentId] follow the auction, unless they already do: a follow they have keeps its source and its
  /// choice of alerts. Call it inside the transaction of the action that causes it.
  Future<void> followAuctionInTransaction(
    Session session,
    Transaction tx, {
    required int auctionId,
    required int studentId,
    required AuctionFollowSource source,
  }) async {
    await AuctionFollow.db.insert(
      session,
      [
        AuctionFollow(
          auctionId: auctionId,
          studentId: studentId,
          source: source,
        ),
      ],
      transaction: tx,
      ignoreConflicts: true,
    );
  }

  /// Tells students that an auction was canceled, inside the canceling transaction: the followers who want its
  /// alerts and the [bidderIds], one notice each, and the seller only when [tellSeller]. No notice names who
  /// canceled it: an auction notice carries no actor.
  Future<List<Notification>> notifyAuctionCanceled(
    Session session,
    Transaction tx, {
    required int auctionId,
    required int sellerId,
    Set<int> bidderIds = const {},
    bool tellSeller = false,
  }) async {
    final follows = await AuctionFollow.db.find(
      session,
      where: (t) => t.auctionId.equals(auctionId) & t.notify.equals(true),
      transaction: tx,
    );
    final recipients = {
      for (final follow in follows) follow.studentId,
      ...bidderIds,
    }..remove(sellerId);
    if (tellSeller) recipients.add(sellerId);
    return addManyInTransaction(
      session,
      tx,
      recipientIds: recipients.toList()..sort(),
      actorId: null,
      kind: NotificationKind.auction_canceled,
      subjectKind: NotificationSubjectKind.auction,
      subjectId: auctionId,
    );
  }
}
