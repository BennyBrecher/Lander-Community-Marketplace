// Every in-app notification, one list per student, and the one banner on screen (SRS 3.3, 3.5; plan rows 30 and 72).
//
// In the practice copy there is no server, so this store plays its part: it keeps each student's notifications in the
// phone's memory (gone when LCM closes, like posted listings; signing out does NOT clear them, so you can sign in as
// the other student and find what they were sent). The server build's list comes from LCM's server instead
// (server_notifications.dart); the two providers at the foot of this file read it there, so the screens are one.
// Device (push) notifications need Apple's push service and LCM's server; they are optional in the SRS (4.3), and
// these in-app ones stand in for them.
//
// Who raises what:
//   - a message LCM accepted       → its recipient   (features/messages/data/messages_repository.dart)
//   - a bookmark on a listing       → the seller      (features/listings/data/listings_providers.dart)
//   - a bookmark on a service       → the owner       (features/businesses/data/businesses_providers.dart)
//   - a service approved or turned down → the owner   (features/businesses/data/service_writes.dart)
//   - a Looking For post about to end   → its owner   (features/bounties/data/practice_expiry.dart)
//   - the practice dashboard takes down or deletes a student's post, or decides a rating they reported → that student
//     (core/router/app_router.dart, which hands the dashboard its way to the practice posts and ratings)
// Each of those features imports this file; this file imports neither listings nor businesses.
//
// What the student sees: a calm banner at the top when one arrives for the student signed in now, a count on the
// bell (and, for messages, on the Chats tab), and the bell's list. A Settings switch turned off stops that kind's
// banner and count; the list still keeps it.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/router/route_paths.dart';
import '../../auth/data/account.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/session.dart';
import '../../settings/data/notification_settings.dart';
import 'app_notification.dart';
import 'demo_notifications.dart';
import 'demo_rating_notifications.dart';
import 'rating_notifications.dart';
import 'server_notification_words.dart';
import 'server_notifications.dart';

class NotificationsStore extends Notifier<List<AppNotification>> {
  /// Counts up to give each notification its own id.
  int _made = 0;

  /// Empty in the server build. The demo build starts with the demo business owner's made-up notifications
  /// (demo_notifications.dart), dated back from when the app was opened: the wall clock, read once, so a demo clock
  /// that jumps ahead neither starts the store again nor moves them.
  @override
  List<AppNotification> build() {
    if (usesServer) return const <AppNotification>[];
    // A buyer's rating of a seller tells the seller, and ends the buyer's ask (rating_notifications.dart).
    ref.listen<List<Rating>>(ratingsStoreProvider, noticeSaleRatings);
    final DateTime launchedAt = ref.read(wallClockProvider)();
    // The demo owner's, then the made-up ratings' (demo_rating_notifications.dart), oldest first.
    return List<AppNotification>.unmodifiable(
      <AppNotification>[...demoNotifications(launchedAt), ...demoRatingNotifications(launchedAt)]
        ..sort((AppNotification a, AppNotification b) => a.at.compareTo(b.at)),
    );
  }

  /// Adds a notification for [recipientId] and, when that student is the one signed in now and has that kind
  /// switched on, shows it as the banner. [alreadyRead] is for a message that arrives in the conversation the student
  /// has open: it is delivered, but there is nothing new to point at. [banner] false delivers it to the bell only
  /// (the ask to rate a service, which arrives by itself rather than because someone just did something). [hasReason]:
  /// [body] holds the reason staff typed, so the bell shows it whole.
  AppNotification raise({
    required String recipientId,
    required NotificationKind kind,
    required String title,
    required String body,
    required String route,
    String? actorId,
    String? conversationId,
    bool hasReason = false,
    bool alreadyRead = false,
    bool banner = true,
  }) {
    _made += 1;
    final AppNotification note = AppNotification(
      id: 'note-$_made',
      recipientId: recipientId,
      kind: kind,
      title: title,
      body: body,
      route: route,
      at: ref.read(demoClockProvider)(),
      actorId: actorId,
      conversationId: conversationId,
      hasReason: hasReason,
      read: alreadyRead,
    );
    state = List<AppNotification>.unmodifiable(<AppNotification>[...state, note]);
    final Account? me = ref.read(currentAccountProvider);
    if (banner && !alreadyRead && me != null && me.id == recipientId && ref.read(notificationSwitchProvider(kind))) {
      ref.read(notificationBannerProvider.notifier).show(note);
    }
    return note;
  }

  /// Tells [ownerId] that [actorName] bookmarked their [what] ("listing", "service") called [title] (SRS 3.3: "The
  /// Owner of the post you bookmarked is also simultaneously notified"). Nothing for a student who bookmarks their
  /// own post, and nothing new when the same student bookmarks the same post again after taking the bookmark off.
  void bookmarked({
    required String ownerId,
    required String actorId,
    required String actorName,
    required String what,
    required String title,
    required String route,
  }) {
    if (ownerId == actorId) return;
    final bool told = state.any(
      (AppNotification n) =>
          n.kind == NotificationKind.bookmarks && n.recipientId == ownerId && n.actorId == actorId && n.route == route,
    );
    if (told) return;
    raise(
      recipientId: ownerId,
      kind: NotificationKind.bookmarks,
      title: '$actorName bookmarked your $what',
      body: title,
      route: route,
      actorId: actorId,
    );
  }

