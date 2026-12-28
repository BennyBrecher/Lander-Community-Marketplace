// Names saved under a former name, put right at every start (export F addendum, A2; the review's D2 and D4). The
// build before majors became data saves a major as plain text and offers the old eleven, so going back to it for a
// while leaves students under names the list only remembers. The next start of this build moves them to the present
// name, leaves the list itself alone, and says in one line how many it moved.
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/shared/schema_extras.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'cleanup_support.dart';
import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

const _merged = 'Management/Marketing';

void main() {
  withServerpod(
    'Given the starting list, already seeded',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent developer;
      late TestStudent student;
      late TestStudent second;
      final lines = HousekeeperLines();

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
      });

      setUp(() async {
        resetRateLimits();
        await session.db.unsafeExecute('UPDATE listing SET majors = NULL');
        await Major.db.deleteWhere(session, where: (t) => t.id.notEquals(0));
        await SchemaExtras.apply(session);
        student = await makeStudent(sessionBuilder);
        second = await makeStudent(sessionBuilder);
        await session.db.unsafeExecute('UPDATE student SET major = NULL');
        lines.listen();
      });
      tearDown(lines.stop);

      /// What the build before this one writes: the text, held against no list.
      Future<void> saveMajor(TestStudent who, String major) =>
          Student.db.updateById(
            session,
            who.id,
            columnValues: (t) => [t.major(major)],
          );

      Future<String?> majorOf(TestStudent who) async =>
          (await Student.db.findById(session, who.id))!.major;

      /// A listing of [student]'s with [majors], saved past every check.
      Future<int> listed(List<String> majors) async {
        final created = await endpoints.listings.createListing(
          student.calls,
          fixedDraft(title: 'Atlas'),
          requestId(),
        );
        final id = created.listingId!;
        await Listing.db.updateById(
          session,
          id,
          columnValues: (t) => [t.majors(majors)],
        );
        return id;
      }

      Future<List<String>?> majorsOf(int listingId) async =>
          (await Listing.db.findById(session, listingId))!.majors;

      Future<int> idOf(String name) async => (await Major.db.findFirstRow(
        session,
        where: (t) => t.name.equals(name),
      ))!.id!;

      Future<List<String>> list() async => [
        for (final row in await Major.db.find(session, orderBy: (t) => t.id))
          '$row',
      ];

      Future<void> nextStart() => SchemaExtras.apply(session);

      test('A2.28: when a student was saved under a former name after the list '
          'was seeded then the next start gives them the name in use, and the '
          'Majors page counts them', () async {
        await saveMajor(student, 'Marketing');

        await nextStart();

        expect(await majorOf(student), _merged);
        final page = await endpoints.admin.listMajorsAdmin(developer.calls);
        expect(page.outcome.code, OutcomeCode.success);
        expect(
          page.majors.singleWhere((row) => row.name == _merged).students,
          1,
        );
      });

      test('A2.29: when a developer renamed and merged majors then the next '
          'start moves whoever was saved under any of the old names since, '
          'and the list stays as it is', () async {
        final renamed = await endpoints.admin.updateMajor(
          developer.calls,
          await idOf('Biology'),
          'Life Sciences',
        );
        expect(renamed.outcome.code, OutcomeCode.success);
        final merged = await endpoints.admin.mergeMajor(
          developer.calls,
          await idOf('Finance'),
          await idOf('Accounting'),
        );
        expect(merged.outcome.code, OutcomeCode.success);
        await saveMajor(student, 'Biology');
        await saveMajor(second, 'Finance');
        final tagged = await listed([
          'Finance',
          'Speech Pathology',
          'Biology',
          'Accounting',
        ]);
        final before = await list();

        await nextStart();

        expect(await majorOf(student), 'Life Sciences');
        expect(await majorOf(second), 'Accounting');
        expect(await majorsOf(tagged), [
          'Accounting',
          'Speech Pathology',
          'Life Sciences',
        ]);
        expect(await list(), before);
      });

      test('A2.30: when the major that remembers a former name is retired then '
          'a start leaves that name alone, and moves it once the major is '
          'offered again', () async {
        Future<void> retire(bool retired) async {
          final answer = await endpoints.admin.setMajorRetired(
            developer.calls,
            await idOf(_merged),
            retired,
          );
          expect(answer.outcome.code, OutcomeCode.success);
        }

        await retire(true);
        await saveMajor(student, 'Marketing');
        final tagged = await listed(['Marketing', 'Biology']);

        await nextStart();
        expect(await majorOf(student), 'Marketing');
        expect(await majorsOf(tagged), ['Marketing', 'Biology']);
        expect(lines.said, isEmpty);

        await retire(false);
        await nextStart();
        expect(await majorOf(student), _merged);
        expect(await majorsOf(tagged), [_merged, 'Biology']);
      });

      test('A2.31: when a start meets a rename under way then it waits for it '
          'and neither ends the other, and everybody reads the new '
          'name', () async {
        await saveMajor(student, _merged);
        await saveMajor(second, 'Marketing');
        final tagged = await listed([_merged]);
        final merged = await idOf(_merged);
        // The rename waits at the student, and still has a listing to write.
        final held = await holdRow(session, 'student', student.id);
        addTearDown(held.release);
        final renamed = endpoints.admin.updateMajor(
          developer.calls,
          merged,
          'Business',
        );
        await waitForLockWaiters(session, 1);
        final started = nextStart();
        await Future.any([started, waitForLockWaiters(session, 2)]);
        await held.release();

        expect((await renamed).outcome.code, OutcomeCode.success);
        await started;
        expect(await majorOf(student), 'Business');
        expect(await majorOf(second), 'Business');
        expect(await majorsOf(tagged), ['Business']);
      });

      test('A2.32: when a rename comes while a start is moving former names '
          'then it waits for the start, and nobody is left under the name just '
          'replaced', () async {
        await saveMajor(student, 'Marketing');
        final merged = await idOf(_merged);
        // The start has read the list, and waits at the student.
        final held = await holdRow(session, 'student', student.id);
        addTearDown(held.release);
        final started = nextStart();
        await waitForLockWaiters(session, 1);
        final renamed = endpoints.admin.updateMajor(
          developer.calls,
          merged,
          'Business',
        );
        await Future.any([renamed, waitForLockWaiters(session, 2)]);
        await held.release();

        await started;
        expect((await renamed).outcome.code, OutcomeCode.success);
        expect(await majorOf(student), 'Business');
      });

      test('A2.33: when the first start moves two students and one listing '
          'then it prints one line with the two counts, and the next start '
          'prints nothing', () async {
        await saveMajor(student, 'Business Management');
        await saveMajor(second, 'Marketing');
        // Under both old names, and one listing all the same.
        await listed(['Business Management', 'Marketing']);
        await Major.db.deleteWhere(session, where: (t) => t.id.notEquals(0));

        await nextStart();
        expect(lines.said, [
          'LCM majors: moved 2 students and 1 listing from a former name to '
              'the present one.',
        ]);

        lines.said.clear();
        await nextStart();
        expect(lines.said, isEmpty);
        expect(lines.complained, isEmpty);
      });

      test('A2.34: when a start moves students or listings alone then the line '
          'names both counts, one of each as a single', () async {
        await saveMajor(student, 'Marketing');
        await nextStart();
        await listed(['Marketing']);
        await listed(['Business Management']);
        await nextStart();
        expect(lines.said, [
          'LCM majors: moved 1 student and 0 listings from a former name to '
              'the present one.',
          'LCM majors: moved 0 students and 2 listings from a former name to '
              'the present one.',
        ]);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
