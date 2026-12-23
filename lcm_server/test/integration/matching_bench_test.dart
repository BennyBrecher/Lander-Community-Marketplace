// The measurement behind every matching number, through the REAL server code: the labelled set of
// deploy/embedder/bench (473 listings, 24 services, 425 requests) is loaded into a scratch college of the test
// database, embedded by the real embedder through EmbeddingStore, and every request is sent to the real
// findAnswers endpoint with the title, the details and the category a student would pick, under each setting of
// the rules. The other direction (the seller's list and the match alert) goes through RequestMatcher.hits, the
// query both of them run, with the requests posted as real Looking For posts.
//
// Two rules the server no longer has are computed here from their old code, for comparison: the any-word rule
// (until 2026-12-16) and the first meaning engine (one bar of 0.41 on the raw closeness, 2026-12-16).
//
// THE HALVES. requests.json deals every request to the tuning half or the held-out half (its field "half";
// deploy/embedder/bench/split_requests.py, fixed seed, balanced by kind). Rules and numbers are chosen on the
// tuning half only. LCM_BENCH_HALF says which half a run measures: "tune" (the default; every table), or "held"
// (the short final table, run once when everything is chosen). LCM_BENCH_TABLES=final prints the short final
// table for the tuning half too, which is how the final table's code is tried without looking at the held-out
// half.
//
// Skipped unless LCM_BENCH_EMBEDDER_URL names a running embedder, so the ordinary suite never needs the network:
//   LCM_BENCH_EMBEDDER_URL=http://127.0.0.1:<ports.embedder_local> bash tool/postgres18.sh test \
//     test/integration/matching_bench_test.dart -r expanded
// LCM_BENCH_OUT, when set, is a file the tables are also written to.
import 'dart:convert';
import 'dart:io';

import 'package:lcm_server/src/businesses/looking_for_rows.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/matching/embedder.dart';
import 'package:lcm_server/src/matching/embedding_store.dart';
import 'package:lcm_server/src/matching/embedding_texts.dart';
import 'package:lcm_server/src/matching/match_rules.dart';
import 'package:lcm_server/src/matching/request_matcher.dart';
import 'package:lcm_server/src/matching/yardstick.dart';
import 'package:lcm_server/src/settings/settings_registry.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

const _bench = '../deploy/embedder/bench';

/// One labelled request: what the student types and picks, and the ids (in the test database) of what truly
/// answers it.
class _Request {
  _Request({
    required this.id,
    required this.kind,
    required this.near,
    required this.half,
    required this.title,
    required this.details,
    required this.category,
    required this.trueListings,
    required this.trueServices,
  });
  final String id;
  final String kind;
  final String? near;
  final String half;
  final String title;
  final String details;
  final Category category;
  final Set<int> trueListings;
  final Set<int> trueServices;

  /// The Looking For post this request was saved as, for the other direction.
  late int postId;

  bool get answerable => trueListings.isNotEmpty || trueServices.isNotEmpty;

  /// What the app sends beside the category: the board of the category picked.
  CategoryKind get wantsKind => category.kind;
}

/// What one request was shown: (kind, id, title, score) in order.
typedef _Shown = List<({bool isService, int id, String title, double score})>;

/// Hits, false alarms and precision of one way of answering.
class _Tally {
  int hits = 0;
  int answerable = 0;
  int alarms = 0;
  int unanswerable = 0;
  int shownTrue = 0;
  int shownAll = 0;

  /// Where the first true answer stood among those shown: index 0 is first; the last slot counts "not shown".
  final List<int> firstTrueAt = List.filled(6, 0);

  void add(_Request r, _Shown shown) {
    bool isTrue(({bool isService, int id, String title, double score}) s) =>
        s.isService
        ? r.trueServices.contains(s.id)
        : r.trueListings.contains(s.id);
    final trues = shown.where(isTrue).length;
    shownTrue += trues;
    shownAll += shown.length;
    if (r.answerable) {
      answerable++;
      if (trues > 0) hits++;
      final at = shown.indexWhere(isTrue);
      firstTrueAt[at < 0 || at > 4 ? 5 : at]++;
    } else {
      unanswerable++;
      if (shown.isNotEmpty) alarms++;
    }
  }

