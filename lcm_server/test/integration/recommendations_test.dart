// Interest scoring (SDD 4.7, table T-scoring): points add up per category and fade by half every 30 days.
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/recommendations/recommendations_service.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given a student with interest in a category',
    (sessionBuilder, endpoints) {
      const recommendations = RecommendationsService();
      late Session session;
      late int categoryId;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        categoryId = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('textbooks'),
        ))!.id!;
      });

      Future<double> score(int studentId) async =>
          (await UserCategoryInterest.db.findFirstRow(
            session,
            where: (t) =>
                t.studentId.equals(studentId) & t.categoryId.equals(categoryId),
          ))!.score;

      Future<void> add(int studentId, double points) => session.db.transaction(
        (tx) => recommendations.addPointsWith(
          session,
          tx,
          studentId: studentId,
          categoryId: categoryId,
          points: points,
          halfLifeSeconds: defaultInterestHalfLife.inSeconds,
        ),
      );

      test('when points are added again right away then they add up', () async {
        final student = await makeStudent(sessionBuilder);
        await add(student.id, conversationPoints);
        await add(student.id, bidPoints);
        expect(await score(student.id), closeTo(9, 0.01));
      });

      test('when the old score is 30 days old then half of it remains '
          'before the new points are added', () async {
        final student = await makeStudent(sessionBuilder);
        await UserCategoryInterest.db.insertRow(
          session,
          UserCategoryInterest(
            studentId: student.id,
            categoryId: categoryId,
            score: 8,
            updatedAt: DateTime.now().toUtc().subtract(
              const Duration(days: 30),
            ),
          ),
        );
        await add(student.id, conversationPoints);
        expect(await score(student.id), closeTo(8 * 0.5 + 4, 0.01));
      });

      test(
        'when two actions score at the same moment then both count',
        () async {
          final student = await makeStudent(sessionBuilder);
          await Future.wait([
            add(student.id, bookmarkPoints),
            add(student.id, bookmarkPoints),
          ]);
          expect(await score(student.id), closeTo(6, 0.01));
        },
      );

      test('when a bookmark, an accepted bid and a posted request are recorded '
          'then each adds its own points', () async {
        final student = await makeStudent(sessionBuilder);
        // Each rule is read before the transaction and handed in: no setting is read while one is open.
        final bidRules = await recommendations.bidRulesNow(session);
        final bookmarkRules = await recommendations.bookmarkRulesNow(session);
        final postRules = await recommendations.requestPostRulesNow(session);
        await session.db.transaction((tx) async {
          await recommendations.recordBookmark(
            session,
            tx,
            studentId: student.id,
            categoryId: categoryId,
            rules: bookmarkRules,
          );
          await recommendations.addPointsWith(
            session,
            tx,
            studentId: student.id,
            categoryId: categoryId,
            points: bidRules.points,
            halfLifeSeconds: bidRules.halfLifeSeconds,
          );
          await recommendations.recordRequestPost(
            session,
            tx,
            studentId: student.id,
            categoryId: categoryId,
            rules: postRules,
          );
        });
        expect(
          await score(student.id),
          closeTo(bookmarkPoints + bidPoints + requestPostPoints, 0.01),
        );
      });

      test('when a chat starts about a service or a Looking For post '
          'then its category gets the chat points', () async {
        final owner = await makeStudent(sessionBuilder);
        final college = await lander(session);
        final service = await Service.db.insertRow(
          session,
          Service(
            collegeId: college.id!,
            ownerId: owner.id,
            categoryId: categoryId,
            name: 'Book binding',
            description: 'Spiral and hard cover.',
            status: ServiceStatus.available,
          ),
        );
        final post = await LookingForPost.db.insertRow(
          session,
          LookingForPost(
            collegeId: college.id!,
            requesterId: owner.id,
            categoryId: categoryId,
            title: 'Calculus textbook',
            details: 'Stewart, any edition.',
            expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
          ),
        );

        final customer = await makeStudent(sessionBuilder);
        final aboutService = await endpoints.chat.startConversation(
          customer.calls,
          ConversationContextKind.service,
          service.id!,
          'Do you bind by Thursday?',
          requestId(),
        );
        expect(aboutService.outcome.code, OutcomeCode.success);
        expect(await score(customer.id), closeTo(conversationPoints, 0.01));

        final helper = await makeStudent(sessionBuilder);
        final aboutPost = await endpoints.chat.startConversation(
          helper.calls,
          ConversationContextKind.looking_for,
          post.id!,
          'I have one you can have.',
          requestId(),
        );
        expect(aboutPost.outcome.code, OutcomeCode.success);
        expect(await score(helper.id), closeTo(conversationPoints, 0.01));
      });

      test('when a student opens a service twice in a day then one view row '
          'is saved and the view point is added once', () async {
        final owner = await makeStudent(sessionBuilder);
        final service = await Service.db.insertRow(
          session,
          Service(
            collegeId: owner.row.collegeId,
            ownerId: owner.id,
            categoryId: categoryId,
            name: 'Essay proofreading',
            description: 'Two pages a night.',
            status: ServiceStatus.available,
          ),
        );
        final visitor = await makeStudent(sessionBuilder);
        Future<bool> open() => recommendations.recordServiceView(
          session,
          studentId: visitor.id,
          serviceId: service.id!,
          categoryId: categoryId,
        );
        expect(await open(), isTrue);
        expect(await open(), isFalse);
        final rows = await ServiceView.db.find(
          session,
          where: (t) => t.serviceId.equals(service.id!),
        );
        expect(rows, hasLength(1));
        expect(rows.single.studentId, visitor.id);
        final now = DateTime.now().toUtc();
        expect(
          rows.single.viewedOn,
          DateTime.utc(now.year, now.month, now.day),
        );
        expect(await score(visitor.id), closeTo(viewPoints, 0.01));
      });

      test('when interests are read then each score is faded to today first, '
          'so a recent interest outranks an older, larger one', () async {
        final student = await makeStudent(sessionBuilder);
        final other = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.notEquals('textbooks'),
          orderBy: (t) => t.id,
        ))!.id!;
        final now = DateTime.now().toUtc();
        await UserCategoryInterest.db.insert(session, [
          // Stored as 10, but untouched for two half-lives: worth 2.5 today.
          UserCategoryInterest(
            studentId: student.id,
            categoryId: categoryId,
            score: 10,
            updatedAt: now.subtract(const Duration(days: 60)),
          ),
          UserCategoryInterest(
            studentId: student.id,
            categoryId: other,
            score: 4,
            updatedAt: now,
          ),
        ]);

        final top = await recommendations.topCategories(
          session,
          studentId: student.id,
        );
        expect(top.map((i) => i.categoryId), [other, categoryId]);
        expect(top[0].score, closeTo(4, 0.01));
        expect(top[1].score, closeTo(2.5, 0.01));

        final one = await recommendations.topCategories(
          session,
          studentId: student.id,
          limit: 1,
        );
        expect(one.single.categoryId, other);
      });

      test(
        'when a student has done nothing then they have no interests',
        () async {
          final student = await makeStudent(sessionBuilder);
          expect(
            await recommendations.topCategories(session, studentId: student.id),
            isEmpty,
          );
        },
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
