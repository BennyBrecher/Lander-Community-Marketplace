// The DEMO build's business dashboard data (features/businesses/data/demo_my_business.dart and its providers): what
// the demo business owner's dashboard holds, where each figure comes from, the words the page uses, and "Delete"
// keeping every screen in step. No screen is built here: these are the answers the two layouts draw.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/notifications/data/rating_notifications.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_all_time.dart';
import 'package:lcm/features/auth/data/demo_accounts.dart';
import 'package:lcm/features/auth/data/demo_sales.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/demo_my_business.dart';
import 'package:lcm/features/businesses/data/demo_owner_businesses.dart';
import 'package:lcm/features/businesses/data/my_business.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/my_business_words.dart';
import 'package:lcm/features/businesses/data/service_draft.dart';
import 'package:lcm/features/businesses/data/service_writes.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/demo_conversations.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/demo_notifications.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';

import '../../support/test_container.dart';

Future<ProviderContainer> _as(String? accountId) =>
    makeContainer(stored: <String, Object>{sessionKey: ?accountId});

Future<MyBusiness> _load(ProviderContainer c) async =>
    ((await c.read(myBusinessApiProvider).load()) as MyBusinessLoaded).business;

/// Days as plain values that compare by what they hold.
List<(DateTime, int, int, int)> _values(List<MyServiceDay> days) => <(DateTime, int, int, int)>[
      for (final MyServiceDay d in days) (d.day, d.views, d.bookmarks, d.chats),
    ];

Future<MyBusinessProblem> _refusal(ProviderContainer c) async =>
    ((await c.read(myBusinessApiProvider).load()) as MyBusinessNotLoaded).problem;

