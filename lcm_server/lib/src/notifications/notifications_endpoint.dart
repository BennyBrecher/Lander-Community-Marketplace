// The Notifications endpoints of SDD table T-api that are built: listMyNotifications, markNotificationRead,
// markAllMyNotificationsRead, registerPushSubscription, setNotificationSetting, myNotificationKindsOff.
// followAuction arrives in export G, with real push. Reading the list also settles the reader's auctions whose
// deadline has come (listings/auction_service.dart) and creates the "rate this service" asks that are due
// (ratings/ratings_service.dart).
//
// Apps of different ages read this list, so the bell's two calls take the app's notice level (notice_levels.dart):
// a kind the app has no words for is neither listed, counted nor marked read.
// Authority: own notifications, settings and subscriptions only.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../businesses/businesses_contexts.dart';
import '../generated/protocol.dart';
import '../listings/auction_rules.dart';
import '../listings/auction_service.dart';
import '../listings/listings_service.dart';
import '../matching/match_alerts.dart';
import '../meals/meal_contexts.dart';
import '../meals/meals_service.dart';
import '../messaging/conversation_context.dart';
import '../messaging/messaging_service.dart';
import '../ratings/ratings_service.dart';
import '../shared/guard.dart';
import '../shared/rule_failure.dart';
import 'notice_levels.dart';
import 'notifications_service.dart';

class NotificationsEndpoint extends Endpoint {
  static const _accounts = AccountsService();
  static const _notifications = NotificationsService();
  static const _ratings = RatingsService();
  static const _listings = ListingsService();
  static const _auctions = AuctionService();
  static const _services = ServiceContexts();
  static const _lookingFor = LookingForContexts();
  static const _messaging = MessagingService();
  static const _matchAlerts = MatchAlerts();
  static const _mealContexts = MealContexts();
  static const _meals = MealsService();

  /// The kinds whose view carries the meal they are about.
  static const _mealKinds = {
    NotificationKind.meal_claimed,
    NotificationKind.meal_released,
    NotificationKind.meal_offered,
    NotificationKind.meal_given_to_you,
    NotificationKind.meal_trade_paired,
    NotificationKind.meal_trade_canceled,
  };

  /// The kinds whose row holds the staff member who caused it. Who on the staff decided is not the student's to
  /// know, so their id and username stay on the server.
  static const _causedByStaff = {
    NotificationKind.service_reviewed,
    NotificationKind.rating_removed,
  };

  @override
  bool get requireLogin => true;

