// The recommended row on Home (export F, spec 4.3): recommendedListings, ranked by InterestStrategy. Every test has a
// college of its own, so that no other test's listings can take a place in its row.
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/recommendations/recommendation_numbers.dart';
import 'package:lcm_server/src/settings/settings_registry.dart';
import 'package:lcm_server/src/settings/settings_service.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given a college with listings',
    (sessionBuilder, endpoints) {
      late Session session;
      late Map<String, int> categories;
      late College college;
      late TestStudent seller;
      late TestStudent student;

      /// The listings of the test under way, by the name it gave them.
      final names = <int, String>{};

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        categories = {
          for (final c in await Category.db.find(session)) c.slug: c.id!,
        };
      });
      setUp(() async {
        resetRateLimits();
        restoreMarketClock();
        SettingsService.forgetCached();
        names.clear();
        final tag = requestId().substring(0, 8);
        college = await College.db.insertRow(
          session,
          College(
            name: 'Row College $tag',
            shortName: 'row-$tag',
            emailDomains: ['row-$tag.test'],
          ),
        );
        seller = await makeStudent(sessionBuilder, collegeId: college.id);
        student = await makeStudent(sessionBuilder, collegeId: college.id);
      });
      tearDown(() async {
        restoreMarketClock();
        await Setting.db.deleteWhere(
          session,
          where: (t) => t.key.inSet({for (final d in settingsRegistry) d.key}),
        );
        SettingsService.forgetCached();
      });

      /// Puts up a listing named [name], [daysOld] days old. A saved row, because the form cannot post into the past.
      Future<Listing> list(
        String name, {
        String category = 'textbooks',
        double daysOld = 0,
        TestStudent? by,
        List<String>? majors,
        ListingStatus status = ListingStatus.available,
        SaleFormat format = SaleFormat.fixed,
      }) async {
        final owner = by ?? seller;
        final listing = await Listing.db.insertRow(
          session,
          Listing(
            collegeId: owner.row.collegeId,
            sellerId: owner.id,
            categoryId: categories[category]!,
            title: name,
            description: '',
            condition: ListingCondition.good,
            saleFormat: format,
            priceCents: format == SaleFormat.fixed ? 2500 : null,
            status: status,
            majors: majors,
            createdAt: DateTime.now().toUtc().subtract(
              Duration(seconds: (daysOld * Duration.secondsPerDay).round()),
            ),
          ),
        );
        names[listing.id!] = name;
        return listing;
      }

      Future<Auction> auction(
        String name, {
        Duration endsIn = const Duration(days: 1),
        AuctionStatus status = AuctionStatus.open,
      }) async {
        final listing = await list(name, format: SaleFormat.auction);
        final now = DateTime.now().toUtc();
        return Auction.db.insertRow(
          session,
          Auction(
            listingId: listing.id!,
            startingPriceCents: 1000,
            minIncrementCents: 100,
            endsAt: now.add(endsIn),
            status: status,
            closedAt: status == AuctionStatus.open ? null : now,
            createdAt: now.subtract(const Duration(days: 2)),
          ),
        );
      }

      /// Gives [who] a score in [category], last touched [daysAgo] days ago.
      Future<void> interest(
        String category,
        double score, {
        int daysAgo = 0,
        TestStudent? who,
      }) => UserCategoryInterest.db.insertRow(
        session,
        UserCategoryInterest(
          studentId: (who ?? student).id,
          categoryId: categories[category]!,
          score: score,
          updatedAt: DateTime.now().toUtc().subtract(Duration(days: daysAgo)),
        ),
      );

      Future<void> bookmarked(
        Listing listing, {
        TestStudent? by,
        int daysAgo = 0,
      }) async => Bookmark.db.insertRow(
        session,
        Bookmark(
          studentId:
              (by ?? await makeStudent(sessionBuilder, collegeId: college.id))
                  .id,
          targetKind: BookmarkTargetKind.listing,
          targetId: listing.id!,
          createdAt: DateTime.now().toUtc().subtract(Duration(days: daysAgo)),
        ),
      );

      /// A chat of [by] (another student unless told otherwise) with the seller about [listing].
      Future<void> chatted(Listing listing, {TestStudent? by}) async {
        final buyer =
            by ?? await makeStudent(sessionBuilder, collegeId: college.id);
        final started = await endpoints.chat.startConversation(
          buyer.calls,
          ConversationContextKind.listing,
          listing.id!,
          'Is it still available?',
          requestId(),
        );
        expect(started.outcome.code, OutcomeCode.success);
      }

      Future<void> viewed(
        Listing listing,
        DateTime day, {
        TestStudent? by,
      }) async => ListingView.db.insertRow(
        session,
        ListingView(
          studentId:
              (by ?? await makeStudent(sessionBuilder, collegeId: college.id))
                  .id,
          listingId: listing.id!,
          viewedOn: day,
        ),
      );

      DateTime utcDay({int daysAgo = 0}) {
        final now = DateTime.now().toUtc();
        return DateTime.utc(now.year, now.month, now.day - daysAgo);
      }

      Future<RecommendedListings> ask({int? limit, TestStudent? who}) =>
          endpoints.listings.recommendedListings(
            (who ?? student).calls,
            limit: limit,
          );

      List<String> namesOf(RecommendedListings row) => [
        for (final card in row.cards) names[card.id] ?? 'not of this test',
      ];

      Future<void> setRule(String key, String value) async {
        await Setting.db.insertRow(session, Setting(key: key, value: value));
        SettingsService.forgetCached();
      }

      // -----------------------------------------------------------------------------------------------------
      // What is never in the row
      // -----------------------------------------------------------------------------------------------------

      test('FS14: when some listings are the caller\'s own, of another '
          'college, taken down or no longer taking bids '
          'then the row leaves them out and keeps a live auction', () async {
        await list('for sale', daysOld: 1);
        await list('my own', by: student);
        await list(
          'another college',
          by: await makeStudent(sessionBuilder),
        );
        await list('taken down', status: ListingStatus.unbrowsable);
        await auction('live auction');
        // Past its deadline and still stored open: nothing has closed it yet.
        await auction('due auction', endsIn: const Duration(seconds: -1));
        await auction(
          'closed auction',
          endsIn: const Duration(hours: 5),
          status: AuctionStatus.closed,
        );

        final row = await ask();
        expect(namesOf(row), ['live auction', 'for sale']);
        expect(row.cards.first.saleFormat, SaleFormat.auction);
        expect(row.cards.first.auctionStatus, AuctionStatus.open);
        expect(
          row.now.difference(DateTime.now().toUtc()).abs(),
          lessThan(const Duration(minutes: 1)),
        );

        // The same clock as search and every auction rule: a day on, the live auction is over too.
        useMarketClock(DateTime.now().toUtc().add(const Duration(days: 2)));
        expect(namesOf(await ask()), ['for sale']);
      });

      test('FS15: when the caller opened a listing two UTC days ago or since '
          'then it is left out, and one opened the day before is back, '
          'whether or not the clean-up has run', () async {
        // The middle of a day, so that the day does not turn while the test runs.
        useMarketClock(utcDay().add(const Duration(hours: 13)));
        final today = await list('opened today', daysOld: 1);
        final two = await list('opened two days ago', daysOld: 2);
        final three = await list('opened three days ago', daysOld: 3);
        await list('never opened', daysOld: 4);
        await viewed(today, utcDay(), by: student);
        await viewed(two, utcDay(daysAgo: 2), by: student);
        await viewed(three, utcDay(daysAgo: 3), by: student);

        expect(namesOf(await ask()), ['opened three days ago', 'never opened']);
      });

      // -----------------------------------------------------------------------------------------------------
      // A student LCM does not know yet
      // -----------------------------------------------------------------------------------------------------

      test('FS16: when the student is new '
          'then a bid, a chat, a bookmark and a view by others lift a listing '
          'by their own points, and the answer is not personal', () async {
        // All of one age, so freshness decides nothing. The one nobody touched is the newest by a little.
        final viewedOne = await list('viewed', daysOld: 3.04);
        final chattedOne = await list('chatted', daysOld: 3.03);
        final bookmarkedOne = await list('bookmarked', daysOld: 3.02);
        await list('untouched', daysOld: 3);
        final bidOn = await auction('bid on');
        await Listing.db.updateById(
          session,
          bidOn.listingId,
          columnValues: (t) => [
            t.createdAt(
              DateTime.now().toUtc().subtract(const Duration(hours: 73)),
            ),
          ],
        );
        await viewed(viewedOne, utcDay());
        await chatted(chattedOne);
        await bookmarked(bookmarkedOne);
        final bidder = await makeStudent(sessionBuilder, collegeId: college.id);
        expect(
          (await bid(endpoints, bidder, bidOn.id!, 1000)).outcome.code,
          OutcomeCode.success,
        );

        final row = await ask();
        expect(row.personal, isFalse);
        expect(namesOf(row), [
          'bid on',
          'chatted',
          'bookmarked',
          'viewed',
          'untouched',
        ]);
      });

      test('FS17: when points are the caller\'s own, the seller\'s own or '
          'older than they count '
          'then they do not make a listing popular', () async {
        final own = await list('own points', daysOld: 1.4);
        final sellers = await list('seller\'s bookmark', daysOld: 1.3);
        final old = await list('old points', daysOld: 1.2);
        await list('newest', daysOld: 1);
        // The caller's own chat and bookmark, the seller's bookmark on their own listing, a bookmark of 8 days ago and
        // a view of three days ago (the clean-up may not have taken it yet).
        await bookmarked(own, by: student);
        await chatted(own, by: student);
        // The chat gave them an interest, and popularity orders the row only for a student without one.
        await UserCategoryInterest.db.deleteWhere(
          session,
          where: (t) => t.studentId.equals(student.id),
        );
        await bookmarked(sellers, by: seller);
        await bookmarked(old, daysAgo: 8);
        await viewed(old, utcDay(daysAgo: 3));

        final row = await ask();
        expect(row.personal, isFalse);
        expect(namesOf(row), [
          'newest',
          'old points',
          'seller\'s bookmark',
          'own points',
        ]);

        // The same bookmark within the week does count.
        await bookmarked(old, daysAgo: 6);
        expect(namesOf(await ask()).first, 'old points');
      });

      test('FS18: when a listing earned more points than count '
          'then its popularity stops at 4, and the Rules page sets what an '
          'action is worth', () async {
        // Seven bookmarks are 21 points: 4 after the cap, 4.2 without it. The other has 20 points and is newer by
        // some 0.1 of freshness, so only the cap puts it first.
        final many = await list('21 points', daysOld: 1);
        final twenty = await list('20 points', daysOld: 0.5);
        for (var n = 0; n < 7; n++) {
          await bookmarked(many);
        }
        for (var n = 0; n < 5; n++) {
          await chatted(twenty);
        }
        expect(namesOf(await ask()), ['20 points', '21 points']);

        // Chats worth nothing: only the bookmarks count now.
        await setRule(SettingKeys.conversationPoints, '0');
        expect(namesOf(await ask()), ['21 points', '20 points']);
      });

      test('FS19: when a listing is marked for the student\'s major '
          'then it gets a small push, by the whole name, that a popular '
          'listing still beats', () async {
        // Four days apart: 0.65 of freshness, which the major's 1 outweighs.
        await list('newest', daysOld: 0);
        await list(
          'for my major',
          daysOld: 4,
          majors: ['Biology', 'Computer Science'],
        );
        await list(
          'nearly my major',
          daysOld: 4.1,
          majors: ['Computer Science and Math'],
        );
        final popular = await list('popular', daysOld: 4.2);
        for (var n = 0; n < 3; n++) {
          await bookmarked(popular); // 9 points: 1.8
        }
        final row = await ask();
        expect(namesOf(row), [
          'popular',
          'for my major',
          'newest',
          'nearly my major',
        ]);
        expect(row.cards[1].majors, ['Biology', 'Computer Science']);

        // A student who has not finished the wizard has no major; the row still answers.
        final beginner = await makeStudent(
          sessionBuilder,
          onboarded: false,
          collegeId: college.id,
        );
        expect(namesOf(await ask(who: beginner)), [
          'popular',
          'newest',
          'for my major',
          'nearly my major',
        ]);
      });

      // -----------------------------------------------------------------------------------------------------
      // A student LCM knows
      // -----------------------------------------------------------------------------------------------------

      test('FS20: when the faded item scores add up to 3 '
          'then the row is personal, and below that, or with interests in '
          'services only, it is not', () async {
        await list('a listing');
        Future<bool> personalWith(
          List<(String category, double score, int daysAgo)> scores,
        ) async {
          final who = await makeStudent(sessionBuilder, collegeId: college.id);
          for (final (category, score, daysAgo) in scores) {
            await interest(category, score, daysAgo: daysAgo, who: who);
          }
          return (await ask(who: who)).personal;
        }

        expect(await personalWith([]), isFalse);
        expect(await personalWith([('textbooks', 2.9, 0)]), isFalse);
        expect(
          await personalWith([('textbooks', 1.6, 0), ('phones', 1.5, 0)]),
          isTrue,
        );
        // 5 points of a month ago are worth 2.5 today.
        expect(await personalWith([('textbooks', 5, 30)]), isFalse);
        expect(await personalWith([('textbooks', 6.5, 30)]), isTrue);
        expect(await personalWith([('tech-repair', 50, 0)]), isFalse);
        expect(await personalWith([('rides', 50, 0)]), isFalse);
      });

      test('FS21: when the student is established '
          'then their category comes first, its family counts half, and '
          'popularity elsewhere does not move the row', () async {
        await interest('phones', 6);
        await interest('laptops-desktops', 0.5);
        await list('phone', category: 'phones', daysOld: 6);
        await list('laptop', category: 'laptops-desktops', daysOld: 6);
        final popular = await list('popular book', daysOld: 0);
        for (var n = 0; n < 7; n++) {
          await bookmarked(popular); // 4 points for a new student
        }

        // The phone 6 + 1.1; the laptop half of the phones' 6 (more than its own 0.5) + 1.1; the book only its 2.
        final row = await ask();
        expect(row.personal, isTrue);
        expect(namesOf(row), ['phone', 'laptop', 'popular book']);

        // Freshness and the major count as they do for a new student: the week-old phone has 1 of freshness left, so
        // one marked for the major (1) and one posted now (2) go above it.
        final other = await makeStudent(sessionBuilder, collegeId: college.id);
        await interest('phones', 6, who: other);
        await list('week-old phone', category: 'phones', daysOld: 7);
        await list('new phone', category: 'phones');
        await list(
          'week-old phone for my major',
          category: 'phones',
          daysOld: 7.05,
          majors: ['Computer Science'],
        );
        expect(namesOf(await ask(who: other)).take(3), [
          'new phone',
          'week-old phone for my major',
          'phone',
        ]);
      });

      test('FS22: when an established student has eight or more to see '
          'then places 4 and 8 of every eight hold the best of the '
          'categories they do not follow', () async {
        await interest('textbooks', 20);
        // An interest of 0.9 is not one they follow.
        await interest('furniture', 0.9);
        for (var n = 1; n <= 12; n++) {
          await list('book $n', daysOld: n / 100);
        }
        // Of the textbooks' family: 10 of interest, so it is followed and takes no kept place.
        await list(
          'calculator',
          category: 'calculators-study-supplies',
          daysOld: 1,
        );
        final lamp = await list(
          'popular desk',
          category: 'furniture',
          daysOld: 6,
        );
        await chatted(lamp); // 0.8, and 1.1 of freshness: under the phone's 2
        await list('phone', category: 'phones', daysOld: 0.1);
        await list(
          'old charger',
          category: 'chargers-cables-accessories',
          daysOld: 30,
        );

        expect(namesOf(await ask()), [
          'book 1',
          'book 2',
          'book 3',
          'phone',
          'book 4',
          'book 5',
          'book 6',
          'popular desk',
        ]);

        // Two more students ask about the desk: popularity counts in a kept place, though not in the rest.
        await chatted(lamp);
        await chatted(lamp);
        expect(namesOf(await ask())[3], 'popular desk');

        // "See all" keeps the pattern on, and takes the next best once nothing is left to keep a place for.
        final all = await ask(limit: longestRecommendedRow);
        expect(namesOf(all), [
          'book 1',
          'book 2',
          'book 3',
          'popular desk',
          'book 4',
          'book 5',
          'book 6',
          'phone',
          'book 7',
          'book 8',
          'book 9',
          'old charger',
          'book 10',
          'book 11',
          'book 12',
          'calculator',
        ]);
      });

      test('FS23: when the college is small '
          'then no place is empty and no listing comes twice', () async {
        expect(names, isEmpty);
        final empty = await ask();
        expect(empty.cards, isEmpty);
        expect(empty.personal, isFalse);

        // Only one category, and the student follows it: the kept places take the next best.
        await interest('textbooks', 10);
        for (var n = 1; n <= 5; n++) {
          await list('book $n', daysOld: n.toDouble());
        }
        expect(namesOf(await ask()), [
          for (var n = 1; n <= 5; n++) 'book $n',
        ]);

        // Only a category they do not follow: the kept place holds what the rank would have given anyway.
        final other = await makeStudent(sessionBuilder, collegeId: college.id);
        await interest('phones', 10, who: other);
        expect(namesOf(await ask(who: other)), [
          for (var n = 1; n <= 5; n++) 'book $n',
        ]);
      });

      // -----------------------------------------------------------------------------------------------------
      // The call itself
      // -----------------------------------------------------------------------------------------------------

      test('FS24: when no length, too long a one or none at all is asked for '
          'then the row has 8, 40 and 1', () async {
        for (var n = 1; n <= 45; n++) {
          await list('listing $n', daysOld: n / 100);
        }
        expect((await ask()).cards, hasLength(8));
        expect((await ask(limit: 12)).cards, hasLength(12));
        final longest = await ask(limit: 5000);
        expect(longest.cards, hasLength(40));
        expect({for (final c in longest.cards) c.id}, hasLength(40));
        for (final none in [0, -7]) {
          expect(namesOf(await ask(limit: none)), ['listing 1']);
        }
      });

      test('FS25: when the student asks too often or their account is closed '
          'then the answer holds no cards and nothing is thrown, and the '
          'searches are counted apart', () async {
        await list('a listing');
        await interest('textbooks', 10);
        Future<OutcomeCode> search() async =>
            (await endpoints.listings.searchListings(
              student.calls,
              sort: ListingSort.newest,
              pageSize: 20,
            )).outcome.code;

        for (var n = 0; n < 30; n++) {
          expect((await ask()).cards, hasLength(1));
        }
        final refused = await ask();
        expect(refused.cards, isEmpty);
        expect(refused.personal, isFalse);
        // All sixty searches are still there, and spending them does not touch the row's own allowance.
        for (var n = 0; n < 60; n++) {
          expect(await search(), OutcomeCode.success);
        }
        expect(await search(), OutcomeCode.temporary_failure);
        resetRateLimits();
        for (var n = 0; n < 60; n++) {
          await search();
        }
        expect((await ask()).cards, hasLength(1));

        final closed = await makeStudent(sessionBuilder, collegeId: college.id);
        await Student.db.updateById(
          session,
          closed.id,
          columnValues: (t) => [t.deletedAt(DateTime.now().toUtc())],
        );
        final answer = await ask(who: closed);
        expect(answer.cards, isEmpty);
        expect(answer.personal, isFalse);
      });

      test('FS26: when a developer browses another college '
          'then the row is that college\'s', () async {
        await list('of this college');
        final visitor = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        await Student.db.updateById(
          session,
          visitor.id,
          columnValues: (t) => [t.viewingCollegeId(college.id)],
        );
        expect(namesOf(await ask(who: visitor)), ['of this college']);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
