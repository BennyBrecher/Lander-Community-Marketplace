// The bell's list in the SERVER build: fetched from Serverpod's Notifications endpoint, page by page, newest first.
// The practice copy keeps its notifications in the phone's memory (notifications_repository.dart); this file is the
// real counterpart, and notifications_repository.dart's two providers (the list and the bell's number) read it in the
// server build, so the bell, the laptop rail, the list and the banner are the same screens in both builds.
//
// How it works:
// - [ServerNotifications] holds the pages fetched so far. It asks for the first page when a student signs in, when
//   the list is opened, when LCM comes back to the front, and every [notificationsRefreshEvery] while LCM is open
//   (as the Service Hub and the Bounty Board do). Reading the first page is also what makes the server create the
//   "rate this" asks that are due. Older pages are asked for as the student scrolls ([ServerNotifications.loadMore]).
//   A fetch that fails keeps what is held.
// - The bell's number is the server's own count of unread notifications ([ServerNotificationsState.unread]).
// - Opening a notification marks it read, and "Mark all as read" marks them all: both show at once and are put back
//   if the server refuses ([ServerNotifications.markRead], [ServerNotifications.markAllRead]).
// - A notification that arrives with a refresh raises the banner, one card at a time (the newest), as a new message
//   does in the practice copy: not on the first fetch, not for a kind switched off in Settings, and not for a message
//   in the chat the student has open.
// - "bounty_claim" means two things (server_notification_words.dart). Whose post it is decides which, so the student's
//   own Looking For posts are fetched once a claim row arrives that the last fetch of them cannot answer for.
// - [NotificationsApi] is the short list of calls this file makes. serverpod_notifications.dart fills it in with the
//   generated client; a test fills it in with a fake.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/api_client.dart';
import '../../../core/demo/outcome.dart';
import '../../auth/data/session.dart';
import '../../messages/data/messages_repository.dart';
import '../../settings/data/notification_settings.dart';
import 'app_notification.dart';
import 'notifications_repository.dart';
import 'server_notification_words.dart';
import 'serverpod_notifications.dart';

/// How often the first page is fetched again while LCM is open: the Service Hub's and the Bounty Board's pace.
const Duration notificationsRefreshEvery = Duration(minutes: 1);

/// How many notifications one page asks for (the server's own default).
const int notificationsPageSize = 30;

/// One page of notifications, newest first, where the next one starts, and the server's unread count; or why it did
/// not come.
@immutable
class NotificationsPage {
  const NotificationsPage.page(List<api.NotificationView> this.views, {this.nextCursor, this.unread = 0})
      : failure = null;
  const NotificationsPage.failed(Failed this.failure)
      : views = null,
        nextCursor = null,
        unread = 0;

  final List<api.NotificationView>? views;
  final String? nextCursor;
  final int unread;
  final Failed? failure;
}

/// The calls the bell makes to Serverpod (SDD table T-api, Notifications row), and the student's own Looking For
/// posts.
abstract interface class NotificationsApi {
  /// listMyNotifications: one page, newest first. No [cursor]: the first page.
  Future<NotificationsPage> page({String? cursor});

  /// markNotificationRead.
  Future<Outcome> markRead(int id);

  /// markAllMyNotificationsRead.
  Future<Outcome> markAllRead();

  /// lookingFor.listMyRequests, as the numbers of the student's own posts (every state). Null: it did not come.
  Future<Set<int>?> myRequestIds();
}

final Provider<NotificationsApi> notificationsApiProvider = Provider<NotificationsApi>(
  (Ref ref) =>
      ServerpodNotificationsApi(ref.watch(apiClientProvider).notifications, ref.watch(apiClientProvider).lookingFor),
);

/// What the bell holds: the rows fetched so far, newest first, and how the fetching stands.
@immutable
class ServerNotificationsState {
  const ServerNotificationsState({
    this.views = const <api.NotificationView>[],
    this.nextCursor,
    this.unread = 0,
    this.loaded = false,
    this.failure,
    this.loadingMore = false,
    this.moreFailed = false,
    this.myRequests,
    this.requestsKnownThrough = 0,
  });