  /// Takes away every notification [which] picks, read or not: one that no longer asks anything of its student
  /// (the ask to rate a service, once it is rated). The banner goes too if it shows one of them.
  void drop(bool Function(AppNotification n) which) {
    if (!state.any(which)) return;
    state = List<AppNotification>.unmodifiable(<AppNotification>[
      for (final AppNotification n in state)
        if (!which(n)) n,
    ]);
    final AppNotification? showing = ref.read(notificationBannerProvider);
    if (showing != null && which(showing)) ref.read(notificationBannerProvider.notifier).hide();
  }

  /// Gives every notification [which] picks a new second line and address, read or not: a notice whose subject
  /// changed since (a trade it announced was canceled).
  void rewrite(
    bool Function(AppNotification n) which, {
    required String body,
    required String route,
    String Function(String title)? retitle,
  }) {
    if (!state.any(which)) return;
    state = List<AppNotification>.unmodifiable(<AppNotification>[
      for (final AppNotification n in state)
        which(n)
            ? AppNotification(
                id: n.id,
                recipientId: n.recipientId,
                kind: n.kind,
                title: retitle == null ? n.title : retitle(n.title),
                body: body,
                route: route,
                at: n.at,
                actorId: n.actorId,
                conversationId: n.conversationId,
                hasReason: n.hasReason,
                read: n.read,
              )
            : n,
    ]);
  }

  /// Marks one notification read (the student opened it).
  void markRead(String id) => _mark((AppNotification n) => n.id == id);

  /// Marks every notification of [recipientId] read ("Mark all as read").
  void markAllRead(String recipientId) => _mark((AppNotification n) => n.recipientId == recipientId);

  /// Marks the message notifications of one conversation read: the student opened that conversation.
  void markConversationRead(String recipientId, String conversationId) =>
      _mark((AppNotification n) => n.recipientId == recipientId && n.conversationId == conversationId);

  void _mark(bool Function(AppNotification n) which) {
    if (!state.any((AppNotification n) => !n.read && which(n))) return;
    state = List<AppNotification>.unmodifiable(<AppNotification>[
      for (final AppNotification n in state) !n.read && which(n) ? n.markedRead() : n,
    ]);
    final AppNotification? showing = ref.read(notificationBannerProvider);
    if (showing != null && which(showing)) ref.read(notificationBannerProvider.notifier).hide();
  }
}

final NotifierProvider<NotificationsStore, List<AppNotification>> notificationsStoreProvider =
    NotifierProvider<NotificationsStore, List<AppNotification>>(NotificationsStore.new);

/// The signed-in student's notifications, newest first: the bell's list. Empty when nobody is signed in. In the server
/// build, the pages fetched so far (server_notifications.dart), in the practice copy's words.
final Provider<List<AppNotification>> myNotificationsProvider = Provider<List<AppNotification>>((Ref ref) {
  if (usesServer) {
    final String? student = ref.watch(signedInStudentIdProvider);
    if (student == null) return const <AppNotification>[];
    final ServerNotificationsState held = ref.watch(serverNotificationsProvider);
    final DateTime now = ref.watch(demoClockProvider)();
    return List<AppNotification>.unmodifiable(<AppNotification>[
      for (final api.NotificationView v in held.views) notificationFromServer(v, recipientId: student, now: now),
    ]);
  }
  final String? me = ref.watch(currentAccountProvider)?.id;
  if (me == null) return const <AppNotification>[];
  return List<AppNotification>.unmodifiable(<AppNotification>[
    for (final AppNotification n in ref.watch(notificationsStoreProvider).reversed)
      if (n.recipientId == me) n,
  ]);
});

/// The number on the bell: the signed-in student's unread notifications, of the kinds switched on in Settings. In the
/// server build it is the server's own count, which leaves the switched-off kinds out too: the switches are saved
/// there since export F (server_notification_switches.dart).
final Provider<int> unreadNotificationCountProvider = Provider<int>((Ref ref) {
  if (usesServer) {
    if (ref.watch(signedInStudentIdProvider) == null) return 0;
    return ref.watch(serverNotificationsProvider.select((ServerNotificationsState s) => s.unread));
  }
  int count = 0;
  for (final AppNotification n in ref.watch(myNotificationsProvider)) {
    if (!n.read && ref.watch(notificationSwitchProvider(n.kind))) count += 1;
  }
  return count;
});

/// The notification shown as the banner right now, or null. The banner host (notification_banner.dart) shows it and
/// takes it away after a few seconds.
class NotificationBanner extends Notifier<AppNotification?> {
  @override
  AppNotification? build() => null;

  /// The address of the page in front, without its "?...", handed in by app.dart (the router's): a notice that opens
  /// the very page in front (the "trade is set" notice over the pass it announces) shows no banner, which used to
  /// land on top of the pass's header (2026-12-20).
  static String Function()? pageInFront;

  void show(AppNotification note) {
    String? here;
    try {
      here = pageInFront?.call();
    } on Object {
      here = null; // no router to ask (a page on its way out): show it as before
    }
    if (here != null && note.route.isNotEmpty && Uri.parse(note.route).path == here) return;
    // The Notifications list in front shows the notice itself: no banner over it (2026-12-21).
    if (here == RoutePaths.notifications) return;
    state = note;
  }

  void hide() => state = null;
}

final NotifierProvider<NotificationBanner, AppNotification?> notificationBannerProvider =
    NotifierProvider<NotificationBanner, AppNotification?>(NotificationBanner.new);
