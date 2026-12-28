// "Already on LCM?": when a student presses post on a Looking For request, up to five available listings and
// services of their college that may already answer it (SRS 2.2: "show them the top 5 items/services already in
// our database that they may have missed"), and a record of what was shown and what the student then did.
//
// Two engines, the first that can answer wins:
//   - meaning (the normal case). The draft's two texts (its title, and its title with its details) are embedded
//     in one call and averaged into one vector (matching/embedding_texts.dart), which is compared with the
//     stored vectors of the college's available listings and services. A candidate's MATCH SCORE is
//         closeness (1 minus PostgreSQL's cosine distance, <=>)
//         minus the request's floor (how close it is to posts in general, matching/yardstick.dart)
//         plus the head start when the candidate is in the top-level category the student picked,
//         minus the head start when it is the other kind of thing (an item for a request filed under services),
//     and a candidate that is beside the point (the AirPods, for "a case for my airpods": match_words.dart)
//     loses the beside penalty. Candidates at or above the rule matching.answer_score are kept, best first,
//     and of those only the ones within matching.answer_spread of the best. Nothing at or above the bar means
//     nothing is shown, and the app posts straight away.
//   - words (only when the embedder cannot be reached). A STRICT word rule: a candidate matches only when its
//     title (a listing's title; a service's name and category name) holds at least the rule matching.word_share
//     of the request TITLE's meaningful words, a word counting when it is the same word (book and textbook,
//     labtop and laptop). When the student picked a category the candidate must also be in its top-level
//     category (any service, for a request-only category), and must not be beside the point. Words of the
//     details never make a match by themselves.
// Either way at most five, and the caller's own posts are never shown. The meaning engine lists them best
// first, whatever their kind; the word engine has the two kinds take turns, starting with the kind asked for.
// The student can always post anyway: the check never blocks.
//
// The measurements behind every number: test/integration/matching_bench_test.dart (run it with
// LCM_BENCH_EMBEDDER_URL set), deploy/embedder/README.md and the report of 2026-12-16.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../listings/auction_rules.dart';
import '../listings/listing_rows.dart';
import '../matching/embedder.dart';
import '../matching/embedding_texts.dart';
import '../matching/match_rules.dart';
import '../matching/match_words.dart';
import '../matching/yardstick.dart';
import '../shared/rule_failure.dart';
import '../shared/schema_extras.dart';
import 'looking_for_service.dart';
import 'service_rows.dart';

export '../matching/match_words.dart'
    show defaultWordShare, passesWordRule, titleShare, titleWords;

/// The most answers shown (SRS 2.2: "the top 5").
const maxAnswers = 5;

/// How many of each kind the database hands back for the last steps (beside the point, the spread): enough that
/// five are left after some are dropped.
const _shortlist = 20;

/// A candidate on the shortlist: its answer, and the title its words are read from.
typedef _Candidate = ({AnswerEntry entry, String wordsTitle, double score});

class LookingForAnswers {
  const LookingForAnswers();

