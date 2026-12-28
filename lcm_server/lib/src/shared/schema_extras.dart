// What the database needs that Serverpod's model files cannot say: the search table and its trigger, the check
// constraints, and the rows LCM starts with. Every statement is safe to run again.
//
// Why this is not in a migration file: Serverpod builds a NEW database from its generated definition.sql and
// never runs the hand-edited migration.sql there, so SQL added to a migration would be missing from every fresh
// database (a new laptop, a test database, a rebuilt staging). Running these statements after the migrations,
// on every start, reaches fresh and existing databases alike.
import 'package:serverpod/serverpod.dart';

import '../accounts/majors_service.dart';
import '../generated/protocol.dart';
import '../listings/category_seed.dart';
import '../meals/dish_seed.dart';
import 'housekeeping.dart';

/// The college LCM starts with (SDD 5.3, college; constraint C5).
const landerShortName = 'lander';
const _landerName = 'Lander College for Men';
// The school domain: it covers student.touro.edu, touro.edu and any other ending Touro uses
// (accounts/school_email.dart).
const _landerEmailDomains = ['touro.edu'];

/// The largest photo LCM accepts, in bytes (SDD 6.5: 10 MB).
const maxPhotoBytes = 10 * 1024 * 1024;

abstract final class SchemaExtras {
  /// One finished-or-running run per Serverpod instance. An Expando attaches a value to an object without
  /// changing its class; each test group has its own Serverpod and its own empty database, so each gets its own.
  static final Expando<Future<void>> _runs = Expando('lcm-schema-extras');

  /// Makes sure the extras are in place, running them once per server. Every caller awaits the same run, so a
  /// request that arrives while the server is still starting waits for it instead of racing it.
  static Future<void> ensure(Session session) {
    final pod = session.serverpod;
    final running = _runs[pod];
    if (running != null) return running;
    final run = apply(session);
    _runs[pod] = run;
    // A failed run is forgotten so the next caller tries again.
    run.catchError((Object _) => _runs[pod] = null);
    return run;
  }

  /// Runs every statement now. Safe to run any number of times; [ensure] is the door the server itself uses.
  static Future<void> apply(Session session) async {
    const majors = MajorsService();
    final moved = await session.db.transaction((tx) async {
      // Two server processes starting together take turns: the second waits here until the first commits.
      await session.db.unsafeExecute(
        'SELECT pg_advisory_xact_lock(4117202611)',
        transaction: tx,
      );
      // Before any statement below locks a table: a save or a rename of another server process that holds the list
      // of majors may still need that table, and would wait for this run while this run waited for it.
      await majors.holdListAlone(session, tx);
      await session.db.unsafeSimpleExecute(_searchSql, transaction: tx);
      await _syncCheckConstraints(session, tx);
      await _seedCollege(session, tx);
      await _seedCategories(session, tx);
      await _seedDishes(session, tx);
      await majors.seed(session, tx);
      return majors.repairFormerNames(session, tx);
    });
    final line = MajorsService.movedLine(moved);
    if (line != null) Housekeeping.say(line);
  }