  String row(String label) {
    final precision = shownAll == 0
        ? '   -  '
        : '${(100 * shownTrue / shownAll).toStringAsFixed(0).padLeft(4)}% ';
    return '${label.padRight(50)} ${'$hits/$answerable'.padLeft(8)}  '
        '${'$alarms/$unanswerable'.padLeft(7)}  $precision '
        '${'($shownTrue of $shownAll)'.padLeft(13)}';
  }

  String get ranks =>
      '1st ${firstTrueAt[0]}, 2nd ${firstTrueAt[1]}, 3rd ${firstTrueAt[2]}, '
      '4th ${firstTrueAt[3]}, 5th ${firstTrueAt[4]}, not shown ${firstTrueAt[5]}';
}

// ---------------------------------------------------------------------------------------------------------------
// The old any-word rule, the practice copy's scoring (bounty_suggestions.dart, listing_suggestions.dart,
// service_suggestions.dart), which the server ran until 2026-12-16. It read the title and the details.
// ---------------------------------------------------------------------------------------------------------------

const Set<String> _practiceStop = {
  'the', 'and', 'for', 'with', 'any', 'anyone', 'someone', 'somebody', //
  'need', 'needs', 'looking', 'want', 'wanted', 'who', 'can', 'could', //
  'please', 'help', 'your', 'this', 'that', 'from', 'into', 'about', 'some', //
  'just', 'get', 'buy', 'used', 'new', 'good', 'one', 'two', 'have', 'has', //
  'are', 'will', 'would', 'like', 'before', 'after', 'week', 'mine', 'our', //
  'out', 'off', 'not', 'all', 'but',
};

List<String> _practiceWords(String text) {
  final words = <String>[];
  for (final raw in text.toLowerCase().split(RegExp('[^a-z0-9]+'))) {
    if (raw.length < 3 || _practiceStop.contains(raw)) continue;
    final plural =
        raw.length > 4 &&
        raw.endsWith('s') &&
        !raw.endsWith('ss') &&
        !raw.endsWith('us') &&
        !raw.endsWith('is');
    final word = plural ? raw.substring(0, raw.length - 1) : raw;
    if (!words.contains(word)) words.add(word);
  }
  return words;
}

String _wordsOf(String text) =>
    ' ${text.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), ' ')}';

typedef _Thing = ({int id, String title, List<String> parts});

List<({int id, String title, int score})> _practiceHalf(
  List<_Thing> from,
  List<String> words,
  List<int> weights,
) {
  if (words.isEmpty) return const [];
  final found = <({int id, String title, int score})>[];
  for (final thing in from) {
    final parts = [for (final p in thing.parts) _wordsOf(p)];
    var score = 0;
    for (final word in words) {
      for (var i = 0; i < parts.length; i++) {
        if (parts[i].contains(' $word')) {
          score += 100 + weights[i];
          break;
        }
      }
    }
    if (score > 0) found.add((id: thing.id, title: thing.title, score: score));
  }
  found.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    final byTitle = a.title.compareTo(b.title);
    return byTitle != 0 ? byTitle : a.id.compareTo(b.id);
  });
  return found.take(5).toList();
}

_Shown _takeTurns(_Shown items, _Shown services, bool servicesFirst) {
  final first = servicesFirst ? services : items;
  final second = servicesFirst ? items : services;
  final taken = <({bool isService, int id, String title, double score})>[];
  for (
    var i = 0;
    taken.length < 5 && (i < first.length || i < second.length);
    i++
  ) {
    if (i < first.length) taken.add(first[i]);
    if (i < second.length && taken.length < 5) taken.add(second[i]);
  }
  return taken;
}

