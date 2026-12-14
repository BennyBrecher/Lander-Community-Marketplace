// The database extras: the starting rows, the check constraints and the search table exist on a fresh database,
// applying them again changes nothing, and a category edited on the dashboard is never overwritten by the seed.
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/listings/category_seed.dart';
import 'package:lcm_server/src/shared/schema_extras.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given a fresh database',
    (sessionBuilder, endpoints) {
      late Session session;
      setUpAll(() async {
        session = sessionBuilder.build();
        await SchemaExtras.ensure(session);
      });

      test('when the extras ran then Lander and the whole category list '
          'are there', () async {
        final college = await lander(session);
        expect(college.name, 'Lander College for Men');
        expect(college.emailDomains, ['touro.edu']);

        final categories = await Category.db.find(session);
        expect(categories, hasLength(categorySeed.length));
        final bySlug = {for (final c in categories) c.slug: c};
        final textbooks = bySlug['textbooks']!;
        expect(textbooks.parentId, bySlug['textbooks-course-materials']!.id);
        expect(textbooks.kind, CategoryKind.item);
      });

      test('when the extras run a second time then nothing is added and '
          'nothing fails', () async {
        final before = await Category.db.count(session);
        await SchemaExtras.apply(session);
        expect(await Category.db.count(session), before);
        expect(await College.db.count(session), 1);
      });

      test('when a seeded category was edited on the dashboard then the '
          'extras leave every edit in place', () async {
        final textbooks = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('textbooks'),
        ))!;
        final electronics = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('electronics'),
        ))!;
        final retiredAt = DateTime.utc(2026, 12, 1, 12);
        final edited = await Category.db.updateRow(
          session,
          textbooks.copyWith(
            name: 'Course books',
            sortOrder: 9999,
            parentId: electronics.id,
            freeOnly: true,
            retiredAt: retiredAt,
          ),
        );

        await SchemaExtras.apply(session);

        final after = (await Category.db.findById(session, textbooks.id!))!;
        expect(after.name, 'Course books');
        expect(after.sortOrder, 9999);
        expect(after.parentId, electronics.id);
        expect(after.freeOnly, isTrue);
        expect(after.retiredAt, retiredAt);
        expect(after, isNot(same(edited)));

        // Put it back for the tests below.
        await Category.db.updateRow(session, textbooks);
      });

      test('when a seeded category is missing then the extras add it back '
          'as the team listed it', () async {
        await Category.db.deleteWhere(
          session,
          where: (t) => t.slug.equals('rides'),
        );
        expect(
          await Category.db.count(
            session,
            where: (t) => t.slug.equals('rides'),
          ),
          0,
        );

        await SchemaExtras.apply(session);

        final seed = categorySeed.singleWhere((c) => c.slug == 'rides');
        final back = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('rides'),
        ))!;
        expect(back.name, seed.name);
        expect(back.kind, seed.kind);
        expect(back.sortOrder, seed.sortOrder);
        expect(back.retiredAt, isNull);
        expect(await Category.db.count(session), categorySeed.length);
      });

      test(
        'when a row breaks a rule then the database itself refuses it',
        () async {
          final student = await makeStudent(sessionBuilder);
          final category = (await Category.db.findFirstRow(
            session,
            where: (t) => t.slug.equals('textbooks'),
          ))!;

          Future<void> insertListing(
            String priceSql,
            String format,
            String status,
          ) => session.db.unsafeExecute(
            'INSERT INTO listing (college_id, seller_id, category_id, title, '
            'description, condition, sale_format, price_cents, status) '
            "VALUES (${student.row.collegeId}, ${student.id}, ${category.id}, "
            "'t', 'd', 'good', '$format', $priceSql, '$status')",
          );

          // A price that is not above zero.
          await expectLater(
            insertListing('0', 'fixed', 'available'),
            throwsA(anything),
          );
          // A price on a listing that is not fixed-price.
          await expectLater(
            insertListing('500', 'free', 'available'),
            throwsA(anything),
          );
          // A status word that is not one of the listed ones.
          await expectLater(
            insertListing('500', 'fixed', 'hidden'),
            throwsA(anything),
          );
          // A correct row is accepted, and the trigger files it for search.
          await insertListing('500', 'fixed', 'available');
          final filed = await session.db.unsafeQuery(
            'SELECT count(*) FROM listing_search s JOIN listing l '
            "ON l.id = s.listing_id WHERE l.title = 't'",
          );
          expect(filed.first[0], 1);
        },
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
