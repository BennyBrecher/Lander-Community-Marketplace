// The real [MyBusinessApi]: the business dashboard's three calls through the generated Serverpod client
// (`client.business.getMyBusiness`, `getMyBusinessHistory` and `delistMyService`), and the translation between
// Serverpod's shapes and the app's own (my_business.dart). Server build only.
//
// Its answer is also where the server build's "My services" on Account and "am I a Business Owner" come from
// (businesses_providers.dart, myServicesProvider). Tested with a fake client in test_server/my_business_test.dart.
//
// Two kinds of translation live here, each as a plain function so a test can check it without a server:
// - ANSWERS. Every call comes back with an `outcome` and a sentence. A refusal's sentence is the server's own and is
//   shown as it is ("This service is already off the hub."). A request that never got an answer becomes a problem
//   too, by what went wrong on the way; a sign-in the server no longer accepts says so.
// - SHAPES. Ids become text ("42"), times become the device's own time zone, a chart's day becomes a calendar date,
//   and Serverpod's status and notification words become the app's.
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_outcome.dart';
import '../../../core/demo/outcome.dart';
import '../../auth/data/ratings.dart';
import 'business.dart';
import 'my_business.dart';

/// What the app says when the server no longer accepts the sign-in.
const MyBusinessProblem serverSignedOut = MyBusinessProblem(
  MyBusinessProblemKind.signedOut,
  'You are signed out. Sign in again to see your business dashboard.',
);

/// What the app says when the server answered "success" with nothing in it: an answer the page cannot use.
const MyBusinessProblem serverEmptyAnswer = MyBusinessProblem(
  MyBusinessProblemKind.failed,
  'LCM answered with nothing. Try again.',
);

/// What the app says for an id that is not one of Serverpod's numbers. It cannot be a real service.
const MyBusinessProblem serverNoSuchService = MyBusinessProblem(
  MyBusinessProblemKind.refused,
  'No such service of yours.',
);

/// How close a "your service was reviewed" notification must be to the service's own review time to count as THAT
/// review. The server writes both in one step, so they are moments apart.
const Duration reviewMatchWindow = Duration(minutes: 2);

/// The dashboard's problem for Serverpod's [answer], or null when it says success.
MyBusinessProblem? businessProblemFromOutcome(api.Outcome answer) {
  final String said = (answer.reason ?? '').trim();
  return switch (outcomeFrom(answer)) {
    Succeeded() => null,
    Invalid(:final Map<String, String> problems) => MyBusinessProblem(
        MyBusinessProblemKind.refused,
        problems.values.first,
      ),
    NotAllowed(:final String reason) => MyBusinessProblem(MyBusinessProblemKind.refused, reason),
    // The server's own words when it gave any ("Didn't go through."); they say more than a guess would.
    final Failed failed => MyBusinessProblem(
        MyBusinessProblemKind.failed,
        said.isEmpty ? failed.plainSentence : said,
      ),
  };
}

/// The dashboard's problem for a request that threw instead of answering.
MyBusinessProblem businessProblemFromError(Object error) => error is api.ServerpodClientUnauthorized
    ? serverSignedOut
    : MyBusinessProblem(MyBusinessProblemKind.failed, failureFromError(error).plainSentence);

BusinessStatus statusFromApi(api.ServiceStatus status) => switch (status) {
      api.ServiceStatus.pending_review => BusinessStatus.waiting,
      api.ServiceStatus.available => BusinessStatus.available,
      api.ServiceStatus.rejected => BusinessStatus.notApproved,
      api.ServiceStatus.unlisted => BusinessStatus.unlisted,
    };

/// One day of a chart. The server sends midnight UTC of the day it means; the app keeps the same calendar date
/// (turning it into the device's time zone first would move it to the day before, west of Greenwich).
MyServiceDay dayFromApi(api.MyServiceDay d) {
  final DateTime utc = d.day.toUtc();
  return MyServiceDay(
    day: DateTime(utc.year, utc.month, utc.day),
    views: d.views,
    bookmarks: d.bookmarks,
    chats: d.chats,
  );
}

MyService serviceFromApi(api.MyServiceRow s) => MyService(
      id: '${s.id}',
      name: s.name,
      categoryName: s.categoryName,
      categoryId: '${s.categoryId}',
      status: statusFromApi(s.status),
      reviewNote: s.reviewNote,
      createdAt: s.createdAt.toLocal(),
      reviewedAt: s.reviewedAt?.toLocal(),
      unlistedAt: s.unlistedAt?.toLocal(),
      deleteAfter: s.deleteAfter?.toLocal(),
      // An older server does not say.
      takenDownByStaff: s.status == api.ServiceStatus.unlisted && (s.takenDownByStaff ?? false),
      priceNote: s.priceNote,
      hours: s.hours,
      area: s.area,
      contactNote: s.contactNote,
      viewsTotal: s.viewsTotal,
      views14: s.views14,
      bookmarksTotal: s.bookmarksTotal,
      bookmarks14: s.bookmarks14,
      chatsTotal: s.chatsTotal,
      chats14: s.chats14,
      awaitingReply: s.awaitingReply,
      rating: RatingSummary.fromAverage(s.ratingAverage, s.ratingCount),
      ratings14: s.ratings14,
      days: <MyServiceDay>[for (final api.MyServiceDay d in s.days) dayFromApi(d)],
    );

