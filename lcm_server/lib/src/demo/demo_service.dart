// The demo college, named "LCM Test Data College" on screen (developer dashboard): a second tenant that holds a
// cleaned copy of three years of real marketplace posts, so search can be shown working at full size while
// Lander's own data stays untouched.
//
// Why a separate college and not a "demo mode": every read in LCM is already scoped to one college (SDD
// 5.4), so a second college is a wall the code enforces everywhere, with nothing new to get wrong. A student
// of Lander can never see a demo listing, and nothing loaded here can leak into Lander's search.
//
// The demo college has no school email ending, so nobody can sign up into it. Its sellers are made-up
// usernames with addresses at seed.lcm.invalid, a name that can never exist, and Keycloak IDs that match no
// sign-in. Populate and Clear only ever touch a college whose is_demo flag is true.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../admin/admin_audit_log.dart';
import '../admin/admin_service.dart';
import '../admin/developer_alerts.dart';
import '../admin/purge.dart';
import '../generated/protocol.dart';
import '../matching/embedding_store.dart';
import '../shared/rule_failure.dart';
import '../shared/schema_extras.dart';
import 'demo_seed.dart';
import 'demo_seed_model.dart';

class DemoService {
  const DemoService({
    this.sellers = demoSeedSellers,
    this.listings = demoSeedListings,
    this.seedVersion = demoSeedVersion,
  });

  /// The college's name and short name. It was "LCM Demo College" (short name "demo") until 2026-12-13, renamed
  /// because "demo college" was easy to confuse with demo mode, the app built with made-up data. Code, files
  /// and the is_demo flag keep the old word.
  static const demoShortName = 'test-data';
  static const demoName = 'LCM Test Data College';

  /// The short name the college had before the rename. A college made then is still found, and renamed the
  /// next time it is loaded.
  static const _oldShortName = 'demo';

  /// The word a developer types to clear the demo college.
  static const clearWord = 'clear test data';

  static const _audit = AdminAuditLog();
  static const _purge = Purge();

  /// The seed rows. The real ones are compiled in from demo_seed.dart; a test hands in a few of its own.
  final List<String> sellers;
  final List<DemoSeedListing> listings;
  final String seedVersion;

  Future<DemoStatus> status(Session session, Student viewer) async {
    final college = await _college(session);
    return DemoStatus(
      collegeId: college?.id,
      collegeName: college?.name,
      sellers: college == null
          ? 0
          : await Student.db.count(
              session,
              where: (t) => t.collegeId.equals(college.id!),
            ),
      listings: college == null
          ? 0
          : await Listing.db.count(
              session,
              where: (t) => t.collegeId.equals(college.id!),
            ),
      seedListings: listings.length,
      seedVersion: seedVersion,
      viewing: college != null && viewer.marketCollegeId == college.id,
    );
  }

