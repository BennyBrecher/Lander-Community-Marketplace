// Notifications: the bell's list and paging, marking read, push settings and push subscriptions.
import 'package:lcm_server/src/generated/protocol.dart' hide Notification;
import 'package:lcm_server/src/generated/protocol.dart' as rows;
import 'package:lcm_server/src/notifications/notification_groups.dart';
import 'package:lcm_server/src/notifications/notifications_service.dart';
import 'package:lcm_server/src/notifications/push_job_queue.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

/// Records the jobs it is handed, standing in for the SQS queue.
class RecordingQueue implements PushJobQueue {
  final jobs = <PushJob>[];

  @override
  Future<void> enqueue(Session session, PushJob job) async => jobs.add(job);
}

void main() {
  withServerpod(
    'Given a seller receiving messages',
    (sessionBuilder, endpoints) {
      late TestStudent seller;
      late TestStudent buyer;
      late Session session;
      late RecordingQueue queue;

      setUpAll(() async {
        session = sessionBuilder.build();
        seller = await makeStudent(sessionBuilder);
        buyer = await makeStudent(sessionBuilder);
      });
      setUp(() {
        resetRateLimits();
        queue = RecordingQueue();
        NotificationsService.pushQueue = queue;
      });
      tearDownAll(() => NotificationsService.pushQueue = PushNotConfigured());

      Future<int> chatWith(TestStudent from, {int messages = 1}) async {
        final listingId = (await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(),
          requestId(),
        )).listingId!;
        final started = await endpoints.chat.startConversation(
          from.calls,
          ConversationContextKind.listing,
          listingId,
          'message 1',
          requestId(),
        );
        for (var i = 2; i <= messages; i++) {
          await endpoints.chat.sendMessage(
            from.calls,
            started.conversationId!,
            'message $i',
            requestId(),
          );
        }
        return started.conversationId!;
      }

      test('when the bell is opened then notifications come newest first, '
          'page by page, with the unread count', () async {
        final reader = await makeStudent(sessionBuilder);
        final listingId = (await endpoints.listings.createListing(
          reader.calls,
          fixedDraft(),
          requestId(),
        )).listingId!;
        final started = await endpoints.chat.startConversation(
          buyer.calls,
          ConversationContextKind.listing,
          listingId,
          'n1',
          requestId(),
        );
        for (var i = 2; i <= 5; i++) {
          await endpoints.chat.sendMessage(
            buyer.calls,
            started.conversationId!,
            'n$i',
            requestId(),
          );
        }

        final first = await endpoints.notifications.listMyNotifications(
          reader.calls,
          pageSize: 2,
        );
        expect(first.outcome.code, OutcomeCode.success);
        expect(first.unreadCount, 5);
        expect(first.items, hasLength(2));
        final seen = [...first.items.map((n) => n.id)];
        var cursor = first.nextCursor;
        while (cursor != null) {
          final page = await endpoints.notifications.listMyNotifications(
            reader.calls,
            cursor: cursor,
            pageSize: 2,
          );
          seen.addAll(page.items.map((n) => n.id));
          cursor = page.nextCursor;
        }
        expect(seen, hasLength(5));
        expect(seen, [...seen]..sort((a, b) => b.compareTo(a)));
        expect(first.items.first.kind, NotificationKind.message);
        expect(
          first.items.first.subjectKind,
          NotificationSubjectKind.conversation,
        );
        expect(first.items.first.subjectId, started.conversationId);
        expect(first.items.first.actorUsername, buyer.row.username);
      });

      test('when a notification is marked read then only its owner can do '
          'it and the unread count drops', () async {
        final conversationId = await chatWith(buyer);
        final mine = (await rows.Notification.db.findFirstRow(
          session,
          where: (t) =>
              t.recipientId.equals(seller.id) &
              t.subjectId.equals(conversationId),
        ))!;
        final before = (await endpoints.notifications.listMyNotifications(
          seller.calls,
          pageSize: 1,
        )).unreadCount;

        final notMine = await endpoints.notifications.markNotificationRead(
          buyer.calls,
          mine.id!,
        );
        expect(notMine.outcome.code, OutcomeCode.forbidden);

        final ok = await endpoints.notifications.markNotificationRead(
          seller.calls,
          mine.id!,
        );
        expect(ok.outcome.code, OutcomeCode.success);
        final after = (await endpoints.notifications.listMyNotifications(
          seller.calls,
          pageSize: 1,
        )).unreadCount;
        expect(after, before - 1);
      });

      // Until export F push was off until a student turned it on, although the Settings page showed an untouched
      // switch as on. The page was right: no saved row now means on.
      test('when the recipient never touched the switch, then a message '
          'queues a push job, with IDs only; when they switch messages off '
          'then it queues none', () async {
        final conversationId = await chatWith(buyer);
        expect(queue.jobs, hasLength(1));
        expect(queue.jobs.single.recipientId, seller.id);
        final notification = (await rows.Notification.db.findById(
          session,
          queue.jobs.single.notificationId,
        ))!;
        expect(notification.subjectId, conversationId);

        // Turning it off stops the jobs; the in-app notification is still saved.
        final off = await endpoints.notifications.setNotificationSetting(
          seller.calls,
          NotificationKind.message,
          false,
        );
        expect(off.outcome.code, OutcomeCode.success);
        final quiet = await chatWith(buyer);
        expect(queue.jobs, hasLength(1));
        expect(
          await rows.Notification.db.count(
            session,
            where: (t) => t.subjectId.equals(quiet),
          ),
          1,
        );
        expect(
          await NotificationSetting.db.count(
            session,
            where: (t) => t.studentId.equals(seller.id),
          ),
          // One row for each kind the Messages switch covers.
          NotificationGroups.messages.kinds.length,
        );
        // And on again.
        await endpoints.notifications.setNotificationSetting(
          seller.calls,
          NotificationKind.message,
          true,
        );
        await chatWith(buyer);
        expect(queue.jobs, hasLength(2));
      });

      test('when a browser registers its push subscription then it is '
          'stored once, and a bad one is refused', () async {
        const address = 'https://fcm.googleapis.com/fcm/send/abc123';
        final first = await endpoints.notifications.registerPushSubscription(
          seller.calls,
          address,
          'p256dh-key',
          'auth-key',
        );
        expect(first.outcome.code, OutcomeCode.success);
        final again = await endpoints.notifications.registerPushSubscription(
          seller.calls,
          address,
          'p256dh-key-2',
          'auth-key-2',
        );
        expect(again.outcome.code, OutcomeCode.success);
        final stored = await PushSubscription.db.find(
          session,
          where: (t) => t.endpoint.equals(address),
        );
        expect(stored, hasLength(1));
        expect(stored.single.p256dhKey, 'p256dh-key-2');
        expect(stored.single.studentId, seller.id);

        final notHttps = await endpoints.notifications.registerPushSubscription(
          seller.calls,
          'http://example.com/push',
          'k',
          'a',
        );
        expect(notHttps.outcome.code, OutcomeCode.invalid_input);
        final noKeys = await endpoints.notifications.registerPushSubscription(
          seller.calls,
          'https://example.com/push',
          '',
          '',
        );
        expect(noKeys.outcome.code, OutcomeCode.invalid_input);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