  /// The things already on LCM that may answer a request with [title] and [details], at most five, and the id
  /// of the record of this showing. [categoryId] is the category the student picked on the form (any open
  /// category); without it [wantsKind] still says which kind of thing is wanted. Nothing is recorded when
  /// nothing is found, nor for a developer browsing another college (who leaves no trace there).
  Future<FindAnswersResult> find(
    Session session,
    Student student, {
    required String title,
    required String details,
    CategoryKind? wantsKind,
    int? categoryId,
  }) async {
    // The check runs on a draft that passed the form's limits, so the same limits bound what is searched.
    if (title.trim().length > requestTitleMaxLength) {
      throw RuleFailure.invalid(
        'title',
        'Keep it to $requestTitleMaxLength characters.',
      );
    }
    if (details.trim().length > requestDetailsMaxLength) {
      throw RuleFailure.invalid(
        'details',
        'Keep it to $requestDetailsMaxLength characters.',
      );
    }
    if (title.trim().isEmpty) {
      return FindAnswersResult(outcome: successOutcome(), answers: []);
    }
    final words = titleWords(title);
    await SchemaExtras.ensure(session);
    final college = student.marketCollegeId;
    final me = student.id!;
    final rules = await MatchRules.load(session);
    // A category that does not exist is treated as none: the check never refuses a draft.
    final category = categoryId == null
        ? null
        : await Category.db.findById(session, categoryId);
    final side = _RequestSide(
      top: category == null ? null : category.parentId ?? category.id,
      isItem: category != null
          ? category.kind == CategoryKind.item
          : wantsKind == null
          ? null
          : wantsKind == CategoryKind.item,
      requestOnly: category?.kind == CategoryKind.request,
      shape: requestShape(title),
    );

    final vectors = await Embedders.current.embed(requestTexts(title, details));
    final query = vectors == null ? null : averageDirection(vectors);
    final average = query == null ? null : await Yardstick.average();
    final AnswerEngine engine;
    final double bar;
    final List<AnswerEntry> answers;
    if (query != null && average != null) {
      engine = AnswerEngine.meaning;
      bar = rules.answerBar;
      final literal = vectorLiteral(query);
      final floor = Yardstick.floorOf(query, average);
      answers = _bestFirst(
        [
          ...await _closeListings(
            session,
            college,
            me,
            literal,
            floor,
            rules,
            side,
          ),
          ...await _closeServices(
            session,
            college,
            me,
            literal,
            floor,
            rules,
            side,
          ),
        ],
        shape: side.shape,
        bar: bar,
        spread: rules.answerSpread,
        besidePenalty: rules.besidePenalty,
      );
    } else {
      engine = AnswerEngine.words;
      bar = rules.wordShare;
      if (words.isEmpty) {
        return FindAnswersResult(outcome: successOutcome(), answers: []);
      }
      answers = takeTurns(
        items: await _wordListings(session, college, me, words, bar, side),
        services: await _wordServices(session, college, me, words, bar, side),
        servicesFirst: side.isItem == false,
      );
    }
    if (answers.isEmpty || student.isViewingAnotherCollege) {
      return FindAnswersResult(outcome: successOutcome(), answers: answers);
    }
    final check = await AnswerCheck.db.insertRow(
      session,
      AnswerCheck(
        studentId: me,
        collegeId: college,
        wantsKind: wantsKind ?? category?.kind,
        categoryId: category?.id,
        words: words,
        listingIds: [
          for (final a in answers)
            if (a.listing != null) a.listing!.id,
        ],
        serviceIds: [
          for (final a in answers)
            if (a.service != null) a.service!.id,
        ],
        engine: engine,
        bar: bar,
        listingScores: [
          for (final a in answers)
            if (a.listing != null) a.score / 100,
        ],
        serviceScores: [
          for (final a in answers)
            if (a.service != null) a.score / 100,
        ],
      ),
    );
    return FindAnswersResult(
      outcome: successOutcome(),
      answers: answers,
      checkId: check.id,
    );
  }

