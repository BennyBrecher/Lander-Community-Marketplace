// The Categories page: who may edit the taxonomy, adding, renaming, reordering and retiring, and that nothing
// new can be filed under a retired category while old posts keep theirs.
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given the seeded taxonomy, a developer, a staff member and a student',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent developer;
      late TestStudent staff;
      late TestStudent student;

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
        student = await makeStudent(sessionBuilder);
      });
      setUp(resetRateLimits);

      Future<Category> bySlug(String slug) async =>
          (await Category.db.findFirstRow(
            session,
            where: (t) => t.slug.equals(slug),
          ))!;

      Future<AdminAudit> lastLine(String action) async =>
          (await AdminAudit.db.findFirstRow(
            session,
            where: (t) => t.action.equals(action),
            orderBy: (t) => t.id.desc(),
          ))!;

      String unique(String name) =>
          '$name ${requestId().substring(0, 6).replaceAll(RegExp('[0-9]'), 'x')}';

      test('when a student or staff calls any Categories action then it is '
          'refused and nothing changes', () async {
        final textbooks = await bySlug('textbooks');
        for (final who in [student, staff]) {
          final answers = [
            (await endpoints.admin.listCategoriesAdmin(who.calls)).outcome,
            (await endpoints.admin.addCategory(
              who.calls,
              CategoryKind.item,
              null,
              'Bicycles',
              false,
            )).outcome,
            (await endpoints.admin.updateCategory(
              who.calls,
              textbooks.id!,
              'Books',
              false,
            )).outcome,
            (await endpoints.admin.reorderCategories(
              who.calls,
              CategoryKind.request,
              null,
              [],
            )).outcome,
            (await endpoints.admin.setCategoryRetired(
              who.calls,
              textbooks.id!,
              true,
            )).outcome,
          ];
          expect(answers.map((o) => o.code).toSet(), {OutcomeCode.forbidden});
        }
        final after = await bySlug('textbooks');
        expect(after.name, 'Textbooks');
        expect(after.retiredAt, isNull);
      });

      test('when a developer lists one board then every row comes with its '
          'uses and the catch-all is protected', () async {
        final seller = await makeStudent(sessionBuilder);
        await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(categorySlug: 'textbooks'),
          requestId(),
        );
        final result = await endpoints.admin.listCategoriesAdmin(
          developer.calls,
          kind: CategoryKind.item,
        );
        expect(result.outcome.code, OutcomeCode.success);
        expect(result.categories.map((c) => c.kind).toSet(), {
          CategoryKind.item,
        });
        final textbooks = result.categories.singleWhere(
          (c) => c.slug == 'textbooks',
        );
        expect(textbooks.uses, greaterThanOrEqualTo(1));
        expect(textbooks.protected, isFalse);
        expect(
          result.categories.singleWhere((c) => c.slug == 'other').protected,
          isTrue,
        );

        final services = await endpoints.admin.listCategoriesAdmin(
          developer.calls,
          kind: CategoryKind.service,
        );
        expect(
          services.categories
              .singleWhere((c) => c.slug == 'other-service')
              .protected,
          isTrue,
        );
        final all = await endpoints.admin.listCategoriesAdmin(developer.calls);
        expect(
          all.categories.length,
          await Category.db.count(session),
        );
      });

      test('when a developer adds categories then each gets a slug from its '
          'name, goes last, and two levels is the limit', () async {
        final name = unique('Bicycles');
        final added = await endpoints.admin.addCategory(
          developer.calls,
          CategoryKind.item,
          null,
          '  $name ',
          false,
        );
        expect(added.outcome.code, OutcomeCode.success);
        final top = added.categories.singleWhere((c) => c.name == name);
        expect(top.slug, name.toLowerCase().replaceAll(' ', '-'));
        expect(top.parentId, isNull);
        final topLevel = added.categories.where((c) => c.parentId == null);
        expect(
          top.sortOrder,
          topLevel.map((c) => c.sortOrder).reduce((a, b) => a > b ? a : b),
        );
        expect((await lastLine('category.add')).targetId, top.id);

        final child = await endpoints.admin.addCategory(
          developer.calls,
          CategoryKind.item,
          top.id,
          'Road bikes',
          true,
        );
        final road = child.categories.singleWhere(
          (c) => c.parentId == top.id,
        );
        expect(road.freeOnly, isTrue);
        expect(road.sortOrder, greaterThan(top.sortOrder));

        final grandchild = await endpoints.admin.addCategory(
          developer.calls,
          CategoryKind.item,
          road.id,
          'Racing frames',
          false,
        );
        expect(grandchild.outcome.code, OutcomeCode.invalid_input);
        expect(grandchild.outcome.field, 'parentId');

        final twin = await endpoints.admin.addCategory(
          developer.calls,
          CategoryKind.item,
          top.id,
          'road BIKES',
          false,
        );
        expect(twin.outcome.field, 'name');

        // Same name under another parent: allowed, and the slug gets a number to stay unique.
        final electronics = await bySlug('electronics');
        final second = await endpoints.admin.addCategory(
          developer.calls,
          CategoryKind.item,
          electronics.id,
          'Textbooks',
          false,
        );
        expect(
          second.categories
              .singleWhere(
                (c) => c.parentId == electronics.id && c.name == 'Textbooks',
              )
              .slug,
          'textbooks-2',
        );

        final freeService = await endpoints.admin.addCategory(
          developer.calls,
          CategoryKind.service,
          null,
          'Free haircuts',
          true,
        );
        expect(freeService.outcome.field, 'freeOnly');

        final wrongBoard = await endpoints.admin.addCategory(
          developer.calls,
          CategoryKind.service,
          electronics.id,
          'Phone repair',
          false,
        );
        expect(wrongBoard.outcome.field, 'parentId');
      });

      test('when a developer renames a category then the slug stays and the '
          'log says what changed', () async {
        final rides = await bySlug('rides');
        final result = await endpoints.admin.updateCategory(
          developer.calls,
          rides.id!,
          'Rides & carpools',
          false,
        );
        expect(result.outcome.code, OutcomeCode.success);
        expect(result.categories.map((c) => c.kind).toSet(), {
          CategoryKind.request,
        });
        final after = await bySlug('rides');
        expect(after.name, 'Rides & carpools');
        expect(after.slug, 'rides');
        expect(
          (await lastLine('category.update')).detail,
          contains('to "Rides & carpools"'),
        );
        await endpoints.admin.updateCategory(
          developer.calls,
          rides.id!,
          'Rides',
          false,
        );
      });

      test('when a developer reorders a level then it must name exactly '
          'that level, and the order is rewritten', () async {
        final services = (await endpoints.admin.listCategoriesAdmin(
          developer.calls,
          kind: CategoryKind.service,
        )).categories.where((c) => c.parentId == null).toList();
        final ids = [for (final c in services) c.id];

        final missing = await endpoints.admin.reorderCategories(
          developer.calls,
          CategoryKind.service,
          null,
          ids.sublist(1),
        );
        expect(missing.outcome.code, OutcomeCode.invalid_input);
        expect(missing.outcome.field, 'orderedIds');
        final doubled = await endpoints.admin.reorderCategories(
          developer.calls,
          CategoryKind.service,
          null,
          [...ids.sublist(1), ids[1]],
        );
        expect(doubled.outcome.code, OutcomeCode.invalid_input);

        final reversed = ids.reversed.toList();
        final result = await endpoints.admin.reorderCategories(
          developer.calls,
          CategoryKind.service,
          null,
          reversed,
        );
        expect(result.outcome.code, OutcomeCode.success);
        expect(
          [
            for (final c in result.categories)
              if (c.parentId == null) c.id,
          ],
          reversed,
        );
        // The level kept the numbers it held.
        expect(
          {for (final c in result.categories) c.sortOrder},
          {for (final c in services) c.sortOrder},
        );
        await endpoints.admin.reorderCategories(
          developer.calls,
          CategoryKind.service,
          null,
          ids,
        );
      });

      test('when a category is retired then new posts are refused under it '
          'and under its children, old posts keep it, and the app sees the '
          'flag', () async {
        final seller = await makeStudent(sessionBuilder);
        final kept = (await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(categorySlug: 'calculators-study-supplies'),
          requestId(),
        )).listingId!;
        final parent = await bySlug('textbooks-course-materials');
        final child = await bySlug('textbooks');

        final retired = await endpoints.admin.setCategoryRetired(
          developer.calls,
          parent.id!,
          true,
        );
        expect(retired.outcome.code, OutcomeCode.success);
        expect(
          retired.categories.singleWhere((c) => c.id == parent.id).retired,
          isTrue,
        );
        expect((await lastLine('category.retire')).targetId, parent.id);

        final refused = await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(categorySlug: 'textbooks'),
          requestId(),
        );
        expect(refused.outcome.code, OutcomeCode.invalid_input);
        expect(refused.outcome.field, 'categorySlug');
        expect(refused.outcome.reason, 'This category is no longer offered.');

        // The listing already filed under a closed child can still be edited without moving.
        final edited = await endpoints.listings.updateMyListing(
          seller.calls,
          kept,
          fixedDraft(
            title: 'Graphing calculator',
            categorySlug: 'calculators-study-supplies',
          ),
        );
        expect(edited.outcome.code, OutcomeCode.success);

        final taxonomy = await endpoints.listings.listCategories(
          student.calls,
        );
        final views = {for (final c in taxonomy.categories) c.slug: c};
        expect(views['textbooks-course-materials']!.retired, isTrue);
        expect(views['textbooks']!.retired, isTrue);
        expect(views['electronics']!.retired, isFalse);
        expect(
          taxonomy.categories,
          hasLength(await Category.db.count(session)),
        );

        final reopened = await endpoints.admin.setCategoryRetired(
          developer.calls,
          parent.id!,
          false,
        );
        expect(reopened.outcome.code, OutcomeCode.success);
        expect((await bySlug(child.slug)).retiredAt, isNull);
        final allowed = await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(categorySlug: 'textbooks'),
          requestId(),
        );
        expect(allowed.outcome.code, OutcomeCode.success);
      });

      test('when a developer retires a protected catch-all or a board\'s '
          'last open category then it is refused', () async {
        for (final slug in ['other', 'other-service']) {
          final result = await endpoints.admin.setCategoryRetired(
            developer.calls,
            (await bySlug(slug)).id!,
            true,
          );
          expect(result.outcome.code, OutcomeCode.forbidden);
          expect((await bySlug(slug)).retiredAt, isNull);
        }

        final gigs = await bySlug('gigs-jobs');
        final rides = await bySlug('rides');
        expect(
          (await endpoints.admin.setCategoryRetired(
            developer.calls,
            gigs.id!,
            true,
          )).outcome.code,
          OutcomeCode.success,
        );
        final last = await endpoints.admin.setCategoryRetired(
          developer.calls,
          rides.id!,
          true,
        );
        expect(last.outcome.code, OutcomeCode.forbidden);
        expect(last.outcome.reason, contains('last open category'));
        expect((await bySlug('rides')).retiredAt, isNull);
        await endpoints.admin.setCategoryRetired(
          developer.calls,
          gigs.id!,
          false,
        );
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
