// The rules of a student's own business dashboard (SDD table T-server, Student businesses): what the owner of
// services sees about them, and the owner's own take-down. Every read here starts from the caller's own
// services, so nothing about another student's service can reach the answer.
//
// The figures are counted in a few grouped queries (one per kind of row: views, bookmarks, chats, ratings), never
// one query per service per figure. Days are UTC days, the same days service_view stores.
import 'package:serverpod/serverpod.dart' hide Message;

import '../admin/purge.dart';
import '../generated/protocol.dart';
import '../notifications/notifications_service.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_service.dart';
import '../shared/housekeeping.dart';
import '../shared/rule_failure.dart';

class BusinessService {
  const BusinessService();

  static const _settings = SettingsService();
  static const _notifications = NotificationsService();
  static const _purge = Purge();

  /// The notices the dashboard shows as events. A list, and not "every notice about a service": the page's answer
  /// has no notice level (notifications/notice_levels.dart), and an app from before a kind existed fails the whole
  /// page on it. So a new kind is told in the bell and never here.
  static const eventKinds = {
    NotificationKind.bookmark,
    NotificationKind.service_reviewed,
    NotificationKind.service_rated,
  };

  /// The most services the dashboard lists, and the most chats and events.
  static const servicesShown = 50;
  static const inboxSize = 20;
  static const eventsShown = 20;

  /// How many days the daily figures cover, today included.
  static const window = 14;

  /// The refusal for a service that is not the caller's or does not exist. The two read the same on purpose, so
  /// nobody can learn which service ids exist.
  static const notYours = 'No such service of yours.';

  /// The refusal for taking down a service that is already off the hub.
  static const alreadyUnlisted = 'This service is already off the hub.';

  // ---------------------------------------------------------------------------------------------------------
  // Taking a service off the hub (shared with the developer dashboard)
  // ---------------------------------------------------------------------------------------------------------

  /// Takes [service] off the Service Hub inside [tx]: unlisted from now, deleted for good once [retention] (the
  /// Rules page's "Keeping an unlisted post") has passed. The owner's take-down and the developer's both call
  /// this, so the rule is written once. The caller locks the row and decides whether the take-down is allowed.
  Future<Service> unlist(
    Session session,
    Transaction tx,
    Service service, {
    required Duration retention,
  }) {
    final now = DateTime.now().toUtc();
    return Service.db.updateRow(
      session,
      service.copyWith(
        status: ServiceStatus.unlisted,
        unlistedAt: now,
        deleteAfter: now.add(retention),
      ),
      columns: (t) => [t.status, t.unlistedAt, t.deleteAfter],
      transaction: tx,
    );
  }

  /// The owner takes their own service off the hub. Any status but unlisted may be taken down (a service waiting
  /// for review or turned down too); there is no "put back" for owners.
  Future<void> delistMine(
    Session session, {
    required Student owner,
    required int serviceId,
  }) async {
    final retention = await _settings.days(
      session,
      SettingKeys.unlistedRetentionDays,
    );
    await session.db.transaction((tx) async {
      final service = await Service.db.findById(
        session,
        serviceId,
        transaction: tx,
        lockMode: LockMode.forUpdate,
      );
      if (service == null || service.ownerId != owner.id) {
        throw RuleFailure.forbidden(notYours);
      }
      if (service.status == ServiceStatus.unlisted) {
        throw RuleFailure.forbidden(alreadyUnlisted);
      }
      await unlist(session, tx, service, retention: retention);
    });
  }

  // ---------------------------------------------------------------------------------------------------------
  // The hourly clean-up (shared/housekeeper.dart)
  // ---------------------------------------------------------------------------------------------------------

