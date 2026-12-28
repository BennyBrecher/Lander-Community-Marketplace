// "Useful for these majors" on a listing (export F, spec 4.4): saved with the post, carried by its cards and its page,
// left alone by an edit that does not send them, cleared by one that sends an empty list.
import 'package:lcm_server/src/accounts/major_seed.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given a seller who marks listings as useful for some majors',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent seller;
      late TestStudent buyer;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        seller = await makeStudent(sessionBuilder);
        buyer = await makeStudent(sessionBuilder);
      });
      setUp(resetRateLimits);

      ListingDraft draft(List<String>? majors, {String title = 'Atlas'}) =>
          fixedDraft(title: title).copyWith(majors: majors);

      Future<int> post(ListingDraft draft) async {
        final created = await endpoints.listings.createListing(
          seller.calls,
          draft,
          requestId(),
        );
        expect(created.outcome.code, OutcomeCode.success);
        return created.listingId!;
      }

      Future<ListingResult> edit(int id, ListingDraft draft) =>
          endpoints.listings.updateMyListing(seller.calls, id, draft);

      Future<List<String>?> saved(int id) async =>
          (await Listing.db.findById(session, id))!.majors;

      test('FS27: when a listing is posted with majors '
          'then its page and its cards carry them, trimmed and each '
          'once', () async {
        final id = await post(
          draft([
            ' Biology ',
            'Computer Science',
            'Biology',
            '  ',
          ], title: 'Axolotl atlas'),
        );
        const majors = ['Biology', 'Computer Science'];
        expect(await saved(id), majors);
        final page = await endpoints.listings.getListing(buyer.calls, id);
        expect(page.listing!.majors, majors);

        final found = await endpoints.listings.searchListings(
          buyer.calls,
          query: 'axolotl',
          sort: ListingSort.relevance,
          pageSize: 20,
        );
        expect(found.items.single.majors, majors);
        await endpoints.bookmarks.setBookmark(
          buyer.calls,
          BookmarkTargetKind.listing,
          id,
          true,
        );
        final kept = await endpoints.bookmarks.listMyBookmarks(
          buyer.calls,
          BookmarkTargetKind.listing,
          pageSize: 20,
        );
        expect(kept.items.single.listing!.majors, majors);
        await endpoints.listings.delistMyListing(seller.calls, id);
        final down = await endpoints.listings.listMyTakenDownListings(
          seller.calls,
        );
        expect(
          down.listings.singleWhere((l) => l.listing.id == id).listing.majors,
          majors,
        );
      });

      test('FS28: when a listing is posted with none, or by an app that does '
          'not know majors then it has none', () async {
        for (final none in <List<String>?>[null, []]) {
          final id = await post(draft(none));
          expect(await saved(id), isNull);
          final page = await endpoints.listings.getListing(buyer.calls, id);
          expect(page.listing!.majors, isNull);
        }
      });

      test('FS29: when an edit sends no majors then they stay, when it sends '
          'others they change, and an empty list takes them off', () async {
        final id = await post(draft(['Biology', 'Finance']));
        final old = await edit(id, draft(null, title: 'Atlas, second hand'));
        expect(old.outcome.code, OutcomeCode.success);
        expect(old.listing!.title, 'Atlas, second hand');
        expect(old.listing!.majors, ['Biology', 'Finance']);
        expect(await saved(id), ['Biology', 'Finance']);

        final changed = await edit(id, draft(['Education']));
        expect(changed.listing!.majors, ['Education']);
        expect(await saved(id), ['Education']);

        final cleared = await edit(id, draft([]));
        expect(cleared.outcome.code, OutcomeCode.success);
        expect(cleared.listing!.majors, isNull);
        expect(await saved(id), isNull);
      });

      test('FS30: when an auction has a bid '
          'then its majors can still change, as its words can', () async {
        final posted = await postAuction(endpoints, session, seller);
        expect(
          (await bid(endpoints, buyer, posted.auctionId, 1000)).outcome.code,
          OutcomeCode.success,
        );
        final ends = (await Auction.db.findById(
          session,
          posted.auctionId,
        ))!.endsAt;
        final edited = await edit(
          posted.listingId,
          auctionDraft(endsAt: ends).copyWith(majors: ['Mathematics']),
        );
        expect(edited.outcome.code, OutcomeCode.success);
        expect(edited.listing!.majors, ['Mathematics']);
      });

      test('FS31: when a name is not on the list, is too long or is not a '
          'name then the refusal says so in words, on a post and on an edit, '
          'and every major of the list fits at once', () async {
        final id = await post(draft(['Biology']));
        Future<void> refused(List<String> majors, String reason) async {
          final answers = [
            (await endpoints.listings.createListing(
              seller.calls,
              draft(majors),
              requestId(),
            )).outcome,
            (await edit(id, draft(majors))).outcome,
          ];
          for (final outcome in answers) {
            expect(outcome.code, OutcomeCode.invalid_input);
            expect(outcome.field, 'majors');
            expect(outcome.reason, reason);
          }
          expect(await saved(id), ['Biology']);
        }

        final all = [for (final major in majorSeed) major.name];
        expect((await edit(id, draft(all))).listing!.majors, all);
        // A name sent twice counts once.
        expect(
          (await edit(id, draft([...all, 'Accounting']))).listing!.majors,
          all,
        );
        await edit(id, draft(['Biology']));
        await refused([...all, 'Physics'], 'Pick majors from the list.');
        // The name is the key, letter by letter.
        await refused(['biology'], 'Pick majors from the list.');
        await refused(['x' * 80], 'Pick majors from the list.');
        await refused(['x' * 81], 'A major is at most 80 characters.');
        // PostgreSQL would save these and then fail to read them, for everyone the listing is ranked for.
        await refused(['Bio\u0000logy'], 'Pick majors from the list.');
        await refused(
          [String.fromCharCode(0xD800)],
          'Pick majors from the list.',
        );
        final row = await endpoints.listings.recommendedListings(
          buyer.calls,
          limit: 40,
        );
        expect(row.cards.map((c) => c.id), contains(id));
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
