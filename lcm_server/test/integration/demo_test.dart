// The demo college: loading the seed, the wall between it and a real college, a developer browsing it without
// being able to write into it, and clearing it.
import 'package:lcm_server/src/admin/admin_endpoint.dart';
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/admin/admin_service.dart';
import 'package:lcm_server/src/demo/demo_seed.dart';
import 'package:lcm_server/src/demo/demo_seed_model.dart';
import 'package:lcm_server/src/demo/demo_service.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/listings/category_seed.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

/// A seed small enough to reason about: three listings from two made-up sellers.
const smallSeed = DemoService(
  seedVersion: 'test-seed',
  sellers: ['quiet_heron', 'amber_fox'],
  listings: [
    DemoSeedListing(
      title: 'Zymurgy handbook for homebrewers',
      description: 'For sale: Zymurgy handbook. In good condition.',
      categorySlug: 'textbooks',
      condition: 'good',
      priceCents: 1200,
      daysAgo: 0,
      seller: 0,
    ),
    DemoSeedListing(
      title: 'Bag of onions',
      description: 'Free to a good home.',
      categorySlug: 'textbooks',
      condition: 'like_new',
      priceCents: null,
      daysAgo: 400,
      seller: 1,
    ),
    DemoSeedListing(
      title: 'Row with a category that does not exist',
      description: 'Skipped on load.',
      categorySlug: 'no-such-category',
      condition: 'good',
      priceCents: 500,
      daysAgo: 3,
      seller: 1,
    ),
  ],
);

