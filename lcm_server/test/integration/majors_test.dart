// The list of majors as data (export F addendum, A2): the starting list and what the first start rewrites, the six
// changes of the dashboard's Majors page with every refusal, settling a name when a profile or a listing is saved,
// and a rename or a merge that meets a save.
import 'package:lcm_server/src/accounts/major_seed.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/shared/schema_extras.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

const _nine = [
  'Accounting',
  'Biology',
  'Computer Science',
  'Education',
  'Finance',
  'Management/Marketing',
  'Mathematics',
  'Political Science',
  'Psychology',
];

const _merged = 'Management/Marketing';
const _notOnTheList = 'That major is not on the list. Pick one from the list.';
const _pickFromTheList = 'Pick majors from the list.';

void main() {
  withServerpod(
    'Given a fresh database',
    (sessionBuilder, endpoints) {
      test('A2.1: when the server starts then the nine majors are there, in '
          'order, and the merged one remembers its two old names', () async {
        final session = sessionBuilder.build();
        await SchemaExtras.ensure(session);
        final rows = await Major.db.find(
          session,
          orderBy: (t) => t.sortOrder,
        );
        expect(rows.map((m) => m.name), _nine);
        expect(rows.map((m) => m.name), majorSeed.map((m) => m.name));
        expect(rows.every((m) => m.retiredAt == null), isTrue);
        for (final row in rows) {
          expect(
            row.formerNames,
            row.name == _merged
                ? ['Business Management', 'Marketing']
                : <String>[],
            reason: row.name,
          );
        }

        // A second start adds nothing.
        await SchemaExtras.apply(session);
        expect(
          (await Major.db.find(session, orderBy: (t) => t.sortOrder)).map(
            (m) => m.toString(),
          ),
          rows.map((m) => m.toString()),
        );
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );

  withServerpod(
    'Given the starting list, a developer and a few students',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent developer;
      late TestStudent staff;
      late TestStudent student;
      late TestStudent seller;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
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

      // Every test starts with the nine as they were seeded and with nobody under any major.
      setUp(() async {
        resetRateLimits();
        await session.db.unsafeExecute('UPDATE student SET major = NULL');
        await session.db.unsafeExecute('UPDATE listing SET majors = NULL');
        await Major.db.deleteWhere(session, where: (t) => t.id.notEquals(0));
        await SchemaExtras.apply(session);
        await AdminAudit.db.deleteWhere(
          session,
          where: (t) => t.action.like('major.%'),
        );
        student = await makeStudent(sessionBuilder);
        seller = await makeStudent(sessionBuilder);
        await session.db.unsafeExecute('UPDATE student SET major = NULL');
      });

      Future<Major?> named(String name) =>
          Major.db.findFirstRow(session, where: (t) => t.name.equals(name));

      Future<int> idOf(String name) async => (await named(name))!.id!;

      Future<List<String>> names() async => [
        for (final row in await Major.db.find(
          session,
          orderBy: (t) => t.sortOrder,
        ))
          row.name,
      ];

      Future<List<AdminAudit>> lines() => AdminAudit.db.find(
        session,
        where: (t) => t.action.like('major.%'),
        orderBy: (t) => t.id,
      );

      Future<void> saveMajor(TestStudent who, String? major) =>
          Student.db.updateById(
            session,
            who.id,
            columnValues: (t) => [t.major(major)],
          );

      Future<String?> majorOf(TestStudent who) async =>
          (await Student.db.findById(session, who.id))!.major;

      /// A listing with [majors], saved past every check.
      Future<int> listed(List<String>? majors, {double daysOld = 0}) async {
        final category = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('textbooks'),
        ))!;
        final at = DateTime.now().toUtc().subtract(
          Duration(minutes: (daysOld * Duration.minutesPerDay).round()),
        );
        return (await Listing.db.insertRow(
          session,
          Listing(
            collegeId: seller.row.collegeId,
            sellerId: seller.id,
            categoryId: category.id!,
            title: 'Atlas',
            description: '',
            condition: ListingCondition.good,
            saleFormat: SaleFormat.fixed,
            priceCents: 2500,
            majors: majors,
            createdAt: at,
            updatedAt: at,
          ),
        )).id!;
      }

      Future<List<String>?> majorsOf(int listingId) async =>
          (await Listing.db.findById(session, listingId))!.majors;

      ListingDraft draft(List<String>? majors) =>
          fixedDraft(title: 'Atlas').copyWith(majors: majors);

      Future<CreateListingResult> post(
        List<String>? majors, {
        String? request,
      }) => endpoints.listings.createListing(
        seller.calls,
        draft(majors),
        request ?? requestId(),
      );

      Future<ListingResult> edit(int id, List<String>? majors) =>
          endpoints.listings.updateMyListing(seller.calls, id, draft(majors));

      Future<AccountResult> pick(TestStudent who, String major) => endpoints
          .account
          .updateMyProfile(who.calls, major: major, removeAvatar: false);

      Future<AdminMajorsResult> rename(String from, String to) async =>
          endpoints.admin.updateMajor(developer.calls, await idOf(from), to);

      Future<AdminMajorsResult> retire(
        String name, [
        bool retired = true,
      ]) async => endpoints.admin.setMajorRetired(
        developer.calls,
        await idOf(name),
        retired,
      );

      Future<AdminMajorsResult> merge(String from, String into) async =>
          endpoints.admin.mergeMajor(
            developer.calls,
            await idOf(from),
            await idOf(into),
          );

      void refused(Outcome outcome, String? field, String reason) {
        expect(outcome.reason, reason);
        expect(outcome.field, field);
        expect(
          outcome.code,
          field == null ? OutcomeCode.forbidden : OutcomeCode.invalid_input,
        );
      }

      // -----------------------------------------------------------------------------------------------------
      // The first start
      // -----------------------------------------------------------------------------------------------------

      test('A2.2 (M1): when the first start finds students and listings under '
          'the two merged names then they read the new one, a listing with '
          'both has it once, and nothing else is touched', () async {
        final second = await makeStudent(sessionBuilder);
        final demo = await makeStudent(sessionBuilder);
        final gone = await makeStudent(sessionBuilder);
        await saveMajor(student, 'Business Management');
        await saveMajor(second, 'Marketing');
        await saveMajor(demo, 'Demo seller');
        await saveMajor(gone, 'Speech Pathology');
        final both = await listed([
          'Finance',
          'Marketing',
          'Biology',
          'Business Management',
        ], daysOld: 3);
        final other = await listed(['Speech Pathology', 'Marketing Research']);
        final none = await listed(null);
        final before = (await Listing.db.findById(session, both))!.updatedAt;

        await Major.db.deleteWhere(session, where: (t) => t.id.notEquals(0));
        await SchemaExtras.apply(session);

        expect(await names(), _nine);
        expect(await majorOf(student), _merged);
        expect(await majorOf(second), _merged);
        expect(await majorOf(demo), 'Demo seller');
        expect(await majorOf(gone), 'Speech Pathology');
        expect(await majorOf(seller), isNull);
        expect(await majorsOf(both), ['Finance', _merged, 'Biology']);
        expect(await majorsOf(other), [
          'Speech Pathology',
          'Marketing Research',
        ]);
        expect(await majorsOf(none), isNull);
        expect(
          (await Listing.db.findById(session, both))!.updatedAt,
          before,
        );
      });

      test('A2.3: when a developer changed the list then the next start leaves '
          'it as it is, with no name brought back', () async {
        await rename('Biology', 'Life Sciences');
        await merge('Finance', 'Accounting');
        await retire('Education');
        await endpoints.admin.addMajor(developer.calls, 'Physics');
        final before = await Major.db.find(session, orderBy: (t) => t.id);

        await SchemaExtras.apply(session);

        final after = await Major.db.find(session, orderBy: (t) => t.id);
        expect(after.map((m) => '$m'), before.map((m) => '$m'));
        expect(await names(), hasLength(9));
        expect(await named('Biology'), isNull);
        expect(await named('Finance'), isNull);
      });

      // -----------------------------------------------------------------------------------------------------
      // Who may do what
      // -----------------------------------------------------------------------------------------------------

      test('A2.4: when a student, a staff member or a developer without the '
          'second key calls any Majors action then it is refused and nothing '
          'changes', () async {
        final oneKey = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
          withToken: false,
        );
        final biology = await idOf('Biology');
        final finance = await idOf('Finance');
        for (final who in [student, staff, oneKey]) {
          final admin = endpoints.admin;
          final answers = [
            await admin.listMajorsAdmin(who.calls),
            await admin.addMajor(who.calls, 'Physics'),
            await admin.updateMajor(who.calls, biology, 'Life Sciences'),
            await admin.reorderMajors(who.calls, [finance, biology]),
            await admin.setMajorRetired(who.calls, biology, true),
            await admin.mergeMajor(who.calls, biology, finance),
          ];
          for (final answer in answers) {
            expect(answer.outcome.code, OutcomeCode.forbidden);
            expect(answer.majors, isEmpty);
          }
        }
        expect(await names(), _nine);
        expect((await named('Biology'))!.retiredAt, isNull);
        expect(await lines(), isEmpty);
      });

      test('A2.5: when a student still in the wizard asks for the list then '
          'they get every major in order, the retired one marked', () async {
        await retire('Education');
        final newcomer = await makeStudent(sessionBuilder, onboarded: false);
        final answer = await endpoints.account.listMajors(newcomer.calls);
        expect(answer.outcome.code, OutcomeCode.success);
        expect(answer.majors.map((m) => m.name), _nine);
        expect(answer.majors.where((m) => m.retired).map((m) => m.name), [
          'Education',
        ]);
        expect(
          answer.majors.singleWhere((m) => m.name == _merged).formerNames,
          [
            'Business Management',
            'Marketing',
          ],
        );

        final stranger = await endpoints.account.listMajors(
          signedInAs(sessionBuilder, newUserId()),
        );
        expect(stranger.outcome.code, OutcomeCode.forbidden);
        expect(stranger.majors, isEmpty);
      });

      // -----------------------------------------------------------------------------------------------------
      // The six changes
      // -----------------------------------------------------------------------------------------------------

      test('A2.6: when the page is read then each major comes with its '
          'students, closed accounts left out, and its listings', () async {
        final closed = await makeStudent(sessionBuilder);
        await saveMajor(student, 'Biology');
        await saveMajor(seller, 'Biology');
        await saveMajor(closed, 'Biology');
        await Student.db.updateById(
          session,
          closed.id,
          columnValues: (t) => [t.deletedAt(DateTime.now().toUtc())],
        );
        await listed(['Biology', 'Finance']);
        await listed(['Finance']);
        await listed(null);
        final page = await endpoints.admin.listMajorsAdmin(developer.calls);
        expect(page.outcome.code, OutcomeCode.success);
        expect(page.majors.map((m) => m.name), _nine);
        expect(
          {
            for (final m in page.majors)
              if (m.students + m.listings > 0) m.name: (m.students, m.listings),
          },
          {'Biology': (2, 1), 'Finance': (0, 2)},
        );
        expect(await lines(), isEmpty);
      });

      test('A2.7: when a major is added then it goes last with one log line, '
          'and a bad name or one in use is refused', () async {
        final added = await endpoints.admin.addMajor(
          developer.calls,
          '  Jewish \n  Studies ',
        );
        expect(added.outcome.code, OutcomeCode.success);
        expect(added.majors.map((m) => m.name), [..._nine, 'Jewish Studies']);
        final line = (await lines()).single;
        expect(line.action, 'major.add');
        expect(line.targetKind, 'major');
        expect(line.targetId, added.majors.last.id);
        expect(line.detail, 'Added the major "Jewish Studies".');

        for (final (name, reason) in [
          ('x', 'A major name is 2 to 60 characters.'),
          ('  x  ', 'A major name is 2 to 60 characters.'),
          ('\u0000\u0007', 'A major name is 2 to 60 characters.'),
          ('x' * 61, 'A major name is 2 to 60 characters.'),
          ('-- / --', 'A major name needs a letter or a digit.'),
          ('jewish STUDIES', 'A major already has that name.'),
        ]) {
          final answer = await endpoints.admin.addMajor(developer.calls, name);
          refused(answer.outcome, 'name', reason);
          expect(answer.majors, isEmpty);
        }
        expect(await names(), [..._nine, 'Jewish Studies']);
        expect(await lines(), hasLength(1));

        // The longest name fits everywhere a major is saved.
        await endpoints.admin.addMajor(developer.calls, 'x' * 60);
        expect((await pick(student, 'x' * 60)).account!.major, 'x' * 60);
      });

      test('A2.8: when a former name is added as a major of its own then the '
          'other major forgets it, and whoever picks it gets it', () async {
        await endpoints.admin.addMajor(developer.calls, 'Marketing');
        expect((await named(_merged))!.formerNames, ['Business Management']);
        expect((await pick(student, 'Marketing')).account!.major, 'Marketing');
        expect(
          (await pick(seller, 'Business Management')).account!.major,
          _merged,
        );
      });

      test('A2.9 (M2): when a major is renamed then its students and listings '
          'follow, the old name is remembered, and the log counts them '
          'without a name', () async {
        await saveMajor(student, 'Biology');
        await saveMajor(seller, 'Finance');
        final tagged = await listed(['Finance', 'Biology', 'Education']);
        final before = (await Listing.db.findById(session, tagged))!.updatedAt;
        final answer = await rename('Biology', ' Life  Sciences ');
        expect(answer.outcome.code, OutcomeCode.success);
        final row = answer.majors[1];
        expect(row.name, 'Life Sciences');
        expect(row.formerNames, ['Biology']);
        expect((row.students, row.listings), (1, 1));
        expect(await majorOf(student), 'Life Sciences');
        expect(await majorOf(seller), 'Finance');
        expect(await majorsOf(tagged), [
          'Finance',
          'Life Sciences',
          'Education',
        ]);
        expect(
          (await Listing.db.findById(session, tagged))!.updatedAt,
          before,
        );
        final line = (await lines()).single;
        expect(line.action, 'major.update');
        expect(line.targetId, row.id);
        expect(
          line.detail,
          'Renamed the major "Biology" to "Life Sciences": 1 student and '
          '1 listing rewritten.',
        );

        // The same name again changes nothing and writes no line.
        expect(
          (await rename('Life Sciences', 'Life Sciences')).outcome.code,
          OutcomeCode.success,
        );
        expect(await lines(), hasLength(1));

        // Only the capitals: allowed, and the old spelling is still understood.
        await rename('Life Sciences', 'Life sciences');
        expect(
          (await pick(seller, 'Life Sciences')).account!.major,
          'Life sciences',
        );
        // Back to the first name: the name in use is not its own former name.
        await rename('Life sciences', 'Biology');
        expect((await named('Biology'))!.formerNames, [
          'Life Sciences',
          'Life sciences',
        ]);
        expect(await majorOf(student), 'Biology');
      });

      test('A2.10: when a rename breaks a name rule then it is refused in '
          'words and nothing is rewritten', () async {
        await saveMajor(student, 'Biology');
        refused(
          (await rename('Biology', 'FINANCE')).outcome,
          'name',
          'A major already has that name.',
        );
        refused(
          (await rename('Biology', '?')).outcome,
          'name',
          'A major name is 2 to 60 characters.',
        );
        refused(
          (await rename('Biology', '??')).outcome,
          'name',
          'A major name needs a letter or a digit.',
        );
        refused(
          (await endpoints.admin.updateMajor(
            developer.calls,
            999999,
            'Physics',
          )).outcome,
          null,
          'No such major.',
        );
        expect(await names(), _nine);
        expect(await majorOf(student), 'Biology');
        expect(await lines(), isEmpty);

        // Another major's former name may be taken; that major forgets it.
        await rename('Biology', 'marketing');
        expect((await named(_merged))!.formerNames, ['Business Management']);
      });

      test('A2.11: when the list is given whole then it is saved in that '
          'order, and any other list is refused', () async {
        final ids = [for (final name in _nine) await idOf(name)];
        final turned = ids.reversed.toList();
        final answer = await endpoints.admin.reorderMajors(
          developer.calls,
          turned,
        );
        expect(answer.majors.map((m) => m.name), _nine.reversed);
        final line = (await lines()).single;
        expect(line.action, 'major.reorder');
        expect(
          line.detail,
          'Reordered 9 majors: ${_nine.reversed.join(', ')}.',
        );
        for (final wrong in [
          <int>[],
          ids.sublist(1),
          [...ids, ids.first],
          [...ids.sublist(1), ids[1]],
          [...ids.sublist(1), 999999],
        ]) {
          refused(
            (await endpoints.admin.reorderMajors(
              developer.calls,
              wrong,
            )).outcome,
            'ids',
            'The list must name every major exactly once. Reload the page '
                'and try again.',
          );
        }
        expect(await names(), _nine.reversed);
        // A major added now still goes last.
        await endpoints.admin.addMajor(developer.calls, 'Physics');
        expect((await names()).last, 'Physics');
      });

      test('A2.12 (M3): when a major is retired then saved names stay and '
          'nobody new may pick it, until it is brought back', () async {
        await saveMajor(student, 'Biology');
        final tagged = await listed(['Biology']);
        final answer = await retire('Biology');
        expect(answer.majors[1].retired, isTrue);
        expect(answer.majors[1].retiredAt, isNotNull);
        expect(answer.majors[1].students, 1);
        expect(await majorOf(student), 'Biology');
        expect(await majorsOf(tagged), ['Biology']);

        refused(
          (await pick(seller, 'Biology')).outcome,
          'major',
          _notOnTheList,
        );
        refused((await post(['Biology'])).outcome, 'majors', _pickFromTheList);
        // Who has it may send it back.
        expect((await pick(student, 'Biology')).account!.major, 'Biology');
        expect(
          (await edit(tagged, ['Finance', 'Biology'])).listing!.majors,
          ['Finance', 'Biology'],
        );

        // Twice is harmless and writes one line.
        await retire('Biology');
        final back = await retire('Biology', false);
        expect(back.majors[1].retired, isFalse);
        expect(back.majors[1].retiredAt, isNull);
        await retire('Biology', false);
        expect((await pick(seller, 'Biology')).account!.major, 'Biology');
        expect(
          [for (final line in await lines()) (line.action, line.detail)],
          [
            ('major.retire', 'Retired the major "Biology".'),
            ('major.reopen', 'Offered again the major "Biology".'),
          ],
        );
      });

      test('A2.13: when only one major is open then it can be neither retired '
          'nor merged away', () async {
        for (final name in _nine.skip(1)) {
          await retire(name);
        }
        refused(
          (await retire('Accounting')).outcome,
          null,
          'This is the last open major. Add or reopen another before '
          'retiring it.',
        );
        refused(
          (await merge('Accounting', 'Biology')).outcome,
          null,
          'This is the last open major. Add or reopen another before '
          'merging it.',
        );
        expect((await named('Accounting'))!.retiredAt, isNull);
        // A retired one can still be merged into it.
        expect(
          (await merge('Biology', 'Accounting')).outcome.code,
          OutcomeCode.success,
        );
      });

      test('A2.14 (M5): when one major is merged into another then its '
          'students, listings and former names move, a listing with both '
          'keeps one, and its row is gone', () async {
        await saveMajor(student, _merged);
        await saveMajor(seller, 'Accounting');
        final both = await listed(['Accounting', 'Biology', _merged]);
        final one = await listed([_merged, 'Biology']);
        final from = await idOf(_merged);
        final answer = await merge(_merged, 'Accounting');
        expect(answer.outcome.code, OutcomeCode.success);
        expect(answer.majors.map((m) => m.name), [
          for (final name in _nine)
            if (name != _merged) name,
        ]);
        final into = answer.majors.first;
        expect(into.formerNames, [
          'Business Management',
          'Marketing',
          _merged,
        ]);
        expect((into.students, into.listings), (2, 2));
        expect(await Major.db.findById(session, from), isNull);
        expect(await majorOf(student), 'Accounting');
        expect(await majorsOf(both), ['Accounting', 'Biology']);
        expect(await majorsOf(one), ['Accounting', 'Biology']);
        final line = (await lines()).single;
        expect(line.action, 'major.merge');
        expect(line.targetId, into.id);
        expect(
          line.detail,
          'Merged the major "Management/Marketing" into "Accounting": '
          '1 student and 2 listings rewritten.',
        );
        // Every name the merged major ever had is understood.
        for (final old in [_merged, 'Marketing', 'Business Management']) {
          expect((await pick(student, old)).account!.major, 'Accounting');
        }
      });

      test('A2.15: when a merge names itself, a retired major or none then it '
          'is refused in words and nothing moves', () async {
        await saveMajor(student, 'Biology');
        await retire('Finance');
        refused(
          (await merge('Biology', 'Biology')).outcome,
          'intoId',
          'A major cannot be merged into itself. Pick another one.',
        );
        refused(
          (await merge('Biology', 'Finance')).outcome,
          'intoId',
          '"Finance" is retired. Bring it back first, or pick another one.',
        );
        final biology = await idOf('Biology');
        for (final (from, into) in [(999999, biology), (biology, 999999)]) {
          refused(
            (await endpoints.admin.mergeMajor(
              developer.calls,
              from,
              into,
            )).outcome,
            null,
            'No such major.',
          );
        }
        expect(await names(), _nine);
        expect(await majorOf(student), 'Biology');
        expect((await lines()).map((l) => l.action), ['major.retire']);
      });

      // -----------------------------------------------------------------------------------------------------
      // Settling a name
      // -----------------------------------------------------------------------------------------------------

      test('A2.16: when an app that has not reloaded finishes the wizard then '
          'an old name is saved as the new one, and one off the list is '
          'refused with the wizard still open', () async {
        for (final old in ['Business Management', ' Marketing ']) {
          final newcomer = await makeStudent(sessionBuilder, onboarded: false);
          final done = await endpoints.account.completeOnboarding(
            newcomer.calls,
            old,
          );
          expect(done.account!.major, _merged);
          expect(await majorOf(newcomer), _merged);
        }
        final newcomer = await makeStudent(sessionBuilder, onboarded: false);
        for (final off in ['Speech Pathology', 'biology', 'Bio\u0000logy']) {
          refused(
            (await endpoints.account.completeOnboarding(
              newcomer.calls,
              off,
            )).outcome,
            'major',
            _notOnTheList,
          );
        }
        final row = (await Student.db.findById(session, newcomer.id))!;
        expect(row.major, isNull);
        expect(row.onboardingCompletedAt, isNull);
        final done = await endpoints.account.completeOnboarding(
          newcomer.calls,
          'Psychology',
        );
        expect(done.account!.major, 'Psychology');
        expect(done.account!.onboardingCompletedAt, isNotNull);
      });

      test('A2.17 (M3): when a name left the list then who has it keeps it, '
          'and nobody else may take it', () async {
        await saveMajor(student, 'Speech Pathology');
        expect(
          (await pick(student, 'Speech Pathology')).account!.major,
          'Speech Pathology',
        );
        refused(
          (await pick(seller, 'Speech Pathology')).outcome,
          'major',
          _notOnTheList,
        );
        // Once they picked another, it is gone for them too.
        expect((await pick(student, 'Biology')).account!.major, 'Biology');
        refused(
          (await pick(student, 'Speech Pathology')).outcome,
          'major',
          _notOnTheList,
        );

        final tagged = await listed(['Speech Pathology', 'Biology']);
        expect(
          (await edit(tagged, ['Speech Pathology', 'Finance'])).listing!.majors,
          ['Speech Pathology', 'Finance'],
        );
        expect(
          (await edit(tagged, null)).listing!.majors,
          ['Speech Pathology', 'Finance'],
        );
        expect((await edit(tagged, ['Finance'])).listing!.majors, ['Finance']);
        refused(
          (await edit(tagged, ['Speech Pathology'])).outcome,
          'majors',
          _pickFromTheList,
        );
        refused(
          (await post(['Speech Pathology'])).outcome,
          'majors',
          _pickFromTheList,
        );
      });

      test('A2.18: when a listing is sent with old names then each is saved as '
          'the new one, once, and every open major fits', () async {
        final posted = await post([
          'Marketing',
          'Biology',
          'Business Management',
        ]);
        expect(await majorsOf(posted.listingId!), [_merged, 'Biology']);
        expect(
          (await edit(posted.listingId!, [
            'Finance',
            'Marketing',
            _merged,
          ])).listing!.majors,
          ['Finance', _merged],
        );
        for (final name in ['Physics', 'Chemistry', 'History']) {
          await endpoints.admin.addMajor(developer.calls, name);
        }
        final all = await names();
        expect(all, hasLength(12));
        expect((await edit(posted.listingId!, all)).listing!.majors, all);
      });

      test('A2.19: when a post is sent again after its major was retired then '
          'it gets its first answer', () async {
        final request = requestId();
        final first = await post(['Biology'], request: request);
        expect(first.outcome.code, OutcomeCode.success);
        await retire('Biology');
        final again = await post(['Biology'], request: request);
        expect(again.outcome.code, OutcomeCode.success);
        expect(again.listingId, first.listingId);
      });

      test('A2.20: when a major is renamed or merged then the recommended row '
          'keeps its push for it', () async {
        final tag = requestId().substring(0, 8);
        final college = await College.db.insertRow(
          session,
          College(
            name: 'Majors College $tag',
            shortName: 'majors-$tag',
            emailDomains: ['majors-$tag.test'],
          ),
        );
        seller = await makeStudent(sessionBuilder, collegeId: college.id);
        final reader = await makeStudent(sessionBuilder, collegeId: college.id);
        await saveMajor(reader, 'Biology');
        final newest = await listed(null);
        // Four days older: the push outweighs that much freshness.
        final forMe = await listed(['Biology'], daysOld: 4);
        Future<List<int>> row() async => [
          for (final card in (await endpoints.listings.recommendedListings(
            reader.calls,
            limit: 10,
          )).cards)
            card.id,
        ];
        expect(await row(), [forMe, newest]);
        await rename('Biology', 'Life Sciences');
        expect(await row(), [forMe, newest]);
        await merge('Life Sciences', 'Psychology');
        expect(await row(), [forMe, newest]);
      });

      // -----------------------------------------------------------------------------------------------------
      // A change of the list that meets a save. The test holds a row, so it decides who waits.
      // -----------------------------------------------------------------------------------------------------

      /// Waits until [count] sessions wait for a lock, or until [change] is done because it never had to.
      Future<void> waitingOrDone(int count, Future<void> change) =>
          Future.any([change, waitForLockWaiters(session, count)]);

      test('A2.21: when a rename meets an edit that already settled its names '
          'then the edit is saved first and the rename finds it', () async {
        final posted = await postAuction(endpoints, session, seller);
        final ends = (await Auction.db.findById(
          session,
          posted.auctionId,
        ))!.endsAt;
        // The edit settles its names, then waits here.
        final held = await holdRow(session, 'auction', posted.auctionId);
        addTearDown(held.release);
        final edited = endpoints.listings.updateMyListing(
          seller.calls,
          posted.listingId,
          auctionDraft(endsAt: ends).copyWith(majors: ['Biology']),
        );
        await waitForLockWaiters(session, 1);
        final renamed = rename('Biology', 'Life Sciences');
        await waitingOrDone(2, renamed);
        await held.release();
        expect((await edited).outcome.code, OutcomeCode.success);
        expect((await renamed).outcome.code, OutcomeCode.success);
        expect(await majorsOf(posted.listingId), ['Life Sciences']);
      });

      test('A2.22: when a merge meets a new listing that already settled its '
          'names then the listing is saved first and the merge finds '
          'it', () async {
        final category = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('textbooks'),
        ))!;
        final held = await holdRow(session, 'category', category.id!);
        addTearDown(held.release);
        final posting = post(['Biology', 'Finance']);
        await waitForLockWaiters(session, 1);
        final merging = merge('Biology', 'Psychology');
        await waitingOrDone(2, merging);
        await held.release();
        final posted = await posting;
        expect(posted.outcome.code, OutcomeCode.success);
        expect((await merging).outcome.code, OutcomeCode.success);
        expect(await majorsOf(posted.listingId!), ['Psychology', 'Finance']);
      });

      test('A2.23: when an edit starts while a rename is under way then '
          'neither blocks the other for good, and the old name it sends is '
          'saved as the new one', () async {
        await saveMajor(student, 'Biology');
        final tagged = await listed(['Biology']);
        // The rename holds the list and waits at the student; its next stop is the listing.
        final held = await holdRow(session, 'student', student.id);
        addTearDown(held.release);
        final renamed = rename('Biology', 'Life Sciences');
        await waitForLockWaiters(session, 1);
        final edited = edit(tagged, ['Biology', 'Finance']);
        await waitForLockWaiters(session, 2);
        await held.release();
        expect((await renamed).outcome.code, OutcomeCode.success);
        final answer = await edited;
        expect(answer.outcome.code, OutcomeCode.success);
        expect(answer.listing!.majors, ['Life Sciences', 'Finance']);
        expect(await majorsOf(tagged), ['Life Sciences', 'Finance']);
        expect(await majorOf(student), 'Life Sciences');
      });

      test('A2.24: when only the picture changes while a major is renamed then '
          'the new name stays', () async {
        await saveMajor(student, 'Biology');
        final held = await holdRow(session, 'student', student.id);
        addTearDown(held.release);
        final renamed = rename('Biology', 'Life Sciences');
        await waitForLockWaiters(session, 1);
        // It has read the old name by the time it waits.
        final changed = endpoints.account.updateMyProfile(
          student.calls,
          removeAvatar: true,
        );
        await waitForLockWaiters(session, 2);
        await held.release();
        expect((await renamed).outcome.code, OutcomeCode.success);
        final answer = await changed;
        expect(answer.outcome.code, OutcomeCode.success);
        expect(answer.account!.major, 'Life Sciences');
        expect(await majorOf(student), 'Life Sciences');
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
