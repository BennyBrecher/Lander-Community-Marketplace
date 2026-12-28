// The Looking For calls: posting a request and the form's rules, the requester's edit, the Bounty Board and its
// paging, who may open a post, claiming, settling with a rating, closing and renewing, the 30-day clock without a
// worker, the "Already on LCM?" check under its word fallback (no embedder is set up in this file; the meaning
// engine is tested in matching_test.dart) and the student purge of the new rows. Each group works in a college of its own, so no other test's posts turn up in its answers.
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/businesses/looking_for_claims.dart';
import 'package:lcm_server/src/businesses/looking_for_service.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/listings/categories_service.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:lcm_server/src/shared/rule_failure.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

/// A short unique tag for names and colleges.
String tag() => requestId().substring(0, 8);

void main() {
  withServerpod(
    'Given the Looking For board',
    (sessionBuilder, endpoints) {
      late Session session;
      late Category
      itemCategory; // textbooks, under Textbooks & course materials
      late Category serviceCategory; // tutoring-lessons
      late Category rides; // a request-only category

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        Future<Category> bySlug(String slug) async =>
            (await Category.db.findFirstRow(
              session,
              where: (t) => t.slug.equals(slug),
            ))!;
        itemCategory = await bySlug('textbooks');
        serviceCategory = await bySlug('tutoring-lessons');
        rides = await bySlug('rides');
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

      Future<College> newCollege() {
        final t = tag();
        return College.db.insertRow(
          session,
          College(
            name: 'Request College $t',
            shortName: 'req-$t',
            emailDomains: ['req-$t.test'],
          ),
        );
      }

      RequestDraft draft({
        String title = 'Graphing calculator',
        int? categoryId,
        bool noCategory = false,
        String details = 'TI-84 for calculus this term.',
        int? budgetCents = 4000,
      }) => RequestDraft(
        title: title,
        categoryId: noCategory ? null : (categoryId ?? itemCategory.id),
        details: details,
        budgetCents: budgetCents,
      );

      Future<CreateRequestResult> create(
        TestStudent who, [
        RequestDraft? d,
        String? id,
        int? answerCheckId,
      ]) => endpoints.lookingFor.createRequest(
        who.calls,
        d ?? draft(),
        id ?? requestId(),
        answerCheckId: answerCheckId,
      );

      Future<int> posted(TestStudent who, [RequestDraft? d]) async {
        final result = await create(who, d);
        expect(result.outcome.code, OutcomeCode.success);
        return result.postId!;
      }

      /// A post written straight into the table, for clocks the calls cannot set.
      Future<LookingForPost> rawPost(
        TestStudent requester, {
        String title = 'Old request',
        String details = 'Anything.',
        Category? category,
        LookingForStatus status = LookingForStatus.open,
        DateTime? createdAt,
        DateTime? expiresAt,
      }) => LookingForPost.db.insertRow(
        session,
        LookingForPost(
          collegeId: requester.row.collegeId,
          requesterId: requester.id,
          categoryId: (category ?? itemCategory).id!,
          title: title,
          details: details,
          status: status,
          createdAt: createdAt ?? DateTime.now().toUtc(),
          expiresAt:
              expiresAt ?? DateTime.now().toUtc().add(const Duration(days: 30)),
        ),
      );

      Future<LookingForPost> reread(int id) async =>
          (await LookingForPost.db.findById(session, id))!;

      Future<ClaimRequestResult> claim(
        TestStudent who,
        int postId, {
        String text = 'I have one you can have.',
        String? id,
      }) => endpoints.lookingFor.claimRequest(
        who.calls,
        postId,
        text,
        id ?? requestId(),
      );

      Future<SettleRequestResult> settle(
        TestStudent who,
        int postId,
        int claimantId,
        int? stars, {
        String? body,
      }) => endpoints.lookingFor.settleMyRequest(
        who.calls,
        postId,
        claimantId,
        stars,
        body: body,
      );

      Future<RequestResult> open(TestStudent who, int postId) =>
          endpoints.lookingFor.getRequest(who.calls, postId);

      Future<RequestSearchResult> board(
        TestStudent who, {
        String? query,
        int? categoryId,
        CategoryKind? kind,
        String? cursor,
        int pageSize = 20,
      }) async {
        final result = await endpoints.lookingFor.searchRequests(
          who.calls,
          query: query,
          categoryId: categoryId,
          kind: kind,
          cursor: cursor,
          pageSize: pageSize,
        );
        expect(result.outcome.code, OutcomeCode.success);
        return result;
      }

      void refused(Outcome outcome, String reason) {
        expect(outcome.code, OutcomeCode.forbidden);
        expect(outcome.reason, reason);
      }

      void invalid(Outcome outcome, String field, String reason) {
        expect(outcome.code, OutcomeCode.invalid_input);
        expect(outcome.field, field);
        expect(outcome.reason, reason);
      }

      Matcher closeToNow(Duration offset) => predicate<DateTime>(
        (at) =>
            at.difference(DateTime.now().toUtc().add(offset)).inSeconds.abs() <
            60,
        'within a minute of now + $offset',
      );

      Future<double?> interest(int studentId, int categoryId) async =>
          (await UserCategoryInterest.db.findFirstRow(
            session,
            where: (t) =>
                t.studentId.equals(studentId) & t.categoryId.equals(categoryId),
          ))?.score;

      // -----------------------------------------------------------------------------------------------------
      group('when a student posts a request', () {
        late TestStudent owner;
        late TestStudent other;

        setUpAll(() async {
          final college = await newCollege();
          owner = await makeStudent(sessionBuilder, collegeId: college.id);
          other = await makeStudent(sessionBuilder, collegeId: college.id);
        });

        test('then it is saved in their college, open for 30 days, and '
            'scores interest in its category', () async {
          final id = await posted(owner, draft(budgetCents: 4000));
          final row = await reread(id);
          expect(row.collegeId, owner.row.collegeId);
          expect(row.requesterId, owner.id);
          expect(row.categoryId, itemCategory.id);
          expect(row.title, 'Graphing calculator');
          expect(row.details, 'TI-84 for calculus this term.');
          expect(row.budgetCents, 4000);
          expect(row.status, LookingForStatus.open);
          expect(row.expiresAt, closeToNow(const Duration(days: 30)));
          expect(
            row.expiresAt.difference(row.createdAt),
            const Duration(days: 30),
          );
          expect(await interest(owner.id, itemCategory.id!), 5.0);
        });

        test('then a zero budget is stored as none and read back as zero '
            'everywhere', () async {
          final id = await posted(
            owner,
            draft(budgetCents: 0, title: 'Free lamp'),
          );
          expect((await reread(id)).budgetCents, isNull);
          final page = await open(owner, id);
          expect(page.request!.request.budgetCents, 0);
          final mine = await endpoints.lookingFor.listMyRequests(owner.calls);
          expect(mine.items.firstWhere((c) => c.id == id).budgetCents, 0);
          final found = await board(other, query: 'free lamp');
          expect(found.items.single.budgetCents, 0);
        });

        test('then every box is checked in the form\'s order, in the practice '
            'copy\'s words, and nothing is saved', () async {
          final before = await LookingForPost.db.count(session);
          const keep60 = 'Keep it to 60 characters.';
          const keep240 = 'Keep it to 240 characters.';
          const phone =
              'Leave phone numbers out: students answer you through LCM '
              'messages.';
          final cases = <(RequestDraft, String, String)>[
            (draft(title: '   '), 'title', 'Say what you are looking for.'),
            (draft(title: 'x' * 61), 'title', keep60),
            (draft(title: 'Call 917 555 0123'), 'title', phone),
            // The title is checked before the category, as the form orders them.
            (
              draft(title: '', noCategory: true),
              'title',
              'Say what you are looking for.',
            ),
            (
              draft(noCategory: true),
              'categoryId',
              'Choose what kind of thing you are looking for.',
            ),
            (
              draft(categoryId: 1 << 30),
              'categoryId',
              'Choose what kind of thing you are looking for.',
            ),
            (
              draft(details: ''),
              'details',
              'Add the details: size, edition, when you need it.',
            ),
            (draft(details: 'y' * 241), 'details', keep240),
            (draft(details: 'Text me at 555.123.4567'), 'details', phone),
            (
              draft(budgetCents: null),
              'budgetCents',
              r"Say the most you'd pay. $0 is fine if you hope for free.",
            ),
            (
              draft(budgetCents: -100),
              'budgetCents',
              'Write a whole number of dollars, like 40.',
            ),
            (
              draft(budgetCents: 4050),
              'budgetCents',
              'Write a whole number of dollars, like 40.',
            ),
            (
              draft(budgetCents: 1000000),
              'budgetCents',
              r'Keep it under $10000.',
            ),
          ];
          for (final (d, field, reason) in cases) {
            final result = await create(owner, d);
            invalid(result.outcome, field, reason);
          }
          // The limits themselves pass.
          final edge = await create(
            owner,
            draft(title: 'x' * 60, details: 'y' * 240, budgetCents: 999900),
          );
          expect(edge.outcome.code, OutcomeCode.success);
          expect(await LookingForPost.db.count(session), before + 1);
        });

        test('then any open category of any board is taken, and a retired '
            'one is not', () async {
          for (final category in [itemCategory, serviceCategory, rides]) {
            final result = await create(owner, draft(categoryId: category.id));
            expect(result.outcome.code, OutcomeCode.success);
          }
          final retired = await Category.db.findFirstRow(
            session,
            where: (t) => t.slug.equals('gigs-jobs'),
          );
          await Category.db.updateRow(
            session,
            retired!.copyWith(retiredAt: DateTime.now().toUtc()),
            columns: (t) => [t.retiredAt],
          );
          try {
            final result = await create(owner, draft(categoryId: retired.id));
            invalid(
              result.outcome,
              'categoryId',
              CategoriesService.notOffered,
            );
          } finally {
            await Category.db.updateRow(
              session,
              retired.copyWith(retiredAt: null),
              columns: (t) => [t.retiredAt],
            );
          }
        });

        test(
          'then a student who has not finished onboarding and college '
          'staff are refused, and a developer posts like any student',
          () async {
            final fresh = await makeStudent(
              sessionBuilder,
              onboarded: false,
              collegeId: owner.row.collegeId,
            );
            refused((await create(fresh)).outcome, Reasons.onboardingNeeded);
            final staff = await promote(
              sessionBuilder,
              await makeStudent(sessionBuilder, collegeId: owner.row.collegeId),
              StudentRole.college_staff,
            );
            refused(
              (await create(staff)).outcome,
              LookingForService.studentsOnly,
            );
            final developer = await promote(
              sessionBuilder,
              await makeStudent(sessionBuilder, collegeId: owner.row.collegeId),
              StudentRole.developer,
            );
            expect(
              await LookingForPost.db.count(
                session,
                where: (t) => t.requesterId.inSet({fresh.id, staff.id}),
              ),
              0,
            );
            final asDeveloper = await create(developer);
            expect(
              asDeveloper.outcome.code,
              OutcomeCode.success,
              reason: asDeveloper.outcome.reason,
            );
            expect(
              await LookingForPost.db.count(
                session,
                where: (t) => t.requesterId.equals(developer.id),
              ),
              1,
            );
          },
        );

        test('then a retry with the same request ID answers the same and '
            'saves one post, and a missing request ID is refused', () async {
          final id = requestId();
          final first = await create(owner, draft(title: 'Desk chair'), id);
          final again = await create(owner, draft(title: 'Desk chair'), id);
          expect(first.outcome.code, OutcomeCode.success);
          expect(again.outcome.code, OutcomeCode.success);
          expect(again.postId, first.postId);
          expect(
            await LookingForPost.db.count(
              session,
              where: (t) =>
                  t.requesterId.equals(owner.id) & t.title.equals('Desk chair'),
            ),
            1,
          );
          final none = await create(owner, draft(), '  ');
          invalid(none.outcome, 'requestId', 'A request ID is required.');
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when the requester edits a post', () {
        late TestStudent owner;
        late TestStudent other;
        late TestStudent foreigner;

        setUpAll(() async {
          final college = await newCollege();
          owner = await makeStudent(sessionBuilder, collegeId: college.id);
          other = await makeStudent(sessionBuilder, collegeId: college.id);
          foreigner = await makeStudent(
            sessionBuilder,
            collegeId: (await newCollege()).id,
          );
        });

        Future<RequestResult> edit(TestStudent who, int id, RequestDraft d) =>
            endpoints.lookingFor.updateMyRequest(who.calls, id, d);

        test(
          'then an open post takes the change and keeps its clock',
          () async {
            final id = await posted(owner);
            final before = await reread(id);
            final result = await edit(
              owner,
              id,
              draft(
                title: 'Scientific calculator',
                categoryId: serviceCategory.id,
                details: 'Any brand.',
                budgetCents: 0,
              ),
            );
            expect(result.outcome.code, OutcomeCode.success);
            expect(result.request!.request.title, 'Scientific calculator');
            expect(result.request!.request.categoryKind, CategoryKind.service);
            expect(result.request!.request.budgetCents, 0);
            final after = await reread(id);
            expect(after.details, 'Any brand.');
            expect(after.budgetCents, isNull);
            expect(after.expiresAt, before.expiresAt);
          },
        );

        test('then another student, another college, a closed post and a '
            'post past its expiry are refused in the practice copy\'s '
            'words', () async {
          final id = await posted(owner);
          refused(
            (await edit(other, id, draft())).outcome,
            LookingForService.onlyOwnerChanges,
          );
          refused(
            (await edit(foreigner, id, draft())).outcome,
            LookingForService.noLongerOnLcm,
          );
          refused(
            (await edit(owner, 1 << 30, draft())).outcome,
            LookingForService.noLongerOnLcm,
          );
          await endpoints.lookingFor.closeMyRequest(owner.calls, id);
          refused(
            (await edit(owner, id, draft())).outcome,
            LookingForService.closedCannotChange,
          );
          final ranOut = await rawPost(
            owner,
            expiresAt: DateTime.now().toUtc().subtract(
              const Duration(minutes: 1),
            ),
          );
          refused(
            (await edit(owner, ranOut.id!, draft())).outcome,
            LookingForService.closedCannotChange,
          );
          final bad = await edit(owner, await posted(owner), draft(title: ''));
          invalid(bad.outcome, 'title', 'Say what you are looking for.');
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a student browses the board', () {
        late TestStudent owner;
        late TestStudent viewer;
        late TestStudent foreigner;
        late LookingForPost ranOut;
        late LookingForPost settledLongAgo;
        late LookingForPost ride;
        late LookingForPost tutor;

        setUpAll(() async {
          final college = await newCollege();
          owner = await makeStudent(sessionBuilder, collegeId: college.id);
          viewer = await makeStudent(sessionBuilder, collegeId: college.id);
          final base = DateTime.now().toUtc().subtract(const Duration(days: 9));
          // 53 plain open posts, one minute apart: newest first.
          await LookingForPost.db.insert(session, [
            for (var i = 0; i < 53; i++)
              LookingForPost(
                collegeId: college.id!,
                requesterId: owner.id,
                categoryId: itemCategory.id!,
                title: 'Thing $i',
                details: 'Plain.',
                createdAt: base.add(Duration(minutes: i)),
                expiresAt: base.add(Duration(days: 30, minutes: i)),
              ),
          ]);
          ride = await rawPost(
            owner,
            title: 'Ride to Monsey',
            details: 'Sunday, 100% flexible on time.',
            category: rides,
            createdAt: base.subtract(const Duration(days: 1)),
          );
          tutor = await rawPost(
            owner,
            title: 'Organic chemistry TUTOR',
            details: 'Two evenings a week.',
            category: serviceCategory,
            createdAt: base.subtract(const Duration(days: 1)),
          );
          // Never on the board: settled, closed, run out (open but past its expiry), another college's.
          settledLongAgo = await rawPost(
            owner,
            title: 'Hidden settled',
            status: LookingForStatus.settled,
            expiresAt: DateTime.now().toUtc().subtract(
              const Duration(days: 2),
            ),
          );
          await rawPost(
            owner,
            title: 'Hidden closed',
            status: LookingForStatus.expired,
          );
          ranOut = await rawPost(
            owner,
            title: 'Hidden ran out',
            expiresAt: DateTime.now().toUtc().subtract(
              const Duration(minutes: 5),
            ),
          );
          foreigner = await makeStudent(
            sessionBuilder,
            collegeId: (await newCollege()).id,
          );
          await rawPost(foreigner, title: 'Thing elsewhere');
        });

        test('then a page holds at most 50, newest first, and the cursor '
            'brings the rest with nothing twice and nothing hidden', () async {
          final first = await board(viewer, pageSize: 500);
          expect(first.items, hasLength(50));
          expect(first.items.first.title, 'Thing 52');
          expect(first.nextCursor, isNotNull);
          final second = await board(
            viewer,
            cursor: first.nextCursor,
            pageSize: 500,
          );
          expect(second.items, hasLength(5));
          expect(second.nextCursor, isNull);
          final all = [...first.items, ...second.items];
          expect(all.map((c) => c.id).toSet(), hasLength(55));
          final times = all.map((c) => c.createdAt).toList();
          for (var i = 1; i < times.length; i++) {
            expect(times[i].isAfter(times[i - 1]), isFalse);
          }
          final titles = all.map((c) => c.title);
          expect(titles.where((t) => t.startsWith('Hidden')), isEmpty);
          expect(titles, isNot(contains('Thing elsewhere')));
          expect(all.every((c) => c.status == LookingForStatus.open), isTrue);
        });

        test('then reading the board marks a post past its expiry expired, '
            'and leaves a settled one alone', () async {
          await board(viewer);
          expect((await reread(ranOut.id!)).status, LookingForStatus.expired);
          expect(
            (await reread(settledLongAgo.id!)).status,
            LookingForStatus.settled,
          );
        });

        test('then every word must be in the title or the details, capitals '
            'ignored, and a % is only itself', () async {
          expect(
            (await board(viewer, query: 'organic TUTOR')).items.single.id,
            tutor.id,
          );
          expect(
            (await board(viewer, query: 'chemistry evenings')).items.single.id,
            tutor.id,
          );
          expect((await board(viewer, query: 'chemistry ride')).items, isEmpty);
          expect(
            (await board(viewer, query: '100%')).items.single.id,
            ride.id,
          );
          expect((await board(viewer, query: '%')).items.single.id, ride.id);
          final long = await endpoints.lookingFor.searchRequests(
            viewer.calls,
            query: 'w' * 101,
            pageSize: 20,
          );
          invalid(
            long.outcome,
            'query',
            'A search is at most 100 characters.',
          );
        });

        test('then the kind chips filter by the category\'s board, with the '
            'request-only categories under services', () async {
          final items = await board(
            viewer,
            kind: CategoryKind.item,
            pageSize: 50,
          );
          expect(
            items.items.every((c) => c.categoryKind == CategoryKind.item),
            isTrue,
          );
          final services = await board(viewer, kind: CategoryKind.service);
          expect(services.items.map((c) => c.id), [tutor.id, ride.id]);
          final requestOnly = await board(viewer, kind: CategoryKind.request);
          expect(requestOnly.items.single.id, ride.id);
          final byCategory = await board(viewer, categoryId: rides.id);
          expect(byCategory.items.single.id, ride.id);
        });

        test('then each card carries what the board needs', () async {
          final card = (await board(viewer, query: 'monsey')).items.single;
          expect(card.title, 'Ride to Monsey');
          expect(card.details, 'Sunday, 100% flexible on time.');
          expect(card.budgetCents, 0);
          expect(card.categoryId, rides.id);
          expect(card.categoryKind, CategoryKind.request);
          expect(card.requesterId, owner.id);
          expect(card.requesterUsername, owner.row.username);
          expect(card.claimCount, 0);
          expect(card.createdAt, ride.createdAt);
          expect(card.expiresAt, ride.expiresAt);
        });

        test('then another college sees none of it', () async {
          final theirs = await board(foreigner, pageSize: 50);
          expect(theirs.items.map((c) => c.title), ['Thing elsewhere']);
          expect((await board(foreigner, query: 'monsey')).items, isEmpty);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when someone opens a post', () {
        late TestStudent owner;
        late TestStudent helper;
        late TestStudent second;
        late TestStudent bystander;
        late TestStudent foreigner;
        late TestStudent staff;
        late TestStudent developer;

        setUpAll(() async {
          final college = await newCollege();
          owner = await makeStudent(sessionBuilder, collegeId: college.id);
          helper = await makeStudent(sessionBuilder, collegeId: college.id);
          second = await makeStudent(sessionBuilder, collegeId: college.id);
          bystander = await makeStudent(sessionBuilder, collegeId: college.id);
          foreigner = await makeStudent(
            sessionBuilder,
            collegeId: (await newCollege()).id,
          );
          staff = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder, collegeId: college.id),
            StudentRole.college_staff,
          );
          developer = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder),
            StudentRole.developer,
          );
        });

        test('then an open post opens for its college, the claims show to '
            'the requester only, and nobody else gets in', () async {
          final id = await posted(owner);
          await claim(helper, id);
          final mine = (await open(owner, id)).request!;
          expect(mine.isMine, isTrue);
          expect(mine.claims, hasLength(1));
          expect(mine.claims!.single.claimantId, helper.id);
          expect(mine.claims!.single.claimantUsername, helper.row.username);
          expect(mine.request.claimCount, 1);
          final theirs = (await open(helper, id)).request!;
          expect(theirs.isMine, isFalse);
          expect(theirs.claimedByMe, isTrue);
          expect(theirs.claims, isNull);
          final looker = (await open(bystander, id)).request!;
          expect(looker.claimedByMe, isFalse);
          expect(looker.claims, isNull);
          expect(looker.request.status, LookingForStatus.open);

          refused(
            (await open(foreigner, id)).outcome,
            LookingForService.noLongerOnLcm,
          );
          final fresh = await makeStudent(
            sessionBuilder,
            onboarded: false,
            collegeId: owner.row.collegeId,
          );
          refused(
            (await open(fresh, id)).outcome,
            LookingForService.noLongerOnLcm,
          );
          refused(
            (await open(bystander, 1 << 30)).outcome,
            LookingForService.noLongerOnLcm,
          );
        });

        test('then a settled post opens for its requester, its claimers and '
            'staff only, and who it was settled with shows to the requester '
            'and that student only', () async {
          final id = await posted(owner);
          await claim(helper, id);
          await claim(second, id);
          final done = await settle(owner, id, helper.id, 5);
          expect(done.outcome.code, OutcomeCode.success);

          final mine = (await open(owner, id)).request!;
          expect(mine.request.status, LookingForStatus.settled);
          expect(mine.settledWithId, helper.id);
          expect(mine.settledWithUsername, helper.row.username);
          expect(mine.settledAt, isNotNull);
          expect(mine.claims, hasLength(2));

          final chosen = (await open(helper, id)).request!;
          expect(chosen.settledWithId, helper.id);
          expect(chosen.claims, isNull);

          final notChosen = (await open(second, id)).request!;
          expect(notChosen.claimedByMe, isTrue);
          expect(notChosen.settledWithId, isNull);
          expect(notChosen.settledWithUsername, isNull);

          refused(
            (await open(bystander, id)).outcome,
            LookingForService.noLongerOnLcm,
          );
          expect((await open(staff, id)).outcome.code, OutcomeCode.success);
          final dev = (await open(developer, id)).request!;
          expect(dev.settledWithId, isNull);
        });

        test('then a post past its expiry reads expired before any sweep and '
            'is closed to bystanders', () async {
          final ranOut = await rawPost(
            owner,
            expiresAt: DateTime.now().toUtc().subtract(
              const Duration(minutes: 1),
            ),
          );
          final mine = (await open(owner, ranOut.id!)).request!;
          expect(mine.request.status, LookingForStatus.expired);
          expect((await reread(ranOut.id!)).status, LookingForStatus.open);
          refused(
            (await open(bystander, ranOut.id!)).outcome,
            LookingForService.noLongerOnLcm,
          );
        });

        test('then a view scores once a day, and the requester\'s own does '
            'not count', () async {
          final id = await posted(owner, draft(categoryId: rides.id));
          await open(bystander, id);
          await open(bystander, id);
          await open(owner, id);
          final views = await LookingForView.db.find(
            session,
            where: (t) => t.postId.equals(id),
          );
          expect(views, hasLength(1));
          expect(views.single.studentId, bystander.id);
          expect(await interest(bystander.id, rides.id!), 1.0);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a student claims a post', () {
        late TestStudent owner;
        late TestStudent helper;
        late TestStudent foreigner;

        setUpAll(() async {
          final college = await newCollege();
          owner = await makeStudent(sessionBuilder, collegeId: college.id);
          helper = await makeStudent(sessionBuilder, collegeId: college.id);
          foreigner = await makeStudent(
            sessionBuilder,
            collegeId: (await newCollege()).id,
          );
        });

        Future<List<Notification>> notes(
          TestStudent who,
          NotificationKind kind,
          int subjectId,
          NotificationSubjectKind subjectKind,
        ) => Notification.db.find(
          session,
          where: (t) =>
              t.recipientId.equals(who.id) &
              t.kind.equals(kind) &
              t.subjectKind.equals(subjectKind) &
              t.subjectId.equals(subjectId),
        );

        test('then the message starts a chat about the post, the claim points '
            'at it, and the requester is told once', () async {
          final id = await posted(owner, draft(categoryId: serviceCategory.id));
          final result = await claim(helper, id, text: '  I can tutor you. ');
          expect(result.outcome.code, OutcomeCode.success);
          expect(result.postId, id);
          expect(result.message!.body, 'I can tutor you.');
          final conversation = (await Conversation.db.findById(
            session,
            result.conversationId!,
          ))!;
          expect(conversation.contextKind, ConversationContextKind.looking_for);
          expect(conversation.contextId, id);
          final claims = await BountyClaim.db.find(
            session,
            where: (t) => t.postId.equals(id),
          );
          expect(claims.single.claimantId, helper.id);
          expect(claims.single.messageId, result.message!.id);
          final told = await notes(
            owner,
            NotificationKind.bounty_claim,
            id,
            NotificationSubjectKind.looking_for,
          );
          expect(told.single.actorId, helper.id);
          expect(
            await notes(
              owner,
              NotificationKind.message,
              conversation.id!,
              NotificationSubjectKind.conversation,
            ),
            hasLength(1),
          );
          // A chat about the post scores the chat points in its category.
          expect(await interest(helper.id, serviceCategory.id!), 4.0);
          final card = (await board(
            helper,
            query: 'graphing',
          )).items.firstWhere((c) => c.id == id);
          expect(card.claimCount, 1);
        });

        test('then claiming again adds no claim and no notice; the text joins '
            'the same chat', () async {
          final id = await posted(owner);
          final first = await claim(helper, id);
          final again = await claim(helper, id, text: 'Still have it.');
          expect(again.outcome.code, OutcomeCode.success);
          expect(again.conversationId, first.conversationId);
          expect(
            await BountyClaim.db.count(
              session,
              where: (t) => t.postId.equals(id),
            ),
            1,
          );
          expect(
            await notes(
              owner,
              NotificationKind.bounty_claim,
              id,
              NotificationSubjectKind.looking_for,
            ),
            hasLength(1),
          );
          expect(
            await Message.db.count(
              session,
              where: (t) => t.conversationId.equals(first.conversationId!),
            ),
            2,
          );
        });

        test(
          'then a claim after an ordinary chat about the post reuses that '
          'chat, points at the new message and scores nothing more',
          () async {
            final id = await posted(owner, draft(categoryId: rides.id));
            final chat = await endpoints.chat.startConversation(
              helper.calls,
              ConversationContextKind.looking_for,
              id,
              'Is this still needed?',
              requestId(),
            );
            expect(chat.outcome.code, OutcomeCode.success);
            final scoreBefore = await UserCategoryInterest.db.findFirstRow(
              session,
              where: (t) =>
                  t.studentId.equals(helper.id) &
                  t.categoryId.equals(rides.id!),
            );
            expect(scoreBefore!.score, 4.0);
            final result = await claim(helper, id, text: 'I can drive you.');
            expect(result.outcome.code, OutcomeCode.success);
            expect(result.conversationId, chat.conversationId);
            final row = (await BountyClaim.db.findFirstRow(
              session,
              where: (t) => t.postId.equals(id),
            ))!;
            expect(row.messageId, result.message!.id);
            expect(row.messageId, isNot(chat.message!.id));
            final scoreAfter = await UserCategoryInterest.db.findFirstRow(
              session,
              where: (t) =>
                  t.studentId.equals(helper.id) &
                  t.categoryId.equals(rides.id!),
            );
            expect(scoreAfter!.score, scoreBefore.score);
            expect(scoreAfter.updatedAt, scoreBefore.updatedAt);
            expect(
              await Conversation.db.count(
                session,
                where: (t) =>
                    t.contextKind.equals(ConversationContextKind.looking_for) &
                    t.contextId.equals(id),
              ),
              1,
            );
          },
        );

        test('then a retry with the same request ID answers the same and '
            'sends nothing twice', () async {
          final id = await posted(owner);
          final rid = requestId();
          final first = await claim(helper, id, id: rid);
          final again = await claim(helper, id, id: rid);
          expect(again.message!.id, first.message!.id);
          expect(
            await Message.db.count(
              session,
              where: (t) => t.conversationId.equals(first.conversationId!),
            ),
            1,
          );
        });

        test('then another college, the requester, staff, a settled post, a '
            'closed one and one past its expiry are refused', () async {
          final id = await posted(owner);
          refused(
            (await claim(foreigner, id)).outcome,
            LookingForClaims.notOnYourBoard,
          );
          refused(
            (await claim(helper, 1 << 30)).outcome,
            LookingForClaims.notOnYourBoard,
          );
          refused(
            (await claim(owner, id)).outcome,
            LookingForClaims.ownRequest,
          );
          final staff = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder, collegeId: owner.row.collegeId),
            StudentRole.college_staff,
          );
          refused(
            (await claim(staff, id)).outcome,
            LookingForService.studentsOnly,
          );
          // A developer of the college is a student too, and claims like one.
          final developer = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder, collegeId: owner.row.collegeId),
            StudentRole.developer,
          );
          final byDeveloper = await claim(developer, id);
          expect(
            byDeveloper.outcome.code,
            OutcomeCode.success,
            reason: byDeveloper.outcome.reason,
          );

          final settled = await posted(owner);
          await claim(helper, settled);
          await settle(owner, settled, helper.id, 4);
          final newcomer = await makeStudent(
            sessionBuilder,
            collegeId: owner.row.collegeId,
          );
          refused(
            (await claim(newcomer, settled)).outcome,
            LookingForClaims.settledNoClaims(owner.row.username),
          );
          final closed = await posted(owner);
          await endpoints.lookingFor.closeMyRequest(owner.calls, closed);
          refused(
            (await claim(newcomer, closed)).outcome,
            LookingForClaims.closedNoClaims,
          );
          final ranOut = await rawPost(
            owner,
            expiresAt: DateTime.now().toUtc().subtract(
              const Duration(minutes: 1),
            ),
          );
          refused(
            (await claim(newcomer, ranOut.id!)).outcome,
            LookingForClaims.closedNoClaims,
          );
          expect(
            await BountyClaim.db.count(
              session,
              where: (t) =>
                  t.claimantId.inSet({newcomer.id, foreigner.id, staff.id}),
            ),
            0,
          );
          // An ordinary chat about a post past its expiry is refused too.
          final chat = await endpoints.chat.startConversation(
            newcomer.calls,
            ConversationContextKind.looking_for,
            ranOut.id!,
            'Hi',
            requestId(),
          );
          refused(chat.outcome, 'This is no longer available.');
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when the requester settles a post', () {
        late TestStudent owner;
        late TestStudent helper;
        late TestStudent other;
        late TestStudent staff;

        setUpAll(() async {
          final college = await newCollege();
          owner = await makeStudent(sessionBuilder, collegeId: college.id);
          helper = await makeStudent(sessionBuilder, collegeId: college.id);
          other = await makeStudent(sessionBuilder, collegeId: college.id);
          staff = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder, collegeId: college.id),
            StudentRole.college_staff,
          );
        });

        Future<int> claimed(TestStudent by) async {
          final id = await posted(owner);
          expect((await claim(by, id)).outcome.code, OutcomeCode.success);
          return id;
        }

        test('then the post is settled with the student, the rating is '
            'written and counted, and the student is told', () async {
          final id = await claimed(helper);
          final result = await settle(
            owner,
            id,
            helper.id,
            4,
            body: ' Quick. ',
          );
          expect(result.outcome.code, OutcomeCode.success);
          expect(result.ratingWritten, isTrue);
          expect(result.ratingNote, isNull);
          expect(result.request!.request.status, LookingForStatus.settled);
          expect(result.request!.settledWithId, helper.id);

          final row = await reread(id);
          expect(row.status, LookingForStatus.settled);
          expect(row.settledClaimantId, helper.id);
          expect(row.settledAt, isNotNull);

          final rating = (await Rating.db.findFirstRow(
            session,
            where: (t) => t.basedOnId.equals(id),
          ))!;
          expect(rating.ratedStudentId, helper.id);
          expect(rating.raterId, owner.id);
          expect(rating.basedOnKind, RatingBasisKind.looking_for);
          expect(rating.stars, 4);
          expect(rating.body, 'Quick.');
          final h = (await Student.db.findById(session, helper.id))!;
          expect(h.ratingSum, 4);
          expect(h.ratingCount, 1);

          final told = await Notification.db.find(
            session,
            where: (t) =>
                t.recipientId.equals(helper.id) &
                t.subjectKind.equals(NotificationSubjectKind.looking_for) &
                t.subjectId.equals(id),
            orderBy: (t) => t.id,
          );
          // The rating's notice (no actor, as every rating) and the settle's (naming the requester). Export F gave
          // the settle a kind of its own; until then it was saved as bounty_claim, one word for two events.
          expect(told.map((n) => n.kind), [
            NotificationKind.student_rated,
            NotificationKind.bounty_settled,
          ]);
          expect(told.first.actorId, isNull);
          expect(told.last.actorId, owner.id);
          // Off the board at once.
          expect(
            (await board(other, pageSize: 50)).items.map((c) => c.id),
            isNot(contains(id)),
          );
        });

        test('then a second settle finds no open post and changes '
            'nothing', () async {
          final second = await makeStudent(
            sessionBuilder,
            collegeId: owner.row.collegeId,
          );
          final id = await claimed(second);
          await settle(owner, id, second.id, 5);
          final before = await reread(id);
          final again = await settle(owner, id, second.id, 1);
          refused(again.outcome, LookingForClaims.alreadySettled);
          final after = await reread(id);
          expect(after.settledAt, before.settledAt);
          final rating = (await Rating.db.findFirstRow(
            session,
            where: (t) =>
                t.raterId.equals(owner.id) & t.ratedStudentId.equals(second.id),
          ))!;
          expect(rating.stars, 5);
        });

        test('then a student who did not claim it, missing stars and long '
            'text are refused field by field', () async {
          final id = await claimed(helper);
          invalid(
            (await settle(owner, id, other.id, 5)).outcome,
            'claimant',
            LookingForClaims.chooseHelper,
          );
          invalid(
            (await settle(owner, id, helper.id, null)).outcome,
            'stars',
            LookingForClaims.chooseStars,
          );
          invalid(
            (await settle(owner, id, helper.id, 6)).outcome,
            'stars',
            LookingForClaims.chooseStars,
          );
          invalid(
            (await settle(owner, id, helper.id, 3, body: 'z' * 301)).outcome,
            'body',
            'Keep the text to 300 characters.',
          );
          expect((await reread(id)).status, LookingForStatus.open);
        });

        test('then another student, a closed post and one past its expiry '
            'are refused', () async {
          final id = await claimed(helper);
          refused(
            (await settle(other, id, helper.id, 5)).outcome,
            LookingForClaims.onlyOwnerSettles,
          );
          refused(
            (await settle(owner, 1 << 30, helper.id, 5)).outcome,
            LookingForService.noLongerOnLcm,
          );
          await endpoints.lookingFor.closeMyRequest(owner.calls, id);
          refused(
            (await settle(owner, id, helper.id, 5)).outcome,
            LookingForClaims.closedCannotSettle,
          );
          final ranOut = await claimed(helper);
          await LookingForPost.db.updateRow(
            session,
            (await reread(ranOut)).copyWith(
              expiresAt: DateTime.now().toUtc().subtract(
                const Duration(minutes: 1),
              ),
            ),
            columns: (t) => [t.expiresAt],
          );
          refused(
            (await settle(owner, ranOut, helper.id, 5)).outcome,
            LookingForClaims.closedCannotSettle,
          );
          expect((await reread(ranOut)).status, LookingForStatus.open);
        });

        test(
          'then when staff removed the requester\'s earlier rating of the '
          'student, the post still settles with no stars and no rating',
          () async {
            final rater = await makeStudent(
              sessionBuilder,
              collegeId: owner.row.collegeId,
            );
            final rated = await makeStudent(
              sessionBuilder,
              collegeId: owner.row.collegeId,
            );
            Future<int> claimedFrom(TestStudent by) async {
              final id = await posted(rater);
              await claim(by, id);
              return id;
            }

            final first = await claimedFrom(rated);
            await settle(rater, first, rated.id, 1);
            final ratingId = (await Rating.db.findFirstRow(
              session,
              where: (t) =>
                  t.raterId.equals(rater.id) &
                  t.ratedStudentId.equals(rated.id),
            ))!.id!;
            final removed = await endpoints.admin.removeRating(
              staff.calls,
              ratingId,
              'Off topic',
            );
            expect(removed.outcome.code, OutcomeCode.success);

            final next = await claimedFrom(rated);
            final result = await settle(rater, next, rated.id, null);
            expect(result.outcome.code, OutcomeCode.success);
            expect(result.ratingWritten, isFalse);
            expect(
              result.ratingNote,
              'Staff removed your earlier rating of ${rated.row.username}, so '
              'settling adds no rating. Their reason: Off topic.',
            );
            expect((await reread(next)).status, LookingForStatus.settled);
            final rows = await Rating.db.find(
              session,
              where: (t) =>
                  t.raterId.equals(rater.id) &
                  t.ratedStudentId.equals(rated.id),
            );
            expect(rows, hasLength(1));
            expect(rows.single.removedAt, isNotNull);
            expect(rows.single.basedOnId, first);
            final r = (await Student.db.findById(session, rated.id))!;
            expect(r.ratingCount, 0);
          },
        );
      });

      // -----------------------------------------------------------------------------------------------------
      group('when the requester closes and renews posts', () {
        late TestStudent owner;
        late TestStudent other;

        setUpAll(() async {
          final college = await newCollege();
          owner = await makeStudent(sessionBuilder, collegeId: college.id);
          other = await makeStudent(sessionBuilder, collegeId: college.id);
        });

        Future<RequestResult> close(TestStudent who, int id) =>
            endpoints.lookingFor.closeMyRequest(who.calls, id);
        Future<RequestResult> renew(TestStudent who, int id) =>
            endpoints.lookingFor.renewMyRequest(who.calls, id);

        test('then closing writes the dashboard\'s closed state and renewing '
            'puts it back for 30 days from now', () async {
          final id = await posted(owner, draft(title: 'Mini fridge'));
          refused(
            (await close(other, id)).outcome,
            LookingForService.onlyOwnerTakesDown,
          );
          final closed = await close(owner, id);
          expect(closed.outcome.code, OutcomeCode.success);
          expect(closed.request!.request.status, LookingForStatus.expired);
          final row = await reread(id);
          expect(row.status, LookingForStatus.expired);
          expect(row.expiresAt, closeToNow(Duration.zero));
          expect((await board(other, query: 'fridge')).items, isEmpty);
          refused(
            (await close(owner, id)).outcome,
            LookingForService.alreadyClosed,
          );

          refused(
            (await renew(other, id)).outcome,
            LookingForService.onlyOwnerRenews,
          );
          final renewed = await renew(owner, id);
          expect(renewed.outcome.code, OutcomeCode.success);
          expect(renewed.request!.request.status, LookingForStatus.open);
          expect(
            (await reread(id)).expiresAt,
            closeToNow(const Duration(days: 30)),
          );
          expect((await board(other, query: 'fridge')).items.single.id, id);
        });

        test('then a post that ran out is closed before any sweep and can be '
            'renewed; a settled one cannot', () async {
          final ranOut = await rawPost(
            owner,
            title: 'Bike lock',
            expiresAt: DateTime.now().toUtc().subtract(
              const Duration(minutes: 1),
            ),
          );
          refused(
            (await close(owner, ranOut.id!)).outcome,
            LookingForService.alreadyClosed,
          );
          final renewed = await renew(owner, ranOut.id!);
          expect(renewed.request!.request.status, LookingForStatus.open);
          expect((await board(other, query: 'bike lock')).items, hasLength(1));

          final settled = await rawPost(
            owner,
            status: LookingForStatus.settled,
          );
          refused(
            (await renew(owner, settled.id!)).outcome,
            LookingForService.settledCannotRenew,
          );
        });

        test('then the Account list holds every post of mine in every state, '
            'newest first, with claim counts', () async {
          final me = await makeStudent(
            sessionBuilder,
            collegeId: owner.row.collegeId,
          );
          final base = DateTime.now().toUtc().subtract(const Duration(days: 3));
          final a = await rawPost(me, title: 'A', createdAt: base);
          final b = await rawPost(
            me,
            title: 'B',
            status: LookingForStatus.settled,
            createdAt: base.add(const Duration(hours: 1)),
          );
          final c = await rawPost(
            me,
            title: 'C',
            createdAt: base.add(const Duration(hours: 2)),
            expiresAt: DateTime.now().toUtc().subtract(
              const Duration(minutes: 1),
            ),
          );
          await claim(other, a.id!);
          final mine = await endpoints.lookingFor.listMyRequests(me.calls);
          expect(mine.outcome.code, OutcomeCode.success);
          expect(mine.items.map((x) => x.id), [c.id, b.id, a.id]);
          expect(mine.items.map((x) => x.status), [
            LookingForStatus.expired,
            LookingForStatus.settled,
            LookingForStatus.open,
          ]);
          expect(mine.items.last.claimCount, 1);
          // The list's sweep marked the run-out post.
          expect((await reread(c.id!)).status, LookingForStatus.expired);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a student presses post and LCM checks what it already has', () {
        late College college;
        late TestStudent seller;
        late TestStudent asker;
        late Map<String, int> listingId;
        late Map<String, int> serviceId;

        setUpAll(() async {
          college = await newCollege();
          seller = await makeStudent(sessionBuilder, collegeId: college.id);
          asker = await makeStudent(sessionBuilder, collegeId: college.id);
          final categories = {
            for (final c in await Category.db.find(session)) c.id!: c,
          };

          Future<Category> slug(String s) async =>
              categories.values.firstWhere((c) => c.slug == s);
          final calculators = await slug('calculators-study-supplies');
          final textbooks = await slug('textbooks');
          final laptops = await slug('laptops-desktops');
          final other = await slug('other');
          final listingRows = <(String, String, Category, ListingStatus)>[
            (
              'Graphing calculator TI-84',
              'Works, with cover.',
              calculators,
              ListingStatus.available,
            ),
            (
              'Calculator, scientific',
              'Casio.',
              calculators,
              ListingStatus.available,
            ),
            (
              'Calculus textbook',
              'Stewart 8th edition, for calculus one.',
              textbooks,
              ListingStatus.available,
            ),
            (
              'Textbooks bundle',
              'Calculus and chemistry textbooks.',
              textbooks,
              ListingStatus.available,
            ),
            (
              'Old laptop',
              'Runs a calculator app fine.',
              laptops,
              ListingStatus.available,
            ),
            (
              "Ram's horn shofar",
              'Blown once.',
              other,
              ListingStatus.available,
            ),
            ('Gemara set', 'Full set.', other, ListingStatus.available),
            (
              'Hidden calculator',
              'Taken down.',
              calculators,
              ListingStatus.unbrowsable,
            ),
            (
              'Course materials box',
              'Binders and pens.',
              textbooks,
              ListingStatus.available,
            ),
            ('Calculator stand', 'Wooden.', other, ListingStatus.available),

            (
              'Desk lamp',
              'Bright, good for studying calculus.',
              other,
              ListingStatus.available,
            ),
          ];
          final listings = await Listing.db.insert(session, [
            for (final (title, description, category, status) in listingRows)
              Listing(
                collegeId: college.id!,
                sellerId: seller.id,
                categoryId: category.id!,
                title: title,
                description: description,
                condition: ListingCondition.good,
                saleFormat: SaleFormat.free,
                status: status,
              ),
          ]);
          listingId = {for (final l in listings) l.title: l.id!};
          final tutoring = await slug('tutoring-lessons');
          final repair = await slug('tech-repair');
          final serviceRows = <(String, String, Category, ServiceStatus)>[
            (
              'Calculus tutoring',
              'Calc 1 and 2, any textbook.',
              tutoring,
              ServiceStatus.available,
            ),
            (
              'Math help',
              'Algebra through calculus.',
              tutoring,
              ServiceStatus.available,
            ),
            (
              'Laptop and calculator repair',
              'Screens, keys, batteries.',
              repair,
              ServiceStatus.available,
            ),
            (
              'Chemistry lessons',
              'Orgo and gen chem.',
              tutoring,
              ServiceStatus.available,
            ),
            (
              'Hidden calculus tutor',
              'Waiting.',
              tutoring,
              ServiceStatus.pending_review,
            ),
            (
              'Phone fixes',
              'Cracked screens fixed.',
              repair,
              ServiceStatus.available,
            ),
          ];
          final services = await Service.db.insert(session, [
            for (final (name, description, category, status) in serviceRows)
              Service(
                collegeId: college.id!,
                ownerId: seller.id,
                categoryId: category.id!,
                name: name,
                description: description,
                status: status,
              ),
          ]);
          serviceId = {for (final v in services) v.name: v.id!};
          // Another college's calculator never shows.
          final foreigner = await makeStudent(
            sessionBuilder,
            collegeId: (await newCollege()).id,
          );
          await Listing.db.insertRow(
            session,
            Listing(
              collegeId: foreigner.row.collegeId,
              sellerId: foreigner.id,
              categoryId: calculators.id!,
              title: 'Graphing calculator far away',
              description: '',
              condition: ListingCondition.good,
              saleFormat: SaleFormat.free,
            ),
          );
        });

        Future<FindAnswersResult> find(
          String title,
          String details,
          CategoryKind? kind, [
          TestStudent? who,
        ]) => endpoints.lookingFor.findAnswers(
          (who ?? asker).calls,
          title,
          details,
          kind,
        );

        List<String> shown(FindAnswersResult result) => [
          for (final a in result.answers)
            a.kind == AnswerTargetKind.listing
                ? 'item:${a.listing!.title}'
                : 'service:${a.service!.name}',
        ];

        test('then without an embedder a title must hold most of the request '
            'title\'s words, the kinds take turns, and the score is the share '
            'found', () async {
          // Both title words in the title: shown, the full share first, then by title.
          final calculator = await find(
            'Graphing calculator',
            'Need a TI-84 for calculus this term.',
            CategoryKind.item,
          );
          expect(shown(calculator), ['item:Graphing calculator TI-84']);
          expect(calculator.answers.single.score, 100);
          expect(calculator.answers.single.closeness, isNull);
          // One word of one: every calculator title, plurals folded; a service's category name counts.
          final calculators = await find('Calculators', 'Any kind', null);
          expect(shown(calculators), [
            'item:Calculator stand',
            'service:Laptop and calculator repair',
            'item:Calculator, scientific',
            'item:Graphing calculator TI-84',
          ]);
          final tutoring = await find(
            'Calculus tutoring',
            '',
            CategoryKind.service,
          );
          // "Calculus textbook" holds one of the two words: not enough.
          expect(shown(tutoring), ['service:Calculus tutoring']);
          // Words of the details never make a match by themselves, and little words are not words.
          final details = await find(
            'Ram horn',
            'calculator',
            CategoryKind.item,
          );
          expect(shown(details), ["item:Ram's horn shofar"]);
          expect((await find('The and for', 'a b c', null)).answers, isEmpty);
        });

        test('then the caller\'s own posts are never shown', () async {
          final own = await find(
            'Graphing calculator',
            '',
            CategoryKind.item,
            seller,
          );
          expect(own.answers, isEmpty);
          expect(listingId['Graphing calculator TI-84'], isNotNull);
          expect(serviceId['Calculus tutoring'], isNotNull);
        });

        test('then the rows come in the listings search\'s and the hub\'s '
            'shapes, from available posts of the college only', () async {
          final result = await find(
            'Graphing calculator',
            '',
            CategoryKind.item,
          );
          final listing = result.answers.first.listing!;
          expect(listing.title, 'Graphing calculator TI-84');
          expect(listing.categorySlug, 'calculators-study-supplies');
          expect(listing.status, ListingStatus.available);
          expect(listing.sellerId, seller.id);
          final titles = [
            for (final a in result.answers)
              if (a.listing != null) a.listing!.title,
          ];
          expect(titles, isNot(contains('Hidden calculator')));
          expect(titles, isNot(contains('Graphing calculator far away')));
          final service = (await find(
            'Calculator repair',
            '',
            CategoryKind.service,
          )).answers.first.service!;
          expect(service.name, 'Laptop and calculator repair');
          expect(service.ownerUsername, seller.row.username);
          expect(service.status, ServiceStatus.available);
        });

        test('then what was shown is recorded, and nothing when nothing was '
            'found', () async {
          final before = await AnswerCheck.db.count(session);
          final none = await find(
            'Zebra saddle',
            'Striped.',
            CategoryKind.item,
          );
          expect(none.answers, isEmpty);
          expect(none.checkId, isNull);
          expect(await AnswerCheck.db.count(session), before);

          final result = await find(
            'Graphing calculator',
            'Need a TI-84 for calculus.',
            CategoryKind.item,
          );
          final check = (await AnswerCheck.db.findById(
            session,
            result.checkId!,
          ))!;
          expect(check.studentId, asker.id);
          expect(check.collegeId, college.id);
          expect(check.wantsKind, CategoryKind.item);
          // The title's words only; the details are not searched by the word fallback.
          expect(check.words, ['graphing', 'calculator']);
          expect(check.engine, AnswerEngine.words);
          expect(check.bar, 0.6);
          expect(check.listingScores, [1.0]);
          expect(check.serviceScores, isEmpty);
          expect(check.listingIds, [
            for (final a in result.answers)
              if (a.listing != null) a.listing!.id,
          ]);
          expect(check.serviceIds, [
            for (final a in result.answers)
              if (a.service != null) a.service!.id,
          ]);
          expect(check.choice, isNull);
          expect(check.postId, isNull);
        });

        test('then the student\'s choice is stored, an answer not shown and '
            'another student\'s record are refused', () async {
          final result = await find(
            'Calculus tutoring',
            '',
            CategoryKind.service,
          );
          final id = result.checkId!;
          final shownService = result.answers
              .firstWhere((a) => a.kind == AnswerTargetKind.service)
              .service!
              .id;
          final opened = await endpoints.lookingFor.recordAnswerChoice(
            asker.calls,
            id,
            AnswerChoice.opened,
            targetKind: AnswerTargetKind.service,
            targetId: shownService,
          );
          expect(opened.outcome.code, OutcomeCode.success);
          var row = (await AnswerCheck.db.findById(session, id))!;
          expect(row.choice, AnswerChoice.opened);
          expect(row.choiceTargetKind, AnswerTargetKind.service);
          expect(row.choiceTargetId, shownService);
          expect(row.choiceAt, isNotNull);

          final wrong = await endpoints.lookingFor.recordAnswerChoice(
            asker.calls,
            id,
            AnswerChoice.messaged,
            targetKind: AnswerTargetKind.listing,
            targetId: shownService,
          );
          invalid(
            wrong.outcome,
            'targetId',
            'Choose one of the answers that were shown.',
          );
          final theirs = await endpoints.lookingFor.recordAnswerChoice(
            seller.calls,
            id,
            AnswerChoice.kept_editing,
          );
          refused(theirs.outcome, LookingForService.noSuchCheck);

          final kept = await endpoints.lookingFor.recordAnswerChoice(
            asker.calls,
            id,
            AnswerChoice.kept_editing,
          );
          expect(kept.outcome.code, OutcomeCode.success);
          row = (await AnswerCheck.db.findById(session, id))!;
          expect(row.choice, AnswerChoice.kept_editing);
          expect(row.choiceTargetId, isNull);
        });

        test('then posting with the record links it and says posted anyway; '
            'another student\'s record is refused', () async {
          final result = await find(
            'Graphing calculator',
            '',
            CategoryKind.item,
          );
          final posted = await create(
            asker,
            draft(),
            requestId(),
            result.checkId,
          );
          expect(posted.outcome.code, OutcomeCode.success);
          final row = (await AnswerCheck.db.findById(
            session,
            result.checkId!,
          ))!;
          expect(row.postId, posted.postId);
          expect(row.choice, AnswerChoice.posted_anyway);

          final theirs = await create(
            seller,
            draft(),
            requestId(),
            result.checkId,
          );
          invalid(
            theirs.outcome,
            'answerCheckId',
            LookingForService.noSuchCheck,
          );
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a developer deletes a student or a post', () {
        late TestStudent developer;

        setUpAll(() async {
          developer = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder),
            StudentRole.developer,
          );
        });

        test('then the student\'s request views and answer checks go with '
            'them', () async {
          final college = await newCollege();
          final gone = await makeStudent(sessionBuilder, collegeId: college.id);
          final stays = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final theirs = await posted(stays, draft(title: 'Bookshelf'));
          await open(gone, theirs);
          await Service.db.insertRow(
            session,
            Service(
              collegeId: college.id!,
              ownerId: stays.id,
              categoryId: serviceCategory.id!,
              name: 'Bookshelf building',
              description: 'Flat-pack help.',
              status: ServiceStatus.available,
            ),
          );
          final check = await endpoints.lookingFor.findAnswers(
            gone.calls,
            'Bookshelf',
            '',
            CategoryKind.item,
          );
          expect(check.checkId, isNotNull);
          final own = await create(
            gone,
            draft(title: 'Bookshelf'),
            requestId(),
            check.checkId,
          );
          await open(stays, own.postId!);
          await claim(gone, theirs);

          final report = await endpoints.admin.deleteStudent(
            developer.calls,
            gone.id,
            gone.row.username,
          );
          expect(report.outcome.code, OutcomeCode.success);
          final counted = {for (final c in report.counts) c.what: c.rows};
          expect(counted['answer checks'], 1);
          // Their own view of the other post, and the other student's view of their post.
          expect(counted['request views'], 2);
          expect(
            await LookingForView.db.count(
              session,
              where: (t) => t.studentId.equals(gone.id),
            ),
            0,
          );
          expect(
            await AnswerCheck.db.count(
              session,
              where: (t) => t.studentId.equals(gone.id),
            ),
            0,
          );
          expect(
            await BountyClaim.db.count(
              session,
              where: (t) => t.claimantId.equals(gone.id),
            ),
            0,
          );
        });

        test('then deleting a post takes its views and leaves the answer '
            'check, without the post', () async {
          final college = await newCollege();
          final asker = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final looker = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          await Service.db.insertRow(
            session,
            Service(
              collegeId: college.id!,
              ownerId: looker.id,
              categoryId: serviceCategory.id!,
              name: 'Piano lessons',
              description: 'Beginners.',
              status: ServiceStatus.available,
            ),
          );
          final check = await endpoints.lookingFor.findAnswers(
            asker.calls,
            'Piano',
            '',
            CategoryKind.service,
          );
          final id = (await create(
            asker,
            draft(title: 'Piano teacher'),
            requestId(),
            check.checkId,
          )).postId!;
          await open(looker, id);
          final report = await endpoints.admin.deleteRequest(
            developer.calls,
            id,
            'Piano teacher',
            reason: 'Not allowed here.',
          );
          expect(report.outcome.code, OutcomeCode.success);
          expect(
            await LookingForView.db.count(
              session,
              where: (t) => t.postId.equals(id),
            ),
            0,
          );
          final kept = (await AnswerCheck.db.findById(
            session,
            check.checkId!,
          ))!;
          expect(kept.postId, isNull);
          expect(await LookingForPost.db.findById(session, id), isNull);
        });
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