  /// Deletes for good the services that were taken off the hub and whose delete_after has come, the longest
  /// overdue first, [limit] a call at most, and returns how many went (SDD T-retention, row 1; UC-4, "a service
  /// works the same"). Everything of a service goes with it (admin/purge.dart), its ratings too, except the chats
  /// about it: those stay with their messages, under a title that reads as no longer available.
  ///
  /// Each service goes in a transaction of its own, so one that fails never stops the next. The list is read
  /// without a lock, so each service is locked and asked about again before anything of it is deleted: a developer
  /// may have pressed Put back in between. With [countOnly] every lock, check and delete still happens and is then
  /// rolled back: nothing changes, and the answer is how many would go.
  Future<int> sweepUnlisted(
    Session session, {
    bool countOnly = false,
    int limit = 50,
  }) async {
    final now = DateTime.now().toUtc();
    final due = await session.db.unsafeQuery(
      "SELECT id FROM service WHERE status = 'unlisted' "
      'AND delete_after IS NOT NULL AND delete_after <= @now::timestamp '
      'ORDER BY delete_after, id LIMIT @limit',
      parameters: QueryParameters.named({
        'now': Housekeeping.sqlTime(now),
        'limit': limit,
      }),
    );
    var deleted = 0;
    for (final row in due) {
      final id = row[0] as int;
      try {
        final went = await Housekeeping.inTransaction(
          session,
          countOnly: countOnly,
          work: (tx) async {
            final service = await Service.db.findById(
              session,
              id,
              transaction: tx,
              lockMode: LockMode.forUpdate,
            );
            // Asked again now that nobody else can change it: still off the hub, and still past its date.
            final deleteAfter = service?.deleteAfter;
            if (service == null ||
                service.status != ServiceStatus.unlisted ||
                deleteAfter == null ||
                deleteAfter.isAfter(now)) {
              return false;
            }
            await _purge.services(session, tx, {id}, keepChats: true);
            return true;
          },
        );
        if (went) deleted++;
      } catch (error) {
        Housekeeping.rowFailed('service', id, error);
      }
    }
    return deleted;
  }

  // ---------------------------------------------------------------------------------------------------------
  // The dashboard
  // ---------------------------------------------------------------------------------------------------------

