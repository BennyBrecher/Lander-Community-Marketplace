// Keeps the meaning vectors (the embedding table) in step with the listings, services and Looking For requests.
//
// Three ways a vector is made:
//   1. After a write. When a listing, a service or a request is created or edited, its vector is made in the
//      background AFTER the write's own transaction has committed ([EmbeddingKeeper.afterWrite]). The write
//      answers at once; if the embedder is down, the failure is logged and swallowed and the write has still
//      succeeded.
//   2. The filler ([EmbeddingStore.fill]). It embeds whatever matching can search (available listings, available
//      services, open requests) that has no vector, or one made from older text or another model, in batches of
//      32. It runs in the background shortly after the server starts and every ten minutes after, never
//      delaying the start or /readyz, and a developer can run it from the dashboard (runMatchingFill).
//   3. Nothing else: a text whose fingerprint has not changed is never sent again.
// A request's vector is the average direction of its two texts' vectors (embedding_texts.dart); a listing's and
// a service's is the vector of its one text.
//
// Once a listing's or a service's vector exists, the match alert is checked for it (match_alerts.dart): right
// after the write, and again by the filler for anything posted in the last day that was never checked, so a
// short embedder outage loses no alert.
// Purging a listing, a service, a request or a student removes their vectors (admin/purge.dart).
import 'dart:async';

import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import 'embedder.dart';
import 'embedding_texts.dart';
import 'match_alerts.dart';
import 'yardstick.dart';

/// One thing that has, or should have, a vector: its kind, id, college and the exact texts to embed (their
/// vectors are averaged into the one that is stored).
typedef EmbeddingTarget = ({
  EmbeddingKind kind,
  int id,
  int collegeId,
  List<String> texts,
});

class EmbeddingStore {
  const EmbeddingStore();

  /// The order kinds are filled and reported in.
  static const kinds = [
    EmbeddingKind.listing,
    EmbeddingKind.service,
    EmbeddingKind.looking_for,
  ];

  // ---------------------------------------------------------------------------------------------------------
  // What to embed
  // ---------------------------------------------------------------------------------------------------------

  /// The things of [kind] with the text each is embedded as. With [ids], exactly those (in any state, so a
  /// service waiting for review already has its vector when it is approved); without, only what matching can
  /// search: available listings and services, open requests.
  Future<List<EmbeddingTarget>> targets(
    Session session,
    EmbeddingKind kind, {
    Set<int>? ids,
  }) async {
    if (ids != null && ids.isEmpty) return const [];
    final which = ids == null ? null : 'id = ANY(@ids::bigint[])';
    final (sql, build) = switch (kind) {
      EmbeddingKind.listing => (
        'SELECT l.id, l.college_id, l.title, l.description FROM listing l '
            "WHERE ${which == null ? "l.status = 'available'" : 'l.$which'} "
            'ORDER BY l.id',
        (DatabaseResultRow r) => [listingText(r[2] as String, r[3] as String)],
      ),
      EmbeddingKind.service => (
        'SELECT s.id, s.college_id, s.name, c.name, s.description '
            'FROM service s JOIN category c ON c.id = s.category_id '
            "WHERE ${which == null ? "s.status = 'available'" : 's.$which'} "
            'ORDER BY s.id',
        (DatabaseResultRow r) => [
          serviceText(r[2] as String, r[3] as String, r[4] as String),
        ],
      ),
      EmbeddingKind.looking_for => (
        'SELECT p.id, p.college_id, p.title, p.details FROM looking_for_post p '
            "WHERE ${which == null ? "p.status = 'open'" : 'p.$which'} "
            'ORDER BY p.id',
        (DatabaseResultRow r) => requestTexts(r[2] as String, r[3] as String),
      ),
    };
    final rows = await session.db.unsafeQuery(
      sql,
      parameters: QueryParameters.named({'ids': ?ids?.toList()}),
    );
    return [
      for (final r in rows)
        (kind: kind, id: r[0] as int, collegeId: r[1] as int, texts: build(r)),
    ];
  }

  /// The fingerprint and model of each stored vector of [kind], by target id.
  Future<Map<int, ({String fingerprint, String model})>> stored(
    Session session,
    EmbeddingKind kind, {
    Set<int>? ids,
  }) async {
    final rows = await session.db.unsafeQuery(
      'SELECT target_id, fingerprint, model FROM embedding WHERE kind = @kind'
      '${ids == null ? '' : ' AND target_id = ANY(@ids::bigint[])'}',
      parameters: QueryParameters.named({
        'kind': kind.name,
        'ids': ?ids?.toList(),
      }),
    );
    return {
      for (final r in rows)
        r[0] as int: (fingerprint: r[1] as String, model: r[2] as String),
    };
  }

