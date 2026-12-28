// The bell read by apps of different ages (lib/src/notifications/notice_levels.dart): what an app that says no notice
// level is sent, counted and marked read, what a settle is called, and what no app is told. And the business
// dashboard's events, which carry a notice's kind too.
import 'package:lcm_server/src/businesses/business_service.dart';
import 'package:lcm_server/src/generated/protocol.dart' hide Notification;
import 'package:lcm_server/src/generated/protocol.dart' as rows;
import 'package:lcm_server/src/notifications/notice_levels.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

/// The six kinds export F added. An app from before it throws on any of them, and its whole bell with it.
const newKinds = {
  NotificationKind.bounty_settled,
  NotificationKind.staff_took_down,
  NotificationKind.staff_deleted,
  NotificationKind.request_expiring,
  NotificationKind.rating_report_kept,
  NotificationKind.rating_report_removed,
};

void main() {
  withServerpod(
    'Given a student whose bell holds old and new kinds of notice',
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

      Future<rows.Notification> tell(
        TestStudent who,
        NotificationKind kind, {
        NotificationSubjectKind subjectKind = NotificationSubjectKind.service,
        int subjectId = 2000000000,
        TestStudent? actor,
        DateTime? createdAt,
      }) => rows.Notification.db.insertRow(
        session,
        rows.Notification(
          recipientId: who.id,
          actorId: actor?.id,
          kind: kind,
          subjectKind: subjectKind,
          subjectId: subjectId,
          createdAt: createdAt,
        ),
      );

      Future<NotificationListResult> bell(
        TestStudent who, {
        int? level,
        String? cursor,
        int pageSize = 30,
      }) async {
        final result = await endpoints.notifications.listMyNotifications(
          who.calls,
          level: level,
          cursor: cursor,
          pageSize: pageSize,
        );
        expect(result.outcome.code, OutcomeCode.success);
        return result;
      }

      Future<LookingForPost> postOf(TestStudent requester) =>
          LookingForPost.db.insertRow(
            session,
            LookingForPost(
              collegeId: requester.row.collegeId,
              requesterId: requester.id,
              categoryId: category.id!,
              title: 'Desk chair ${requestId().substring(0, 6)}',
              details: 'Any color.',
              status: LookingForStatus.open,
              expiresAt: DateTime.now().toUtc().add(const Duration(days: 9)),
            ),
          );

      Future<Service> serviceOf(TestStudent owner) => Service.db.insertRow(
        session,
        Service(
          collegeId: owner.row.collegeId,
          ownerId: owner.id,
          categoryId: category.id!,
          name: 'Laptop fixes ${requestId().substring(0, 6)}',
          description: 'Screens and batteries.',
          status: ServiceStatus.available,
        ),
      );

      test('FN1: when an app that says no level reads the bell '
          'then it gets no new kind, no page is short, and its count is what '
          'it can see', () async {
        final reader = await makeStudent(sessionBuilder);
        final known = <int>[];
        // Three rows the old app knows, buried under and between rows it does not.
        for (var i = 0; i < 3; i++) {
          known.add((await tell(reader, NotificationKind.bookmark)).id!);
          for (final kind in newKinds) {
            if (kind == NotificationKind.bounty_settled) continue;
            await tell(reader, kind);
          }
          await tell(reader, NotificationKind.unknown);
        }

        final first = await bell(reader, pageSize: 2);
        expect(first.items.map((n) => n.id), [known[2], known[1]]);
        expect(first.unreadCount, 3);
        final last = await bell(reader, cursor: first.nextCursor, pageSize: 2);
        expect(last.items.map((n) => n.id), [known[0]]);
        expect(last.nextCursor, isNull);

        // An app of today's level gets every row, and counts every row.
        final all = await bell(reader, level: NoticeLevels.current);
        expect(all.items, hasLength(3 + 3 * 6));
        expect(all.unreadCount, 3 + 3 * 6);
      });

      test('FN2: when a post is settled '
          'then an old app is sent the settle as a claim and a new app as '
          'what it is', () async {
        final requester = await makeStudent(sessionBuilder);
        final helper = await makeStudent(sessionBuilder);
        final post = await postOf(requester);
        await endpoints.lookingFor.claimRequest(
          helper.calls,
          post.id!,
          'I have one.',
          requestId(),
        );
        final settled = await endpoints.lookingFor.settleMyRequest(
          requester.calls,
          post.id!,
          helper.id,
          5,
        );
        expect(settled.outcome.code, OutcomeCode.success);

        final old = await bell(helper);
        expect(old.items.map((n) => n.kind), [
          NotificationKind.bounty_claim,
          NotificationKind.student_rated,
        ]);
        expect(old.unreadCount, 2);
        // An old app's sentence names the student who settled.
        expect(old.items.first.actorUsername, requester.row.username);
        expect(old.items.first.subjectTitle, post.title);

        final now = await bell(helper, level: NoticeLevels.current);
        expect(now.items.first.kind, NotificationKind.bounty_settled);
        expect(now.items.first.actorUsername, requester.row.username);
        expect(now.unreadCount, 2);
      });

      test('FN3: when a settle was saved before the split, as a claim '
          'then a new app is told it was a settle, and a claim stays a '
          'claim', () async {
        final requester = await makeStudent(sessionBuilder);
        final helper = await makeStudent(sessionBuilder);
        final post = await postOf(requester);
        Future<void> storedAsClaim(TestStudent to, TestStudent from) => tell(
          to,
          NotificationKind.bounty_claim,
          subjectKind: NotificationSubjectKind.looking_for,
          subjectId: post.id!,
          actor: from,
        );
        await storedAsClaim(requester, helper);
        await storedAsClaim(helper, requester);

        Future<NotificationKind> kindFor(TestStudent who, int? level) async =>
            (await bell(who, level: level)).items.single.kind;
        expect(await kindFor(requester, 1), NotificationKind.bounty_claim);
        expect(await kindFor(helper, 1), NotificationKind.bounty_settled);
        // To an old app both are what they always were.
        expect(await kindFor(requester, null), NotificationKind.bounty_claim);
        expect(await kindFor(helper, null), NotificationKind.bounty_claim);
        expect(await kindFor(helper, 0), NotificationKind.bounty_claim);
      });

      test('FN4: when an old app marks everything read '
          'then the rows it could not show stay unread', () async {
        final reader = await makeStudent(sessionBuilder);
        await tell(reader, NotificationKind.bookmark);
        await tell(reader, NotificationKind.bounty_settled);
        final unseen = await tell(reader, NotificationKind.staff_deleted);

        await endpoints.notifications.markAllMyNotificationsRead(reader.calls);
        expect((await bell(reader)).unreadCount, 0);
        final reloaded = await bell(reader, level: 1);
        expect(reloaded.unreadCount, 1);
        expect(
          reloaded.items.where((n) => n.readAt == null).map((n) => n.id),
          [unseen.id],
        );

        await endpoints.notifications.markAllMyNotificationsRead(
          reader.calls,
          level: 1,
        );
        expect((await bell(reader, level: 1)).unreadCount, 0);
      });

      test('FN6: when staff reviewed a service or removed a rating '
          'then the student\'s app is not sent who did it', () async {
        final reader = await makeStudent(sessionBuilder);
        final staff = await makeStudent(sessionBuilder);
        final other = await makeStudent(sessionBuilder);
        await tell(reader, NotificationKind.service_reviewed, actor: staff);
        await tell(reader, NotificationKind.rating_removed, actor: staff);
        await tell(reader, NotificationKind.bookmark, actor: other);

        for (final level in [null, 1]) {
          final byKind = {
            for (final n in (await bell(reader, level: level)).items) n.kind: n,
          };
          for (final kind in [
            NotificationKind.service_reviewed,
            NotificationKind.rating_removed,
          ]) {
            expect(byKind[kind]!.actorId, isNull);
            expect(byKind[kind]!.actorUsername, isNull);
          }
          // A student who caused a notice is still named.
          expect(
            byKind[NotificationKind.bookmark]!.actorUsername,
            other.row.username,
          );
        }
      });

      test('FN7: when new kinds of notice are about a service '
          'then its owner\'s dashboard shows none of them, and they push no '
          'known event off the page', () async {
        final owner = await makeStudent(sessionBuilder);
        final shop = await serviceOf(owner);
        for (final kind in [
          NotificationKind.bookmark,
          NotificationKind.service_reviewed,
          NotificationKind.service_rated,
        ]) {
          await tell(owner, kind, subjectId: shop.id!);
        }
        for (var i = 0; i < BusinessService.eventsShown; i++) {
          await tell(
            owner,
            newKinds.elementAt(i % newKinds.length),
            subjectId: shop.id!,
          );
        }
        await tell(owner, NotificationKind.unknown, subjectId: shop.id!);

        final page = await endpoints.business.getMyBusiness(owner.calls);
        expect(page.outcome.code, OutcomeCode.success);
        expect(page.business!.events.map((e) => e.kind), [
          NotificationKind.service_rated,
          NotificationKind.service_reviewed,
          NotificationKind.bookmark,
        ]);
        // A kind of a later export can only get here by being put on the list.
        expect(
          BusinessService.eventKinds.map(NoticeLevels.of).toSet(),
          {0},
        );
      });

      // Last in the file: it takes the word check off the table.
      test('FN5: when a row holds a word this server does not know '
          'then an old app never gets it, a new app gets "unknown", and '
          'marking it read keeps the word', () async {
        final reader = await makeStudent(sessionBuilder);
        final row = await tell(reader, NotificationKind.bookmark);
        for (final check in await session.db.unsafeQuery(
          "SELECT conname FROM pg_constraint WHERE contype = 'c' "
          r"AND conname LIKE 'lcm\_ck\_notification\_kind\_words\_\_%'",
        )) {
          await session.db.unsafeExecute(
            'ALTER TABLE notification DROP CONSTRAINT "${check[0]}"',
          );
        }
        Future<void> store(String word) => session.db.unsafeExecute(
          'UPDATE notification SET kind = @word WHERE id = @id',
          parameters: QueryParameters.named({'word': word, 'id': row.id}),
        );
        await store('a_kind_of_next_year');

        expect((await bell(reader)).items, isEmpty);
        expect((await bell(reader)).unreadCount, 0);
        final seen = await bell(reader, level: 1);
        expect(seen.items.single.kind, NotificationKind.unknown);
        expect(seen.unreadCount, 1);

        final read = await endpoints.notifications.markNotificationRead(
          reader.calls,
          row.id!,
        );
        expect(read.outcome.code, OutcomeCode.success);
        final stored = (await session.db.unsafeQuery(
          'SELECT kind, read_at FROM notification WHERE id = @id',
          parameters: QueryParameters.named({'id': row.id}),
        )).single;
        expect(stored[0], 'a_kind_of_next_year');
        expect(stored[1], isNotNull);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