  /// Everything the caller's own services show their owner.
  Future<MyBusiness> dashboard(Session session, Student owner) async {
    final ownerId = owner.id!;
    final unlistedDays = await _settings.wholeNumber(
      session,
      SettingKeys.unlistedRetentionDays,
    );
    final ratingAverage = owner.ratingCount == 0
        ? null
        : owner.ratingSum / owner.ratingCount;

    // Every service the caller owns, newest first: the first 50 are listed, and all of them name the inbox's and
    // the events' services.
    final owned = await Service.db.find(
      session,
      where: (t) => t.ownerId.equals(ownerId),
      orderByList: (t) => [
        t.createdAt.desc(),
        t.id.desc(),
      ],
    );
    if (owned.isEmpty) {
      return MyBusiness(
        services: [],
        inbox: [],
        events: [],
        ratingAverage: ratingAverage,
        ratingCount: owner.ratingCount,
        unlistedDays: unlistedDays,
      );
    }
    final names = {for (final s in owned) s.id!: s.name};
    final allIds = names.keys.toList();
    final shown = owned.take(servicesShown).toList();
    final shownIds = [for (final s in shown) s.id!];

    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final from = today.subtract(const Duration(days: window - 1));
    final days = [
      for (var i = 0; i < window; i++) from.add(Duration(days: i)),
    ];

    final (categories, views, bookmarks, chats, latest, ratings14) = await (
      Category.db.find(
        session,
        where: (t) => t.id.inSet(<int>{for (final s in shown) s.categoryId}),
      ),
      _countsByDay(session, _viewRows, shownIds, from),
      _countsByDay(session, _bookmarkRows, shownIds, from),
      _countsByDay(session, _chatRows, shownIds, from),
      _latestMessages(session, allIds),
      _ratingsSince(session, shownIds, from),
    ).wait;

    final categoryNames = {for (final c in categories) c.id!: c.name};
    final awaiting = <int, int>{};
    for (final chat in latest) {
      if (chat.senderId != ownerId) {
        awaiting[chat.serviceId] = (awaiting[chat.serviceId] ?? 0) + 1;
      }
    }

    final inboxChats = latest.take(inboxSize).toList();
    final (others, notifications, byStaff) = await (
      _otherUsernames(session, {
        for (final chat in inboxChats) chat.conversationId,
      }, ownerId),
      Notification.db.find(
        session,
        where: (t) =>
            t.recipientId.equals(ownerId) &
            t.kind.inSet(eventKinds) &
            t.subjectKind.equals(NotificationSubjectKind.service) &
            t.subjectId.inSet(allIds.toSet()),
        orderByList: (t) => [t.createdAt.desc(), t.id.desc()],
        limit: eventsShown,
      ),
      _notifications.takenDownByStaff(
        session,
        ownerId: ownerId,
        subjectKind: NotificationSubjectKind.service,
        subjectIds: {
          for (final s in shown)
            if (s.status == ServiceStatus.unlisted) s.id!,
        },
      ),
    ).wait;

    return MyBusiness(
      services: [
        for (final s in shown)
          MyServiceRow(
            id: s.id!,
            name: s.name,
            categoryId: s.categoryId,
            categoryName: categoryNames[s.categoryId] ?? '',
            status: s.status,
            reviewNote: s.reviewNote,
            createdAt: s.createdAt,
            reviewedAt: s.reviewedAt,
            unlistedAt: s.unlistedAt,
            deleteAfter: s.deleteAfter,
            takenDownByStaff: byStaff.contains(s.id),
            priceNote: s.priceNote,
            hours: s.hours,
            area: s.area,
            contactNote: s.contactNote,
            viewsTotal: views.total(s.id!),
            views14: views.recent(s.id!),
            bookmarksTotal: bookmarks.total(s.id!),
            bookmarks14: bookmarks.recent(s.id!),
            chatsTotal: chats.total(s.id!),
            chats14: chats.recent(s.id!),
            awaitingReply: awaiting[s.id!] ?? 0,
            ratingAverage: s.ratingCount == 0
                ? null
                : s.ratingSum / s.ratingCount,
            ratingCount: s.ratingCount,
            ratings14: ratings14[s.id!] ?? 0,
            days: [
              for (final day in days)
                MyServiceDay(
                  day: day,
                  views: views.on(s.id!, day),
                  bookmarks: bookmarks.on(s.id!, day),
                  chats: chats.on(s.id!, day),
                ),
            ],
          ),
      ],
      inbox: [
        for (final chat in inboxChats)
          MyServiceChat(
            conversationId: chat.conversationId,
            serviceId: chat.serviceId,
            serviceName: names[chat.serviceId] ?? '',
            otherUsername: others[chat.conversationId] ?? '',
            lastMessageAt: chat.sentAt,
            fromOther: chat.senderId != ownerId,
          ),
      ],
      events: [
        for (final n in notifications)
          MyServiceEvent(
            kind: n.kind,
            serviceId: n.subjectId,
            serviceName: names[n.subjectId] ?? '',
            at: n.createdAt,
          ),
      ],
      ratingAverage: ratingAverage,
      ratingCount: owner.ratingCount,
      unlistedDays: unlistedDays,
    );
  }

  /// The rows each figure counts, as two columns (the service id and the row's UTC day), filtered with @ids: a view
  /// is one student opening the service on one day; a bookmark that still exists, by the day it was made; a chat,
  /// by the day it started. The 14-day figures and the history count the same rows.
  static const _viewRows =
      'SELECT service_id, viewed_on FROM service_view '
      'WHERE service_id = ANY(@ids)';
  static const _bookmarkRows =
      "SELECT target_id, date_trunc('day', created_at) FROM bookmark "
      "WHERE target_kind = 'service' AND target_id = ANY(@ids)";
  static const _chatRows =
      "SELECT context_id, date_trunc('day', created_at) FROM conversation "
      "WHERE context_kind = 'service' AND context_id = ANY(@ids)";

  // ---------------------------------------------------------------------------------------------------------
  // The history (all time, day by day)
  // ---------------------------------------------------------------------------------------------------------

