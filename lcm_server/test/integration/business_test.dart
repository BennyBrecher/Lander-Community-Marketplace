// A student's own business dashboard and the owner's take-down: the owner sees only their own services, every
// figure is counted from the rows below, and only the owner may take a service off the hub.
import 'package:lcm_server/src/businesses/business_service.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/shared/rule_failure.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given students who run services',
    (sessionBuilder, endpoints) {
      late Session session;
      late Category category;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        category = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('tech-repair'),
        ))!;
      });
      setUp(resetRateLimits);

      final now = DateTime.now().toUtc();
      final today = DateTime.utc(now.year, now.month, now.day);
      DateTime daysAgo(int days) => today.subtract(Duration(days: days));

      Future<Service> service(
        TestStudent owner, {
        String name = 'Laptop fixes',
        ServiceStatus status = ServiceStatus.available,
        DateTime? createdAt,
      }) => Service.db.insertRow(
        session,
        Service(
          collegeId: owner.row.collegeId,
          ownerId: owner.id,
          categoryId: category.id!,
          name: '$name ${requestId().substring(0, 6)}',
          description: 'Screens and batteries.',
          priceNote: r'$20 a screen',
          hours: 'Evenings',
          area: 'Dorm B',
          contactNote: 'Message first',
          status: status,
          createdAt: createdAt,
        ),
      );

      Future<void> view(TestStudent who, Service s, DateTime day) =>
          ServiceView.db.insertRow(
            session,
            ServiceView(studentId: who.id, serviceId: s.id!, viewedOn: day),
          );

      Future<void> bookmark(TestStudent who, Service s, DateTime at) =>
          Bookmark.db.insertRow(
            session,
            Bookmark(
              studentId: who.id,
              targetKind: BookmarkTargetKind.service,
              targetId: s.id!,
              createdAt: at,
            ),
          );

      Future<int> chat(TestStudent who, Service s, String text) async {
        final started = await endpoints.chat.startConversation(
          who.calls,
          ConversationContextKind.service,
          s.id!,
          text,
          requestId(),
        );
        expect(started.outcome.code, OutcomeCode.success);
        return started.conversationId!;
      }

      Future<MyBusiness> dashboardOf(TestStudent who) async {
        final result = await endpoints.business.getMyBusiness(who.calls);
        expect(result.outcome.code, OutcomeCode.success);
        return result.business!;
      }

      group('when an owner opens their business dashboard', () {
        late TestStudent owner;
        late TestStudent alice;
        late TestStudent bob;
        late TestStudent rival;
        late Service shop;
        late Service waiting;
        late Service rivalShop;
        late Service foreignShop;
        late int aliceChat;
        late int bobChat;
        late MyBusiness business;

        setUpAll(() async {
          owner = await makeStudent(sessionBuilder);
          alice = await makeStudent(sessionBuilder);
          bob = await makeStudent(sessionBuilder);
          rival = await makeStudent(sessionBuilder);
          await Student.db.updateById(
            session,
            owner.id,
            columnValues: (t) => [t.ratingSum(9), t.ratingCount(2)],
          );

          shop = await service(owner, createdAt: daysAgo(40));
          waiting = await service(
            owner,
            name: 'Phone cases',
            status: ServiceStatus.pending_review,
            createdAt: daysAgo(1),
          );
          rivalShop = await service(rival, name: 'Rival fixes');
          final elsewhere = await makeStudent(
            sessionBuilder,
            collegeId: (await otherCollege(session)).id,
          );
          foreignShop = await service(elsewhere, name: 'Far fixes');

          // Views: two today, one three days ago, one twenty days ago (counted in the total only).
          await view(alice, shop, today);
          await view(bob, shop, today);
          await view(alice, shop, daysAgo(3));
          await view(bob, shop, daysAgo(20));
          await view(alice, rivalShop, today);
          await view(alice, foreignShop, today);

          // Bookmarks: one today, one a month ago.
          await bookmark(alice, shop, now);
          await bookmark(bob, shop, now.subtract(const Duration(days: 30)));
          await bookmark(bob, rivalShop, now);

          // Chats: Alice asks and waits; Bob asked twenty days ago and the owner answered.
          bobChat = await chat(bob, shop, 'Can you fix a hinge?');
          await Conversation.db.updateById(
            session,
            bobChat,
            columnValues: (t) => [t.createdAt(daysAgo(20))],
          );
          aliceChat = await chat(alice, shop, 'Do you do screens?');
          final reply = await endpoints.chat.sendMessage(
            owner.calls,
            bobChat,
            'Yes, bring it by.',
            requestId(),
          );
          expect(reply.outcome.code, OutcomeCode.success);
          await chat(alice, rivalShop, 'Are you open today?');

          // Notifications: two about the owner's services, one about a listing, one to the rival.
          await Notification.db.insert(session, [
            Notification(
              recipientId: owner.id,
              kind: NotificationKind.service_reviewed,
              subjectKind: NotificationSubjectKind.service,
              subjectId: shop.id!,
              createdAt: now.subtract(const Duration(hours: 2)),
            ),
            Notification(
              recipientId: owner.id,
              actorId: alice.id,
              kind: NotificationKind.bookmark,
              subjectKind: NotificationSubjectKind.service,
              subjectId: shop.id!,
              createdAt: now.subtract(const Duration(hours: 1)),
            ),
            Notification(
              recipientId: owner.id,
              kind: NotificationKind.outbid,
              subjectKind: NotificationSubjectKind.listing,
              subjectId: shop.id!,
            ),
            Notification(
              recipientId: rival.id,
              kind: NotificationKind.service_reviewed,
              subjectKind: NotificationSubjectKind.service,
              subjectId: rivalShop.id!,
            ),
          ]);

          business = await dashboardOf(owner);
        });

        test('then only their own services are listed, newest first', () {
          expect(business.services.map((s) => s.id), [waiting.id, shop.id]);
          final row = business.services.last;
          expect(row.name, shop.name);
          expect(row.categoryId, category.id);
          expect(row.categoryName, category.name);
          expect(row.status, ServiceStatus.available);
          expect(row.priceNote, r'$20 a screen');
          expect(row.hours, 'Evenings');
          expect(row.area, 'Dorm B');
          expect(row.contactNote, 'Message first');
          expect(row.unlistedAt, isNull);
          expect(row.deleteAfter, isNull);
          expect(business.services.first.status, ServiceStatus.pending_review);
        });

        test('then views, bookmarks and chats are counted in all and over 14 '
            'days', () {
          final row = business.services.last;
          expect(row.viewsTotal, 4);
          expect(row.views14, 3);
          expect(row.bookmarksTotal, 2);
          expect(row.bookmarks14, 1);
          expect(row.chatsTotal, 2);
          expect(row.chats14, 1);
          expect(row.awaitingReply, 1);

          final empty = business.services.first;
          expect(empty.viewsTotal, 0);
          expect(empty.bookmarksTotal, 0);
          expect(empty.chatsTotal, 0);
          expect(empty.awaitingReply, 0);
          expect(
            empty.days.every((d) => d.views + d.bookmarks + d.chats == 0),
            isTrue,
          );
        });

        test('then the days run oldest first, today last, zeros '
            'included', () {
          final days = business.services.last.days;
          expect(days, hasLength(14));
          expect(days.first.day, daysAgo(13));
          expect(days.last.day, today);
          expect(days.last.views, 2);
          expect(days.last.bookmarks, 1);
          expect(days.last.chats, 1);
          expect(days[10].day, daysAgo(3));
          expect(days[10].views, 1);
          expect(days.fold(0, (sum, d) => sum + d.views), 3);
          expect(days.fold(0, (sum, d) => sum + d.chats), 1);
        });

        test('then the inbox holds the chats about their services, newest '
            'message first, with who wrote it and no text', () {
          expect(business.inbox.map((c) => c.conversationId), [
            bobChat,
            aliceChat,
          ]);
          final bobs = business.inbox.first;
          expect(bobs.serviceId, shop.id);
          expect(bobs.serviceName, shop.name);
          expect(bobs.otherUsername, bob.row.username);
          expect(bobs.fromOther, isFalse);
          final alices = business.inbox.last;
          expect(alices.otherUsername, alice.row.username);
          expect(alices.fromOther, isTrue);
          expect(alices.lastMessageAt.isUtc, isTrue);
          expect(
            alices.lastMessageAt.difference(DateTime.now().toUtc()).abs(),
            lessThan(const Duration(minutes: 5)),
          );
        });

        test('then the events are their notifications about their services, '
            'newest first', () {
          expect(business.events.map((e) => e.kind), [
            NotificationKind.bookmark,
            NotificationKind.service_reviewed,
          ]);
          expect(business.events.every((e) => e.serviceId == shop.id), isTrue);
          expect(business.events.first.serviceName, shop.name);
        });

        test('then the rating and the unlisted-post rule are there', () {
          expect(business.ratingAverage, 4.5);
          expect(business.ratingCount, 2);
          expect(business.unlistedDays, 30);
        });

        Future<MyBusinessHistory> historyOf(
          TestStudent who, {
          int? serviceId,
        }) async {
          final result = await endpoints.business.getMyBusinessHistory(
            who.calls,
            serviceId: serviceId,
          );
          expect(result.outcome.code, OutcomeCode.success);
          return result.history!;
        }

        int sumOf(List<MyServiceDay> days, int Function(MyServiceDay d) of) =>
            days.fold(0, (sum, d) => sum + of(d));

        test('then one service\'s history runs day by day from the day it was '
            'created to today, zeros included, and adds up to its figures '
            'in all', () async {
          final history = await historyOf(owner, serviceId: shop.id);
          final row = business.services.last;
          expect(history.serviceId, shop.id);
          expect(history.countingSince, daysAgo(40));
          expect(history.days, hasLength(41));
          expect(history.days.first.day, daysAgo(40));
          expect(history.days.last.day, today);
          for (var i = 1; i < history.days.length; i++) {
            expect(
              history.days[i].day.difference(history.days[i - 1].day),
              const Duration(days: 1),
            );
          }
          // The totals are the dashboard's own "in all" figures, and the sums
          // of the days.
          expect(history.views, row.viewsTotal);
          expect(history.bookmarks, row.bookmarksTotal);
          expect(history.chats, row.chatsTotal);
          expect(sumOf(history.days, (d) => d.views), history.views);
          expect(sumOf(history.days, (d) => d.bookmarks), history.bookmarks);
          expect(sumOf(history.days, (d) => d.chats), history.chats);
          // The day of each row.
          final twentyAgo = history.days[20];
          expect(twentyAgo.day, daysAgo(20));
          expect(
            [twentyAgo.views, twentyAgo.bookmarks, twentyAgo.chats],
            [
              1,
              0,
              1,
            ],
          );
          expect(history.days[10].day, daysAgo(30));
          expect(history.days[10].bookmarks, 1);
          expect(history.days.last.views, 2);
          expect(history.days.last.chats, 1);
          // The last 14 days are the dashboard's own.
          final recent = history.days.skip(history.days.length - 14).toList();
          for (var i = 0; i < 14; i++) {
            expect(recent[i].day, row.days[i].day);
            expect(recent[i].views, row.days[i].views);
            expect(recent[i].bookmarks, row.days[i].bookmarks);
            expect(recent[i].chats, row.days[i].chats);
          }
          // A day with nothing is there, as zeros.
          expect(history.days.first.views, 0);
          expect(history.days.first.bookmarks, 0);
          expect(history.days.first.chats, 0);
        });

        test('then the history of all their services adds them together from '
            'the oldest one\'s first day, and equals the dashboard\'s '
            'totals', () async {
          final history = await historyOf(owner);
          expect(history.serviceId, isNull);
          expect(history.countingSince, daysAgo(40));
          expect(history.days, hasLength(41));
          expect(history.days.last.day, today);
          int total(int Function(MyServiceRow s) of) =>
              business.services.fold(0, (sum, s) => sum + of(s));
          expect(history.views, total((s) => s.viewsTotal));
          expect(history.bookmarks, total((s) => s.bookmarksTotal));
          expect(history.chats, total((s) => s.chatsTotal));
          expect(sumOf(history.days, (d) => d.views), history.views);
          expect(sumOf(history.days, (d) => d.chats), history.chats);
          // Another student's service is never added in.
          final rivals = await historyOf(rival);
          expect(rivals.views, 1);
          expect(rivals.bookmarks, 1);
          expect(rivals.chats, 1);
        });

        test('then a service with nothing counted starts on the day it was '
            'created', () async {
          final history = await historyOf(owner, serviceId: waiting.id);
          expect(history.countingSince, daysAgo(1));
          expect(history.days.map((d) => d.day), [daysAgo(1), today]);
          expect([history.views, history.bookmarks, history.chats], [0, 0, 0]);
        });

        test('then another student\'s service, or one that does not exist, is '
            'refused in the same words', () async {
          for (final id in [
            rivalShop.id!,
            foreignShop.id!,
            shop.id! + 100000,
          ]) {
            final result = await endpoints.business.getMyBusinessHistory(
              owner.calls,
              serviceId: id,
            );
            expect(result.outcome.code, OutcomeCode.forbidden, reason: '$id');
            expect(result.outcome.reason, BusinessService.notYours);
            expect(result.history, isNull);
          }
        });

        test('then another student sees only their own service, and a student '
            'of another college never sees these', () async {
          final theirs = await dashboardOf(rival);
          expect(theirs.services.map((s) => s.id), [rivalShop.id]);
          expect(theirs.services.single.viewsTotal, 1);
          expect(theirs.services.single.bookmarksTotal, 1);
          expect(theirs.inbox, hasLength(1));
          expect(theirs.events, hasLength(1));
          expect(
            business.services.map((s) => s.id),
            isNot(contains(anyOf(rivalShop.id, foreignShop.id))),
          );
        });
      });

      test('when a student with no services opens the dashboard then the '
          'lists are empty, not an error', () async {
        final newcomer = await makeStudent(sessionBuilder);
        final business = await dashboardOf(newcomer);
        expect(business.services, isEmpty);
        expect(business.inbox, isEmpty);
        expect(business.events, isEmpty);
        expect(business.ratingAverage, isNull);
        expect(business.ratingCount, 0);
        expect(business.unlistedDays, 30);
      });

      test('when a student with no services asks for the history then it is '
          'empty, with no first day', () async {
        final newcomer = await makeStudent(sessionBuilder);
        final result = await endpoints.business.getMyBusinessHistory(
          newcomer.calls,
        );
        expect(result.outcome.code, OutcomeCode.success);
        expect(result.history!.serviceId, isNull);
        expect(result.history!.countingSince, isNull);
        expect(result.history!.days, isEmpty);
        expect(result.history!.views, 0);
        expect(result.history!.bookmarks, 0);
        expect(result.history!.chats, 0);
      });

      test('when a counted row is older than its service then the history '
          'starts on that row\'s day', () async {
        final owner = await makeStudent(sessionBuilder);
        final visitor = await makeStudent(sessionBuilder);
        final s = await service(owner, createdAt: daysAgo(5));
        await view(visitor, s, daysAgo(8));
        final history = (await endpoints.business.getMyBusinessHistory(
          owner.calls,
          serviceId: s.id,
        )).history!;
        expect(history.countingSince, daysAgo(8));
        expect(history.days, hasLength(9));
        expect(history.days.first.views, 1);
        expect(history.views, 1);
      });

      test('when nobody is signed in then every call is refused before it '
          'runs', () async {
        final signedOut = sessionBuilder.copyWith(
          authentication: AuthenticationOverride.unauthenticated(),
        );
        await expectLater(
          endpoints.business.getMyBusiness(signedOut),
          throwsA(isA<ServerpodUnauthenticatedException>()),
        );
        await expectLater(
          endpoints.business.delistMyService(signedOut, 1),
          throwsA(isA<ServerpodUnauthenticatedException>()),
        );
        await expectLater(
          endpoints.business.getMyBusinessHistory(signedOut),
          throwsA(isA<ServerpodUnauthenticatedException>()),
        );
      });

      test('when a student has not finished setting up then every call is '
          'refused', () async {
        final unfinished = await makeStudent(sessionBuilder, onboarded: false);
        final s = await service(unfinished);
        final read = await endpoints.business.getMyBusiness(unfinished.calls);
        expect(read.outcome.code, OutcomeCode.forbidden);
        expect(read.outcome.reason, Reasons.onboardingNeeded);
        expect(read.business, isNull);
        final history = await endpoints.business.getMyBusinessHistory(
          unfinished.calls,
          serviceId: s.id,
        );
        expect(history.outcome.code, OutcomeCode.forbidden);
        expect(history.outcome.reason, Reasons.onboardingNeeded);
        expect(history.history, isNull);
        final delist = await endpoints.business.delistMyService(
          unfinished.calls,
          s.id!,
        );
        expect(delist.outcome.code, OutcomeCode.forbidden);
        expect(delist.outcome.reason, Reasons.onboardingNeeded);
        expect(
          (await Service.db.findById(session, s.id!))!.status,
          ServiceStatus.available,
        );
      });

      group('when an owner takes a service down', () {
        Future<Outcome> delist(TestStudent who, int id) async =>
            (await endpoints.business.delistMyService(who.calls, id)).outcome;

        test('then it is unlisted now and deleted after the Rules page\'s '
            'days, exactly as a developer\'s take-down', () async {
          final owner = await makeStudent(sessionBuilder);
          final s = await service(owner);
          final before = DateTime.now().toUtc();
          expect((await delist(owner, s.id!)).code, OutcomeCode.success);
          final row = (await Service.db.findById(session, s.id!))!;
          expect(row.status, ServiceStatus.unlisted);
          expect(
            row.unlistedAt!.isBefore(
              before.subtract(const Duration(seconds: 5)),
            ),
            isFalse,
          );
          expect(
            row.deleteAfter!.difference(row.unlistedAt!),
            const Duration(days: 30),
          );
          final shown = (await dashboardOf(owner)).services.single;
          expect(shown.status, ServiceStatus.unlisted);
          expect(shown.unlistedAt, row.unlistedAt);
          expect(shown.deleteAfter, row.deleteAfter);
        });

        test('then one waiting for review may be taken down too', () async {
          final owner = await makeStudent(sessionBuilder);
          final s = await service(owner, status: ServiceStatus.pending_review);
          expect((await delist(owner, s.id!)).code, OutcomeCode.success);
          expect(
            (await Service.db.findById(session, s.id!))!.status,
            ServiceStatus.unlisted,
          );
        });

        test('then one already off the hub is refused in words', () async {
          final owner = await makeStudent(sessionBuilder);
          final s = await service(owner, status: ServiceStatus.unlisted);
          final outcome = await delist(owner, s.id!);
          expect(outcome.code, OutcomeCode.forbidden);
          expect(outcome.reason, BusinessService.alreadyUnlisted);
        });

        test('then another student\'s service, or an unknown one, is refused '
            'and left alone', () async {
          final owner = await makeStudent(sessionBuilder);
          final stranger = await makeStudent(sessionBuilder);
          final s = await service(owner);
          final notMine = await delist(stranger, s.id!);
          expect(notMine.code, OutcomeCode.forbidden);
          expect(notMine.reason, BusinessService.notYours);
          expect(
            (await Service.db.findById(session, s.id!))!.status,
            ServiceStatus.available,
          );
          final unknown = await delist(owner, s.id! + 100000);
          expect(unknown.code, OutcomeCode.forbidden);
          expect(unknown.reason, BusinessService.notYours);
        });

        test('then a closed account is refused', () async {
          final owner = await makeStudent(sessionBuilder);
          final s = await service(owner);
          await Student.db.updateById(
            session,
            owner.id,
            columnValues: (t) => [t.deletedAt(DateTime.now().toUtc())],
          );
          final outcome = await delist(owner, s.id!);
          expect(outcome.code, OutcomeCode.forbidden);
          expect(outcome.reason, 'This account is closed.');
          expect(
            (await endpoints.business.getMyBusiness(owner.calls)).outcome.code,
            OutcomeCode.forbidden,
          );
          expect(
            (await endpoints.business.getMyBusinessHistory(
              owner.calls,
            )).outcome.code,
            OutcomeCode.forbidden,
          );
          expect(
            (await Service.db.findById(session, s.id!))!.status,
            ServiceStatus.available,
          );
        });
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