  /// The last steps of the meaning engine, on the shortlist the database handed back: a candidate beside the
  /// point of the request loses [besidePenalty]; those still at or above [bar] are put best first (a tie:
  /// listings before services, then the lower id); only those within [spread] of the best are kept, at most
  /// [maxAnswers].
  static List<AnswerEntry> _bestFirst(
    List<_Candidate> shortlist, {
    required RequestShape? shape,
    required double bar,
    required double spread,
    required double besidePenalty,
  }) {
    final kept = <_Candidate>[];
    for (final candidate in shortlist) {
      final score = besideThePoint(shape, candidate.wordsTitle)
          ? candidate.score - besidePenalty
          : candidate.score;
      if (score < bar) continue;
      kept.add((
        entry: candidate.entry.copyWith(score: (score * 100).round()),
        wordsTitle: candidate.wordsTitle,
        score: score,
      ));
    }
    if (kept.isEmpty) return const [];
    int idOf(AnswerEntry e) => e.listing?.id ?? e.service!.id;
    kept.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final byKind = a.entry.kind.index.compareTo(b.entry.kind.index);
      return byKind != 0 ? byKind : idOf(a.entry).compareTo(idOf(b.entry));
    });
    final least = kept.first.score - spread;
    return [
      for (final candidate in kept.take(maxAnswers))
        if (candidate.score >= least) candidate.entry,
    ];
  }

  /// At most [maxAnswers], the two kinds taking turns, the first kind first (topSuggestions): the word engine's
  /// order.
  static List<AnswerEntry> takeTurns({
    required List<AnswerEntry> items,
    required List<AnswerEntry> services,
    required bool servicesFirst,
  }) {
    final first = servicesFirst ? services : items;
    final second = servicesFirst ? items : services;
    final taken = <AnswerEntry>[];
    for (
      var i = 0;
      taken.length < maxAnswers && (i < first.length || i < second.length);
      i++
    ) {
      if (i < first.length) taken.add(first[i]);
      if (i < second.length && taken.length < maxAnswers) taken.add(second[i]);
    }
    return taken;
  }

  // ---------------------------------------------------------------------------------------------------------
  // Meaning
  // ---------------------------------------------------------------------------------------------------------

  /// The match score of the candidate whose category row is c and whose stored vector is e, as SQL: two steps,
  /// so the closeness is worked out once.
  static final String _scoreSql =
      'CROSS JOIN LATERAL '
      '(SELECT 1 - (e.embedding <=> @query::text::vector) AS closeness) AS v '
      'CROSS JOIN LATERAL (SELECT v.closeness - @floor::double precision + '
      '${headStartSql(requestTop: '@requestTop::bigint', requestIsItem: '@requestIsItem::boolean', thing: 'c')} '
      'AS score) AS m ';

  Map<String, Object?> _scoreParameters(
    int college,
    int me,
    String query,
    double floor,
    MatchRules rules,
    _RequestSide side,
  ) => {
    'college': college,
    'me': me,
    'query': query,
    'model': embeddingModel,
    'floor': floor,
    'head': rules.headStart,
    'requestTop': side.top,
    'requestIsItem': side.isItem,
    // The beside penalty can only lower a score, so the bar is safe to apply before it.
    'bar': rules.answerBar,
  };

  /// The available listings of [college], not [me]'s, with the highest match scores at or above the bar.
  Future<List<_Candidate>> _closeListings(
    Session session,
    int college,
    int me,
    String query,
    double floor,
    MatchRules rules,
    _RequestSide side,
  ) async {
    final now = AuctionClock.now();
    final rows = await session.db.unsafeQuery(
      '${listingCardSelect.replaceFirst('\nFROM listing l', ', v.closeness, m.score\nFROM listing l')}'
      "JOIN embedding e ON e.kind = 'listing' AND e.target_id = l.id AND e.model = @model "
      '$_scoreSql'
      "WHERE l.college_id = @college AND l.status = 'available' "
      'AND l.seller_id <> @me AND m.score >= @bar::double precision '
      'AND $listingAuctionLiveSql '
      'ORDER BY m.score DESC, l.id ASC '
      'LIMIT $_shortlist',
      parameters: QueryParameters.named({
        ..._scoreParameters(college, me, query, floor, rules, side),
        'now': auctionSqlTime(now),
      }),
    );
    return [
      for (final row in rows)
        (
          entry: _meaningEntry(
            AnswerTargetKind.listing,
            closeness: (row[listingCardColumnCount] as num).toDouble(),
            score: (row[listingCardColumnCount + 1] as num).toDouble(),
            listing: listingCardFromRow(row, now),
          ),
          wordsTitle: row[1] as String,
          score: (row[listingCardColumnCount + 1] as num).toDouble(),
        ),
    ];
  }

  /// The available services of [college], not [me]'s, with the highest match scores at or above the bar.
  Future<List<_Candidate>> _closeServices(
    Session session,
    int college,
    int me,
    String query,
    double floor,
    MatchRules rules,
    _RequestSide side,
  ) async {
    final rows = await session.db.unsafeQuery(
      '${serviceCardSelect.replaceFirst('\nFROM service s', ', v.closeness, m.score, c.name\nFROM service s')}'
      "JOIN embedding e ON e.kind = 'service' AND e.target_id = s.id AND e.model = @model "
      '$_scoreSql'
      "WHERE s.college_id = @college AND s.status = 'available' "
      'AND s.owner_id <> @me AND m.score >= @bar::double precision '
      'ORDER BY m.score DESC, s.id ASC '
      'LIMIT $_shortlist',
      parameters: QueryParameters.named(
        _scoreParameters(college, me, query, floor, rules, side),
      ),
    );
    return [
      for (final row in rows)
        (
          entry: _meaningEntry(
            AnswerTargetKind.service,
            closeness: (row[13] as num).toDouble(),
            score: (row[14] as num).toDouble(),
            service: serviceCardFromRow(row),
          ),
          wordsTitle: '${row[1] as String} ${row[15] as String}',
          score: (row[14] as num).toDouble(),
        ),
    ];
  }

  static AnswerEntry _meaningEntry(
    AnswerTargetKind kind, {
    required double closeness,
    required double score,
    ListingCard? listing,
    ServiceCard? service,
  }) => AnswerEntry(
    kind: kind,
    listing: listing,
    service: service,
    score: (score * 100).round(),
    closeness: closeness,
  );

  // ---------------------------------------------------------------------------------------------------------
  // Words (the fallback)
  // ---------------------------------------------------------------------------------------------------------

  /// The five available listings of [college], not [me]'s, whose titles hold at least [share] of [words] and
  /// that are of the request's side: the highest share first, then the title in character order, then the id.
  Future<List<AnswerEntry>> _wordListings(
    Session session,
    int college,
    int me,
    List<String> words,
    double share,
    _RequestSide side,
  ) async {
    final now = AuctionClock.now();
    final titles = await session.db.unsafeQuery(
      "SELECT l.id, l.title, COALESCE(c.parent_id, c.id), c.kind = 'item' "
      'FROM listing l JOIN category c ON c.id = l.category_id '
      "WHERE l.college_id = @college AND l.status = 'available' "
      'AND l.seller_id <> @me AND $listingAuctionLiveNoJoinSql',
      parameters: QueryParameters.named({
        'college': college,
        'me': me,
        'now': auctionSqlTime(now),
      }),
    );
    final best = _bestByShare(
      [
        for (final r in titles)
          if (side.takes(top: r[2] as int, isItem: r[3] as bool) &&
              !besideThePoint(side.shape, r[1] as String))
            (r[0] as int, r[1] as String),
      ],
      words,
      share,
    );
    if (best.isEmpty) return const [];
    final rows = await session.db.unsafeQuery(
      '${listingCardSelect}WHERE l.id = ANY(@ids::bigint[])',
      parameters: QueryParameters.named({
        'ids': [for (final b in best) b.id],
      }),
    );
    final cards = {
      for (final row in rows) row[0] as int: listingCardFromRow(row, now),
    };
    return [
      for (final b in best)
        if (cards[b.id] != null)
          AnswerEntry(
            kind: AnswerTargetKind.listing,
            listing: cards[b.id],
            score: (b.share * 100).round(),
          ),
    ];
  }

  /// The five available services of [college], not [me]'s, whose name and category name hold at least [share]
  /// of [words] and that are of the request's side, in the same order as [_wordListings].
  Future<List<AnswerEntry>> _wordServices(
    Session session,
    int college,
    int me,
    List<String> words,
    double share,
    _RequestSide side,
  ) async {
    final names = await session.db.unsafeQuery(
      "SELECT s.id, s.name || ' ' || c.name, s.name, "
      "COALESCE(c.parent_id, c.id), c.kind = 'item' FROM service s "
      'JOIN category c ON c.id = s.category_id '
      "WHERE s.college_id = @college AND s.status = 'available' "
      'AND s.owner_id <> @me',
      parameters: QueryParameters.named({'college': college, 'me': me}),
    );
    final sortName = {for (final r in names) r[0] as int: r[2] as String};
    final best = _bestByShare(
      [
        for (final r in names)
          if (side.takes(top: r[3] as int, isItem: r[4] as bool) &&
              !besideThePoint(side.shape, r[1] as String))
            (r[0] as int, r[1] as String),
      ],
      words,
      share,
      sortTitle: (id) => sortName[id]!,
    );
    if (best.isEmpty) return const [];
    final rows = await session.db.unsafeQuery(
      '${serviceCardSelect}WHERE s.id = ANY(@ids::bigint[])',
      parameters: QueryParameters.named({
        'ids': [for (final b in best) b.id],
      }),
    );
    final cards = {
      for (final row in rows) row[0] as int: serviceCardFromRow(row),
    };
    return [
      for (final b in best)
        if (cards[b.id] != null)
          AnswerEntry(
            kind: AnswerTargetKind.service,
            service: cards[b.id],
            score: (b.share * 100).round(),
          ),
    ];
  }

  /// The [maxAnswers] of [candidates] (id, title) at or above [share], best first.
  static List<({int id, double share})> _bestByShare(
    List<(int, String)> candidates,
    List<String> words,
    double share, {
    String Function(int id)? sortTitle,
  }) {
    final kept = <({int id, double share, String title})>[];
    for (final (id, title) in candidates) {
      final s = titleShare(words, title, near: true);
      if (s >= share && s > 0) {
        kept.add((id: id, share: s, title: sortTitle?.call(id) ?? title));
      }
    }
    kept.sort((a, b) {
      final byShare = b.share.compareTo(a.share);
      if (byShare != 0) return byShare;
      final byTitle = a.title.compareTo(b.title);
      return byTitle != 0 ? byTitle : a.id.compareTo(b.id);
    });
    return [
      for (final k in kept.take(maxAnswers)) (id: k.id, share: k.share),
    ];
  }

  /// Stores what the student did after the sheet: [choice], and for opened and messaged which answer
  /// ([targetKind], [targetId]), which must be one of those shown. Another student's record, and one that does
  /// not exist, are refused in the same words. A later choice replaces an earlier one.
  Future<void> recordChoice(
    Session session,
    Student student, {
    required int checkId,
    required AnswerChoice choice,
    AnswerTargetKind? targetKind,
    int? targetId,
  }) async {
    final check = await AnswerCheck.db.findById(session, checkId);
    if (check == null || check.studentId != student.id) {
      throw RuleFailure.forbidden(LookingForService.noSuchCheck);
    }
    final pointsAtOne =
        choice == AnswerChoice.opened || choice == AnswerChoice.messaged;
    if (pointsAtOne) {
      final shown = switch (targetKind) {
        AnswerTargetKind.listing => check.listingIds,
        AnswerTargetKind.service => check.serviceIds,
        null => const <int>[],
      };
      if (targetId == null || !shown.contains(targetId)) {
        throw RuleFailure.invalid(
          'targetId',
          'Choose one of the answers that were shown.',
        );
      }
    }
    await AnswerCheck.db.updateRow(
      session,
      check.copyWith(
        choice: choice,
        choiceTargetKind: pointsAtOne ? targetKind : null,
        choiceTargetId: pointsAtOne ? targetId : null,
        choiceAt: DateTime.now().toUtc(),
      ),
      columns: (t) => [
        t.choice,
        t.choiceTargetKind,
        t.choiceTargetId,
        t.choiceAt,
      ],
    );
  }
}

/// What the request brings to a comparison: the top-level category the student picked ([top]; null when the app
/// sent no category), whether an item is wanted ([isItem]; null when not known), whether the category is a
/// request-only one (Gigs & jobs, Rides: nothing is ever filed there, so any service is on its side), and the
/// title's shape for the beside-the-point rule.
class _RequestSide {
  const _RequestSide({
    required this.top,
    required this.isItem,
    required this.requestOnly,
    required this.shape,
  });

  final int? top;
  final bool? isItem;
  final bool requestOnly;
  final RequestShape? shape;

  /// The word engine's side rule for a candidate in the top-level category [top] that is an item or not: with
  /// a category picked, the candidate must be in its top-level category (any service, for a request-only one);
  /// with only a kind asked for, or nothing, every candidate is taken, as before.
  bool takes({required int top, required bool isItem}) {
    final mine = this.top;
    if (mine == null) return true;
    return requestOnly ? !isItem : top == mine;
  }
}