  /// The all-time figures of the caller's service [serviceId], day by day, or of the services the dashboard lists
  /// added together when it is null. A service that is not the caller's, or does not exist, is refused with
  /// [notYours]. A caller with no service gets an empty history.
  Future<MyBusinessHistory> history(
    Session session,
    Student owner, {
    int? serviceId,
  }) async {
    final ownerId = owner.id!;
    final List<Service> services;
    if (serviceId == null) {
      services = await Service.db.find(
        session,
        where: (t) => t.ownerId.equals(ownerId),
        orderByList: (t) => [t.createdAt.desc(), t.id.desc()],
        limit: servicesShown,
      );
    } else {
      final service = await Service.db.findById(session, serviceId);
      if (service == null || service.ownerId != ownerId) {
        throw RuleFailure.forbidden(notYours);
      }
      services = [service];
    }
    if (services.isEmpty) {
      return MyBusinessHistory(
        serviceId: serviceId,
        days: [],
        views: 0,
        bookmarks: 0,
        chats: 0,
      );
    }
    final ids = [for (final s in services) s.id!];
    final (views, bookmarks, chats) = await (
      _countsPerDay(session, _viewRows, ids),
      _countsPerDay(session, _bookmarkRows, ids),
      _countsPerDay(session, _chatRows, ids),
    ).wait;

    // From the day the oldest service was created (or an earlier counted row) to today (or a later counted row,
    // so no counted row is ever left out of the totals).
    final now = DateTime.now().toUtc();
    var first = _dayOf(services.first.createdAt);
    var last = DateTime.utc(now.year, now.month, now.day);
    for (final s in services) {
      final created = _dayOf(s.createdAt);
      if (created.isBefore(first)) first = created;
    }
    for (final day in [...views.keys, ...bookmarks.keys, ...chats.keys]) {
      if (day.isBefore(first)) first = day;
      if (day.isAfter(last)) last = day;
    }
    final days = <MyServiceDay>[
      for (
        var day = first;
        !day.isAfter(last);
        day = DateTime.utc(day.year, day.month, day.day + 1)
      )
        MyServiceDay(
          day: day,
          views: views[day] ?? 0,
          bookmarks: bookmarks[day] ?? 0,
          chats: chats[day] ?? 0,
        ),
    ];
    int sum(Map<DateTime, int> counts) =>
        counts.values.fold(0, (total, n) => total + n);
    return MyBusinessHistory(
      serviceId: serviceId,
      countingSince: first,
      days: days,
      views: sum(views),
      bookmarks: sum(bookmarks),
      chats: sum(chats),
    );
  }

  /// Counts the rows that [rowsSql] selects for [ids] per UTC day, every service added together, in one query.
  Future<Map<DateTime, int>> _countsPerDay(
    Session session,
    String rowsSql,
    List<int> ids,
  ) async {
    final rows = await session.db.unsafeQuery(
      'SELECT day, count(*) FROM ($rowsSql) AS rows(service_id, day) '
      'GROUP BY 1',
      parameters: QueryParameters.named({'ids': ids}),
    );
    final counts = <DateTime, int>{};
    for (final row in rows) {
      final day = _dayOf(row[0] as DateTime);
      counts[day] = (counts[day] ?? 0) + (row[1] as int);
    }
    return counts;
  }

  /// Midnight UTC of the UTC day [time] falls on. A time read back without the UTC mark is already UTC.
  static DateTime _dayOf(DateTime time) {
    final utc = _utc(time);
    return DateTime.utc(utc.year, utc.month, utc.day);
  }

  /// Counts the rows that [rowsSql] selects, per service and per UTC day, in one query. [rowsSql] selects two
  /// columns, the service id and the row's day, and filters with @ids. Days before [from] are added up into one
  /// group, since only their total is shown.
  Future<_DayCounts> _countsByDay(
    Session session,
    String rowsSql,
    List<int> ids,
    DateTime from,
  ) async {
    final rows = await session.db.unsafeQuery(
      'SELECT service_id, CASE WHEN day >= @from::timestamp THEN day END, '
      'count(*) FROM ($rowsSql) AS rows(service_id, day) GROUP BY 1, 2',
      parameters: QueryParameters.named({'ids': ids, 'from': _sqlTime(from)}),
    );
    final counts = _DayCounts();
    for (final row in rows) {
      final day = row[1] as DateTime?;
      counts.add(
        row[0] as int,
        day == null ? null : DateTime.utc(day.year, day.month, day.day),
        row[2] as int,
      );
    }
    return counts;
  }

