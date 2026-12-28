// The demo stand-in's newer halves (features/admin/data/demo_admin_api.dart): services and Looking For posts as
// records, the reason a turned-down service needs, the lists' totals, the categories (kept in the demo build's own
// category list, reached through the router), the rules, and the all-time activity. The same rules and the same
// sentences as the real server, on made-up data.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/features/admin/data/admin_api.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/admin/data/demo_admin_seed.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/category_providers.dart';

import '../../support/test_container.dart';

/// The reason staff type for taking a student's post away: the post's owner reads it in their notice.
const String why = 'The photos are not of this item.';

void main() {
  late DateTime now;

  DemoAdminApi apiAs(DemoCaller who) => DemoAdminApi.as(who, clock: () => now);
  DemoAdminApi developer() => apiAs(const DemoCaller(role: AccountRole.developer));
  DemoAdminApi staff() =>
      apiAs(const DemoCaller(role: AccountRole.collegeStaff, id: demoStaffId, username: 'lander.staff'));

  /// A developer's stand-in with the demo build's category list handed in, the way the router does it.
  Future<(DemoAdminApi, ProviderContainer)> withCategories() async {
    final ProviderContainer c = await makeContainer(signedIn: true);
    final DemoAdminApi api = developer()..categoryPort = DemoCategoryDesk(c.read);
    return (api, c);
  }

  setUp(() => now = DateTime(2026, 12, 2, 12));

  group('capped lists say how many match', () {
    test('a list shorter than the cap counts itself; the services are cut at 50 and say how many there are', () async {
      final DemoAdminApi api = developer();
      final AdminList<StudentRow> students = (await api.findStudents()).valueOrNull!;
      expect(students.total, students.rows.length);
      expect(students.hidden, 0);

      final AdminList<ServiceRow> services = (await api.findServices()).valueOrNull!;
      expect(services.rows, hasLength(adminListCap));
      expect(services.total, 3 + seedServices.length + seedSampleServices.length);
      expect(services.hidden, services.total - 50);
      // Narrowing the search brings the rest into reach.
      final AdminList<ServiceRow> tutoring = (await api.findServices(query: 'tutoring')).valueOrNull!;
      expect(tutoring.hidden, 0);
      expect(tutoring.rows.map((ServiceRow s) => s.name), contains('Calculus Tutoring by the Hour'));

      final LoginsList logins = (await api.logins()).valueOrNull!;
      expect(logins.total, logins.logins.length);
      expect(logins.hidden, 0);
      expect((await api.reviewQueue()).valueOrNull!.total, 3);
    });

    test('a count the server did not send, or one smaller than the rows, never hides rows that are there', () {
      expect(const AdminList<int>(<int>[1, 2, 3]).total, 3);
      expect(const AdminList<int>(<int>[1, 2, 3], matching: 2).hidden, 0);
      expect(const AdminList<int>(<int>[1, 2, 3], matching: 213).hidden, 210);
      expect(const LoginsList(configured: true, logins: <LoginRow>[]).hidden, 0);
    });
  });

  group('services', () {
    test('found by name, college and state, newest first; only developers may look', () async {
      final DemoAdminApi api = developer();
      expect((await staff().findServices()).problemOrNull!.kind, AdminProblemKind.notAllowed);

      final List<ServiceRow> sample = (await api.findServices(collegeId: sampleCollegeId)).valueOrNull!.rows;
      expect(sample.map((ServiceRow s) => s.name), containsAll(<String>['Sample Snack Cart', 'Sample Print Shop']));
      final List<ServiceRow> waiting = (await api.findServices(state: ServiceState.pendingReview)).valueOrNull!.rows;
      expect(waiting.map((ServiceRow s) => s.id).toSet(), <String>{'svc-1', 'svc-2', 'svc-3'});
      final List<ServiceRow> all = (await api.findServices()).valueOrNull!.rows;
      for (int i = 1; i < all.length; i++) {
        expect(all[i].createdAt.isAfter(all[i - 1].createdAt), isFalse, reason: 'newest first');
      }
      // A turned-down service keeps the reason its owner was given.
      final List<ServiceRow> turnedDown = (await api.findServices(state: ServiceState.rejected)).valueOrNull!.rows;
      expect(turnedDown, isNotEmpty);
      expect(turnedDown.every((ServiceRow s) => (s.reviewNote ?? '').isNotEmpty), isTrue);
    });

    test('taking down and putting back work only between "on the Hub" and "taken down"', () async {
      final DemoAdminApi api = developer();
      final ServiceRow up = (await api.findServices(state: ServiceState.available)).valueOrNull!.rows.first;
      expect(await api.setServiceListed(up.id, listed: false, reason: why), isNull);
      ServiceRow row = (await api.findServices(query: up.name)).valueOrNull!.rows.single;
      expect(row.state, ServiceState.unlisted);
      expect(row.unlistedAt, now);
      expect(await api.setServiceListed(up.id, listed: false), isNull, reason: 'already so: nothing to do');
      expect(await api.setServiceListed(up.id, listed: true), isNull);
      row = (await api.findServices(query: up.name)).valueOrNull!.rows.single;
      expect(row.state, ServiceState.available);
      expect(row.unlistedAt, isNull);

      expect(
        (await api.setServiceListed('svc-1', listed: false, reason: why))!.sentence,
        'Only an approved service can be taken down or put back; this one is waiting for review.',
      );
      final ServiceRow no = (await api.findServices(state: ServiceState.rejected)).valueOrNull!.rows.first;
      expect(
        (await api.setServiceListed(no.id, listed: true))!.sentence,
        'Only an approved service can be taken down or put back; this one is turned down.',
      );
      expect((await api.setServiceListed('nothing', listed: true))!.sentence, 'No such service.');
      final List<String> log = <String>[for (final AuditEntry e in (await api.auditLog()).valueOrNull!) e.action];
      expect(log, <String>['service.restore', 'service.unlist']);
    });

    test('deleting: the preview counts what the delete removes, the name must be typed, the sign-in fresh', () async {
      final DemoAdminApi api = developer();
      final ServiceRow s = (await api.findServices(query: 'Laptop Tune-Up')).valueOrNull!.rows.single;
      final PurgeReport preview = (await api.previewDeleteService(s.id)).valueOrNull!;
      expect(preview.preview, isTrue);
      expect(preview.counts.last, const PurgeCount('services', 1));
      expect((await api.findServices(query: 'Laptop Tune-Up')).valueOrNull!.rows, hasLength(1));

      final AdminProblem wrong = (await api.deleteService(s.id, 'laptop', reason: why)).problemOrNull!;
      expect(wrong.field, confirmField);
      expect(wrong.sentence, "Type the service's name exactly to delete it.");
      api.signInIsStale = true;
      expect((await api.deleteService(s.id, s.name, reason: why)).problemOrNull!.kind, AdminProblemKind.signInAgain);
      api.noteFreshSignIn();
      final PurgeReport done = (await api.deleteService(s.id, s.name, reason: why)).valueOrNull!;
      expect(done.preview, isFalse);
      expect(done.counts, preview.counts);
      expect((await api.findServices(query: 'Laptop Tune-Up')).valueOrNull!.rows, isEmpty);
      expect((await api.auditLog()).valueOrNull!.first.detail, 'Deleted "Laptop Tune-Up" for good. Reason: $why');
    });
  });

  group('the review queue', () {
    test('a waiting service carries its price, hours, area and contact note when its owner gave them', () async {
      final List<ReviewService> queue = (await developer().reviewQueue()).valueOrNull!.rows;
      final ReviewService bikes = queue.firstWhere((ReviewService s) => s.id == 'svc-1');
      expect(bikes.priceNote, r'$10 a flat, $15 for brakes');
      expect(bikes.hours, 'Sundays, 10 AM to 2 PM');
      expect(bikes.area, 'Outside the dorm');
      expect(bikes.contactNote, 'Message me here first');
      final ReviewService resumes = queue.firstWhere((ReviewService s) => s.id == 'svc-2');
      expect(resumes.priceNote, isNotNull);
      expect(resumes.hours, isNull, reason: 'left empty by its owner');
    });

    test('turning down needs a reason of 3 to 300 characters, which is kept and logged', () async {
      final DemoAdminApi api = staff();
      for (final String? bad in <String?>[null, '', '  no ', 'x' * 301]) {
        final AdminProblem p = (await api.decideService('svc-1', approve: false, reason: bad))!;
        expect(p.kind, AdminProblemKind.invalid, reason: '$bad');
        expect(p.field, reasonField);
        expect(p.sentence, 'Say in 3 to 300 characters why the service is turned down. Its owner will read it.');
      }
      expect((await api.reviewQueue()).valueOrNull!.rows, hasLength(2), reason: 'a refused reason decides nothing');

      expect(await api.decideService('svc-1', approve: false, reason: '  The price   or hours are missing. '), isNull);
      expect((await api.reviewQueue()).valueOrNull!.rows.map((ReviewService s) => s.id), <String>['svc-2']);
      final DemoAdminApi dev = developer();
      // Each stand-in has its own made-up data, so the same steps are taken again to read the row back.
      expect(await dev.decideService('svc-1', approve: false, reason: 'The price or hours are missing.'), isNull);
      final ServiceRow row = (await dev.findServices(query: 'Weekend Bike')).valueOrNull!.rows.single;
      expect(row.state, ServiceState.rejected);
      expect(row.reviewNote, 'The price or hours are missing.');
      expect(
        (await dev.auditLog()).valueOrNull!.first.detail,
        'Turned down "Weekend Bike Repair": The price or hours are missing.',
      );
      // Approving needs none, and clears nothing it should keep.
      expect(await dev.decideService('svc-2', approve: true), isNull);
      expect(
        (await dev.findServices(query: 'Resume Proofreading')).valueOrNull!.rows.single.state,
        ServiceState.available,
      );
    });
  });

  group('Looking For posts', () {
    test('found by title, college and state; closing takes an open post off the board', () async {
      final DemoAdminApi api = developer();
      final AdminList<RequestRow> all = (await api.findRequests()).valueOrNull!;
      expect(all.total, seedRequests.length + seedSampleRequests.length);
      expect((await api.findRequests(collegeId: sampleCollegeId)).valueOrNull!.rows, hasLength(2));
      final RequestRow ride = (await api.findRequests(query: 'monsey')).valueOrNull!.rows.single;
      expect(ride.state, RequestState.open);
      expect(ride.budgetCents, 1500);
      expect(ride.requesterUsername, 'moshe.kaplowitz');
      expect(ride.expiresAt.isAfter(now), isTrue);

      expect(await api.closeRequest(ride.id, reason: why), isNull);
      final RequestRow closed = (await api.findRequests(query: 'monsey')).valueOrNull!.rows.single;
      expect(closed.state, RequestState.expired);
      expect(closed.expiresAt, now);
      expect((await api.closeRequest(ride.id, reason: why))!.sentence, 'Only an open request can be closed.');
      final RequestRow settled = (await api.findRequests(state: RequestState.settled)).valueOrNull!.rows.first;
      expect((await api.closeRequest(settled.id, reason: why))!.sentence, 'Only an open request can be closed.');
      expect((await api.auditLog()).valueOrNull!.single.detail, 'Closed the request "${ride.title}". Reason: $why');
    });

    test('deleting needs the title typed and a fresh sign-in, and removes what the preview counted', () async {
      final DemoAdminApi api = developer();
      final RequestRow post = (await api.findRequests(state: RequestState.settled)).valueOrNull!.rows.first;
      final PurgeReport preview = (await api.previewDeleteRequest(post.id)).valueOrNull!;
      expect(preview.counts.last, const PurgeCount('requests', 1));
      expect(preview.counts.first.what, 'bounty claims', reason: 'a settled post has at least one offer');
      expect(
        (await api.deleteRequest(post.id, 'something else', reason: why)).problemOrNull!.sentence,
        "Type the request's title exactly to delete it.",
      );
      api.signInIsStale = true;
      expect((await api.deleteRequest(post.id, post.title)).problemOrNull!.kind, AdminProblemKind.signInAgain);
      api.noteFreshSignIn();
      expect((await api.deleteRequest(post.id, post.title, reason: why)).valueOrNull!.counts, preview.counts);
      expect((await api.findRequests(query: post.title)).valueOrNull!.rows, isEmpty);
    });

    test("a deleted student's posts go with them, and the preview says so", () async {
      final DemoAdminApi api = developer();
      expect((await api.findRequests(query: 'monsey')).valueOrNull!.rows, hasLength(1));
      final PurgeReport preview = (await api.previewDeleteStudent('s1')).valueOrNull!;
      expect(preview.counts, contains(const PurgeCount('requests', 2)));
      await api.deleteStudent('s1', 'moshe.kaplowitz');
      expect((await api.findRequests(query: 'monsey')).valueOrNull!.rows, isEmpty);
    });
  });

  group('categories', () {
    test('without the category list handed in, the calls say so instead of inventing one', () async {
      final AdminProblem p = (await developer().categories(CategoryBoardKind.item)).problemOrNull!;
      expect(p.kind, AdminProblemKind.failed);
      expect(p.sentence, 'The practice category list is not connected here.');
    });

    test('the three boards list their rows in order, with marks and how many posts use each', () async {
      final (DemoAdminApi api, _) = await withCategories();
      final List<CategoryRow> items = (await api.categories(CategoryBoardKind.item)).valueOrNull!;
      expect(items.first.name, 'Textbooks & course materials');
      expect(items.first.isTopLevel, isTrue);
      expect(items[1].parentId, items.first.id);
      CategoryRow item(String slug) => items.firstWhere((CategoryRow c) => c.slug == slug);
      expect(item('meals').freeOnly, isTrue);
      expect(item('other').protected, isTrue);
      expect(item('textbooks').uses, greaterThan(0), reason: "the practice Home's listings");

      final List<CategoryRow> services = (await api.categories(CategoryBoardKind.service)).valueOrNull!;
      expect(services.every((CategoryRow c) => c.isTopLevel), isTrue);
      expect(services.last.slug, 'other-service');
      expect(services.last.protected, isTrue);
      // The dashboard's own made-up services are counted under their categories.
      final int tutoring = seedServices.where((SeedService s) => s.$2 == 'Tutoring & lessons').length;
      expect(services.firstWhere((CategoryRow c) => c.slug == 'tutoring-lessons').uses, tutoring + 2);

      final List<CategoryRow> requests = (await api.categories(CategoryBoardKind.request)).valueOrNull!;
      expect(requests.map((CategoryRow c) => c.name), <String>['Gigs & jobs', 'Rides']);
      expect(requests.last.uses, greaterThan(0));
      expect((await staff().categories(CategoryBoardKind.item)).problemOrNull!.kind, AdminProblemKind.notAllowed);
    });

    test('a rename reaches the app at once: its slug stays, and Home reads the new name', () async {
      final (DemoAdminApi api, ProviderContainer c) = await withCategories();
      final List<CategoryRow> after = (await api.updateCategory(
        'electronics',
        name: ' Tech  and gadgets ',
        freeOnly: false,
      )).valueOrNull!;
      final CategoryRow row = after.firstWhere((CategoryRow r) => r.id == 'electronics');
      expect(row.name, 'Tech and gadgets');
      expect(row.slug, 'electronics');
      expect(c.read(categoryCatalogProvider).nameOf('electronics'), 'Tech and gadgets');
      expect(
        c.read(categoryCatalogProvider).offeredTopLevel.map((CatalogCategory t) => t.name),
        contains('Tech and gadgets'),
      );
      final AuditEntry line = (await api.auditLog()).valueOrNull!.single;
      expect(line.action, 'category.update');
      expect(line.detail, 'Category electronics: renamed "Electronics" to "Tech and gadgets".');
      // Saving it as it is changes nothing and adds no line.
      await api.updateCategory('electronics', name: 'Tech and gadgets', freeOnly: false);
      expect((await api.auditLog()).valueOrNull, hasLength(1));
      // A renamed service category shows under its new name on the Services list too.
      await api.updateCategory('tech-repair', name: 'Repairs', freeOnly: false);
      expect((await api.findServices(query: 'Phone Screen')).valueOrNull!.rows.single.categoryName, 'Repairs');
    });

    test('refusals name the entry at fault, in the server\'s sentences', () async {
      final (DemoAdminApi api, _) = await withCategories();
      Future<AdminProblem> add(CategoryBoardKind board, String name, {String? parent, bool free = false}) async =>
          (await api.addCategory(board: board, name: name, parentId: parent, freeOnly: free)).problemOrNull!;

      AdminProblem p = await add(CategoryBoardKind.item, 'x');
      expect(p.kind, AdminProblemKind.invalid);
      expect(p.field, 'name');
      expect(p.sentence, 'A category name is 2 to 60 characters.');
      p = await add(CategoryBoardKind.item, 'electronics');
      expect(p.field, 'name');
      expect(p.sentence, 'A category at this level already has that name.');
      p = await add(CategoryBoardKind.item, 'Chargers', parent: 'phones');
      expect(p.field, 'parentId');
      expect(p.sentence, 'A category inside another one cannot hold categories of its own.');
      p = await add(CategoryBoardKind.service, 'Free help', free: true);
      expect(p.field, 'freeOnly');
      expect(p.sentence, 'Only a category of items can be for free items only.');
      p = (await api.reorderCategories(board: CategoryBoardKind.request, orderedIds: <String>['rides'])).problemOrNull!;
      expect(p.field, 'orderedIds');
      p = (await api.setCategoryRetired('other', retired: true)).problemOrNull!;
      expect(p.kind, AdminProblemKind.notAllowed);
      expect(p.sentence, '"Other" is where posts go when nothing else fits, so it cannot be retired.');
      expect((await api.setCategoryRetired('nothing', retired: true)).problemOrNull!.sentence, 'No such category.');
      expect((await api.auditLog()).valueOrNull, isEmpty, reason: 'a refusal changes nothing');
    });

    test('add, reorder, retire and bring back, each with its line in the log', () async {
      final (DemoAdminApi api, ProviderContainer c) = await withCategories();
      List<CategoryRow> rows = (await api.addCategory(
        board: CategoryBoardKind.item,
        name: 'Dorm supplies',
      )).valueOrNull!;
      final CategoryRow added = rows.firstWhere((CategoryRow r) => r.slug == 'dorm-supplies');
      expect(added.isTopLevel, isTrue);
      expect(c.read(categoryCatalogProvider).offeredTopLevel.last.slug, 'dorm-supplies');
      rows = (await api.addCategory(
        board: CategoryBoardKind.item,
        name: 'Free bedding',
        parentId: added.id,
        freeOnly: true,
      )).valueOrNull!;
      expect(rows.firstWhere((CategoryRow r) => r.slug == 'free-bedding').parentId, 'dorm-supplies');

      // The Looking For board's two categories swap places.
      rows = (await api.reorderCategories(
        board: CategoryBoardKind.request,
        orderedIds: <String>['rides', 'gigs-jobs'],
      )).valueOrNull!;
      expect(rows.map((CategoryRow r) => r.slug), <String>['rides', 'gigs-jobs']);

      rows = (await api.setCategoryRetired('vehicles', retired: true)).valueOrNull!;
      expect(rows.firstWhere((CategoryRow r) => r.slug == 'vehicles').retired, isTrue);
      expect(c.read(categoryCatalogProvider).isClosed('vehicles'), isTrue);
      rows = (await api.setCategoryRetired('vehicles', retired: false)).valueOrNull!;
      expect(rows.firstWhere((CategoryRow r) => r.slug == 'vehicles').retired, isFalse);

      final List<AuditEntry> log = (await api.auditLog()).valueOrNull!;
      expect(log.map((AuditEntry e) => e.action), <String>[
        'category.reopen',
        'category.retire',
        'category.reorder',
        'category.add',
        'category.add',
      ]);
      expect(log.last.detail, 'Added the item category "Dorm supplies" (dorm-supplies).');
      expect(log[3].detail, 'Added the item category "Free bedding" (free-bedding), free items only.');
      expect(log[1].detail, 'Retired the item category "Vehicles" (vehicles).');
    });
  });

  group('rules', () {
    test('the eleven rules start at their defaults, in four groups', () async {
      final List<RuleRow> rules = (await developer().rules()).valueOrNull!;
      // Eleven since the expiry warning and the clean-up's switch (export F, 2026-12-27).
      expect(rules, hasLength(11));
      expect(
        rules.map((RuleRow r) => r.group).toSet(),
        <String>{'Interest scoring', 'Keeping posts', 'Ratings', 'Staff'},
      );
      expect(rules.every((RuleRow r) => !r.changed && r.value == r.defaultValue), isTrue);
      final RuleRow fade = rules.firstWhere((RuleRow r) => r.key == 'interest.half_life_days');
      expect(fade.value, '30');
      expect(fade.kind, RuleKind.days);
      expect((fade.min, fade.max), (1.0, 365.0));
      final RuleRow warning = rules.firstWhere((RuleRow r) => r.key == 'looking_for.expiry_warning_days');
      expect((warning.value, warning.kind, warning.min, warning.max), ('3', RuleKind.days, 1.0, 14.0));
      final RuleRow cleanup = rules.firstWhere((RuleRow r) => r.key == 'cleanup.deletes_on');
      expect((cleanup.value, cleanup.kind, cleanup.min, cleanup.max), ('1', RuleKind.wholeNumber, 0.0, 1.0));
      expect((await staff().rules()).problemOrNull!.kind, AdminProblemKind.notAllowed);
    });

    test('a change is kept with who made it and when; back to default forgets it; both are logged', () async {
      final DemoAdminApi api = developer();
      List<RuleRow> rules = (await api.setRule('interest.bookmark_points', ' 2.50 ')).valueOrNull!;
      RuleRow row = rules.firstWhere((RuleRow r) => r.key == 'interest.bookmark_points');
      expect(row.value, '2.5');
      expect(row.changed, isTrue);
      expect(row.updatedByUsername, 'lcm.developer');
      expect(row.updatedAt, now);
      expect(
        (await api.auditLog()).valueOrNull!.first.detail,
        'Changed "Bookmarking" (interest.bookmark_points) from 3 to 2.5 points.',
      );
      // Saving the same value again adds no line.
      await api.setRule('interest.bookmark_points', '2.5');
      expect((await api.auditLog()).valueOrNull, hasLength(1));

      rules = (await api.resetRule('interest.bookmark_points')).valueOrNull!;
      row = rules.firstWhere((RuleRow r) => r.key == 'interest.bookmark_points');
      expect(row.value, '3');
      expect(row.changed, isFalse);
      expect(row.updatedByUsername, isNull);
      expect(
        (await api.auditLog()).valueOrNull!.first.detail,
        'Reset "Bookmarking" (interest.bookmark_points) from 2.5 to its default, 3 points.',
      );
      await api.resetRule('interest.bookmark_points');
      expect((await api.auditLog()).valueOrNull, hasLength(2), reason: 'already at its default: nothing to log');
    });

    test('a value of the wrong kind or outside the range is refused, naming the rule', () async {
      final DemoAdminApi api = developer();
      for (final String bad in <String>['', 'lots', '0', '366', '2.5']) {
        final AdminProblem p = (await api.setRule('retention.unlisted_days', bad)).problemOrNull!;
        expect(p.kind, AdminProblemKind.invalid, reason: bad);
        expect(p.field, 'retention.unlisted_days');
        expect(p.sentence, 'Keeping an unlisted post takes a whole number of days from 1 to 365.');
      }
      expect(
        (await api.setRule('interest.view_points', '20.5')).problemOrNull!.sentence,
        'Opening a listing takes a number from 0 to 20.',
      );
      final AdminProblem unknown = (await api.setRule('no.such.rule', '1')).problemOrNull!;
      expect(unknown.field, 'key');
      expect(unknown.sentence, 'There is no rule by that name.');
      expect((await api.auditLog()).valueOrNull, isEmpty);
    });
  });

  group('all-time activity', () {
    test('about five months of days, oldest first, ending today, with totals that add up', () async {
      final LifetimeActivity lander = (await developer().lifetimeActivity(collegeId: landerCollegeId)).valueOrNull!;
      expect(lander.collegeName, 'Lander College');
      expect(lander.days, hasLength(demoActivityDays + 1));
      expect(lander.countingSince, DateTime(2026, 12, 2 - demoActivityDays));
      expect(lander.days.first.day, lander.countingSince);
      expect(lander.days.last.day, DateTime(2026, 12, 2));
      expect(lander.listings, lander.days.fold<int>(0, (int sum, DailyCount d) => sum + d.listings));
      expect(lander.signUps, greaterThan(0));
      expect(lander.messages, greaterThan(lander.listings));
      // Its last 14 days are the 14-day chart's own numbers.
      final CollegeSummary summary = (await developer().collegeSummary()).valueOrNull!;
      final List<DailyCount> tail = lander.days.sublist(lander.days.length - 14);
      for (int i = 0; i < 14; i++) {
        expect(tail[i].day, summary.daily[i].day);
        expect(
          (tail[i].signUps, tail[i].listings, tail[i].messages),
          (summary.daily[i].signUps, summary.daily[i].listings, summary.daily[i].messages),
        );
      }
    });

    test('a developer may ask for every real college together; staff always get their own', () async {
      final DemoAdminApi dev = developer();
      final LifetimeActivity all = (await dev.lifetimeActivity()).valueOrNull!;
      final LifetimeActivity lander = (await dev.lifetimeActivity(collegeId: landerCollegeId)).valueOrNull!;
      final LifetimeActivity sample = (await dev.lifetimeActivity(collegeId: sampleCollegeId)).valueOrNull!;
      expect(all.collegeId, isNull);
      expect(all.collegeName, isNull);
      expect(all.listings, lander.listings + sample.listings);
      expect(all.signUps, lander.signUps + sample.signUps);
      expect(all.messages, lander.messages + sample.messages);

      final LifetimeActivity mine = (await staff().lifetimeActivity(collegeId: sampleCollegeId)).valueOrNull!;
      expect(mine.collegeId, landerCollegeId);
      expect(mine.listings, lander.listings);
      expect((await dev.lifetimeActivity(collegeId: 'nowhere')).problemOrNull!.sentence, 'No such college.');
    });

    test('the test-data college is never counted, and asking for it is refused', () async {
      final DemoAdminApi dev = developer();
      final int before = (await dev.lifetimeActivity()).valueOrNull!.listings;
      final String demoId = (await dev.populateDemo()).valueOrNull!.collegeId!;
      expect(
        (await dev.lifetimeActivity(collegeId: demoId)).problemOrNull!.sentence,
        'The test data college is not counted: its posts are dated years back on purpose.',
      );
      expect((await dev.lifetimeActivity()).valueOrNull!.listings, before);
    });

    test('reset needs the words typed and a fresh sign-in; then the chart is empty and counts from now', () async {
      final DemoAdminApi dev = developer();
      expect((await staff().resetLifetimeActivity(resetActivityWord))!.kind, AdminProblemKind.notAllowed);
      final AdminProblem wrong = (await dev.resetLifetimeActivity('reset'))!;
      expect(wrong.field, confirmField);
      expect(wrong.sentence, 'Type "reset activity" to empty the lifetime chart.');
      dev.signInIsStale = true;
      expect((await dev.resetLifetimeActivity(resetActivityWord))!.kind, AdminProblemKind.signInAgain);
      dev.noteFreshSignIn();
      expect(await dev.resetLifetimeActivity(' Reset Activity '), isNull);

      final LifetimeActivity after = (await dev.lifetimeActivity()).valueOrNull!;
      expect(after.days, hasLength(1));
      expect(after.countingSince, DateTime(2026, 12, 2));
      expect((after.signUps, after.listings, after.messages), (0, 0, 0));
      final AuditEntry line = (await dev.auditLog()).valueOrNull!.first;
      expect(line.action, 'activity.reset');
      expect(line.detail, startsWith('Reset the lifetime activity chart: removed 300 saved days;'));
      // Nothing else was touched: the 14-day chart still has its numbers.
      final CollegeSummary summary = (await dev.collegeSummary()).valueOrNull!;
      expect(summary.daily.fold<int>(0, (int sum, DailyCount d) => sum + d.listings), greaterThan(0));
      // Days after the reset count again.
      now = now.add(const Duration(days: 3));
      expect((await dev.lifetimeActivity()).valueOrNull!.days, hasLength(4));
    });
  });
}