void main() {
  final url = Platform.environment['LCM_BENCH_EMBEDDER_URL']?.trim() ?? '';
  if (url.isEmpty) {
    test(
      'the matching measurement',
      () {},
      skip: 'Set LCM_BENCH_EMBEDDER_URL to a running embedder to measure.',
    );
    return;
  }
  final half = Platform.environment['LCM_BENCH_HALF']?.trim() ?? 'tune';
  if (half != 'tune' && half != 'held') {
    throw ArgumentError.value(half, 'LCM_BENCH_HALF', 'tune or held');
  }
  final finalTableOnly =
      half == 'held' || Platform.environment['LCM_BENCH_TABLES'] == 'final';

  withServerpod(
    'Given the labelled set and the real embedder',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent asker;
      late TestStudent developer;
      late int collegeId;
      final all = <_Request>[];
      final listingTitle = <int, String>{};
      final serviceTitle = <int, String>{};
      final practiceListings = <_Thing>[];
      final practiceServices = <_Thing>[];
      final things = <MatchThing>[];
      final out = StringBuffer();
      const matcher = RequestMatcher();

      void say(String line) {
        out.writeln(line);
        // ignore: avoid_print
        print(line);
      }

      /// The rules a run may change, and how to put every one back.
      const changed = [
        SettingKeys.answerBar,
        SettingKeys.answerSpread,
        SettingKeys.categoryHeadStart,
        SettingKeys.besidePenalty,
        SettingKeys.wordShare,
      ];
      Future<void> rule(String key, num value) async {
        final set = await endpoints.admin.setSetting(
          developer.calls,
          key,
          '$value',
        );
        expect(set.outcome.code, OutcomeCode.success, reason: '$key $value');
      }

      Future<void> defaults() async {
        for (final key in changed) {
          await endpoints.admin.resetSetting(developer.calls, key);
        }
      }

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        final t = requestId().substring(0, 8);
        final college = await College.db.insertRow(
          session,
          College(
            name: 'Bench College $t',
            shortName: 'bench-$t',
            emailDomains: ['bench-$t.test'],
          ),
        );
        collegeId = college.id!;
        final seller = await makeStudent(sessionBuilder, collegeId: college.id);
        final owner = await makeStudent(sessionBuilder, collegeId: college.id);
        asker = await makeStudent(sessionBuilder, collegeId: college.id);
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        final categories = {
          for (final c in await Category.db.find(session)) c.slug: c,
        };
        final byId = {for (final c in categories.values) c.id!: c};
        String shownName(Category c) {
          final top = c.parentId == null ? c : byId[c.parentId]!;
          return top.retiredAt == null ? top.name : categories['other']!.name;
        }

        final listingsJson =
            jsonDecode(File('$_bench/listings.json').readAsStringSync())
                as List<dynamic>;
        final servicesJson =
            jsonDecode(File('$_bench/services.json').readAsStringSync())
                as List<dynamic>;
        final requestsJson =
            (jsonDecode(File('$_bench/requests.json').readAsStringSync())
                    as Map<String, dynamic>)['requests']
                as List<dynamic>;

        final listingRows = await Listing.db.insert(session, [
          for (final l in listingsJson)
            Listing(
              collegeId: college.id!,
              sellerId: seller.id,
              categoryId: categories[l['category']]!.id!,
              title: l['title'] as String,
              description: l['description'] as String,
              condition: ListingCondition.good,
              saleFormat: SaleFormat.free,
            ),
        ]);
        final serviceRows = await Service.db.insert(session, [
          for (final s in servicesJson)
            Service(
              collegeId: college.id!,
              ownerId: owner.id,
              categoryId: categories[s['category']]!.id!,
              name: s['name'] as String,
              description: s['description'] as String,
              status: ServiceStatus.available,
            ),
        ]);
        for (final l in listingRows) {
          listingTitle[l.id!] = l.title;
          practiceListings.add((
            id: l.id!,
            title: l.title,
            parts: [l.title, '', shownName(byId[l.categoryId]!), l.description],
          ));
        }
        for (final s in serviceRows) {
          serviceTitle[s.id!] = s.name;
          practiceServices.add((
            id: s.id!,
            title: s.name,
            parts: [s.name, byId[s.categoryId]!.name, s.description],
          ));
        }

        // Which rows truly answer each request (requests_list.py's rule, over the same files).
        bool matches(Map<String, dynamic> alt, String title, String category) {
          bool rx(String key) =>
              RegExp(alt[key] as String, caseSensitive: false).hasMatch(title);
          return (alt['title'] == null || rx('title')) &&
              (alt['name'] == null || rx('name')) &&
              (alt['category'] == null || alt['category'] == category) &&
              (alt['not'] == null || !rx('not'));
        }

        Set<int> truth(
          List<dynamic>? alts,
          List<dynamic> json,
          List<TableRow<int?>> rows,
          String titleKey,
        ) {
          if (alts == null) return {};
          return {
            for (var i = 0; i < json.length; i++)
              if (alts.any(
                (a) => matches(
                  a as Map<String, dynamic>,
                  json[i][titleKey] as String,
                  json[i]['category'] as String,
                ),
              ))
                rows[i].id!,
          };
        }

        for (final r in requestsJson) {
          final m = r as Map<String, dynamic>;
          all.add(
            _Request(
              id: m['id'] as String,
              kind: m['kind'] as String,
              near: m['near'] as String?,
              half: m['half'] as String,
              title: m['title'] as String,
              details: m['details'] as String,
              category: categories[m['category']]!,
              trueListings: truth(
                m['listings'] as List<dynamic>?,
                listingsJson,
                listingRows,
                'title',
              ),
              trueServices: truth(
                m['services'] as List<dynamic>?,
                servicesJson,
                serviceRows,
                'name',
              ),
            ),
          );
        }

        // Every request also as an open Looking For post of the asker's, for the other direction.
        final now = DateTime.now().toUtc();
        final posts = await LookingForPost.db.insert(session, [
          for (final r in all)
            LookingForPost(
              collegeId: college.id!,
              requesterId: asker.id,
              categoryId: r.category.id!,
              title: r.title,
              details: r.details,
              status: LookingForStatus.open,
              expiresAt: now.add(requestLifetime),
              createdAt: now,
            ),
        ]);
        for (var i = 0; i < all.length; i++) {
          all[i].postId = posts[i].id!;
        }

        // Embedded through the server's own path, by the real embedder.
        Embedders.current = TeiEmbedder(Uri.parse(url));
        const store = EmbeddingStore();
        final made = [
          await store.refresh(session, EmbeddingKind.listing, {
            for (final l in listingRows) l.id!,
          }),
          await store.refresh(session, EmbeddingKind.service, {
            for (final s in serviceRows) s.id!,
          }),
          await store.refresh(session, EmbeddingKind.looking_for, {
            for (final p in posts) p.id!,
          }),
        ];
        expect(made.fold(0, (sum, m) => sum + m.failed), 0);
        expect(made[0].embedded, listingRows.length);
        expect(made[1].embedded, serviceRows.length);
        expect(made[2].embedded, posts.length);
        // The board was not "posted": mark every thing as checked for the match alert, so no later filler run
        // (another test file's, say) sends notices about it.
        await session.db.unsafeExecute(
          'UPDATE embedding SET alert_checked_at = CURRENT_TIMESTAMP '
          'WHERE college_id = @college AND alert_checked_at IS NULL',
          parameters: QueryParameters.named({'college': college.id}),
        );
        for (final l in listingRows) {
          things.add(
            (await matcher.thing(
              session,
              AnswerTargetKind.listing,
              l.id!,
            ))!,
          );
        }
        for (final s in serviceRows) {
          things.add(
            (await matcher.thing(
              session,
              AnswerTargetKind.service,
              s.id!,
            ))!,
          );
        }
      });
      tearDownAll(() async {
        await defaults();
        Embedders.current = TeiEmbedder.fromEnvironment();
        final path = Platform.environment['LCM_BENCH_OUT'];
        if (path != null && path.isNotEmpty) {
          File(path).writeAsStringSync(out.toString());
        }
      });

      _Shown shownOf(FindAnswersResult result) => [
        for (final a in result.answers)
          a.kind == AnswerTargetKind.service
              ? (
                  isService: true,
                  id: a.service!.id,
                  title: a.service!.name,
                  score: a.score / 100,
                )
              : (
                  isService: false,
                  id: a.listing!.id,
                  title: a.listing!.title,
                  score: a.score / 100,
                ),
      ];

      /// The real check for one request. [category] sends the category picked; [kind] sends the board alone,
      /// as the app did before it sent the category.
      Future<_Shown> ask(
        _Request r, {
        bool category = true,
        bool kind = true,
      }) async {
        resetRateLimits();
        final result = await endpoints.lookingFor.findAnswers(
          asker.calls,
          r.title,
          r.details,
          kind ? r.wantsKind : null,
          categoryId: category ? r.category.id : null,
        );
        expect(result.outcome.code, OutcomeCode.success, reason: r.title);
        return shownOf(result);
      }

      /// The first meaning engine, as the server ran it on 2026-12-16: the request's one text (title and
      /// details) against every vector, a bar on the raw closeness, five of each kind, the kinds taking turns.
      Future<_Shown> firstEngine(_Request r, double bar) async {
        final vector = (await Embedders.current.embed([
          requestText(r.title, r.details),
        ]))!.single;
        Future<_Shown> closest(String kind, Map<int, String> titles) async {
          final table = kind == 'listing' ? 'listing' : 'service';
          final rows = await session.db.unsafeQuery(
            'SELECT t.id, m.closeness FROM $table t '
            "JOIN embedding e ON e.kind = '$kind' AND e.target_id = t.id "
            'CROSS JOIN LATERAL (SELECT 1 - (e.embedding <=> @query::text::vector) AS closeness) AS m '
            "WHERE t.college_id = @college AND t.status = 'available' "
            'AND m.closeness >= @bar::double precision '
            'ORDER BY m.closeness DESC, t.id ASC LIMIT 5',
            parameters: QueryParameters.named({
              'query': vectorLiteral(vector),
              'college': collegeId,
              'bar': bar,
            }),
          );
          return [
            for (final row in rows)
              (
                isService: kind == 'service',
                id: row[0] as int,
                title: titles[row[0] as int]!,
                score: (row[1] as num).toDouble(),
              ),
          ];
        }

        return _takeTurns(
          await closest('listing', listingTitle),
          await closest('service', serviceTitle),
          r.wantsKind != CategoryKind.item,
        );
      }

      String describe(Iterable<_Request> rs) {
        final kinds = <String, int>{};
        for (final r in rs) {
          kinds[r.kind] = (kinds[r.kind] ?? 0) + 1;
        }
        return '${rs.length} requests '
            '(${kinds.entries.map((e) => '${e.value} ${e.key}').join(', ')}); '
            '${rs.where((r) => r.answerable).length} have a true answer '
            '(${rs.where((r) => r.trueServices.isNotEmpty).length} of them a service), '
            '${rs.where((r) => !r.answerable).length} have none';
      }

      void head(String title) {
        say('');
        say(title);
        say(
          '${'how'.padRight(50)} ${'found'.padLeft(8)}  ${'alarms'.padLeft(7)}  '
          'right of all shown',
        );
      }

      Future<_Tally> run(
        String label,
        List<_Request> requests,
        Future<_Shown> Function(_Request) how, {
        Map<_Request, _Shown>? keep,
      }) async {
        final tally = _Tally();
        for (final r in requests) {
          final shown = await how(r);
          keep?[r] = shown;
          tally.add(r, shown);
        }
        say(tally.row(label));
        return tally;
      }

      _Shown anyWord(_Request r) {
        final words = _practiceWords('${r.title} ${r.details}');
        final items = [
          for (final m in _practiceHalf(practiceListings, words, [16, 8, 4, 2]))
            (isService: false, id: m.id, title: m.title, score: 0.0),
        ];
        final services = [
          for (final m in _practiceHalf(practiceServices, words, [16, 8, 4]))
            (isService: true, id: m.id, title: m.title, score: 0.0),
        ];
        return _takeTurns(items, services, r.wantsKind != CategoryKind.item);
      }

      /// The other direction, over the requests of [requests]: for every thing, the requests it reaches at
      /// [bar] (RequestMatcher.hits, the query the seller's list and the alert run), at most [limit] of them.
      Future<void> otherDirection(
        String label,
        List<_Request> requests,
        double bar, {
        required int limit,
        bool list = false,
      }) async {
        final rules = await MatchRules.load(session);
        final average = (await Yardstick.average())!;
        final byPost = {for (final r in requests) r.postId: r};
        final rightFor = <_Request, int>{};
        final toldFor = <_Request, int>{};
        final wrong = <String>[];
        var thingsWithTrue = 0;
        var thingsWithTrueShown = 0;
        var thingsWithout = 0;
        var thingsWithoutShown = 0;
        var right = 0;
        var total = 0;
        for (final thing in things) {
          final isService = thing.kind == AnswerTargetKind.service;
          bool answers(_Request r) => isService
              ? r.trueServices.contains(thing.id)
              : r.trueListings.contains(thing.id);
          // More than [limit] are read, because the hits hold both halves' requests.
          final hits = [
            for (final h in await matcher.hits(
              session,
              thing,
              average: average,
              rules: rules,
              bar: bar,
              limit: 200,
            ))
              if (byPost.containsKey(h.postId)) h,
          ].take(limit).toList();
          final hasTrue = requests.any(answers);
          var shownTrue = false;
          for (final h in hits) {
            final r = byPost[h.postId]!;
            total++;
            toldFor[r] = (toldFor[r] ?? 0) + 1;
            if (answers(r)) {
              right++;
              shownTrue = true;
              rightFor[r] = (rightFor[r] ?? 0) + 1;
            } else {
              wrong.add(
                '  ${h.score.toStringAsFixed(3)}  ${r.title} -> ${thing.title}'
                '${r.answerable ? '' : '   [request has no answer]'}',
              );
            }
          }
          if (hasTrue) {
            thingsWithTrue++;
            if (shownTrue) thingsWithTrueShown++;
          } else {
            thingsWithout++;
            if (hits.isNotEmpty) thingsWithoutShown++;
          }
        }
        final answerable = requests.where((r) => r.answerable).toList();
        final none = requests.where((r) => !r.answerable).toList();
        final found = answerable.where((r) => (rightFor[r] ?? 0) > 0).length;
        final alarms = none.where((r) => (toldFor[r] ?? 0) > 0).length;
        say(
          '${label.padRight(50)} ${'$found/${answerable.length}'.padLeft(8)}  '
          '${'$alarms/${none.length}'.padLeft(7)}  '
          '${total == 0 ? '   - ' : '${(100 * right / total).toStringAsFixed(0).padLeft(4)}%'} '
          '${'($right of $total)'.padLeft(13)}   things with a true request: one reached '
          '$thingsWithTrueShown/$thingsWithTrue; things with none: reached any '
          '$thingsWithoutShown/$thingsWithout',
        );
        if (list) {
          wrong.sort((a, b) => b.compareTo(a));
          for (final line in wrong) {
            say(line);
          }
        }
      }

      void listMisses(
        String label,
        List<_Request> requests,
        Map<_Request, _Shown> shown,
        Map<_Request, _Shown> unbarred,
      ) {
        bool isTrue(
          _Request r,
          ({bool isService, int id, String title, double score}) s,
        ) => s.isService
            ? r.trueServices.contains(s.id)
            : r.trueListings.contains(s.id);
        say('');
        say(
          '$label: false alarms (a request with no answer was shown something), highest first:',
        );
        final alarms =
            [
              for (final r in requests)
                if (!r.answerable && shown[r]!.isNotEmpty) r,
            ]..sort(
              (a, b) => shown[b]!.first.score.compareTo(shown[a]!.first.score),
            );
        for (final r in alarms) {
          final s = shown[r]!;
          say(
            '  [${r.near}] ${r.title} <${r.category.slug}> -> ${s.first.title} '
            '(${s.first.score.toStringAsFixed(2)})'
            '${s.length > 1 ? ' and ${s.length - 1} more' : ''}',
          );
        }
        say('$label: misses (a true answer exists, none was shown):');
        for (final r in requests) {
          if (!r.answerable) continue;
          final s = shown[r]!;
          if (s.any((x) => isTrue(r, x))) continue;
          final best = unbarred[r]!.where((x) => isTrue(r, x)).toList();
          say(
            '  [${r.kind}] ${r.title} <${r.category.slug}> -> '
            '${s.isEmpty ? 'nothing shown' : '${s.first.title} (${s.first.score.toStringAsFixed(2)})'}'
            '; best true answer with no bar: '
            '${best.isEmpty ? 'not in the best five' : '${best.first.title} (${best.first.score.toStringAsFixed(2)})'}',
          );
        }
      }

      test('the tables', () async {
        final requests = [
          for (final r in all)
            if (r.half == half) r,
        ];
        say(
          'The whole set: ${describe(all)}. Board: ${listingTitle.length} '
          'listings, ${serviceTitle.length} services.',
        );
        say(
          'THIS RUN MEASURES THE ${half == 'tune' ? 'TUNING' : 'HELD-OUT'} '
          'HALF: ${describe(requests)}.',
        );
        say(
          'found = of the requests with a true answer, how many were shown one among the (at most five) shown; '
          'alarms = of the requests with no answer, how many were shown anything; '
          'right of all shown = the share of everything shown that truly answers.',
        );
        await defaults();

        head('WHAT THE SERVER RAN BEFORE, AND WHAT IT RUNS NOW');
        await run(
          'the old any-word rule (until 2026-12-16)',
          requests,
          (r) async => anyWord(r),
        );
        await run(
          'the first engine: one bar of 0.41',
          requests,
          (r) => firstEngine(r, 0.41),
        );
        final shown = <_Request, _Shown>{};
        final now = await run(
          'the rule now, as set (category sent)',
          requests,
          ask,
          keep: shown,
        );
        say(
          '    where the first true answer stood among those shown: ${now.ranks}',
        );
        await run(
          'the rule now, the app sending the board only',
          requests,
          (r) => ask(r, category: false),
        );
        await run(
          'the rule now, the app sending nothing',
          requests,
          (r) => ask(r, category: false, kind: false),
        );
        Embedders.current = const NoEmbedder();
        await run(
          'embedder down: the word fallback (category sent)',
          requests,
          ask,
        );
        await run(
          'embedder down: the word fallback, board only',
          requests,
          (r) => ask(r, category: false),
        );
        Embedders.current = TeiEmbedder(Uri.parse(url));

        // With no bar, no spread and nothing held back: where the true answer ranks.
        await rule(SettingKeys.answerBar, 0);
        await rule(SettingKeys.answerSpread, 1);
        await rule(SettingKeys.besidePenalty, 0);
        final unbarred = <_Request, _Shown>{};
        head(
          'THE RANKING ALONE (no bar, no spread, nothing held back: the best five of everything)',
        );
        final ranking = await run(
          'the rule now',
          requests,
          ask,
          keep: unbarred,
        );
        say('    where the first true answer stood: ${ranking.ranks}');
        await defaults();

        if (finalTableOnly) {
          head(
            'THE OTHER DIRECTION (the requests of this half as the open requests)',
          );
          await otherDirection(
            "the seller's list, as set (${defaultSellerBar.toStringAsFixed(2)}, five at most)",
            requests,
            defaultSellerBar,
            limit: 5,
          );
          await otherDirection(
            'the alert, as set (${defaultAlertBar.toStringAsFixed(2)})',
            requests,
            defaultAlertBar,
            limit: 200,
            list: true,
          );
          listMisses('The rule now, as set', requests, shown, unbarred);
          return;
        }

        head(
          'THE FIRST ENGINE AT OTHER BARS (title and details as one text, raw closeness)',
        );
        for (final bar in [0.37, 0.39, 0.41, 0.43, 0.45, 0.47, 0.50]) {
          await run(
            'first engine, bar ${bar.toStringAsFixed(2)}',
            requests,
            (r) => firstEngine(r, bar),
          );
        }

        head('THE RULE NOW AT OTHER BARS (everything else as set)');
        for (var b = 15; b <= 34; b++) {
          await rule(SettingKeys.answerBar, b / 100);
          await run('bar ${(b / 100).toStringAsFixed(2)}', requests, ask);
        }
        await defaults();

        head(
          'ONE PART TAKEN AWAY AT A TIME (the bar moved so the false alarms stay about the same)',
        );
        await run('as set', requests, ask);
        await rule(SettingKeys.answerSpread, 1);
        await run(
          'no spread: everything above the bar, five at most',
          requests,
          ask,
        );
        await defaults();
        await rule(SettingKeys.besidePenalty, 0);
        await run('nothing held back as beside the point', requests, ask);
        await defaults();
        for (final bar in [0.19, 0.20, 0.21]) {
          await rule(SettingKeys.categoryHeadStart, 0);
          await rule(SettingKeys.answerBar, bar);
          await run(
            'no category head start, bar ${bar.toStringAsFixed(2)}',
            requests,
            ask,
          );
        }
        await defaults();

        head('THE NUMBERS BESIDE THE ONES CHOSEN');
        for (final h in [0.03, 0.04, 0.05, 0.06, 0.08, 0.10]) {
          await rule(SettingKeys.categoryHeadStart, h);
          await run('head start ${h.toStringAsFixed(2)}', requests, ask);
        }
        await defaults();
        for (final spread in [0.03, 0.04, 0.06, 0.08, 0.10, 1.0]) {
          await rule(SettingKeys.answerSpread, spread);
          await run('spread ${spread.toStringAsFixed(2)}', requests, ask);
        }
        await defaults();
        for (final p in [0.0, 0.05, 0.10, 1.0]) {
          await rule(SettingKeys.besidePenalty, p);
          await run('beside penalty ${p.toStringAsFixed(2)}', requests, ask);
        }
        await defaults();

        head(
          'THE WORD FALLBACK AT OTHER SHARES (embedder down; category sent)',
        );
        Embedders.current = const NoEmbedder();
        for (final share in [0.5, 0.6, 0.75, 1.0]) {
          await rule(SettingKeys.wordShare, share);
          await run('word share $share', requests, ask);
        }
        await defaults();
        Embedders.current = TeiEmbedder(Uri.parse(url));

        head(
          'THE OTHER DIRECTION (the requests of this half as the open requests; every listing and service in '
          'turn as the thing just posted). found = requests reached by a thing that truly answers them; alarms '
          '= requests with no answer reached by anything',
        );
        for (final bar in [0.21, 0.23, 0.25, 0.27, 0.28]) {
          await otherDirection(
            "the seller's list, bar ${bar.toStringAsFixed(2)}, five at most",
            requests,
            bar,
            limit: 5,
          );
        }
        for (final bar in [0.26, 0.27, 0.28, 0.29, 0.30, 0.31, 0.32, 0.34]) {
          await otherDirection(
            'the alert, bar ${bar.toStringAsFixed(2)}',
            requests,
            bar,
            limit: 200,
            list: bar == defaultAlertBar,
          );
        }

        listMisses('The rule now, as set', requests, shown, unbarred);
        say('');
        say('Request texts: ${requestTexts('title', 'details')}');
      }, timeout: const Timeout(Duration(minutes: 60)));
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
