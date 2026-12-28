// The SERVER build's business dashboard service (features/businesses/data/serverpod_my_business.dart), against a
// stand-in for the generated client's Business endpoint: which answer becomes which sentence, the server's refusals
// shown as they are, and each shape; and (the last test but one) that /business opens the dashboard in this build and
// Account has its services section, the way in. The pages themselves are tested in connected_pages_test.dart.
// Run with the command in README.md.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/router/server_gate.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/my_business.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/my_business_words.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/businesses/data/serverpod_my_business.dart';
import 'package:lcm/features/businesses/presentation/business_dashboard_screen.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/pump_app.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

/// Stands where the network would be: the fake endpoint never reaches it, and says so if it ever did.
class _NoNetwork implements api.EndpointCaller {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('the fake Business endpoint tried to reach the network: ${invocation.memberName}');
}

/// Serverpod's Business endpoint, answering what a test tells it to and noting what it was asked.
class _FakeBusiness extends api.EndpointBusiness {
  _FakeBusiness() : super(_NoNetwork());

  FutureOr<api.MyBusinessResult> Function() onLoad = () => api.MyBusinessResult(outcome: _ok);
  FutureOr<api.ActionResult> Function(int serviceId) onDelist = (int _) => api.ActionResult(outcome: _ok);
  FutureOr<api.MyBusinessHistoryResult> Function(int? serviceId) onHistory =
      (int? _) => api.MyBusinessHistoryResult(outcome: _ok);
  int loads = 0;
  final List<int> delisted = <int>[];
  final List<int?> histories = <int?>[];

  @override
  Future<api.MyBusinessResult> getMyBusiness() async {
    loads += 1;
    return onLoad();
  }

  @override
  Future<api.MyBusinessHistoryResult> getMyBusinessHistory({int? serviceId}) async {
    histories.add(serviceId);
    return onHistory(serviceId);
  }

  @override
  Future<api.ActionResult> delistMyService(int serviceId) async {
    delisted.add(serviceId);
    return onDelist(serviceId);
  }
}

/// The dashboard's service, counting how often the app asked it for anything.
class _CountingApi implements MyBusinessApi {
  int loads = 0;

  @override
  Future<MyBusinessAnswer> load() async {
    loads += 1;
    return const MyBusinessNotLoaded(serverEmptyAnswer);
  }

  @override
  Future<MyBusinessHistoryAnswer> history({String? serviceId}) async {
    loads += 1;
    return const MyBusinessHistoryNotLoaded(serverEmptyAnswer);
  }

  @override
  Future<MyBusinessProblem?> delist(String serviceId) async => null;
}

final api.Outcome _ok = api.Outcome(code: api.OutcomeCode.success);

api.Outcome _refused(String reason) => api.Outcome(code: api.OutcomeCode.forbidden, reason: reason);

final DateTime _utcNoon = DateTime.utc(2026, 12, 2, 12);

/// Fourteen days ending on 2 December 2026, each at midnight UTC, as the server sends them.
List<api.MyServiceDay> _days({int views = 0, int bookmarks = 0, int chats = 0}) => <api.MyServiceDay>[
      for (int i = 13; i >= 0; i--)
        api.MyServiceDay(
          day: DateTime.utc(2026, 12, 2 - i),
          views: i == 0 ? views : 0,
          bookmarks: i == 0 ? bookmarks : 0,
          chats: i == 0 ? chats : 0,
        ),
    ];

api.MyServiceRow _row(
  int id,
  String name,
  api.ServiceStatus status, {
  String? reviewNote,
  DateTime? reviewedAt,
  DateTime? unlistedAt,
  DateTime? deleteAfter,
}) =>
    api.MyServiceRow(
      id: id,
      name: name,
      categoryId: 3,
      categoryName: 'Barber & grooming',
      status: status,
      reviewNote: reviewNote,
      createdAt: _utcNoon.subtract(const Duration(days: 40)),
      reviewedAt: reviewedAt,
      unlistedAt: unlistedAt,
      deleteAfter: deleteAfter,
      priceNote: r'$14 a cut',
      hours: 'Sun–Thu 7–10 pm',
      area: 'Dorm, 4th floor',
      contactNote: 'Message me here.',
      viewsTotal: 214,
      views14: 61,
      bookmarksTotal: 11,
      bookmarks14: 9,
      chatsTotal: 4,
      chats14: 3,
      awaitingReply: 2,
      days: _days(views: 7, bookmarks: 1, chats: 1),
    );