  // ---------------------------------------------------------------------------------------------------------
  // Search (SDD 4.4 TB2, 5.4 indexes).
  //
  // The SDD draws search_vector as a column of listing with two GIN indexes on that table. Serverpod checks
  // its own tables at every start and reports any column or index it did not create as "database does not
  // match", which would bury a real mismatch under a permanent false alarm. So the search data sits in a small
  // table of its own, listing_search, which Serverpod does not manage, kept in step with listing by a trigger.
  // ---------------------------------------------------------------------------------------------------------
  static const _searchSql = '''
CREATE EXTENSION IF NOT EXISTS pg_trgm;

CREATE TABLE IF NOT EXISTS listing_search (
  listing_id bigint PRIMARY KEY REFERENCES listing (id),
  title text NOT NULL,
  search_vector tsvector NOT NULL
);

-- Full-text search: titles weigh more (A) than descriptions (B).
CREATE INDEX IF NOT EXISTS listing_search_vector_idx
  ON listing_search USING GIN (search_vector);

-- The misspelling fallback: three-letter pieces of every title, so "gemarah" finds "gemara".
CREATE INDEX IF NOT EXISTS listing_search_title_trgm_idx
  ON listing_search USING GIN (title gin_trgm_ops);

CREATE OR REPLACE FUNCTION lcm_listing_search_sync() RETURNS trigger
LANGUAGE plpgsql AS \$fn\$
BEGIN
  IF (TG_OP = 'DELETE') THEN
    -- The child row goes before its parent, the SDD's deletion order (5.4, foreign keys).
    DELETE FROM listing_search WHERE listing_id = OLD.id;
    RETURN OLD;
  END IF;
  INSERT INTO listing_search (listing_id, title, search_vector)
  VALUES (
    NEW.id,
    NEW.title,
    setweight(to_tsvector('english', coalesce(NEW.title, '')), 'A') ||
    setweight(to_tsvector('english', coalesce(NEW.description, '')), 'B')
  )
  ON CONFLICT (listing_id) DO UPDATE
    SET title = EXCLUDED.title, search_vector = EXCLUDED.search_vector;
  RETURN NEW;
END
\$fn\$;

CREATE OR REPLACE TRIGGER lcm_listing_search_sync_trg
  AFTER INSERT OR UPDATE OF title, description ON listing
  FOR EACH ROW EXECUTE FUNCTION lcm_listing_search_sync();

CREATE OR REPLACE TRIGGER lcm_listing_search_delete_trg
  BEFORE DELETE ON listing
  FOR EACH ROW EXECUTE FUNCTION lcm_listing_search_sync();

-- Listings saved before the trigger existed.
INSERT INTO listing_search (listing_id, title, search_vector)
SELECT l.id, l.title,
  setweight(to_tsvector('english', coalesce(l.title, '')), 'A') ||
  setweight(to_tsvector('english', coalesce(l.description, '')), 'B')
FROM listing l
WHERE NOT EXISTS (SELECT 1 FROM listing_search s WHERE s.listing_id = l.id);
''';

  // ---------------------------------------------------------------------------------------------------------
  // Check constraints (SDD 5.4, Checks and keys): rules the database enforces even if a handler has a bug.
  // ---------------------------------------------------------------------------------------------------------

