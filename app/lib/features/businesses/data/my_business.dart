// What a student's BUSINESS DASHBOARD shows, as the app's own plain values, and the calls the dashboard makes.
//
// The dashboard is for a student who runs services (SRS 2.3 B, the "Entrepreneurial Student"; in the app a Business
// Owner once a service is approved). Everything on it is about THEIR OWN services: how many students opened each
// one, bookmarked it and wrote about it, which chats wait for an answer, what college staff decided, and when an
// unlisted service is deleted for good.
//
// Why the app has its own classes here, when Serverpod's generator already wrote one for each of these: every
// feature does the same (listings, chat, the staff dashboards). The screens and the demo stand-in then never touch
// generated code, and one file (serverpod_my_business.dart) is the only place that changes when the server's shapes
// do. Ids are text, as everywhere in the app ("42" stands for Serverpod's 42; the demo's own ids are words).
import 'package:flutter/foundation.dart';

import '../../auth/data/ratings.dart';
import 'business.dart';

/// How many days the dashboard's "recent" figures and its charts cover, today included.
const int myBusinessDays = 14;

/// The most services, chats and events one answer holds (the server's own limits).
const int myBusinessMostServices = 50;
const int myBusinessMostChats = 20;
const int myBusinessMostEvents = 20;

/// One day of one service: how many students opened its page, bookmarked it, and started a chat about it.
@immutable
class MyServiceDay {
  const MyServiceDay({required this.day, required this.views, required this.bookmarks, required this.chats});

  /// The day, as a date on the device's own calendar (its time of day means nothing).
  final DateTime day;
  final int views;
  final int bookmarks;
  final int chats;
}

/// One of the student's own services, with its figures.
@immutable
class MyService {
  const MyService({
    required this.id,
    required this.name,
    required this.categoryName,
    required this.status,
    required this.viewsTotal,
    required this.views14,
    required this.bookmarksTotal,
    required this.bookmarks14,
    required this.chatsTotal,
    required this.chats14,
    required this.awaitingReply,
    required this.days,
    this.rating,
    this.ratings14 = 0,
    this.reviewNote,
    this.createdAt,
    this.reviewedAt,
    this.unlistedAt,
    this.deleteAfter,
    this.takenDownByStaff = false,
    this.priceNote,
    this.hours,
    this.area,
    this.contactNote,
    this.categoryId,
  });

  final String id;
  final String name;
  final String categoryName;

  /// The server's id for its category (server build only; null in the practice copy, which files by kind).
  final String? categoryId;
  final BusinessStatus status;

  /// Why college staff turned it down; null unless they did.
  final String? reviewNote;

  /// When it was sent for review; null for a demo service that was "always" there.
  final DateTime? createdAt;

  /// When college staff approved it or turned it down; null while it waits (or when that is not known).
  final DateTime? reviewedAt;

  /// When it was taken off the Service Hub, and when it will be deleted for good. Both null unless it is unlisted.
  final DateTime? unlistedAt;
  final DateTime? deleteAfter;

  /// True when LCM staff unlisted it, not its owner; only ever true while it is unlisted.
  final bool takenDownByStaff;

  /// Its details as students see them. Null or empty when the owner left one out.
  final String? priceNote;
  final String? hours;
  final String? area;
  final String? contactNote;

  /// Students who opened its page (counted once per student per day), ever and in the last [myBusinessDays] days.
  final int viewsTotal;
  final int views14;

  /// Bookmarks it holds, and how many were made in the last [myBusinessDays] days.
  final int bookmarksTotal;
  final int bookmarks14;

  /// Chats about it, ever and started in the last [myBusinessDays] days.
  final int chatsTotal;
  final int chats14;

  /// Chats about it whose newest message is the other student's: the owner owes an answer.
  final int awaitingReply;

  /// Its own rating in all (null while nobody rated it), and how many of its ratings were first given in the last
  /// [myBusinessDays] days.
  final RatingSummary? rating;
  final int ratings14;

  /// The last [myBusinessDays] days, oldest first, today last.
  final List<MyServiceDay> days;

  /// Whole days until an unlisted service is deleted for good at [now], counting a part day as a day; 0 once the
  /// moment has passed, and null for a service that is not unlisted.
  int? daysLeft(DateTime now) {
    final DateTime? end = deleteAfter;
    if (end == null) return null;
    final Duration left = end.difference(now);
    if (left <= Duration.zero) return 0;
    return (left.inMinutes / Duration.minutesPerDay).ceil();
  }
}