/// A dashboard with one service in each state, a chat each way round, and one event of every kind.
api.MyBusiness _business() {
  final DateTime approvedAt = _utcNoon.subtract(const Duration(days: 39));
  final DateTime turnedDownAt = _utcNoon.subtract(const Duration(days: 5));
  return api.MyBusiness(
    services: <api.MyServiceRow>[
      _row(41, 'Suit Pressing', api.ServiceStatus.pending_review),
      _row(
        40,
        'Haircuts at Your Door',
        api.ServiceStatus.rejected,
        reviewNote: 'You already have a service like this one.',
        reviewedAt: turnedDownAt,
      ),
      _row(7, 'Dorm Room Haircuts', api.ServiceStatus.available, reviewedAt: approvedAt),
      _row(
        5,
        'Coffee Runs',
        api.ServiceStatus.unlisted,
        reviewedAt: _utcNoon.subtract(const Duration(days: 69)),
        unlistedAt: _utcNoon.subtract(const Duration(days: 12)),
        deleteAfter: _utcNoon.add(const Duration(days: 18)),
      ),
    ],
    inbox: <api.MyServiceChat>[
      api.MyServiceChat(
        conversationId: 90,
        serviceId: 7,
        serviceName: 'Dorm Room Haircuts',
        otherUsername: 'eitan_r',
        lastMessageAt: _utcNoon.subtract(const Duration(hours: 3)),
        fromOther: true,
      ),
      api.MyServiceChat(
        conversationId: 88,
        serviceId: 7,
        serviceName: 'Dorm Room Haircuts',
        otherUsername: 'dov_b',
        lastMessageAt: _utcNoon.subtract(const Duration(days: 9)),
        fromOther: false,
      ),
    ],
    events: <api.MyServiceEvent>[
      api.MyServiceEvent(
        kind: api.NotificationKind.message,
        serviceId: 7,
        serviceName: 'Dorm Room Haircuts',
        at: _utcNoon.subtract(const Duration(hours: 3)),
      ),
      api.MyServiceEvent(
        kind: api.NotificationKind.bookmark,
        serviceId: 7,
        serviceName: 'Dorm Room Haircuts',
        at: _utcNoon.subtract(const Duration(hours: 5)),
      ),
      // Written in the same step as the turn-down: a few seconds after the service's own review time.
      api.MyServiceEvent(
        kind: api.NotificationKind.service_reviewed,
        serviceId: 40,
        serviceName: 'Haircuts at Your Door',
        at: turnedDownAt.add(const Duration(seconds: 2)),
      ),
      // An earlier review of the same service: what it decided is not known any more.
      api.MyServiceEvent(
        kind: api.NotificationKind.service_reviewed,
        serviceId: 40,
        serviceName: 'Haircuts at Your Door',
        at: turnedDownAt.subtract(const Duration(days: 3)),
      ),
      api.MyServiceEvent(
        kind: api.NotificationKind.service_reviewed,
        serviceId: 7,
        serviceName: 'Dorm Room Haircuts',
        at: approvedAt,
      ),
      // The unlisted service was approved once, but its status no longer says so.
      api.MyServiceEvent(
        kind: api.NotificationKind.service_reviewed,
        serviceId: 5,
        serviceName: 'Coffee Runs',
        at: _utcNoon.subtract(const Duration(days: 69)),
      ),
      // A kind the business dashboard has no words for.
      api.MyServiceEvent(
        kind: api.NotificationKind.outbid,
        serviceId: 7,
        serviceName: 'Dorm Room Haircuts',
        at: _utcNoon.subtract(const Duration(days: 80)),
      ),
    ],
    ratingAverage: 4.6,
    ratingCount: 5,
    unlistedDays: 30,
  );
}

