// The match alert and the seller's list, with a fake embedder (no network): who is told when a listing is
// posted or a service is approved and who is not, what the notice carries, once only per request and thing, the
// daily cap, an embedder outage and the filler's catch-up, a failure never failing the write, and "N students
// are looking for this" with its bar, its order, its limits and its word fallback.
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/businesses/looking_for_matches.dart';
import 'package:lcm_server/src/businesses/looking_for_rows.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/matching/embedder.dart';
import 'package:lcm_server/src/matching/embedding_store.dart';
import 'package:lcm_server/src/matching/match_alerts.dart';
import 'package:lcm_server/src/matching/yardstick.dart';
import 'package:lcm_server/src/settings/settings_registry.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'fake_embedder.dart';
import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

String tag() => requestId().substring(0, 8);

void main() {
  withServerpod(
    'Given open Looking For requests and the match alert',
    (sessionBuilder, endpoints) {
      late Session session;
      late Category textbooks;
      late Category tutoring;
      late TestStudent developer;
      late FakeEmbedder fake;
      // Requests and listings below are filed under Textbooks, so every pair has the category head start: a
      // listing's score is its closeness plus the head start.
      const head = defaultCategoryHeadStart;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        Future<Category> bySlug(String slug) async =>
            (await Category.db.findFirstRow(
              session,
              where: (t) => t.slug.equals(slug),
            ))!;
        textbooks = await bySlug('textbooks');
        tutoring = await bySlug('tutoring-lessons');
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        // Whatever earlier runs left on the board is marked as checked, so the filler's catch-up in these tests
        // deals with their own listings only.
        await session.db.unsafeExecute(
          'UPDATE embedding SET alert_checked_at = CURRENT_TIMESTAMP '
          'WHERE alert_checked_at IS NULL',
        );
      });
      setUp(() {
        resetRateLimits();
        final now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        fake = FakeEmbedder({
          'zqrequest': at(1.0),
          'zqnear': at(0.9),
          // Over the alert's bar, between the seller's bar and the alert's, and under the seller's.
          'zqalert': at(defaultAlertBar - head + 0.03),
          'zqseller': at(defaultSellerBar - head + 0.02),
          'zqlow': at(defaultSellerBar - head - 0.03),
          // At right angles to every request.
          'zqother': [0, 0, 1],
        });
        Embedders.current = fake;
      });
      tearDown(() async {
        await EmbeddingKeeper.settled();
      });
      tearDownAll(() {
        Embedders.current = TeiEmbedder.fromEnvironment();
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
      });

      Future<College> newCollege() {
        final t = tag();
        return College.db.insertRow(
          session,
          College(
            name: 'Alert College $t',
            shortName: 'alert-$t',
            emailDomains: ['alert-$t.test'],
          ),
        );
      }

      /// Posts a request through the endpoint (its vector is made after the write) and returns its id.
      Future<int> request(
        TestStudent who,
        String title, {
        String details = 'Any kind.',
        Category? category,
      }) async {
        final posted = await endpoints.lookingFor.createRequest(
          who.calls,
          RequestDraft(
            title: title,
            categoryId: (category ?? textbooks).id,
            details: details,
            budgetCents: 1000,
          ),
          requestId(),
        );
        expect(posted.outcome.code, OutcomeCode.success);
        await EmbeddingKeeper.settled();
        return posted.postId!;
      }

      /// Posts a listing through the endpoint and waits for its vector and its alert.
      Future<int> postListing(TestStudent seller, String title) async {
        final created = await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(title: title, description: 'Fine.'),
          requestId(),
        );
        expect(created.outcome.code, OutcomeCode.success);
        await EmbeddingKeeper.settled();
        return created.listingId!;
      }

      Future<List<Notification>> matchNotices(TestStudent who) =>
          Notification.db.find(
            session,
            where: (t) =>
                t.recipientId.equals(who.id) &
                t.kind.equals(NotificationKind.request_match),
            orderBy: (t) => t.id,
          );

      Future<void> rule(String key, String value) async {
        final set = await endpoints.admin.setSetting(
          developer.calls,
          key,
          value,
        );
        expect(set.outcome.code, OutcomeCode.success);
        addTearDown(() => endpoints.admin.resetSetting(developer.calls, key));
      }

      Future<DateTime?> checkedAt(EmbeddingKind kind, int id) async =>
          (await Embedding.db.findFirstRow(
            session,
            where: (t) => t.kind.equals(kind) & t.targetId.equals(id),
          ))?.alertCheckedAt;

      // -----------------------------------------------------------------------------------------------------
      group('when a listing is posted', () {
        test('then each requester it may answer gets one notice: the listing '
            'is its subject, the seller its actor, the request is named', () async {
          final college = await newCollege();
          final seller = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final wants = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final also = await makeStudent(sessionBuilder, collegeId: college.id);
          final first = await request(wants, 'Zqrequest desk');
          final second = await request(also, 'Zqrequest table');
          expect(await matchNotices(wants), isEmpty);

          final listingId = await postListing(seller, 'Zqnear desk');
          final mine = await matchNotices(wants);
          expect(mine, hasLength(1));
          expect(mine.single.subjectKind, NotificationSubjectKind.listing);
          expect(mine.single.subjectId, listingId);
          expect(mine.single.actorId, seller.id);
          expect(mine.single.readAt, isNull);
          expect(await matchNotices(also), hasLength(1));
          expect(await matchNotices(seller), isEmpty);
          expect(await checkedAt(EmbeddingKind.listing, listingId), isNotNull);

          // The record of the pair, with its score: 0.9 and the category head start.
          final alert = (await MatchAlert.db.findFirstRow(
            session,
            where: (t) => t.postId.equals(first),
          ))!;
          expect(alert.recipientId, wants.id);
          expect(alert.targetKind, AnswerTargetKind.listing);
          expect(alert.targetId, listingId);
          expect(alert.notificationId, mine.single.id);
          expect(alert.score, closeTo(0.9 + head, 1e-3));

          // The bell's list carries what the app writes: "A new listing may match your request <request
          // title>: <listing title>".
          final bell = await endpoints.notifications.listMyNotifications(
            wants.calls,
            pageSize: 30,
          );
          expect(bell.outcome.code, OutcomeCode.success);
          final view = bell.items.singleWhere(
            (n) => n.kind == NotificationKind.request_match,
          );
          expect(view.subjectKind, NotificationSubjectKind.listing);
          expect(view.subjectId, listingId);
          expect(view.subjectTitle, 'Zqnear desk');
          expect(view.requestId, first);
          expect(view.requestTitle, 'Zqrequest desk');
          expect(view.actorUsername, seller.row.username);
          expect(bell.unreadCount, 1);
          // The other requester's notice names their own request.
          final other = await endpoints.notifications.listMyNotifications(
            also.calls,
            pageSize: 30,
          );
          expect(other.items.single.requestId, second);
          expect(other.items.single.requestTitle, 'Zqrequest table');
        });

        test(
          'then nobody is told about their own post, another college\'s, a '
          'closed or expired request, or a thing under the alert\'s bar',
          () async {
            final college = await newCollege();
            final seller = await makeStudent(
              sessionBuilder,
              collegeId: college.id,
            );
            final wants = await makeStudent(
              sessionBuilder,
              collegeId: college.id,
            );
            final closed = await makeStudent(
              sessionBuilder,
              collegeId: college.id,
            );
            final expired = await makeStudent(
              sessionBuilder,
              collegeId: college.id,
            );
            final unrelated = await makeStudent(
              sessionBuilder,
              collegeId: college.id,
            );
            final stranger = await makeStudent(
              sessionBuilder,
              collegeId: (await newCollege()).id,
            );
            // The seller's own request, a stranger's, a taken-down one, one past its expiry, an unrelated one.
            await request(seller, 'Zqrequest own');
            await request(stranger, 'Zqrequest far away');
            final down = await request(closed, 'Zqrequest closed');
            expect(
              (await endpoints.lookingFor.closeMyRequest(
                closed.calls,
                down,
              )).outcome.code,
              OutcomeCode.success,
            );
            final old = await request(expired, 'Zqrequest expired');
            await session.db.unsafeExecute(
              'UPDATE looking_for_post SET expires_at = @past::timestamp '
              'WHERE id = @id',
              parameters: QueryParameters.named({
                'past': sqlTime(
                  DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
                ),
                'id': old,
              }),
            );
            await request(unrelated, 'Zqother thing');
            await request(wants, 'Zqrequest wanted');

            // Close enough for the seller's list, not for a notice.
            await postListing(seller, 'Zqseller desk');
            expect(await matchNotices(wants), isEmpty);
            // Over the alert's bar: only the one open request of another student of the college is told.
            await postListing(seller, 'Zqalert desk');
            expect(await matchNotices(wants), hasLength(1));
            for (final who in [seller, stranger, closed, expired, unrelated]) {
              expect(
                await matchNotices(who),
                isEmpty,
                reason: who.row.username,
              );
            }
          },
        );

        test(
          'then a thing beside the point of a request is no match for it',
          () async {
            final college = await newCollege();
            final seller = await makeStudent(
              sessionBuilder,
              collegeId: college.id,
            );
            final wants = await makeStudent(
              sessionBuilder,
              collegeId: college.id,
            );
            await request(wants, 'zqrequest case for my airpods');
            // The AirPods are what the case is for: no notice, however close.
            await postListing(seller, 'Zqnear airpods');
            expect(await matchNotices(wants), isEmpty);
            await postListing(seller, 'Zqnear airpods case');
            expect(await matchNotices(wants), hasLength(1));
          },
        );

        test('then one request and one thing make one notice, ever', () async {
          final college = await newCollege();
          final seller = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final wants = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          await request(wants, 'Zqrequest once');
          final listingId = await postListing(seller, 'Zqnear once');
          expect(await matchNotices(wants), hasLength(1));

          // The check again, by hand and as due: nothing new.
          const alerts = MatchAlerts();
          expect(
            await alerts.check(session, AnswerTargetKind.listing, listingId),
            0,
          );
          expect(
            await alerts.checkIfDue(session, EmbeddingKind.listing, listingId),
            0,
          );
          expect(await alerts.catchUp(session), 0);
          // The seller edits the words (a new vector is made): still the one notice.
          final edited = await endpoints.listings.updateMyListing(
            seller.calls,
            listingId,
            fixedDraft(title: 'Zqnear once more', description: 'Fine.'),
          );
          expect(edited.outcome.code, OutcomeCode.success);
          await EmbeddingKeeper.settled();
          expect(await matchNotices(wants), hasLength(1));
          // Even with the mark wiped, the pair's record stops a second notice.
          await session.db.unsafeExecute(
            'UPDATE embedding SET alert_checked_at = NULL '
            "WHERE kind = 'listing' AND target_id = @id",
            parameters: QueryParameters.named({'id': listingId}),
          );
          expect(
            await alerts.checkIfDue(session, EmbeddingKind.listing, listingId),
            0,
          );
          expect(await matchNotices(wants), hasLength(1));
          expect(
            await MatchAlert.db.count(
              session,
              where: (t) => t.recipientId.equals(wants.id),
            ),
            1,
          );
          // A second request of the same student that the same thing answers is another pair.
          await request(wants, 'Zqrequest twice');
          await session.db.unsafeExecute(
            'UPDATE embedding SET alert_checked_at = NULL '
            "WHERE kind = 'listing' AND target_id = @id",
            parameters: QueryParameters.named({'id': listingId}),
          );
          expect(
            await alerts.checkIfDue(session, EmbeddingKind.listing, listingId),
            1,
          );
          expect(await matchNotices(wants), hasLength(2));
        });

        test('then a requester gets at most the day\'s notices, and 0 turns '
            'the alert off', () async {
          final college = await newCollege();
          final seller = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final wants = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final other = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          await request(wants, 'Zqrequest capped');
          await rule(SettingKeys.alertsPerDay, '2');
          await postListing(seller, 'Zqnear one');
          await postListing(seller, 'Zqnear two');
          await postListing(seller, 'Zqnear three');
          expect(await matchNotices(wants), hasLength(2));
          // The cap is each requester's own: another student is still told.
          await request(other, 'Zqrequest fresh');
          await postListing(seller, 'Zqnear four');
          expect(await matchNotices(other), hasLength(1));
          expect(await matchNotices(wants), hasLength(2));
          // Notices older than a day no longer count.
          await session.db.unsafeExecute(
            'UPDATE match_alert SET created_at = @past::timestamp '
            'WHERE recipient_id = @who',
            parameters: QueryParameters.named({
              'past': sqlTime(
                DateTime.now().toUtc().subtract(const Duration(hours: 25)),
              ),
              'who': wants.id,
            }),
          );
          await postListing(seller, 'Zqnear five');
          expect(await matchNotices(wants), hasLength(3));
          expect(await matchNotices(other), hasLength(2));

          await endpoints.admin.setSetting(
            developer.calls,
            SettingKeys.alertsPerDay,
            '0',
          );
          await postListing(seller, 'Zqnear six');
          expect(await matchNotices(wants), hasLength(3));
          expect(await matchNotices(other), hasLength(2));
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when the embedder is down or the check fails', () {
        test('then no notice is sent, the write still succeeds, and the '
            'filler sends it once the embedder is back', () async {
          final college = await newCollege();
          final seller = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final wants = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          await request(wants, 'Zqrequest outage');
          fake.down = true;
          final listingId = await postListing(seller, 'Zqnear outage');
          expect(await matchNotices(wants), isEmpty);
          expect(
            await Embedding.db.findFirstRow(
              session,
              where: (t) =>
                  t.kind.equals(EmbeddingKind.listing) &
                  t.targetId.equals(listingId),
            ),
            isNull,
          );
          // The filler while it is still down: nothing.
          await const EmbeddingStore().fill(session);
          expect(await matchNotices(wants), isEmpty);

          fake.down = false;
          await const EmbeddingStore().fill(session);
          expect(await matchNotices(wants), hasLength(1));
          expect(await checkedAt(EmbeddingKind.listing, listingId), isNotNull);
          // The next run sends nothing more.
          await const EmbeddingStore().fill(session);
          expect(await matchNotices(wants), hasLength(1));
        });

        test('then a listing older than a day is not caught up on', () async {
          final college = await newCollege();
          final seller = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final wants = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          await request(wants, 'Zqrequest late');
          final old = await Listing.db.insertRow(
            session,
            Listing(
              collegeId: college.id!,
              sellerId: seller.id,
              categoryId: textbooks.id!,
              title: 'Zqnear old',
              description: 'Fine.',
              condition: ListingCondition.good,
              saleFormat: SaleFormat.free,
              createdAt: DateTime.now().toUtc().subtract(
                const Duration(days: 2),
              ),
            ),
          );
          final fresh = await Listing.db.insertRow(
            session,
            Listing(
              collegeId: college.id!,
              sellerId: seller.id,
              categoryId: textbooks.id!,
              title: 'Zqnear fresh',
              description: 'Fine.',
              condition: ListingCondition.good,
              saleFormat: SaleFormat.free,
            ),
          );
          await const EmbeddingStore().fill(session);
          final told = await matchNotices(wants);
          expect([for (final n in told) n.subjectId], [fresh.id]);
          expect(await checkedAt(EmbeddingKind.listing, old.id!), isNull);
        });

        test('then a failure in the check never fails the write, and the mark '
            'is given back for the filler', () async {
          final college = await newCollege();
          final seller = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final wants = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          await request(wants, 'Zqrequest broken');
          // An embedder that gives vectors for posts but none for the yardstick: the check cannot run.
          Embedders.current = _NoYardstick(fake);
          final listingId = await postListing(seller, 'Zqnear broken');
          expect(await Listing.db.findById(session, listingId), isNotNull);
          expect(await matchNotices(wants), isEmpty);
          expect(await checkedAt(EmbeddingKind.listing, listingId), isNull);
          // One that throws there instead: the write has still succeeded, nothing is sent, the mark is back.
          Embedders.current = _NoYardstick(fake, throws: true);
          final second = await postListing(seller, 'Zqnear broken too');
          expect(await Listing.db.findById(session, second), isNotNull);
          expect(await checkedAt(EmbeddingKind.listing, second), isNull);
          expect(await matchNotices(wants), isEmpty);

          Embedders.current = fake;
          await const EmbeddingStore().fill(session);
          expect(await matchNotices(wants), hasLength(2));
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a service becomes available', () {
        test('then the requesters are told when staff approve it, not when it '
            'is sent in, and not when it is turned down', () async {
          final college = await newCollege();
          final owner = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final wants = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final staff = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder, collegeId: college.id),
            StudentRole.college_staff,
          );
          final post = await request(
            wants,
            'Zqrequest tutor',
            category: tutoring,
          );
          Future<int> submit(String name) async {
            final submitted = await endpoints.business.submitService(
              owner.calls,
              ServiceDraft(
                name: name,
                categoryId: tutoring.id,
                description: 'Any course.',
                priceNote: r'$20 an hour',
                hours: 'Evenings',
                area: 'Library',
              ),
              requestId(),
            );
            expect(submitted.outcome.code, OutcomeCode.success);
            await EmbeddingKeeper.settled();
            return submitted.serviceId!;
          }

          final serviceId = await submit('Zqnear tutoring');
          // Waiting for review: it has its vector, and nobody is told.
          expect(await matchNotices(wants), isEmpty);
          expect(await checkedAt(EmbeddingKind.service, serviceId), isNull);

          final approved = await endpoints.admin.decideService(
            staff.calls,
            serviceId,
            true,
          );
          expect(approved.outcome.code, OutcomeCode.success);
          await EmbeddingKeeper.settled();
          final told = await matchNotices(wants);
          expect(told, hasLength(1));
          expect(told.single.subjectKind, NotificationSubjectKind.service);
          expect(told.single.subjectId, serviceId);
          expect(told.single.actorId, owner.id);
          final bell = await endpoints.notifications.listMyNotifications(
            wants.calls,
            pageSize: 30,
          );
          final view = bell.items.single;
          expect(view.subjectTitle, 'Zqnear tutoring');
          expect(view.requestId, post);
          expect(view.requestTitle, 'Zqrequest tutor');

          final refusedId = await submit('Zqnear tutoring again');
          final refused = await endpoints.admin.decideService(
            staff.calls,
            refusedId,
            false,
            reason: 'Not this term.',
          );
          expect(refused.outcome.code, OutcomeCode.success);
          await EmbeddingKeeper.settled();
          expect(await matchNotices(wants), hasLength(1));
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a seller asks who is looking for their listing', () {
        Future<RequestMatchesResult> lookingFor(
          TestStudent who,
          int id, {
          AnswerTargetKind kind = AnswerTargetKind.listing,
        }) async {
          resetRateLimits();
          return endpoints.lookingFor.findRequestsFor(who.calls, kind, id);
        }

        test(
          'then the open requests of other students of the college at or '
          'above the seller\'s bar come back, best first, five at most',
          () async {
            final college = await newCollege();
            final seller = await makeStudent(
              sessionBuilder,
              collegeId: college.id,
            );
            final stranger = await makeStudent(
              sessionBuilder,
              collegeId: (await newCollege()).id,
            );
            final askers = [
              for (var i = 0; i < 7; i++)
                await makeStudent(sessionBuilder, collegeId: college.id),
            ];
            // Six requests the listing answers equally well (more than the five shown), the seller's own, one of
            // another college and an unrelated one.
            final ids = <int>[];
            for (var i = 0; i < 6; i++) {
              ids.add(await request(askers[i], 'Zqrequest want $i'));
            }
            await request(seller, 'Zqrequest mine');
            await request(stranger, 'Zqrequest elsewhere');
            await request(askers[6], 'Zqother unrelated');
            final listingId = await postListing(seller, 'Zqnear desk');

            final result = await lookingFor(seller, listingId);
            expect(result.outcome.code, OutcomeCode.success);
            expect(result.items, hasLength(maxRequestMatches));
            // Equal scores: the earlier post first.
            expect(
              [for (final m in result.items) m.request.id],
              ids.take(maxRequestMatches).toList(),
            );
            expect(result.items.first.score, ((0.9 + head) * 100).round());
            expect(result.items.first.request.title, 'Zqrequest want 0');
            expect(
              result.items.first.request.requesterUsername,
              askers[0].row.username,
            );
            expect(result.items.first.request.status, LookingForStatus.open);
            expect(result.items.every((m) => !m.claimedByMe), isTrue);

            // One tap messages the requester (claimRequest); the list then says so.
            final claimed = await endpoints.lookingFor.claimRequest(
              seller.calls,
              ids.first,
              'I just posted one.',
              requestId(),
            );
            expect(claimed.outcome.code, OutcomeCode.success);
            final after = await lookingFor(seller, listingId);
            expect(after.items.first.claimedByMe, isTrue);
            expect(after.items[1].claimedByMe, isFalse);
            expect(after.items.first.request.claimCount, 1);
          },
        );

        test('then the seller\'s bar is its own rule: lower than the alert\'s, '
            'and a thing under it lists nobody', () async {
          final college = await newCollege();
          final seller = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final wants = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final post = await request(wants, 'Zqrequest bar');
          expect(defaultSellerBar, lessThan(defaultAlertBar));
          expect(defaultSellerBar, greaterThan(defaultAnswerBar));
          // Between the two bars: listed for the seller, no notice to the requester.
          final between = await postListing(seller, 'Zqseller desk');
          final listed = await lookingFor(seller, between);
          expect([for (final m in listed.items) m.request.id], [post]);
          expect(
            listed.items.single.score,
            ((defaultSellerBar + 0.02) * 100).round(),
          );
          expect(await matchNotices(wants), isEmpty);
          // Under the seller's bar: nobody.
          final under = await postListing(seller, 'Zqlow desk');
          expect((await lookingFor(seller, under)).items, isEmpty);
          // The rule moves it.
          await rule(SettingKeys.sellerBar, '0.1');
          expect((await lookingFor(seller, under)).items, hasLength(1));
        });

        test('then another student\'s listing is refused, a waiting service '
            'lists nobody, and the vector is made if the app asks first', () async {
          final college = await newCollege();
          final seller = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final wants = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final post = await request(wants, 'Zqrequest who');
          final listingId = await postListing(seller, 'Zqnear who');
          expect(
            (await lookingFor(wants, listingId)).outcome.code,
            OutcomeCode.forbidden,
          );
          expect(
            (await lookingFor(seller, 0)).outcome.reason,
            LookingForMatches.notYours,
          );
          // A listing written straight into the table has no vector yet; the call makes it.
          final raw = await Listing.db.insertRow(
            session,
            Listing(
              collegeId: college.id!,
              sellerId: seller.id,
              categoryId: textbooks.id!,
              title: 'Zqnear raw',
              description: 'Fine.',
              condition: ListingCondition.good,
              saleFormat: SaleFormat.free,
            ),
          );
          final made = await lookingFor(seller, raw.id!);
          expect([for (final m in made.items) m.request.id], [post]);
          expect(
            await Embedding.db.findFirstRow(
              session,
              where: (t) =>
                  t.kind.equals(EmbeddingKind.listing) &
                  t.targetId.equals(raw.id!),
            ),
            isNotNull,
          );
          // A service waiting for review is not on the board: nobody is listed.
          final submitted = await endpoints.business.submitService(
            seller.calls,
            ServiceDraft(
              name: 'Zqnear waiting',
              categoryId: tutoring.id,
              description: 'Any course.',
              priceNote: r'$20 an hour',
              hours: 'Evenings',
              area: 'Library',
            ),
            requestId(),
          );
          await EmbeddingKeeper.settled();
          final waiting = await lookingFor(
            seller,
            submitted.serviceId!,
            kind: AnswerTargetKind.service,
          );
          expect(waiting.outcome.code, OutcomeCode.success);
          expect(waiting.items, isEmpty);
        });

        test(
          'then with the embedder down the strict word rule answers',
          () async {
            final college = await newCollege();
            final seller = await makeStudent(
              sessionBuilder,
              collegeId: college.id,
            );
            final wants = await makeStudent(
              sessionBuilder,
              collegeId: college.id,
            );
            final bike = await request(wants, 'Folding bike');
            await request(wants, 'Bike lock');
            await request(wants, 'case for my bike');
            fake.down = true;
            final listingId = await postListing(seller, 'Folding bike');
            final result = await lookingFor(seller, listingId);
            expect(result.outcome.code, OutcomeCode.success);
            // "Bike lock" has one word of two; "case for my bike" is beside the point; the bike itself is found.
            expect([for (final m in result.items) m.request.id], [bike]);
            expect(result.items.single.score, 100);
          },
        );
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}

/// The [inner] fake, except that the yardstick's ordinary posts get no vectors (or, with [throws], an error):
/// what a check meets when the embedder fails between a thing's vector and the yardstick.
class _NoYardstick implements Embedder {
  _NoYardstick(this.inner, {this.throws = false});

  final FakeEmbedder inner;
  final bool throws;

  @override
  bool get configured => true;

  @override
  Future<bool> answers() => inner.answers();

  @override
  Future<List<List<double>>?> embed(List<String> texts) async {
    if (texts.any(ordinaryPosts.contains)) {
      if (throws) throw StateError('The embedder broke.');
      return null;
    }
    return inner.embed(texts);
  }
}
