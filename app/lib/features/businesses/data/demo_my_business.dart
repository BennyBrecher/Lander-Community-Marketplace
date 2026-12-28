// The DEMO build's business dashboard: the calls of [MyBusinessApi], answered from the demo build's own stores, so
// the dashboard always agrees with the rest of the app.
//
// Where each thing comes from:
//   - the services      the signed-in student's own, from the businesses store (businesses_providers.dart), in
//                       every status, an unlisted one included until its 30 days are over;
//   - chats             the student's copies of the conversations about each service (features/messages);
//   - bookmarks         the "bookmarked your service" notifications the student was sent (features/notifications):
//                       the demo keeps other students' bookmarks nowhere else;
//   - approvals         the "approved" and "not approved" notifications, the same way;
//   - the rating        each service's own, from the ratings the demo keeps (demo_service_ratings.dart); the
//                       student's own rating as a person is read where every screen reads it (ratings.dart);
//   - views             NOWHERE: the demo build records no views. Each service gets made-up daily views worked out
//                       from its id and the date, so they are the same on every run and a day keeps its number as
//                       the days go by. Only days on which the service was on the hub get any, and "in all" is
//                       every day since it was created.
//   - the history       (All time) the same views day by day since the service was created, and each bookmark and
//                       chat on the day it happened. Its last 14 days are the dashboard's own 14, and its totals
//                       the dashboard's "in all" figures, exactly.
// "Delete" goes through the same write as Account's and the form's (service_writes.dart), so every screen stays in
// step. The pretend connection (Settings → Demo controls) can stop every call, as it stops every write.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_network.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/util/seed.dart';
import '../../auth/data/account.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/session.dart';
import '../../messages/data/chat_message.dart';
import '../../messages/data/conversation.dart';
import '../../messages/data/messages_repository.dart';
import '../../notifications/data/app_notification.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../settings/data/notification_settings.dart';
import 'business.dart';
import 'businesses_providers.dart';
import 'demo_service_ratings.dart';
import 'my_business.dart';
import 'service_writes.dart';

/// What the demo says to someone who is not signed in, and to a college staff account (which runs no services).
const MyBusinessProblem demoSignedOut = MyBusinessProblem(
  MyBusinessProblemKind.signedOut,
  'Sign in to see your business dashboard.',
);
const MyBusinessProblem demoStaffRunNoServices = MyBusinessProblem(
  MyBusinessProblemKind.refused,
  'College staff accounts review LCM; they do not run services.',
);

/// What the demo says when the history of a service that is not the student's is asked for.
const MyBusinessProblem demoNoSuchService = MyBusinessProblem(
  MyBusinessProblemKind.refused,
  'No such service of yours.',
);

/// How far back a service with no creation date (a demo service that was "always" there) is taken to go.
const int demoViewsDaysWhenUndated = 60;

/// [at] as a date on the device's calendar, at midnight.
DateTime _dateOf(DateTime at) => DateTime(at.year, at.month, at.day);

/// The day [days] after [day], on the calendar (a day across a clock change is still one day).
DateTime _plusDays(DateTime day, int days) => DateTime(day.year, day.month, day.day + days);

/// The first day the demo counts the service [b]'s figures from: the day it was created, or [demoViewsDaysWhenUndated]
/// days before [today] for one with no date. Never after [today].
DateTime demoFirstDay(Business b, DateTime today) {
  final DateTime? created = b.createdAt;
  final DateTime first = created == null ? _plusDays(today, -demoViewsDaysWhenUndated) : _dateOf(created);
  return first.isAfter(today) ? today : first;
}

