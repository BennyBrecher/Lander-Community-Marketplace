// The Notifications module's rules: the in-app notification list, push settings and subscriptions (SDD table
// T-server, Notifications). It owns notification, notification_setting, push_subscription and auction_follow.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../shared/cursor.dart';
import '../shared/guard.dart';
import '../shared/rule_failure.dart';
import '../shared/schema_extras.dart';
import 'notice_levels.dart';
import 'notification_groups.dart';
import 'push_job_queue.dart';

class NotificationsService {
  const NotificationsService();

  /// Where push jobs go. server.dart replaces this once the SQS queue exists.
  static PushJobQueue pushQueue = PushNotConfigured();

  /// The refusal for switching a kind no switch covers: a word this version of LCM does not know.
  static const noSuchSwitch =
      'LCM does not know that alert. Reload LCM and try again.';

  /// Saves a notification inside the transaction of the action that caused it, so the two commit together
  /// (SDD decision D10). [subjectTitle] is kept only for a notice that must still name its subject once the
  /// subject is gone (staff_took_down, staff_deleted); for every other kind the bell looks the title up.
  /// [staffReason] is why staff acted, as they typed it: only on the notice of the one student it is written for,
  /// and never in a push job.
  ///
  /// A caller that saves a kind added after the server last started on this database awaits
  /// [SchemaExtras.ensure] BEFORE it opens [tx]: the server answers calls before its start-up has put the new list
  /// of words into the database's check, and the old check would refuse the row.
  Future<Notification> addInTransaction(
    Session session,
    Transaction tx, {
    required int recipientId,
    required int? actorId,
    required NotificationKind kind,
    required NotificationSubjectKind subjectKind,
    required int subjectId,
    String? subjectTitle,
    String? staffReason,
  }) => Notification.db.insertRow(
    session,
    Notification(
      recipientId: recipientId,
      actorId: actorId,
      kind: kind,
      subjectKind: subjectKind,
      subjectId: subjectId,
      subjectTitle: subjectTitle,
      staffReason: staffReason,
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

  /// Takes back the notices of [kinds] about one subject, inside the transaction of the action that made them
  /// untrue: a post put back is no longer taken down, a renewed one is no longer about to end.
  Future<void> withdraw(
    Session session,
    Transaction tx, {
    required Set<NotificationKind> kinds,
    required NotificationSubjectKind subjectKind,
    required int subjectId,
  }) async {
    await Notification.db.deleteWhere(
      session,
      where: (t) =>
          t.kind.inSet(kinds) &
          t.subjectKind.equals(subjectKind) &
          t.subjectId.equals(subjectId),
      transaction: tx,
      noReturn: true,
    );
  }

  /// Which of [subjectIds], posts of [ownerId], LCM staff took down. The staff_took_down notice is the record of
  /// it: it is saved with the take-down and withdrawn when the post is put back or renewed. A listing whose auction
  /// staff canceled is off the board by staff's hand too, and there the seller's own auction_canceled notice is the
  /// record: only a staff cancel tells the seller ([notifyAuctionCanceled]).
  Future<Set<int>> takenDownByStaff(
    Session session, {
    required int ownerId,
    required NotificationSubjectKind subjectKind,
    required Set<int> subjectIds,
    Transaction? tx,
  }) async {
    if (subjectIds.isEmpty) return const {};
    // Each auction's listing: an auction's notice names the auction, not the listing.
    final listingOf = <int, int>{
      if (subjectKind == NotificationSubjectKind.listing)
        for (final auction in await Auction.db.find(
          session,
          where: (t) => t.listingId.inSet(subjectIds),
          transaction: tx,
        ))
          auction.id!: auction.listingId,
    };
    final notices = await Notification.db.find(
      session,
      where: (t) {
        final tookDown =
            t.kind.equals(NotificationKind.staff_took_down) &
            t.subjectKind.equals(subjectKind) &
            t.subjectId.inSet(subjectIds);
        final canceled =
            t.kind.equals(NotificationKind.auction_canceled) &
            t.subjectKind.equals(NotificationSubjectKind.auction) &
            t.subjectId.inSet(listingOf.keys.toSet());
        return t.recipientId.equals(ownerId) &
            (listingOf.isEmpty ? tookDown : tookDown | canceled);
      },
      transaction: tx,
    );
    return {
      for (final notice in notices)
        notice.kind == NotificationKind.auction_canceled
            ? listingOf[notice.subjectId]!
            : notice.subjectId,
    };
  }

  // ---------------------------------------------------------------------------------------------------------
  // The switches of the Settings page
  // ---------------------------------------------------------------------------------------------------------

  /// The kinds [studentId] switched off. One switch covers several kinds (notification_groups.dart), and no saved
  /// row means ON. A kind is off when ANY kind of its switch has a row that says off, so a kind added later is off
  /// at once for a student who had switched its group off.
  Future<Set<NotificationKind>> kindsOff(Session session, int studentId) async {
    final rows = await NotificationSetting.db.find(
      session,
      where: (t) => t.studentId.equals(studentId) & t.pushEnabled.equals(false),
    );
    return {
      for (final row in rows) ...?NotificationGroups.of(row.kind)?.kinds,
    };
  }

  /// Which of [studentIds] switched [kind] off: the rule of [kindsOff], asked of many students in one read.
  Future<Set<int>> _switchedOff(
    Session session,
    NotificationKind kind,
    Set<int> studentIds,
  ) async {
    final rows = await NotificationSetting.db.find(
      session,
      where: (t) =>
          t.studentId.inSet(studentIds) &
          t.kind.inSet(NotificationGroups.of(kind)?.kinds ?? {kind}) &
          t.pushEnabled.equals(false),
    );
    return {for (final row in rows) row.studentId};
  }

  /// Turns the switch that covers [kind] on or off: the choice is saved for every kind of that switch, all of them
  /// or none. Off stops the banner, the bell's number and the push; the notice itself is saved and listed either
  /// way. A kind no switch covers is refused in words.
  Future<void> setSwitch(
    Session session, {
    required int studentId,
    required NotificationKind kind,
    required bool on,
  }) async {
    final group = NotificationGroups.of(kind);
    if (group == null) throw RuleFailure.invalid('kind', noSuchSwitch);
    // A switch covers kinds this version added, which the check of the version before it refuses.
    await SchemaExtras.ensure(session);
    await session.db.transaction(
      (tx) => NotificationSetting.db.upsert(
        session,
        [
          for (final covered in group.kinds)
            NotificationSetting(
              studentId: studentId,
              kind: covered,
              pushEnabled: on,
            ),
        ],
        conflictColumns: (t) => [t.studentId, t.kind],
        updateColumns: (t) => [t.pushEnabled],
        transaction: tx,
        noReturn: true,
      ),
    );
  }

  // ---------------------------------------------------------------------------------------------------------
  // Push
  // ---------------------------------------------------------------------------------------------------------

  /// [queuePushIfWanted] for many notifications of ONE kind, with one read of the settings instead of one each.
  Future<void> queuePushesIfWanted(
    Session session,
    List<Notification> notifications,
  ) async {
    if (notifications.isEmpty) return;
    final kind = notifications.first.kind;
    assert(notifications.every((n) => n.kind == kind));
    // The commit is behind us, so nothing that fails here may tell a student that a saved action failed. The guard
    // is in here, not at each caller, so that no caller can forget it.
    await afterCommit(
      session,
      'Queueing the pushes of ${notifications.length} ${kind.name} notices',
      () async {
        final off = await _switchedOff(session, kind, {
          for (final n in notifications) n.recipientId,
        });
        for (final notification in notifications) {
          if (off.contains(notification.recipientId)) continue;
          await pushQueue.enqueue(
            session,
            PushJob(
              notificationId: notification.id!,
              recipientId: notification.recipientId,
            ),
          );
        }
      },
    );
  }

  /// Called after the commit: queues a push job unless the recipient switched this kind off. A student who never
  /// touched the switch wants it, as the Settings page has always shown. A failure is logged and never reaches
  /// the caller.
  Future<void> queuePushIfWanted(Session session, Notification notification) =>
      queuePushesIfWanted(session, [notification]);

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

  /// The rows an app of notice level [level] can show (notice_levels.dart). bounty_settled reaches every app: one
  /// that does not know it is sent bounty_claim in its place (notifications_endpoint.dart).
  static Expression _shownTo(NotificationTable t, int level) {
    final above = {
      for (final kind in NotificationKind.values)
        if (NoticeLevels.of(kind) > level &&
            kind != NotificationKind.bounty_settled)
          kind,
    };
    if (above.isEmpty) return Constant.bool(true);
    // An app that cannot read "unknown" must not be sent a stored word this server cannot read either, and such a
    // word is in no list of the server's: so that app gets the kinds it knows, and nothing else.
    return above.contains(NotificationKind.unknown)
        ? t.kind.inSet(NotificationKind.values.toSet().difference(above))
        : t.kind.notInSet(above);
  }

  /// One page of the student's notifications, newest first: the rows an app of notice level [level] can show, so a
  /// page is never short because rows were left out. The cursor is the ID of the last row of the page before; IDs
  /// only grow, so newer notifications never shift a page.
  Future<(List<Notification> rows, String? nextCursor)> page(
    Session session, {
    required int studentId,
    required String? cursor,
    required int pageSize,
    required int level,
  }) async {
    final size = clampPageSize(pageSize);
    final beforeId = cursor == null
        ? null
        : cursorInt(decodeCursor(cursor, parts: 1).single);
    final rows = await Notification.db.find(
      session,
      where: (t) {
        final mine = t.recipientId.equals(studentId) & _shownTo(t, level);
        return beforeId == null ? mine : mine & (t.id < beforeId);
      },
      orderBy: (t) => t.id.desc(),
      limit: size + 1,
    );
    final hasMore = rows.length > size;
    final shown = hasMore ? rows.sublist(0, size) : rows;
    return (shown, hasMore ? encodeCursor([shown.last.id!]) : null);
  }

  /// The number behind the bell's badge: the unread rows an app of notice level [level] can show, without the kinds
  /// the student switched off (the list still shows those).
  Future<int> unreadCount(
    Session session,
    int studentId, {
    required int level,
  }) async {
    final off = await kindsOff(session, studentId);
    return Notification.db.count(
      session,
      where: (t) {
        final unread =
            t.recipientId.equals(studentId) &
            t.readAt.equals(null) &
            _shownTo(t, level);
        return off.isEmpty ? unread : unread & t.kind.notInSet(off);
      },
    );
  }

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
    // Only read_at is written. A kind this version does not know was read as "unknown", and writing the whole row
    // back would overwrite the word that is stored.
    await Notification.db.updateWhere(
      session,
      columnValues: (t) => [t.readAt(DateTime.now().toUtc())],
      where: (t) => t.id.equals(notificationId),
      noReturn: true,
    );
  }

  /// Marks the student's unread notifications as read, in one statement on the unread index. The rows an app of
  /// notice level [level] cannot show stay unread, so they are still news after the student reloads.
  Future<void> markAllRead(
    Session session,
    int studentId, {
    required int level,
  }) async {
    await Notification.db.updateWhere(
      session,
      columnValues: (t) => [t.readAt(DateTime.now().toUtc())],
      where: (t) =>
          t.recipientId.equals(studentId) &
          t.readAt.equals(null) &
          _shownTo(t, level),
      noReturn: true,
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
  /// canceled it: an auction notice carries no actor. [sellerReason], why staff canceled it, goes on the seller's
  /// row alone, which is why that row is built apart from the others.
  Future<List<Notification>> notifyAuctionCanceled(
    Session session,
    Transaction tx, {
    required int auctionId,
    required int sellerId,
    Set<int> bidderIds = const {},
    bool tellSeller = false,
    String? sellerReason,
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
    return [
      ...await addManyInTransaction(
        session,
        tx,
        recipientIds: recipients.toList()..sort(),
        actorId: null,
        kind: NotificationKind.auction_canceled,
        subjectKind: NotificationSubjectKind.auction,
        subjectId: auctionId,
      ),
      if (tellSeller)
        await addInTransaction(
          session,
          tx,
          recipientId: sellerId,
          actorId: null,
          kind: NotificationKind.auction_canceled,
          subjectKind: NotificationSubjectKind.auction,
          subjectId: auctionId,
          staffReason: sellerReason,
        ),
    ];
  }
}