Future<MyBusiness> _loaded(_FakeBusiness fake) async =>
    ((await ServerpodMyBusinessApi(fake).load()) as MyBusinessLoaded).business;

Future<MyBusinessProblem> _notLoaded(_FakeBusiness fake) async =>
    ((await ServerpodMyBusinessApi(fake).load()) as MyBusinessNotLoaded).problem;

void main() {
  /// The sentences the server refuses with (its Reasons, as the app receives them). Each is shown as it is.
  const List<String> refusals = <String>[
    'No such service of yours.',
    'This service is already off the hub.',
    'This account is closed.',
    'Finish setting up your profile to do this.',
    'You are browsing another college. Switch back to your own college to post or chat.',
  ];

  group('the dashboard', () {
    test('every service keeps its figures and details; ids become text and times the device\'s own', () async {
      final _FakeBusiness fake = _FakeBusiness()
        ..onLoad = () => api.MyBusinessResult(outcome: _ok, business: _business());
      final MyBusiness b = await _loaded(fake);
      expect(fake.loads, 1);
      expect(<String>[for (final MyService s in b.services) s.id], <String>['41', '40', '7', '5']);
      expect(<BusinessStatus>[for (final MyService s in b.services) s.status], <BusinessStatus>[
        BusinessStatus.waiting,
        BusinessStatus.notApproved,
        BusinessStatus.available,
        BusinessStatus.unlisted,
      ]);
      final MyService haircuts = b.service('7')!;
      expect(haircuts.name, 'Dorm Room Haircuts');
      expect(haircuts.categoryName, 'Barber & grooming');
      expect(<String?>[haircuts.priceNote, haircuts.hours, haircuts.area, haircuts.contactNote], <String>[
        r'$14 a cut',
        'Sun–Thu 7–10 pm',
        'Dorm, 4th floor',
        'Message me here.',
      ]);
      expect(
        <int>[haircuts.viewsTotal, haircuts.views14, haircuts.bookmarksTotal, haircuts.bookmarks14],
        <int>[214, 61, 11, 9],
      );
      expect(<int>[haircuts.chatsTotal, haircuts.chats14, haircuts.awaitingReply], <int>[4, 3, 2]);
      expect(haircuts.createdAt!.isUtc, isFalse);
      expect(haircuts.createdAt, _utcNoon.subtract(const Duration(days: 40)).toLocal());
      expect(haircuts.reviewedAt, _utcNoon.subtract(const Duration(days: 39)).toLocal());
      expect(b.service('40')!.reviewNote, 'You already have a service like this one.');
      expect(b.service('41')!.reviewedAt, isNull);
      // The unlisted one counts down to the moment the server named.
      final MyService coffee = b.service('5')!;
      expect(coffee.unlistedAt, _utcNoon.subtract(const Duration(days: 12)).toLocal());
      expect(coffee.deleteAfter, _utcNoon.add(const Duration(days: 18)).toLocal());
      expect(coffee.daysLeft(_utcNoon.toLocal()), 18);
      expect(daysLeftWords(coffee.daysLeft(_utcNoon.toLocal())!), '18 days left');
      expect(b.unlistedDays, 30);
      expect(b.rating!.words, '4.6 from 5 students');
      expect(b.awaitingReply, 8, reason: 'the four services together');
    });

    test('M5: it says who took a service off the hub: staff only when the server says so, and only while it is off',
        () async {
      final api.MyServiceRow coffee = _business().services.last;
      MyService read(api.MyServiceRow row) => serviceFromApi(row);
      expect(read(coffee).takenDownByStaff, isFalse, reason: 'an older server does not say');
      expect(read(coffee.copyWith(takenDownByStaff: false)).takenDownByStaff, isFalse);
      final MyService byStaff = read(coffee.copyWith(takenDownByStaff: true));
      expect(byStaff.takenDownByStaff, isTrue);
      expect(
        read(coffee.copyWith(takenDownByStaff: true, status: api.ServiceStatus.available)).takenDownByStaff,
        isFalse,
      );
      expect(
        statusMeansWords(byStaff, _utcNoon.toLocal()),
        'LCM staff took this service down. Students who bookmarked it can open it for 18 more days; then it is '
        'deleted for good.',
      );
      expect(
        statusMeansWords(byStaff, _utcNoon.add(const Duration(days: 18)).toLocal()),
        'LCM staff took this service down. It is deleted for good today.',
      );
      expect(statusMeansWords(read(coffee), _utcNoon.toLocal()), startsWith('Unlisted since 20 Nov 2026. Students'));
    });

    test('a day of a chart keeps the server\'s calendar date, wherever the device is', () async {
      final _FakeBusiness fake = _FakeBusiness()
        ..onLoad = () => api.MyBusinessResult(outcome: _ok, business: _business());
      final List<MyServiceDay> days = (await _loaded(fake)).service('7')!.days;
      expect(days, hasLength(14));
      expect(days.first.day, DateTime(2026, 11, 19));
      expect(days.last.day, DateTime(2026, 12, 2), reason: 'midnight UTC of 2 December is still 2 December');
      expect(<int>[days.last.views, days.last.bookmarks, days.last.chats], <int>[7, 1, 1]);
      expect(dayFromApi(api.MyServiceDay(day: DateTime.utc(2027, 1, 1), views: 1, bookmarks: 0, chats: 0)).day,
          DateTime(2027, 1, 1));
    });

    test('the inbox says who wrote last and carries no message text', () async {
      final _FakeBusiness fake = _FakeBusiness()
        ..onLoad = () => api.MyBusinessResult(outcome: _ok, business: _business());
      final MyBusiness b = await _loaded(fake);
      expect(<String>[for (final MyServiceChat c in b.inbox) c.conversationId], <String>['90', '88']);
      expect(<String>[for (final MyServiceChat c in b.inbox) c.otherName], <String>['eitan_r', 'dov_b']);
      expect(<bool>[for (final MyServiceChat c in b.inbox) c.fromOther], <bool>[true, false]);
      expect(b.inbox.first.serviceId, '7');
      expect(b.inbox.first.lastMessageAt, _utcNoon.subtract(const Duration(hours: 3)).toLocal());
      // Its last two words kept together, so the last never stands alone on a line.
      expect(
        needsOf(b, _utcNoon.toLocal()).first.words,
        'eitan_r is waiting for your reply about Dorm Room\u00A0Haircuts.',
      );
    });

    test('events: a review is Approved or Not approved only when the service itself says which', () async {
      final _FakeBusiness fake = _FakeBusiness()
        ..onLoad = () => api.MyBusinessResult(outcome: _ok, business: _business());
      final MyBusiness b = await _loaded(fake);
      expect(<MyServiceEventKind>[for (final MyServiceEvent e in b.events) e.kind], <MyServiceEventKind>[
        MyServiceEventKind.message,
        MyServiceEventKind.bookmark,
        MyServiceEventKind.notApproved,
        MyServiceEventKind.reviewed,
        MyServiceEventKind.approved,
        MyServiceEventKind.reviewed,
        MyServiceEventKind.other,
      ]);
      expect(<String>[for (final MyServiceEvent e in b.events) eventWords(e)], <String>[
        'New message about Dorm Room Haircuts',
        'Someone bookmarked Dorm Room Haircuts',
        'Not approved: Haircuts at Your Door',
        'College staff reviewed Haircuts at Your Door',
        'Approved: Dorm Room Haircuts',
        'College staff reviewed Coffee Runs',
        'News about Dorm Room Haircuts',
      ]);
      expect(b.events.first.serviceId, '7');
      expect(b.events.first.at.isUtc, isFalse);
      // A review of a service the answer does not hold is only "reviewed".
      final MyServiceEvent stray = eventFromApi(
        api.MyServiceEvent(
          kind: api.NotificationKind.service_reviewed,
          serviceId: 999,
          serviceName: 'Gone',
          at: _utcNoon,
        ),
        services: const <int, api.MyServiceRow>{},
      );
      expect(stray.kind, MyServiceEventKind.reviewed);
    });

    test('nobody rated them yet: no rating; no services: empty lists', () async {
      final _FakeBusiness fake = _FakeBusiness()
        ..onLoad = () => api.MyBusinessResult(
              outcome: _ok,
              business: api.MyBusiness(
                services: <api.MyServiceRow>[],
                inbox: <api.MyServiceChat>[],
                events: <api.MyServiceEvent>[],
                ratingCount: 0,
                unlistedDays: 45,
              ),
            );
      final MyBusiness b = await _loaded(fake);
      expect(b.services, isEmpty);
      expect(b.inbox, isEmpty);
      expect(b.events, isEmpty);
      expect(b.rating, isNull);
      expect(b.unlistedDays, 45);
      expect(myBusinessSummaryWords(b), '0 services. No chats waiting for your reply.');
    });
  });

  group('when the dashboard does not load', () {
    test('each of the server\'s refusals is shown as it is, and trying again is not offered', () async {
      for (final String sentence in refusals) {
        final _FakeBusiness fake = _FakeBusiness()..onLoad = () => api.MyBusinessResult(outcome: _refused(sentence));
        final MyBusinessProblem problem = await _notLoaded(fake);
        expect(problem.sentence, sentence);
        expect(problem.kind, MyBusinessProblemKind.refused, reason: sentence);
        expect(problem.canRetry, isFalse, reason: sentence);
      }
    });

    test('"Didn\'t go through." is the server\'s own sentence for a failure, and trying again is offered', () async {
      final _FakeBusiness fake = _FakeBusiness()
        ..onLoad = () => api.MyBusinessResult(
              outcome: api.Outcome(code: api.OutcomeCode.temporary_failure, reason: "Didn't go through."),
            );
      final MyBusinessProblem problem = await _notLoaded(fake);
      expect(problem.sentence, "Didn't go through.");
      expect(problem.kind, MyBusinessProblemKind.failed);
      expect(problem.canRetry, isTrue);
      // With no sentence from the server, the app's own.
      fake.onLoad = () => api.MyBusinessResult(outcome: api.Outcome(code: api.OutcomeCode.temporary_failure));
      expect((await _notLoaded(fake)).sentence, 'LCM did not answer. Try again in a moment.');
    });

    test('a sign-in the server no longer accepts says so; no connection says so', () async {
      final _FakeBusiness fake = _FakeBusiness()..onLoad = () => throw api.ServerpodClientUnauthorized();
      expect(await _notLoaded(fake), serverSignedOut);
      expect(serverSignedOut.kind, MyBusinessProblemKind.signedOut);
      expect(serverSignedOut.canRetry, isFalse);

      fake.onLoad = () => throw const api.ServerpodClientNetworkException('no route');
      final MyBusinessProblem down = await _notLoaded(fake);
      expect(down.kind, MyBusinessProblemKind.failed);
      expect(down.sentence, "LCM can't reach its server from this network. Try again.");
      // Something that is not LCM answered in its place: a network filter.
      fake.onLoad = () => throw const FormatException('<html>');
      expect((await _notLoaded(fake)).sentence, startsWith('This network appears to block LCM.'));
    });

    test('a success with nothing in it is not shown as an empty dashboard', () async {
      expect(await _notLoaded(_FakeBusiness()), serverEmptyAnswer);
      expect(serverEmptyAnswer.canRetry, isTrue);
    });
  });

  group('All time (the history)', () {
    /// Three days ending on 2 December 2026, each at midnight UTC, as the server sends them.
    api.MyBusinessHistory history({int? serviceId}) => api.MyBusinessHistory(
          serviceId: serviceId,
          countingSince: DateTime.utc(2026, 11, 30),
          days: <api.MyServiceDay>[
            api.MyServiceDay(day: DateTime.utc(2026, 11, 30), views: 4, bookmarks: 1, chats: 0),
            api.MyServiceDay(day: DateTime.utc(2026, 12, 1), views: 0, bookmarks: 0, chats: 0),
            api.MyServiceDay(day: DateTime.utc(2026, 12, 2), views: 7, bookmarks: 2, chats: 1),
          ],
          views: 11,
          bookmarks: 3,
          chats: 1,
        );

    Future<MyBusinessHistoryAnswer> ask(_FakeBusiness fake, [String? serviceId]) =>
        ServerpodMyBusinessApi(fake).history(serviceId: serviceId);

    test('one service: its number is sent, ids become text, and every day keeps the server\'s calendar date', () async {
      final _FakeBusiness fake = _FakeBusiness()
        ..onHistory = (int? id) => api.MyBusinessHistoryResult(outcome: _ok, history: history(serviceId: id));
      final MyBusinessHistory h = ((await ask(fake, '7')) as MyBusinessHistoryLoaded).history;
      expect(fake.histories, <int?>[7]);
      expect(h.serviceId, '7');
      expect(h.countingSince, DateTime(2026, 11, 30), reason: 'midnight UTC of 30 November is still 30 November');
      expect(<DateTime>[for (final MyServiceDay d in h.days) d.day], <DateTime>[
        DateTime(2026, 11, 30),
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 2),
      ]);
      expect(<int>[h.days.last.views, h.days.last.bookmarks, h.days.last.chats], <int>[7, 2, 1]);
      expect(<int>[h.views, h.bookmarks, h.chats], <int>[11, 3, 1]);
      expect(h.isEmpty, isFalse);
    });

    test('every service together asks with no number; a student with no service gets an empty history', () async {
      final _FakeBusiness fake = _FakeBusiness()
        ..onHistory = (int? id) => api.MyBusinessHistoryResult(outcome: _ok, history: history(serviceId: id));
      final MyBusinessHistory all = ((await ask(fake)) as MyBusinessHistoryLoaded).history;
      expect(fake.histories, <int?>[null]);
      expect(all.serviceId, isNull);
      fake.onHistory = (int? _) => api.MyBusinessHistoryResult(
            outcome: _ok,
            history: api.MyBusinessHistory(days: <api.MyServiceDay>[], views: 0, bookmarks: 0, chats: 0),
          );
      final MyBusinessHistory none = ((await ask(fake)) as MyBusinessHistoryLoaded).history;
      expect(none.countingSince, isNull);
      expect(none.days, isEmpty);
      expect(none.isEmpty, isTrue);
    });

    test('each refusal is shown as it is; an id that is not a number is refused without asking', () async {
      for (final String sentence in refusals) {
        final _FakeBusiness fake = _FakeBusiness()
          ..onHistory = (int? _) => api.MyBusinessHistoryResult(outcome: _refused(sentence));
        final MyBusinessProblem problem = ((await ask(fake, '7')) as MyBusinessHistoryNotLoaded).problem;
        expect(problem.sentence, sentence);
        expect(problem.kind, MyBusinessProblemKind.refused, reason: sentence);
        expect(problem.canRetry, isFalse, reason: sentence);
      }
      final _FakeBusiness fake = _FakeBusiness();
      expect(((await ask(fake, 'svc-1')) as MyBusinessHistoryNotLoaded).problem, serverNoSuchService);
      expect(fake.histories, isEmpty);
    });

    test('a failure keeps the server\'s sentence; signed out, no connection and an empty answer are told apart',
        () async {
      final _FakeBusiness fake = _FakeBusiness()
        ..onHistory = (int? _) => api.MyBusinessHistoryResult(
              outcome: api.Outcome(code: api.OutcomeCode.temporary_failure, reason: "Didn't go through."),
            );
      Future<MyBusinessProblem> problem() async => ((await ask(fake)) as MyBusinessHistoryNotLoaded).problem;
      expect(await problem(), const MyBusinessProblem(MyBusinessProblemKind.failed, "Didn't go through."));
      expect((await problem()).canRetry, isTrue);
      fake.onHistory = (int? _) => throw api.ServerpodClientUnauthorized();
      expect(await problem(), serverSignedOut);
      fake.onHistory = (int? _) => throw const api.ServerpodClientNetworkException('no route');
      expect((await problem()).sentence, "LCM can't reach its server from this network. Try again.");
      fake.onHistory = (int? _) => api.MyBusinessHistoryResult(outcome: _ok);
      expect(await problem(), serverEmptyAnswer);
    });
  });

  group('Delete', () {
    test('sends the service\'s number, and success is no problem at all', () async {
      final _FakeBusiness fake = _FakeBusiness();
      expect(await ServerpodMyBusinessApi(fake).delist('7'), isNull);
      expect(fake.delisted, <int>[7]);
    });

    test('each refusal is shown as it is', () async {
      for (final String sentence in refusals) {
        final _FakeBusiness fake = _FakeBusiness()..onDelist = (int _) => api.ActionResult(outcome: _refused(sentence));
        final MyBusinessProblem? problem = await ServerpodMyBusinessApi(fake).delist('7');
        expect(problem!.sentence, sentence);
        expect(problem.kind, MyBusinessProblemKind.refused, reason: sentence);
      }
    });

    test('a failure keeps the server\'s sentence; signed out and no connection are told apart', () async {
      final _FakeBusiness fake = _FakeBusiness()
        ..onDelist = (int _) => api.ActionResult(
              outcome: api.Outcome(code: api.OutcomeCode.temporary_failure, reason: "Didn't go through."),
            );
      final ServerpodMyBusinessApi service = ServerpodMyBusinessApi(fake);
      expect(await service.delist('7'), const MyBusinessProblem(MyBusinessProblemKind.failed, "Didn't go through."));
      fake.onDelist = (int _) => throw api.ServerpodClientUnauthorized();
      expect(await service.delist('7'), serverSignedOut);
      fake.onDelist = (int _) => throw TimeoutException('slow');
      expect((await service.delist('7'))!.sentence, "LCM can't reach its server from this network. Try again.");
    });

    test('an id that is not one of the server\'s numbers is refused without asking', () async {
      final _FakeBusiness fake = _FakeBusiness();
      expect(await ServerpodMyBusinessApi(fake).delist('svc-1'), serverNoSuchService);
      expect(serverNoSuchService.sentence, 'No such service of yours.');
      expect(fake.delisted, isEmpty);
    });
  });

  testOnPhone('services are connected: /business opens the dashboard, and Account has its services section',
      (WidgetTester tester) async {
    final _CountingApi counting = _CountingApi();
    await pumpApp(
      tester,
      overrides: <Override>[
        signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
        profileServiceProvider.overrideWithValue(FakeProfiles()),
        listingsApiProvider.overrideWithValue(FakeListings()),
        chatApiProvider.overrideWithValue(FakeChat()),
        mealsApiProvider.overrideWithValue(NoMeals()),
        notificationsApiProvider.overrideWithValue(NoNotifications()),
        servicesApiProvider.overrideWithValue(NoServices()),
        bookmarksApiProvider.overrideWithValue(NoBookmarks()),
        lookingForApiProvider.overrideWithValue(NoLookingFor()),
        // Account asks what dashboards this person may open: a plain student, so none.
        adminApiProvider.overrideWithValue(
          DemoAdminApi.as(const DemoCaller(role: AccountRole.student, id: '12', username: 'sara_k'), clock: () => noon),
        ),
        myBusinessApiProvider.overrideWithValue(counting),
      ],
    );
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
    expect(containerOf(tester).read(currentAccountProvider)!.displayName, 'Sara Klein');
    expect(isNotConnectedYet(RoutePaths.business), isFalse);

    // Account hands in the services section, so the dashboard's answer is asked for.
    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    expect(titlePill('Account'), findsOneWidget);
    expect(find.byKey(const Key('account-services'), skipOffstage: false), findsOneWidget);
    expect(counting.loads, greaterThan(0), reason: 'the section asks the server');

    // Typed as an address: the dashboard, not Home.
    containerOf(tester).read(appRouterProvider).go(RoutePaths.business);
    await tester.pumpAndSettle();
    expect(find.byType(BusinessDashboardScreen), findsOneWidget);
    expect(containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.uri.toString(),
        RoutePaths.business);
  });

  // Found in the browser runs of 2026-12-17: staff approved a service, its own page said it was on the Service Hub,
  // and the owner's Account still read "Waiting for review" until a full reload. The owner's list is asked for again
  // each time Account opens, and when a notice about a service arrives.
  testOnPhone('the owner\'s services are asked for again when Account opens and when a notice about a service arrives',
      (WidgetTester tester) async {
    final _CountingApi counting = _CountingApi();
    final _NoticesBox notices = _NoticesBox();
    await pumpApp(
      tester,
      overrides: <Override>[
        signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
        profileServiceProvider.overrideWithValue(FakeProfiles()),
        listingsApiProvider.overrideWithValue(FakeListings()),
        chatApiProvider.overrideWithValue(FakeChat()),
        mealsApiProvider.overrideWithValue(NoMeals()),
        notificationsApiProvider.overrideWithValue(notices),
        servicesApiProvider.overrideWithValue(NoServices()),
        bookmarksApiProvider.overrideWithValue(NoBookmarks()),
        lookingForApiProvider.overrideWithValue(NoLookingFor()),
        adminApiProvider.overrideWithValue(
          DemoAdminApi.as(const DemoCaller(role: AccountRole.student, id: '12', username: 'sara_k'), clock: () => noon),
        ),
        myBusinessApiProvider.overrideWithValue(counting),
      ],
    );
    final GoRouter router = containerOf(tester).read(appRouterProvider);
    router.go(RoutePaths.account);
    await tester.pumpAndSettle();
    final int first = counting.loads;
    expect(first, greaterThan(0));

    // Leaving Account and opening it again asks again.
    router.go(RoutePaths.home);
    await tester.pumpAndSettle();
    router.go(RoutePaths.account);
    await tester.pumpAndSettle();
    expect(counting.loads, greaterThan(first), reason: 'a new opening of Account asks the server');

    // A notice about a service comes in (staff reviewed it): asked again, with nobody reloading.
    final int beforeNotice = counting.loads;
    notices.views.add(
      api.NotificationView(
        id: 1,
        kind: api.NotificationKind.service_reviewed,
        subjectKind: api.NotificationSubjectKind.service,
        subjectId: 7,
        subjectTitle: 'Haircuts',
        createdAt: _utcNoon,
      ),
    );
    await containerOf(tester).read(serverNotificationsProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(counting.loads, greaterThan(beforeNotice), reason: 'the notice about a service asks again');

    // A notice about something else asks nothing.
    final int afterNotice = counting.loads;
    notices.views.add(
      api.NotificationView(
        id: 2,
        kind: api.NotificationKind.bookmark,
        subjectKind: api.NotificationSubjectKind.listing,
        subjectId: 40,
        subjectTitle: 'Desk lamp',
        createdAt: _utcNoon,
      ),
    );
    await containerOf(tester).read(serverNotificationsProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(counting.loads, afterNotice);
  });

  test('the server build\'s provider is the real service, on the app\'s one Serverpod client', () {
    final ProviderContainer container = ProviderContainer(
      overrides: [signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara))],
    );
    addTearDown(container.dispose);
    expect(container.read(myBusinessApiProvider), isA<ServerpodMyBusinessApi>());
  });
}

/// The server's notices, which a test adds to.
class _NoticesBox implements NotificationsApi {
  final List<api.NotificationView> views = <api.NotificationView>[];

  @override
  Future<NotificationsPage> page({String? cursor}) async =>
      NotificationsPage.page(List<api.NotificationView>.of(views.reversed));

  @override
  Future<Outcome> markRead(int id) async => const Succeeded();

  @override
  Future<Outcome> markAllRead() async => const Succeeded();

  @override
  Future<List<api.NotificationKind>?> kindsOff() async => const <api.NotificationKind>[];

  @override
  Future<Outcome> setSwitch(api.NotificationKind kind, {required bool on}) async => const Succeeded();
}
