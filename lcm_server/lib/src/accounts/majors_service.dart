// The list of majors as a developer edits it on the dashboard's Majors page, and the one rule every write of a major
// obeys: the name saved is a name on the list.
//
// Students and listings hold a major's NAME, not its id, and names are compared letter by letter to find matches. So
// a rename and a merge rewrite every student and every listing in the same transaction, and each major remembers the
// names it had: an app that has not reloaded, an open form or a kept answer may still send one. Every start of the
// server moves whoever was saved under such a former name to the present one: the build before majors became data
// saves any text, so going back to it for a while leaves some behind.
//
// A major is retired, not deleted: whoever has it keeps it, and it stops being offered. The one row that ever goes is
// the major merged into another, once nobody has its name any more.
//
// LOCKS. Every write that saves a major takes [holdList] before any row, and every change of the list takes the same
// lock alone first. So a rename waits for the saves already running and then finds their names, and a save that
// starts during a rename waits and then settles against the new list. Neither takes this lock while holding a row,
// so those two never wait on each other. That covers writes that save a major, and no others: a buyer rating a seller
// takes no majors lock, and locks the listing and then the seller. So the rewrite goes the same way round, every
// listing before any student. The other order would let the two wait on each other, and PostgreSQL would end one.
import 'package:serverpod/serverpod.dart';

import '../admin/admin_audit_log.dart';
import '../generated/protocol.dart';
import '../shared/rule_failure.dart';
import '../shared/schema_extras.dart';
import 'major_seed.dart';

const _maxNameLength = 60;

/// How many rows a rename, a merge or a start rewrote.
typedef MajorRewrite = ({int students, int listings});

class MajorsService {
  const MajorsService();

  static const _audit = AdminAuditLog();

  /// The sentence a student gets for a major that is not on the list.
  static const notOnTheList =
      'That major is not on the list. Pick one from the list.';

  /// The sentence a listing gets for a name that is not on the list.
  static const pickFromTheList = 'Pick majors from the list.';

  /// Every major in order, retired ones included and marked: the app still needs their names for whoever has them.
  Future<List<MajorView>> views(Session session) async => [
    for (final row in await _all(session))
      MajorView(
        id: row.id!,
        name: row.name,
        retired: row.retiredAt != null,
        formerNames: row.formerNames,
      ),
  ];

  // -------------------------------------------------------------------------------------------------------
  // Settling a name
  // -------------------------------------------------------------------------------------------------------

  /// Keeps the list as it is until [tx] ends. Every write that settles a name calls this before it locks a row; many
  /// may hold it at once. Call [SchemaExtras.ensure] before the transaction, so the list is there to be held.
  Future<void> holdList(Session session, Transaction tx) =>
      session.db.unsafeExecute(
        'SELECT pg_advisory_xact_lock_shared(4117202614)',
        transaction: tx,
      );

  /// Holds the list alone until [tx] ends: what a change of it, and a start that puts names right, take before any
  /// row or table lock. It waits for every [holdList] and [holdListAlone] before it.
  Future<void> holdListAlone(Session session, Transaction tx) =>
      session.db.unsafeExecute(
        'SELECT pg_advisory_xact_lock(4117202614)',
        transaction: tx,
      );

  /// The name to save for a student who sent [major]; [saved] is the one they have.
  Future<String> settleForStudent(
    Session session,
    Transaction tx,
    String major, {
    required String? saved,
  }) async => (await _settle(
    session,
    tx,
    [major],
    saved: {?saved},
    field: 'major',
    refusal: notOnTheList,
  )).single;

  /// The names to save for a listing whose seller sent [majors]; [saved] are the ones it has. Null when there is none.
  Future<List<String>?> settleForListing(
    Session session,
    Transaction tx,
    List<String>? majors, {
    List<String>? saved,
  }) async {
    if (majors == null || majors.isEmpty) return null;
    return _settle(
      session,
      tx,
      majors,
      saved: {...?saved},
      field: 'majors',
      refusal: pickFromTheList,
    );
  }

  /// Every name of [names] as it is to be saved, each once, in the order sent. An open major's name stays; a name an
  /// open major had before becomes the name it has now; any other name is refused, unless it is one of [saved].
  Future<List<String>> _settle(
    Session session,
    Transaction tx,
    List<String> names, {
    required Set<String> saved,
    required String field,
    required String refusal,
  }) async {
    final open = [
      for (final row in await Major.db.find(session, transaction: tx))
        if (row.retiredAt == null) row,
    ];
    final current = {for (final row in open) row.name};
    final former = _presentNames(open);
    final settled = <String>{};
    for (final name in names) {
      final kept = current.contains(name)
          ? name
          : former[name] ?? (saved.contains(name) ? name : null);
      if (kept == null) throw RuleFailure.invalid(field, refusal);
      settled.add(kept);
    }
    return settled.toList();
  }

