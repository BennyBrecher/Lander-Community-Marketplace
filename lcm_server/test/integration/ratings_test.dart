// Ratings: who may rate a service or a student, one voice per target, who sees what, reports, the staff
// decisions, the totals under two ratings at once, the spotlight, the "rate this service" ask, and what deletes
// do to ratings.
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/ratings/ratings_service.dart';
import 'package:lcm_server/src/settings/settings_registry.dart';
import 'package:lcm_server/src/settings/settings_service.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given students who rate services and each other',
    (sessionBuilder, endpoints) {
      const ratings = RatingsService();
      late Session session;
      late Category serviceCategory;
      late Category itemCategory;
      late Category requestCategory;
      late TestStudent developer;
      late TestStudent staff;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        serviceCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('tech-repair'),
        ))!;
        itemCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('textbooks'),
        ))!;
        requestCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('rides'),
        ))!;
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        staff = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.college_staff,
        );
      });
      setUp(() {
        resetRateLimits();
        final now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
      });
      tearDownAll(() {
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
      });

      String tag() => requestId().substring(0, 6);

      Future<Service> service(
        TestStudent owner, {
        ServiceStatus status = ServiceStatus.available,
        DateTime? createdAt,
      }) => Service.db.insertRow(
        session,
        Service(
          collegeId: owner.row.collegeId,
          ownerId: owner.id,
          categoryId: serviceCategory.id!,
          name: 'Haircuts ${tag()}',
          description: 'Dorm haircuts.',
          status: status,
          createdAt: createdAt,
        ),
      );

      /// [customer] starts a chat about [s]; its owner answers unless [ownerAnswers] is false.
      Future<int> chat(
        TestStudent customer,
        Service s,
        TestStudent owner, {
        bool ownerAnswers = true,
      }) async {
        final started = await endpoints.chat.startConversation(
          customer.calls,
          ConversationContextKind.service,
          s.id!,
          'Are you free tonight?',
          requestId(),
        );
        expect(started.outcome.code, OutcomeCode.success);
        if (ownerAnswers) {
          final reply = await endpoints.chat.sendMessage(
            owner.calls,
            started.conversationId!,
            'Yes, come by at eight.',
            requestId(),
          );
          expect(reply.outcome.code, OutcomeCode.success);
        }
        return started.conversationId!;
      }

      Future<RateResult> rate(
        TestStudent who,
        Service s,
        int stars, {
        String? body,
      }) => endpoints.ratings.rateService(who.calls, s.id!, stars, body: body);

      Future<Service> reread(Service s) async =>
          (await Service.db.findById(session, s.id!))!;

      Future<Student> rereadStudent(TestStudent s) async =>
          (await Student.db.findById(session, s.id))!;

      /// A closed auction of [seller]'s that [winner] won (or an open one with no winner).
      Future<Auction> auction(
        TestStudent seller, {
        TestStudent? winner,
        AuctionStatus status = AuctionStatus.closed,
        String title = 'Desk lamp',
      }) async {
        final listing = await Listing.db.insertRow(
          session,
          Listing(
            collegeId: seller.row.collegeId,
            sellerId: seller.id,
            categoryId: itemCategory.id!,
            title: '$title ${tag()}',
            description: 'Works fine.',
            condition: ListingCondition.good,
            saleFormat: SaleFormat.auction,
            status: ListingStatus.available,
          ),
        );
        final now = DateTime.now().toUtc();
        return Auction.db.insertRow(
          session,
          Auction(
            listingId: listing.id!,
            startingPriceCents: 1000,
            minIncrementCents: 100,
            endsAt: now.add(const Duration(hours: 1)),
            status: status,
            winnerId: winner?.id,
            leaderId: winner?.id,
            closedAt: status == AuctionStatus.closed ? now : null,
            createdAt: now.subtract(const Duration(days: 1)),
          ),
        );
      }

      /// [buyer] and [seller] write to each other about [won]'s listing, and [buyer] rates the seller with
      /// [stars] (sale_ratings_test.dart has the rules of a listing's rating).
      Future<RateResult> rateAuctionSeller(
        TestStudent buyer,
        Auction won,
        TestStudent seller,
        int stars,
      ) async {
        final started = await endpoints.chat.startConversation(
          buyer.calls,
          ConversationContextKind.listing,
          won.listingId,
          'Is it still working?',
          requestId(),
        );
        await endpoints.chat.sendMessage(
          seller.calls,
          started.conversationId!,
          'Yes.',
          requestId(),
        );
        return endpoints.ratings.rateListingSeller(
          buyer.calls,
          won.listingId,
          stars,
        );
      }

      /// A Looking For post of [requester]'s, settled with [claimant] unless [settled] is false.
      Future<LookingForPost> post(
        TestStudent requester,
        TestStudent claimant, {
        bool settled = true,
      }) => LookingForPost.db.insertRow(
        session,
        LookingForPost(
          collegeId: requester.row.collegeId,
          requesterId: requester.id,
          categoryId: requestCategory.id!,
          title: 'Ride to the airport ${tag()}',
          details: 'Sunday morning.',
          status: settled ? LookingForStatus.settled : LookingForStatus.open,
          expiresAt: DateTime.now().toUtc().add(const Duration(days: 3)),
          settledClaimantId: settled ? claimant.id : null,
          settledAt: settled ? DateTime.now().toUtc() : null,
        ),
      );

      Future<SettleRating> settleRating(
        TestStudent requester,
        int postId,
        int stars, {
        String? body,
      }) => session.db.transaction(
        (tx) => ratings.rateSettledClaimant(
          session,
          tx,
          requester: requester.row,
          postId: postId,
          stars: stars,
          body: body,
        ),
      );

      Future<List<Notification>> notesOf(
        TestStudent who,
        NotificationKind kind,
      ) => Notification.db.find(
        session,
        where: (t) => t.recipientId.equals(who.id) & t.kind.equals(kind),
        orderBy: (t) => t.id,
      );

      // ---------------------------------------------------------------------------------------------------
      group('when a student rates a service', () {
        late TestStudent owner;
        late TestStudent customer;
        late Service shop;

        setUp(() async {
          owner = await makeStudent(sessionBuilder);
          customer = await makeStudent(sessionBuilder);
          shop = await service(owner);
        });

        test('then before both sides wrote in a chat about it the answer is '
            'chat first', () async {
          final none = await rate(customer, shop, 5);
          expect(none.outcome.code, OutcomeCode.forbidden);
          expect(none.refusal, RatingRefusal.chat_first);

          // Only the customer wrote: still not enough.
          await chat(customer, shop, owner, ownerAnswers: false);
          final halfway = await rate(customer, shop, 5);
          expect(halfway.refusal, RatingRefusal.chat_first);
          expect(
            await Rating.db.count(
              session,
              where: (t) => t.serviceId.equals(shop.id!),
            ),
            0,
          );
          expect((await reread(shop)).ratingCount, 0);
        });

        test('then after both wrote it is saved, counted, and the owner is '
            'told without being told who', () async {
          final conversation = await chat(customer, shop, owner);
          final saved = await rate(customer, shop, 4, body: '  Quick, neat. ');
          expect(saved.outcome.code, OutcomeCode.success);
          expect(saved.refusal, isNull);
          expect(saved.rating!.stars, 4);
          expect(saved.rating!.body, 'Quick, neat.');

          final row = (await Rating.db.findById(session, saved.rating!.id))!;
          expect(row.serviceId, shop.id);
          expect(row.ratedStudentId, isNull);
          expect(row.raterId, customer.id);
          expect(row.collegeId, shop.collegeId);
          expect(row.basedOnKind, RatingBasisKind.service_chat);
          expect(row.basedOnId, conversation);

          final after = await reread(shop);
          expect(after.ratingSum, 4);
          expect(after.ratingCount, 1);
          // The owner's own (person) totals are a different thing and do not move.
          expect((await rereadStudent(owner)).ratingCount, 0);

          final told = await notesOf(owner, NotificationKind.service_rated);
          expect(told, hasLength(1));
          expect(told.single.actorId, isNull);
          expect(told.single.subjectKind, NotificationSubjectKind.service);
          expect(told.single.subjectId, shop.id);
          final bell = await endpoints.notifications.listMyNotifications(
            owner.calls,
            pageSize: 20,
          );
          final view = bell.items.firstWhere(
            (n) => n.kind == NotificationKind.service_rated,
          );
          expect(view.actorUsername, isNull);
        });

        test('then rating it again replaces the stars and text, the totals '
            'move by the difference, and the owner is told again', () async {
          await chat(customer, shop, owner);
          await rate(customer, shop, 2, body: 'Late.');
          final again = await rate(customer, shop, 5, body: '   ');
          expect(again.outcome.code, OutcomeCode.success);
          expect(again.rating!.body, isNull);

          final rows = await Rating.db.find(
            session,
            where: (t) => t.serviceId.equals(shop.id!),
          );
          expect(rows, hasLength(1));
          expect(rows.single.stars, 5);
          expect(rows.single.body, isNull);
          expect(rows.single.updatedAt.isBefore(rows.single.createdAt), false);
          final after = await reread(shop);
          expect(after.ratingSum, 5);
          expect(after.ratingCount, 1);
          expect(
            await notesOf(owner, NotificationKind.service_rated),
            hasLength(2),
          );
        });

        test('then wrong stars and too much text are refused, naming the '
            'field', () async {
          await chat(customer, shop, owner);
          for (final stars in [0, 6, -1]) {
            final wrong = await rate(customer, shop, stars);
            expect(wrong.outcome.code, OutcomeCode.invalid_input);
            expect(wrong.outcome.field, 'stars');
          }
          final long = await rate(customer, shop, 3, body: 'a' * 301);
          expect(long.outcome.code, OutcomeCode.invalid_input);
          expect(long.outcome.field, 'body');
          // 300 characters fit, counted as characters: an emoji is one, not two.
          final fits = await rate(customer, shop, 3, body: '😀' * 300);
          expect(fits.outcome.code, OutcomeCode.success);
          expect((await reread(shop)).ratingCount, 1);
        });

        test('then the owner cannot rate their own service', () async {
          final own = await rate(owner, shop, 5);
          expect(own.outcome.code, OutcomeCode.forbidden);
          expect(own.refusal, RatingRefusal.own_service);
        });

        test('then a student who has not finished onboarding is refused with '
            'that rule', () async {
          final fresh = await makeStudent(sessionBuilder, onboarded: false);
          final refused = await rate(fresh, shop, 5);
          expect(refused.refusal, RatingRefusal.not_onboarded);
          expect(refused.outcome.code, OutcomeCode.forbidden);
        });

        test('then a missing service, one of another college and one not '
            'approved are refused in the same words', () async {
          final elsewhere = await makeStudent(
            sessionBuilder,
            collegeId: (await otherCollege(session)).id,
          );
          final foreign = await service(elsewhere);
          final waiting = await service(
            owner,
            status: ServiceStatus.pending_review,
          );
          final turnedDown = await service(
            owner,
            status: ServiceStatus.rejected,
          );
          final answers = [
            await endpoints.ratings.rateService(customer.calls, 999999999, 5),
            await rate(customer, foreign, 5),
            await rate(customer, waiting, 5),
            await rate(customer, turnedDown, 5),
          ];
          for (final a in answers) {
            expect(a.outcome.code, OutcomeCode.forbidden);
            expect(a.refusal, RatingRefusal.not_found);
            expect(a.outcome.reason, RatingsService.noSuchService);
          }
        });

        test('then an unlisted service may still be rated', () async {
          await chat(customer, shop, owner);
          await Service.db.updateById(
            session,
            shop.id!,
            columnValues: (t) => [t.status(ServiceStatus.unlisted)],
          );
          expect(
            (await rate(customer, shop, 4)).outcome.code,
            OutcomeCode.success,
          );
        });

        test('then two students rating at once are both counted', () async {
          final second = await makeStudent(sessionBuilder);
          await chat(customer, shop, owner);
          await chat(second, shop, owner);
          final both = await Future.wait([
            rate(customer, shop, 5),
            rate(second, shop, 2),
          ]);
          expect(
            both.map((r) => r.outcome.code),
            everyElement(OutcomeCode.success),
          );
          final after = await reread(shop);
          expect(after.ratingSum, 7);
          expect(after.ratingCount, 2);
        });

        test('then the same student rating twice at once leaves one rating, '
            'counted once', () async {
          await chat(customer, shop, owner);
          final both = await Future.wait([
            rate(customer, shop, 1),
            rate(customer, shop, 4),
          ]);
          expect(
            both.map((r) => r.outcome.code),
            everyElement(OutcomeCode.success),
          );
          final rows = await Rating.db.find(
            session,
            where: (t) => t.serviceId.equals(shop.id!),
          );
          expect(rows, hasLength(1));
          final after = await reread(shop);
          expect(after.ratingCount, 1);
          expect(after.ratingSum, rows.single.stars);
        });
      });

      // ---------------------------------------------------------------------------------------------------
      group('when students read a service\'s ratings', () {
        late TestStudent owner;
        late TestStudent customer;
        late TestStudent other;
        late TestStudent stranger;
        late Service shop;

        setUp(() async {
          owner = await makeStudent(sessionBuilder);
          customer = await makeStudent(sessionBuilder);
          other = await makeStudent(sessionBuilder);
          stranger = await makeStudent(sessionBuilder);
          shop = await service(owner);
          await chat(customer, shop, owner);
          await chat(other, shop, owner);
          await rate(customer, shop, 5, body: 'Great cut.');
          await rate(other, shop, 2);
        });

        test('then anyone of the college sees the average, the count and the '
            'ratings newest first, never who wrote them', () async {
          final read = await endpoints.ratings.getServiceRatings(
            stranger.calls,
            shop.id!,
            pageSize: 20,
          );
          expect(read.outcome.code, OutcomeCode.success);
          final r = read.ratings!;
          expect(r.average, 3.5);
          expect(r.count, 2);
          expect(r.ratings.map((x) => x.stars), [2, 5]);
          expect(r.ratings.last.body, 'Great cut.');
          expect(r.ratings.every((x) => !x.reported), isTrue);
          expect(r.mine, isNull);
          expect(r.mayRate, isFalse);
          expect(r.refusal, RatingRefusal.chat_first);
          expect(r.mayReport, isFalse);
          // Nothing in the answer names a student.
          expect(r.toJson().toString(), isNot(contains(customer.row.username)));
          expect(r.toJson().toString(), isNot(contains('rater')));
        });

        test('then pages follow the cursor', () async {
          final first = await endpoints.ratings.getServiceRatings(
            stranger.calls,
            shop.id!,
            pageSize: 1,
          );
          expect(first.ratings!.ratings.single.stars, 2);
          expect(first.ratings!.nextCursor, isNotNull);
          final second = await endpoints.ratings.getServiceRatings(
            stranger.calls,
            shop.id!,
            pageSize: 1,
            cursor: first.ratings!.nextCursor,
          );
          expect(second.ratings!.ratings.single.stars, 5);
          expect(second.ratings!.nextCursor, isNull);
        });

        test('then a rater sees their own rating and may rate again', () async {
          final read = await endpoints.ratings.getServiceRatings(
            customer.calls,
            shop.id!,
            pageSize: 20,
          );
          expect(read.ratings!.mine!.stars, 5);
          expect(read.ratings!.mayRate, isTrue);
          expect(read.ratings!.refusal, isNull);
        });

        test('then the owner may report but not rate, and sees which ratings '
            'they reported', () async {
          final ownerRead = await endpoints.ratings.getServiceRatings(
            owner.calls,
            shop.id!,
            pageSize: 20,
          );
          expect(ownerRead.ratings!.mayReport, isTrue);
          expect(ownerRead.ratings!.refusal, RatingRefusal.own_service);
          final low = ownerRead.ratings!.ratings.first;
          expect(
            (await endpoints.ratings.reportRating(
              owner.calls,
              low.id,
            )).outcome.code,
            OutcomeCode.success,
          );
          final again = await endpoints.ratings.getServiceRatings(
            owner.calls,
            shop.id!,
            pageSize: 20,
          );
          expect(again.ratings!.ratings.first.reported, isTrue);
          // The public is not told about the report.
          final public = await endpoints.ratings.getServiceRatings(
            stranger.calls,
            shop.id!,
            pageSize: 20,
          );
          expect(public.ratings!.ratings.first.reported, isFalse);
        });

        test('then a student who has not finished onboarding may read but is '
            'told why they may not rate', () async {
          final fresh = await makeStudent(sessionBuilder, onboarded: false);
          final read = await endpoints.ratings.getServiceRatings(
            fresh.calls,
            shop.id!,
            pageSize: 20,
          );
          expect(read.outcome.code, OutcomeCode.success);
          expect(read.ratings!.refusal, RatingRefusal.not_onboarded);
        });

        test('then another college, a missing service and one waiting for '
            'review are refused alike; its owner can still read it', () async {
          final elsewhere = await makeStudent(
            sessionBuilder,
            collegeId: (await otherCollege(session)).id,
          );
          final waiting = await service(
            owner,
            status: ServiceStatus.pending_review,
          );
          final answers = [
            await endpoints.ratings.getServiceRatings(
              elsewhere.calls,
              shop.id!,
              pageSize: 20,
            ),
            await endpoints.ratings.getServiceRatings(
              stranger.calls,
              999999999,
              pageSize: 20,
            ),
            await endpoints.ratings.getServiceRatings(
              stranger.calls,
              waiting.id!,
              pageSize: 20,
            ),
          ];
          for (final a in answers) {
            expect(a.outcome.code, OutcomeCode.forbidden);
            expect(a.outcome.reason, RatingsService.noSuchService);
            expect(a.ratings, isNull);
          }
          final ownerRead = await endpoints.ratings.getServiceRatings(
            owner.calls,
            waiting.id!,
            pageSize: 20,
          );
          expect(ownerRead.outcome.code, OutcomeCode.success);
          expect(ownerRead.ratings!.count, 0);
          expect(ownerRead.ratings!.average, isNull);
        });
      });

      // ---------------------------------------------------------------------------------------------------
      group('when a settled Looking For post is rated', () {
        late TestStudent requester;
        late TestStudent helper;

        setUp(() async {
          requester = await makeStudent(sessionBuilder);
          helper = await makeStudent(sessionBuilder);
        });

        test('then the requester rates the student they chose, inside the '
            'settle call\'s transaction', () async {
          final done = await post(requester, helper);
          final settled = await settleRating(requester, done.id!, 5);
          expect(settled.note, isNull);
          final written = settled.written!;
          expect(written.rating.ratedStudentId, helper.id);
          expect(written.rating.basedOnKind, RatingBasisKind.looking_for);
          expect(written.rating.basedOnId, done.id);
          expect(written.notification.kind, NotificationKind.student_rated);
          expect(
            written.notification.subjectKind,
            NotificationSubjectKind.looking_for,
          );
          expect((await rereadStudent(helper)).ratingSum, 5);

          // A second settled post with the same helper replaces the one rating.
          final next = await post(requester, helper);
          await settleRating(requester, next.id!, 3);
          final h = await rereadStudent(helper);
          expect(h.ratingSum, 3);
          expect(h.ratingCount, 1);
          final about = await endpoints.ratings.getRatingsAboutMe(
            helper.calls,
            pageSize: 20,
          );
          expect(about.items.single.basedOnId, next.id);
          expect(about.items.single.basedOnTitle, next.title);
        });

        test('then an open post, someone else\'s post and the requester '
            'themselves are refused', () async {
          final open = await post(requester, helper, settled: false);
          await expectLater(
            settleRating(requester, open.id!, 5),
            throwsA(
              isA<RatingRefused>().having(
                (r) => r.refusal,
                'refusal',
                RatingRefusal.not_closed,
              ),
            ),
          );
          final done = await post(requester, helper);
          await expectLater(
            settleRating(helper, done.id!, 5),
            throwsA(
              isA<RatingRefused>().having(
                (r) => r.refusal,
                'refusal',
                RatingRefusal.not_found,
              ),
            ),
          );
          final mine = await post(requester, requester);
          await expectLater(
            settleRating(requester, mine.id!, 5),
            throwsA(
              isA<RatingRefused>().having(
                (r) => r.refusal,
                'refusal',
                RatingRefusal.self,
              ),
            ),
          );
          expect((await rereadStudent(helper)).ratingCount, 0);
        });

        test(
          'then after staff removed the requester\'s earlier rating of that '
          'student nothing is written or thrown, and the answer says why',
          () async {
            final first = await post(requester, helper);
            final id = (await settleRating(
              requester,
              first.id!,
              1,
            )).written!.rating.id!;
            await endpoints.admin.removeRating(staff.calls, id, 'Off topic');

            final next = await post(requester, helper);
            final settled = await settleRating(
              requester,
              next.id!,
              5,
              body: 'Great',
            );
            expect(settled.written, isNull);
            expect(settled.removedReason, 'Off topic');
            expect(settled.note, contains('removed'));
            expect(settled.note, contains('Off topic'));
            final rows = await Rating.db.find(
              session,
              where: (t) =>
                  t.raterId.equals(requester.id) &
                  t.ratedStudentId.equals(helper.id),
            );
            expect(rows, hasLength(1));
            expect(rows.single.removedAt, isNotNull);
            expect(rows.single.stars, 1);
            expect(rows.single.basedOnId, first.id);
            final h = await rereadStudent(helper);
            expect(h.ratingCount, 0);
            expect(h.ratingSum, 0);
            expect(
              await notesOf(helper, NotificationKind.student_rated),
              hasLength(1),
            );
          },
        );

        test('then the rated student can report it, once', () async {
          final done = await post(requester, helper);
          final written = await settleRating(requester, done.id!, 1);
          final id = written.written!.rating.id!;
          final first = await endpoints.ratings.reportRating(helper.calls, id);
          expect(first.outcome.code, OutcomeCode.success);
          final reported = (await Rating.db.findById(session, id))!;
          expect(reported.reportedBy, helper.id);
          expect(reported.reportedAt, isNotNull);

          final twice = await endpoints.ratings.reportRating(helper.calls, id);
          expect(twice.outcome.code, OutcomeCode.success);
          final unchanged = (await Rating.db.findById(session, id))!;
          expect(unchanged.reportedAt, reported.reportedAt);

          // The rater, a stranger and a missing id are refused alike.
          final stranger = await makeStudent(sessionBuilder);
          for (final (who, rid) in [
            (requester, id),
            (stranger, id),
            (helper, 999999999),
          ]) {
            final refused = await endpoints.ratings.reportRating(
              who.calls,
              rid,
            );
            expect(refused.outcome.code, OutcomeCode.forbidden);
            expect(refused.outcome.reason, RatingsService.noSuchRatingAboutYou);
          }
        });
      });

      // ---------------------------------------------------------------------------------------------------
      group('when staff look after ratings', () {
        late TestStudent owner;
        late TestStudent customer;
        late TestStudent other;
        late Service shop;
        late int bad;
        late int fine;

        setUp(() async {
          owner = await makeStudent(sessionBuilder);
          customer = await makeStudent(sessionBuilder);
          other = await makeStudent(sessionBuilder);
          shop = await service(owner);
          await chat(customer, shop, owner);
          await chat(other, shop, owner);
          bad = (await rate(customer, shop, 1, body: 'Rude words')).rating!.id;
          fine = (await rate(other, shop, 4)).rating!.id;
          await endpoints.ratings.reportRating(owner.calls, bad);
        });

        test('then a plain student cannot use any staff call', () async {
          final answers = [
            (await endpoints.admin.findRatings(customer.calls)).outcome,
            (await endpoints.admin.removeRating(
              customer.calls,
              bad,
              'Abusive words',
            )).outcome,
            (await endpoints.admin.restoreRating(customer.calls, bad)).outcome,
            (await endpoints.admin.keepRating(customer.calls, bad)).outcome,
          ];
          expect(answers.map((o) => o.code).toSet(), {OutcomeCode.forbidden});
        });

        test('then the list shows open reports first, with who wrote it, and '
            'filters', () async {
          final all = await endpoints.admin.findRatings(staff.calls);
          expect(all.outcome.code, OutcomeCode.success);
          final ids = all.ratings.map((r) => r.id).toList();
          expect(ids.indexOf(bad), lessThan(ids.indexOf(fine)));
          expect(all.ratings.first.reportedAt, isNotNull);
          final row = all.ratings.firstWhere((r) => r.id == bad);
          expect(row.raterUsername, customer.row.username);
          expect(row.serviceName, shop.name);
          expect(row.reportedByUsername, owner.row.username);
          expect(row.body, 'Rude words');
          expect(all.total, greaterThanOrEqualTo(2));

          final reported = await endpoints.admin.findRatings(
            staff.calls,
            filter: RatingFilter.reported,
          );
          expect(reported.ratings.map((r) => r.id), contains(bad));
          expect(reported.ratings.map((r) => r.id), isNot(contains(fine)));
          expect(reported.total, reported.ratings.length);
          final removed = await endpoints.admin.findRatings(
            staff.calls,
            filter: RatingFilter.removed,
          );
          expect(removed.ratings.map((r) => r.id), isNot(contains(bad)));
        });

        test('then a rating of a person says what it was for', () async {
          final done = await post(customer, other);
          final settled = await settleRating(customer, done.id!, 4);
          final won = await auction(other, winner: owner, title: 'Desk fan');
          final byAuction = await rateAuctionSeller(owner, won, other, 3);
          final all = await endpoints.admin.findRatings(staff.calls);
          String? titleOf(int id) =>
              all.ratings.firstWhere((r) => r.id == id).basedOnTitle;
          expect(titleOf(settled.written!.rating.id!), done.title);
          expect(titleOf(byAuction.rating!.id), startsWith('Desk fan'));
          expect(titleOf(fine), isNull);
        });

        test('then pages past the first 50 follow the offset, keep open '
            'reports first, and every page says the same total', () async {
          // 60 more ratings of one service, a few of them reported, written straight to the table.
          final big = await service(owner);
          final now = DateTime.now().toUtc();
          for (var i = 0; i < 60; i++) {
            await Rating.db.insertRow(
              session,
              Rating(
                collegeId: big.collegeId,
                serviceId: big.id,
                stars: 1 + i % 5,
                basedOnKind: RatingBasisKind.service_chat,
                basedOnId: 0,
                createdAt: now,
                updatedAt: now,
                reportedAt: i % 20 == 0 ? now : null,
                reportedBy: i % 20 == 0 ? owner.id : null,
              ),
            );
          }
          final first = await endpoints.admin.findRatings(staff.calls);
          expect(first.total, greaterThan(60));
          expect(first.ratings, hasLength(RatingsService.staffPageSize));
          final seen = <AdminRatingRow>[...first.ratings];
          while (seen.length < first.total) {
            final page = await endpoints.admin.findRatings(
              staff.calls,
              offset: seen.length,
            );
            expect(page.outcome.code, OutcomeCode.success);
            expect(page.total, first.total);
            expect(page.ratings, isNotEmpty);
            seen.addAll(page.ratings);
          }
          final ids = seen.map((r) => r.id).toList();
          expect(ids.toSet(), hasLength(first.total), reason: 'no repeats');
          bool open(AdminRatingRow r) =>
              r.reportedAt != null && r.removedAt == null;
          final lastOpen = seen.lastIndexWhere(open);
          final firstClosed = seen.indexWhere((r) => !open(r));
          expect(lastOpen, lessThan(firstClosed));
          final past = await endpoints.admin.findRatings(
            staff.calls,
            offset: first.total,
          );
          expect(past.ratings, isEmpty);
          expect(past.total, first.total);
        });

        test('then staff of another college neither see nor touch it; a '
            'developer sees every college', () async {
          final foreignStaff = await promote(
            sessionBuilder,
            await makeStudent(
              sessionBuilder,
              collegeId: (await otherCollege(session)).id,
            ),
            StudentRole.college_staff,
          );
          final seen = await endpoints.admin.findRatings(foreignStaff.calls);
          expect(seen.ratings.map((r) => r.id), isNot(contains(bad)));
          final remove = await endpoints.admin.removeRating(
            foreignStaff.calls,
            bad,
            'Abusive words',
          );
          expect(remove.outcome.code, OutcomeCode.forbidden);
          expect(remove.outcome.reason, RatingsService.noSuchRating);
          expect((await Rating.db.findById(session, bad))!.removedAt, isNull);

          final dev = await endpoints.admin.findRatings(developer.calls);
          expect(dev.ratings.map((r) => r.id), contains(bad));
        });

        test('then removing needs a reason, hides and uncounts it, logs it, '
            'tells the rater, and locks the rater out', () async {
          final noReason = await endpoints.admin.removeRating(
            staff.calls,
            bad,
            ' x ',
          );
          expect(noReason.outcome.code, OutcomeCode.invalid_input);
          expect(noReason.outcome.field, 'reason');

          final removed = await endpoints.admin.removeRating(
            staff.calls,
            bad,
            'Abusive words',
          );
          expect(removed.outcome.code, OutcomeCode.success);
          final row = (await Rating.db.findById(session, bad))!;
          expect(row.removedAt, isNotNull);
          expect(row.removedBy, staff.id);
          expect(row.removedReason, 'Abusive words');
          final after = await reread(shop);
          expect(after.ratingSum, 4);
          expect(after.ratingCount, 1);

          final public = await endpoints.ratings.getServiceRatings(
            other.calls,
            shop.id!,
            pageSize: 20,
          );
          expect(public.ratings!.ratings.map((r) => r.id), [fine]);
          expect(public.ratings!.count, 1);

          final line = (await AdminAudit.db.findFirstRow(
            session,
            where: (t) =>
                t.action.equals('rating.remove') & t.targetId.equals(bad),
          ))!;
          expect(line.actorId, staff.id);
          expect(line.detail, contains('Abusive words'));
          expect(line.detail, isNot(contains('Rude words')));

          final told = await notesOf(customer, NotificationKind.rating_removed);
          expect(told.single.subjectKind, NotificationSubjectKind.service);
          expect(told.single.subjectId, shop.id);

          // The rater can neither edit it nor rate again, and is told why.
          final retry = await rate(customer, shop, 5);
          expect(retry.outcome.code, OutcomeCode.forbidden);
          expect(retry.refusal, RatingRefusal.removed);
          final read = await endpoints.ratings.getServiceRatings(
            customer.calls,
            shop.id!,
            pageSize: 20,
          );
          expect(read.ratings!.mine, isNull);
          expect(read.ratings!.refusal, RatingRefusal.removed);
          expect(read.ratings!.mineRemovedReason, 'Abusive words');
          // Only the rater is told the reason.
          final others = await endpoints.ratings.getServiceRatings(
            other.calls,
            shop.id!,
            pageSize: 20,
          );
          expect(others.ratings!.mineRemovedReason, isNull);
          expect((await reread(shop)).ratingCount, 1);

          // The owner cannot report a removed rating either; it reads as missing.
          final report = await endpoints.ratings.reportRating(owner.calls, bad);
          expect(report.outcome.reason, RatingsService.noSuchRatingAboutYou);

          final twice = await endpoints.admin.removeRating(
            staff.calls,
            bad,
            'Abusive words',
          );
          expect(twice.outcome.code, OutcomeCode.forbidden);
        });

        test('then restoring brings it back as it was', () async {
          await endpoints.admin.removeRating(staff.calls, bad, 'Abusive words');
          final notRemoved = await endpoints.admin.restoreRating(
            staff.calls,
            fine,
          );
          expect(notRemoved.outcome.code, OutcomeCode.forbidden);

          final back = await endpoints.admin.restoreRating(staff.calls, bad);
          expect(back.outcome.code, OutcomeCode.success);
          final row = (await Rating.db.findById(session, bad))!;
          expect(row.removedAt, isNull);
          expect(row.removedBy, isNull);
          expect(row.removedReason, isNull);
          expect(row.stars, 1);
          expect(row.body, 'Rude words');
          expect(row.reportedAt, isNotNull);
          final after = await reread(shop);
          expect(after.ratingSum, 5);
          expect(after.ratingCount, 2);
          expect(
            await AdminAudit.db.count(
              session,
              where: (t) =>
                  t.action.equals('rating.restore') & t.targetId.equals(bad),
            ),
            1,
          );
          // And its writer may change it again.
          expect(
            (await rate(customer, shop, 3)).outcome.code,
            OutcomeCode.success,
          );
        });

        test('then keeping a reported rating clears the report and nothing '
            'else', () async {
          final unreported = await endpoints.admin.keepRating(
            staff.calls,
            fine,
          );
          expect(unreported.outcome.code, OutcomeCode.forbidden);

          final kept = await endpoints.admin.keepRating(staff.calls, bad);
          expect(kept.outcome.code, OutcomeCode.success);
          final row = (await Rating.db.findById(session, bad))!;
          expect(row.reportedAt, isNull);
          expect(row.reportedBy, isNull);
          expect(row.removedAt, isNull);
          expect((await reread(shop)).ratingCount, 2);
          expect(
            await AdminAudit.db.count(
              session,
              where: (t) =>
                  t.action.equals('rating.keep') & t.targetId.equals(bad),
            ),
            1,
          );
        });
      });

      // ---------------------------------------------------------------------------------------------------
      test('when a mixed run of ratings, replacements, removals and restores '
          'ends then the totals equal a recount from the rows', () async {
        final owner = await makeStudent(sessionBuilder);
        final shop = await service(owner);
        final raters = [
          for (var i = 0; i < 4; i++) await makeStudent(sessionBuilder),
        ];
        for (final r in raters) {
          await chat(r, shop, owner);
        }
        final ids = <int>[];
        for (final (i, r) in raters.indexed) {
          ids.add((await rate(r, shop, i + 1)).rating!.id);
        }
        await rate(raters[0], shop, 5);
        await endpoints.admin.removeRating(staff.calls, ids[1], 'Off topic');
        await endpoints.admin.removeRating(staff.calls, ids[2], 'Off topic');
        await endpoints.admin.restoreRating(staff.calls, ids[2]);
        await rate(raters[3], shop, 2);

        // And a student's totals the same way.
        final seller = await makeStudent(sessionBuilder);
        final buyer = await makeStudent(sessionBuilder);
        final requester = await makeStudent(sessionBuilder);
        final won = await auction(seller, winner: buyer);
        await rateAuctionSeller(buyer, won, seller, 5);
        await settleRating(requester, (await post(requester, seller)).id!, 2);
        await rateAuctionSeller(buyer, won, seller, 3);

        final running = await reread(shop);
        // 5 + (2 removed) + 3 + 2
        expect(running.ratingSum, 10);
        expect(running.ratingCount, 3);
        final counted = await ratings.recount(session, serviceId: shop.id);
        expect(counted.sum, running.ratingSum);
        expect(counted.count, running.ratingCount);

        final sellerRow = await rereadStudent(seller);
        expect(sellerRow.ratingSum, 5);
        expect(sellerRow.ratingCount, 2);
        final sellerCount = await ratings.recount(
          session,
          studentId: seller.id,
        );
        expect(sellerCount.sum, sellerRow.ratingSum);
        expect(sellerCount.count, sellerRow.ratingCount);

        // The recount repairs totals that drifted.
        await Service.db.updateById(
          session,
          shop.id!,
          columnValues: (t) => [t.ratingSum(99), t.ratingCount(9)],
        );
        await ratings.recount(session, serviceId: shop.id);
        final repaired = await reread(shop);
        expect(repaired.ratingSum, 10);
        expect(repaired.ratingCount, 3);
      });

      // ---------------------------------------------------------------------------------------------------
      test('when the database is handed a rating that breaks a rule then its '
          'checks refuse it', () async {
        final a = await makeStudent(sessionBuilder);
        final b = await makeStudent(sessionBuilder);
        final shop = await service(b);
        Rating row({
          int stars = 3,
          int? student,
          int? serviceId,
          String? body,
        }) => Rating(
          collegeId: a.row.collegeId,
          raterId: a.id,
          ratedStudentId: student,
          serviceId: serviceId,
          stars: stars,
          body: body,
          basedOnKind: RatingBasisKind.auction,
          basedOnId: 1,
        );
        for (final bad in [
          row(stars: 0, student: b.id),
          row(stars: 6, student: b.id),
          row(student: b.id, serviceId: shop.id),
          row(),
          row(student: a.id),
          row(student: b.id, body: 'a' * 301),
        ]) {
          await expectLater(
            Rating.db.insertRow(session, bad),
            throwsA(anything),
          );
        }
        expect(
          await Rating.db.count(
            session,
            where: (t) => t.raterId.equals(a.id),
          ),
          0,
        );
      });

      // ---------------------------------------------------------------------------------------------------
      group('when the Service Hub picks its spotlight', () {
        tearDown(() async {
          await const SettingsService().reset(
            session,
            actor: developer.row,
            key: SettingKeys.spotlightMinRatings,
          );
        });

        /// A college of its own for each test, so no other test's services can take the spotlight.
        Future<College> newCollege() {
          final t = tag();
          return College.db.insertRow(
            session,
            College(
              name: 'Spotlight College $t',
              shortName: 'spot-$t',
              emailDomains: ['spot-$t.test'],
            ),
          );
        }

        Future<Service> rated(
          College college,
          int sum,
          int count, {
          ServiceStatus status = ServiceStatus.available,
          DateTime? createdAt,
        }) async {
          final owner = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final s = await service(owner, status: status, createdAt: createdAt);
          await Service.db.updateById(
            session,
            s.id!,
            columnValues: (t) => [t.ratingSum(sum), t.ratingCount(count)],
          );
          return s;
        }

        test('then with no service at the least number of ratings there is '
            'none', () async {
          final college = await newCollege();
          await rated(college, 10, 2);
          expect(await ratings.spotlight(session, college.id!), isNull);
        });

        test('then the highest average wins; ties go to more ratings, then '
            'to the older service', () async {
          final college = await newCollege();
          final now = DateTime.now().toUtc();
          await rated(college, 12, 3); // 4.0
          final more = await rated(college, 18, 4, createdAt: now); // 4.5 of 4
          await rated(college, 9, 2); // 4.5 but under the least
          // 5.0, but off the hub.
          await rated(college, 15, 3, status: ServiceStatus.unlisted);
          // 5.0 in another college.
          await rated(await newCollege(), 25, 5);
          final older = await rated(
            college,
            18,
            4,
            createdAt: now.subtract(const Duration(days: 9)),
          );
          expect((await ratings.spotlight(session, college.id!))!.id, older.id);

          await Service.db.updateById(
            session,
            more.id!,
            columnValues: (t) => [t.ratingSum(27), t.ratingCount(6)],
          );
          expect((await ratings.spotlight(session, college.id!))!.id, more.id);
        });

        test('then the Rules page sets the least number of ratings', () async {
          final college = await newCollege();
          final two = await rated(college, 10, 2); // 5.0 with two ratings
          final three = await rated(college, 12, 3); // 4.0 with three
          expect((await ratings.spotlight(session, college.id!))!.id, three.id);
          await const SettingsService().set(
            session,
            actor: developer.row,
            key: SettingKeys.spotlightMinRatings,
            value: '2',
          );
          expect((await ratings.spotlight(session, college.id!))!.id, two.id);
          final outOfRange = await endpoints.admin.setSetting(
            developer.calls,
            SettingKeys.spotlightMinRatings,
            '21',
          );
          expect(outOfRange.outcome.code, OutcomeCode.invalid_input);
          final row = (await endpoints.admin.listSettings(developer.calls))
              .settings
              .singleWhere((s) => s.key == SettingKeys.spotlightMinRatings);
          expect(row.defaultValue, '3');
          expect(row.min, 1);
          expect(row.max, 20);
        });

        test('then the hub, its search and a service\'s page tell the app the '
            'rule, and follow a change to it', () async {
          final college = await newCollege();
          final shop = await rated(college, 10, 2);
          final viewer = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          Future<List<int?>> told() async => [
            (await endpoints.business.searchServices(
              viewer.calls,
              pageSize: 20,
            )).spotlightMinRatings,
            (await endpoints.business.searchServices(
              viewer.calls,
              query: 'zzz-no-such-words',
              pageSize: 20,
            )).spotlightMinRatings,
            (await endpoints.business.getService(
              viewer.calls,
              shop.id!,
            )).spotlightMinRatings,
          ];

          expect(await told(), [3, 3, 3]);
          await const SettingsService().set(
            session,
            actor: developer.row,
            key: SettingKeys.spotlightMinRatings,
            value: '2',
          );
          expect(await told(), [2, 2, 2]);
          final page = await endpoints.business.getService(
            viewer.calls,
            shop.id!,
          );
          expect(page.service?.id, shop.id);

          // A refused call carries no rule.
          final refused = await endpoints.business.getService(
            viewer.calls,
            -1,
          );
          expect(refused.service, isNull);
          expect(refused.spotlightMinRatings, isNull);
        });
      });

      // ---------------------------------------------------------------------------------------------------
      group('when a customer reads their notifications after a chat about a '
          'service', () {
        late TestStudent owner;
        late TestStudent customer;
        late Service shop;

        setUp(() async {
          owner = await makeStudent(sessionBuilder);
          customer = await makeStudent(sessionBuilder);
          shop = await service(owner);
        });

        Future<void> age(int conversationId, Duration by) =>
            Conversation.db.updateById(
              session,
              conversationId,
              columnValues: (t) => [
                t.createdAt(DateTime.now().toUtc().subtract(by)),
              ],
            );

        Future<List<Notification>> asks(TestStudent who) =>
            notesOf(who, NotificationKind.rating_ask);

        test('then a day after it began they are asked once, and the owner '
            'never', () async {
          final c = await chat(customer, shop, owner);
          await endpoints.notifications.listMyNotifications(
            customer.calls,
            pageSize: 20,
          );
          expect(await asks(customer), isEmpty, reason: 'not a day yet');

          await age(c, const Duration(days: 2));
          final read = await endpoints.notifications.listMyNotifications(
            customer.calls,
            pageSize: 20,
          );
          expect(
            read.items.where((n) => n.kind == NotificationKind.rating_ask),
            hasLength(1),
          );
          final ask = (await asks(customer)).single;
          expect(ask.subjectKind, NotificationSubjectKind.service);
          expect(ask.subjectId, shop.id);
          expect(ask.actorId, isNull);

          await endpoints.notifications.listMyNotifications(
            customer.calls,
            pageSize: 20,
          );
          await endpoints.notifications.listMyNotifications(
            owner.calls,
            pageSize: 20,
          );
          expect(await asks(customer), hasLength(1));
          expect(await asks(owner), isEmpty);

          // Talking about the same service again does not ask again.
          final again = await chat(customer, shop, owner);
          await age(again, const Duration(days: 3));
          await endpoints.notifications.listMyNotifications(
            customer.calls,
            pageSize: 20,
          );
          expect(await asks(customer), hasLength(1));
        });

        test('then two reads at once still ask once', () async {
          final c = await chat(customer, shop, owner);
          await age(c, const Duration(days: 2));
          await Future.wait([
            endpoints.notifications.listMyNotifications(
              customer.calls,
              pageSize: 20,
            ),
            endpoints.notifications.listMyNotifications(
              customer.calls,
              pageSize: 20,
            ),
            endpoints.notifications.listMyNotifications(
              customer.calls,
              pageSize: 20,
            ),
          ]);
          expect(await asks(customer), hasLength(1));
        });

        test('then nobody is asked when only one side wrote, when the chat is '
            'older than 30 days, or after they rated', () async {
          final quiet = await chat(customer, shop, owner, ownerAnswers: false);
          await age(quiet, const Duration(days: 2));
          await endpoints.notifications.listMyNotifications(
            customer.calls,
            pageSize: 20,
          );
          expect(await asks(customer), isEmpty, reason: 'only one side wrote');

          final other = await makeStudent(sessionBuilder);
          final old = await chat(other, shop, owner);
          await age(old, const Duration(days: 31));
          await endpoints.notifications.listMyNotifications(
            other.calls,
            pageSize: 20,
          );
          expect(await asks(other), isEmpty, reason: 'older than 30 days');

          final rater = await makeStudent(sessionBuilder);
          final c = await chat(rater, shop, owner);
          await rate(rater, shop, 5);
          await age(c, const Duration(days: 2));
          await endpoints.notifications.listMyNotifications(
            rater.calls,
            pageSize: 20,
          );
          expect(await asks(rater), isEmpty, reason: 'already rated');
        });

        test('then rating the service takes its ask away', () async {
          final c = await chat(customer, shop, owner);
          await age(c, const Duration(days: 2));
          await endpoints.notifications.listMyNotifications(
            customer.calls,
            pageSize: 20,
          );
          expect(await asks(customer), hasLength(1));
          final other = await service(owner);
          final c2 = await chat(customer, other, owner);
          await age(c2, const Duration(days: 2));
          await endpoints.notifications.listMyNotifications(
            customer.calls,
            pageSize: 20,
          );
          expect(await asks(customer), hasLength(2));

          expect(
            (await rate(customer, shop, 4)).outcome.code,
            OutcomeCode.success,
          );
          final left = await asks(customer);
          expect(left.map((n) => n.subjectId), [other.id]);
          // Reading again does not ask again.
          await endpoints.notifications.listMyNotifications(
            customer.calls,
            pageSize: 20,
          );
          expect((await asks(customer)).map((n) => n.subjectId), [other.id]);
        });
      });

      // ---------------------------------------------------------------------------------------------------
      test(
        'when an owner opens their business dashboard then each service '
        'shows its own average, count and ratings of the last 14 days',
        () async {
          final owner = await makeStudent(sessionBuilder);
          final shop = await service(owner);
          final quiet = await service(owner);
          final a = await makeStudent(sessionBuilder);
          final b = await makeStudent(sessionBuilder);
          await chat(a, shop, owner);
          await chat(b, shop, owner);
          final old = (await rate(a, shop, 5)).rating!.id;
          await rate(b, shop, 2);
          await Rating.db.updateById(
            session,
            old,
            columnValues: (t) => [
              t.createdAt(
                DateTime.now().toUtc().subtract(const Duration(days: 20)),
              ),
            ],
          );

          final result = await endpoints.business.getMyBusiness(owner.calls);
          final rows = {for (final s in result.business!.services) s.id: s};
          expect(rows[shop.id]!.ratingAverage, 3.5);
          expect(rows[shop.id]!.ratingCount, 2);
          expect(rows[shop.id]!.ratings14, 1);
          expect(rows[quiet.id]!.ratingAverage, isNull);
          expect(rows[quiet.id]!.ratingCount, 0);
          expect(rows[quiet.id]!.ratings14, 0);
          // The owner's own (person) rating is still there, apart.
          expect(result.business!.ratingCount, 0);
        },
      );

      // ---------------------------------------------------------------------------------------------------
      group('when things a rating names are deleted', () {
        test('then deleting the service deletes its ratings', () async {
          final owner = await makeStudent(sessionBuilder);
          final customer = await makeStudent(sessionBuilder);
          final shop = await service(owner);
          await chat(customer, shop, owner);
          await rate(customer, shop, 4);
          final preview = await endpoints.admin.previewDeleteService(
            developer.calls,
            shop.id!,
          );
          final counted = {for (final c in preview.counts) c.what: c.rows};
          expect(counted['ratings'], 1);
          final done = await endpoints.admin.deleteService(
            developer.calls,
            shop.id!,
            shop.name,
          );
          expect(done.outcome.code, OutcomeCode.success);
          expect(
            await Rating.db.count(
              session,
              where: (t) => t.serviceId.equals(shop.id!),
            ),
            0,
          );
        });

        test('then deleting the post, the chat or the auction leaves the '
            'rating alone', () async {
          final requester = await makeStudent(sessionBuilder);
          final helper = await makeStudent(sessionBuilder);
          final done = await post(requester, helper);
          final fromPost = await settleRating(requester, done.id!, 4);
          final deletedPost = await endpoints.admin.deleteRequest(
            developer.calls,
            done.id!,
            done.title,
          );
          expect(deletedPost.outcome.code, OutcomeCode.success);

          final seller = await makeStudent(sessionBuilder);
          final buyer = await makeStudent(sessionBuilder);
          final won = await auction(seller, winner: buyer);
          final fromAuction = await rateAuctionSeller(buyer, won, seller, 5);
          final listing = (await Listing.db.findById(session, won.listingId))!;
          final deletedListing = await endpoints.admin.deleteListing(
            developer.calls,
            listing.id!,
            listing.title,
          );
          expect(deletedListing.outcome.code, OutcomeCode.success);

          // A chat is only ever deleted with what it is about or with a student; deleting this one by itself
          // shows that nothing ties the rating to it.
          final owner = await makeStudent(sessionBuilder);
          final customer = await makeStudent(sessionBuilder);
          final shop = await service(owner);
          final c = await chat(customer, shop, owner);
          final fromChat = (await rate(customer, shop, 3)).rating!;
          await session.db.transaction((tx) async {
            await Message.db.deleteWhere(
              session,
              where: (t) => t.conversationId.equals(c),
              transaction: tx,
            );
            await Notification.db.deleteWhere(
              session,
              where: (t) =>
                  t.subjectKind.equals(NotificationSubjectKind.conversation) &
                  t.subjectId.equals(c),
              transaction: tx,
            );
            await ConversationParticipant.db.deleteWhere(
              session,
              where: (t) => t.conversationId.equals(c),
              transaction: tx,
            );
            await Conversation.db.deleteWhere(
              session,
              where: (t) => t.id.equals(c),
              transaction: tx,
            );
          });

          for (final id in [
            fromPost.written!.rating.id!,
            fromAuction.rating!.id,
            fromChat.id,
          ]) {
            final row = await Rating.db.findById(session, id);
            expect(row, isNotNull);
            expect(row!.removedAt, isNull);
          }
          expect((await rereadStudent(helper)).ratingCount, 1);
          expect((await rereadStudent(seller)).ratingCount, 1);
          expect((await reread(shop)).ratingCount, 1);
        });
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