void main() {
  group('the practice sign-in and its made-up data', () {
    test('"Try the demo" offers the business owner after the student and before the staff', () {
      expect(<String>[for (final DemoSignIn s in demoSignIns) s.accountId], <String>[
        demoStudentId,
        demoOwnerId,
        demoStaffId,
        demoDeveloperId,
      ]);
      final DemoSignIn owner = demoSignIns[1];
      expect(owner.title, 'Business owner');
      expect(owner.detail, 'A Lander student who runs services: sees the business dashboard.');
      // Someone can sign in as him: he is a demo person, and not one of the simulated students.
      expect(demoPersonById(demoOwnerId), demoOwner);
      expect(isSimulatedPerson(demoOwnerId), isFalse);
      expect(demoOwner.email, endsWith('.test'), reason: 'an address that can never be a real inbox');
    });

    test('the made-up chats and notifications name his services exactly as the services file does', () {
      final Map<String, Business> services = <String, Business>{
        for (final Business b in demoOwnerBusinesses(testNow)) b.id: b,
      };
      final List<Conversation> chats = demoConversations(testNow);
      expect(chats, isNotEmpty);
      for (final Conversation c in chats) {
        final Business? about = services[c.subject.id];
        expect(about, isNotNull, reason: '${c.id} is about no service of his');
        expect(c.ownerId, demoOwnerId, reason: c.id);
        expect(c.subject.kind, ChatSubjectKind.service, reason: c.id);
        expect(c.subject.title, about!.name, reason: c.id);
        expect(c.subject.route, RoutePaths.service(about.id), reason: c.id);
        expect(isSimulatedPerson(c.peerId), isTrue, reason: '${c.id}: the other student answers by themselves');
        expect(c.peerName, demoPersonById(c.peerId)!.displayName, reason: c.id);
        expect(c.messages, isNotEmpty, reason: c.id);
        expect(c.messages.every((m) => m.at.isBefore(testNow)), isTrue, reason: c.id);
      }
      expect(chats.map((Conversation c) => c.id).toSet(), hasLength(chats.length));

      final List<AppNotification> notes = demoNotifications(testNow);
      expect(notes, isNotEmpty);
      for (final AppNotification n in notes) {
        expect(n.recipientId, demoOwnerId, reason: n.id);
        final Business about = services.values.singleWhere((Business b) => RoutePaths.service(b.id) == n.route);
        expect(n.body, contains(about.name), reason: n.id);
        expect(n.at.isBefore(testNow), isTrue, reason: n.id);
      }
      expect(notes.map((AppNotification n) => n.id).toSet(), hasLength(notes.length));
      // Oldest first, as the store keeps them (the bell reads it backwards).
      for (int i = 1; i < notes.length; i++) {
        expect(notes[i].at.isBefore(notes[i - 1].at), isFalse, reason: notes[i].id);
      }
      // One student bookmarks one service once.
      final Iterable<AppNotification> bookmarks = notes.where((n) => n.kind == NotificationKind.bookmarks);
      expect(bookmarks.map((n) => '${n.actorId} ${n.route}').toSet(), hasLength(bookmarks.length));
      // The turn-down says the reason the service itself carries.
      final Business turnedDown = services.values.singleWhere((b) => b.status == BusinessStatus.notApproved);
      expect(
        notes.singleWhere((n) => n.title == serviceNotApprovedTitle).body,
        '${turnedDown.name}: ${turnedDown.reviewNote}',
      );
    });

    test('the demo student starts with only his practice sale chats and no new notification; he was told his rating '
        'was removed', () async {
      final ProviderContainer c = await _as(demoStudentId);
      // His chats about the listings of the practice sales (features/auth/data/demo_sales.dart), and nothing else.
      expect(
        c.read(chatArchiveProvider).all.map((Conversation k) => k.id).toSet(),
        <String>{
          demoBoughtChatId,
          demoRatedSaleChatId,
          ...demoShelfChatIds,
          demoShelfRequestChatId,
          demoRequestBuyChatId,
        },
      );
      expect(c.read(chatsTabCountProvider), 0);
      // His notifications: staff removed his rating of Late Night Deli Run, and why; and the asks to rate the two
      // sellers who named him as a buyer (one met through his own Looking For request). All read already.
      expect(c.read(myNotificationsProvider).map((n) => n.title).toSet(), <String>{
        ratingRemovedTitle,
        saleAskTitle('Chaim Weinberg', demoBoughtListingTitle),
        saleAskTitle('Eitan Roth', demoRequestBuyListingTitle),
      });
      expect(c.read(unreadNotificationCountProvider), 0);
    });

    test('his Chat Archives hold the five chats about his services and the one he wrote as a customer, two of them '
        'unread; his bell one new bookmark and the ask to rate Fade Street', () async {
      final ProviderContainer c = await _as(demoOwnerId);
      expect(c.read(chatArchiveProvider).all.map((Conversation k) => k.id), <String>[
        'chat-demo-4',
        'chat-demo-3',
        'chat-demo-6',
        'chat-demo-2',
        'chat-demo-1',
        'chat-demo-5',
      ]);
      expect(c.read(chatsTabCountProvider), 2);
      expect(c.read(unreadNotificationCountProvider), 2);
      expect(c.read(myNotificationsProvider).first.title, 'Eitan Roth bookmarked your service');
      expect(c.read(myNotificationsProvider).where((n) => !n.read).map((n) => n.title), <String>[
        'Eitan Roth bookmarked your service',
        'How was Fade Street?',
      ]);
    });
  });

  group('what the dashboard holds', () {
    test('his four services, newest first, one in each state, with their details as students see them', () async {
      final MyBusiness b = await _load(await _as(demoOwnerId));
      expect(<String>[for (final MyService s in b.services) s.id], <String>['p03', 'p02', 'p01', 'p04']);
      expect(<BusinessStatus>[for (final MyService s in b.services) s.status], <BusinessStatus>[
        BusinessStatus.waiting,
        BusinessStatus.notApproved,
        BusinessStatus.available,
        BusinessStatus.unlisted,
      ]);
      final MyService haircuts = b.service('p01')!;
      expect(haircuts.name, 'Dorm Room Haircuts');
      expect(haircuts.categoryName, 'Barbers');
      expect(haircuts.priceNote, r'$14 a cut, $5 beard line-up');
      expect(haircuts.hours, 'Sun–Thu 7–10 pm');
      expect(haircuts.area, 'Dorm, 4th floor');
      expect(haircuts.contactNote, isNull, reason: 'the demo keeps no contact note');
      expect(haircuts.createdAt, testNow.subtract(const Duration(days: 40)));
      expect(haircuts.reviewedAt, testNow.subtract(const Duration(days: 39)), reason: 'when he was told');
      expect(b.service('p02')!.reviewNote, 'You already have a service like this one.');
      expect(b.service('p03')!.reviewedAt, isNull);
      // The unlisted one: since when, until when, and how many days are left.
      final MyService coffee = b.service('p04')!;
      expect(coffee.unlistedAt, testNow.subtract(const Duration(days: 12)));
      expect(coffee.deleteAfter, testNow.add(const Duration(days: 18)));
      expect(coffee.daysLeft(testNow), 18);
      expect(haircuts.daysLeft(testNow), isNull);
      expect(b.unlistedDays, 30);
      expect(b.rating!.words, '4.6 from 5 students');
    });

    test('chats and bookmarks are counted from the stores the rest of the app reads', () async {
      final MyBusiness b = await _load(await _as(demoOwnerId));
      final MyService haircuts = b.service('p01')!;
      expect(haircuts.chatsTotal, 4);
      expect(haircuts.chats14, 4);
      expect(haircuts.awaitingReply, 2);
      expect(haircuts.bookmarksTotal, 11);
      expect(haircuts.bookmarks14, 9);
      final MyService coffee = b.service('p04')!;
      expect(coffee.chatsTotal, 1);
      expect(coffee.chats14, 0, reason: 'its one chat began twenty days ago');
      expect(coffee.awaitingReply, 0);
      expect(coffee.bookmarksTotal, 2);
      expect(coffee.bookmarks14, 0);
      for (final String id in <String>['p02', 'p03']) {
        final MyService s = b.service(id)!;
        expect(<int>[s.viewsTotal, s.views14, s.bookmarksTotal, s.chatsTotal, s.awaitingReply], everyElement(0),
            reason: '$id was never on the hub');
      }
      // The totals the Overview's tiles show.
      expect(b.chats14, 4);
      expect(b.awaitingReply, 2);
      expect(b.bookmarksTotal, 13);
      expect(b.bookmarks14, 9);
      expect(b.views14, haircuts.views14 + coffee.views14);
    });

    test('fourteen days, oldest first and today last, whose figures add up to the fourteen-day totals', () async {
      final MyBusiness b = await _load(await _as(demoOwnerId));
      for (final MyService s in b.services) {
        expect(s.days, hasLength(myBusinessDays), reason: s.id);
        expect(s.days.first.day, DateTime(2026, 9, 16), reason: s.id);
        expect(s.days.last.day, DateTime(2026, 9, 29), reason: s.id);
        expect(s.days.fold<int>(0, (int sum, MyServiceDay d) => sum + d.views), s.views14, reason: s.id);
        expect(s.days.fold<int>(0, (int sum, MyServiceDay d) => sum + d.bookmarks), s.bookmarks14, reason: s.id);
        expect(s.days.fold<int>(0, (int sum, MyServiceDay d) => sum + d.chats), s.chats14, reason: s.id);
        expect(s.viewsTotal, greaterThanOrEqualTo(s.views14), reason: s.id);
      }
      // Every service together, and one alone.
      final List<MyServiceDay> all = b.daysOf(null);
      expect(all, hasLength(myBusinessDays));
      expect(all.fold<int>(0, (int sum, MyServiceDay d) => sum + d.views), b.views14);
      expect(all.fold<int>(0, (int sum, MyServiceDay d) => sum + d.bookmarks), b.bookmarks14);
      expect(all.fold<int>(0, (int sum, MyServiceDay d) => sum + d.chats), b.chats14);
      expect(b.daysOf('p01'), same(b.service('p01')!.days));
      expect(b.daysOf('no-such-service'), hasLength(myBusinessDays), reason: 'an unknown id means all of them');
    });

    test('views are made up from the id and the date: the same every run, and only for days on the hub', () async {
      final List<Business> services = demoOwnerBusinesses(testNow);
      final Business haircuts = services.singleWhere((Business b) => b.id == 'p01');
      final Business coffee = services.singleWhere((Business b) => b.id == 'p04');
      final DateTime day = DateTime(2026, 9, 20);
      expect(demoViewsOn(haircuts, day), demoViewsOn(haircuts, day.add(const Duration(hours: 13))));
      expect(demoViewsOn(haircuts, day), inInclusiveRange(2, 10));
      // A believable history: not one flat number.
      final Set<int> fortnight = <int>{
        for (int i = 0; i < myBusinessDays; i++) demoViewsOn(haircuts, DateTime(2026, 9, 16 + i)),
      };
      expect(fortnight.length, greaterThan(2));
      // None before it was created, and none after the day it was unlisted (17 September).
      expect(demoViewsOn(haircuts, testNow.subtract(const Duration(days: 41))), 0);
      expect(demoViewsOn(coffee, DateTime(2026, 9, 17)), greaterThan(0));
      expect(demoViewsOn(coffee, DateTime(2026, 9, 18)), 0);
      for (final Business b in services.where((Business b) => !b.isAvailable && b.unlistedAt == null)) {
        expect(demoViewsOn(b, day), 0, reason: '${b.id} was never approved');
      }
      // Two loads give the same figures.
      final ProviderContainer c = await _as(demoOwnerId);
      expect((await _load(c)).views14, (await _load(c)).views14);
      expect((await _load(c)).service('p04')!.days.skip(2).every((MyServiceDay d) => d.views == 0), isTrue);
    });

    test('the inbox: who, about which service, when, and who wrote last; never the words', () async {
      final MyBusiness b = await _load(await _as(demoOwnerId));
      expect(<String>[for (final MyServiceChat k in b.inbox) k.otherName], <String>[
        'Eitan Roth',
        'Chaim Weinberg',
        'Yaakov Hersh',
        'Dov Brenner',
        'Binyomin Feuer',
      ]);
      expect(<bool>[for (final MyServiceChat k in b.inbox) k.fromOther], <bool>[true, true, false, false, false]);
      expect(b.inbox.first.conversationId, 'chat-demo-4');
      expect(b.inbox.first.serviceName, 'Dorm Room Haircuts');
      expect(b.inbox.first.lastMessageAt, testNow.subtract(const Duration(hours: 3)));
      expect(b.inbox.last.serviceName, 'Finals Week Coffee Runs');
    });

    test('the events: the twenty newest, newest first, each about one of his services', () async {
      final MyBusiness b = await _load(await _as(demoOwnerId));
      expect(b.events, hasLength(myBusinessMostEvents));
      for (int i = 1; i < b.events.length; i++) {
        expect(b.events[i].at.isAfter(b.events[i - 1].at), isFalse);
      }
      expect(b.events.first.kind, MyServiceEventKind.message);
      expect(b.events.first.at, testNow.subtract(const Duration(hours: 3)));
      expect(eventWords(b.events.first), 'New message about Dorm Room Haircuts');
      expect(b.events[1].kind, MyServiceEventKind.bookmark);
      expect(eventWords(b.events[1]), 'Someone bookmarked Dorm Room Haircuts');
      final MyServiceEvent turnedDown = b.events.singleWhere((e) => e.kind == MyServiceEventKind.notApproved);
      expect(eventWords(turnedDown), 'Not approved: Haircuts at Your Door');
      // The oldest of the twenty is the day his first service was approved.
      expect(b.events.last.kind, MyServiceEventKind.approved);
      expect(eventWords(b.events.last), 'Approved: Dorm Room Haircuts');
      expect(b.events.last.at, testNow.subtract(const Duration(days: 39)));
      expect(b.events.map((MyServiceEvent e) => e.serviceId).toSet(), containsAll(<String>['p01', 'p02']));
    });

    test('a student with no service gets empty lists and their own rating', () async {
      final MyBusiness b = await _load(await _as(demoStudentId));
      expect(b.services, isEmpty);
      expect(b.inbox, isEmpty);
      expect(b.events, isEmpty);
      expect(b.rating!.words, '4.7 from 3 students');
      expect(b.daysOf(null), isEmpty);
      expect(<int>[b.views14, b.bookmarksTotal, b.chats14, b.awaitingReply], everyElement(0));
      expect(needsOf(b, testNow), isEmpty);
    });

    test('nobody signed in, an admin account and no connection each get one plain sentence', () async {
      expect(await _refusal(await _as(null)), demoSignedOut);
      expect(await _refusal(await _as(demoStaffId)), demoStaffRunNoServices);
      final ProviderContainer c = await _as(demoOwnerId);
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      final MyBusinessProblem down = await _refusal(c);
      expect(down.kind, MyBusinessProblemKind.failed);
      expect(down.canRetry, isTrue);
      expect(down.sentence, "LCM can't reach its server from this network. Try again.");
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.filtered);
      expect((await _refusal(c)).sentence, startsWith('This network appears to block LCM.'));
    });

    test('after the jump ahead the unlisted service is gone, and the fourteen days have moved on', () async {
      final ProviderContainer c = await _as(demoOwnerId);
      c.read(demoClockOffsetProvider.notifier).jumpAhead();
      final MyBusiness b = await _load(c);
      expect(<String>[for (final MyService s in b.services) s.id], <String>['p03', 'p02', 'p01']);
      expect(b.chats14, 0);
      expect(b.bookmarks14, 0);
      expect(b.service('p01')!.chatsTotal, 4, reason: 'the chats are still his');
      expect(b.inbox, hasLength(4), reason: 'the gone service takes its chat off the dashboard');
    });
  });

  group('all time (the history the charts switch to)', () {
    Future<MyBusinessHistory> history(ProviderContainer c, [String? serviceId]) async =>
        ((await c.read(myBusinessApiProvider).history(serviceId: serviceId)) as MyBusinessHistoryLoaded).history;

    int sum(List<MyServiceDay> days, int Function(MyServiceDay d) of) =>
        days.fold<int>(0, (int total, MyServiceDay d) => total + of(d));

    test('each service: one day each since it was created, its last 14 days the dashboard\'s own, and its sums the '
        'figures "in all"', () async {
      final ProviderContainer c = await _as(demoOwnerId);
      final MyBusiness b = await _load(c);
      final Map<String, Business> stored = <String, Business>{
        for (final Business s in demoOwnerBusinesses(testNow)) s.id: s,
      };
      for (final MyService s in b.services) {
        final MyBusinessHistory h = await history(c, s.id);
        expect(h.serviceId, s.id);
        final DateTime created = stored[s.id]!.createdAt!;
        expect(h.countingSince, DateTime(created.year, created.month, created.day), reason: s.id);
        expect(h.days.first.day, h.countingSince, reason: s.id);
        expect(h.days.last.day, DateTime(2026, 9, 29), reason: s.id);
        for (int i = 1; i < h.days.length; i++) {
          final DateTime before = h.days[i - 1].day;
          expect(h.days[i].day, DateTime(before.year, before.month, before.day + 1), reason: '${s.id} day $i');
        }
        // The last fourteen entries are exactly the dashboard's fourteen days (a younger service has fewer, and the
        // days before it was created held nothing).
        final int recent = h.days.length < myBusinessDays ? h.days.length : myBusinessDays;
        final List<MyServiceDay> tail = h.days.sublist(h.days.length - recent);
        expect(_values(tail), _values(s.days.sublist(myBusinessDays - recent)), reason: s.id);
        expect(
          s.days.take(myBusinessDays - recent).every((MyServiceDay d) => d.views + d.bookmarks + d.chats == 0),
          isTrue,
          reason: s.id,
        );
        expect(<int>[h.views, h.bookmarks, h.chats], <int>[s.viewsTotal, s.bookmarksTotal, s.chatsTotal], reason: s.id);
        expect(<int>[
          sum(h.days, (MyServiceDay d) => d.views),
          sum(h.days, (MyServiceDay d) => d.bookmarks),
          sum(h.days, (MyServiceDay d) => d.chats),
        ], <int>[s.viewsTotal, s.bookmarksTotal, s.chatsTotal], reason: s.id);
      }
      // The two that were never on the hub count nothing at all.
      for (final String id in <String>['p02', 'p03']) {
        expect((await history(c, id)).isEmpty, isTrue, reason: id);
      }
    });

    test('every service together: the day-by-day sum, from the oldest one\'s first day, about five months back, '
        'so the chart goes a week to a bar', () async {
      final ProviderContainer c = await _as(demoOwnerId);
      final MyBusiness b = await _load(c);
      final MyBusinessHistory all = await history(c);
      expect(all.serviceId, isNull);
      expect(all.countingSince, DateTime(2026, 5, 2), reason: '150 days before 29 September, the coffee runs');
      expect(all.days.length, 151);
      expect(<int>[all.views, all.bookmarks, all.chats], <int>[b.viewsTotal, b.bookmarksTotal, b.chatsTotal]);
      expect(sum(all.days, (MyServiceDay d) => d.views), b.viewsTotal);
      expect(sum(all.days.sublist(all.days.length - myBusinessDays), (MyServiceDay d) => d.views), b.views14);
      expect(_values(all.days.sublist(all.days.length - myBusinessDays)), _values(b.daysOf(null)));
      // Day by day, the services' own days added together.
      final List<MyBusinessHistory> each = <MyBusinessHistory>[
        for (final MyService s in b.services) await history(c, s.id),
      ];
      for (final MyServiceDay d in all.days) {
        int on(int Function(MyServiceDay d) of) => each.fold<int>(0, (int total, MyBusinessHistory h) {
          final Iterable<MyServiceDay> same = h.days.where((MyServiceDay x) => x.day == d.day);
          return total + (same.isEmpty ? 0 : of(same.single));
        });
        expect(<int>[d.views, d.bookmarks, d.chats], <int>[
          on((MyServiceDay x) => x.views),
          on((MyServiceDay x) => x.bookmarks),
          on((MyServiceDay x) => x.chats),
        ], reason: '${d.day}');
      }
      final ({ActivityGrain grain, List<GroupedBar> bars}) grouped = groupDays<MyServiceDay>(
        all.days,
        dayOf: (MyServiceDay d) => d.day,
        countsOf: (MyServiceDay d) => <int>[d.views, d.bookmarks, d.chats],
      );
      expect(grouped.grain, ActivityGrain.week);
      // Uneven from day to day: a believable history, not one flat number.
      final List<MyServiceDay> before = all.days.sublist(0, all.days.length - myBusinessDays);
      expect(<int>{for (final MyServiceDay d in before) d.views}.length, greaterThan(3));
    });

    test('the same days on every run', () async {
      final MyBusinessHistory first = await history(await _as(demoOwnerId));
      final MyBusinessHistory second = await history(await _as(demoOwnerId));
      expect(second.countingSince, first.countingSince);
      expect(_values(second.days), _values(first.days));
      final ProviderContainer c = await _as(demoOwnerId);
      expect(_values((await history(c, 'p01')).days), _values((await history(c, 'p01')).days));
    });

    test('another student\'s service, no service at all, an admin, nobody signed in and no connection', () async {
      final ProviderContainer c = await _as(demoOwnerId);
      expect(
        ((await c.read(myBusinessApiProvider).history(serviceId: 'b01')) as MyBusinessHistoryNotLoaded).problem,
        demoNoSuchService,
      );
      final MyBusinessHistory none = await history(await _as(demoStudentId));
      expect(none.countingSince, isNull);
      expect(none.days, isEmpty);
      expect(none.isEmpty, isTrue);
      Future<MyBusinessProblem> refused(ProviderContainer c) async =>
          ((await c.read(myBusinessApiProvider).history()) as MyBusinessHistoryNotLoaded).problem;
      expect(await refused(await _as(demoStaffId)), demoStaffRunNoServices);
      expect(await refused(await _as(null)), demoSignedOut);
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      final MyBusinessProblem down = await refused(c);
      expect(down.kind, MyBusinessProblemKind.failed);
      expect(down.sentence, "LCM can't reach its server from this network. Try again.");
    });
  });

  group('the words', () {
    test('Needs you: the chats to answer, then what was turned down, what is unlisted and what is waiting', () async {
      final MyBusiness b = await _load(await _as(demoOwnerId));
      final List<MyNeed> needs = needsOf(b, testNow);
      expect(<MyNeedKind>[for (final MyNeed n in needs) n.kind], <MyNeedKind>[
        MyNeedKind.reply,
        MyNeedKind.reply,
        MyNeedKind.notApproved,
        MyNeedKind.unlisted,
        MyNeedKind.waiting,
      ]);
      // Each sentence keeps its last two words together (a non-breaking space), so its last word never stands alone.
      expect(<String>[for (final MyNeed n in needs) n.words], <String>[
        'Eitan Roth is waiting for your reply about Dorm Room\u00A0Haircuts.',
        'Chaim Weinberg is waiting for your reply about Dorm Room\u00A0Haircuts.',
        'Haircuts at Your Door was not approved: You already have a service like this\u00A0one.',
        'Finals Week Coffee Runs is unlisted: 18 days left, then it is deleted for\u00A0good.',
        'Suit Pressing Before Shabbos: college staff are reviewing it. Nothing to\u00A0do.',
      ]);
      expect(<bool>[for (final MyNeed n in needs) n.hasAction], <bool>[true, true, true, false, false]);
      expect(needs.first.chat!.conversationId, 'chat-demo-4');
      expect(needs[2].service!.id, 'p02');
    });

    test('Needs you, a service LCM staff took down: who did it, the days left, and its last day', () {
      String said(DateTime deleteAfter, {required bool byStaff}) => needsOf(
            MyBusiness(
              services: <MyService>[
                MyService(
                  id: '9',
                  name: 'Fade Street',
                  categoryName: 'Barbers',
                  status: BusinessStatus.unlisted,
                  viewsTotal: 0,
                  views14: 0,
                  bookmarksTotal: 0,
                  bookmarks14: 0,
                  chatsTotal: 0,
                  chats14: 0,
                  awaitingReply: 0,
                  days: const <MyServiceDay>[],
                  unlistedAt: testNow,
                  deleteAfter: deleteAfter,
                  takenDownByStaff: byStaff,
                ),
              ],
              inbox: const <MyServiceChat>[],
              events: const <MyServiceEvent>[],
              rating: null,
              unlistedDays: 30,
            ),
            testNow,
          ).single.words.replaceAll('\u00A0', ' ');
      final DateTime inTen = testNow.add(const Duration(days: 10));
      final DateTime inOne = testNow.add(const Duration(hours: 5));
      expect(said(inTen, byStaff: true),
          'LCM staff took Fade Street down: 10 days left, then it is deleted for good.');
      expect(said(inOne, byStaff: true), 'LCM staff took Fade Street down: 1 day left, then it is deleted for good.');
      expect(said(testNow, byStaff: true), 'LCM staff took Fade Street down. It is deleted for good today.');
      expect(said(inTen, byStaff: false), 'Fade Street is unlisted: 10 days left, then it is deleted for good.');
      expect(said(testNow, byStaff: false), 'Fade Street is unlisted and is deleted for good today.');
    });

    test('the summary, the countdown, what each status means, and what Delete does', () async {
      final MyBusiness b = await _load(await _as(demoOwnerId));
      expect(myBusinessSummaryWords(b), '4 services. 2 chats waiting for your reply.');
      expect(myBusinessWhoWords(b), 'Business Owner');
      expect(daysLeftWords(18), '18 days left');
      expect(daysLeftWords(1), '1 day left');
      expect(daysLeftWords(0), 'Deleted today');
      expect(statusMeansWords(b.service('p03')!, testNow), 'College staff are reviewing it. Nothing to do.');
      expect(statusMeansWords(b.service('p01')!, testNow), 'On the Service Hub and in search.');
      expect(
        statusMeansWords(b.service('p02')!, testNow),
        'Not approved: You already have a service like this one.',
      );
      expect(
        statusMeansWords(b.service('p04')!, testNow),
        'Unlisted since 17 Sep 2026. Students who bookmarked it can open it for 18 more days; then it is deleted for '
        'good.',
      );
      expect(
        deleteServiceWords(30),
        'It goes Unlisted now: off the Service Hub and out of search. Students who bookmarked it can still open it '
        'for 30 more days. After that it is deleted for good. You cannot put it back.',
      );
      expect(
        deletedServiceWords('Dorm Room Haircuts', 30),
        'Dorm Room Haircuts is unlisted. It is deleted for good in 30 days.',
      );

      final MyBusiness none = await _load(await _as(demoStudentId));
      expect(myBusinessWhoWords(none), 'Your services');
      expect(myBusinessSummaryWords(none), '0 services. No chats waiting for your reply.');
    });

    test('an event the server does not explain is said plainly, and none names a student', () {
      MyServiceEvent of(MyServiceEventKind kind) =>
          MyServiceEvent(kind: kind, serviceId: '7', serviceName: 'Fade Street', at: testNow);
      expect(eventWords(of(MyServiceEventKind.reviewed)), 'College staff reviewed Fade Street');
      expect(eventWords(of(MyServiceEventKind.other)), 'News about Fade Street');
      for (final MyServiceEventKind kind in MyServiceEventKind.values) {
        expect(eventWords(of(kind)), contains('Fade Street'), reason: kind.name);
      }
    });
  });

  group('Delete', () {
    test('takes the service off the hub through the same write as Account, and every list agrees', () async {
      final ProviderContainer c = await _as(demoOwnerId);
      expect(c.read(browsableBusinessesProvider).any((Business b) => b.id == 'p01'), isTrue);
      expect(c.read(isBusinessOwnerProvider), isTrue);

      expect(await c.read(myBusinessApiProvider).delist('p01'), isNull);

      final MyBusiness after = await _load(c);
      final MyService haircuts = after.service('p01')!;
      expect(haircuts.status, BusinessStatus.unlisted);
      expect(haircuts.unlistedAt, testNow);
      expect(haircuts.deleteAfter, testNow.add(const Duration(days: 30)));
      expect(haircuts.daysLeft(testNow), 30);
      // The Service Hub, Account's list and the Business Owner title all follow.
      expect(c.read(browsableBusinessesProvider).any((Business b) => b.id == 'p01'), isFalse);
      expect(c.read(myServicesProvider).any((Business b) => b.id == 'p01'), isFalse);
      expect(c.read(isBusinessOwnerProvider), isFalse);
      expect(myBusinessWhoWords(after), 'Your services');
      // Its chats and bookmarks are still his to see while it counts down.
      expect(haircuts.chatsTotal, 4);
      expect(after.awaitingReply, 2);
    });

    test('a second Delete, someone else\'s service and no connection are each refused in a sentence', () async {
      final ProviderContainer c = await _as(demoOwnerId);
      final MyBusinessApi api = c.read(myBusinessApiProvider);
      expect(await api.delist('p04'), const MyBusinessProblem(
        MyBusinessProblemKind.refused,
        'This service was already delisted.',
      ));
      expect(await api.delist('b01'), const MyBusinessProblem(
        MyBusinessProblemKind.refused,
        'Only the student who runs this service can delist it.',
      ));
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      final MyBusinessProblem? down = await api.delist('p01');
      expect(down!.kind, MyBusinessProblemKind.failed);
      expect(down.sentence, const Failed(FailureReason.noConnection).plainSentence);
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      expect((await _load(c)).service('p01')!.status, BusinessStatus.available, reason: 'nothing changed');
    });
  });

  group('the shared answer', () {
    test('is asked for when a student is signed in, and again whenever one of the demo\'s stores changes', () async {
      final ProviderContainer c = await _as(demoOwnerId);
      c.listen<MyBusinessAnswer?>(myBusinessProvider, (_, _) {});
      expect(c.read(myBusinessProvider), isNull, reason: 'the first answer is on its way');
      await pumpEventQueue();
      expect(c.read(myBusinessProvider)!.businessOrNull!.services, hasLength(4));

      // Account's Delete (the write itself, not the dashboard's call) moves the dashboard's answer too.
      expect(await c.read(serviceWritesProvider).delist('p03'), isA<Succeeded>());
      await pumpEventQueue();
      final MyBusiness after = c.read(myBusinessProvider)!.businessOrNull!;
      expect(after.service('p03')!.status, BusinessStatus.unlisted);

      // A new service of his shows as soon as it is sent.
      const ServiceDraft draft = ServiceDraft(
        name: 'Tie Knots for Interviews',
        category: BusinessCategory.tailoring,
        description: 'A neat knot tied for you before an interview or a wedding.',
        priceNote: r'$2 a knot',
        hours: 'Mornings',
        area: 'Dorm lobby',
      );
      expect(await c.read(serviceWritesProvider).create(draft), isA<Succeeded>());
      await pumpEventQueue();
      expect(c.read(myBusinessProvider)!.businessOrNull!.services.first.name, 'Tie Knots for Interviews');
      expect(c.read(myBusinessProvider)!.businessOrNull!.services.first.status, BusinessStatus.waiting);
    });

    test('the notifier\'s own Delete reads the dashboard again; nobody signed in holds no answer', () async {
      final ProviderContainer c = await _as(demoOwnerId);
      c.listen<MyBusinessAnswer?>(myBusinessProvider, (_, _) {});
      await pumpEventQueue();
      expect(await c.read(myBusinessProvider.notifier).delist('p01'), isNull);
      expect(c.read(myBusinessProvider)!.businessOrNull!.service('p01')!.status, BusinessStatus.unlisted);
      expect((await c.read(myBusinessProvider.notifier).delist('p01'))!.sentence, 'This service was already delisted.');

      final ProviderContainer out = await _as(null);
      out.listen<MyBusinessAnswer?>(myBusinessProvider, (_, _) {});
      await pumpEventQueue();
      expect(out.read(myBusinessProvider), isNull);
      final ProviderContainer staff = await _as(demoStaffId);
      staff.listen<MyBusinessAnswer?>(myBusinessProvider, (_, _) {});
      await pumpEventQueue();
      expect(staff.read(myBusinessProvider), isNull, reason: 'an admin account has no business dashboard');
    });
  });
}
