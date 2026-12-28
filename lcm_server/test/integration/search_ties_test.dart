// Equally good search results go to the student's own interests (export F, spec 4.2; SDD UC-2 step 5). The words are
// ones no other test posts, and each test's listings are saved rows, so that their age is known.
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given two equally good matches in two categories',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent seller;
      late Map<String, int> categories;
      // The older one is a phone, the newer one a textbook; to the search they are the same.
      late int phone;
      late int book;

      Future<int> list(
        String title,
        String category, {
        required int daysOld,
        String description = '',
      }) async => (await Listing.db.insertRow(
        session,
        Listing(
          collegeId: seller.row.collegeId,
          sellerId: seller.id,
          categoryId: categories[category]!,
          title: title,
          description: description,
          condition: ListingCondition.good,
          saleFormat: SaleFormat.fixed,
          priceCents: 2500,
          createdAt: DateTime.now().toUtc().subtract(Duration(days: daysOld)),
        ),
      )).id!;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        seller = await makeStudent(sessionBuilder);
        categories = {
          for (final c in await Category.db.find(session)) c.slug: c.id!,
        };
        phone = await list('Zebrafish holder', 'phones', daysOld: 5);
        book = await list('Zebrafish holder', 'textbooks', daysOld: 1);
      });
      setUp(resetRateLimits);

      /// A student with these scores, each last touched so many days ago.
      Future<TestStudent> studentWith(
        Map<String, (double score, int daysAgo)> scores,
      ) async {
        final student = await makeStudent(sessionBuilder);
        for (final MapEntry(key: slug, value: (score, daysAgo))
            in scores.entries) {
          await UserCategoryInterest.db.insertRow(
            session,
            UserCategoryInterest(
              studentId: student.id,
              categoryId: categories[slug]!,
              score: score,
              updatedAt: DateTime.now().toUtc().subtract(
                Duration(days: daysAgo),
              ),
            ),
          );
        }
        return student;
      }

      Future<List<int>> search(
        TestStudent who, {
        String? query = 'zebrafish',
        ListingSort sort = ListingSort.relevance,
        List<String>? categorySlugs,
      }) async {
        final found = await endpoints.listings.searchListings(
          who.calls,
          query: query,
          categorySlugs: categorySlugs,
          sort: sort,
          pageSize: 50,
        );
        expect(found.outcome.code, OutcomeCode.success);
        return [for (final card in found.items) card.id];
      }

      test('FS9: when the student cares more about one of the two categories '
          'then its listing comes first, and with no interest the newer '
          'does', () async {
        expect(await search(await studentWith({})), [book, phone]);
        expect(
          await search(await studentWith({'phones': (1, 0)})),
          [phone, book],
        );
        expect(
          await search(
            await studentWith({'phones': (4, 0), 'textbooks': (3, 0)}),
          ),
          [phone, book],
        );
        // The scores are another student's: each one's order is their own.
        expect(
          await search(
            await studentWith({'phones': (3, 0), 'textbooks': (4, 0)}),
          ),
          [book, phone],
        );
      });

      test('FS10: when the larger score is an old one '
          'then the scores are compared as they stand today', () async {
        // 10 points of 90 days ago are worth 1.25 today, less than the 2 of now.
        expect(
          await search(
            await studentWith({'textbooks': (10, 90), 'phones': (2, 0)}),
          ),
          [phone, book],
        );
        // Years without a visit: the score is as good as gone, and the search still answers.
        expect(
          await search(await studentWith({'textbooks': (10, 100000)})),
          [book, phone],
        );
      });

      test('FS11: when one listing is the better match '
          'then no interest puts another above it', () async {
        final fan = await studentWith({'phones': (50, 0)});
        // The word in the title beats the word in the description.
        final title = await list('Quokkaphone poster', 'textbooks', daysOld: 9);
        final words = await list(
          'Poster',
          'phones',
          daysOld: 1,
          description: 'With a quokkaphone on it.',
        );
        expect(await search(fan, query: 'quokkaphone'), [title, words]);

        // Two near-misses: the one spelled more alike stays first.
        final near = await list('Wobbegongs', 'textbooks', daysOld: 9);
        final farther = await list('Wobbegmat', 'phones', daysOld: 1);
        expect(await search(fan, query: 'wobbegongz'), [near, farther]);
      });

      test('FS12: when there are no words to rank by, or another order is '
          'asked for then the interest changes nothing', () async {
        final fan = await studentWith({'phones': (50, 0)});
        expect(
          await search(fan, sort: ListingSort.newest),
          [book, phone],
        );
        // The same price: the higher id first, as before.
        expect(
          await search(fan, sort: ListingSort.price_low_to_high),
          [book, phone],
        );
        // Browsing two categories under "Best match" sends no words: newest first.
        final browsed = await search(
          fan,
          query: null,
          categorySlugs: ['phones', 'textbooks'],
        );
        expect(browsed.indexOf(book), lessThan(browsed.indexOf(phone)));
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
