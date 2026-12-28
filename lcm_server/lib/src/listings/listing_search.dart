// Searching and browsing listings (SDD 4.4 TB2; table T-tbmethods, searchListings): full-text matching with
// titles weighted above descriptions, a misspelling fallback, filters, four sort orders and paging.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../recommendations/recommendations_service.dart';
import '../shared/cursor.dart';
import '../shared/rule_failure.dart';
import '../shared/schema_extras.dart';
import 'auction_rules.dart';
import 'listing_rows.dart';

/// When fewer than this many listings match the words, near-misses on the title are added (SDD 4.4, TB2).
const fuzzyFallbackBelow = 5;

/// How alike a title's closest word must be to the search to count as a near-miss.
const fuzzySimilarity = 0.3;

const maxQueryLength = 100;

class ListingSearch {
  const ListingSearch();

  static const _recommendations = RecommendationsService();

  /// One page of the available listings of the caller's college that match the query and the filters.
  ///
  /// The cursor is the number of rows already shown. A ranked search has no single column to continue from,
  /// so the next page starts by position; a listing posted between two pages can shift a row by one, which the
  /// app absorbs by ignoring a listing ID it already shows.
  Future<ListingSearchResult> search(
    Session session, {
    required Student caller,
    String? query,
    List<String>? categorySlugs,
    int? minPriceCents,
    int? maxPriceCents,
    SaleFormat? saleFormat,
    required ListingSort sort,
    String? cursor,
    required int pageSize,
  }) async {
    final words = (query ?? '').trim();
    if (words.length > maxQueryLength) {
      throw RuleFailure.invalid(
        'query',
        'A search is at most $maxQueryLength characters.',
      );
    }
    if (minPriceCents != null && minPriceCents < 0) {
      throw RuleFailure.invalid('minPriceCents', 'A price cannot be negative.');
    }
    if (maxPriceCents != null &&
        (maxPriceCents < 0 ||
            (minPriceCents != null && maxPriceCents < minPriceCents))) {
      throw RuleFailure.invalid(
        'maxPriceCents',
        'The highest price is below the lowest.',
      );
    }
    final size = clampPageSize(pageSize);
    final offset = cursor == null
        ? 0
        : cursorInt(decodeCursor(cursor, parts: 1).single);
    if (offset < 0) {
      throw RuleFailure.invalid('cursor', 'That page marker is not valid.');
    }

    await SchemaExtras.ensure(session);

    // Every value a student typed travels as a named parameter (@name), never pasted into the SQL text.
    final now = AuctionClock.now();
    final parameters = <String, Object?>{
      'college': caller.marketCollegeId,
      'now': auctionSqlTime(now),
    };
    final filters = <String>[
      // Tenant scoping: the college comes from the caller's own profile, never from the request (SDD 5.4).
      // (A developer browsing another college from the dashboard is the one exception; see StudentMarket.)
      'l.college_id = @college',
      "l.status = 'available'",
      // An auction that no longer takes bids is not for sale, whether or not anything has closed it yet.
      listingAuctionLiveSql,
    ];
    if (categorySlugs != null && categorySlugs.isNotEmpty) {
      final ids = await _categoryIds(session, categorySlugs);
      // The IDs are whole numbers read from our own category table, so writing them into the SQL is safe.
      filters.add(
        ids.isEmpty ? 'FALSE' : 'l.category_id IN (${ids.join(', ')})',
      );
    }
    if (saleFormat != null) {
      filters.add('l.sale_format = @format');
      parameters['format'] = saleFormat.name;
    }
    if (minPriceCents != null) {
      filters.add('$listingPriceSql >= @minPrice');
      parameters['minPrice'] = minPriceCents;
    }
    if (maxPriceCents != null) {
      filters.add('$listingPriceSql <= @maxPrice');
      parameters['maxPrice'] = maxPriceCents;
    }
    final where = filters.join(' AND ');

    // Equally good matches go to the category this student cares about more (SDD UC-2 step 5). Only a ranked search
    // has such ties to break; browsing with no words stays newest first. The half-life is a setting, so it is read
    // here: no setting is read while the transaction below is open.
    final byInterest = words.isNotEmpty && sort == ListingSort.relevance;
    final halfLifeSeconds = byInterest
        ? await _recommendations.halfLifeSecondsNow(session)
        : null;

    final rows = await session.db.transaction((tx) async {
      if (words.isEmpty) {
        // Browsing: no words to rank by, so "relevance" means newest first.
        return session.db.unsafeQuery(
          '$listingCardSelect WHERE $where '
          'ORDER BY ${_orderBy(sort, ranked: false)} '
          'LIMIT ${size + 1} OFFSET $offset',
          parameters: QueryParameters.named(parameters),
          transaction: tx,
        );
      }

      parameters['q'] = words;
      const matchesWords =
          "s.search_vector @@ websearch_to_tsquery('english', @q)";
      final exact = await session.db.unsafeQuery(
        'SELECT count(*) FROM listing l '
        'JOIN listing_search s ON s.listing_id = l.id '
        'LEFT JOIN auction a ON a.listing_id = l.id '
        'WHERE $where AND $matchesWords',
        parameters: QueryParameters.named(parameters),
        transaction: tx,
      );
      final fuzzy = (exact.first[0] as int) < fuzzyFallbackBelow;
      if (fuzzy) {
        // "@q <% s.title" is true when some word of the title is at least this alike to the search; the
        // three-letter index on listing_search.title answers it. The setting lasts for this transaction only.
        await session.db.unsafeExecute(
          'SET LOCAL pg_trgm.word_similarity_threshold = $fuzzySimilarity',
          transaction: tx,
        );
      }
      final matches = fuzzy ? '($matchesWords OR @q <% s.title)' : matchesWords;
      return session.db.unsafeQuery(
        '$listingCardSelect${byInterest ? _interestJoin : ''}'
        'WHERE $where AND $matches '
        'ORDER BY ${_orderBy(sort, ranked: true)} '
        'LIMIT ${size + 1} OFFSET $offset',
        // The student and the half-life go to this query only. The count above does not name them, and the driver
        // refuses a value the SQL does not name.
        parameters: QueryParameters.named({
          ...parameters,
          if (byInterest) ...{
            'student': caller.id,
            'halfLifeSeconds': halfLifeSeconds,
          },
        }),
        transaction: tx,
      );
    });

    final hasMore = rows.length > size;
    final shown = hasMore ? rows.sublist(0, size) : rows.toList();
    return ListingSearchResult(
      outcome: successOutcome(),
      items: shown.map((row) => listingCardFromRow(row, now)).toList(),
      nextCursor: hasMore ? encodeCursor([offset + size]) : null,
      now: now,
    );
  }

