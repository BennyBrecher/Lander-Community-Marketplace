// The translation between Serverpod's answers and the dashboards' own values
// (features/admin/data/serverpod_admin_api.dart): which outcome becomes which problem, and each shape. No server is
// needed: these are plain functions.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/serverpod_admin_api.dart';
import 'package:lcm/features/admin/presentation/dashboard_ratings.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm_client/lcm_client.dart' as api;

api.Outcome _outcome(api.OutcomeCode code, {String? reason, String? field}) =>
    api.Outcome(code: code, reason: reason, field: field);

/// A client that notes each call as it would leave for the server, and answers none.
class _Sent extends api.Client {
  _Sent() : super('http://api.test/');

  final List<String> calls = <String>[];

  @override
  Future<T> callServerEndpoint<T>(
    String endpoint,
    String method,
    Map<String, dynamic> args, {
    bool authenticated = true,
  }) async {
    calls.add('$method $args');
    throw StateError('no server here');
  }
}

void main() {
  final DateTime utcNoon = DateTime.utc(2026, 12, 2, 12);

  group('answers', () {
    test('success is no problem at all', () {
      expect(problemFromOutcome(_outcome(api.OutcomeCode.success)), isNull);
    });

    test('invalid_input keeps the sentence and names the entry at fault', () {
      final AdminProblem? p = problemFromOutcome(
        _outcome(
          api.OutcomeCode.invalid_input,
          reason: "Type the student's username exactly to delete them.",
          field: 'confirm',
        ),
      );
      expect(p!.kind, AdminProblemKind.invalid);
      expect(p.sentence, "Type the student's username exactly to delete them.");
      expect(p.field, 'confirm');
      expect(p.canRetry, isTrue);
    });

    test('forbidden shows the reason as it is, and cannot be retried', () {
      final AdminProblem? p = problemFromOutcome(
        _outcome(api.OutcomeCode.forbidden, reason: 'Nobody changes their own role.'),
      );
      expect(p!.kind, AdminProblemKind.notAllowed);
      expect(p.sentence, 'Nobody changes their own role.');
      expect(p.canRetry, isFalse);
      // With no reason, the app's own sentence for "not allowed" stands in.
      expect(problemFromOutcome(_outcome(api.OutcomeCode.forbidden))!.sentence, "You can't do that here.");
    });

    test('forbidden marked "sign_in" is the fresh-sign-in case: the page offers Sign in again', () {
      final AdminProblem? p = problemFromOutcome(
        _outcome(
          api.OutcomeCode.forbidden,
          reason: 'For safety, sign in again to do this: this action needs a password typed in the last few minutes.',
          field: freshSignInField,
        ),
      );
      expect(p!.kind, AdminProblemKind.signInAgain);
      expect(p.sentence, startsWith('For safety, sign in again'));
    });

    test("temporary_failure keeps the server's own sentence, which says more than \"try again\"", () {
      final AdminProblem? aws = problemFromOutcome(
        _outcome(api.OutcomeCode.temporary_failure, reason: 'AWS did not answer in time.'),
      );
      expect(aws!.kind, AdminProblemKind.failed);
      expect(aws.sentence, 'AWS did not answer in time.');
      expect(aws.canRetry, isTrue);
      // The status page's rate limit arrives this way, word for word.
      const String limit =
          'Too many wrong passphrases. Wait fifteen minutes, or start the database from the AWS console.';
      expect(problemFromOutcome(_outcome(api.OutcomeCode.temporary_failure, reason: limit))!.sentence, limit);
      // With no sentence at all, the app says what it knows.
      expect(
        problemFromOutcome(_outcome(api.OutcomeCode.temporary_failure))!.sentence,
        'LCM did not answer. Try again in a moment.',
      );
    });

    test('a request that threw becomes a problem by what went wrong on the way', () {
      expect(
        problemFromError(TimeoutException('slow')).sentence,
        "LCM can't reach its server from this network. Try again.",
      );
      // A filter's block page where LCM's reply should be cannot be read as one.
      expect(
        problemFromError(const FormatException('<html>')).sentence,
        startsWith('This network appears to block LCM.'),
      );
      expect(problemFromError(StateError('anything else')).kind, AdminProblemKind.failed);
    });
  });

  group('shapes', () {
    test('a rating for staff: who wrote it, what it is about, its report and its removal; the three views', () {
      final RatingRow service = ratingFromApi(
        api.AdminRatingRow(
          id: 9,
          collegeId: 1,
          collegeName: 'Lander College for Men',
          raterId: 12,
          raterUsername: 'sara_k',
          serviceId: 4,
          serviceName: 'Fade Street',
          stars: 2,
          body: 'Late.',
          basedOnKind: api.RatingBasisKind.service_chat,
          basedOnId: 30,
          createdAt: utcNoon,
          updatedAt: utcNoon,
          reportedAt: utcNoon,
          reportedByUsername: 'covy',
        ),
      );
      expect(service.id, '9');
      expect(service.collegeId, '1');
      expect(service.aboutService, isTrue);
      expect(service.serviceName, 'Fade Street');
      expect(service.raterUsername, 'sara_k');
      expect(service.state, RatingState.reported);
      expect(service.reportedByUsername, 'covy');
      expect(service.createdAt, utcNoon.toLocal());

      final RatingRow person = ratingFromApi(
        api.AdminRatingRow(
          id: 10,
          collegeId: 1,
          collegeName: 'Lander College for Men',
          ratedStudentId: 31,
          ratedUsername: 'covy',
          stars: 5,
          basedOnKind: api.RatingBasisKind.looking_for,
          basedOnId: 3,
          basedOnTitle: 'Ride to JFK',
          createdAt: utcNoon,
          updatedAt: utcNoon,
          removedAt: utcNoon,
          removedByUsername: 'staff_a',
          removedReason: 'Rude.',
        ),
      );
      expect(person.aboutService, isFalse);
      expect(person.ratedUsername, 'covy');
      expect(person.raterUsername, isNull, reason: 'its writer\'s account is gone');
      expect(person.state, RatingState.removed);
      expect(person.removedReason, 'Rude.');
      // What it was for: the post's title, and whether it was an auction.
      expect(person.basedOnTitle, 'Ride to JFK');
      expect(person.basis, RatingBasis.lookingFor);
      expect(service.basedOnTitle, isNull);
      final RatingRow sold = ratingFromApi(
        api.AdminRatingRow(
          id: 11,
          collegeId: 1,
          collegeName: 'Lander College for Men',
          ratedStudentId: 31,
          stars: 4,
          basedOnKind: api.RatingBasisKind.auction,
          basedOnId: 8,
          basedOnTitle: 'Desk lamp',
          createdAt: utcNoon,
          updatedAt: utcNoon,
        ),
      );
      expect(sold.basis, RatingBasis.auction);
      expect(sold.basedOnTitle, 'Desk lamp');
      // A plain sale is its own kind (it used to read as an auction).
      final RatingRow sale = ratingFromApi(
        api.AdminRatingRow(
          id: 12,
          collegeId: 1,
          collegeName: 'Lander College for Men',
          ratedStudentId: 31,
          stars: 5,
          basedOnKind: api.RatingBasisKind.sale,
          basedOnId: 40,
          basedOnTitle: 'Mini fridge',
          createdAt: utcNoon,
          updatedAt: utcNoon,
        ),
      );
      expect(sale.basis, RatingBasis.sale);
      expect(ratingForWords(sale), 'For the sale of “Mini fridge”');

      expect(ratingFilterToApi(RatingFilter.all), api.RatingFilter.all);
      expect(ratingFilterToApi(RatingFilter.reported), api.RatingFilter.reported);
      expect(ratingFilterToApi(RatingFilter.removed), api.RatingFilter.removed);
    });

    test('roles go both ways', () {
      for (final AccountRole role in AccountRole.values) {
        expect(roleFromApi(roleToApi(role)), role);
      }
      expect(roleFromApi(api.StudentRole.college_staff), AccountRole.collegeStaff);
    });

    test('access: ids become text, and a developer without the Keycloak role is recognised', () {
      final AdminAccess a = accessFromApi(
        api.AdminAccess(
          role: api.StudentRole.developer,
          tokenHasDeveloperRole: false,
          developer: false,
          staff: false,
          collegeId: 1,
          collegeName: 'Lander College for Men',
          viewingCollegeId: 7,
          viewingCollegeName: 'LCM Test Data College',
        ),
      );
      expect(a.role, AccountRole.developer);
      expect(a.developerWithoutToken, isTrue);
      expect(a.developer, isFalse);
      expect(a.collegeId, '1');
      expect(a.viewingCollegeId, '7');
      expect(a.viewingCollegeName, 'LCM Test Data College');
    });

    test('the AWS overview keeps each part, or the sentence saying why it could not be read', () {
      final CloudOverview o = overviewFromApi(
        api.CloudOverview(
          configured: true,
          region: 'us-east-1',
          stopAllowed: true,
          database: api.DatabasePower(
            instanceId: 'lcm-db',
            status: 'available',
            engineVersion: '18.3',
            allocatedGb: 20,
            freeStorageBytes: 1024,
            latestRestorableTime: utcNoon,
          ),
          emailError: 'AWS refused this reading.',
          machine: api.MachineHealth(statusCheckFailed: false, cpuPercent: 3.4),
          alarms: <api.CloudAlarm>[api.CloudAlarm(name: 'cpu', state: 'ALARM', reason: 'too high')],
          storage: api.PhotoStorage(bucket: 'photos', objects: 3, bytes: 2048, truncated: true),
          queues: <api.QueueFigures>[
            api.QueueFigures(
              key: 'notification',
              configured: true,
              waiting: 4,
              inFlight: 2,
              delayed: 1,
              oldestAgeSeconds: 95,
              deadLetterConfigured: true,
              deadLetterWaiting: 3,
            ),
            api.QueueFigures(
              key: 'image',
              configured: false,
              waiting: 0,
              inFlight: 0,
              delayed: 0,
              deadLetterConfigured: false,
            ),
          ],
          fetchedAt: utcNoon,
        ),
      );
      expect(o.configured, isTrue);
      expect(o.stopAllowed, isTrue);
      expect(o.database!.instanceId, 'lcm-db');
      expect(o.database!.isAvailable, isTrue);
      expect(o.database!.latestRestorableTime, utcNoon.toLocal());
      expect(o.email, isNull);
      expect(o.emailError, 'AWS refused this reading.');
      expect(o.machine!.cpuPercent, 3.4);
      expect(o.alarms!.single.state, 'ALARM');
      expect(o.storage!.truncated, isTrue);
      expect(o.fetchedAt.isUtc, isFalse, reason: "times are shown in the device's own zone");
      // The two job queues, in the server's order, each with its own figures.
      expect(<String>[for (final QueueFigures q in o.queues) q.key], <String>['notification', 'image']);
      final QueueFigures busy = o.queues.first;
      expect(busy.configured, isTrue);
      expect(<int>[busy.waiting, busy.inFlight, busy.delayed], <int>[4, 2, 1]);
      expect(busy.oldestAgeSeconds, 95);
      expect(busy.deadLetterConfigured, isTrue);
      expect(busy.deadLetterWaiting, 3);
      expect(busy.hasFailedJobs, isTrue);
      expect(busy.problem, isNull);
      expect(o.queues.last.configured, isFalse);
      expect(o.queues.last.deadLetterWaiting, isNull);
      expect(o.queues.last.hasFailedJobs, isFalse);
    });

    test("a queue AWS would not read keeps the server's sentence", () {
      final QueueFigures q = queueFromApi(
        api.QueueFigures(
          key: 'image',
          configured: true,
          waiting: 0,
          inFlight: 0,
          delayed: 0,
          deadLetterConfigured: true,
          problem: 'AWS refused this reading.',
        ),
      );
      expect(q.problem, 'AWS refused this reading.');
      expect(q.oldestAgeSeconds, isNull);
      expect(q.deadLetterWaiting, isNull);
    });

    test('a server with no AWS settings is "not configured", with every part empty', () {
      final CloudOverview o = overviewFromApi(
        api.CloudOverview(
          configured: false,
          stopAllowed: false,
          queues: <api.QueueFigures>[],
          fetchedAt: utcNoon,
        ),
      );
      expect(o.queues, isEmpty);
      expect(o.configured, isFalse);
      expect(o.stopAllowed, isFalse, reason: 'with no start passphrase set, the server refuses Stop');
      expect(o.database, isNull);
      expect(o.alarms, isNull);
    });

    test('email: a domain is told from one address', () {
      final EmailStatus e = emailFromApi(
        api.EmailServiceStatus(
          productionAccess: false,
          sendingEnabled: true,
          max24HourSend: 200,
          sentLast24Hours: 14,
          maxSendRate: 1,
          bounceRate: 0.02,
          identities: <api.EmailIdentityRow>[
            api.EmailIdentityRow(name: 'lcmarketplace.com', kind: 'domain', verified: true),
            api.EmailIdentityRow(name: 'someone@school.test', kind: 'email', verified: false),
          ],
        ),
      );
      expect(e.productionAccess, isFalse);
      expect(e.identities.first.isDomain, isTrue);
      expect(e.identities.last.isDomain, isFalse);
      expect(e.complaintRate, isNull);
    });

    test('a student row and a listing row', () {
      final StudentRow s = studentFromApi(
        api.AdminStudentRow(
          id: 42,
          username: 'seller01',
          email: 'seller01@seed.lcm.invalid',
          collegeId: 7,
          collegeName: 'LCM Test Data College',
          role: api.StudentRole.student,
          onboarded: true,
          closed: false,
          seed: true,
          listings: 3,
          createdAt: utcNoon,
        ),
      );
      expect(s.id, '42');
      expect(s.seed, isTrue);
      expect(s.collegeId, '7');

      final ListingRow l = listingFromApi(
        api.AdminListingRow(
          id: 9,
          title: 'Desk lamp',
          collegeId: 1,
          collegeName: 'Lander College for Men',
          sellerId: 42,
          sellerUsername: 'covy',
          status: api.ListingStatus.unbrowsable,
          saleFormat: api.SaleFormat.fixed,
          priceCents: 1500,
          conversations: 2,
          unlistedAt: utcNoon,
          createdAt: utcNoon,
        ),
      );
      expect(l.id, '9');
      expect(l.listed, isFalse);
      expect(l.sale, AdminSaleKind.priced);
      expect(l.priceCents, 1500);
      expect(l.unlistedAt, utcNoon.toLocal());
    });

    test("a college's figures keep each day as the date the server counted, not shifted by the time zone", () {
      final CollegeSummary s = summaryFromApi(
        api.CollegeSummary(
          collegeId: 1,
          collegeName: 'Lander College for Men',
          students: 12,
          onboarded: 11,
          closedAccounts: 1,
          listingsAvailable: 9,
          listingsUnlisted: 2,
          auctionsOpen: 0,
          conversations: 4,
          messages: 31,
          servicesPending: 1,
          servicesAvailable: 0,
          requestsOpen: 0,
          daily: <api.DailyCount>[
            api.DailyCount(day: DateTime.utc(2026, 11, 19), signUps: 2, listings: 1, messages: 5),
          ],
        ),
      );
      expect(s.collegeId, '1');
      expect(s.daily.single.day, DateTime(2026, 11, 19));
      expect(s.daily.single.messages, 5);
    });

    test('a purge report, a sign-in, the demo college and a log line', () {
      final PurgeReport r = purgeFromApi(
        api.PurgeReport(
          outcome: _outcome(api.OutcomeCode.success),
          counts: <api.PurgeCount>[api.PurgeCount(what: 'listings', rows: 3)],
          preview: false,
          loginRemoved: false,
          note: 'Their LCM records are gone, but the sign-in was not removed.',
        ),
      );
      expect(r.counts, const <PurgeCount>[PurgeCount('listings', 3)]);
      expect(r.preview, isFalse);
      expect(r.loginRemoved, isFalse);
      expect(r.note, contains('sign-in was not removed'));

      final LoginRow login = loginFromApi(
        api.LoginRow(keycloakUserId: 'b0c1', username: 'new.signup', emailVerified: false, hasProfile: false),
      );
      expect(login.id, 'b0c1');
      expect(login.email, isNull);
      expect(login.hasProfile, isFalse);

      final DemoCollegeStatus demo = demoFromApi(
        api.DemoStatus(sellers: 0, listings: 0, seedListings: 2400, seedVersion: 'seed-3', viewing: false),
      );
      expect(demo.collegeId, isNull);
      expect(demo.seedListings, 2400);

      final AuditEntry line = auditFromApi(
        api.AuditEntry(
          id: 5,
          at: utcNoon,
          actorName: 'covy',
          action: 'listing.unlist',
          targetId: 9,
          detail: 'Unlisted "Desk lamp".',
        ),
      );
      expect(line.id, '5');
      expect(line.targetId, '9');
      expect(line.at, utcNoon.toLocal());
    });
  });

  group('shapes of the marketplace pages', () {
    test('a service row and a Looking For row: states become the app\'s, ids text, times local', () {
      final ServiceRow s = serviceFromApi(
        api.AdminServiceRow(
          id: 7,
          name: 'Dorm Room Haircuts',
          collegeId: 1,
          collegeName: 'Lander College',
          ownerId: 31,
          ownerUsername: 'covy',
          categoryName: 'Barber & grooming',
          status: api.ServiceStatus.rejected,
          conversations: 2,
          reviewNote: 'The price or hours are missing.',
          createdAt: utcNoon,
        ),
      );
      expect(s.id, '7');
      expect(s.ownerId, '31');
      expect(s.state, ServiceState.rejected);
      expect(s.reviewNote, 'The price or hours are missing.');
      expect(s.unlistedAt, isNull);
      expect(s.createdAt, utcNoon.toLocal());
      for (final ServiceState state in ServiceState.values) {
        expect(serviceStateFromApi(serviceStateToApi(state)), state);
      }

      final RequestRow r = requestFromApi(
        api.AdminRequestRow(
          id: 9,
          title: 'Ride to JFK',
          collegeId: 1,
          collegeName: 'Lander College',
          requesterId: 31,
          requesterUsername: 'covy',
          categoryName: 'Rides',
          status: api.LookingForStatus.expired,
          claims: 1,
          conversations: 0,
          expiresAt: utcNoon,
          createdAt: utcNoon,
        ),
      );
      expect(r.id, '9');
      expect(r.state, RequestState.expired);
      expect(r.budgetCents, isNull);
      expect(r.expiresAt, utcNoon.toLocal());
      for (final RequestState state in RequestState.values) {
        expect(requestStateFromApi(requestStateToApi(state)), state);
      }
    });

    test('a waiting service keeps its price, hours, area and contact note', () {
      final ReviewService s = reviewFromApi(
        api.ReviewServiceRow(
          id: 4,
          name: 'Weekend Bike Repair',
          description: 'Flat tyres fixed.',
          ownerUsername: 'covy',
          collegeId: 1,
          collegeName: 'Lander College',
          categoryName: 'Other service',
          createdAt: utcNoon,
          priceNote: r'$10 a flat',
          hours: 'Sundays',
        ),
      );
      expect(s.priceNote, r'$10 a flat');
      expect(s.hours, 'Sundays');
      expect(s.area, isNull);
      expect(s.contactNote, isNull);
    });

    test('a category row and a rule row', () {
      final CategoryRow c = categoryFromApi(
        api.AdminCategoryRow(
          id: 12,
          parentId: 3,
          kind: api.CategoryKind.item,
          slug: 'meals',
          name: 'Meals',
          sortOrder: 902,
          freeOnly: true,
          retired: true,
          retiredAt: utcNoon,
          uses: 4,
          protected: false,
        ),
      );
      expect(c.id, '12');
      expect(c.parentId, '3');
      expect(c.isTopLevel, isFalse);
      expect(c.board, CategoryBoardKind.item);
      expect(c.freeOnly, isTrue);
      expect(c.retiredAt, utcNoon.toLocal());
      for (final CategoryBoardKind board in CategoryBoardKind.values) {
        expect(boardFromApi(boardToApi(board)), board);
      }

      final RuleRow r = ruleFromApi(
        api.SettingRow(
          key: 'interest.half_life_days',
          group: 'Interest scoring',
          label: 'How fast interest fades',
          help: 'After this many days...',
          kind: api.SettingKind.days,
          unit: 'days',
          value: '45',
          defaultValue: '30',
          min: 1,
          max: 365,
          changed: true,
          updatedByUsername: 'covy',
          updatedAt: utcNoon,
        ),
      );
      expect(r.kind, RuleKind.days);
      expect(r.value, '45');
      expect(r.changed, isTrue);
      expect(r.updatedAt, utcNoon.toLocal());
    });

    test('all-time activity keeps each day, and the day counting started, as the date the server counted', () {
      // 03:00 UTC on the 2nd is still the 1st in New York; the days must stay the 1st and the 2nd all the same.
      final LifetimeActivity a = lifetimeFromApi(
        api.LifetimeActivity(
          collegeId: 1,
          collegeName: 'Lander College',
          countingSince: DateTime.utc(2026, 12, 1, 3),
          days: <api.DailyCount>[
            api.DailyCount(day: DateTime.utc(2026, 12, 1), signUps: 1, listings: 2, messages: 3),
            api.DailyCount(day: DateTime.utc(2026, 12, 2), signUps: 0, listings: 1, messages: 0),
          ],
          signUps: 1,
          listings: 3,
          messages: 3,
        ),
      );
      expect(a.collegeId, '1');
      expect(a.countingSince, DateTime(2026, 12));
      expect(a.days.map((DailyCount d) => d.day), <DateTime>[DateTime(2026, 12), DateTime(2026, 12, 2)]);
      expect((a.signUps, a.listings, a.messages), (1, 3, 3));
      // Every real college together has no id and no name; nothing counted yet has no start.
      final LifetimeActivity all = lifetimeFromApi(
        api.LifetimeActivity(days: <api.DailyCount>[], signUps: 0, listings: 0, messages: 0),
      );
      expect(all.collegeId, isNull);
      expect(all.countingSince, isNull);
    });
  });

  group('the calls that carry a reason (A5)', () {
    test('each of the six hands the server the reason beside what it always sent; a cancel says the seller reads it',
        () async {
      final _Sent sent = _Sent();
      final ServerpodAdminApi admin = ServerpodAdminApi(sent);
      await admin.setListingListed('1', listed: false, reason: 'Not yours.');
      await admin.deleteListing('2', 'Desk lamp', reason: 'Not yours.');
      await admin.setServiceListed('3', listed: false, reason: 'Not yours.');
      await admin.deleteService('4', 'Haircuts', reason: 'Not yours.');
      await admin.closeRequest('5', reason: 'Not yours.');
      await admin.deleteRequest('6', 'Calc tutor', reason: 'Not yours.');
      await admin.cancelAuction('7', 'The seller asked.', sellerReadsReason: true);
      await admin.setListingListed('8', listed: true);
      expect(sent.calls, <String>[
        'setListingListed {listingId: 1, listed: false, reason: Not yours.}',
        'deleteListing {listingId: 2, confirm: Desk lamp, reason: Not yours.}',
        'setServiceListed {serviceId: 3, listed: false, reason: Not yours.}',
        'deleteService {serviceId: 4, confirm: Haircuts, reason: Not yours.}',
        'closeRequest {requestId: 5, reason: Not yours.}',
        'deleteRequest {requestId: 6, confirm: Calc tutor, reason: Not yours.}',
        'cancelAuction {listingId: 7, reason: The seller asked., sellerReadsReason: true}',
        'setListingListed {listingId: 8, listed: true, reason: null}',
      ]);
    });
  });

  group('the calls', () {
    // Never contacted: every call below is answered before a request would be made.
    final ServerpodAdminApi admin = ServerpodAdminApi(api.Client('http://api.test/'));

    test(
      'an id that is not one of Serverpod\'s numbers is answered "no such record" without asking the server',
      () async {
        expect(await admin.setStudentRole('s1', AccountRole.developer), noSuchRecord);
        expect(await admin.setStudentClosed('owner-b01', closed: true), noSuchRecord);
        expect(await admin.setListingListed('item-1', listed: false), noSuchRecord);
        expect(await admin.decideService('svc-1', approve: true), noSuchRecord);
        expect((await admin.previewDeleteStudent('me')).problemOrNull, noSuchRecord);
        expect((await admin.deleteListing('item-1', 'Desk lamp')).problemOrNull, noSuchRecord);
        expect((await admin.setViewingCollege('demo')).problemOrNull, noSuchRecord);
        expect(await admin.setServiceListed('svc-1', listed: false), noSuchRecord);
        expect((await admin.deleteService('svc-1', 'Haircuts')).problemOrNull, noSuchRecord);
        expect(await admin.closeRequest('req-1'), noSuchRecord);
        expect((await admin.previewDeleteRequest('req-1')).problemOrNull, noSuchRecord);
        expect((await admin.updateCategory('meals', name: 'Meals', freeOnly: true)).problemOrNull, noSuchRecord);
        expect((await admin.setCategoryRetired('meals', retired: true)).problemOrNull, noSuchRecord);
        expect(
          (await admin.addCategory(board: CategoryBoardKind.item, name: 'Snacks', parentId: 'food')).problemOrNull,
          noSuchRecord,
        );
        expect(
          (await admin.reorderCategories(
            board: CategoryBoardKind.request,
            orderedIds: <String>['2', 'rides'],
          )).problemOrNull,
          noSuchRecord,
        );
        expect((await admin.updateMajor('biology', name: 'Biology')).problemOrNull, noSuchRecord);
        expect((await admin.setMajorRetired('biology', retired: true)).problemOrNull, noSuchRecord);
        expect((await admin.reorderMajors(<String>['1', 'biology'])).problemOrNull, noSuchRecord);
        expect((await admin.mergeMajor('1', intoId: 'biology')).problemOrNull, noSuchRecord);
      },
    );
  });
}
