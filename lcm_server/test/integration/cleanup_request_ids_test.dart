// The hourly clean-up's step for request ids (RequestsService.sweepOld, export F, spec 3.3): a stored answer is
// deleted once it is older than a day, and never a moment sooner. A file of its own, because the step looks at
// every record there is: in a shared file it would delete another test's.
import 'dart:async';

import 'package:lcm_server/src/generated/protocol.dart'
    hide Message, Notification;
import 'package:lcm_server/src/generated/protocol.dart' as rows;
import 'package:lcm_server/src/requests/requests_service.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given stored answers to request ids',
    (sessionBuilder, endpoints) {
      const requests = RequestsService();
      late Session session;
      late TestStudent seller;
      late TestStudent buyer;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        seller = await makeStudent(sessionBuilder);
        buyer = await makeStudent(sessionBuilder);
      });
      setUp(() async {
        resetRateLimits();
        RequestsService.clock = DateTime.now;
        // Every test starts with no record of an earlier one.
        await IdempotencyRecord.db.deleteWhere(
          session,
          where: (t) => t.id.notEquals(null),
        );
      });
      tearDownAll(() => RequestsService.clock = DateTime.now);

      /// A chat between the buyer and the seller, to send messages in.
      Future<int> newChat() async {
        final listingId = (await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(),
          requestId(),
        )).listingId!;
        final started = await endpoints.chat.startConversation(
          buyer.calls,
          ConversationContextKind.listing,
          listingId,
          'Is it still available?',
          requestId(),
        );
        expect(started.outcome.code, OutcomeCode.success);
        // Posting and starting stored answers of their own; a test here counts only the records it makes itself.
        await IdempotencyRecord.db.deleteWhere(
          session,
          where: (t) => t.id.notEquals(null),
        );
        return started.conversationId!;
      }

      Future<int> messagesIn(int chatId) => rows.Message.db.count(
        session,
        where: (t) => t.conversationId.equals(chatId),
      );

      /// The one record of the buyer's sendMessage with [request].
      Future<IdempotencyRecord?> recordOf(String request) =>
          IdempotencyRecord.db.findFirstRow(
            session,
            where: (t) =>
                t.studentId.equals(buyer.id) &
                t.operation.equals('sendMessage') &
                t.requestId.equals(request),
          );

      /// A record of no real call, stored at [createdAt].
      Future<int> recordAt(DateTime createdAt) async =>
          (await IdempotencyRecord.db.insertRow(
            session,
            IdempotencyRecord(
              studentId: buyer.id,
              operation: 'test',
              requestId: requestId(),
              result: '{}',
              createdAt: createdAt,
            ),
          )).id!;

      Future<List<int>> recordIds() async => [
        for (final row in await IdempotencyRecord.db.find(
          session,
          orderBy: (t) => t.id,
        ))
          row.id!,
      ];

      test('FC1: when a record is a second inside the 24 hours '
          'then the request is still answered from it and the sweep leaves it, '
          'and a second past them the sweep deletes it and the same request '
          'id runs as new', () async {
        final chatId = await newChat();
        final request = requestId();
        final first = await endpoints.chat.sendMessage(
          buyer.calls,
          chatId,
          'Can I pick it up today?',
          request,
        );
        expect(first.outcome.code, OutcomeCode.success);
        final stored = (await recordOf(request))!;
        final count = await messagesIn(chatId);

        // A second inside the day.
        final inside = stored.createdAt
            .add(requestMemory)
            .subtract(const Duration(seconds: 1));
        RequestsService.clock = () => inside;
        expect(await requests.sweepOld(session), 0);
        final replay = await endpoints.chat.sendMessage(
          buyer.calls,
          chatId,
          'Can I pick it up today?',
          request,
        );
        expect(replay.outcome.code, OutcomeCode.success);
        expect(replay.message!.id, first.message!.id);
        expect(await messagesIn(chatId), count);
        expect((await recordOf(request))!.id, stored.id);

        // A second past it.
        final past = stored.createdAt
            .add(requestMemory)
            .add(const Duration(seconds: 1));
        RequestsService.clock = () => past;
        expect(await requests.sweepOld(session), 1);
        expect(await recordOf(request), isNull);
        final again = await endpoints.chat.sendMessage(
          buyer.calls,
          chatId,
          'Can I pick it up today?',
          request,
        );
        expect(again.outcome.code, OutcomeCode.success);
        expect(again.message!.id, isNot(first.message!.id));
        expect(await messagesIn(chatId), count + 1);
      });

      test('FC2: when a record is exactly 24 hours old '
          'then the sweep leaves it, because the request is still answered '
          'from it', () async {
        final now = DateTime.utc(2026, 12, 28, 12);
        RequestsService.clock = () => now;
        final exactly = await recordAt(now.subtract(requestMemory));
        final older = await recordAt(
          now.subtract(requestMemory).subtract(const Duration(microseconds: 1)),
        );
        final young = await recordAt(now.subtract(const Duration(hours: 1)));
        expect(await requests.sweepOld(session), 1);
        expect(await recordIds(), [exactly, young]);
        expect(await recordIds(), isNot(contains(older)));
      });

      test('FC3: when more records are old than one run may delete '
          'then it deletes the oldest ones in batches and stops at its limit, '
          'and the next run takes the rest', () async {
        final now = DateTime.now().toUtc();
        final old = <int>[];
        for (var i = 0; i < 7; i++) {
          old.add(await recordAt(now.subtract(const Duration(days: 2))));
        }
        final young = await recordAt(now);
        // Batches of 3, at most 5 a run: 3, then 2.
        expect(await requests.sweepOld(session, batch: 3, limit: 5), 5);
        expect(await recordIds(), [old[5], old[6], young]);
        expect(await requests.sweepOld(session, batch: 3, limit: 5), 2);
        expect(await recordIds(), [young]);
        expect(await requests.sweepOld(session, batch: 3, limit: 5), 0);
      });

      test('FC4: when the sweep only counts '
          'then it says how many it would delete, up to its limit, and '
          'deletes nothing', () async {
        final now = DateTime.now().toUtc();
        for (var i = 0; i < 4; i++) {
          await recordAt(now.subtract(const Duration(days: 2)));
        }
        await recordAt(now);
        final before = await recordIds();
        expect(await requests.sweepOld(session, countOnly: true), 4);
        expect(await requests.sweepOld(session, countOnly: true, limit: 3), 3);
        expect(await recordIds(), before);
        // The count was right.
        expect(await requests.sweepOld(session), 4);
      });

      test(
        'FC5: when the sweep deletes an old record between a retry\'s read of '
        'it and the retry\'s own delete then the retry still goes through',
        () async {
          final chatId = await newChat();
          final request = requestId();
          final first = await endpoints.chat.sendMessage(
            buyer.calls,
            chatId,
            'Still there?',
            request,
          );
          final stored = (await recordOf(request))!;
          final past = stored.createdAt
              .add(requestMemory)
              .add(const Duration(seconds: 1));
          RequestsService.clock = () => past;

          // The sweep, stopped just before its commit: the record is deleted for it and still there for everyone
          // else, and it holds the row.
          final deleted = Completer<void>();
          final letGo = Completer<void>();
          final sweep = session.db.transaction<void>((tx) async {
            await session.db.unsafeExecute(
              'DELETE FROM idempotency_record WHERE id = ${stored.id}',
              transaction: tx,
            );
            deleted.complete();
            await letGo.future;
          });
          addTearDown(() async {
            if (!letGo.isCompleted) letGo.complete();
            await sweep;
          });
          await deleted.future;

          // The retry reads the record, finds it too old, and waits at the row to delete it.
          final retry = endpoints.chat.sendMessage(
            buyer.calls,
            chatId,
            'Still there?',
            request,
          );
          await waitForLockWaiters(session, 1);
          letGo.complete();
          await sweep;

          final answer = await retry;
          expect(answer.outcome.code, OutcomeCode.success);
          expect(answer.message!.id, isNot(first.message!.id));
          // The retry stored its own answer under the same id.
          expect((await recordOf(request))!.id, isNot(stored.id));
        },
        timeout: const Timeout(Duration(seconds: 60)),
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