/// One chat about one of the student's services, for the dashboard's inbox. It carries no message text.
@immutable
class MyServiceChat {
  const MyServiceChat({
    required this.conversationId,
    required this.serviceId,
    required this.serviceName,
    required this.otherName,
    required this.lastMessageAt,
    required this.fromOther,
  });

  final String conversationId;
  final String serviceId;
  final String serviceName;

  /// The student the owner is talking to, under the name the Chats tab shows them by.
  final String otherName;

  /// When the newest message was sent.
  final DateTime lastMessageAt;

  /// True when the newest message is the other student's, so the owner owes an answer.
  final bool fromOther;
}

/// What a notification about a service was about.
enum MyServiceEventKind {
  /// A student wrote about the service.
  message,

  /// A student bookmarked it.
  bookmark,

  /// College staff approved it.
  approved,

  /// College staff turned it down.
  notApproved,

  /// College staff reviewed it, and the answer does not say which way (the server's notification says only that it
  /// was reviewed).
  reviewed,

  /// Something the app has no words for yet.
  other,
}

/// One thing that happened to one of the student's services. It names no other student: the server sends none.
@immutable
class MyServiceEvent {
  const MyServiceEvent({required this.kind, required this.serviceId, required this.serviceName, required this.at});

  final MyServiceEventKind kind;
  final String serviceId;
  final String serviceName;
  final DateTime at;
}

/// Everything the dashboard shows.
@immutable
class MyBusiness {
  const MyBusiness({
    required this.services,
    required this.inbox,
    required this.events,
    required this.rating,
    required this.unlistedDays,
  });

  /// Newest first; empty when the student has no service.
  final List<MyService> services;

  /// The chats about the student's services with the newest messages, newest first.
  final List<MyServiceChat> inbox;

  /// The newest notifications about the student's services, newest first.
  final List<MyServiceEvent> events;

  /// The student's own rating as a person, or null while nobody has rated them. The dashboard does not show it: its
  /// Rating is about the services ([ratingOf]); a person's rating shows only where the person is shown.
  final RatingSummary? rating;

  /// How many days an unlisted service is kept before it is deleted for good.
  final int unlistedDays;

  int _sum(int Function(MyService s) of) => services.fold<int>(0, (int total, MyService s) => total + of(s));

  /// The figures of every service together.
  int get viewsTotal => _sum((MyService s) => s.viewsTotal);
  int get views14 => _sum((MyService s) => s.views14);
  int get bookmarksTotal => _sum((MyService s) => s.bookmarksTotal);
  int get bookmarks14 => _sum((MyService s) => s.bookmarks14);
  int get chatsTotal => _sum((MyService s) => s.chatsTotal);
  int get chats14 => _sum((MyService s) => s.chats14);
  int get awaitingReply => _sum((MyService s) => s.awaitingReply);

  /// The rating of the service [serviceId], or of every service together when it is null (or names no service):
  /// the average of all their ratings and how many there are, or null while none was rated.
  RatingSummary? ratingOf(String? serviceId) {
    final MyService? one = serviceId == null ? null : service(serviceId);
    if (one != null) return one.rating;
    double stars = 0;
    int count = 0;
    for (final MyService s in services) {
      final RatingSummary? r = s.rating;
      if (r == null) continue;
      stars += r.average * r.count;
      count += r.count;
    }
    return count == 0 ? null : RatingSummary(average: stars / count, count: count);
  }

  /// How many ratings of the service [serviceId] (or of every service, when it is null or names none) were first
  /// given in the last [myBusinessDays] days.
  int ratings14Of(String? serviceId) {
    final MyService? one = serviceId == null ? null : service(serviceId);
    if (one != null) return one.ratings14;
    return _sum((MyService s) => s.ratings14);
  }

  /// The service with [id], or null.
  MyService? service(String id) {
    for (final MyService s in services) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// The last [myBusinessDays] days of the service [serviceId], or of every service added together when it is null
  /// (or names no service). Oldest first.
  List<MyServiceDay> daysOf(String? serviceId) {
    final MyService? one = serviceId == null ? null : service(serviceId);
    if (one != null) return one.days;
    if (services.isEmpty) return const <MyServiceDay>[];
    final List<MyServiceDay> first = services.first.days;
    return <MyServiceDay>[
      for (int i = 0; i < first.length; i++)
        MyServiceDay(
          day: first[i].day,
          views: _sum((MyService s) => i < s.days.length ? s.days[i].views : 0),
          bookmarks: _sum((MyService s) => i < s.days.length ? s.days[i].bookmarks : 0),
          chats: _sum((MyService s) => i < s.days.length ? s.days[i].chats : 0),
        ),
    ];
  }
}

/// ALL TIME, day by day: one service's figures, or every service the dashboard lists added together, for every day
/// since counting started. Its totals are the sums of its days, and the same as the dashboard's "in all" figures.
@immutable
class MyBusinessHistory {
  const MyBusinessHistory({
    required this.serviceId,
    required this.countingSince,
    required this.days,
    required this.views,
    required this.bookmarks,
    required this.chats,
  });