  final List<api.NotificationView> views;

  /// Where the next older page starts; null when every page is held.
  final String? nextCursor;

  /// The bell's number: the server's count of unread notifications (less those being marked read right now).
  final int unread;

  /// True once a first page has come for this student.
  final bool loaded;

  /// Why the last fetch of the first page did not come; null when it did. What is held stays.
  final Failed? failure;

  /// True while an older page is on its way; [moreFailed] when the last one did not come.
  final bool loadingMore;
  final bool moreFailed;

  /// The numbers of the student's own Looking For posts, once fetched, and the newest row they answer for: a claim
  /// row numbered up to [requestsKnownThrough] came after its post was made and before the posts were fetched.
  final Set<int>? myRequests;
  final int requestsKnownThrough;

  /// Whose Looking For post the claim row [view] is about.
  ClaimRole roleOf(api.NotificationView view) {
    final Set<int>? mine = myRequests;
    if (mine == null || view.id > requestsKnownThrough) return ClaimRole.unknown;
    return mine.contains(view.subjectId) ? ClaimRole.requester : ClaimRole.claimer;
  }

  ServerNotificationsState copyWith({
    List<api.NotificationView>? views,
    String? nextCursor,
    bool clearCursor = false,
    int? unread,
    bool? loaded,
    Failed? failure,
    bool clearFailure = false,
    bool? loadingMore,
    bool? moreFailed,
    Set<int>? myRequests,
    int? requestsKnownThrough,
  }) =>
      ServerNotificationsState(
        views: views ?? this.views,
        nextCursor: clearCursor ? null : nextCursor ?? this.nextCursor,
        unread: unread ?? this.unread,
        loaded: loaded ?? this.loaded,
        failure: clearFailure ? null : failure ?? this.failure,
        loadingMore: loadingMore ?? this.loadingMore,
        moreFailed: moreFailed ?? this.moreFailed,
        myRequests: myRequests ?? this.myRequests,
        requestsKnownThrough: requestsKnownThrough ?? this.requestsKnownThrough,
      );
}

class ServerNotifications extends Notifier<ServerNotificationsState> {
  Timer? _poll;

  /// Counts the fetches of the first page started; an answer that comes after a newer one started is thrown away.
  int _asked = 0;

  /// Raised each time this is built afresh (another student signed in, or nobody): an answer to a request made
  /// before that is the earlier student's, and is thrown away. (A Notifier stays "mounted" when it is built again.)
  int _round = 0;

  /// The rows being marked read right now (and whether all are), so a refresh that answers meanwhile does not show
  /// them unread again for a moment.
  final Set<int> _marking = <int>{};
  bool _markingAll = false;

  /// The fetch of the student's own posts on its way, so two refreshes share it.
  Future<void>? _learning;

  NotificationsApi get _api => ref.read(notificationsApiProvider);

  @override
  ServerNotificationsState build() {
    _round += 1;
    // A first page asked for before this start is not this student's.
    _asked += 1;
    ref.onDispose(() => _poll?.cancel());
    _poll?.cancel();
    _marking.clear();
    _markingAll = false;
    _learning = null;
    final String? student = ref.watch(signedInStudentIdProvider);
    if (student == null) return const ServerNotificationsState();
    final AppLifecycleListener lifecycle = AppLifecycleListener(onResume: () => unawaited(refresh()));
    ref.onDispose(lifecycle.dispose);
    unawaited(Future<void>.microtask(refresh));
    _poll = Timer.periodic(notificationsRefreshEvery, (_) => unawaited(refresh()));
    return const ServerNotificationsState();
  }

