// The hourly clean-up's steps for taken-down listings and services (ListingsService.sweepUnlisted and
// BusinessService.sweepUnlisted, export F, spec 3.2): a post is deleted for good once its delete_after has come,
// with everything of it except the chats about it. TB3, the SDD's acceptance test, is here as far as it can run
// before photos can be uploaded. A file of its own, because the steps look at every post there is: in a shared
// file they would delete another test's late rows.
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/businesses/business_service.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/listings/auction_service.dart';
import 'package:lcm_server/src/listings/listings_service.dart';
import 'package:lcm_server/src/matching/embedder.dart';
import 'package:lcm_server/src/settings/settings_registry.dart';
import 'package:lcm_server/src/settings/settings_service.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'cleanup_support.dart';
import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given listings and services that were taken down',
    (sessionBuilder, endpoints) {
      const listings = ListingsService();
      const business = BusinessService();
      const auctions = AuctionService();
      const limit = Timeout(Duration(seconds: 60));
      final lines = HousekeeperLines();
      late Session session;
      late ChatTools chats;
      late TestStudent developer;
      late TestStudent seller;
      late TestStudent buyer;
      late Category serviceCategory;
      late Category requestCategory;

      setUpAll(() async {
        session = sessionBuilder.build();
        chats = ChatTools(endpoints, session);
        await lander(session);
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        seller = await makeStudent(sessionBuilder);
        buyer = await makeStudent(sessionBuilder);
        serviceCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('tech-repair'),
        ))!;
        requestCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('rides'),
        ))!;
      });
      setUp(() {
        resetRateLimits();
        restoreMarketClock();
        // Every sign-in is a fresh one, for the developer's Put back.
        final now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        lines.listen();
      });
      tearDown(lines.stop);
      tearDownAll(() {
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
        SettingsService.forgetCached();
      });

      String tag() => requestId().substring(0, 8);

      /// A fixed-price listing of the seller's, under a title nothing else has.
      Future<({int id, String title})> post() async {
        final title = 'Graphing calculator ${tag()}';
        final created = await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(title: title),
          requestId(),
        );
        expect(created.outcome.code, OutcomeCode.success);
        return (id: created.listingId!, title: title);
      }

      /// The buyer asks about the listing and the seller answers: a chat with two messages. Returns its id.
      Future<int> chatAboutListing(int listingId) async {
        final started = await endpoints.chat.startConversation(
          buyer.calls,
          ConversationContextKind.listing,
          listingId,
          'Is it still available?',
          requestId(),
        );
        expect(started.outcome.code, OutcomeCode.success);
        final answered = await chats.say(
          seller,
          started.conversationId!,
          'Yes.',
        );
        expect(answered.outcome.code, OutcomeCode.success);
        return started.conversationId!;
      }

      Future<void> takeDown(int listingId) async {
        final down = await endpoints.listings.delistMyListing(
          seller.calls,
          listingId,
        );
        expect(down.outcome.code, OutcomeCode.success);
      }

      /// Moves a taken-down listing's delete_after to [ago] before now, the way a test makes an auction due.
      Future<void> listingOverdue(
        int listingId, {
        Duration ago = const Duration(seconds: 1),
      }) async {
        final moved = await Listing.db.updateWhere(
          session,
          columnValues: (t) => [
            t.deleteAfter(DateTime.now().toUtc().subtract(ago)),
          ],
          where: (t) =>
              t.id.equals(listingId) &
              t.status.equals(ListingStatus.unbrowsable),
        );
        expect(moved, hasLength(1));
      }

      /// A listing that was taken down and is past its date.
      Future<int> overdueListing({
        Duration ago = const Duration(seconds: 1),
      }) async {
        final listing = await post();
        await takeDown(listing.id);
        await listingOverdue(listing.id, ago: ago);
        return listing.id;
      }

      Future<Listing?> listingRow(int id) => Listing.db.findById(session, id);

      /// How many rows name the listing, table by table, for every table that names a listing by a plain number or
      /// by a link, other than the ones that are kept on purpose (a rating of its seller, the audit log, the
      /// "Already on LCM?" records, the chats).
      Future<Map<String, int>> rowsNaming(int listingId, int? auctionId) async {
        Future<int> count(String sql) async =>
            ((await session.db.unsafeQuery(sql)).first[0] as num).toInt();
        return {
          'listing': await count(
            'SELECT count(*) FROM listing WHERE id = $listingId',
          ),
          'listing_search': await count(
            'SELECT count(*) FROM listing_search WHERE listing_id = $listingId',
          ),
          'listing_view': await count(
            'SELECT count(*) FROM listing_view WHERE listing_id = $listingId',
          ),
          'bookmark': await count(
            'SELECT count(*) FROM bookmark '
            "WHERE target_kind = 'listing' AND target_id = $listingId",
          ),
          'notification': await count(
            'SELECT count(*) FROM notification '
            "WHERE subject_kind = 'listing' AND subject_id = $listingId",
          ),
          'photo': await count(
            'SELECT count(*) FROM photo WHERE listing_id = $listingId',
          ),
          'embedding': await count(
            'SELECT count(*) FROM embedding '
            "WHERE kind = 'listing' AND target_id = $listingId",
          ),
          'match_alert': await count(
            'SELECT count(*) FROM match_alert '
            "WHERE target_kind = 'listing' AND target_id = $listingId",
          ),
          if (auctionId != null) ...{
            'auction': await count(
              'SELECT count(*) FROM auction WHERE listing_id = $listingId',
            ),
            'bid': await count(
              'SELECT count(*) FROM bid WHERE auction_id = $auctionId',
            ),
            'auction_follow': await count(
              'SELECT count(*) FROM auction_follow '
              'WHERE auction_id = $auctionId',
            ),
            'auction notification': await count(
              'SELECT count(*) FROM notification '
              "WHERE subject_kind = 'auction' AND subject_id = $auctionId",
            ),
          },
        };
      }

      /// An approved service of the seller's with a poster, a chat where both wrote, a bookmark, a view, a rating
      /// and a notice.
      Future<({Service service, int chatId})> busyService() async {
        final poster = await Photo.db.insertRow(
          session,
          Photo(
            ownerId: seller.id,
            purpose: PhotoPurpose.service_poster,
            objectKey: 'posters/${newUserId()}.webp',
            contentType: 'image/webp',
            bytes: 2000,
            status: PhotoStatus.ready,
          ),
        );
        final service = await Service.db.insertRow(
          session,
          Service(
            collegeId: seller.row.collegeId,
            ownerId: seller.id,
            categoryId: serviceCategory.id!,
            name: 'Laptop fixes ${tag()}',
            description: 'Screens and batteries.',
            posterPhotoId: poster.id,
            status: ServiceStatus.available,
          ),
        );
        final chat = await endpoints.chat.startConversation(
          buyer.calls,
          ConversationContextKind.service,
          service.id!,
          'Can you fix a cracked screen?',
          requestId(),
        );
        expect(chat.outcome.code, OutcomeCode.success);
        await chats.say(seller, chat.conversationId!, 'Bring it over.');
        await Bookmark.db.insertRow(
          session,
          Bookmark(
            studentId: buyer.id,
            targetKind: BookmarkTargetKind.service,
            targetId: service.id!,
          ),
        );
        await ServiceView.db.insertRow(
          session,
          ServiceView(
            studentId: buyer.id,
            serviceId: service.id!,
            viewedOn: DateTime.utc(2026, 12, 1),
          ),
        );
        await Rating.db.insertRow(
          session,
          Rating(
            collegeId: service.collegeId,
            raterId: buyer.id,
            serviceId: service.id,
            stars: 5,
            basedOnKind: RatingBasisKind.service_chat,
            basedOnId: chat.conversationId!,
          ),
        );
        await Notification.db.insertRow(
          session,
          Notification(
            recipientId: seller.id,
            actorId: buyer.id,
            kind: NotificationKind.bookmark,
            subjectKind: NotificationSubjectKind.service,
            subjectId: service.id!,
          ),
        );
        return (service: service, chatId: chat.conversationId!);
      }

      Future<void> takeServiceDown(int serviceId) async {
        final down = await endpoints.business.delistMyService(
          seller.calls,
          serviceId,
        );
        expect(down.outcome.code, OutcomeCode.success);
      }

      Future<void> serviceOverdue(
        int serviceId, {
        Duration ago = const Duration(seconds: 1),
      }) async {
        final moved = await Service.db.updateWhere(
          session,
          columnValues: (t) => [
            t.deleteAfter(DateTime.now().toUtc().subtract(ago)),
          ],
          where: (t) =>
              t.id.equals(serviceId) & t.status.equals(ServiceStatus.unlisted),
        );
        expect(moved, hasLength(1));
      }

      /// How many rows name the service, table by table.
      Future<Map<String, int>> rowsNamingService(Service service) async {
        Future<int> count(String sql) async =>
            ((await session.db.unsafeQuery(sql)).first[0] as num).toInt();
        final id = service.id!;
        return {
          'service': await count(
            'SELECT count(*) FROM service WHERE id = $id',
          ),
          'service_view': await count(
            'SELECT count(*) FROM service_view WHERE service_id = $id',
          ),
          'bookmark': await count(
            'SELECT count(*) FROM bookmark '
            "WHERE target_kind = 'service' AND target_id = $id",
          ),
          'notification': await count(
            'SELECT count(*) FROM notification '
            "WHERE subject_kind = 'service' AND subject_id = $id",
          ),
          'rating': await count(
            'SELECT count(*) FROM rating WHERE service_id = $id',
          ),
          'photo': await count(
            'SELECT count(*) FROM photo WHERE id = ${service.posterPhotoId}',
          ),
        };
      }

      /// A trigger that refuses the delete of one row of [table], until the test ends.
      Future<void> refuseDeleteOf(String table, int id) async {
        await session.db.unsafeSimpleExecute('''
CREATE FUNCTION refuse_delete_$table() RETURNS trigger AS \$\$
BEGIN
  IF OLD.id = $id THEN RAISE EXCEPTION 'refused'; END IF;
  RETURN OLD;
END \$\$ LANGUAGE plpgsql;
CREATE TRIGGER refuse_delete_$table BEFORE DELETE ON "$table"
  FOR EACH ROW EXECUTE FUNCTION refuse_delete_$table();
''');
      }

      Future<void> allowDeletesOf(String table) =>
          session.db.unsafeSimpleExecute(
            'DROP TRIGGER IF EXISTS refuse_delete_$table ON "$table"; '
            'DROP FUNCTION IF EXISTS refuse_delete_$table();',
          );

      // -----------------------------------------------------------------------------------------------------
      // Listings
      // -----------------------------------------------------------------------------------------------------

      test(
        'FC10 (TB3): when a listing is posted, found, taken down and its '
        'date comes then the sweep deletes every row that named it, and the '
        'chat about it stays with its messages',
        () async {
          // Posted, and found by search.
          final listing = await post();
          final found = await endpoints.listings.searchListings(
            buyer.calls,
            query: listing.title,
            sort: ListingSort.relevance,
            pageSize: 20,
          );
          expect([for (final card in found.items) card.id], [listing.id]);

          // Things that name it: a view, a chat, a bookmark, a notice, a photo row, a meaning vector, a match alert.
          final opened = await endpoints.listings.getListing(
            buyer.calls,
            listing.id,
          );
          expect(opened.listing, isNotNull);
          final chatId = await chatAboutListing(listing.id);
          await Bookmark.db.insertRow(
            session,
            Bookmark(
              studentId: buyer.id,
              targetKind: BookmarkTargetKind.listing,
              targetId: listing.id,
            ),
          );
          await Notification.db.insertRow(
            session,
            Notification(
              recipientId: seller.id,
              actorId: buyer.id,
              kind: NotificationKind.bookmark,
              subjectKind: NotificationSubjectKind.listing,
              subjectId: listing.id,
            ),
          );
          await Photo.db.insertRow(
            session,
            Photo(
              ownerId: seller.id,
              listingId: listing.id,
              purpose: PhotoPurpose.listing,
              position: 0,
              objectKey: 'listings/${newUserId()}.webp',
              contentType: 'image/webp',
              bytes: 2000,
              status: PhotoStatus.ready,
            ),
          );
          await Embedding.db.insertRow(
            session,
            Embedding(
              collegeId: seller.row.collegeId,
              kind: EmbeddingKind.listing,
              targetId: listing.id,
              model: embeddingModel,
              embedding: Vector(List.filled(768, 0.1)),
              fingerprint: 'abc',
            ),
          );
          final request = await LookingForPost.db.insertRow(
            session,
            LookingForPost(
              collegeId: buyer.row.collegeId,
              requesterId: buyer.id,
              categoryId: requestCategory.id!,
              title: 'A calculator ${tag()}',
              details: 'For statistics.',
              expiresAt: DateTime.now().toUtc().add(const Duration(days: 20)),
            ),
          );
          await MatchAlert.db.insertRow(
            session,
            MatchAlert(
              postId: request.id!,
              recipientId: buyer.id,
              targetKind: AnswerTargetKind.listing,
              targetId: listing.id,
              score: 0.5,
            ),
          );
          // Kept on purpose: the buyer's rating of the seller names the sale by number only.
          final rating = await Rating.db.insertRow(
            session,
            Rating(
              collegeId: seller.row.collegeId,
              raterId: buyer.id,
              ratedStudentId: seller.id,
              stars: 5,
              basedOnKind: RatingBasisKind.sale,
              basedOnId: listing.id,
            ),
          );
          addTearDown(() => Rating.db.deleteRow(session, rating));

          // Taken down: veiled for the buyer, whole for the seller.
          await takeDown(listing.id);
          final veiled = await endpoints.listings.getListing(
            buyer.calls,
            listing.id,
          );
          expect(veiled.outcome.code, OutcomeCode.success);
          expect(veiled.unavailable, isTrue);
          expect(veiled.listing, isNull);
          final mine = await endpoints.listings.getListing(
            seller.calls,
            listing.id,
          );
          expect(mine.listing!.title, listing.title);
          final gone = await endpoints.listings.searchListings(
            buyer.calls,
            query: listing.title,
            sort: ListingSort.relevance,
            pageSize: 20,
          );
          expect(gone.items, isEmpty);

          // Its date has not come: the sweep leaves it.
          expect(await listings.sweepUnlisted(session), 0);
          final before = await rowsNaming(listing.id, null);
          expect(
            before.values,
            everyElement(greaterThan(0)),
            reason: '$before',
          );
          final messages = await chats.messageCount(chatId);
          final chatNotices = await chats.noticeCount(chatId);
          expect(messages, 2);
          expect(chatNotices, greaterThan(0));

          // The test-shortened deadline, and the sweep.
          await listingOverdue(listing.id);
          expect(await listings.sweepUnlisted(session), 1);
          final after = await rowsNaming(listing.id, null);
          expect(after.values, everyElement(0), reason: '$after');
          expect(lines.complained, isEmpty);

          // Nothing of the listing remains except the chat, which keeps its messages and its notices.
          expect(await chats.exists(chatId), isTrue);
          expect(await chats.messageCount(chatId), messages);
          expect(await chats.noticeCount(chatId), chatNotices);
          final list = await endpoints.chat.listMyConversations(
            buyer.calls,
            pageSize: 20,
          );
          final row = list.items.singleWhere((c) => c.id == chatId);
          expect(row.contextAvailable, isFalse);
          expect(row.contextTitle, isNull);
          // The two can still write to each other in it.
          final more = await chats.say(buyer, chatId, 'Thanks again.');
          expect(more.outcome.code, OutcomeCode.success);
          // The listing itself is gone for both.
          for (final who in [buyer, seller]) {
            final read = await endpoints.listings.getListing(
              who.calls,
              listing.id,
            );
            expect(read.outcome.code, OutcomeCode.forbidden);
          }
          // Not deleted: the rating of the seller, and the request the match alert was about.
          expect(await Rating.db.findById(session, rating.id!), isNotNull);
          expect(
            await LookingForPost.db.findById(session, request.id!),
            isNotNull,
          );
          // The second half of TB3, the photo files in S3, waits for export H: no photo can be uploaded yet.
        },
      );

      test('FC11: when an auction listing with bids is past its date '
          'then its auction, bids, follows and their notices go with it, and '
          'the chat LCM opened for the winner stays', () async {
        final posted = await postAuction(endpoints, session, seller);
        expect(
          (await bid(endpoints, buyer, posted.auctionId, 1000)).outcome.code,
          OutcomeCode.success,
        );
        await makeDue(session, posted.auctionId);
        expect(await auctions.closeIfDue(session, posted.auctionId), isTrue);
        final wonChat = (await Conversation.db.findFirstRow(
          session,
          where: (t) =>
              t.contextKind.equals(ConversationContextKind.listing) &
              t.contextId.equals(posted.listingId),
        ))!;
        await takeDown(posted.listingId);
        await listingOverdue(posted.listingId);
        final before = await rowsNaming(posted.listingId, posted.auctionId);
        expect(before['auction'], 1);
        expect(before['bid'], 1);
        expect(before['auction notification'], greaterThan(0));

        expect(await listings.sweepUnlisted(session), 1);
        final after = await rowsNaming(posted.listingId, posted.auctionId);
        expect(after.values, everyElement(0), reason: '$after');
        expect(await chats.exists(wonChat.id!), isTrue);
        expect(await chats.messageCount(wonChat.id!), 1);
      });

      test(
        'FC12: when a developer presses Put back between the sweep\'s read '
        'and its delete then the listing stays and is back on the board',
        () async {
          final id = await overdueListing();
          final held = await holdRow(session, 'listing', id);
          addTearDown(held.release);
          // First in line for the row: Put back. Second: the sweep, which read its list before Put back landed.
          final putBack = endpoints.admin.setListingListed(
            developer.calls,
            id,
            true,
          );
          await waitForLockWaiters(session, 1);
          final sweep = listings.sweepUnlisted(session);
          await waitForLockWaiters(session, 2);
          await held.release();
          expect((await putBack).outcome.code, OutcomeCode.success);
          expect(await sweep, 0);
          final row = (await listingRow(id))!;
          expect(row.status, ListingStatus.available);
          expect(row.deleteAfter, isNull);
        },
        timeout: limit,
      );

      test('FC13: when a taken-down listing has no delete date, or one still '
          'ahead, or a listing with a past date is up, then the sweep leaves '
          'each of them', () async {
        final ahead = await post();
        await takeDown(ahead.id);
        final noDate = await post();
        await takeDown(noDate.id);
        await Listing.db.updateWhere(
          session,
          columnValues: (t) => [t.deleteAfter(null)],
          where: (t) => t.id.equals(noDate.id),
        );
        // Only a hand edit of the table makes this one: a listing on the board with a date in the past.
        final up = await post();
        await Listing.db.updateWhere(
          session,
          columnValues: (t) => [
            t.deleteAfter(
              DateTime.now().toUtc().subtract(const Duration(days: 1)),
            ),
          ],
          where: (t) => t.id.equals(up.id),
        );
        addTearDown(
          () => Listing.db.updateWhere(
            session,
            columnValues: (t) => [t.deleteAfter(null)],
            where: (t) => t.id.equals(up.id),
          ),
        );
        expect(await listings.sweepUnlisted(session), 0);
        for (final id in [ahead.id, noDate.id, up.id]) {
          expect(await listingRow(id), isNotNull);
        }
      });

      test('FC14: when more listings are past their date than one run may '
          'delete then the longest overdue go first and the next run takes '
          'the rest', () async {
        final newest = await overdueListing(ago: const Duration(hours: 1));
        final oldest = await overdueListing(ago: const Duration(days: 3));
        final middle = await overdueListing(ago: const Duration(days: 1));
        expect(await listings.sweepUnlisted(session, limit: 2), 2);
        expect(await listingRow(oldest), isNull);
        expect(await listingRow(middle), isNull);
        expect(await listingRow(newest), isNotNull);
        expect(await listings.sweepUnlisted(session, limit: 2), 1);
        expect(await listingRow(newest), isNull);
      });

      test('FC15: when deleting one listing fails '
          'then the next one is still deleted, the failed one is whole, and '
          'the line names it by id and the kind of error only', () async {
        final bad = await post();
        final badChat = await chatAboutListing(bad.id);
        await takeDown(bad.id);
        await listingOverdue(bad.id, ago: const Duration(days: 2));
        final good = await overdueListing();
        await refuseDeleteOf('listing', bad.id);
        addTearDown(() => allowDeletesOf('listing'));

        final before = await rowsNaming(bad.id, null);
        expect(await listings.sweepUnlisted(session), 1);
        expect(await listingRow(good), isNull);
        // Rolled back whole: what the delete had already taken from the failed one is there again.
        expect(await rowsNaming(bad.id, null), before);
        expect(lines.complained, hasLength(1));
        expect(
          lines.complained.single,
          matches(
            RegExp(
              '^LCM housekeeper: listing ${bad.id} was not deleted: '
              r'\w+\.$',
            ),
          ),
        );
        expect(lines.complained.single, isNot(contains(bad.title)));

        // The next run finishes it.
        await allowDeletesOf('listing');
        expect(await listings.sweepUnlisted(session), 1);
        expect(await listingRow(bad.id), isNull);
        expect(await chats.exists(badChat), isTrue);
      });

      test('FC16: when the sweep only counts then it says how many listings '
          'it would delete and leaves every table as it was', () async {
        final listing = await post();
        await chatAboutListing(listing.id);
        await takeDown(listing.id);
        await listingOverdue(listing.id);
        await overdueListing();
        final before = await tableFingerprints(session);
        expect(await listings.sweepUnlisted(session, countOnly: true), 2);
        expect(await tableFingerprints(session), before);
        // The count was right.
        expect(await listings.sweepUnlisted(session), 2);
      });

      test('FC17: when a listing is taken down then its seller is sent the '
          'date it will be deleted, by the rule in force, on its page and in '
          'the taken-down list; a listing that is up has none', () async {
        final listing = await post();
        final up = await endpoints.listings.getListing(
          seller.calls,
          listing.id,
        );
        expect(up.listing!.deleteAfter, isNull);

        final saved = await endpoints.admin.setSetting(
          developer.calls,
          SettingKeys.unlistedRetentionDays,
          '10',
        );
        expect(saved.outcome.code, OutcomeCode.success);
        addTearDown(
          () => endpoints.admin.resetSetting(
            developer.calls,
            SettingKeys.unlistedRetentionDays,
          ),
        );
        await takeDown(listing.id);
        final row = (await listingRow(listing.id))!;
        expect(
          row.deleteAfter!.difference(row.unlistedAt!),
          const Duration(days: 10),
        );

        final down = await endpoints.listings.getListing(
          seller.calls,
          listing.id,
        );
        expect(down.listing!.deleteAfter, row.deleteAfter);
        final list = await endpoints.listings.listMyTakenDownListings(
          seller.calls,
        );
        final entry = list.listings.singleWhere(
          (l) => l.listing.id == listing.id,
        );
        expect(entry.deleteAfter, row.deleteAfter);
        expect(entry.takenDownAt, row.unlistedAt);
      });

      // -----------------------------------------------------------------------------------------------------
      // Services
      // -----------------------------------------------------------------------------------------------------

      test('FC18: when a service was taken off the hub and its date comes '
          'then the sweep deletes every row that named it, its ratings too, '
          'and the chat about it stays with its messages', () async {
        final busy = await busyService();
        await takeServiceDown(busy.service.id!);
        // Its date has not come.
        expect(await business.sweepUnlisted(session), 0);
        final before = await rowsNamingService(busy.service);
        expect(before.values, everyElement(greaterThan(0)), reason: '$before');
        final messages = await chats.messageCount(busy.chatId);
        final chatNotices = await chats.noticeCount(busy.chatId);
        expect(messages, 2);
        expect(chatNotices, greaterThan(0));

        await serviceOverdue(busy.service.id!);
        expect(await business.sweepUnlisted(session), 1);
        final after = await rowsNamingService(busy.service);
        expect(after.values, everyElement(0), reason: '$after');
        expect(lines.complained, isEmpty);

        expect(await chats.exists(busy.chatId), isTrue);
        expect(await chats.messageCount(busy.chatId), messages);
        expect(await chats.noticeCount(busy.chatId), chatNotices);
        final list = await endpoints.chat.listMyConversations(
          buyer.calls,
          pageSize: 20,
        );
        final row = list.items.singleWhere((c) => c.id == busy.chatId);
        expect(row.contextAvailable, isFalse);
        expect(row.contextTitle, isNull);
        final more = await chats.say(buyer, busy.chatId, 'Thanks again.');
        expect(more.outcome.code, OutcomeCode.success);
      });

      test(
        'FC19: when a developer presses Put back between the sweep\'s read '
        'and its delete then the service stays and is back on the hub',
        () async {
          final busy = await busyService();
          final id = busy.service.id!;
          await takeServiceDown(id);
          await serviceOverdue(id);
          final held = await holdRow(session, 'service', id);
          addTearDown(held.release);
          final putBack = endpoints.admin.setServiceListed(
            developer.calls,
            id,
            true,
          );
          await waitForLockWaiters(session, 1);
          final sweep = business.sweepUnlisted(session);
          await waitForLockWaiters(session, 2);
          await held.release();
          expect((await putBack).outcome.code, OutcomeCode.success);
          expect(await sweep, 0);
          final row = (await Service.db.findById(session, id))!;
          expect(row.status, ServiceStatus.available);
          expect(row.deleteAfter, isNull);
          expect(
            (await rowsNamingService(busy.service)).values,
            everyElement(greaterThan(0)),
          );
        },
        timeout: limit,
      );

      test('FC20: when deleting one service fails then the next one is still '
          'deleted and the next run finishes the failed one; a service '
          'whose date is ahead, or that is on the hub, is never '
          'touched', () async {
        final bad = await busyService();
        await takeServiceDown(bad.service.id!);
        await serviceOverdue(bad.service.id!, ago: const Duration(days: 2));
        final good = await busyService();
        await takeServiceDown(good.service.id!);
        await serviceOverdue(good.service.id!);
        final ahead = await busyService();
        await takeServiceDown(ahead.service.id!);
        final onHub = await busyService();
        await refuseDeleteOf('service', bad.service.id!);
        addTearDown(() => allowDeletesOf('service'));

        final before = await rowsNamingService(bad.service);
        expect(await business.sweepUnlisted(session), 1);
        expect(await Service.db.findById(session, good.service.id!), isNull);
        expect(await rowsNamingService(bad.service), before);
        expect(
          lines.complained.single,
          matches(
            RegExp(
              '^LCM housekeeper: service ${bad.service.id} was not deleted: '
              r'\w+\.$',
            ),
          ),
        );

        await allowDeletesOf('service');
        expect(await business.sweepUnlisted(session), 1);
        expect(await Service.db.findById(session, bad.service.id!), isNull);
        for (final kept in [ahead, onHub]) {
          expect(
            (await rowsNamingService(kept.service)).values,
            everyElement(greaterThan(0)),
          );
        }
      });

      test('FC21: when the sweep only counts then it says how many services '
          'it would delete and leaves every table as it was', () async {
        final busy = await busyService();
        await takeServiceDown(busy.service.id!);
        await serviceOverdue(busy.service.id!);
        final before = await tableFingerprints(session);
        expect(await business.sweepUnlisted(session, countOnly: true), 1);
        expect(await tableFingerprints(session), before);
        // The count was right.
        expect(await business.sweepUnlisted(session), 1);
      });

      // -----------------------------------------------------------------------------------------------------
      // The developer's own Delete
      // -----------------------------------------------------------------------------------------------------

      test('FC22: when a developer deletes a listing by hand '
          'then the chats about it go too, as before', () async {
        final listing = await post();
        final chatId = await chatAboutListing(listing.id);
        final done = await endpoints.admin.deleteListing(
          developer.calls,
          listing.id,
          listing.title,
          reason: 'Not allowed here.',
        );
        expect(done.outcome.code, OutcomeCode.success);
        expect(await chats.exists(chatId), isFalse);
        expect(await chats.messageCount(chatId), 0);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
