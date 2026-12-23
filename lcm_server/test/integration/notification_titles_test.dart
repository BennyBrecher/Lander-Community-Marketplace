// Notifications: the subject title each row of the bell's list carries, and "Mark all read".
import 'package:lcm_server/src/generated/protocol.dart' hide Notification;
import 'package:lcm_server/src/generated/protocol.dart' as rows;
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given notifications about each kind of subject',
    (
      sessionBuilder,
      endpoints,
    ) {
      late Session session;
      late Category serviceCategory;
      late Category requestCategory;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        serviceCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('tech-repair'),
        ))!;
        requestCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('rides'),
        ))!;
      });
      setUp(resetRateLimits);

      Future<void> notify(
        TestStudent recipient,
        NotificationSubjectKind kind,
        int subjectId, {
        TestStudent? actor,
      }) => rows.Notification.db.insertRow(
        session,
        rows.Notification(
          recipientId: recipient.id,
          actorId: actor?.id,
          kind: NotificationKind.bookmark,
          subjectKind: kind,
          subjectId: subjectId,
        ),
      );

      Future<int> listing(TestStudent seller, String title) async =>
          (await endpoints.listings.createListing(
            seller.calls,
            fixedDraft(title: title),
            requestId(),
          )).listingId!;

      test('when the bell is read then every row names its listing, auction, '
          'service, request or conversation', () async {
        final owner = await makeStudent(sessionBuilder);
        final other = await makeStudent(sessionBuilder);

        final listingId = await listing(owner, 'Organic chemistry kit');
        final auctionListingId = (await endpoints.listings.createListing(
          owner.calls,
          auctionDraft(title: 'Mini fridge auction'),
          requestId(),
        )).listingId!;
        final auction = (await Auction.db.findFirstRow(
          session,
          where: (t) => t.listingId.equals(auctionListingId),
        ))!;
        final service = await Service.db.insertRow(
          session,
          Service(
            collegeId: owner.row.collegeId,
            ownerId: owner.id,
            categoryId: serviceCategory.id!,
            name: 'Laptop screen repair',
            description: 'Cracked screens swapped.',
            status: ServiceStatus.available,
          ),
        );
        final post = await LookingForPost.db.insertRow(
          session,
          LookingForPost(
            collegeId: owner.row.collegeId,
            requesterId: owner.id,
            categoryId: requestCategory.id!,
            title: 'Ride to the train station',
            details: 'Friday afternoon.',
            status: LookingForStatus.open,
            expiresAt: DateTime.now().toUtc().add(const Duration(days: 3)),
          ),
        );
        final chatListingId = await listing(owner, 'Graphing calculator');
        final conversationId = (await endpoints.chat.startConversation(
          other.calls,
          ConversationContextKind.listing,
          chatListingId,
          'Is it still for sale?',
          requestId(),
        )).conversationId!;

        final reader = await makeStudent(sessionBuilder);
        await notify(reader, NotificationSubjectKind.listing, listingId);
        await notify(reader, NotificationSubjectKind.auction, auction.id!);
        await notify(reader, NotificationSubjectKind.service, service.id!);
        await notify(reader, NotificationSubjectKind.looking_for, post.id!);
        await notify(
          reader,
          NotificationSubjectKind.conversation,
          conversationId,
        );

        final result = await endpoints.notifications.listMyNotifications(
          reader.calls,
          pageSize: 30,
        );
        expect(result.outcome.code, OutcomeCode.success);
        final titles = {
          for (final item in result.items) item.subjectKind: item.subjectTitle,
        };
        expect(titles, {
          NotificationSubjectKind.listing: 'Organic chemistry kit',
          NotificationSubjectKind.auction: 'Mini fridge auction',
          NotificationSubjectKind.service: 'Laptop screen repair',
          NotificationSubjectKind.looking_for: 'Ride to the train station',
          NotificationSubjectKind.conversation: 'Graphing calculator',
        });
      });

      test(
        'when a subject no longer exists then its row has no title',
        () async {
          final seller = await makeStudent(sessionBuilder);
          final reader = await makeStudent(sessionBuilder);
          final goneId = await listing(seller, 'Bike lock');
          await Listing.db.deleteWhere(
            session,
            where: (t) => t.id.equals(goneId),
          );
          await notify(reader, NotificationSubjectKind.listing, goneId);
          await notify(reader, NotificationSubjectKind.auction, 2000000000);
          await notify(
            reader,
            NotificationSubjectKind.conversation,
            2000000000,
          );

          final result = await endpoints.notifications.listMyNotifications(
            reader.calls,
            pageSize: 30,
          );
          expect(result.items, hasLength(3));
          expect(result.items.map((n) => n.subjectTitle), everyElement(isNull));
        },
      );

      test('when one student marks all read then their unread count is 0 and '
          'another student\'s notifications stay unread', () async {
        final seller = await makeStudent(sessionBuilder);
        final me = await makeStudent(sessionBuilder);
        final neighbour = await makeStudent(sessionBuilder);
        final listingId = await listing(seller, 'Desk chair');
        for (var i = 0; i < 3; i++) {
          await notify(me, NotificationSubjectKind.listing, listingId);
          await notify(neighbour, NotificationSubjectKind.listing, listingId);
        }

        final marked = await endpoints.notifications.markAllMyNotificationsRead(
          me.calls,
        );
        expect(marked.outcome.code, OutcomeCode.success);

        final mine = await endpoints.notifications.listMyNotifications(
          me.calls,
          pageSize: 30,
        );
        expect(mine.unreadCount, 0);
        expect(mine.items.map((n) => n.readAt), everyElement(isNotNull));

        final theirs = await endpoints.notifications.listMyNotifications(
          neighbour.calls,
          pageSize: 30,
        );
        expect(theirs.unreadCount, 3);
        expect(theirs.items.map((n) => n.readAt), everyElement(isNull));

        final again = await endpoints.notifications.markAllMyNotificationsRead(
          me.calls,
        );
        expect(again.outcome.code, OutcomeCode.success);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