  /// Fetches the first page again. The rows of older pages already held stay below it.
  Future<void> refresh() async {
    if (!ref.mounted || ref.read(signedInStudentIdProvider) == null) return;
    final int ask = _asked += 1;
    final NotificationsPage answer = await _api.page();
    if (!ref.mounted || ask != _asked) return;
    final List<api.NotificationView>? fresh = answer.views;
    if (fresh == null) {
      state = state.copyWith(failure: answer.failure ?? const Failed(FailureReason.serviceDown));
      return;
    }
    // A claim row the last fetch of the student's own posts cannot answer for: fetch them first, so its sentence (and
    // its banner) says the right thing.
    if (fresh.any((api.NotificationView v) => _isClaim(v) && v.id > state.requestsKnownThrough)) {
      await _learnRequests(fresh);
      if (!ref.mounted || ask != _asked) return;
    }
    final ServerNotificationsState before = state;
    // Older rows held stay, below the new first page, while there are older pages; with none left, the first page
    // is every row there is.
    final int oldest = fresh.isEmpty ? 0 : fresh.last.id;
    final List<api.NotificationView> older = answer.nextCursor == null
        ? const <api.NotificationView>[]
        : <api.NotificationView>[
            for (final api.NotificationView v in before.views)
              if (v.id < oldest) v,
          ];
    final DateTime now = DateTime.now().toUtc();
    bool marking(api.NotificationView v) => v.readAt == null && (_markingAll || _marking.contains(v.id));
    final List<api.NotificationView> views = <api.NotificationView>[
      for (final api.NotificationView v in <api.NotificationView>[...fresh, ...older])
        marking(v) ? v.copyWith(readAt: now) : v,
    ];
    final int stillMarking = fresh.where(marking).length;
    state = before.copyWith(
      views: views,
      nextCursor: older.isEmpty ? answer.nextCursor : before.nextCursor,
      clearCursor: older.isEmpty && answer.nextCursor == null,
      unread: _markingAll ? 0 : math.max(0, answer.unread - stillMarking),
      loaded: true,
      clearFailure: true,
    );
    // What arrived since the last fetch raises the banner (never on the first fetch: that is the student's history).
    if (before.loaded) {
      final int newestBefore = before.views.isEmpty ? 0 : before.views.first.id;
      // A new notice about a service: the businesses world asks again about the student's own ([serviceNoticeNews]).
      bool aboutAService(api.NotificationView v) =>
          v.id > newestBefore && v.subjectKind == api.NotificationSubjectKind.service;
      if (views.any(aboutAService)) {
        ref.read(serviceNoticeNewsProvider.notifier).heard();
      }
      for (final api.NotificationView v in views) {
        if (v.id <= newestBefore) break;
        if (v.readAt == null) {
          _announce(v);
          break;
        }
      }
    }
  }

  /// Fetches the next older page, as the student scrolls to the end of the list.
  Future<void> loadMore() async {
    final String? cursor = state.nextCursor;
    if (!ref.mounted || cursor == null || state.loadingMore) return;
    final int round = _round;
    state = state.copyWith(loadingMore: true, moreFailed: false);
    final NotificationsPage answer = await _api.page(cursor: cursor);
    if (!ref.mounted || round != _round) return;
    final List<api.NotificationView>? page = answer.views;
    if (page == null) {
      state = state.copyWith(loadingMore: false, moreFailed: true);
      return;
    }
    final int? oldestHeld = state.views.isEmpty ? null : state.views.last.id;
    state = state.copyWith(
      views: <api.NotificationView>[
        ...state.views,
        for (final api.NotificationView v in page)
          if (oldestHeld == null || v.id < oldestHeld) v,
      ],
      nextCursor: answer.nextCursor,
      clearCursor: answer.nextCursor == null,
      loadingMore: false,
    );
  }

  /// Marks the notification [id] read on the server, showing it at once; put back if the server refuses.
  Future<Outcome> markRead(String id) async {
    final int? number = int.tryParse(id);
    if (!ref.mounted || number == null) return const Succeeded();
    final api.NotificationView? held = _held(number);
    if (held == null || held.readAt != null) return const Succeeded();
    final int round = _round;
    _marking.add(number);
    _put(number, read: true);
    state = state.copyWith(unread: state.unread > 0 ? state.unread - 1 : 0);
    final Outcome outcome = await _api.markRead(number);
    if (round != _round) return outcome;
    _marking.remove(number);
    if (!ref.mounted || outcome is Succeeded) return outcome;
    _put(number, read: false);
    state = state.copyWith(unread: state.unread + 1);
    return outcome;
  }