MyServiceChat chatFromApi(api.MyServiceChat c) => MyServiceChat(
      conversationId: '${c.conversationId}',
      serviceId: '${c.serviceId}',
      serviceName: c.serviceName,
      otherName: c.otherUsername,
      lastMessageAt: c.lastMessageAt.toLocal(),
      fromOther: c.fromOther,
    );

/// One notification about a service. The server's "service reviewed" does not say which way the review went, so
/// the app reads it off the service itself when it can: the notification that was written with the service's
/// newest review (their times moments apart, see [reviewMatchWindow]) is an approval if the service is Available now
/// and a turn-down if it is Not approved. Any other review (an older one, or one whose service has since been
/// unlisted) is only "reviewed".
MyServiceEvent eventFromApi(api.MyServiceEvent e, {required Map<int, api.MyServiceRow> services}) {
  MyServiceEventKind reviewKind() {
    final api.MyServiceRow? service = services[e.serviceId];
    final DateTime? reviewedAt = service?.reviewedAt;
    if (service == null || reviewedAt == null) return MyServiceEventKind.reviewed;
    if (e.at.difference(reviewedAt).abs() > reviewMatchWindow) return MyServiceEventKind.reviewed;
    return switch (service.status) {
      api.ServiceStatus.available => MyServiceEventKind.approved,
      api.ServiceStatus.rejected => MyServiceEventKind.notApproved,
      api.ServiceStatus.pending_review || api.ServiceStatus.unlisted => MyServiceEventKind.reviewed,
    };
  }

  return MyServiceEvent(
    kind: switch (e.kind) {
      api.NotificationKind.message => MyServiceEventKind.message,
      api.NotificationKind.bookmark => MyServiceEventKind.bookmark,
      api.NotificationKind.service_reviewed => reviewKind(),
      _ => MyServiceEventKind.other,
    },
    serviceId: '${e.serviceId}',
    serviceName: e.serviceName,
    at: e.at.toLocal(),
  );
}

MyBusiness businessFromApi(api.MyBusiness b) {
  final Map<int, api.MyServiceRow> byId = <int, api.MyServiceRow>{
    for (final api.MyServiceRow s in b.services) s.id: s,
  };
  return MyBusiness(
    services: <MyService>[for (final api.MyServiceRow s in b.services) serviceFromApi(s)],
    inbox: <MyServiceChat>[for (final api.MyServiceChat c in b.inbox) chatFromApi(c)],
    events: <MyServiceEvent>[for (final api.MyServiceEvent e in b.events) eventFromApi(e, services: byId)],
    rating: RatingSummary.fromAverage(b.ratingAverage, b.ratingCount),
    unlistedDays: b.unlistedDays,
  );
}

/// The all-time history. Its first day is a calendar date, like a chart's days ([dayFromApi]).
MyBusinessHistory historyFromApi(api.MyBusinessHistory h) {
  final DateTime? since = h.countingSince?.toUtc();
  final int? serviceId = h.serviceId;
  return MyBusinessHistory(
    serviceId: serviceId == null ? null : '$serviceId',
    countingSince: since == null ? null : DateTime(since.year, since.month, since.day),
    days: <MyServiceDay>[for (final api.MyServiceDay d in h.days) dayFromApi(d)],
    views: h.views,
    bookmarks: h.bookmarks,
    chats: h.chats,
  );
}

class ServerpodMyBusinessApi implements MyBusinessApi {
  /// [_business] is the generated client's Business endpoint (`client.business`): the only part of the client this
  /// needs, which also lets a test stand in for it.
  const ServerpodMyBusinessApi(this._business);

  final api.EndpointBusiness _business;

  @override
  Future<MyBusinessAnswer> load() async {
    final api.MyBusinessResult result;
    try {
      result = await _business.getMyBusiness();
    } on Object catch (error) {
      return MyBusinessNotLoaded(businessProblemFromError(error));
    }
    final MyBusinessProblem? problem = businessProblemFromOutcome(result.outcome);
    if (problem != null) return MyBusinessNotLoaded(problem);
    final api.MyBusiness? business = result.business;
    return business == null
        ? const MyBusinessNotLoaded(serverEmptyAnswer)
        : MyBusinessLoaded(businessFromApi(business));
  }

  @override
  Future<MyBusinessHistoryAnswer> history({String? serviceId}) async {
    final int? id = serviceId == null ? null : int.tryParse(serviceId);
    if (serviceId != null && id == null) return const MyBusinessHistoryNotLoaded(serverNoSuchService);
    final api.MyBusinessHistoryResult result;
    try {
      result = await _business.getMyBusinessHistory(serviceId: id);
    } on Object catch (error) {
      return MyBusinessHistoryNotLoaded(businessProblemFromError(error));
    }
    final MyBusinessProblem? problem = businessProblemFromOutcome(result.outcome);
    if (problem != null) return MyBusinessHistoryNotLoaded(problem);
    final api.MyBusinessHistory? history = result.history;
    return history == null
        ? const MyBusinessHistoryNotLoaded(serverEmptyAnswer)
        : MyBusinessHistoryLoaded(historyFromApi(history));
  }

  @override
  Future<MyBusinessProblem?> delist(String serviceId) async {
    final int? id = int.tryParse(serviceId);
    if (id == null) return serverNoSuchService;
    try {
      return businessProblemFromOutcome((await _business.delistMyService(id)).outcome);
    } on Object catch (error) {
      return businessProblemFromError(error);
    }
  }
}