  /// A page of the caller's notifications, newest first, with the unread count for the bell. [level] is the
  /// caller's app's notice level (notice_levels.dart); null, from an app that knows no levels, counts as 0.
  Future<NotificationListResult> listMyNotifications(
    Session session, {
    String? cursor,
    int pageSize = 30,
    int? level,
  }) => guard(
    session,
    'listMyNotifications',
    onFailure: (outcome) =>
        NotificationListResult(outcome: outcome, items: [], unreadCount: 0),
    body: () async {
      final student = await _accounts.currentStudent(session);
      // The reader's auctions whose deadline has come are settled first, so the notice of how one ended is in
      // this same answer, and the winner's ask to rate can be made below.
      if (cursor == null) await _auctions.settleFor(session, student.id!);
      // The "rate this service" asks have no scheduler: the ones now due are created as the list is read.
      if (cursor == null) await _ratings.createDueAsks(session, student);
      final appLevel = level ?? 0;
      final (rows, nextCursor) = await _notifications.page(
        session,
        studentId: student.id!,
        cursor: cursor,
        pageSize: pageSize,
        level: appLevel,
      );
      int? actorIdOf(Notification row) =>
          _causedByStaff.contains(row.kind) ? null : row.actorId;
      final actors = await _accounts.studentsById(session, {
        for (final row in rows) ?actorIdOf(row),
      });
      // The Looking For posts are read once: for their titles, for whose they are, and for when they end.
      final posts = await _lookingFor.describe(session, {
        for (final row in rows)
          if (row.subjectKind == NotificationSubjectKind.looking_for)
            row.subjectId,
      });
      final titles = await _subjectTitles(session, rows, posts);
      // A match alert's subject is the listing or service; the view also names the request it may answer.
      final matchedPosts = await _matchAlerts.postsOf(session, {
        for (final row in rows)
          if (row.kind == NotificationKind.request_match) row.id!,
      });
      final matchedTitles = _titlesOf(
        await _lookingFor.describe(session, matchedPosts.values.toSet()),
      );
      // A meal notice is about the meal itself (meal_offered) or about the chat LCM's status line went into
      // (meal_claimed, meal_released); either way the view carries the meal as this student may see it now.
      final mealRows = [
        for (final row in rows)
          if (_mealKinds.contains(row.kind)) row,
      ];
      final mealOfChat = await _messaging.contextIdsOf(session, {
        for (final row in mealRows)
          if (row.subjectKind == NotificationSubjectKind.conversation)
            row.subjectId,
      }, ConversationContextKind.meal);
      int? mealIdOf(Notification row) => switch (row.subjectKind) {
        _ when !_mealKinds.contains(row.kind) => null,
        NotificationSubjectKind.meal => row.subjectId,
        NotificationSubjectKind.conversation => mealOfChat[row.subjectId],
        _ => null,
      };
      final meals = await _meals.viewsById(session, {
        for (final row in mealRows) ?mealIdOf(row),
      }, viewerId: student.id!);
      // The ask to rate a seller opens the chat about the listing, where the rating sheet is.
      final saleChats = await _ratings.saleAskChats(
        session,
        buyerId: student.id!,
        listingIds: {
          for (final row in rows)
            if (row.kind == NotificationKind.rating_ask &&
                row.subjectKind == NotificationSubjectKind.listing)
              row.subjectId,
        },
      );
      // A notice about an auction carries that auction as the reader may see it now: the app's words need it.
      final auctions = await _auctions.viewsById(
        session,
        {
          for (final row in rows)
            if (row.subjectKind == NotificationSubjectKind.auction)
              row.subjectId,
        },
        viewerId: student.id!,
        now: AuctionClock.now(),
      );
      return NotificationListResult(
        outcome: successOutcome(),
        items: [
          for (final row in rows)
            NotificationView(
              id: row.id!,
              kind: _sentKind(
                row,
                level: appLevel,
                requesterId:
                    row.subjectKind == NotificationSubjectKind.looking_for
                    ? posts[row.subjectId]?.ownerId
                    : null,
              ),
              subjectKind: row.subjectKind,
              subjectId: row.subjectId,
              // The title as it is now; a post staff removed has none any more, and its notice kept the last one.
              subjectTitle:
                  titles[row.subjectKind]?[row.subjectId] ?? row.subjectTitle,
              // The row is the reader's own, and so is what is written on it.
              staffReason: row.staffReason,
              actorId: actorIdOf(row),
              actorUsername: actors[actorIdOf(row)]?.username,
              createdAt: row.createdAt,
              readAt: row.readAt,
              requestId: matchedPosts[row.id],
              requestTitle: matchedTitles[matchedPosts[row.id]],
              meal: meals[mealIdOf(row)],
              auction: row.subjectKind == NotificationSubjectKind.auction
                  ? auctions[row.subjectId]
                  : null,
              conversationId:
                  row.kind == NotificationKind.rating_ask &&
                      row.subjectKind == NotificationSubjectKind.listing
                  ? saleChats[row.subjectId]
                  : null,
              subjectEndsAt: row.kind == NotificationKind.request_expiring
                  ? posts[row.subjectId]?.endsAt
                  : null,
            ),
        ],
        nextCursor: nextCursor,
        unreadCount: await _notifications.unreadCount(
          session,
          student.id!,
          level: appLevel,
        ),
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

  /// Marks every unread notification of the caller as read: the bell's "Mark all read". [level] as in
  /// [listMyNotifications]: what the caller's app cannot show stays unread.
  Future<ActionResult> markAllMyNotificationsRead(
    Session session, {
    int? level,
  }) => guard(
    session,
    'markAllMyNotificationsRead',
    onFailure: (outcome) => ActionResult(outcome: outcome),
    body: () async {
      final student = await _accounts.currentStudent(session);
      await _notifications.markAllRead(
        session,
        student.id!,
        level: level ?? 0,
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

  /// Turns the Settings switch that covers [kind] on or off, for every kind of that switch at once: the banner, the
  /// bell's number and the push. The in-app notification is saved and listed either way. The kind unknown belongs to
  /// no switch and is refused in words.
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
      await _notifications.setSwitch(
        session,
        studentId: student.id!,
        kind: kind,
        on: pushEnabled,
      );
      return ActionResult(outcome: successOutcome());
    },
  );

  /// The kinds the caller has switched off in Settings: every kind of each switch that is off. The bare list has no
  /// room for an outcome, and an empty one would read as "nothing is off", so a failure ends the call with an
  /// LcmFailure.
  Future<List<NotificationKind>> myNotificationKindsOff(Session session) =>
      orFail(session, 'myNotificationKindsOff', () async {
        final student = await _accounts.currentStudent(session);
        return (await _notifications.kindsOff(session, student.id!)).toList();
      });

  /// The kind an app of notice level [level] is sent for [row]. A settle has a word of its own since export F: an app
  /// that does not know it gets bounty_claim, which that app words as a settle because the post is not the reader's.
  /// The other way round, a settle saved before F is stored as bounty_claim, and a newer app is told what it was: a
  /// claim goes to the post's requester ([requesterId]), so such a row in anyone else's list is a settle.
  static NotificationKind _sentKind(
    Notification row, {
    required int level,
    required int? requesterId,
  }) {
    final knowsSettled =
        level >= NoticeLevels.of(NotificationKind.bounty_settled);
    return switch (row.kind) {
      NotificationKind.bounty_settled when !knowsSettled =>
        NotificationKind.bounty_claim,
      NotificationKind.bounty_claim
          when knowsSettled &&
              requesterId != null &&
              requesterId != row.recipientId =>
        NotificationKind.bounty_settled,
      final kind => kind,
    };
  }

  /// The title of each notification's subject, asked once per kind of subject from the module that owns it.
  /// Only the subjects of the caller's own notifications are asked about. An empty title counts as none. [posts] are
  /// the Looking For posts among them, already read.
  static Future<Map<NotificationSubjectKind, Map<int, String>>> _subjectTitles(
    Session session,
    List<Notification> rows,
    Map<int, ConversationContext> posts,
  ) async {
    final titles = <NotificationSubjectKind, Map<int, String>>{};
    for (final kind in NotificationSubjectKind.values) {
      final ids = {
        for (final row in rows)
          if (row.subjectKind == kind) row.subjectId,
      };
      if (ids.isEmpty) continue;
      final found = switch (kind) {
        NotificationSubjectKind.listing => _titlesOf(
          await _listings.describe(session, ids),
        ),
        NotificationSubjectKind.service => _titlesOf(
          await _services.describe(session, ids),
        ),
        NotificationSubjectKind.looking_for => _titlesOf(posts),
        NotificationSubjectKind.auction => await _listings.auctionTitles(
          session,
          ids,
        ),
        NotificationSubjectKind.conversation =>
          await _messaging.conversationTitles(session, ids),
        NotificationSubjectKind.meal => _titlesOf(
          await _mealContexts.describe(session, ids),
        ),
      };
      titles[kind] = {
        for (final entry in found.entries)
          if (entry.value.trim().isNotEmpty) entry.key: entry.value,
      };
    }
    return titles;
  }

  static Map<int, String> _titlesOf(Map<int, ConversationContext> contexts) => {
    for (final entry in contexts.entries) entry.key: entry.value.title,
  };
}
