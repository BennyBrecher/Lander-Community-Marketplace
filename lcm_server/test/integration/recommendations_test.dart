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
        (tx) => recommendations.addPoints(
          session,
          tx,
          studentId: studentId,
          categoryId: categoryId,
          points: points,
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
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
