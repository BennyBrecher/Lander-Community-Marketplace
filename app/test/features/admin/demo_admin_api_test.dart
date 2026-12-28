// The demo build's stand-in for the dashboards' server (features/admin/data/demo_admin_api.dart): the same rules as
// the real one, on made-up data. Each test moves its own clock, so every step of the database can be seen.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/features/admin/data/admin_api.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/tenants.dart';

/// The reason staff type for taking a student's post away: the post's owner reads it in their notice.
const String why = 'The photos are not of this item.';

void main() {
  late DateTime now;
  Failed? down;

  DemoAdminApi apiAs(DemoCaller who) => DemoAdminApi.as(who, clock: () => now, network: () => down);
  DemoAdminApi developer() => apiAs(const DemoCaller(role: AccountRole.developer));
  DemoAdminApi staff() =>
      apiAs(const DemoCaller(role: AccountRole.collegeStaff, id: demoStaffId, username: 'lander.staff'));
  DemoAdminApi student() =>
      apiAs(const DemoCaller(role: AccountRole.student, id: demoStudentId, username: 'yoni.adler'));

  void wait(Duration time) => now = now.add(time);

  setUp(() {
    now = DateTime(2026, 12, 2, 12);
    down = null;
  });

  Future<String> status(DemoAdminApi api) async => (await api.cloudOverview()).valueOrNull!.database!.status;

  group('who may ask', () {
    test('a developer may open everything; staff the queue and figures; a student nothing', () async {
      final AdminAccess dev = (await developer().access()).valueOrNull!;
      expect(dev.developer, isTrue);
      expect(dev.staff, isTrue);
      expect(dev.collegeName, 'Lander College');

      final AdminAccess s = (await staff().access()).valueOrNull!;
      expect(s.developer, isFalse);
      expect(s.staff, isTrue);

      final AdminAccess plain = (await student().access()).valueOrNull!;
      expect(plain.developer, isFalse);
      expect(plain.staff, isFalse);
    });

    test('every developer call refuses staff and students; the staff calls refuse a student', () async {
      for (final DemoAdminApi api in <DemoAdminApi>[staff(), student()]) {
        expect((await api.cloudOverview()).problemOrNull!.kind, AdminProblemKind.notAllowed);
        expect((await api.health()).problemOrNull!.kind, AdminProblemKind.notAllowed);
        expect((await api.monthCost(refresh: false)).problemOrNull!.kind, AdminProblemKind.notAllowed);
        expect((await api.findStudents()).problemOrNull!.kind, AdminProblemKind.notAllowed);
        expect((await api.findListings()).problemOrNull!.kind, AdminProblemKind.notAllowed);
        expect((await api.logins()).problemOrNull!.kind, AdminProblemKind.notAllowed);
        expect((await api.auditLog()).problemOrNull!.kind, AdminProblemKind.notAllowed);
        expect((await api.stopDatabase(demoDatabaseName)).problemOrNull!.kind, AdminProblemKind.notAllowed);
        expect((await api.setStudentClosed('s1', closed: true))!.kind, AdminProblemKind.notAllowed);
      }
      expect((await student().reviewQueue()).problemOrNull!.kind, AdminProblemKind.notAllowed);
      expect((await student().collegeSummary()).problemOrNull!.kind, AdminProblemKind.notAllowed);
      expect((await staff().reviewQueue()).valueOrNull, isNotNull);
    });

    test('a developer in LCM without Keycloak\'s role is told that both are needed', () async {
      final DemoAdminApi api = apiAs(const DemoCaller(role: AccountRole.developer, tokenHasDeveloperRole: false));
      final AdminAccess access = (await api.access()).valueOrNull!;
      expect(access.developer, isFalse);
      expect(access.developerWithoutToken, isTrue);
      expect((await api.health()).problemOrNull!.sentence, contains('lcm-developer role'));
    });

    test('with the pretend connection down, every call fails with a sentence, the public ones too', () async {
      final DemoAdminApi api = developer();
      down = const Failed(FailureReason.noConnection);
      expect((await api.access()).problemOrNull!.kind, AdminProblemKind.failed);
      expect(
        (await api.systemStatus()).problemOrNull!.sentence,
        "LCM can't reach its server from this network. Try again.",
      );
      expect((await api.colleges()).problemOrNull!.kind, AdminProblemKind.failed);
      down = null;
      expect((await api.colleges()).valueOrNull, isNotEmpty);
    });
  });

  group('the database', () {
    test('it really moves: available, stopping, stopped, then starting and available again', () async {
      final DemoAdminApi api = developer();
      expect(await status(api), 'available');
      expect((await api.systemStatus()).valueOrNull!.databaseOk, isTrue);

      expect((await api.stopDatabase(demoDatabaseName)).valueOrNull, 'stopping');
      expect(await status(api), 'stopping');
      wait(demoStopTakes);
      expect(await status(api), 'stopped');
      expect((await api.systemStatus()).valueOrNull!.databaseOk, isFalse);
      // A stopped server reports no readings, and the health card says the database does not answer.
      expect((await api.cloudOverview()).valueOrNull!.database!.connections, isNull);
      expect((await api.health()).valueOrNull!.databaseOk, isFalse);

      expect((await api.startDatabase(demoStartPassphrase)).valueOrNull, 'starting');
      expect(await status(api), 'starting');
      expect((await api.systemStatus()).valueOrNull!.databaseOk, isFalse);
      wait(demoStartTakes);
      expect(await status(api), 'available');
      expect((await api.systemStatus()).valueOrNull!.databaseOk, isTrue);
    });

    test('stopping wants the server\'s name typed, and only works while it is available', () async {
      final DemoAdminApi api = developer();
      final AdminProblem wrong = (await api.stopDatabase('lcm-db')).problemOrNull!;
      expect(wrong.kind, AdminProblemKind.invalid);
      expect(wrong.field, confirmField);
      expect(await status(api), 'available', reason: 'nothing was stopped');

      await api.stopDatabase(demoDatabaseName);
      final AdminProblem again = (await api.stopDatabase(demoDatabaseName)).problemOrNull!;
      expect(again.kind, AdminProblemKind.notAllowed);
      expect(again.sentence, contains('"stopping"'));
    });

    test('with no start passphrase set, the overview says Stop is not allowed and Stop is refused', () async {
      final DemoAdminApi api = developer();
      expect((await api.cloudOverview()).valueOrNull!.stopAllowed, isTrue, reason: 'the demo has one by default');

      api.startPassphraseSet = false;
      expect((await api.cloudOverview()).valueOrNull!.stopAllowed, isFalse);
      final AdminProblem refused = (await api.stopDatabase(demoDatabaseName)).problemOrNull!;
      expect(refused.kind, AdminProblemKind.notAllowed);
      expect(refused.sentence, contains('no start passphrase is set on the machine'));
      expect(await status(api), 'available', reason: 'nothing was stopped');
    });

    test('a stale sign-in is answered "sign in again"; after signing in again it goes through', () async {
      final DemoAdminApi api = developer()..signInIsStale = true;
      final AdminProblem stale = (await api.stopDatabase(demoDatabaseName)).problemOrNull!;
      expect(stale.kind, AdminProblemKind.signInAgain);
      expect(stale.sentence, freshSignInSentence);
      expect(await status(api), 'available');
      // The reads never ask for a fresh sign-in.
      expect((await api.findStudents()).valueOrNull!.rows, isNotEmpty);

      api.noteFreshSignIn();
      expect((await api.stopDatabase(demoDatabaseName)).valueOrNull, 'stopping');
    });

    test('Start: a wrong passphrase is refused, eight wrong ones lock it, and it needs no sign-in', () async {
      DemoCaller who = const DemoCaller(role: AccountRole.developer);
      final DemoAdminApi api = DemoAdminApi(clock: () => now, caller: () => who);
      await api.stopDatabase(demoDatabaseName);
      wait(demoStopTakes);
      // Nobody is signed in on the status page.
      who = DemoCaller.nobody;
      final AdminProblem wrong = (await api.startDatabase('open sesame')).problemOrNull!;
      expect(wrong.kind, AdminProblemKind.notAllowed);
      expect(wrong.sentence, 'That passphrase is not right.');
      for (int i = 0; i < 7; i++) {
        await api.startDatabase('guess $i');
      }
      final AdminProblem locked = (await api.startDatabase(demoStartPassphrase)).problemOrNull!;
      expect(locked.kind, AdminProblemKind.failed);
      expect(locked.sentence, startsWith('Too many wrong passphrases.'));
      // A quarter of an hour later the right one works.
      wait(const Duration(minutes: 16));
      expect((await api.startDatabase(demoStartPassphrase)).valueOrNull, 'starting');
      // Pressing Start again while it starts changes nothing and answers where it stands.
      expect((await api.startDatabase(demoStartPassphrase)).valueOrNull, 'starting');
    });

    test('a stopped database starts by itself after seven days, as on AWS', () async {
      final DemoAdminApi api = developer();
      await api.stopDatabase(demoDatabaseName);
      wait(const Duration(days: 6));
      expect(await status(api), 'stopped');
      wait(const Duration(days: 2));
      expect(await status(api), 'available');
    });

    test('a snapshot shows as backing-up for a moment', () async {
      final DemoAdminApi api = developer();
      expect((await api.snapshotDatabase()).valueOrNull, 'backing-up');
      expect(await status(api), 'backing-up');
      wait(demoSnapshotTakes);
      expect(await status(api), 'available');
    });
  });

  group('AWS, cost and email', () {
    test('email is in the sandbox with two identities, and a tester address joins them unconfirmed', () async {
      final DemoAdminApi api = developer();
      EmailStatus email = (await api.cloudOverview()).valueOrNull!.email!;
      expect(email.productionAccess, isFalse);
      expect(email.identities, hasLength(2));

      expect((await api.addTesterEmail('not an address'))!.field, 'address');
      expect(await api.addTesterEmail('Tester@School.Test'), isNull);
      email = (await api.cloudOverview()).valueOrNull!.email!;
      expect(email.identities, hasLength(3));
      expect(email.identities.last.verified, isFalse);
      // The log names where the address is, never the address.
      final AuditEntry line = (await api.auditLog()).valueOrNull!.first;
      expect(line.action, 'email.add_tester');
      expect(line.detail, 'Asked SES to verify one address at school.test.');
      expect(line.detail, isNot(contains('tester@')));
    });

    test(
      'the cost is read only when asked; within a day the remembered reading answers unless a fresh one is asked for',
      () async {
        final DemoAdminApi api = developer();
        await api.cloudOverview();
        await api.health();
        expect(api.costReadings, 0, reason: 'nothing reads the cost by itself');

        final MonthCost first = (await api.monthCost(refresh: false)).valueOrNull!;
        expect(api.costReadings, 1);
        wait(const Duration(hours: 3));
        final MonthCost remembered = (await api.monthCost(refresh: false)).valueOrNull!;
        expect(api.costReadings, 1);
        expect(remembered.readAt, first.readAt);

        final MonthCost fresh = (await api.monthCost(refresh: true)).valueOrNull!;
        expect(api.costReadings, 2);
        expect(fresh.readAt, now);
        // A day later even a plain press is a fresh reading.
        wait(const Duration(hours: 25));
        await api.monthCost(refresh: false);
        expect(api.costReadings, 3);
      },
    );

    test('the health card: the build is up to date and the certificate is months away', () async {
      final SystemHealth health = (await developer().health()).valueOrNull!;
      expect(buildFreshness(health), BuildFreshness.upToDate);
      expect(health.keycloakOk, isTrue);
      expect(health.certificateExpiresAt!.isAfter(now), isTrue);
    });
  });

  group('records', () {
    test('students are the demo build\'s own made-up people, and can be searched', () async {
      final DemoAdminApi api = developer();
      final List<StudentRow> all = (await api.findStudents()).valueOrNull!.rows;
      expect(all.length, 3 + simulatedSellers.length);
      expect(all.every((StudentRow s) => s.email.endsWith('.test') || s.email.endsWith('.edu')), isTrue);
      expect(all.where((StudentRow s) => s.role == AccountRole.developer), hasLength(1));

      final List<StudentRow> found = (await api.findStudents(query: 'KAPLOWITZ')).valueOrNull!.rows;
      expect(found.single.username, 'moshe.kaplowitz');
      expect(found.single.listings, 2);
      final List<StudentRow> sample = (await api.findStudents(collegeId: sampleCollegeId)).valueOrNull!.rows;
      expect(sample, hasLength(2));
      expect((await api.findStudents(query: 'nobody at all')).valueOrNull!.rows, isEmpty);
    });

    test('roles: not your own, not the last developer, and a change is logged', () async {
      final DemoAdminApi api = developer();
      expect(
        (await api.setStudentRole(demoDeveloperId, AccountRole.student))!.sentence,
        'Nobody changes their own role.',
      );
      // College staff join only by invitation (2026-12-20): nobody is made staff here.
      expect((await api.setStudentRole('s1', AccountRole.collegeStaff))!.sentence, 'College staff join by invitation.');
      expect(await api.setStudentRole('s1', AccountRole.developer), isNull);
      expect((await api.findStudents(query: 'moshe')).valueOrNull!.rows.single.role, AccountRole.developer);
      expect(
        (await api.auditLog()).valueOrNull!.first.detail,
        'Changed moshe.kaplowitz from student to developer.',
      );

      // Seen from a second developer, the first is the only other one... and after demoting them one must remain.
      final DemoAdminApi other = apiAs(
        const DemoCaller(role: AccountRole.developer, id: 's2', username: 'dov.brenner'),
      );
      expect(
        (await other.setStudentRole(demoDeveloperId, AccountRole.student))!.sentence,
        'LCM must keep at least one developer.',
      );
    });

    test('closing an account removes nothing and can be undone; nobody closes their own', () async {
      final DemoAdminApi api = developer();
      expect(
        (await api.setStudentClosed(demoDeveloperId, closed: true))!.sentence,
        'Nobody closes their own account here.',
      );
      expect(await api.setStudentClosed('s1', closed: true), isNull);
      StudentRow row = (await api.findStudents(query: 'moshe')).valueOrNull!.rows.single;
      expect(row.closed, isTrue);
      expect(row.listings, 2, reason: 'their listings are kept');
      expect((await api.collegeSummary()).valueOrNull!.closedAccounts, 1);
      expect(await api.setStudentClosed('s1', closed: false), isNull);
      row = (await api.findStudents(query: 'moshe')).valueOrNull!.rows.single;
      expect(row.closed, isFalse);
    });

    test('deleting a student: the preview and the delete count the same; the lists really change', () async {
      final DemoAdminApi api = developer();
      final PurgeReport preview = (await api.previewDeleteStudent('s1')).valueOrNull!;
      expect(preview.preview, isTrue);
      expect(preview.counts, contains(const PurgeCount('listings', 2)));
      expect(preview.counts, contains(const PurgeCount('conversations', 2)));
      expect(preview.counts, contains(const PurgeCount('messages', 12)));
      expect((await api.findStudents(query: 'moshe')).valueOrNull!.rows, hasLength(1), reason: 'a preview keeps nothing');

      final AdminProblem wrong = (await api.deleteStudent('s1', 'moshe')).problemOrNull!;
      expect(wrong.kind, AdminProblemKind.invalid);
      expect(wrong.field, confirmField);

      final PurgeReport done = (await api.deleteStudent('s1', 'moshe.kaplowitz')).valueOrNull!;
      expect(done.preview, isFalse);
      expect(done.counts, preview.counts);
      expect(done.loginRemoved, isTrue);
      expect(done.note, isNull);
      expect((await api.findStudents(query: 'moshe')).valueOrNull!.rows, isEmpty);
      expect((await api.findListings(query: 'Calculus')).valueOrNull!.rows, isEmpty);
      expect((await api.logins(query: 'moshe')).valueOrNull!.logins, isEmpty);
      expect((await api.auditLog()).valueOrNull!.first.action, 'student.delete');
    });

    test(
      'a student who bid on someone else\'s auction is not deleted: the preview already says to close them',
      () async {
        final DemoAdminApi api = developer();
        final AdminProblem? preview = (await api.previewDeleteStudent('s9')).problemOrNull;
        expect(preview!.kind, AdminProblemKind.notAllowed);
        expect(preview.sentence, contains('close the account instead'));
        expect((await api.deleteStudent('s9', 'chaim.weinberg')).problemOrNull!.kind, AdminProblemKind.notAllowed);
        expect(
          (await api.deleteStudent(demoDeveloperId, 'lcm.developer')).problemOrNull!.sentence,
          'Nobody deletes their own account here.',
        );
      },
    );

    test(
      'when the sign-in could not be removed, the report says so and the sign-in can be removed from its list',
      () async {
        final DemoAdminApi api = developer()..failNextLoginRemoval = true;
        final PurgeReport done = (await api.deleteStudent('s2', 'dov.brenner')).valueOrNull!;
        expect(done.loginRemoved, isFalse);
        expect(done.note, contains('the sign-in was not removed'));

        final LoginRow left = (await api.logins(query: 'dov.brenner')).valueOrNull!.logins.single;
        expect(left.hasProfile, isFalse);
        expect(await api.deleteLogin(left.id), isNull);
        expect((await api.logins(query: 'dov.brenner')).valueOrNull!.logins, isEmpty);
      },
    );

    test('listings: search, unlist and put back, and delete with the title typed', () async {
      final DemoAdminApi api = developer();
      expect((await api.findListings()).valueOrNull!.rows, hasLength(13));
      expect((await api.findListings(listed: false)).valueOrNull!.rows.single.title, 'Electric kettle');
      final ListingRow lamp = (await api.findListings(query: 'desk lamp')).valueOrNull!.rows.single;
      expect(lamp.listed, isTrue);

      expect(await api.setListingListed(lamp.id, listed: false, reason: why), isNull);
      expect((await api.findListings(listed: false)).valueOrNull!.rows, hasLength(2));
      expect(await api.setListingListed(lamp.id, listed: true), isNull);
      expect((await api.findListings(query: 'desk lamp')).valueOrNull!.rows.single.unlistedAt, isNull);

      final PurgeReport preview = (await api.previewDeleteListing(lamp.id)).valueOrNull!;
      expect(preview.counts, contains(const PurgeCount('conversations', 1)));
      expect(
        (await api.deleteListing(lamp.id, 'desk lamp', reason: why)).problemOrNull!.field,
        confirmField,
        reason: 'exact title only',
      );
      final PurgeReport done = (await api.deleteListing(lamp.id, lamp.title, reason: why)).valueOrNull!;
      expect(done.counts, preview.counts);
      expect((await api.findListings(query: 'desk lamp')).valueOrNull!.rows, isEmpty);
    });

    test('the review queue: staff see their own college only; a decision takes the service off the queue', () async {
      final DemoAdminApi lander = staff();
      final List<ReviewService> mine = (await lander.reviewQueue()).valueOrNull!.rows;
      expect(mine.map((ReviewService s) => s.collegeId).toSet(), <String>{landerCollegeId});
      expect(mine, hasLength(2));
      // Staff get their own college whatever they ask for.
      expect((await lander.reviewQueue(collegeId: sampleCollegeId)).valueOrNull!.rows, hasLength(2));
      expect((await lander.collegeSummary(collegeId: sampleCollegeId)).valueOrNull!.collegeId, landerCollegeId);
      expect(
        (await lander.decideService('svc-3', approve: true))!.kind,
        AdminProblemKind.notAllowed,
        reason: "another college's",
      );

      expect(await lander.decideService('svc-1', approve: true), isNull);
      expect((await lander.reviewQueue()).valueOrNull!.rows, hasLength(1));
      expect((await lander.decideService('svc-1', approve: false))!.sentence, 'This service was already reviewed.');

      final DemoAdminApi dev = developer();
      expect((await dev.reviewQueue()).valueOrNull!.rows, hasLength(3));
      expect((await dev.reviewQueue(collegeId: sampleCollegeId)).valueOrNull!.rows.single.name, 'Sample Snack Cart');
    });

    test('sign-ins: two never became profiles; one with a profile is deleted through its student', () async {
      final DemoAdminApi api = developer();
      final LoginsList list = (await api.logins()).valueOrNull!;
      expect(list.configured, isTrue);
      final List<LoginRow> orphans = list.logins.where((LoginRow l) => !l.hasProfile).toList();
      expect(orphans.map((LoginRow l) => l.username), <String>['new.signup', 'left.early']);
      expect(orphans.first.emailVerified, isFalse);

      final LoginRow yoni = list.logins.firstWhere((LoginRow l) => l.username == 'yoni.adler');
      expect((await api.deleteLogin(yoni.id))!.sentence, contains('Delete the student instead'));
      expect(await api.resendVerification(orphans.first.id), isNull);
      api.signInIsStale = true;
      expect((await api.deleteLogin(orphans.first.id))!.kind, AdminProblemKind.signInAgain);
      api.noteFreshSignIn();
      expect(await api.deleteLogin(orphans.first.id), isNull);
      expect((await api.logins(query: 'new.signup')).valueOrNull!.logins, isEmpty);
    });

    test('colleges: the two the demo has, and adding one checks each entry the way the server does', () async {
      final DemoAdminApi api = developer();
      expect((await api.colleges()).valueOrNull!.map((CollegeRow c) => c.name), <String>[
        'Lander College',
        'Sample College (demo)',
      ]);

      Future<AdminProblem?> add(String name, String short, List<String> domains) async =>
          (await api.addCollege(name: name, shortName: short, emailDomains: domains)).problemOrNull;
      expect((await add('YU', 'yu', <String>['yu.edu']))!.field, 'name');
      expect((await add('Yeshiva University', 'Y U', <String>['yu.edu']))!.field, 'shortName');
      expect((await add('Yeshiva University', 'yu', <String>['yu.com']))!.field, 'emailDomains');
      expect((await add('Yeshiva University', 'yu', <String>[]))!.field, 'emailDomains');
      expect((await add('Another Lander', 'lander', <String>['other.edu']))!.sentence, 'That short name is taken.');
      expect(
        (await add('Touro again', 'touro2', <String>['touro.edu']))!.sentence,
        'touro.edu already belongs to Lander College.',
      );

      final List<CollegeRow> after = (await api.addCollege(
        name: 'Yeshiva University',
        shortName: 'yu',
        emailDomains: <String>['YU.edu'],
      )).valueOrNull!;
      expect(after, hasLength(3));
      expect(after.last.emailDomains, <String>['yu.edu']);
      expect(after.last.students, 0);
    });

    test('a college\'s figures are counts, with fourteen days of sign-ups, listings and messages', () async {
      final CollegeSummary s = (await developer().collegeSummary()).valueOrNull!;
      expect(s.collegeName, 'Lander College');
      expect(s.students, 15);
      expect(s.listingsAvailable + s.listingsUnlisted, 11);
      expect(s.listingsUnlisted, 1);
      expect(s.auctionsOpen, 1);
      expect(s.messages, s.conversations * 6);
      expect(s.servicesPending, 2);
      expect(s.daily, hasLength(14));
      expect(s.daily.last.day, DateTime(2026, 12, 2));
      expect(s.daily.first.day, DateTime(2026, 11, 19));
      expect(s.daily.fold<int>(0, (int sum, DailyCount d) => sum + d.listings), greaterThan(0));
    });
  });

  group('the test-data college and the log', () {
    test('load, browse, go back, and clear with the words typed', () async {
      final DemoAdminApi api = developer();
      DemoCollegeStatus s = (await api.demoStatus()).valueOrNull!;
      expect(s.collegeId, isNull);
      expect(s.seedListings, 8);

      s = (await api.populateDemo()).valueOrNull!;
      expect(s.collegeName, 'LCM Test Data College');
      expect(s.sellers, 4);
      expect(s.listings, 8);
      expect((await api.populateDemo()).problemOrNull!.sentence, startsWith('The test data college is already loaded.'));
      // Its sellers are marked as made up, and cannot be given a role.
      final List<StudentRow> sellers = (await api.findStudents(collegeId: s.collegeId)).valueOrNull!.rows;
      expect(sellers.every((StudentRow r) => r.seed && r.email.endsWith('@$seedEmailDomain')), isTrue);
      expect(
        (await api.setStudentRole(sellers.first.id, AccountRole.developer))!.sentence,
        'That is a made-up demo seller, not a person.',
      );
      expect((await api.colleges()).valueOrNull!.last.isDemo, isTrue);

      s = (await api.setViewingCollege(s.collegeId)).valueOrNull!;
      expect(s.viewing, isTrue);
      expect((await api.access()).valueOrNull!.viewingCollegeName, 'LCM Test Data College');
      s = (await api.setViewingCollege(null)).valueOrNull!;
      expect(s.viewing, isFalse);
      expect((await api.access()).valueOrNull!.viewingCollegeName, isNull);
      expect((await api.setViewingCollege('nowhere')).problemOrNull!.sentence, 'No such college.');

      expect((await api.clearDemo('clear')).problemOrNull!.field, confirmField);
      s = (await api.clearDemo(' Clear Test Data ')).valueOrNull!;
      expect(s.listings, 0);
      expect(s.sellers, 0);
      expect(s.collegeId, isNotNull, reason: 'the college row stays, empty');
      expect((await api.populateDemo()).valueOrNull!.listings, 8, reason: 'and can be loaded again');
    });

    test('the log starts empty, records every action newest first, and pages fifty at a time', () async {
      final DemoAdminApi api = developer();
      expect((await api.auditLog()).valueOrNull, isEmpty);
      for (int i = 0; i < 30; i++) {
        await api.setStudentClosed('s1', closed: true);
        await api.setStudentClosed('s1', closed: false);
      }
      await api.snapshotDatabase();
      final List<AuditEntry> newest = (await api.auditLog()).valueOrNull!;
      expect(newest, hasLength(50));
      expect(newest.first.action, 'database.snapshot');
      expect(newest.first.actorName, 'lcm.developer');
      final List<AuditEntry> older = (await api.auditLog(beforeId: newest.last.id)).valueOrNull!;
      expect(older, hasLength(11));
      expect(int.parse(older.first.id), lessThan(int.parse(newest.last.id)));
    });

    test('ONE stand-in serves whoever is signed in: what a developer did is still so after they sign out', () async {
      DemoCaller who = const DemoCaller(role: AccountRole.developer);
      final DemoAdminApi api = DemoAdminApi(clock: () => now, caller: () => who);
      await api.stopDatabase(demoDatabaseName);
      wait(demoStopTakes);
      who = DemoCaller.nobody;
      expect((await api.systemStatus()).valueOrNull!.databaseOk, isFalse);
      expect((await api.cloudOverview()).problemOrNull!.kind, AdminProblemKind.notAllowed);
      expect((await api.startDatabase(demoStartPassphrase)).valueOrNull, 'starting');
      // The start from the status page is logged under its own name, since nobody was signed in.
      who = const DemoCaller(role: AccountRole.developer);
      final AuditEntry line = (await api.auditLog()).valueOrNull!.first;
      expect(line.action, 'database.start');
      expect(line.actorName, 'status page');
    });
  });
}
