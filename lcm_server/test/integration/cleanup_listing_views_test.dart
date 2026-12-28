// The hourly clean-up's step for listing views (RecommendationsService.sweepListingViews, export F, spec 3.4): a
// view row goes once its UTC day is before the day two days ago. A file of its own, because the step looks at
// every view there is.
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/recommendations/recommendations_service.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given listing views of several days',
    (sessionBuilder, endpoints) {
      const recommendations = RecommendationsService();
      // The middle of a day, so "today" is the same UTC day for the test and for the step.
      final now = DateTime.utc(2026, 12, 28, 13, 30);
      final today = DateTime.utc(2026, 12, 28);
      late Session session;
      late TestStudent seller;
      late TestStudent viewer;
      late int listingId;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        seller = await makeStudent(sessionBuilder);
        viewer = await makeStudent(sessionBuilder);
        listingId = (await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(),
          requestId(),
        )).listingId!;
      });
      setUp(() async {
        resetRateLimits();
        await ListingView.db.deleteWhere(
          session,
          where: (t) => t.id.notEquals(null),
        );
      });

      Future<void> viewedOn(DateTime day) => ListingView.db.insertRow(
        session,
        ListingView(
          studentId: viewer.id,
          listingId: listingId,
          viewedOn: day,
        ),
      );

      Future<List<DateTime>> daysKept() async => [
        for (final row in await ListingView.db.find(
          session,
          orderBy: (t) => t.viewedOn,
        ))
          row.viewedOn.toUtc(),
      ];

      DateTime daysAgo(int days) => today.subtract(Duration(days: days));

      test('FC6: when the sweep runs then the views of days before the day '
          'two days ago go, and today\'s, yesterday\'s and the day before\'s '
          'stay', () async {
        for (final days in [0, 1, 2, 3, 4, 30]) {
          await viewedOn(daysAgo(days));
        }
        expect(await recommendations.sweepListingViews(session, now: now), 3);
        expect(await daysKept(), [daysAgo(2), daysAgo(1), daysAgo(0)]);
        // Nothing more to take.
        expect(await recommendations.sweepListingViews(session, now: now), 0);
      });

      test(
        'FC7: when a student opens a listing today and the sweep runs '
        'then today\'s view stays, so opening it again scores no second point',
        () async {
          // Through the real call, on the real clock.
          final first = await endpoints.listings.getListing(
            viewer.calls,
            listingId,
          );
          expect(first.outcome.code, OutcomeCode.success);
          Future<double> scoreOf() async => (await UserCategoryInterest.db.find(
            session,
            where: (t) => t.studentId.equals(viewer.id),
          )).fold<double>(0, (sum, row) => sum + row.score);
          final scored = await scoreOf();
          expect(scored, greaterThan(0));

          final day = (await ListingView.db.find(session)).single.viewedOn;
          expect(await recommendations.sweepListingViews(session), 0);
          expect(
            [
              for (final row in await ListingView.db.find(session))
                row.viewedOn,
            ],
            [day],
          );

          await endpoints.listings.getListing(viewer.calls, listingId);
          // Unless midnight UTC passed while this test ran: then the second visit is another day's, and scores.
          final now = DateTime.now().toUtc();
          if (DateTime.utc(now.year, now.month, now.day) == day.toUtc()) {
            expect(await ListingView.db.count(session), 1);
            // The stored score changes only when a point is added.
            expect(await scoreOf(), scored);
          }
        },
      );

      test('FC8: when the sweep runs then views of a service and of a '
          'Looking For post stay, however old: they go with their parent '
          'only', () async {
        final serviceCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('tech-repair'),
        ))!;
        final requestCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('rides'),
        ))!;
        final service = await Service.db.insertRow(
          session,
          Service(
            collegeId: seller.row.collegeId,
            ownerId: seller.id,
            categoryId: serviceCategory.id!,
            name: 'Laptop fixes',
            description: 'Screens and batteries.',
            status: ServiceStatus.available,
          ),
        );
        final post = await LookingForPost.db.insertRow(
          session,
          LookingForPost(
            collegeId: seller.row.collegeId,
            requesterId: seller.id,
            categoryId: requestCategory.id!,
            title: 'Ride home',
            details: 'Friday afternoon.',
            expiresAt: DateTime.now().toUtc().add(const Duration(days: 20)),
          ),
        );
        await ServiceView.db.insertRow(
          session,
          ServiceView(
            studentId: viewer.id,
            serviceId: service.id!,
            viewedOn: daysAgo(40),
          ),
        );
        await LookingForView.db.insertRow(
          session,
          LookingForView(
            studentId: viewer.id,
            postId: post.id!,
            viewedOn: daysAgo(40),
          ),
        );
        await viewedOn(daysAgo(40));

        expect(await recommendations.sweepListingViews(session, now: now), 1);
        expect(await ServiceView.db.count(session), 1);
        expect(await LookingForView.db.count(session), 1);
      });

      test(
        'FC9: when the sweep only counts '
        'then it says how many it would delete and deletes nothing',
        () async {
          for (final days in [0, 3, 5]) {
            await viewedOn(daysAgo(days));
          }
          expect(
            await recommendations.sweepListingViews(
              session,
              now: now,
              countOnly: true,
            ),
            2,
          );
          expect(await daysKept(), [daysAgo(5), daysAgo(3), daysAgo(0)]);
          // The count was right.
          expect(await recommendations.sweepListingViews(session, now: now), 2);
        },
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