/// The made-up number of students who opened the service [b] on [day]: none on a day it was not on the Service Hub
/// (before it was created, after the day it was unlisted, or while it has never been approved), otherwise a small
/// number that depends only on the service's id and the date.
int demoViewsOn(Business b, DateTime day) {
  if (b.status == BusinessStatus.waiting || b.status == BusinessStatus.notApproved) return 0;
  final DateTime date = _dateOf(day);
  final DateTime? created = b.createdAt;
  if (created != null && date.isBefore(_dateOf(created))) return 0;
  final DateTime? unlisted = b.unlistedAt;
  if (unlisted != null && date.isAfter(_dateOf(unlisted))) return 0;
  // Days since 1970 by the calendar date, so the number does not depend on the time zone's clock changes.
  final int dayNumber =
      DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  final int usual = 3 + fnv1a32(b.id) % 5;
  final int today = fnv1a32('${b.id}@$dayNumber') % 5 - 1;
  return usual + today;
}

class DemoMyBusinessApi implements MyBusinessApi {
  DemoMyBusinessApi(this._ref);

  final Ref _ref;

  Failed? get _down => demoNetworkFailure(_ref.read(demoConnectionProvider));

  @override
  Future<MyBusinessAnswer> load() async {
    final Failed? down = _down;
    if (down != null) {
      return MyBusinessNotLoaded(MyBusinessProblem(MyBusinessProblemKind.failed, down.plainSentence));
    }
    final Account? me = _ref.read(currentAccountProvider);
    if (me == null) return const MyBusinessNotLoaded(demoSignedOut);
    if (me.role.usesDashboardOnly) return const MyBusinessNotLoaded(demoStaffRunNoServices);
    return MyBusinessLoaded(_read(me, _ref.read(demoClockProvider)()));
  }

  @override
  Future<MyBusinessProblem?> delist(String serviceId) async {
    return switch (await _ref.read(serviceWritesProvider).delist(serviceId)) {
      Succeeded() => null,
      NotAllowed(:final String reason) => MyBusinessProblem(MyBusinessProblemKind.refused, reason),
      Invalid(:final Map<String, String> problems) => MyBusinessProblem(
          MyBusinessProblemKind.refused,
          problems.values.first,
        ),
      final Failed failed => MyBusinessProblem(MyBusinessProblemKind.failed, failed.plainSentence),
    };
  }

  @override
  Future<MyBusinessHistoryAnswer> history({String? serviceId}) async {
    final Failed? down = _down;
    if (down != null) {
      return MyBusinessHistoryNotLoaded(MyBusinessProblem(MyBusinessProblemKind.failed, down.plainSentence));
    }
    final Account? me = _ref.read(currentAccountProvider);
    if (me == null) return const MyBusinessHistoryNotLoaded(demoSignedOut);
    if (me.role.usesDashboardOnly) return const MyBusinessHistoryNotLoaded(demoStaffRunNoServices);
    final DateTime now = _ref.read(demoClockProvider)();
    final _Mine mine = _gather(me, now);
    final List<Business> counted = <Business>[
      for (final Business b in mine.shown)
        if (serviceId == null || b.id == serviceId) b,
    ];
    if (serviceId != null && counted.isEmpty) return const MyBusinessHistoryNotLoaded(demoNoSuchService);
    if (counted.isEmpty) {
      return const MyBusinessHistoryLoaded(
        MyBusinessHistory(
          serviceId: null,
          countingSince: null,
          days: <MyServiceDay>[],
          views: 0,
          bookmarks: 0,
          chats: 0,
        ),
      );
    }

    // Each service's own days, then every one of them added together, date by date.
    final DateTime today = _dateOf(now);
    final List<List<MyServiceDay>> each = <List<MyServiceDay>>[
      for (final Business b in counted) _historyOf(b, mine, me: me, today: today),
    ];
    DateTime first = today;
    for (final List<MyServiceDay> days in each) {
      if (days.first.day.isBefore(first)) first = days.first.day;
    }
    final Map<DateTime, (int, int, int)> byDay = <DateTime, (int, int, int)>{};
    for (final List<MyServiceDay> days in each) {
      for (final MyServiceDay d in days) {
        final (int views, int bookmarks, int chats) = byDay[d.day] ?? (0, 0, 0);
        byDay[d.day] = (views + d.views, bookmarks + d.bookmarks, chats + d.chats);
      }
    }
    final List<MyServiceDay> days = <MyServiceDay>[
      for (DateTime day = first; !day.isAfter(today); day = _plusDays(day, 1))
        MyServiceDay(
          day: day,
          views: byDay[day]?.$1 ?? 0,
          bookmarks: byDay[day]?.$2 ?? 0,
          chats: byDay[day]?.$3 ?? 0,
        ),
    ];
    int sum(int Function(MyServiceDay d) of) => days.fold<int>(0, (int total, MyServiceDay d) => total + of(d));
    return MyBusinessHistoryLoaded(
      MyBusinessHistory(
        serviceId: serviceId,
        countingSince: first,
        days: List<MyServiceDay>.unmodifiable(days),
        views: sum((MyServiceDay d) => d.views),
        bookmarks: sum((MyServiceDay d) => d.bookmarks),
        chats: sum((MyServiceDay d) => d.chats),
      ),
    );
  }