  /// The amount, rating, deadline and size rules.
  static const _valueChecks = <(String table, String base, String expression)>[
    ('listing', 'price_positive', 'price_cents IS NULL OR price_cents > 0'),
    (
      'listing',
      'price_only_when_fixed',
      "price_cents IS NULL OR sale_format = 'fixed'",
    ),
    ('auction', 'starting_price_positive', 'starting_price_cents > 0'),
    ('auction', 'min_increment_positive', 'min_increment_cents > 0'),
    ('auction', 'ends_after_creation', 'ends_at > created_at'),
    ('bid', 'seq_positive', 'seq > 0'),
    ('bid', 'amount_whole_dollars', 'amount_cents % 100 = 0'),
    (
      'notification',
      'auction_kinds_no_actor',
      "kind NOT IN ('outbid', 'auction_won', 'auction_closed', 'auction_canceled') "
          'OR actor_id IS NULL',
    ),
    ('bid', 'amount_positive', 'amount_cents > 0'),
    (
      'looking_for_post',
      'budget_positive',
      'budget_cents IS NULL OR budget_cents > 0',
    ),
    ('bid_request', 'amount_positive', 'amount_cents > 0'),
    ('auction_bid_grant', 'max_amount_positive', 'max_amount_cents > 0'),
    ('photo', 'bytes_within_limit', 'bytes > 0 AND bytes <= $maxPhotoBytes'),
    // Only a listing sold to a student here names a buyer, and never its own seller. The buyer may be emptied
    // (their account deleted) while the outcome stays.
    (
      'listing',
      'sold_to_only_when_student',
      "sold_to_id IS NULL OR (sale_outcome IS NOT NULL "
          "AND sale_outcome = 'sold_to_student')",
    ),
    (
      'listing',
      'sold_to_not_seller',
      'sold_to_id IS NULL OR sold_to_id <> seller_id',
    ),
    ('rating', 'stars_1_to_5', 'stars BETWEEN 1 AND 5'),
    // A rating is about a student or about a service, never both and never neither.
    (
      'rating',
      'one_target',
      '(rated_student_id IS NULL) <> (service_id IS NULL)',
    ),
    ('rating', 'body_within_300', 'body IS NULL OR char_length(body) <= 300'),
    (
      'rating',
      'not_self',
      'rater_id IS NULL OR rated_student_id IS NULL '
          'OR rater_id <> rated_student_id',
    ),
    // A hefker meal: nobody claims their own; a claimer and the time of the claim come and go together; a meal
    // that is open or was taken back has no claimer, and one marked claimed has one.
    (
      'meal_offer',
      'claimer_not_giver',
      'claimer_id IS NULL OR claimer_id <> giver_id',
    ),
    (
      'meal_offer',
      'claimer_with_time',
      '(claimer_id IS NULL) = (claimed_at IS NULL)',
    ),
    (
      'meal_offer',
      'claimer_fits_status',
      "CASE status WHEN 'open' THEN claimer_id IS NULL "
          "WHEN 'withdrawn' THEN claimer_id IS NULL "
          "WHEN 'claimed' THEN claimer_id IS NOT NULL ELSE TRUE END",
    ),
  ];

  /// Every column that holds one of a fixed set of words. The SDD draws these as PostgreSQL enum types;
  /// Serverpod stores an enum as text, so a check constraint gives the same guarantee: only a listed word fits.
  static List<(String table, String base, String expression)> get _enumChecks {
    (String, String, String) words(
      String table,
      String column,
      List<Enum> values,
    ) {
      final list = values.map((v) => "'${v.name}'").join(', ');
      return (table, '${column}_words', '$column IN ($list)');
    }

    return [
      words('student', 'role', StudentRole.values),
      words('category', 'kind', CategoryKind.values),
      words('listing', 'condition', ListingCondition.values),
      words('listing', 'sale_format', SaleFormat.values),
      words('listing', 'status', ListingStatus.values),
      words('listing', 'sale_outcome', ListingSaleOutcome.values),
      words('auction', 'status', AuctionStatus.values),
      words('photo', 'purpose', PhotoPurpose.values),
      words('photo', 'status', PhotoStatus.values),
      words('bookmark', 'target_kind', BookmarkTargetKind.values),
      words('service', 'status', ServiceStatus.values),
      words('looking_for_post', 'status', LookingForStatus.values),
      words('conversation', 'context_kind', ConversationContextKind.values),
      words('notification', 'kind', NotificationKind.values),
      words('notification', 'subject_kind', NotificationSubjectKind.values),
      words('notification_setting', 'kind', NotificationKind.values),
      words('auction_follow', 'source', AuctionFollowSource.values),
      words('bid_request', 'status', BidRequestStatus.values),
      words('rating', 'based_on_kind', RatingBasisKind.values),
      words('answer_check', 'wants_kind', CategoryKind.values),
      words('answer_check', 'choice', AnswerChoice.values),
      words('answer_check', 'choice_target_kind', AnswerTargetKind.values),
      words('message', 'kind', MessageKind.values),
      words('meal_offer', 'meal_type', MealType.values),
      words('meal_offer', 'status', MealOfferState.values),
    ];
  }

