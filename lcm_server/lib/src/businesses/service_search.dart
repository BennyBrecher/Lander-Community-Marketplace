// Browsing and searching the Service Hub (SDD table T-api, searchServices): the available services of the caller's
// college, by category and by words, in pages, with the spotlight on the first page of a plain browse.
//
// The rules are the practice copy's, so both builds give the same answer for the same data:
//   - words (app/lib/features/businesses/data/service_search.dart): the search is cut into words at white space,
//     capitals ignored. A service matches only when EVERY word is found, as a piece of text, in at least one of
//     its name (16 points), category name (8), description (4), price note (2), owner's username (1) or area (1);
//     each word scores the points of every field it is found in. A name holding the whole search (the words
//     joined by one space) gets 8 more, and one starting with the first word 4 more. Best score first; a tie goes
//     to the name in character order, then to the id.
//   - browse (businesses_providers.dart, visibleBusinessesProvider): "most-vouched first". The server has no
//     vouch count; a service's shown ratings are its vouches, so most ratings first, then (where the practice
//     copy keeps the order it holds, newest written first) the newest service, then the id.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../ratings/ratings_service.dart';
import '../shared/cursor.dart';
import '../shared/rule_failure.dart';
import 'service_rows.dart';

/// The longest search accepted, as for listings.
const maxServiceQueryLength = 100;

/// The points a word earns in each field (the file's header lists them).
const _nameWeight = 16;
const _categoryWeight = 8;
const _descriptionWeight = 4;
const _priceWeight = 2;
const _ownerWeight = 1;
const _areaWeight = 1;
const _phraseBonus = 8;
const _firstWordBonus = 4;

/// What one word earns in one row, as SQL over the word `w`. strpos finds a piece of text with no pattern
/// characters, so a "%" or "_" a student typed is only itself.
const _wordPointsSql =
    'CASE WHEN strpos(lower(s.name), w) > 0 THEN $_nameWeight ELSE 0 END '
    '+ CASE WHEN strpos(lower(c.name), w) > 0 THEN $_categoryWeight ELSE 0 END '
    '+ CASE WHEN strpos(lower(s.description), w) > 0 '
    'THEN $_descriptionWeight ELSE 0 END '
    "+ CASE WHEN strpos(lower(COALESCE(s.price_note, '')), w) > 0 "
    'THEN $_priceWeight ELSE 0 END '
    '+ CASE WHEN strpos(lower(o.username), w) > 0 THEN $_ownerWeight ELSE 0 END '
    "+ CASE WHEN strpos(lower(COALESCE(s.area, '')), w) > 0 "
    'THEN $_areaWeight ELSE 0 END';

class ServiceSearch {
  const ServiceSearch();

  static const _ratings = RatingsService();

  /// One page of the available services of the caller's college (a developer's browsed college included) that
  /// hold every word of [query] and sit in [categoryId]. The cursor is the number of rows already shown, as in
  /// the listings' search: a ranked list has no single column to continue from.
  Future<ServiceSearchResult> search(
    Session session, {
    required Student caller,
    String? query,
    int? categoryId,
    String? cursor,
    required int pageSize,
  }) async {
    final typed = (query ?? '').trim();
    if (typed.length > maxServiceQueryLength) {
      throw RuleFailure.invalid(
        'query',
        'A search is at most $maxServiceQueryLength characters.',
      );
    }
    final size = clampPageSize(pageSize);
    final offset = cursor == null
        ? 0
        : cursorInt(decodeCursor(cursor, parts: 1).single);
    if (offset < 0) {
      throw RuleFailure.invalid('cursor', 'That page marker is not valid.');
    }
    final words = typed
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    // Tenant scoping: the college comes from the caller's own profile, never from the request (SDD 5.4).
    final collegeId = caller.marketCollegeId;
    final parameters = <String, Object?>{'college': collegeId};
    final filters = [
      's.college_id = @college',
      "s.status = 'available'",
    ];
    if (categoryId != null) {
      filters.add('s.category_id = @category');
      parameters['category'] = categoryId;
    }

    final List<DatabaseResultRow> rows;
    if (words.isEmpty) {
      rows = await session.db.unsafeQuery(
        '$serviceCardSelect WHERE ${filters.join(' AND ')} '
        'ORDER BY s.rating_count DESC, s.created_at DESC, s.id DESC '
        'LIMIT ${size + 1} OFFSET $offset',
        parameters: QueryParameters.named(parameters),
      );
    } else {
      parameters['words'] = words;
      parameters['phrase'] = words.join(' ');
      parameters['first'] = words.first;
      rows = await session.db.unsafeQuery(
        '$serviceCardSelect '
        'CROSS JOIN LATERAL ('
        '  SELECT bool_and(points > 0) AS every_word, sum(points) AS points '
        '  FROM (SELECT $_wordPointsSql AS points '
        '        FROM unnest(@words::text[]) AS w) AS per_word'
        ') AS m '
        'WHERE ${filters.join(' AND ')} AND m.every_word '
        'ORDER BY m.points '
        '+ CASE WHEN strpos(lower(s.name), @phrase::text) > 0 '
        'THEN $_phraseBonus ELSE 0 END '
        '+ CASE WHEN starts_with(lower(s.name), @first::text) '
        'THEN $_firstWordBonus ELSE 0 END DESC, '
        's.name COLLATE "C" ASC, s.id ASC '
        'LIMIT ${size + 1} OFFSET $offset',
        parameters: QueryParameters.named(parameters),
      );
    }

    final hasMore = rows.length > size;
    final shown = hasMore ? rows.sublist(0, size) : rows.toList();

    // The spotlight crowns the plain hub only: the first page, no words, no category.
    ServiceCard? spotlight;
    if (words.isEmpty && categoryId == null && offset == 0) {
      final best = await _ratings.spotlight(session, collegeId);
      if (best != null) {
        spotlight = (await serviceCardsById(session, [best.id!]))[best.id!];
      }
    }

    return ServiceSearchResult(
      outcome: successOutcome(),
      items: shown.map(serviceCardFromRow).toList(),
      nextCursor: hasMore ? encodeCursor([offset + size]) : null,
      spotlight: spotlight,
      spotlightMinRatings: await _ratings.spotlightMinRatings(session),
    );
  }
}