  /// One service's days since it was created, oldest first. The last [myBusinessDays] of them are exactly the
  /// dashboard's own; each earlier day has the made-up views of that day and the bookmarks and chats that happened on
  /// it, so the sums are the dashboard's "in all" figures. (Anything counted in all but on no day, such as a
  /// bookmark dated before the service, is put on the first day, so the sums still agree.)
  List<MyServiceDay> _historyOf(Business b, _Mine mine, {required Account me, required DateTime today}) {
    final MyService s = _service(
      b,
      me: me,
      today: today,
      chats: mine.chatsAbout(b.id),
      notes: mine.notesAbout(b.id),
    );
    final List<MyServiceDay> window = s.days;
    final DateTime windowStart = window.first.day;
    // A young service starts on the day it was created, unless something was counted in the window before it.
    DateTime first = demoFirstDay(b, today);
    for (final MyServiceDay d in window) {
      if (d.day.isBefore(first) && d.views + d.bookmarks + d.chats > 0) {
        first = d.day;
        break;
      }
    }
    final List<AppNotification> bookmarks = <AppNotification>[
      for (final AppNotification n in mine.notesAbout(b.id)) if (n.kind == NotificationKind.bookmarks) n,
    ];
    final List<Conversation> chats = mine.chatsAbout(b.id);
    final List<MyServiceDay> days = <MyServiceDay>[
      for (DateTime day = first; day.isBefore(windowStart); day = _plusDays(day, 1))
        MyServiceDay(
          day: day,
          views: demoViewsOn(b, day),
          bookmarks: bookmarks.where((AppNotification n) => _dateOf(n.at) == day).length,
          chats: chats.where((Conversation c) => _dateOf(c.startedAt) == day).length,
        ),
      for (final MyServiceDay d in window)
        if (!d.day.isBefore(first)) d,
    ];
    int sum(int Function(MyServiceDay d) of) => days.fold<int>(0, (int total, MyServiceDay d) => total + of(d));
    final int views = s.viewsTotal - sum((MyServiceDay d) => d.views);
    final int marks = s.bookmarksTotal - sum((MyServiceDay d) => d.bookmarks);
    final int started = s.chatsTotal - sum((MyServiceDay d) => d.chats);
    if (views > 0 || marks > 0 || started > 0) {
      final MyServiceDay d = days.first;
      days[0] = MyServiceDay(
        day: d.day,
        views: d.views + (views > 0 ? views : 0),
        bookmarks: d.bookmarks + (marks > 0 ? marks : 0),
        chats: d.chats + (started > 0 ? started : 0),
      );
    }
    return days;
  }

