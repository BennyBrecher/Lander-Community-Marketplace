// The dashboards' record tools: who may call them (the two developer keys, the fresh sign-in), and what each
// one changes. The delete tests fill EVERY table that points at a student, then check that one student goes
// completely and the others are untouched.
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/admin/admin_service.dart';
import 'package:lcm_server/src/admin/keycloak_admin.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:lcm_server/src/shared/rule_failure.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given students, a college staff member and a developer',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent developer;
      late TestStudent staff;
      late TestStudent student;
      var now = DateTime.now().toUtc();

      setUpAll(() async {
        session = sessionBuilder.build();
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
        student = await makeStudent(sessionBuilder);
      });
      setUp(() {
        resetRateLimits();
        now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        KeycloakAdmin.instance = null;
      });
      tearDownAll(() {
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
      });

      Future<AdminAudit?> lastLine(String action) => AdminAudit.db.findFirstRow(
        session,
        where: (t) => t.action.equals(action),
        orderBy: (t) => t.id.desc(),
      );

      // ---------------------------------------------------------------------------------------------------
      group('when each kind of person asks what they may open', () {
        test('then a student is told they are a student', () async {
          final access = (await endpoints.admin.getAccess(
            student.calls,
          )).access!;
          expect(access.role, StudentRole.student);
          expect(access.staff, isFalse);
          expect(access.developer, isFalse);
        });

        test('then college staff may open the staff tools only', () async {
          final access = (await endpoints.admin.getAccess(staff.calls)).access!;
          expect(access.staff, isTrue);
          expect(access.developer, isFalse);
        });

        test('then a developer with both keys may open everything', () async {
          final access = (await endpoints.admin.getAccess(
            developer.calls,
          )).access!;
          expect(access.tokenHasDeveloperRole, isTrue);
          expect(access.developer, isTrue);
          expect(access.staff, isTrue);
        });

        test('then a developer row WITHOUT the Keycloak role is not a '
            'developer, and is told which key is missing', () async {
          final oneKey = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder),
            StudentRole.developer,
            withToken: false,
          );
          final access = (await endpoints.admin.getAccess(
            oneKey.calls,
          )).access!;
          expect(access.role, StudentRole.developer);
          expect(access.tokenHasDeveloperRole, isFalse);
          expect(access.developer, isFalse);

          final refused = await endpoints.admin.findStudents(oneKey.calls);
          expect(refused.outcome.code, OutcomeCode.forbidden);
          expect(refused.outcome.reason, contains(developerRealmRole));
          expect(refused.students, isEmpty);
        });

        test('then the Keycloak role WITHOUT the developer row opens '
            'nothing either', () async {
          final other = await makeStudent(sessionBuilder);
          final tokenOnly = signedInAs(
            sessionBuilder,
            other.row.keycloakUserId.uuid,
            roles: const {developerRealmRole},
          );
          expect(
            (await endpoints.admin.getAccess(tokenOnly)).access!.developer,
            isFalse,
          );
          expect(
            (await endpoints.admin.listColleges(tokenOnly)).outcome.code,
            OutcomeCode.forbidden,
          );
        });

        test('then every developer call refuses a student and college '
            'staff alike', () async {
          for (final who in [student, staff]) {
            final answers = <Outcome>[
              (await endpoints.admin.listColleges(who.calls)).outcome,
              (await endpoints.admin.addCollege(who.calls, 'X College', 'xc', [
                'x.edu',
              ])).outcome,
              (await endpoints.admin.findStudents(who.calls)).outcome,
              (await endpoints.admin.setStudentRole(
                who.calls,
                student.id,
                StudentRole.developer,
              )).outcome,
              (await endpoints.admin.setStudentClosed(
                who.calls,
                student.id,
                true,
              )).outcome,
              (await endpoints.admin.previewDeleteStudent(
                who.calls,
                student.id,
              )).outcome,
              (await endpoints.admin.deleteStudent(
                who.calls,
                student.id,
                student.row.username,
              )).outcome,
              (await endpoints.admin.findListings(who.calls)).outcome,
              (await endpoints.admin.setListingListed(
                who.calls,
                1,
                false,
                reason: 'Not allowed here.',
              )).outcome,
              (await endpoints.admin.previewDeleteListing(
                who.calls,
                1,
              )).outcome,
              (await endpoints.admin.deleteListing(
                who.calls,
                1,
                'x',
                reason: 'Not allowed here.',
              )).outcome,
              (await endpoints.admin.listLogins(who.calls)).outcome,
              (await endpoints.admin.deleteLogin(
                who.calls,
                newUserId(),
              )).outcome,
              (await endpoints.admin.resendVerification(
                who.calls,
                newUserId(),
              )).outcome,
              (await endpoints.admin.getDemoStatus(who.calls)).outcome,
              (await endpoints.admin.populateDemo(who.calls)).outcome,
              (await endpoints.admin.clearDemo(
                who.calls,
                'clear test data',
              )).outcome,
              (await endpoints.admin.setViewingCollege(
                who.calls,
                null,
              )).outcome,
              (await endpoints.admin.listAuditLog(who.calls)).outcome,
            ];
            expect(
              answers.map((o) => o.code).toSet(),
              {OutcomeCode.forbidden},
              reason: who.row.role.name,
            );
          }
          // And the student they aimed at is still exactly as they were.
          final untouched = await Student.db.findById(session, student.id);
          expect(untouched!.role, StudentRole.student);
          expect(untouched.deletedAt, isNull);
        });

        test('then a student cannot make themselves a developer through '
            'their own profile call', () async {
          await endpoints.account.updateMyProfile(
            student.calls,
            major: 'Mathematics',
            removeAvatar: false,
          );
          final row = await Student.db.findById(session, student.id);
          expect(row!.role, StudentRole.student);
          expect(row.major, 'Mathematics');
        });
      });

      // ---------------------------------------------------------------------------------------------------
      group('when a developer manages colleges', () {
        test('then a new college with its school email ending is added and '
            'logged', () async {
          final short = 'c${DateTime.now().microsecondsSinceEpoch}';
          final domain = '$short.edu';
          final result = await endpoints.admin.addCollege(
            developer.calls,
            '  Example University  ',
            short,
            ['Mail.$domain'],
          );
          expect(result.outcome.code, OutcomeCode.success);
          final row = result.colleges.firstWhere((c) => c.shortName == short);
          expect(row.name, 'Example University');
          expect(row.emailDomains, ['mail.$domain']);
          expect(row.isDemo, isFalse);
          expect((await lastLine('college.add'))!.targetId, row.id);

          // The same school cannot be given to a second college, whichever way its address is spelled.
          final clash = await endpoints.admin.addCollege(
            developer.calls,
            'Another Name',
            '${short}b',
            ['students.$domain'],
          );
          expect(clash.outcome.code, OutcomeCode.invalid_input);
          expect(clash.outcome.field, 'emailDomains');
        });

        test('then bad entries are refused with the field at fault', () async {
          Future<Outcome> add(
            String name,
            String short,
            List<String> domains,
          ) async => (await endpoints.admin.addCollege(
            developer.calls,
            name,
            short,
            domains,
          )).outcome;
          expect((await add('X', 'okname', ['ok.edu'])).field, 'name');
          expect(
            (await add('Fine Name', 'Bad Short!', ['ok.edu'])).field,
            'shortName',
          );
          expect(
            (await add('Fine Name', 'okname', ['gmail.com'])).field,
            'emailDomains',
          );
          expect((await add('Fine Name', 'okname', [])).field, 'emailDomains');
          expect(
            (await add('Fine Name', 'lander', ['fresh.edu'])).field,
            'shortName',
          );
          expect(
            (await add('Fine Name', 'okname', ['touro.edu'])).field,
            'emailDomains',
          );
        });
      });

      // ---------------------------------------------------------------------------------------------------
      group('when staff and developers read figures', () {
        test('then staff get their own college whatever they ask for, and '
            'a developer may name another', () async {
          final sample = await otherCollege(session);
          await makeStudent(sessionBuilder, collegeId: sample.id);
          final home = await lander(session);

          final asStaff = await endpoints.admin.getCollegeSummary(
            staff.calls,
            collegeId: sample.id,
          );
          expect(asStaff.outcome.code, OutcomeCode.success);
          expect(asStaff.summary!.collegeId, home.id);

          final asDeveloper = await endpoints.admin.getCollegeSummary(
            developer.calls,
            collegeId: sample.id,
          );
          expect(asDeveloper.summary!.collegeId, sample.id);
          expect(asDeveloper.summary!.students, greaterThan(0));
          expect(asDeveloper.summary!.daily, hasLength(14));
          expect(asDeveloper.summary!.daily.last.signUps, greaterThan(0));

          expect(
            (await endpoints.admin.getCollegeSummary(
              student.calls,
            )).outcome.code,
            OutcomeCode.forbidden,
          );
        });
      });

      // ---------------------------------------------------------------------------------------------------
      group('when a developer manages students', () {
        test('then a search finds a student by part of their username or '
            'email, and "%" is searched for as text', () async {
          final target = await makeStudent(sessionBuilder);
          final found = await endpoints.admin.findStudents(
            developer.calls,
            query: target.row.username.substring(3).toUpperCase(),
          );
          expect(found.students.map((s) => s.id), contains(target.id));
          expect(found.students.first.collegeName, isNotEmpty);

          final none = await endpoints.admin.findStudents(
            developer.calls,
            query: '%',
          );
          expect(none.students, isEmpty);
        });

        test('then a role change needs a fresh sign-in, is logged, and '
            'nobody changes their own role', () async {
          final target = await makeStudent(sessionBuilder);

          AdminGate.signInTimeForTests = (_) =>
              now.subtract(const Duration(minutes: 40));
          final stale = await endpoints.admin.setStudentRole(
            developer.calls,
            target.id,
            StudentRole.developer,
          );
          expect(stale.outcome.field, AdminGate.freshSignInField);
          AdminGate.signInTimeForTests = (_) => now;

          final ok = await endpoints.admin.setStudentRole(
            developer.calls,
            target.id,
            StudentRole.developer,
          );
          expect(ok.outcome.code, OutcomeCode.success);
          expect(
            (await Student.db.findById(session, target.id))!.role,
            StudentRole.developer,
          );
          expect((await lastLine('student.role'))!.targetId, target.id);
          // Put back, so the rest of the file has its usual developers.
          await endpoints.admin.setStudentRole(
            developer.calls,
            target.id,
            StudentRole.student,
          );

          final own = await endpoints.admin.setStudentRole(
            developer.calls,
            developer.id,
            StudentRole.student,
          );
          expect(own.outcome.code, OutcomeCode.forbidden);
          expect(
            (await Student.db.findById(session, developer.id))!.role,
            StudentRole.developer,
          );
        });

        test('then a developer who was demoted a moment ago can no longer '
            'change anyone, even holding an old answer from the gate', () async {
          final former = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder),
            StudentRole.developer,
          );
          final target = await makeStudent(sessionBuilder);
          // The gate let them through, and then another developer demoted them.
          final seenByGate = former.row;
          await endpoints.admin.setStudentRole(
            developer.calls,
            former.id,
            StudentRole.student,
          );
          await expectLater(
            const AdminService().setRole(
              session,
              actor: seenByGate,
              studentId: target.id,
              role: StudentRole.developer,
            ),
            throwsA(isA<RuleFailure>()),
          );
          expect(
            (await Student.db.findById(session, target.id))!.role,
            StudentRole.student,
          );
        });

        test('then closing an account locks the student out and removes '
            'nothing; reopening lets them back in', () async {
          final target = await makeStudent(sessionBuilder);
          await endpoints.listings.createListing(
            target.calls,
            fixedDraft(title: 'Kept while closed'),
            requestId(),
          );

          final closed = await endpoints.admin.setStudentClosed(
            developer.calls,
            target.id,
            true,
          );
          expect(closed.outcome.code, OutcomeCode.success);
          final refused = await endpoints.account.getMe(target.calls);
          expect(refused.outcome.code, OutcomeCode.forbidden);
          expect(
            await Listing.db.count(
              session,
              where: (t) => t.sellerId.equals(target.id),
            ),
            1,
          );
          final listed = await endpoints.admin.findStudents(
            developer.calls,
            query: target.row.username,
          );
          expect(listed.students.single.closed, isTrue);
          expect(listed.students.single.listings, 1);

          await endpoints.admin.setStudentClosed(
            developer.calls,
            target.id,
            false,
          );
          expect(
            (await endpoints.account.getMe(target.calls)).outcome.code,
            OutcomeCode.success,
          );
        });
      });

      // ---------------------------------------------------------------------------------------------------
      group('when a developer deletes a student who has a row in every '
          'table', () {
        late TestStudent a; // the one who goes
        late TestStudent b; // dealt with A
        late TestStudent c; // never dealt with A
        late int aFixed;
        late int aAuctionListing;
        late int cListing;
        late int bcConversation;
        late Service cService;
        late LookingForPost cPost;
        late int aRatedCService;
        late int bRatedC;

        /// How many rows of each table still name [id].
        Future<Map<String, int>> rowsNaming(int id) async {
          final listings = {
            for (final l in await Listing.db.find(
              session,
              where: (t) => t.sellerId.equals(id),
            ))
              l.id!,
          };
          return {
            'student': await Student.db.count(
              session,
              where: (t) => t.id.equals(id),
            ),
            'listing': listings.length,
            'auction leader/winner': await Auction.db.count(
              session,
              where: (t) => t.leaderId.equals(id) | t.winnerId.equals(id),
            ),
            'bid': await Bid.db.count(
              session,
              where: (t) => t.bidderId.equals(id),
            ),
            'auction_follow': await AuctionFollow.db.count(
              session,
              where: (t) => t.studentId.equals(id),
            ),
            'bid_request': await BidRequest.db.count(
              session,
              where: (t) => t.studentId.equals(id),
            ),
            'auction_bid_grant': await AuctionBidGrant.db.count(
              session,
              where: (t) => t.studentId.equals(id),
            ),
            'agent_audit': await AgentAudit.db.count(
              session,
              where: (t) => t.studentId.equals(id),
            ),
            'agent_connection': await AgentConnection.db.count(
              session,
              where: (t) => t.studentId.equals(id),
            ),
            'conversation_participant': await ConversationParticipant.db.count(
              session,
              where: (t) => t.studentId.equals(id),
            ),
            'message': await Message.db.count(
              session,
              where: (t) => t.senderId.equals(id),
            ),
            'notification': await Notification.db.count(
              session,
              where: (t) => t.recipientId.equals(id) | t.actorId.equals(id),
            ),
            'listing_view': await ListingView.db.count(
              session,
              where: (t) => t.studentId.equals(id),
            ),
            'service_view': await ServiceView.db.count(
              session,
              where: (t) => t.studentId.equals(id),
            ),
            'bookmark': await Bookmark.db.count(
              session,
              where: (t) => t.studentId.equals(id),
            ),
            'service': await Service.db.count(
              session,
              where: (t) => t.ownerId.equals(id) | t.reviewedBy.equals(id),
            ),
            'looking_for_post': await LookingForPost.db.count(
              session,
              where: (t) =>
                  t.requesterId.equals(id) | t.settledClaimantId.equals(id),
            ),
            'bounty_claim': await BountyClaim.db.count(
              session,
              where: (t) => t.claimantId.equals(id),
            ),
            'photo': await Photo.db.count(
              session,
              where: (t) => t.ownerId.equals(id),
            ),
            'user_category_interest': await UserCategoryInterest.db.count(
              session,
              where: (t) => t.studentId.equals(id),
            ),
            'idempotency_record': await IdempotencyRecord.db.count(
              session,
              where: (t) => t.studentId.equals(id),
            ),
            'notification_setting': await NotificationSetting.db.count(
              session,
              where: (t) => t.studentId.equals(id),
            ),
            'push_subscription': await PushSubscription.db.count(
              session,
              where: (t) => t.studentId.equals(id),
            ),
            'rating': await Rating.db.count(
              session,
              where: (t) =>
                  t.raterId.equals(id) |
                  t.ratedStudentId.equals(id) |
                  t.reportedBy.equals(id) |
                  t.removedBy.equals(id),
            ),
          };
        }

        setUp(() async {
          a = await makeStudent(sessionBuilder);
          b = await makeStudent(sessionBuilder);
          c = await makeStudent(sessionBuilder);
          final college = await lander(session);
          final tomorrow = DateTime.now().toUtc().add(const Duration(days: 1));
          final serviceCategory = (await Category.db.findFirstRow(
            session,
            where: (t) => t.kind.equals(CategoryKind.service),
          ))!;
          final requestCategory = (await Category.db.findFirstRow(
            session,
            where: (t) => t.kind.equals(CategoryKind.request),
          ))!;

          // Listings: A has a fixed-price one and an auction; C has one of their own.
          aFixed = (await endpoints.listings.createListing(
            a.calls,
            fixedDraft(title: 'A\'s lamp'),
            requestId(),
          )).listingId!;
          aAuctionListing = (await endpoints.listings.createListing(
            a.calls,
            auctionDraft(title: 'A\'s auction'),
            requestId(),
          )).listingId!;
          cListing = (await endpoints.listings.createListing(
            c.calls,
            fixedDraft(title: 'C\'s chair'),
            requestId(),
          )).listingId!;

          // B bids on A's auction, follows it, and has an agent that was allowed to bid there.
          final auction = (await Auction.db.findFirstRow(
            session,
            where: (t) => t.listingId.equals(aAuctionListing),
          ))!;
          final bid = await Bid.db.insertRow(
            session,
            Bid(
              auctionId: auction.id!,
              bidderId: b.id,
              amountCents: 1000,
              seq: 1,
            ),
          );
          await Auction.db.updateRow(
            session,
            auction.copyWith(
              currentBidCents: 1000,
              leaderId: b.id,
              lastBidSeq: 1,
              status: AuctionStatus.closed,
              closedAt: now,
              winnerId: b.id,
            ),
          );
          await AuctionFollow.db.insertRow(
            session,
            AuctionFollow(
              auctionId: auction.id!,
              studentId: b.id,
              source: AuctionFollowSource.bid,
            ),
          );
          final bAgent = await AgentConnection.db.insertRow(
            session,
            AgentConnection(
              studentId: b.id,
              agentClientId: 'client-b',
              agentName: 'B\'s agent',
              scopes: const ['bids:request'],
            ),
          );
          await AuctionBidGrant.db.insertRow(
            session,
            AuctionBidGrant(
              studentId: b.id,
              agentConnectionId: bAgent.id!,
              auctionId: auction.id!,
              maxAmountCents: 5000,
              expiresAt: tomorrow,
            ),
          );
          await BidRequest.db.insertRow(
            session,
            BidRequest(
              studentId: b.id,
              agentConnectionId: bAgent.id!,
              auctionId: auction.id!,
              amountCents: 1000,
              status: BidRequestStatus.accepted,
              expiresAt: tomorrow,
              decidedAt: DateTime.now().toUtc(),
              bidId: bid.id,
            ),
          );

          // A's own agent and its audit line.
          final aAgent = await AgentConnection.db.insertRow(
            session,
            AgentConnection(
              studentId: a.id,
              agentClientId: 'client-a',
              agentName: 'A\'s agent',
              scopes: const ['listings:read'],
            ),
          );
          await AgentAudit.db.insertRow(
            session,
            AgentAudit(
              studentId: a.id,
              agentConnectionId: aAgent.id!,
              tool: 'search_listings',
              outcome: 'success',
            ),
          );

          // Chats: B and A talk about A's lamp; B and C talk about C's chair.
          final ab = (await endpoints.chat.startConversation(
            b.calls,
            ConversationContextKind.listing,
            aFixed,
            'Is the lamp still there?',
            requestId(),
          )).conversationId!;
          final reply = await endpoints.chat.sendMessage(
            a.calls,
            ab,
            'Yes, come by.',
            requestId(),
          );
          expect(reply.outcome.code, OutcomeCode.success);
          bcConversation = (await endpoints.chat.startConversation(
            b.calls,
            ConversationContextKind.listing,
            cListing,
            'Is the chair still there?',
            requestId(),
          )).conversationId!;

          // Views (each also adds interest points) and bookmarks, in both directions.
          await endpoints.listings.getListing(b.calls, aFixed);
          await endpoints.listings.getListing(a.calls, cListing);
          await Bookmark.db.insert(session, [
            Bookmark(
              studentId: b.id,
              targetKind: BookmarkTargetKind.listing,
              targetId: aFixed,
            ),
            Bookmark(
              studentId: a.id,
              targetKind: BookmarkTargetKind.listing,
              targetId: cListing,
            ),
          ]);

          // Services: A owns one (B bookmarked it); C owns one that A reviewed.
          final aService = await Service.db.insertRow(
            session,
            Service(
              collegeId: college.id!,
              ownerId: a.id,
              categoryId: serviceCategory.id!,
              name: 'A\'s tutoring',
              description: 'Calculus help.',
            ),
          );
          await Bookmark.db.insertRow(
            session,
            Bookmark(
              studentId: b.id,
              targetKind: BookmarkTargetKind.service,
              targetId: aService.id!,
            ),
          );
          cService = await Service.db.insertRow(
            session,
            Service(
              collegeId: college.id!,
              ownerId: c.id,
              categoryId: serviceCategory.id!,
              name: 'C\'s haircuts',
              description: 'Dorm haircuts.',
              status: ServiceStatus.available,
              reviewedBy: a.id,
              reviewedAt: DateTime.now().toUtc(),
            ),
          );

          // Service views: B opened A's service; A opened C's.
          await ServiceView.db.insert(session, [
            ServiceView(
              studentId: b.id,
              serviceId: aService.id!,
              viewedOn: DateTime.utc(2026, 12, 1),
            ),
            ServiceView(
              studentId: a.id,
              serviceId: cService.id!,
              viewedOn: DateTime.utc(2026, 12, 1),
            ),
          ]);

          // Looking For: A asked for something and B claimed it with a message; C's request was settled with A.
          final aPost = await LookingForPost.db.insertRow(
            session,
            LookingForPost(
              collegeId: college.id!,
              requesterId: a.id,
              categoryId: requestCategory.id!,
              title: 'Looking for a desk',
              details: 'Any desk.',
              expiresAt: tomorrow,
            ),
          );
          final claimMessage = (await Message.db.findFirstRow(
            session,
            where: (t) => t.conversationId.equals(ab) & t.senderId.equals(b.id),
          ))!;
          await BountyClaim.db.insertRow(
            session,
            BountyClaim(
              postId: aPost.id!,
              claimantId: b.id,
              messageId: claimMessage.id!,
            ),
          );
          cPost = await LookingForPost.db.insertRow(
            session,
            LookingForPost(
              collegeId: college.id!,
              requesterId: c.id,
              categoryId: requestCategory.id!,
              title: 'Looking for a ride',
              details: 'To the airport.',
              status: LookingForStatus.settled,
              expiresAt: tomorrow,
              settledClaimantId: a.id,
              settledAt: DateTime.now().toUtc(),
            ),
          );

          // Ratings: A rated C's service; B rated A and A's service; B rated C, and that rating carries A's
          // marks as its reporter and its remover.
          final ratingNow = DateTime.now().toUtc();
          aRatedCService = (await Rating.db.insertRow(
            session,
            Rating(
              collegeId: college.id!,
              raterId: a.id,
              serviceId: cService.id,
              stars: 4,
              basedOnKind: RatingBasisKind.service_chat,
              basedOnId: 1,
            ),
          )).id!;
          await Rating.db.insert(session, [
            Rating(
              collegeId: college.id!,
              raterId: b.id,
              ratedStudentId: a.id,
              stars: 2,
              basedOnKind: RatingBasisKind.auction,
              basedOnId: 1,
            ),
            Rating(
              collegeId: college.id!,
              raterId: b.id,
              serviceId: aService.id,
              stars: 5,
              basedOnKind: RatingBasisKind.service_chat,
              basedOnId: 1,
            ),
          ]);
          bRatedC = (await Rating.db.insertRow(
            session,
            Rating(
              collegeId: college.id!,
              raterId: b.id,
              ratedStudentId: c.id,
              stars: 3,
              basedOnKind: RatingBasisKind.looking_for,
              basedOnId: cPost.id!,
              reportedAt: ratingNow,
              reportedBy: a.id,
              removedAt: ratingNow,
              removedBy: a.id,
              removedReason: 'Off topic',
            ),
          )).id!;

          // A's photos: a profile picture the student row points at, and one on the lamp.
          final avatar = await Photo.db.insertRow(
            session,
            Photo(
              ownerId: a.id,
              purpose: PhotoPurpose.avatar,
              objectKey: 'avatars/${newUserId()}.webp',
              contentType: 'image/webp',
              bytes: 1200,
              status: PhotoStatus.ready,
            ),
          );
          await Student.db.updateById(
            session,
            a.id,
            columnValues: (t) => [t.avatarPhotoId(avatar.id)],
          );
          await Photo.db.insertRow(
            session,
            Photo(
              ownerId: a.id,
              listingId: aFixed,
              purpose: PhotoPurpose.listing,
              position: 0,
              objectKey: 'listings/${newUserId()}.webp',
              contentType: 'image/webp',
              bytes: 4800,
              status: PhotoStatus.ready,
            ),
          );

          // A's settings.
          await NotificationSetting.db.insertRow(
            session,
            NotificationSetting(
              studentId: a.id,
              kind: NotificationKind.message,
              pushEnabled: true,
            ),
          );
          await PushSubscription.db.insertRow(
            session,
            PushSubscription(
              studentId: a.id,
              endpoint: 'https://push.example/${newUserId()}',
              p256dhKey: 'key',
              authKey: 'auth',
            ),
          );
        });

        test('then the fixture really does put A in every table', () async {
          final rows = await rowsNaming(a.id);
          // The only tables A is absent from are the ones where A's place is held by B's rows on A's auction.
          const heldByOthers = {
            'auction leader/winner',
            'bid',
            'auction_follow',
            'bid_request',
            'auction_bid_grant',
            'bounty_claim',
          };
          for (final entry in rows.entries) {
            if (heldByOthers.contains(entry.key)) continue;
            expect(entry.value, greaterThan(0), reason: entry.key);
          }
        });

        test('then the preview counts everything and removes '
            'nothing', () async {
          final before = await rowsNaming(a.id);
          final preview = await endpoints.admin.previewDeleteStudent(
            developer.calls,
            a.id,
          );
          expect(preview.outcome.code, OutcomeCode.success);
          expect(preview.preview, isTrue);
          final counted = {for (final c in preview.counts) c.what: c.rows};
          expect(counted['students'], 1);
          expect(counted['listings'], 2);
          expect(counted['auctions'], 1);
          expect(counted['bids'], 1);
          expect(counted['conversations'], 1);
          expect(counted['messages'], 2);
          expect(counted['services'], 1);
          expect(counted['requests'], 1);
          expect(counted['photos'], 2);
          // A's own view of C's service, and B's view of A's service.
          expect(counted['service views'], 2);
          // B's rating of A and B's rating of A's service. A's own rating of C's service stays.
          expect(counted['ratings'], 2);
          expect(await rowsNaming(a.id), before);
          expect(
            await lastLine('student.delete'),
            isNot(
              isA<AdminAudit>().having((l) => l.targetId, 'targetId', a.id),
            ),
          );
        });

        test('then the wrong username typed deletes nothing', () async {
          final before = await rowsNaming(a.id);
          final result = await endpoints.admin.deleteStudent(
            developer.calls,
            a.id,
            b.row.username,
          );
          expect(result.outcome.code, OutcomeCode.invalid_input);
          expect(result.outcome.field, 'confirm');
          expect(await rowsNaming(a.id), before);
        });

        test('then a stale sign-in deletes nothing', () async {
          AdminGate.signInTimeForTests = (_) =>
              now.subtract(const Duration(hours: 1));
          final result = await endpoints.admin.deleteStudent(
            developer.calls,
            a.id,
            a.row.username,
          );
          expect(result.outcome.field, AdminGate.freshSignInField);
          expect((await rowsNaming(a.id))['student'], 1);
        });

        test('then with the right username A is gone from every table, and '
            'B and C keep everything that was not shared with A', () async {
          final cBefore = await rowsNaming(c.id);

          final result = await endpoints.admin.deleteStudent(
            developer.calls,
            a.id,
            a.row.username,
          );
          expect(result.outcome.code, OutcomeCode.success);
          expect(result.preview, isFalse);
          // No Keycloak admin login in this test: the sign-in is reported as still there.
          expect(result.loginRemoved, isFalse);
          expect(result.note, contains('sign-in still exists'));

          final left = await rowsNaming(a.id);
          expect(left.values.toSet(), {0}, reason: '$left');
          expect(
            await Listing.db.count(
              session,
              where: (t) => t.id.inSet(<int>{aFixed, aAuctionListing}),
            ),
            0,
          );
          // The search rows went with the listings (the database's own trigger).
          final searchRows = await session.db.unsafeQuery(
            'SELECT count(*) FROM listing_search WHERE listing_id = ANY(@ids)',
            parameters: QueryParameters.named({
              'ids': [aFixed, aAuctionListing],
            }),
          );
          expect(searchRows.first[0], 0);

          // B: the chat with A, the bid on A's auction and the bookmarks of A's things are gone...
          final bLeft = await rowsNaming(b.id);
          expect(bLeft['bid'], 0);
          expect(bLeft['bid_request'], 0);
          expect(bLeft['auction_bid_grant'], 0);
          expect(bLeft['auction_follow'], 0);
          expect(bLeft['bounty_claim'], 0);
          expect(bLeft['bookmark'], 0);
          expect(bLeft['service_view'], 0);
          // ...and everything else of B's is still there: the account, the agent, the chat with C.
          expect(bLeft['student'], 1);
          expect(bLeft['agent_connection'], 1);
          expect(bLeft['conversation_participant'], 1);
          expect(
            await Message.db.count(
              session,
              where: (t) => t.conversationId.equals(bcConversation),
            ),
            1,
          );

          // C: only the two marks A left on C's rows changed, and they were emptied, not deleted.
          final cAfter = await rowsNaming(c.id);
          expect(cAfter, cBefore);
          expect(
            (await Service.db.findById(session, cService.id!))!.reviewedBy,
            isNull,
          );
          final post = await LookingForPost.db.findById(session, cPost.id!);
          expect(post!.settledClaimantId, isNull);

          // The ratings A gave stay, unsigned; A's marks on B's rating of C are emptied, the rating kept.
          final given = (await Rating.db.findById(session, aRatedCService))!;
          expect(given.raterId, isNull);
          expect(given.stars, 4);
          final marked = (await Rating.db.findById(session, bRatedC))!;
          expect(marked.reportedBy, isNull);
          expect(marked.removedBy, isNull);
          expect(marked.removedReason, 'Off topic');
          expect(await Listing.db.findById(session, cListing), isNotNull);

          final line = (await lastLine('student.delete'))!;
          expect(line.targetId, a.id);
          expect(line.detail, contains(a.row.username));
          expect(line.detail, isNot(contains('@')));
        });

        test('then with a Keycloak admin login the sign-in is removed too, '
            'after the database commit', () async {
          final asked = <String>[];
          KeycloakAdmin.instance = KeycloakAdmin(
            const KeycloakAdminSettings(
              baseUrl: 'http://keycloak:8180/auth',
              realm: 'lcm',
              clientId: 'lcm-admin-api',
              clientSecret: 'not-a-real-secret',
            ),
            httpClient: MockClient((request) async {
              asked.add('${request.method} ${request.url.path}');
              if (request.url.path.endsWith('/token')) {
                return http.Response(
                  jsonEncode({'access_token': 't', 'expires_in': 60}),
                  200,
                );
              }
              return http.Response('', 204);
            }),
          );
          final result = await endpoints.admin.deleteStudent(
            developer.calls,
            a.id,
            a.row.username,
          );
          expect(result.loginRemoved, isTrue);
          expect(result.note, isNull);
          expect(
            asked.last,
            'DELETE /auth/admin/realms/lcm/users/${a.row.keycloakUserId.uuid}',
          );
        });

        test('then B, who has bid on A\'s auction, cannot be deleted: it '
            'would rewrite A\'s auction', () async {
          final preview = await endpoints.admin.previewDeleteStudent(
            developer.calls,
            b.id,
          );
          expect(preview.outcome.code, OutcomeCode.forbidden);
          expect(preview.outcome.reason, contains('close the account'));
          final result = await endpoints.admin.deleteStudent(
            developer.calls,
            b.id,
            b.row.username,
          );
          expect(result.outcome.code, OutcomeCode.forbidden);
          expect((await rowsNaming(b.id))['student'], 1);
          expect((await rowsNaming(b.id))['bid'], 1);
        });

        test('then a developer cannot delete themselves', () async {
          final result = await endpoints.admin.deleteStudent(
            developer.calls,
            developer.id,
            developer.row.username,
          );
          expect(result.outcome.code, OutcomeCode.forbidden);
          expect(await Student.db.findById(session, developer.id), isNotNull);
        });
      });

      // ---------------------------------------------------------------------------------------------------
      group('when a developer manages listings', () {
        late TestStudent seller;
        late TestStudent buyer;
        late int listingId;

        setUp(() async {
          seller = await makeStudent(sessionBuilder);
          buyer = await makeStudent(sessionBuilder);
          listingId = (await endpoints.listings.createListing(
            seller.calls,
            fixedDraft(
              title: 'Zebra-print beanbag ${requestId().substring(0, 6)}',
            ),
            requestId(),
          )).listingId!;
        });

        test('then a search finds it with its seller and chat count', () async {
          await endpoints.chat.startConversation(
            buyer.calls,
            ConversationContextKind.listing,
            listingId,
            'Hello',
            requestId(),
          );
          final found = await endpoints.admin.findListings(
            developer.calls,
            query: 'zebra-print',
          );
          final row = found.listings.firstWhere((l) => l.id == listingId);
          expect(row.sellerUsername, seller.row.username);
          expect(row.conversations, 1);
          expect(row.status, ListingStatus.available);
        });

        test('then unlisting hides it from the board and restoring brings '
            'it back, each with a log line', () async {
          final off = await endpoints.admin.setListingListed(
            developer.calls,
            listingId,
            false,
            reason: 'Not allowed here.',
          );
          expect(off.outcome.code, OutcomeCode.success);
          var row = await Listing.db.findById(session, listingId);
          expect(row!.status, ListingStatus.unbrowsable);
          expect(row.deleteAfter, isNotNull);
          expect((await lastLine('listing.unlist'))!.targetId, listingId);
          final seen = await endpoints.listings.getListing(
            buyer.calls,
            listingId,
          );
          expect(seen.unavailable, isTrue);

          await endpoints.admin.setListingListed(
            developer.calls,
            listingId,
            true,
          );
          row = await Listing.db.findById(session, listingId);
          expect(row!.status, ListingStatus.available);
          expect(row.unlistedAt, isNull);
          expect(row.deleteAfter, isNull);
          expect((await lastLine('listing.restore'))!.targetId, listingId);
        });

        test('then an unlisted auction is not restored, because its auction '
            'was canceled', () async {
          final auctioned = (await endpoints.listings.createListing(
            seller.calls,
            auctionDraft(),
            requestId(),
          )).listingId!;
          await endpoints.admin.setListingListed(
            developer.calls,
            auctioned,
            false,
            reason: 'Not allowed here.',
          );
          final back = await endpoints.admin.setListingListed(
            developer.calls,
            auctioned,
            true,
          );
          expect(back.outcome.code, OutcomeCode.forbidden);
        });

        test('then deleting it for good previews first, wants the title '
            'typed, and takes its chat with it', () async {
          final chat = (await endpoints.chat.startConversation(
            buyer.calls,
            ConversationContextKind.listing,
            listingId,
            'Hello',
            requestId(),
          )).conversationId!;
          final title = (await Listing.db.findById(session, listingId))!.title;

          final preview = await endpoints.admin.previewDeleteListing(
            developer.calls,
            listingId,
          );
          final counted = {for (final c in preview.counts) c.what: c.rows};
          expect(counted['listings'], 1);
          expect(counted['conversations'], 1);
          expect(await Listing.db.findById(session, listingId), isNotNull);

          final wrong = await endpoints.admin.deleteListing(
            developer.calls,
            listingId,
            'not the title',
            reason: 'Not allowed here.',
          );
          expect(wrong.outcome.field, 'confirm');

          final done = await endpoints.admin.deleteListing(
            developer.calls,
            listingId,
            title,
            reason: 'Not allowed here.',
          );
          expect(done.outcome.code, OutcomeCode.success);
          expect(await Listing.db.findById(session, listingId), isNull);
          expect(await Conversation.db.findById(session, chat), isNull);
          // Both students are still there.
          expect(await Student.db.findById(session, seller.id), isNotNull);
          expect(await Student.db.findById(session, buyer.id), isNotNull);
        });
      });

      // ---------------------------------------------------------------------------------------------------
      group('when a service waits for review', () {
        late Service waiting;
        late College sample;

        setUp(() async {
          final college = await lander(session);
          sample = await otherCollege(session);
          final owner = await makeStudent(sessionBuilder);
          final category = (await Category.db.findFirstRow(
            session,
            where: (t) => t.kind.equals(CategoryKind.service),
          ))!;
          waiting = await Service.db.insertRow(
            session,
            Service(
              collegeId: college.id!,
              ownerId: owner.id,
              categoryId: category.id!,
              name: 'Bike repair ${requestId().substring(0, 6)}',
              description: 'Flat tyres fixed.',
            ),
          );
        });

        test('then staff of that college see it and staff of another '
            'college do not', () async {
          final mine = await endpoints.admin.listReviewQueue(staff.calls);
          expect(mine.services.map((s) => s.id), contains(waiting.id));

          final elsewhere = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder, collegeId: sample.id),
            StudentRole.college_staff,
          );
          final theirs = await endpoints.admin.listReviewQueue(elsewhere.calls);
          expect(theirs.services.map((s) => s.id), isNot(contains(waiting.id)));
          final meddle = await endpoints.admin.decideService(
            elsewhere.calls,
            waiting.id!,
            true,
          );
          expect(meddle.outcome.code, OutcomeCode.forbidden);
          expect(
            (await Service.db.findById(session, waiting.id!))!.status,
            ServiceStatus.pending_review,
          );
        });

        test('then approving it once makes it available, names the '
            'reviewer, and a second decision is refused', () async {
          final first = await endpoints.admin.decideService(
            staff.calls,
            waiting.id!,
            true,
          );
          expect(first.outcome.code, OutcomeCode.success);
          final row = await Service.db.findById(session, waiting.id!);
          expect(row!.status, ServiceStatus.available);
          expect(row.reviewedBy, staff.id);
          expect((await lastLine('service.approve'))!.targetId, waiting.id);

          final second = await endpoints.admin.decideService(
            developer.calls,
            waiting.id!,
            false,
          );
          expect(second.outcome.code, OutcomeCode.forbidden);
          expect(
            (await Service.db.findById(session, waiting.id!))!.status,
            ServiceStatus.available,
          );
        });
      });

      // ---------------------------------------------------------------------------------------------------
      group('when a developer opens the sign-ins and the log', () {
        test('then with no Keycloak admin login the list says so instead '
            'of failing', () async {
          final result = await endpoints.admin.listLogins(developer.calls);
          expect(result.outcome.code, OutcomeCode.success);
          expect(result.configured, isFalse);
          expect(result.logins, isEmpty);
        });

        test('then a sign-in that has an LCM profile is not removed from '
            'here', () async {
          KeycloakAdmin.instance = KeycloakAdmin(
            const KeycloakAdminSettings(
              baseUrl: 'http://keycloak:8180/auth',
              realm: 'lcm',
              clientId: 'lcm-admin-api',
              clientSecret: 'not-a-real-secret',
            ),
            httpClient: MockClient((_) async => fail('Keycloak was asked')),
          );
          final result = await endpoints.admin.deleteLogin(
            developer.calls,
            student.row.keycloakUserId.uuid,
          );
          expect(result.outcome.code, OutcomeCode.forbidden);
          expect(result.outcome.reason, contains('Delete the student'));
        });

        test('then the log comes newest first, fifty at a time', () async {
          final first = await endpoints.admin.listAuditLog(developer.calls);
          expect(first.outcome.code, OutcomeCode.success);
          expect(first.entries, isNotEmpty);
          expect(first.entries.length, lessThanOrEqualTo(50));
          final ids = first.entries.map((e) => e.id).toList();
          expect(ids, [...ids]..sort((x, y) => y.compareTo(x)));
          final older = await endpoints.admin.listAuditLog(
            developer.calls,
            beforeId: ids.last,
          );
          expect(older.entries.every((e) => e.id < ids.last), isTrue);
        });
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
