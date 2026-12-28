// A change of the list of majors that meets a buyer rating a seller (export F addendum, A2; the review's D1). The
// rating saves no major, so it takes no majors lock; it locks the listing and then the seller. The rewrite of a
// rename, a merge or a start has to go the same way round, listings before students, or the two wait on each other
// and PostgreSQL ends one of them. The tests hold a student's row, so they decide who waits where.
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/shared/schema_extras.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given a sold listing tagged with its seller\'s major',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent developer;
      late TestStudent seller;
      late TestStudent second;
      late TestStudent buyer;
      late int listingId;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
      });

      Future<void> saveMajor(TestStudent who, String major) =>
          Student.db.updateById(
            session,
            who.id,
            columnValues: (t) => [t.major(major)],
          );

      Future<void> tag(List<String> majors) => Listing.db.updateById(
        session,
        listingId,
        columnValues: (t) => [t.majors(majors)],
      );

      Future<int> idOf(String name) async => (await Major.db.findFirstRow(
        session,
        where: (t) => t.name.equals(name),
      ))!.id!;

      setUp(() async {
        resetRateLimits();
        await session.db.unsafeExecute('UPDATE student SET major = NULL');
        await session.db.unsafeExecute('UPDATE listing SET majors = NULL');
        await Major.db.deleteWhere(session, where: (t) => t.id.notEquals(0));
        await SchemaExtras.apply(session);

        // The seller has the lower id: a rewrite locks them first and then waits at the second student.
        seller = await makeStudent(sessionBuilder);
        second = await makeStudent(sessionBuilder);
        buyer = await makeStudent(sessionBuilder);
        expect(second.id, greaterThan(seller.id));
        await saveMajor(seller, 'Biology');
        await saveMajor(second, 'Biology');

        final created = await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(title: 'Campbell Biology').copyWith(majors: ['Biology']),
          requestId(),
        );
        expect(created.outcome.code, OutcomeCode.success);
        listingId = created.listingId!;

        // Both write in a chat about it, and the seller names the buyer: now the buyer may rate them.
        final started = await endpoints.chat.startConversation(
          buyer.calls,
          ConversationContextKind.listing,
          listingId,
          'Is it still for sale?',
          requestId(),
        );
        expect(started.outcome.code, OutcomeCode.success);
        final reply = await endpoints.chat.sendMessage(
          seller.calls,
          started.conversationId!,
          'Yes, come by.',
          requestId(),
        );
        expect(reply.outcome.code, OutcomeCode.success);
        final sold = await endpoints.listings.delistMyListing(
          seller.calls,
          listingId,
          saleOutcome: ListingSaleOutcome.sold_to_student,
          buyerId: buyer.id,
        );
        expect(sold.outcome.code, OutcomeCode.success);
      });

      /// Starts [change], lets it wait at the second student, starts the buyer's rating of the seller, then lets both
      /// go on. Both must succeed, and the seller and the listing must read [name].
      Future<void> meetsTheRating(
        Future<void> Function() change,
        String name,
      ) async {
        final held = await holdRow(session, 'student', second.id);
        addTearDown(held.release);
        final changed = change();
        await waitForLockWaiters(session, 1);
        final rated = endpoints.ratings.rateListingSeller(
          buyer.calls,
          listingId,
          5,
          body: 'Good as new.',
        );
        await waitForLockWaiters(session, 2);
        await held.release();

        await changed;
        expect((await rated).outcome.code, OutcomeCode.success);
        expect((await Student.db.findById(session, seller.id))!.major, name);
        expect((await Student.db.findById(session, second.id))!.major, name);
        expect((await Listing.db.findById(session, listingId))!.majors, [name]);
        expect(
          await Rating.db.count(
            session,
            where: (t) =>
                t.raterId.equals(buyer.id) & t.ratedStudentId.equals(seller.id),
          ),
          1,
        );
      }

      test('A2.25: when a major is renamed while a buyer rates a seller who '
          'has it, for a listing that carries it, then both go '
          'through', () async {
        final biology = await idOf('Biology');
        await meetsTheRating(() async {
          final renamed = await endpoints.admin.updateMajor(
            developer.calls,
            biology,
            'Life Sciences',
          );
          expect(renamed.outcome.code, OutcomeCode.success);
        }, 'Life Sciences');
      });

      test('A2.26: when a major is merged into another while a buyer rates a '
          'seller who has it then both go through', () async {
        final biology = await idOf('Biology');
        final psychology = await idOf('Psychology');
        await meetsTheRating(() async {
          final merged = await endpoints.admin.mergeMajor(
            developer.calls,
            biology,
            psychology,
          );
          expect(merged.outcome.code, OutcomeCode.success);
        }, 'Psychology');
      });

      test('A2.27: when a start moves a seller under one former name and their '
          'listing under another while a buyer rates them then both go '
          'through', () async {
        await saveMajor(seller, 'Business Management');
        await saveMajor(second, 'Business Management');
        await tag(['Marketing']);
        // A start that went name by name would lock the students of the first before the listings of the second.
        await meetsTheRating(
          () => SchemaExtras.apply(session),
          'Management/Marketing',
        );
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