  /// Creates the demo college if it is not there, then loads the seed: one student row per made-up seller
  /// and one listing per seed row, each dated as long ago as the post it came from. Refused when the demo
  /// college already holds listings; clear it first.
  Future<void> populate(Session session, Student actor) async {
    await SchemaExtras.ensure(session);
    await session.db.transaction((tx) async {
      var college = await _college(session, tx: tx, lock: true);
      if (college != null && college.shortName != demoShortName) {
        college = await College.db.updateRow(
          session,
          college.copyWith(name: demoName, shortName: demoShortName),
          columns: (t) => [t.name, t.shortName],
          transaction: tx,
        );
      }
      college ??= await College.db.insertRow(
        session,
        College(
          name: demoName,
          shortName: demoShortName,
          emailDomains: const [],
          isDemo: true,
        ),
        transaction: tx,
      );
      final collegeId = college.id!;
      final already = await Listing.db.count(
        session,
        where: (t) => t.collegeId.equals(collegeId),
        transaction: tx,
      );
      if (already > 0) {
        throw RuleFailure.forbidden(
          'The test data college is already loaded. Clear it first to load it '
          'again.',
        );
      }

      final now = DateTime.now().toUtc();
      final oldest = listings.fold<int>(
        0,
        (days, row) => row.daysAgo > days ? row.daysAgo : days,
      );
      final students = await Student.db.insert(session, [
        for (final handle in sellers)
          Student(
            collegeId: collegeId,
            keycloakUserId: const Uuid().v4obj(),
            email: '$handle@$seedEmailDomain',
            username: handle,
            major: 'Demo seller',
            onboardingCompletedAt: now,
            createdAt: now.subtract(Duration(days: oldest + 1)),
          ),
      ], transaction: tx);
      final sellerIds = [for (final student in students) student.id!];

      final categories = {
        for (final category in await Category.db.find(
          session,
          where: (t) => t.kind.equals(CategoryKind.item),
          transaction: tx,
        ))
          category.slug: category,
      };
      final rows = <Listing>[];
      var skipped = 0;
      for (var i = 0; i < listings.length; i++) {
        final seed = listings[i];
        final category = categories[seed.categorySlug];
        if (category == null ||
            seed.seller < 0 ||
            seed.seller >= sellerIds.length ||
            // A free-only category takes no priced listing (the listing table's own rule).
            (category.freeOnly && seed.priceCents != null)) {
          skipped++;
          continue;
        }
        // Spread the posts over the day they fall on, so "newest first" does not tie.
        final posted = now
            .subtract(Duration(days: seed.daysAgo))
            .subtract(Duration(minutes: (i * 37) % 600));
        rows.add(
          Listing(
            collegeId: collegeId,
            sellerId: sellerIds[seed.seller],
            categoryId: category.id!,
            title: seed.title,
            description: seed.description,
            condition: ListingCondition.values.byName(seed.condition),
            saleFormat: seed.priceCents == null
                ? SaleFormat.free
                : SaleFormat.fixed,
            priceCents: seed.priceCents,
            updatedAt: posted,
            createdAt: posted,
          ),
        );
      }
      // The search row of each listing is written by the database's own trigger as the listing is inserted.
      await Listing.db.insert(session, rows, transaction: tx);

      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'demo.populate',
        targetKind: 'college',
        targetId: collegeId,
        collegeId: collegeId,
        detail:
            'Loaded ${rows.length} listings from ${students.length} made-up '
            'sellers (seed $seedVersion'
            '${skipped == 0 ? '' : ', $skipped rows skipped'}).',
      );
    });
    // Committed: the new listings' meaning vectors are made in the background.
    EmbeddingKeeper.fillInBackground(session);
  }

  /// Empties the demo college: its made-up sellers and everything of theirs. The college row stays.
  /// [typed] must be the words "clear test data".
  Future<List<PurgeCount>> clear(
    Session session,
    Student actor,
    String typed,
  ) async {
    if (typed.trim().toLowerCase() != clearWord) {
      throw RuleFailure.invalid(
        'confirm',
        'Type "$clearWord" to empty the test data college.',
      );
    }
    final counts = await session.db.transaction((tx) async {
      final college = await _college(session, tx: tx, lock: true);
      if (college == null) return null;
      final students = await Student.db.find(
        session,
        where: (t) => t.collegeId.equals(college.id!),
        transaction: tx,
      );
      // Belt and braces: the demo college can hold only made-up sellers. A real person's row here would
      // mean something is badly wrong, and deleting is the last thing to do about it.
      final real = students.where((s) => !isSeedStudent(s)).length;
      if (real > 0) {
        throw RuleFailure.forbidden(
          'The test data college holds $real account(s) that are not made-up '
          'sellers. Nothing was deleted.',
        );
      }
      final counts = await _purge.students(session, tx, {
        for (final student in students) student.id!,
      });
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'demo.clear',
        targetKind: 'college',
        targetId: college.id,
        collegeId: college.id,
        detail:
            'Emptied the test data college: '
            '${counts.fold<int>(0, (sum, c) => sum + c.rows)} rows.',
      );
      return counts;
    });
    if (counts == null) return const <PurgeCount>[];
    await DeveloperAlerts.tell(
      session,
      actor: actor,
      subject: 'emptied the test data college',
      what:
          'Emptied the test data college: '
          '${counts.fold<int>(0, (sum, c) => sum + c.rows)} rows.',
    );
    return counts;
  }

  /// Sets or ends a developer's browsing of another college. Null goes back to their own college.
  Future<void> setViewing(
    Session session,
    Student actor,
    int? collegeId,
  ) async {
    final target = collegeId == actor.collegeId ? null : collegeId;
    if (target != null && await College.db.findById(session, target) == null) {
      throw RuleFailure.forbidden('No such college.');
    }
    await Student.db.updateRow(
      session,
      actor.copyWith(viewingCollegeId: target),
      columns: (t) => [t.viewingCollegeId],
    );
    await _audit.record(
      session,
      actor: actor,
      action: 'college.view',
      targetKind: 'college',
      targetId: target ?? actor.collegeId,
      collegeId: target ?? actor.collegeId,
      detail: target == null
          ? 'Went back to their own college.'
          : 'Started browsing another college (read only).',
    );
  }

  /// The test data college's row. It is recognised by its flag AND its short name, never by the name alone.
  Future<College?> _college(
    Session session, {
    Transaction? tx,
    bool lock = false,
  }) => College.db.findFirstRow(
    session,
    where: (t) =>
        t.isDemo.equals(true) &
        t.shortName.inSet({demoShortName, _oldShortName}),
    transaction: tx,
    lockMode: lock ? LockMode.forUpdate : null,
  );
}