  /// The student's own services and what the demo's stores hold about them.
  _Mine _gather(Account me, DateTime now) {
    // The student's own services, newest first (a demo service with no date goes last), gone ones left out.
    final List<Business> mine = _ref
        .read(allBusinessesProvider)
        .where((Business b) => b.ownerId == me.id && b.tenantId == me.tenantId && !b.isPurgedAt(now))
        .toList()
      ..sort((Business a, Business b) {
        final DateTime? x = a.createdAt;
        final DateTime? y = b.createdAt;
        if (x == null || y == null) return x == null ? (y == null ? 0 : 1) : -1;
        return y.compareTo(x);
      });
    final List<Business> shown = mine.take(myBusinessMostServices).toList();
    final Map<String, Business> byId = <String, Business>{for (final Business b in shown) b.id: b};
    final Map<String, Business> byRoute = <String, Business>{
      for (final Business b in shown) RoutePaths.service(b.id): b,
    };

    // The student's copies of the conversations about those services (one with no message yet is not a chat).
    final List<Conversation> chats = <Conversation>[
      for (final Conversation c in _ref.read(messagesStoreProvider))
        if (c.ownerId == me.id &&
            c.subject.kind == ChatSubjectKind.service &&
            byId.containsKey(c.subject.id) &&
            c.messages.isNotEmpty)
          c,
    ]..sort((Conversation a, Conversation b) => b.lastActivity.compareTo(a.lastActivity));

    // What the student was told about those services: bookmarks and reviews.
    final List<AppNotification> notes = <AppNotification>[
      for (final AppNotification n in _ref.read(notificationsStoreProvider))
        if (n.recipientId == me.id &&
            byRoute.containsKey(n.route) &&
            (n.kind == NotificationKind.bookmarks || n.kind == NotificationKind.approvals))
          n,
    ];
    return _Mine(shown: shown, byId: byId, byRoute: byRoute, chats: chats, notes: notes);
  }

  MyBusiness _read(Account me, DateTime now) {
    final _Mine mine = _gather(me, now);
    final List<Business> shown = mine.shown;
    final Map<String, Business> byId = mine.byId;
    final Map<String, Business> byRoute = mine.byRoute;
    final List<Conversation> chats = mine.chats;
    final List<AppNotification> notes = mine.notes;
    final DateTime today = _dateOf(now);

    final List<MyService> services = <MyService>[
      for (final Business b in shown)
        _service(b, me: me, today: today, chats: mine.chatsAbout(b.id), notes: mine.notesAbout(b.id)),
    ];

    final List<MyServiceEvent> events = <MyServiceEvent>[
      for (final AppNotification n in notes)
        MyServiceEvent(
          kind: n.kind == NotificationKind.bookmarks
              ? MyServiceEventKind.bookmark
              : (n.title == serviceApprovedTitle
                  ? MyServiceEventKind.approved
                  : (n.title == serviceNotApprovedTitle ? MyServiceEventKind.notApproved : MyServiceEventKind.reviewed)),
          serviceId: byRoute[n.route]!.id,
          serviceName: byRoute[n.route]!.name,
          at: n.at,
        ),
      // Every message another student wrote about one of the services is news too.
      for (final Conversation c in chats)
        for (final ChatMessage m in c.messages)
          if (m.senderId != me.id)
            MyServiceEvent(
              kind: MyServiceEventKind.message,
              serviceId: c.subject.id,
              serviceName: byId[c.subject.id]!.name,
              at: m.at,
            ),
    ]..sort((MyServiceEvent a, MyServiceEvent b) => b.at.compareTo(a.at));

    return MyBusiness(
      services: List<MyService>.unmodifiable(services),
      inbox: List<MyServiceChat>.unmodifiable(<MyServiceChat>[
        for (final Conversation c in chats.take(myBusinessMostChats))
          MyServiceChat(
            conversationId: c.id,
            serviceId: c.subject.id,
            serviceName: byId[c.subject.id]!.name,
            otherName: c.peerName,
            lastMessageAt: c.lastActivity,
            fromOther: c.latest!.senderId != me.id,
          ),
      ]),
      events: List<MyServiceEvent>.unmodifiable(events.take(myBusinessMostEvents)),
      rating: _ref.read(ratingSummaryProvider(me.id)),
      unlistedDays: serviceBookmarkWindow.inDays,
    );
  }