  // -------------------------------------------------------------------------------------------------------
  // The starting list
  // -------------------------------------------------------------------------------------------------------

  /// Writes the starting list, once, while the table is empty (the first start after majors became data). A table with
  /// any row is a developer's list and is left alone, so a major renamed or merged away does not come back at the
  /// next start. Call [holdListAlone] first.
  Future<void> seed(Session session, Transaction tx) async {
    if (await Major.db.count(session, transaction: tx) > 0) return;
    await Major.db.insert(session, [
      for (final (index, major) in majorSeed.indexed)
        Major(
          name: major.name,
          formerNames: major.formerNames,
          sortOrder: (index + 1) * 100,
        ),
    ], transaction: tx);
  }

  /// At every start: gives students and listings saved under a former name of an open major the name it has now, and
  /// answers how many it moved. A retired major's former names are left alone, as they are when a name is settled.
  /// It never writes to the list, and a second run finds nothing to move. Call [holdListAlone] first.
  Future<MajorRewrite> repairFormerNames(
    Session session,
    Transaction tx,
  ) async => _rewrite(
    session,
    tx,
    _presentNames([
      for (final row in await _inOrder(session, tx: tx))
        if (row.retiredAt == null) row,
    ]),
  );

  /// The line a start prints once it has committed, numbers only, or null when it moved nothing.
  static String? movedLine(MajorRewrite moved) =>
      moved.students == 0 && moved.listings == 0
      ? null
      : 'LCM majors: moved ${_counts(moved)} from a former name to the '
            'present one.';

  // -------------------------------------------------------------------------------------------------------
  // The Majors page
  // -------------------------------------------------------------------------------------------------------

  /// Every major in order, with how many students (closed accounts left out) and how many listings have each.
  Future<List<AdminMajorRow>> adminRows(Session session) async {
    final rows = await _all(session);
    final students = await _countsByName(
      session,
      'SELECT major, count(*) FROM student '
      'WHERE major IS NOT NULL AND deleted_at IS NULL GROUP BY major',
    );
    final listings = await _countsByName(
      session,
      'SELECT m.name, count(DISTINCT l.id) FROM listing l '
      "CROSS JOIN LATERAL json_array_elements_text(CASE WHEN json_typeof(l.majors) = 'array' "
      "THEN l.majors ELSE '[]'::json END) AS m(name) GROUP BY m.name",
    );
    return [
      for (final row in rows)
        AdminMajorRow(
          id: row.id!,
          name: row.name,
          sortOrder: row.sortOrder,
          retired: row.retiredAt != null,
          retiredAt: row.retiredAt,
          formerNames: row.formerNames,
          students: students[row.name] ?? 0,
          listings: listings[row.name] ?? 0,
        ),
    ];
  }

  /// Adds a major, last on the list.
  Future<void> add(
    Session session, {
    required Student actor,
    required String name,
  }) async {
    final cleanName = _cleanName(name);
    await _change(session, (tx, rows) async {
      _checkNameFree(rows, cleanName);
      await _forgetFormer(session, tx, rows, cleanName);
      final last = rows.isEmpty ? 0 : rows.last.sortOrder;
      final added = await Major.db.insertRow(
        session,
        Major(name: cleanName, formerNames: [], sortOrder: last + 100),
        transaction: tx,
      );
      await _record(
        session,
        tx,
        actor,
        'major.add',
        added.id,
        'Added the major "$cleanName".',
      );
    });
  }

  /// Renames a major. Its old name joins its former names, and the students and listings that have it follow.
  Future<void> rename(
    Session session, {
    required Student actor,
    required int id,
    required String name,
  }) async {
    final cleanName = _cleanName(name);
    await _change(session, (tx, rows) async {
      final row = _find(rows, id);
      if (row.name == cleanName) return;
      final others = [
        for (final other in rows)
          if (other.id != id) other,
      ];
      _checkNameFree(others, cleanName);
      await _forgetFormer(session, tx, others, cleanName);
      await Major.db.updateRow(
        session,
        row.copyWith(
          name: cleanName,
          formerNames: _joined([...row.formerNames, row.name], cleanName),
        ),
        columns: (t) => [t.name, t.formerNames],
        transaction: tx,
      );
      final rewritten = await _rewrite(session, tx, {row.name: cleanName});
      await _record(
        session,
        tx,
        actor,
        'major.update',
        id,
        'Renamed the major "${row.name}" to "$cleanName": '
            '${_inWords(rewritten)}.',
      );
    });
  }