  /// "Mark all as read": every notification of the student's, on the server; put back if it refuses.
  Future<Outcome> markAllRead() async {
    if (!ref.mounted) return const Succeeded();
    final ServerNotificationsState before = state;
    final Set<int> unreadHeld = <int>{
      for (final api.NotificationView v in before.views)
        if (v.readAt == null) v.id,
    };
    if (unreadHeld.isEmpty && before.unread == 0) return const Succeeded();
    final DateTime now = DateTime.now().toUtc();
    final int round = _round;
    _markingAll = true;
    state = before.copyWith(
      views: <api.NotificationView>[
        for (final api.NotificationView v in before.views) v.readAt == null ? v.copyWith(readAt: now) : v,
      ],
      unread: 0,
    );
    final Outcome outcome = await _api.markAllRead();
    if (round != _round) return outcome;
    _markingAll = false;
    if (!ref.mounted || outcome is Succeeded) return outcome;
    state = state.copyWith(
      views: <api.NotificationView>[
        for (final api.NotificationView v in state.views) unreadHeld.contains(v.id) ? v.copyWith(readAt: null) : v,
      ],
      unread: before.unread,
    );
    return outcome;
  }

  api.NotificationView? _held(int id) {
    for (final api.NotificationView v in state.views) {
      if (v.id == id) return v;
    }
    return null;
  }

  void _put(int id, {required bool read}) {
    final DateTime now = DateTime.now().toUtc();
    state = state.copyWith(
      views: <api.NotificationView>[
        for (final api.NotificationView v in state.views)
          v.id == id ? v.copyWith(readAt: read ? now : null) : v,
      ],
    );
  }

  static bool _isClaim(api.NotificationView v) => v.kind == api.NotificationKind.bounty_claim;

  /// Fetches the student's own Looking For posts. They answer for every claim row in [rows] (or held): those came
  /// after their posts were made, and before this fetch.
  Future<void> _learnRequests(List<api.NotificationView> rows) => _learning ??= () async {
        final int round = _round;
        int through = state.requestsKnownThrough;
        for (final api.NotificationView v in <api.NotificationView>[...rows, ...state.views]) {
          if (v.id > through) through = v.id;
        }
        final Set<int>? mine = await _api.myRequestIds();
        if (ref.mounted && round == _round && mine != null) {
          state = state.copyWith(myRequests: mine, requestsKnownThrough: through);
        }
      }()
          .whenComplete(() => _learning = null);

  /// Shows [view] as the banner, as a new message does in the practice copy.
  void _announce(api.NotificationView view) {
    final String? me = ref.read(signedInStudentIdProvider);
    if (me == null) return;
    final AppNotification note = notificationFromServer(view, recipientId: me, role: state.roleOf(view));
    if (!ref.read(notificationSwitchProvider(note.kind))) return;
    // A message in the chat on screen is read there; it needs no card.
    final String? chat = note.conversationId;
    if (chat != null && ref.read(messagesStoreProvider.notifier).viewing == chat) return;
    ref.read(notificationBannerProvider.notifier).show(note);
  }
}

/// Goes up by one each time a notice about a SERVICE arrives that was not there at the last fetch (never for the first
/// page after signing in: that is old news). A service's owner asks the server about their own services again when it
/// moves, so staff's approval reaches Account without a reload (features/businesses/data/my_business_providers.dart).
/// This feature imports neither world, so a plain count is the whole message; and it depends on nothing, so listening
/// to it never starts the notices' own fetching.
class ServiceNoticeNews extends Notifier<int> {
  @override
  int build() => 0;

  void heard() => state += 1;
}

final NotifierProvider<ServiceNoticeNews, int> serviceNoticeNewsProvider =
    NotifierProvider<ServiceNoticeNews, int>(ServiceNoticeNews.new);

final NotifierProvider<ServerNotifications, ServerNotificationsState> serverNotificationsProvider =
    NotifierProvider<ServerNotifications, ServerNotificationsState>(ServerNotifications.new);