  /// The service counted, or null for every service together.
  final String? serviceId;

  /// The day counting started (the day the service, or the oldest of them, was created), as a date on the device's
  /// calendar. Null when the student has no service.
  final DateTime? countingSince;

  /// One entry a day from [countingSince] to today, oldest first, zeros included.
  final List<MyServiceDay> days;

  /// The totals of [days].
  final int views;
  final int bookmarks;
  final int chats;

  /// True while nothing at all has been counted.
  bool get isEmpty => countingSince == null || days.isEmpty || views + bookmarks + chats == 0;
}

// ─── The answer to a call ─────────────────────────────────────────────────────────────────────────────────────────

/// Why a dashboard call did not do what was asked.
enum MyBusinessProblemKind {
  /// LCM said no, in a sentence of its own ("This service is already off the hub."). Trying again changes nothing.
  refused,

  /// Nobody is signed in any more.
  signedOut,

  /// It did not get through, or LCM could not finish it. Nothing changed; trying again may work.
  failed,
}

/// One refusal or failure, with the sentence to show AS IT IS (the server writes its sentences for people).
@immutable
class MyBusinessProblem {
  const MyBusinessProblem(this.kind, this.sentence);

  final MyBusinessProblemKind kind;
  final String sentence;

  /// True when asking again could work.
  bool get canRetry => kind == MyBusinessProblemKind.failed;

  @override
  bool operator ==(Object other) =>
      other is MyBusinessProblem && other.kind == kind && other.sentence == sentence;

  @override
  int get hashCode => Object.hash(kind, sentence);

  @override
  String toString() => 'MyBusinessProblem(${kind.name}, "$sentence")';
}

/// The answer to "load the dashboard": the dashboard, or why not. A "sealed" class has all its kinds listed here,
/// so a `switch` over one cannot forget the failure case.
sealed class MyBusinessAnswer {
  const MyBusinessAnswer();

  MyBusiness? get businessOrNull => switch (this) {
        MyBusinessLoaded(:final MyBusiness business) => business,
        MyBusinessNotLoaded() => null,
      };
}

final class MyBusinessLoaded extends MyBusinessAnswer {
  const MyBusinessLoaded(this.business);

  final MyBusiness business;
}

final class MyBusinessNotLoaded extends MyBusinessAnswer {
  const MyBusinessNotLoaded(this.problem);

  final MyBusinessProblem problem;
}

/// The answer to "read the history": the history, or why not.
sealed class MyBusinessHistoryAnswer {
  const MyBusinessHistoryAnswer();

  MyBusinessHistory? get historyOrNull => switch (this) {
        MyBusinessHistoryLoaded(:final MyBusinessHistory history) => history,
        MyBusinessHistoryNotLoaded() => null,
      };
}

final class MyBusinessHistoryLoaded extends MyBusinessHistoryAnswer {
  const MyBusinessHistoryLoaded(this.history);

  final MyBusinessHistory history;
}

final class MyBusinessHistoryNotLoaded extends MyBusinessHistoryAnswer {
  const MyBusinessHistoryNotLoaded(this.problem);

  final MyBusinessProblem problem;
}

/// The three calls the business dashboard makes. The demo build answers them from its own stores
/// (demo_my_business.dart); the server build asks Serverpod (serverpod_my_business.dart).
abstract interface class MyBusinessApi {
  /// Everything the signed-in student's services show their owner.
  Future<MyBusinessAnswer> load();

  /// The all-time figures, day by day, of the student's own service [serviceId], or of every service the dashboard
  /// lists added together when it is null. Asked for only when the charts are switched to All time.
  Future<MyBusinessHistoryAnswer> history({String? serviceId});

  /// Takes the student's own service [serviceId] off the Service Hub: it turns Unlisted, students who bookmarked
  /// it can still open it for [MyBusiness.unlistedDays] days, and then it is deleted for good. Null when it worked.
  /// There is no putting it back.
  Future<MyBusinessProblem?> delist(String serviceId);
}