  /// Puts the list in the order of [ids], which must name every major once, retired ones included.
  Future<void> reorder(
    Session session, {
    required Student actor,
    required List<int> ids,
  }) => _change(session, (tx, rows) async {
    final byId = {for (final row in rows) row.id!: row};
    if (ids.length != rows.length ||
        ids.toSet().length != ids.length ||
        !byId.keys.toSet().containsAll(ids)) {
      throw RuleFailure.invalid(
        'ids',
        'The list must name every major exactly once. '
            'Reload the page and try again.',
      );
    }
    for (final (index, id) in ids.indexed) {
      final place = (index + 1) * 100;
      if (byId[id]!.sortOrder == place) continue;
      await Major.db.updateRow(
        session,
        byId[id]!.copyWith(sortOrder: place),
        columns: (t) => [t.sortOrder],
        transaction: tx,
      );
    }
    await _record(
      session,
      tx,
      actor,
      'major.reorder',
      null,
      'Reordered ${ids.length} majors: '
          '${ids.map((id) => byId[id]!.name).join(', ')}.',
    );
  });

  /// Retires a major (nobody new may pick it, whoever has it keeps it) or offers it again.
  Future<void> setRetired(
    Session session, {
    required Student actor,
    required int id,
    required bool retired,
  }) => _change(session, (tx, rows) async {
    final row = _find(rows, id);
    if ((row.retiredAt != null) == retired) return;
    if (retired && _isLastOpen(rows, row)) {
      throw RuleFailure.forbidden(
        'This is the last open major. Add or reopen another before '
        'retiring it.',
      );
    }
    await Major.db.updateRow(
      session,
      row.copyWith(retiredAt: retired ? DateTime.now().toUtc() : null),
      columns: (t) => [t.retiredAt],
      transaction: tx,
    );
    await _record(
      session,
      tx,
      actor,
      retired ? 'major.retire' : 'major.reopen',
      id,
      '${retired ? 'Retired' : 'Offered again'} the major "${row.name}".',
    );
  });

  /// Moves every student and listing of [fromId] to [intoId], which takes over its name and its former names, and
  /// deletes the row of [fromId]: nothing points at it by id.
  Future<void> merge(
    Session session, {
    required Student actor,
    required int fromId,
    required int intoId,
  }) => _change(session, (tx, rows) async {
    final from = _find(rows, fromId);
    final into = _find(rows, intoId);
    if (from.id == into.id) {
      throw RuleFailure.invalid(
        'intoId',
        'A major cannot be merged into itself. Pick another one.',
      );
    }
    if (_isLastOpen(rows, from)) {
      throw RuleFailure.forbidden(
        'This is the last open major. Add or reopen another before '
        'merging it.',
      );
    }
    if (into.retiredAt != null) {
      throw RuleFailure.invalid(
        'intoId',
        '"${into.name}" is retired. Bring it back first, or pick another one.',
      );
    }
    await Major.db.deleteRow(session, from, transaction: tx);
    await Major.db.updateRow(
      session,
      into.copyWith(
        formerNames: _joined([
          ...into.formerNames,
          ...from.formerNames,
          from.name,
        ], into.name),
      ),
      columns: (t) => [t.formerNames],
      transaction: tx,
    );
    final rewritten = await _rewrite(session, tx, {from.name: into.name});
    await _record(
      session,
      tx,
      actor,
      'major.merge',
      intoId,
      'Merged the major "${from.name}" into "${into.name}": '
          '${_inWords(rewritten)}.',
    );
  });

  // -------------------------------------------------------------------------------------------------------

  Future<List<Major>> _all(Session session) async {
    await SchemaExtras.ensure(session);
    return _inOrder(session);
  }

  Future<List<Major>> _inOrder(Session session, {Transaction? tx}) =>
      Major.db.find(
        session,
        orderByList: (t) => [t.sortOrder.asc(), t.id.asc()],
        transaction: tx,
      );

  /// Runs one change of the list: alone, with every row as it stands once the changes and saves before it are done.
  Future<void> _change(
    Session session,
    Future<void> Function(Transaction tx, List<Major> rows) change,
  ) async {
    await SchemaExtras.ensure(session);
    await session.db.transaction((tx) async {
      await holdListAlone(session, tx);
      await change(tx, await _inOrder(session, tx: tx));
    });
  }