  /// Whether [target] needs a (new) vector, given what is stored.
  static bool needsVector(
    EmbeddingTarget target,
    Map<int, ({String fingerprint, String model})> stored,
  ) {
    final have = stored[target.id];
    return have == null ||
        have.model != embeddingModel ||
        have.fingerprint != textsFingerprint(target.texts);
  }

  // ---------------------------------------------------------------------------------------------------------
  // Making and saving vectors
  // ---------------------------------------------------------------------------------------------------------

  /// Makes and saves the vectors of [targets] in batches. Stops at the first batch the embedder does not
  /// answer; that batch and the rest count as failed. Never throws because of the embedder.
  Future<({int embedded, int failed})> embedAndSave(
    Session session,
    List<EmbeddingTarget> targets,
  ) async {
    final embedder = Embedders.current;
    var embedded = 0;
    for (var start = 0; start < targets.length; start += embedBatchSize) {
      final end = start + embedBatchSize > targets.length
          ? targets.length
          : start + embedBatchSize;
      final batch = targets.sublist(start, end);
      final vectors = await embedder.embed([
        for (final t in batch) ...t.texts,
      ]);
      if (vectors == null) {
        return (embedded: embedded, failed: targets.length - start);
      }
      var next = 0;
      for (final target in batch) {
        final own = vectors.sublist(next, next + target.texts.length);
        next += target.texts.length;
        // One text: its vector as the embedder gave it. Two: their average direction.
        final vector = own.length == 1 ? own.single : averageDirection(own);
        if (vector != null) await _save(session, target, vector);
      }
      embedded += batch.length;
    }
    return (embedded: embedded, failed: 0);
  }

  /// Saves one vector over any older one of the same thing.
  Future<void> _save(
    Session session,
    EmbeddingTarget target,
    List<double> vector,
  ) => session.db.unsafeExecute(
    'INSERT INTO embedding '
    '(college_id, kind, target_id, model, embedding, fingerprint, embedded_at) '
    'VALUES (@college, @kind, @id, @model, @vector::text::vector, @fingerprint, @at) '
    'ON CONFLICT (kind, target_id) DO UPDATE SET college_id = EXCLUDED.college_id, '
    'model = EXCLUDED.model, embedding = EXCLUDED.embedding, '
    'fingerprint = EXCLUDED.fingerprint, embedded_at = EXCLUDED.embedded_at',
    parameters: QueryParameters.named({
      'college': target.collegeId,
      'kind': target.kind.name,
      'id': target.id,
      'model': embeddingModel,
      'vector': vectorLiteral(vector),
      'fingerprint': textsFingerprint(target.texts),
      'at': DateTime.now().toUtc(),
    }),
  );

  /// Makes the vectors of the [kind] things [ids] whose text changed or that have none. The after-write path.
  Future<({int embedded, int failed})> refresh(
    Session session,
    EmbeddingKind kind,
    Set<int> ids,
  ) async {
    final all = await targets(session, kind, ids: ids);
    final have = await stored(session, kind, ids: ids);
    return embedAndSave(session, [
      for (final t in all)
        if (needsVector(t, have)) t,
    ]);
  }

  // ---------------------------------------------------------------------------------------------------------
  // The filler and the dashboard's count
  // ---------------------------------------------------------------------------------------------------------

  static Future<MatchingFillReport>? _filling;

  /// Embeds everything matching can search that lacks a current vector. A second call while one runs gets the
  /// first one's report.
  Future<MatchingFillReport> fill(Session session) {
    final running = _filling;
    if (running != null) return running;
    final run = _fill(session);
    _filling = run;
    return run.whenComplete(() => _filling = null);
  }

  Future<MatchingFillReport> _fill(Session session) async {
    final watch = Stopwatch()..start();
    if (!Embedders.current.configured) {
      return MatchingFillReport(ran: false, kinds: [], milliseconds: 0);
    }
    final lines = <MatchingKindFill>[];
    for (final kind in kinds) {
      final all = await targets(session, kind);
      final have = await stored(session, kind);
      final due = [
        for (final t in all)
          if (needsVector(t, have)) t,
      ];
      final done = await embedAndSave(session, due);
      lines.add(
        MatchingKindFill(
          kind: kind,
          checked: all.length,
          embedded: done.embedded,
          failed: done.failed,
        ),
      );
    }
    // Anything posted in the last day whose match alert was never checked (the embedder was down when it was
    // posted) is checked now. A failure here never fails the fill.
    try {
      await const MatchAlerts().catchUp(session);
    } catch (_) {
      // The next run tries again.
    }
    return MatchingFillReport(
      ran: true,
      kinds: lines,
      milliseconds: watch.elapsedMilliseconds,
    );
  }