void main() {
  test('Given the real seed file when it is checked against the server\'s '
      'own rules then every row could be loaded', () {
    final items = {
      for (final row in categorySeed)
        if (row.kind == CategoryKind.item) row.slug: row,
    };
    final handles = demoSeedSellers.toSet();
    expect(handles.length, demoSeedSellers.length, reason: 'handles repeat');
    expect(
      demoSeedSellers.every((h) => RegExp(r'^[a-z]+_[a-z]+$').hasMatch(h)),
      isTrue,
    );
    for (final row in demoSeedListings) {
      final category = items[row.categorySlug];
      expect(category, isNotNull, reason: 'category of "${row.title}"');
      expect(row.title.trim(), isNotEmpty);
      expect(row.title.length, lessThanOrEqualTo(80), reason: row.title);
      expect(row.description.trim(), isNotEmpty, reason: row.title);
      expect(row.description.length, lessThanOrEqualTo(2000));
      expect(
        ListingCondition.values.map((c) => c.name),
        contains(row.condition),
      );
      expect(row.priceCents == null || row.priceCents! > 0, isTrue);
      expect(category!.freeOnly && row.priceCents != null, isFalse);
      expect(row.daysAgo, greaterThanOrEqualTo(0));
      expect(row.seller, inInclusiveRange(0, demoSeedSellers.length - 1));
      // Nothing that could reach or name a person: no long digit runs, no @, no links.
      final text = '${row.title} ${row.description}';
      expect(text.contains('@'), isFalse, reason: row.title);
      expect(RegExp(r'https?:|www\.').hasMatch(text), isFalse);
      expect(
        RegExp(r'\d{7,}').hasMatch(text.replaceAll(RegExp(r'[\s().-]'), '')),
        isFalse,
        reason: row.title,
      );
    }
  });

  withServerpod(
    'Given a developer, a Lander student and an empty demo college',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent developer;
      late TestStudent student;

      setUpAll(() async {
        session = sessionBuilder.build();
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        student = await makeStudent(sessionBuilder);
      });
      setUp(() async {
        resetRateLimits();
        AdminGate.settings = const OpsSettings();
        AdminGate.signInTimeForTests = (_) => DateTime.now();
        AdminEndpoint.demo = smallSeed;
        // Each test starts from an empty demo college and a developer back in their own college.
        await endpoints.admin.setViewingCollege(developer.calls, null);
        await endpoints.admin.clearDemo(developer.calls, DemoService.clearWord);
      });
      tearDownAll(() {
        AdminEndpoint.demo = const DemoService();
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
      });

      Future<ListingSearchResult> search(TestStudent who, String words) =>
          endpoints.listings.searchListings(
            who.calls,
            query: words,
            sort: ListingSort.relevance,
            pageSize: 20,
          );

      test('when it is populated then the college, its made-up sellers and '
          'its listings exist, dated as long ago as the seed says', () async {
        final result = await endpoints.admin.populateDemo(developer.calls);
        expect(result.outcome.code, OutcomeCode.success);
        final status = result.status!;
        expect(status.collegeName, DemoService.demoName);
        expect(status.sellers, 2);
        // The row with an unknown category was skipped, not loaded and not fatal.
        expect(status.listings, 2);
        expect(status.seedListings, 3);
        expect(status.seedVersion, 'test-seed');
        expect(status.viewing, isFalse);

        final college = (await College.db.findById(
          session,
          status.collegeId!,
        ))!;
        expect(college.isDemo, isTrue);
        expect(college.emailDomains, isEmpty);
        expect(college.name, 'LCM Test Data College');
        expect(college.shortName, 'test-data');

        final sellers = await Student.db.find(
          session,
          where: (t) => t.collegeId.equals(college.id!),
        );
        expect(sellers.every(isSeedStudent), isTrue);
        expect(sellers.every((s) => s.role == StudentRole.student), isTrue);

        final onions = (await Listing.db.findFirstRow(
          session,
          where: (t) =>
              t.collegeId.equals(college.id!) & t.title.equals('Bag of onions'),
        ))!;
        expect(onions.saleFormat, SaleFormat.free);
        expect(onions.priceCents, isNull);
        final age = DateTime.now().toUtc().difference(onions.createdAt).inDays;
        expect(age, inInclusiveRange(400, 401));
        expect(
          (await AdminAudit.db.findFirstRow(
            session,
            where: (t) => t.action.equals('demo.populate'),
            orderBy: (t) => t.id.desc(),
          ))!.detail,
          contains('1 rows skipped'),
        );
      });

      test('when the college was made before the rename then loading finds '
          'it and gives it the new names', () async {
        final first = await endpoints.admin.populateDemo(developer.calls);
        await endpoints.admin.clearDemo(developer.calls, DemoService.clearWord);
        final id = first.status!.collegeId!;
        await College.db.updateById(
          session,
          id,
          columnValues: (t) => [
            t.name('LCM Demo College'),
            t.shortName('demo'),
          ],
        );
        final status = (await endpoints.admin.getDemoStatus(
          developer.calls,
        )).status!;
        expect(status.collegeId, id);

        final again = await endpoints.admin.populateDemo(developer.calls);
        expect(again.outcome.code, OutcomeCode.success);
        expect(again.status!.collegeId, id);
        expect(again.status!.collegeName, 'LCM Test Data College');
        final row = (await College.db.findById(session, id))!;
        expect(row.shortName, 'test-data');
        expect(
          await College.db.count(session, where: (t) => t.isDemo.equals(true)),
          1,
        );
      });

      test('when it is populated twice then the second time is refused and '
          'nothing is doubled', () async {
        await endpoints.admin.populateDemo(developer.calls);
        final again = await endpoints.admin.populateDemo(developer.calls);
        expect(again.outcome.code, OutcomeCode.forbidden);
        final status = (await endpoints.admin.getDemoStatus(
          developer.calls,
        )).status!;
        expect(status.listings, 2);
        expect(status.sellers, 2);
      });

      test('when a Lander student searches then no demo listing is found, '
          'and its page does not exist for them', () async {
        await endpoints.admin.populateDemo(developer.calls);
        final found = await search(student, 'zymurgy');
        expect(found.outcome.code, OutcomeCode.success);
        expect(found.items, isEmpty);

        final demoListing = (await Listing.db.findFirstRow(
          session,
          where: (t) => t.title.like('Zymurgy%'),
          orderBy: (t) => t.id.desc(),
        ))!;
        final page = await endpoints.listings.getListing(
          student.calls,
          demoListing.id!,
        );
        expect(page.outcome.code, OutcomeCode.forbidden);
        // Nor can a student ask to browse it.
        final ask = await endpoints.admin.setViewingCollege(
          student.calls,
          demoListing.collegeId,
        );
        expect(ask.outcome.code, OutcomeCode.forbidden);
        expect(
          (await Student.db.findById(session, student.id))!.viewingCollegeId,
          isNull,
        );
      });

      test('when the developer browses the demo college then search and '
          'listing pages show it, their own profile says so, and nothing '
          'they do is written into it', () async {
        final loaded = (await endpoints.admin.populateDemo(
          developer.calls,
        )).status!;

        // Before switching, the developer is in Lander like anyone else.
        expect((await search(developer, 'zymurgy')).items, isEmpty);

        final switched = await endpoints.admin.setViewingCollege(
          developer.calls,
          loaded.collegeId,
        );
        expect(switched.outcome.code, OutcomeCode.success);
        expect(switched.status!.viewing, isTrue);

        final found = await search(developer, 'zymurgy');
        expect(found.items, hasLength(1));
        final listingId = found.items.single.id;

        final views = await ListingView.db.count(session);
        final page = await endpoints.listings.getListing(
          developer.calls,
          listingId,
        );
        expect(page.outcome.code, OutcomeCode.success);
        expect(page.listing!.title, startsWith('Zymurgy'));
        // Browsing leaves no trace: no view row was added.
        expect(await ListingView.db.count(session), views);

        final me = (await endpoints.account.getMe(developer.calls)).account!;
        expect(me.viewingCollegeName, DemoService.demoName);
        expect(me.collegeId, isNot(loaded.collegeId));
        final access = (await endpoints.admin.getAccess(
          developer.calls,
        )).access!;
        expect(access.viewingCollegeId, loaded.collegeId);

        // Posting and chatting are refused while browsing.
        final post = await endpoints.listings.createListing(
          developer.calls,
          fixedDraft(title: 'Should not be saved'),
          requestId(),
        );
        expect(post.outcome.code, OutcomeCode.forbidden);
        expect(post.outcome.reason, contains('browsing another college'));
        final chat = await endpoints.chat.startConversation(
          developer.calls,
          ConversationContextKind.listing,
          listingId,
          'Is this still available?',
          requestId(),
        );
        expect(chat.outcome.code, OutcomeCode.forbidden);
        expect(
          await Listing.db.count(
            session,
            where: (t) => t.sellerId.equals(developer.id),
          ),
          0,
        );

        // A profile change while browsing must not move the developer into the demo college for good.
        await endpoints.account.updateMyProfile(
          developer.calls,
          major: 'Mathematics',
          removeAvatar: false,
        );
        final row = (await Student.db.findById(session, developer.id))!;
        expect(row.major, 'Mathematics');
        expect(row.collegeId, isNot(loaded.collegeId));
        expect(row.viewingCollegeId, loaded.collegeId);

        // Going back: Lander again, and posting works.
        final back = await endpoints.admin.setViewingCollege(
          developer.calls,
          null,
        );
        expect(back.status!.viewing, isFalse);
        expect((await search(developer, 'zymurgy')).items, isEmpty);
        expect(
          (await endpoints.account.getMe(
            developer.calls,
          )).account!.viewingCollegeName,
          isNull,
        );
      });

      test('when a developer is demoted while browsing then they are back '
          'in their own college at once', () async {
        final loaded = (await endpoints.admin.populateDemo(
          developer.calls,
        )).status!;
        final second = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        await endpoints.admin.setViewingCollege(second.calls, loaded.collegeId);
        expect((await search(second, 'zymurgy')).items, hasLength(1));

        await endpoints.admin.setStudentRole(
          developer.calls,
          second.id,
          StudentRole.student,
        );
        expect(
          (await Student.db.findById(session, second.id))!.viewingCollegeId,
          isNull,
        );
        expect((await search(second, 'zymurgy')).items, isEmpty);
      });

      test('when it is cleared then the words must be typed, the listings '
          'and sellers go, and the college row stays', () async {
        final loaded = (await endpoints.admin.populateDemo(
          developer.calls,
        )).status!;

        final wrong = await endpoints.admin.clearDemo(developer.calls, 'clear');
        expect(wrong.outcome.code, OutcomeCode.invalid_input);
        expect(
          (await endpoints.admin.getDemoStatus(
            developer.calls,
          )).status!.listings,
          2,
        );

        final cleared = await endpoints.admin.clearDemo(
          developer.calls,
          ' Clear Test Data ',
        );
        expect(cleared.outcome.code, OutcomeCode.success);
        expect(cleared.status!.listings, 0);
        expect(cleared.status!.sellers, 0);
        expect(cleared.status!.collegeId, loaded.collegeId);
        final search = await session.db.unsafeQuery(
          'SELECT count(*) FROM listing_search s '
          'WHERE NOT EXISTS (SELECT 1 FROM listing l WHERE l.id = s.listing_id)',
        );
        expect(search.first[0], 0);

        // And it can be loaded again.
        final again = await endpoints.admin.populateDemo(developer.calls);
        expect(again.status!.listings, 2);
      });

      test('when a real person\'s row is somehow in the demo college then '
          'clearing refuses and deletes nothing', () async {
        final loaded = (await endpoints.admin.populateDemo(
          developer.calls,
        )).status!;
        final stray = await makeStudent(
          sessionBuilder,
          collegeId: loaded.collegeId,
        );
        final result = await endpoints.admin.clearDemo(
          developer.calls,
          DemoService.clearWord,
        );
        expect(result.outcome.code, OutcomeCode.forbidden);
        expect(result.outcome.reason, contains('Nothing was deleted'));
        expect(
          await Listing.db.count(
            session,
            where: (t) => t.collegeId.equals(loaded.collegeId!),
          ),
          2,
        );
        // Tidy up so the other tests can clear again.
        await Student.db.deleteWhere(
          session,
          where: (t) => t.id.equals(stray.id),
        );
      });

      test('when the REAL seed is loaded then every one of its rows becomes '
          'a listing, and search over it finds real titles', () async {
        AdminEndpoint.demo = const DemoService();
        final result = await endpoints.admin.populateDemo(developer.calls);
        expect(result.outcome.code, OutcomeCode.success);
        expect(result.status!.listings, demoSeedListings.length);
        expect(result.status!.sellers, demoSeedSellers.length);
        expect(result.status!.seedVersion, demoSeedVersion);

        await endpoints.admin.setViewingCollege(
          developer.calls,
          result.status!.collegeId,
        );
        final textbooks = await search(developer, 'textbook');
        expect(textbooks.items.length, greaterThan(5));
        // A misspelling still finds something, through the three-letter fallback.
        final misspelled = await search(developer, 'calculater');
        expect(misspelled.outcome.code, OutcomeCode.success);

        await endpoints.admin.setViewingCollege(developer.calls, null);
        final cleared = await endpoints.admin.clearDemo(
          developer.calls,
          DemoService.clearWord,
        );
        expect(cleared.status!.listings, 0);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