  /// Gives every student and every listing that has an old name the present one; [present] holds each old name with
  /// its present name. A listing that has both keeps one, at the place of the first; the others stay in their order.
  /// `updated_at` is left alone: the seller changed nothing. A listing under several old names counts once.
  Future<MajorRewrite> _rewrite(
    Session session,
    Transaction tx,
    Map<String, String> present,
  ) async {
    final old = QueryParameters.named({'old': present.keys.toList()});
    // Every row of every name is locked before the first is written: the listings, then the students (LOCKS, at the
    // top), each in id order, the order everyone who locks several of a kind uses.
    final locked = await session.db.unsafeQuery(
      "SELECT id FROM listing WHERE CASE WHEN json_typeof(majors) = 'array' THEN EXISTS ("
      ' SELECT 1 FROM json_array_elements_text(majors) AS m(name) WHERE m.name = ANY(@old::text[])'
      ') ELSE FALSE END ORDER BY id FOR UPDATE',
      parameters: old,
      transaction: tx,
    );
    await session.db.unsafeQuery(
      'SELECT id FROM student WHERE major = ANY(@old::text[]) ORDER BY id FOR NO KEY UPDATE',
      parameters: old,
      transaction: tx,
    );
    final ids = [for (final row in locked) row[0] as int];
    var students = 0;
    for (final MapEntry(key: from, value: to) in present.entries) {
      students += await session.db.unsafeExecute(
        'UPDATE student SET major = @to WHERE major = @from',
        parameters: QueryParameters.named({'from': from, 'to': to}),
        transaction: tx,
      );
      if (ids.isEmpty) continue;
      await session.db.unsafeExecute(
        'UPDATE listing SET majors = ('
        ' SELECT json_agg(renamed.name ORDER BY renamed.place) FROM ('
        '  SELECT CASE WHEN m.name = @from THEN @to ELSE m.name END AS name, min(m.place) AS place'
        '  FROM json_array_elements_text(majors) WITH ORDINALITY AS m(name, place) GROUP BY 1'
        ' ) AS renamed'
        ') WHERE id = ANY(@ids::bigint[])',
        parameters: QueryParameters.named({'from': from, 'to': to, 'ids': ids}),
        transaction: tx,
      );
    }
    return (students: students, listings: ids.length);
  }

  /// Every former name of [open], the open majors, with the name its major has now.
  Map<String, String> _presentNames(List<Major> open) => {
    for (final row in open)
      for (final name in row.formerNames) name: row.name,
  };

  Future<Map<String, int>> _countsByName(Session session, String sql) async => {
    for (final row in await session.db.unsafeQuery(sql))
      row[0] as String: (row[1] as num).toInt(),
  };

  Future<void> _record(
    Session session,
    Transaction tx,
    Student actor,
    String action,
    int? id,
    String detail,
  ) => _audit.record(
    session,
    tx: tx,
    actor: actor,
    action: action,
    targetKind: 'major',
    targetId: id,
    detail: detail,
  );

  String _inWords(MajorRewrite rewritten) => '${_counts(rewritten)} rewritten';

  static String _counts(MajorRewrite rewritten) {
    String count(int n, String what) => '$n $what${n == 1 ? '' : 's'}';
    return '${count(rewritten.students, 'student')} and '
        '${count(rewritten.listings, 'listing')}';
  }

  Major _find(List<Major> rows, int id) =>
      rows.where((row) => row.id == id).firstOrNull ??
      (throw RuleFailure.forbidden('No such major.'));

  bool _isLastOpen(List<Major> rows, Major row) =>
      row.retiredAt == null &&
      !rows.any((other) => other.id != row.id && other.retiredAt == null);

  /// Former names, each once, without [current]: the name in use is never its own former name.
  List<String> _joined(List<String> names, String current) => [
    for (final name in {...names})
      if (name != current) name,
  ];

  /// Takes [name] off the former names of [rows], capitals ignored: it is a major of its own from now on, and whoever
  /// sends it means that one.
  Future<void> _forgetFormer(
    Session session,
    Transaction tx,
    List<Major> rows,
    String name,
  ) async {
    final lower = name.toLowerCase();
    for (final row in rows) {
      final kept = [
        for (final former in row.formerNames)
          if (former.toLowerCase() != lower) former,
      ];
      if (kept.length == row.formerNames.length) continue;
      await Major.db.updateRow(
        session,
        row.copyWith(formerNames: kept),
        columns: (t) => [t.formerNames],
        transaction: tx,
      );
    }
  }

  /// A name as it is saved: ends trimmed, and every run of spaces, line breaks and characters no name has made one
  /// space.
  String _cleanName(String name) {
    final clean = name
        .replaceAll(
          RegExp(r'[\s\x00-\x1F\uD800-\uDFFF]+', unicode: true),
          ' ',
        )
        .trim();
    if (clean.length < 2 || clean.length > _maxNameLength) {
      throw RuleFailure.invalid(
        'name',
        'A major name is 2 to $_maxNameLength characters.',
      );
    }
    if (!clean.contains(RegExp(r'[\p{L}\p{N}]', unicode: true))) {
      throw RuleFailure.invalid(
        'name',
        'A major name needs a letter or a digit.',
      );
    }
    return clean;
  }

  void _checkNameFree(Iterable<Major> rows, String name) {
    final lower = name.toLowerCase();
    if (rows.any((row) => row.name.toLowerCase() == lower)) {
      throw RuleFailure.invalid('name', 'A major already has that name.');
    }
  }
}