  MyService _service(
    Business b, {
    required Account me,
    required DateTime today,
    required List<Conversation> chats,
    required List<AppNotification> notes,
  }) {
    final List<DateTime> days = <DateTime>[
      for (int i = myBusinessDays - 1; i >= 0; i--) _plusDays(today, -i),
    ];
    final DateTime windowStart = days.first;
    final List<AppNotification> bookmarks = <AppNotification>[
      for (final AppNotification n in notes) if (n.kind == NotificationKind.bookmarks) n,
    ];
    // The newest review, if the student was told of one.
    DateTime? reviewedAt;
    for (final AppNotification n in notes) {
      if (n.kind == NotificationKind.approvals && (reviewedAt == null || n.at.isAfter(reviewedAt))) reviewedAt = n.at;
    }
    final List<MyServiceDay> history = <MyServiceDay>[
      for (final DateTime day in days)
        MyServiceDay(
          day: day,
          views: demoViewsOn(b, day),
          bookmarks: bookmarks.where((AppNotification n) => _dateOf(n.at) == day).length,
          chats: chats.where((Conversation c) => _dateOf(c.startedAt) == day).length,
        ),
    ];
    // Views in all: every day since it was created (or a fixed stretch for one with no date).
    final DateTime? created = b.createdAt;
    int viewsTotal = 0;
    for (DateTime day = demoFirstDay(b, today); !day.isAfter(today); day = _plusDays(day, 1)) {
      viewsTotal += demoViewsOn(b, day);
    }
    final DateTime? unlistedAt = b.unlistedAt;
    // Its own ratings that are shown (staff removed none of them), and the ones first given in the window.
    final List<DemoServiceRating> rated = <DemoServiceRating>[
      for (final DemoServiceRating r in _ref.read(demoServiceRatingsProvider))
        if (r.serviceId == b.id && !r.removed) r,
    ];
    return MyService(
      id: b.id,
      name: b.name,
      categoryName: b.category.label,
      status: b.status,
      reviewNote: b.reviewNote,
      createdAt: created,
      reviewedAt: b.status == BusinessStatus.waiting ? null : reviewedAt,
      unlistedAt: unlistedAt,
      deleteAfter: unlistedAt?.add(serviceBookmarkWindow),
      takenDownByStaff: b.status == BusinessStatus.unlisted && b.takenDownByStaff,
      priceNote: b.priceNote,
      hours: b.hours,
      area: b.area,
      viewsTotal: viewsTotal,
      views14: history.fold<int>(0, (int sum, MyServiceDay d) => sum + d.views),
      bookmarksTotal: bookmarks.length,
      bookmarks14: bookmarks.where((AppNotification n) => !n.at.isBefore(windowStart)).length,
      chatsTotal: chats.length,
      chats14: chats.where((Conversation c) => !c.startedAt.isBefore(windowStart)).length,
      awaitingReply: chats.where((Conversation c) => c.latest!.senderId != me.id).length,
      rating: RatingSummary.of(<int>[for (final DemoServiceRating r in rated) r.stars]),
      ratings14: rated.where((DemoServiceRating r) => !r.createdAt.isBefore(windowStart)).length,
      days: List<MyServiceDay>.unmodifiable(history),
    );
  }
}

/// The student's own services, as the dashboard lists them, and what the demo's stores hold about them.
class _Mine {
  const _Mine({
    required this.shown,
    required this.byId,
    required this.byRoute,
    required this.chats,
    required this.notes,
  });

  /// Newest first, at most [myBusinessMostServices].
  final List<Business> shown;
  final Map<String, Business> byId;
  final Map<String, Business> byRoute;

  /// The student's copies of the chats about them, newest first, and the bookmarks and reviews they were told of.
  final List<Conversation> chats;
  final List<AppNotification> notes;

  List<Conversation> chatsAbout(String id) => <Conversation>[
        for (final Conversation c in chats) if (c.subject.id == id) c,
      ];

  List<AppNotification> notesAbout(String id) => <AppNotification>[
        for (final AppNotification n in notes)
          if (n.route == RoutePaths.service(id)) n,
      ];
}