  /// The IDs of the named categories and of their sub-categories, so picking a group finds everything in it.
  Future<Set<int>> _categoryIds(Session session, List<String> slugs) async {
    final all = await Category.db.find(session);
    final picked = all
        .where((c) => slugs.contains(c.slug))
        .map((c) => c.id!)
        .toSet();
    final children = all
        .where((c) => c.parentId != null && picked.contains(c.parentId))
        .map((c) => c.id!);
    return {...picked, ...children};
  }

  /// The caller's interest in each listing's category: at most one row, and none for a category they never touched.
  static const _interestJoin =
      'LEFT JOIN user_category_interest '
      'ON user_category_interest.student_id = @student '
      'AND user_category_interest.category_id = l.category_id ';

  /// The ORDER BY for each sort. A ranked search puts word matches first (ts_rank weighs title above
  /// description), then near-misses by how alike they are, and only between equals the student's own interest in the
  /// category (it needs [_interestJoin]). Every order ends on the ID so it is always the same.
  String _orderBy(ListingSort sort, {required bool ranked}) => switch (sort) {
    ListingSort.relevance when ranked =>
      "(s.search_vector @@ websearch_to_tsquery('english', @q)) DESC, "
          "ts_rank(s.search_vector, websearch_to_tsquery('english', @q)) DESC, "
          'word_similarity(@q, s.title) DESC, '
          'COALESCE($fadedScoreSql, 0) DESC, '
          'l.created_at DESC, l.id DESC',
    ListingSort.relevance ||
    ListingSort.newest => 'l.created_at DESC, l.id DESC',
    ListingSort.price_low_to_high => '$listingPriceSql ASC, l.id DESC',
    ListingSort.price_high_to_low => '$listingPriceSql DESC, l.id DESC',
  };
}