  /// For the dashboard: is an embedder set up, does it answer, and how many searchable things of each kind
  /// have a current vector, an out-of-date one, or none.
  Future<MatchingStatus> status(Session session) async {
    final embedder = Embedders.current;
    final counts = <MatchingKindCount>[];
    for (final kind in kinds) {
      final all = await targets(session, kind);
      final have = await stored(session, kind);
      var current = 0;
      var outOfDate = 0;
      var missing = 0;
      for (final t in all) {
        if (!have.containsKey(t.id)) {
          missing++;
        } else if (needsVector(t, have)) {
          outOfDate++;
        } else {
          current++;
        }
      }
      counts.add(
        MatchingKindCount(
          kind: kind,
          current: current,
          outOfDate: outOfDate,
          missing: missing,
        ),
      );
    }
    return MatchingStatus(
      configured: embedder.configured,
      answering: embedder.configured && await embedder.answers(),
      model: embeddingModel,
      kinds: counts,
    );
  }
}

/// The background side: vectors after writes, and the filler's runs after the start and every ten minutes.
abstract final class EmbeddingKeeper {
  static const _store = EmbeddingStore();
  static final Set<Future<void>> _jobs = {};
  static Timer? _sweeps;

  /// How long after the start the first filler run waits, and how often it runs after that.
  static const firstSweep = Duration(seconds: 20);
  static const sweepEvery = Duration(minutes: 10);

  /// Waits until every vector started so far is saved or has failed. Tests call it; the server never does.
  static Future<void> settled() async {
    while (_jobs.isNotEmpty) {
      await Future.wait(_jobs.toList());
    }
  }

  /// Makes the vector of the [kind] thing [id] in the background. Call it AFTER the write's transaction has
  /// committed. It returns at once, never throws, and does nothing when no embedder is set up.
  static void afterWrite(Session session, EmbeddingKind kind, int id) {
    if (!Embedders.current.configured) return;
    final Serverpod pod;
    try {
      pod = session.serverpod;
    } catch (_) {
      return;
    }
    final job = _inOwnSession(
      pod,
      (s) async {
        await _store.refresh(s, kind, {id});
        // The vector exists (or the embedder is down and the filler will catch up): the match alert.
        return const MatchAlerts().checkIfDue(s, kind, id);
      },
      'The ${kind.name} vector of $id was not made',
    );
    _jobs.add(job);
    unawaited(job.whenComplete(() => _jobs.remove(job)));
  }

  /// Runs the filler once in the background, now (after the demo college is loaded, say). Returns at once.
  static void fillInBackground(Session session) {
    if (!Embedders.current.configured) return;
    final job = _inOwnSession(
      session.serverpod,
      (s) => _store.fill(s),
      'The matching filler did not finish',
    );
    _jobs.add(job);
    unawaited(job.whenComplete(() => _jobs.remove(job)));
  }

  /// Starts the filler's runs: once shortly after the start, then every ten minutes. server.dart calls it after
  /// the server is listening; it returns at once.
  static void startSweeps(Serverpod pod) {
    if (!Embedders.current.configured || _sweeps != null) return;
    Yardstick.warmUp();
    Future<void> sweep() => _inOwnSession(
      pod,
      (s) => _store.fill(s),
      'The matching filler did not finish',
    );
    Timer(firstSweep, () => unawaited(sweep()));
    _sweeps = Timer.periodic(sweepEvery, (_) => unawaited(sweep()));
  }

  /// Runs [work] in a session of its own (the request that caused it may have finished) and logs, never
  /// throws, when it fails. The log names the error's kind only, as guard.dart does.
  static Future<void> _inOwnSession(
    Serverpod pod,
    Future<Object?> Function(Session session) work,
    String failure,
  ) async {
    Session? session;
    try {
      session = await pod.createSession(enableLogging: false);
      await work(session);
    } catch (error) {
      try {
        session?.log(
          '$failure: ${error.runtimeType}.',
          level: LogLevel.warning,
        );
      } catch (_) {
        // Nothing more can be done; the filler catches up later.
      }
    } finally {
      try {
        await session?.close();
      } catch (_) {}
    }
  }
}
