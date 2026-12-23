// Bookmarks: turning one on and off, the owner hearing of it once, the interest points, the ids for the cards'
// marks, the Bookmarks page's two tabs with their taken-down mark, and the owner's dashboard count. Each group works
// in a college of its own.
import 'package:lcm_server/src/bookmarks/bookmarks_service.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given students who bookmark listings and services',
    (sessionBuilder, endpoints) {
      late Session session;
      late Category barbers;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        barbers = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('barber-grooming'),
        ))!;
      });
      setUp(resetRateLimits);

      Future<College> newCollege() {
        final t = requestId().substring(0, 8);
        return College.db.insertRow(
          session,
          College(
            name: 'Bookmark College $t',
            shortName: 'bm-$t',
            emailDomains: ['bm-$t.test'],
          ),
        );
      }

      Future<Service> service(
        TestStudent owner, {
        String name = 'Dorm cuts',
        ServiceStatus status = ServiceStatus.available,
        DateTime? deleteAfter,
      }) => Service.db.insertRow(
        session,
        Service(
          collegeId: owner.row.collegeId,
          ownerId: owner.id,
          categoryId: barbers.id!,
          name: name,
          description: 'Fades.',
          priceNote: r'$10',
          status: status,
          unlistedAt: status == ServiceStatus.unlisted
              ? DateTime.now().toUtc()
              : null,
          deleteAfter: deleteAfter,
        ),
      );

      Future<int> listing(TestStudent seller, {String title = 'Lamp'}) async {
        final result = await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(title: title),
          requestId(),
        );
        expect(result.outcome.code, OutcomeCode.success);
        return result.listingId!;
      }

      Future<ActionResult> set(
        TestStudent who,
        BookmarkTargetKind kind,
        int id,
        bool on,
      ) => endpoints.bookmarks.setBookmark(who.calls, kind, id, on);

      Future<int> rows(TestStudent who, BookmarkTargetKind kind, int id) =>
          Bookmark.db.count(
            session,
            where: (t) =>
                t.studentId.equals(who.id) &
                t.targetKind.equals(kind) &
                t.targetId.equals(id),
          );

      Future<List<Notification>> told(int ownerId, int subjectId) =>
          Notification.db.find(
            session,
            where: (t) =>
                t.recipientId.equals(ownerId) &
                t.kind.equals(NotificationKind.bookmark) &
                t.subjectId.equals(subjectId),
          );

      Future<double?> interest(TestStudent who, int categoryId) async =>
          (await UserCategoryInterest.db.findFirstRow(
            session,
            where: (t) =>
                t.studentId.equals(who.id) & t.categoryId.equals(categoryId),
          ))?.score;

      // -----------------------------------------------------------------------------------------------------
      group('when a student turns a bookmark on and off', () {
        late TestStudent owner;
        late TestStudent fan;
        late Service shop;

        setUpAll(() async {
          final college = await newCollege();
          owner = await makeStudent(sessionBuilder, collegeId: college.id);
          fan = await makeStudent(sessionBuilder, collegeId: college.id);
          shop = await service(owner);
        });

        test('then on, on again, off, off again and on leave one row, and the '
            'points and the notification come once', () async {
          final kind = BookmarkTargetKind.service;
          expect(
            (await set(fan, kind, shop.id!, true)).outcome.code,
            OutcomeCode.success,
          );
          expect(await rows(fan, kind, shop.id!), 1);
          expect(await interest(fan, barbers.id!), closeTo(3.0, 0.001));
          expect(await told(owner.id, shop.id!), hasLength(1));

          // Already on: nothing changes.
          expect(
            (await set(fan, kind, shop.id!, true)).outcome.code,
            OutcomeCode.success,
          );
          expect(await rows(fan, kind, shop.id!), 1);
          expect(await interest(fan, barbers.id!), closeTo(3.0, 0.001));

          expect(
            (await set(fan, kind, shop.id!, false)).outcome.code,
            OutcomeCode.success,
          );
          expect(await rows(fan, kind, shop.id!), 0);
          expect(
            (await set(fan, kind, shop.id!, false)).outcome.code,
            OutcomeCode.success,
          );

          // On again: the row comes back, but the points were given and the owner told already.
          expect(
            (await set(fan, kind, shop.id!, true)).outcome.code,
            OutcomeCode.success,
          );
          expect(await rows(fan, kind, shop.id!), 1);
          expect(await interest(fan, barbers.id!), closeTo(3.0, 0.001));
          final notes = await told(owner.id, shop.id!);
          expect(notes, hasLength(1));
          expect(notes.single.actorId, fan.id);
          expect(notes.single.subjectKind, NotificationSubjectKind.service);
        });

        test(
          'then the owner\'s bell names the student who bookmarked',
          () async {
            final list = await endpoints.notifications.listMyNotifications(
              owner.calls,
              pageSize: 30,
            );
            final note = list.items.firstWhere(
              (n) =>
                  n.kind == NotificationKind.bookmark && n.subjectId == shop.id,
            );
            expect(note.actorUsername, fan.row.username);
          },
        );

        test(
          'then a listing works the same way and tells its seller',
          () async {
            final seller = await makeStudent(
              sessionBuilder,
              collegeId: owner.row.collegeId,
            );
            final id = await listing(seller);
            final kind = BookmarkTargetKind.listing;
            await set(fan, kind, id, true);
            await set(fan, kind, id, false);
            await set(fan, kind, id, true);
            expect(await rows(fan, kind, id), 1);
            final notes = await told(seller.id, id);
            expect(notes, hasLength(1));
            expect(notes.single.subjectKind, NotificationSubjectKind.listing);
          },
        );

        test('then the points and the notification each happen exactly once '
            'across on, off, on for a listing', () async {
          final seller = await makeStudent(
            sessionBuilder,
            collegeId: owner.row.collegeId,
          );
          final reader = await makeStudent(
            sessionBuilder,
            collegeId: owner.row.collegeId,
          );
          final id = await listing(seller, title: 'Once lamp');
          final category = (await Listing.db.findById(session, id))!.categoryId;
          final kind = BookmarkTargetKind.listing;
          for (final on in [true, false, true, false, true]) {
            expect(
              (await set(reader, kind, id, on)).outcome.code,
              OutcomeCode.success,
            );
          }
          expect(await rows(reader, kind, id), 1);
          expect(await interest(reader, category), closeTo(3.0, 0.001));
          final notes = await told(seller.id, id);
          expect(notes, hasLength(1));
          expect(notes.single.actorId, reader.id);
        });

        test(
          'then bookmarking one\'s own service is allowed, scores nothing and '
          'tells nobody',
          () async {
            final mine = await service(owner, name: 'My own cuts');
            final before = await interest(owner, barbers.id!);
            final result = await set(
              owner,
              BookmarkTargetKind.service,
              mine.id!,
              true,
            );
            expect(result.outcome.code, OutcomeCode.success);
            expect(await rows(owner, BookmarkTargetKind.service, mine.id!), 1);
            expect(await told(owner.id, mine.id!), isEmpty);
            expect(await interest(owner, barbers.id!), before);
          },
        );

        test('then the owner\'s dashboard bookmark count moves', () async {
          final counted = await service(owner, name: 'Counted cuts');
          Future<int> count() async {
            final mine = await endpoints.business.getMyBusiness(owner.calls);
            return mine.business!.services
                .singleWhere((s) => s.id == counted.id)
                .bookmarksTotal;
          }

          expect(await count(), 0);
          await set(fan, BookmarkTargetKind.service, counted.id!, true);
          expect(await count(), 1);
          await set(fan, BookmarkTargetKind.service, counted.id!, false);
          expect(await count(), 0);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a student bookmarks what they may not', () {
        late TestStudent owner;
        late TestStudent fan;

        setUpAll(() async {
          final college = await newCollege();
          owner = await makeStudent(sessionBuilder, collegeId: college.id);
          fan = await makeStudent(sessionBuilder, collegeId: college.id);
        });

        Future<void> refused(BookmarkTargetKind kind, int id) async {
          final result = await set(fan, kind, id, true);
          expect(result.outcome.code, OutcomeCode.forbidden);
          expect(result.outcome.reason, BookmarksService.notBookmarkable);
          expect(await rows(fan, kind, id), 0);
        }

        test('then another college\'s, an unavailable and a missing target are '
            'refused in the same words', () async {
          final foreigner = await makeStudent(
            sessionBuilder,
            collegeId: (await newCollege()).id,
          );
          await refused(
            BookmarkTargetKind.service,
            (await service(foreigner)).id!,
          );
          for (final status in [
            ServiceStatus.pending_review,
            ServiceStatus.rejected,
            ServiceStatus.unlisted,
          ]) {
            await refused(
              BookmarkTargetKind.service,
              (await service(owner, status: status)).id!,
            );
          }
          await refused(BookmarkTargetKind.service, 1 << 30);
          await refused(BookmarkTargetKind.listing, 1 << 30);

          // A listing taken down cannot be bookmarked; one of another college neither.
          final down = await listing(owner);
          await endpoints.listings.delistMyListing(owner.calls, down);
          await refused(BookmarkTargetKind.listing, down);
          final foreignListing = await Listing.db.insertRow(
            session,
            Listing(
              collegeId: foreigner.row.collegeId,
              sellerId: foreigner.id,
              categoryId: (await Category.db.findFirstRow(
                session,
                where: (t) => t.slug.equals('textbooks'),
              ))!.id!,
              title: 'Far lamp',
              description: '',
              condition: ListingCondition.good,
              saleFormat: SaleFormat.free,
            ),
          );
          await refused(BookmarkTargetKind.listing, foreignListing.id!);
        });

        test('then turning off works even for something gone', () async {
          final result = await set(
            fan,
            BookmarkTargetKind.service,
            1 << 30,
            false,
          );
          expect(result.outcome.code, OutcomeCode.success);
        });

        test(
          'then staff and students still in the wizard cannot bookmark, and a '
          'developer bookmarks like any student',
          () async {
            final shop = await service(owner, name: 'Staff test cuts');
            final staff = await promote(
              sessionBuilder,
              await makeStudent(sessionBuilder, collegeId: owner.row.collegeId),
              StudentRole.college_staff,
            );
            final asStaff = await endpoints.bookmarks.setBookmark(
              staff.calls,
              BookmarkTargetKind.service,
              shop.id!,
              true,
            );
            expect(asStaff.outcome.code, OutcomeCode.forbidden);
            expect(asStaff.outcome.reason, BookmarksService.studentsOnly);
            final newcomer = await makeStudent(
              sessionBuilder,
              collegeId: owner.row.collegeId,
              onboarded: false,
            );
            final asNewcomer = await endpoints.bookmarks.setBookmark(
              newcomer.calls,
              BookmarkTargetKind.service,
              shop.id!,
              true,
            );
            expect(asNewcomer.outcome.code, OutcomeCode.forbidden);
            final developer = await promote(
              sessionBuilder,
              await makeStudent(sessionBuilder, collegeId: owner.row.collegeId),
              StudentRole.developer,
            );
            final asDeveloper = await endpoints.bookmarks.setBookmark(
              developer.calls,
              BookmarkTargetKind.service,
              shop.id!,
              true,
            );
            expect(
              asDeveloper.outcome.code,
              OutcomeCode.success,
              reason: asDeveloper.outcome.reason,
            );
          },
        );
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a student reads their bookmarks', () {
        late TestStudent owner;
        late TestStudent fan;
        late List<Service> shops;
        late Service closed;
        late Service expired;
        late Service deleted;
        late int lamp;
        late int desk;

        setUpAll(() async {
          final college = await newCollege();
          owner = await makeStudent(sessionBuilder, collegeId: college.id);
          fan = await makeStudent(sessionBuilder, collegeId: college.id);
          shops = [
            for (var i = 0; i < 5; i++) await service(owner, name: 'Shop $i'),
          ];
          closed = await service(owner, name: 'Closing shop');
          expired = await service(owner, name: 'Expiring shop');
          deleted = await service(owner, name: 'Deleted shop');
          lamp = await listing(owner, title: 'Lamp');
          desk = await listing(owner, title: 'Desk');

          // Bookmarked oldest to newest: shops 0..4, then the three that leave, then the two listings.
          for (final s in [...shops, closed, expired, deleted]) {
            expect(
              (await set(
                fan,
                BookmarkTargetKind.service,
                s.id!,
                true,
              )).outcome.code,
              OutcomeCode.success,
            );
          }
          await set(fan, BookmarkTargetKind.listing, lamp, true);
          await set(fan, BookmarkTargetKind.listing, desk, true);

          // Then: one taken down and kept, one past its keep window, one deleted for good, one listing down.
          final now = DateTime.now().toUtc();
          await Service.db.updateRow(
            session,
            closed.copyWith(
              status: ServiceStatus.unlisted,
              unlistedAt: now,
              deleteAfter: now.add(const Duration(days: 30)),
            ),
          );
          await Service.db.updateRow(
            session,
            expired.copyWith(
              status: ServiceStatus.unlisted,
              unlistedAt: now.subtract(const Duration(days: 31)),
              deleteAfter: now.subtract(const Duration(days: 1)),
            ),
          );
          await ServiceView.db.deleteWhere(
            session,
            where: (t) => t.serviceId.equals(deleted.id!),
          );
          await Service.db.deleteRow(session, deleted);
          await endpoints.listings.delistMyListing(owner.calls, lamp);
        });

        test('then the ids come as two lists, newest bookmark first', () async {
          final ids = await endpoints.bookmarks.getMyBookmarkIds(fan.calls);
          expect(ids.outcome.code, OutcomeCode.success);
          expect(ids.listingIds, [desk, lamp]);
          expect(ids.serviceIds.take(3), [deleted.id, expired.id, closed.id]);
          expect(ids.serviceIds, hasLength(8));
        });

        test('then the services tab lists newest first, pages, marks the '
            'taken-down one and leaves out what is gone', () async {
          final first = await endpoints.bookmarks.listMyBookmarks(
            fan.calls,
            BookmarkTargetKind.service,
            pageSize: 4,
          );
          expect(first.outcome.code, OutcomeCode.success);
          expect(first.items.map((e) => e.targetId), [
            closed.id,
            shops[4].id,
            shops[3].id,
            shops[2].id,
          ]);
          expect(first.nextCursor, isNotNull);
          final top = first.items.first;
          expect(top.kind, BookmarkTargetKind.service);
          expect(top.available, isFalse);
          expect(top.deleteAfter, isNotNull);
          expect(top.service!.status, ServiceStatus.unlisted);
          expect(top.service!.name, 'Closing shop');
          expect(top.listing, isNull);
          final open = first.items[1];
          expect(open.available, isTrue);
          expect(open.deleteAfter, isNull);
          expect(open.service!.ownerUsername, owner.row.username);

          final second = await endpoints.bookmarks.listMyBookmarks(
            fan.calls,
            BookmarkTargetKind.service,
            cursor: first.nextCursor,
            pageSize: 4,
          );
          expect(second.items.map((e) => e.targetId), [
            shops[1].id,
            shops[0].id,
          ]);
          expect(second.nextCursor, isNull);
        });

        test('then the items tab carries listing cards, the taken-down one '
            'marked', () async {
          final page = await endpoints.bookmarks.listMyBookmarks(
            fan.calls,
            BookmarkTargetKind.listing,
            pageSize: 20,
          );
          expect(page.items.map((e) => e.targetId), [desk, lamp]);
          expect(page.items.first.available, isTrue);
          expect(page.items.first.listing!.title, 'Desk');
          expect(page.items.first.service, isNull);
          expect(page.items.last.available, isFalse);
          expect(page.items.last.listing!.status, ListingStatus.unbrowsable);
        });

        test('then a page holds at most 50', () async {
          final collector = await makeStudent(
            sessionBuilder,
            collegeId: owner.row.collegeId,
          );
          final many = await Service.db.insert(session, [
            for (var i = 0; i < 53; i++)
              Service(
                collegeId: owner.row.collegeId,
                ownerId: owner.id,
                categoryId: barbers.id!,
                name: 'Many $i',
                description: 'Cuts.',
                status: ServiceStatus.available,
              ),
          ]);
          await Bookmark.db.insert(session, [
            for (final s in many)
              Bookmark(
                studentId: collector.id,
                targetKind: BookmarkTargetKind.service,
                targetId: s.id!,
              ),
          ]);
          final first = await endpoints.bookmarks.listMyBookmarks(
            collector.calls,
            BookmarkTargetKind.service,
            pageSize: 500,
          );
          expect(first.items, hasLength(50));
          final second = await endpoints.bookmarks.listMyBookmarks(
            collector.calls,
            BookmarkTargetKind.service,
            cursor: first.nextCursor,
            pageSize: 500,
          );
          expect(second.items, hasLength(3));
          expect(second.nextCursor, isNull);
          expect(
            {...first.items, ...second.items}.map((e) => e.targetId).toSet(),
            hasLength(53),
          );
        });

        test('then another student sees none of them', () async {
          final other = await makeStudent(
            sessionBuilder,
            collegeId: owner.row.collegeId,
          );
          final ids = await endpoints.bookmarks.getMyBookmarkIds(other.calls);
          expect(ids.listingIds, isEmpty);
          expect(ids.serviceIds, isEmpty);
          final page = await endpoints.bookmarks.listMyBookmarks(
            other.calls,
            BookmarkTargetKind.service,
            pageSize: 20,
          );
          expect(page.items, isEmpty);
        });
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