  /// Adds each constraint that is missing. A constraint's name ends in a fingerprint of its rule, so when a
  /// rule changes (an enum gains a word, say) the old constraint is dropped and the new one added.
  static Future<void> _syncCheckConstraints(
    Session session,
    Transaction tx,
  ) async {
    final existing = await session.db.unsafeQuery(
      "SELECT conname FROM pg_constraint WHERE contype = 'c' "
      r"AND conname LIKE 'lcm\_ck\_%'",
      transaction: tx,
    );
    final names = existing.map((row) => row[0] as String).toSet();

    for (final (table, base, expression) in [..._valueChecks, ..._enumChecks]) {
      final prefix = 'lcm_ck_${table}_${base}__';
      final name = '$prefix${_fingerprint(expression)}';
      if (names.contains(name)) continue;
      for (final stale in names.where((n) => n.startsWith(prefix))) {
        await session.db.unsafeExecute(
          'ALTER TABLE "$table" DROP CONSTRAINT "$stale"',
          transaction: tx,
        );
      }
      await session.db.unsafeExecute(
        'ALTER TABLE "$table" ADD CONSTRAINT "$name" CHECK ($expression)',
        transaction: tx,
      );
    }
  }

  /// A short, stable fingerprint of a rule's text (the FNV-1a hash, eight hex digits).
  static String _fingerprint(String text) {
    var hash = 0x811c9dc5;
    for (final unit in text.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  // ---------------------------------------------------------------------------------------------------------
  // Starting rows: facts of the design, not sample data.
  // ---------------------------------------------------------------------------------------------------------

  static Future<void> _seedCollege(Session session, Transaction tx) async {
    final existing = await College.db.findFirstRow(
      session,
      where: (t) => t.shortName.equals(landerShortName),
      transaction: tx,
    );
    if (existing != null) return;
    await College.db.insertRow(
      session,
      College(
        name: _landerName,
        shortName: landerShortName,
        emailDomains: _landerEmailDomains,
      ),
      transaction: tx,
    );
  }

  /// Adds each category of the team's list whose slug is missing. A row that already exists is never touched:
  /// its name, order, parent, free-only flag and retired state belong to the dashboard's Categories page from
  /// the moment it is created, and overwriting them here would undo a developer's edit at every deploy. A row
  /// that left the list stays too, because posts may point at it.
  static Future<void> _seedCategories(Session session, Transaction tx) async {
    final rows = await Category.db.find(session, transaction: tx);
    final bySlug = {for (final row in rows) row.slug: row};

    for (final seed in categorySeed) {
      if (bySlug.containsKey(seed.slug)) continue;
      final parentId = seed.parentSlug == null
          ? null
          : bySlug[seed.parentSlug]?.id;
      bySlug[seed.slug] = await Category.db.insertRow(
        session,
        Category(
          parentId: parentId,
          kind: seed.kind,
          slug: seed.slug,
          name: seed.name,
          sortOrder: seed.sortOrder,
          freeOnly: seed.freeOnly,
        ),
        transaction: tx,
      );
    }
  }

  /// Once, while the dish table is still empty (the first start after the meals menu arrived): gives every
  /// college that exists then the dining sheets' dishes (meals/dish_seed.dart). That is Lander's one cafeteria
  /// list, given to every college the same way every college shares Lander's meal table
  /// (meals/meal_table.dart). From then on the menu belongs to the developer dashboard's Meal menu: dishes are
  /// switched off there, never deleted, so the table never empties again, and a college added later starts
  /// with no dishes (its students see no dish dropdowns until a developer adds some).
  static Future<void> _seedDishes(Session session, Transaction tx) async {
    if (await MealDish.db.count(session, transaction: tx) > 0) return;
    final colleges = await College.db.find(session, transaction: tx);
    for (final college in colleges) {
      final place = <MealType, int>{};
      await MealDish.db.insert(session, [
        for (final seed in dishSeed)
          MealDish(
            collegeId: college.id!,
            mealType: seed.meal,
            name: seed.name,
            weekdays: seed.weekdays,
            active: true,
            sortOrder: place[seed.meal] = (place[seed.meal] ?? 0) + 100,
          ),
      ], transaction: tx);
    }
  }
}