  /// How many shown (not removed) ratings each of [ids] was first given since [from]. A rating changed later
  /// still counts on the day it was first given.
  Future<Map<int, int>> _ratingsSince(
    Session session,
    List<int> ids,
    DateTime from,
  ) async {
    final rows = await session.db.unsafeQuery(
      'SELECT service_id, count(*) FROM rating '
      'WHERE service_id = ANY(@ids) AND removed_at IS NULL '
      'AND created_at >= @from::timestamp GROUP BY 1',
      parameters: QueryParameters.named({'ids': ids, 'from': _sqlTime(from)}),
    );
    return {for (final row in rows) row[0] as int: row[1] as int};
  }

  /// The newest message a student wrote in every chat about [serviceIds], most recent first. A chat with no
  /// message yet is left out: there is nothing in it to answer. A status line LCM wrote is not anyone's message,
  /// so it never decides who wrote last.
  Future<List<_LatestMessage>> _latestMessages(
    Session session,
    List<int> serviceIds,
  ) async {
    final rows = await session.db.unsafeQuery(
      'SELECT conversation_id, service_id, sender_id, created_at FROM ('
      '  SELECT DISTINCT ON (m.conversation_id) m.conversation_id, '
      '    c.context_id AS service_id, m.sender_id, m.created_at '
      '  FROM conversation c JOIN message m ON m.conversation_id = c.id '
      "  WHERE c.context_kind = 'service' AND c.context_id = ANY(@ids) "
      "  AND m.kind = 'text' "
      '  ORDER BY m.conversation_id, m.id DESC'
      ') AS latest ORDER BY created_at DESC, conversation_id DESC',
      parameters: QueryParameters.named({'ids': serviceIds}),
    );
    return [
      for (final row in rows)
        (
          conversationId: row[0] as int,
          serviceId: row[1] as int,
          senderId: row[2] as int,
          sentAt: _utc(row[3] as DateTime),
        ),
    ];
  }

  /// The other student's username in each of [conversationIds].
  Future<Map<int, String>> _otherUsernames(
    Session session,
    Set<int> conversationIds,
    int ownerId,
  ) async {
    if (conversationIds.isEmpty) return const {};
    final rows = await session.db.unsafeQuery(
      'SELECT p.conversation_id, s.username FROM conversation_participant p '
      'JOIN student s ON s.id = p.student_id '
      'WHERE p.conversation_id = ANY(@ids) AND p.student_id <> @owner',
      parameters: QueryParameters.named({
        'ids': conversationIds.toList(),
        'owner': ownerId,
      }),
    );
    return {for (final row in rows) row[0] as int: row[1] as String};
  }

  /// A time as SQL text in UTC with no zone, the way Serverpod stores timestamps.
  static String _sqlTime(DateTime time) =>
      time.toUtc().toIso8601String().replaceFirst('Z', '');

  /// Serverpod stores UTC times with no zone; a value read back without the UTC mark is that same UTC time.
  static DateTime _utc(DateTime wall) => wall.isUtc
      ? wall
      : DateTime.utc(
          wall.year,
          wall.month,
          wall.day,
          wall.hour,
          wall.minute,
          wall.second,
          wall.millisecond,
          wall.microsecond,
        );
}

typedef _LatestMessage = ({
  int conversationId,
  int serviceId,
  int senderId,
  DateTime sentAt,
});

/// Row counts per service: per recent day, and in all.
class _DayCounts {
  final Map<int, int> _totals = {};
  final Map<(int, DateTime), int> _byDay = {};

  void add(int serviceId, DateTime? day, int rows) {
    _totals[serviceId] = (_totals[serviceId] ?? 0) + rows;
    if (day != null) _byDay[(serviceId, day)] = rows;
  }

  int total(int serviceId) => _totals[serviceId] ?? 0;

  int on(int serviceId, DateTime day) => _byDay[(serviceId, day)] ?? 0;

  int recent(int serviceId) => _byDay.entries
      .where((entry) => entry.key.$1 == serviceId)
      .fold(0, (sum, entry) => sum + entry.value);
}
