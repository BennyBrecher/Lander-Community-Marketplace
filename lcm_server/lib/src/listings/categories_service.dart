// The shared taxonomy as a developer edits it on the dashboard's Categories page, and the one rule every post
// obeys: nothing new is filed under a retired category.
//
// There is no delete. Listings, services and Looking For posts point at their category, so removing a row
// would orphan them; retiring it is the removal. A retired category keeps its name for the posts already in it,
// and stops being offered for new ones. Two levels at most: a top-level category and its children.
//
// The start-up seed (shared/schema_extras.dart) only ever ADDS a missing slug, so an edit made here survives
// every deploy.
import 'package:serverpod/serverpod.dart';

import '../admin/admin_audit_log.dart';
import '../generated/protocol.dart';
import '../shared/rule_failure.dart';
import '../shared/schema_extras.dart';

/// The catch-all "Other" category of each board. A post that fits nowhere goes here, so it cannot be retired.
/// The Looking For board has no catch-all in the team's list, so none of its categories is protected.
const protectedCategorySlugs = {'other', 'other-service'};

const _maxNameLength = 60;

class CategoriesService {
  const CategoriesService();

  static const _audit = AdminAuditLog();

  /// The sentence a post gets when its category is closed.
  static const notOffered = 'This category is no longer offered.';

  /// Refuses [category] for a NEW post (or a post moved into it) when it, or its parent, is retired. [field]
  /// is the form field the app marks. A caller inside a transaction hands it over as [tx].
  Future<void> checkOffered(
    Session session,
    Category category, {
    required String field,
    Transaction? tx,
  }) async {
    if (category.retiredAt != null) {
      throw RuleFailure.invalid(field, notOffered);
    }
    final parentId = category.parentId;
    if (parentId == null) return;
    final parent = await Category.db.findById(
      session,
      parentId,
      transaction: tx,
    );
    if (parent?.retiredAt != null) {
      throw RuleFailure.invalid(field, notOffered);
    }
  }

  /// True for each category that is closed to new posts: retired itself, or under a retired parent.
  static Set<int> closedIds(List<Category> rows) {
    final retired = {
      for (final row in rows)
        if (row.retiredAt != null) row.id!,
    };
    return {
      for (final row in rows)
        if (retired.contains(row.id) || retired.contains(row.parentId)) row.id!,
    };
  }

  // -------------------------------------------------------------------------------------------------------
  // The Categories page
  // -------------------------------------------------------------------------------------------------------

  /// Every category of [kind] (of every board when null) in home-page order, with how many posts use each.
  Future<List<AdminCategoryRow>> adminRows(
    Session session, {
    CategoryKind? kind,
  }) async {
    await SchemaExtras.ensure(session);
    final rows = await Category.db.find(
      session,
      where: kind == null ? null : (t) => t.kind.equals(kind),
      orderByList: (t) => [t.sortOrder.asc(), t.id.asc()],
    );
    final uses = <int, int>{};
    for (final row in await session.db.unsafeQuery(
      'SELECT category_id, count(*) FROM ('
      ' SELECT category_id FROM listing'
      ' UNION ALL SELECT category_id FROM service'
      ' UNION ALL SELECT category_id FROM looking_for_post'
      ') AS filed GROUP BY category_id',
    )) {
      uses[row[0] as int] = (row[1] as num).toInt();
    }
    return [
      for (final row in rows)
        AdminCategoryRow(
          id: row.id!,
          parentId: row.parentId,
          kind: row.kind,
          slug: row.slug,
          name: row.name,
          sortOrder: row.sortOrder,
          freeOnly: row.freeOnly,
          retired: row.retiredAt != null,
          retiredAt: row.retiredAt,
          uses: uses[row.id] ?? 0,
          protected: protectedCategorySlugs.contains(row.slug),
        ),
    ];
  }

  /// Adds a category, last among its siblings. [parentId] null makes a top-level category; otherwise the
  /// parent must be a top-level category of the same board. Returns the new row.
  Future<Category> add(
    Session session, {
    required Student actor,
    required CategoryKind kind,
    required int? parentId,
    required String name,
    required bool freeOnly,
  }) async {
    await SchemaExtras.ensure(session);
    final cleanName = _cleanName(name);
    _checkFreeOnly(kind, freeOnly);
    final base = _slugOf(cleanName);
    return session.db.transaction((tx) async {
      // One add at a time, so two developers cannot both take the same slug or the same last place.
      await _lock(session, tx);
      if (parentId != null) {
        final parent = await Category.db.findById(
          session,
          parentId,
          transaction: tx,
        );
        if (parent == null || parent.kind != kind) {
          throw RuleFailure.invalid(
            'parentId',
            'Pick a category of this board.',
          );
        }
        if (parent.parentId != null) {
          throw RuleFailure.invalid(
            'parentId',
            'A category inside another one cannot hold categories of its own.',
          );
        }
        if (parent.retiredAt != null) {
          throw RuleFailure.invalid('parentId', notOffered);
        }
      }
      final siblings = await _siblings(session, tx, kind, parentId);
      _checkNameFree(siblings, cleanName);

      final taken = {
        for (final row in await Category.db.find(
          session,
          where: (t) => t.slug.like('$base%'),
          transaction: tx,
        ))
          row.slug,
      };
      var slug = base;
      for (var n = 2; taken.contains(slug); n++) {
        slug = '$base-$n';
      }

      final last = siblings.isEmpty
          ? await _firstPlace(session, tx, kind, parentId)
          : siblings.map((s) => s.sortOrder).reduce((a, b) => a > b ? a : b) +
                1;
      final added = await Category.db.insertRow(
        session,
        Category(
          parentId: parentId,
          kind: kind,
          slug: slug,
          name: cleanName,
          sortOrder: last,
          freeOnly: freeOnly,
        ),
        transaction: tx,
      );
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'category.add',
        targetKind: 'category',
        targetId: added.id,
        detail:
            'Added the ${kind.name} category "$cleanName" ($slug)'
            '${freeOnly ? ', free items only' : ''}.',
      );
      return added;
    });
  }

  /// Renames a category or changes its free-only flag. The slug never changes.
  Future<Category> update(
    Session session, {
    required Student actor,
    required int id,
    required String name,
    required bool freeOnly,
  }) async {
    final cleanName = _cleanName(name);
    return session.db.transaction((tx) async {
      await _lock(session, tx);
      final row = await _find(session, tx, id);
      _checkFreeOnly(row.kind, freeOnly);
      if (row.name == cleanName && row.freeOnly == freeOnly) return row;
      final siblings = await _siblings(session, tx, row.kind, row.parentId);
      _checkNameFree(siblings.where((s) => s.id != id), cleanName);
      final updated = await Category.db.updateRow(
        session,
        row.copyWith(name: cleanName, freeOnly: freeOnly),
        columns: (t) => [t.name, t.freeOnly],
        transaction: tx,
      );
      final changes = [
        if (row.name != cleanName) 'renamed "${row.name}" to "$cleanName"',
        if (row.freeOnly != freeOnly)
          freeOnly ? 'made it free items only' : 'allowed priced items',
      ];
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'category.update',
        targetKind: 'category',
        targetId: id,
        detail: 'Category ${row.slug}: ${changes.join(' and ')}.',
      );
      return updated;
    });
  }

  /// Puts the children of [parentId] (the top level when null) of one board in the order of [orderedIds],
  /// which must name exactly the current siblings, retired ones included.
  Future<void> reorder(
    Session session, {
    required Student actor,
    required CategoryKind kind,
    required int? parentId,
    required List<int> orderedIds,
  }) => session.db.transaction((tx) async {
    await _lock(session, tx);
    final siblings = await _siblings(session, tx, kind, parentId);
    final current = {for (final s in siblings) s.id!};
    if (orderedIds.length != current.length ||
        !current.containsAll(orderedIds) ||
        orderedIds.toSet().length != orderedIds.length) {
      throw RuleFailure.invalid(
        'orderedIds',
        'The list must name every category at this level exactly once. '
            'Reload the page and try again.',
      );
    }
    if (siblings.isEmpty) return;
    // The siblings swap the numbers they already held (100, 200, 300 ...), so the level keeps its place among
    // the other levels; only who holds which number changes. A tie is pulled apart by one.
    final slots = siblings.map((s) => s.sortOrder).toList()..sort();
    for (var i = 1; i < slots.length; i++) {
      if (slots[i] <= slots[i - 1]) slots[i] = slots[i - 1] + 1;
    }
    final byId = {for (final s in siblings) s.id!: s};
    for (var i = 0; i < orderedIds.length; i++) {
      final row = byId[orderedIds[i]]!;
      if (row.sortOrder == slots[i]) continue;
      await Category.db.updateRow(
        session,
        row.copyWith(sortOrder: slots[i]),
        columns: (t) => [t.sortOrder],
        transaction: tx,
      );
    }
    await _audit.record(
      session,
      tx: tx,
      actor: actor,
      action: 'category.reorder',
      targetKind: 'category',
      targetId: parentId,
      detail:
          'Reordered ${orderedIds.length} ${kind.name} categories: '
          '${orderedIds.map((id) => byId[id]!.slug).join(', ')}.',
    );
  });

  /// Retires a category (nothing new may be filed under it or its children) or offers it again. The board's
  /// catch-all is never retired, and neither is a board's last open top-level category.
  Future<Category> setRetired(
    Session session, {
    required Student actor,
    required int id,
    required bool retired,
  }) => session.db.transaction((tx) async {
    await _lock(session, tx);
    final row = await _find(session, tx, id);
    if ((row.retiredAt != null) == retired) return row;
    if (retired) {
      if (protectedCategorySlugs.contains(row.slug)) {
        throw RuleFailure.forbidden(
          '"${row.name}" is where posts go when nothing else fits, so it '
          'cannot be retired.',
        );
      }
      if (row.parentId == null) {
        final openTop = await Category.db.count(
          session,
          where: (t) =>
              t.kind.equals(row.kind) &
              t.parentId.equals(null) &
              t.retiredAt.equals(null) &
              t.id.notEquals(id),
          transaction: tx,
        );
        if (openTop == 0) {
          throw RuleFailure.forbidden(
            'This is the last open category of its board. Add or reopen '
            'another before retiring it.',
          );
        }
      }
    }
    final updated = await Category.db.updateRow(
      session,
      row.copyWith(retiredAt: retired ? DateTime.now().toUtc() : null),
      columns: (t) => [t.retiredAt],
      transaction: tx,
    );
    await _audit.record(
      session,
      tx: tx,
      actor: actor,
      action: retired ? 'category.retire' : 'category.reopen',
      targetKind: 'category',
      targetId: id,
      detail:
          '${retired ? 'Retired' : 'Offered again'} the ${row.kind.name} '
          'category "${row.name}" (${row.slug}).',
    );
    return updated;
  });

  // -------------------------------------------------------------------------------------------------------

  /// Every Categories-page write takes this lock first, so they run one at a time. The number is LCM's own.
  Future<void> _lock(Session session, Transaction tx) =>
      session.db.unsafeExecute(
        'SELECT pg_advisory_xact_lock(4117202612)',
        transaction: tx,
      );

  Future<Category> _find(Session session, Transaction tx, int id) async {
    final row = await Category.db.findById(
      session,
      id,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    if (row == null) throw RuleFailure.forbidden('No such category.');
    return row;
  }

  Future<List<Category>> _siblings(
    Session session,
    Transaction tx,
    CategoryKind kind,
    int? parentId,
  ) => Category.db.find(
    session,
    where: (t) =>
        t.kind.equals(kind) &
        (parentId == null
            ? t.parentId.equals(null)
            : t.parentId.equals(parentId)),
    orderByList: (t) => [t.sortOrder.asc(), t.id.asc()],
    transaction: tx,
  );

  /// The place of the first child of a parent that has none yet: just after the parent. For a board with no
  /// categories at all, 1.
  Future<int> _firstPlace(
    Session session,
    Transaction tx,
    CategoryKind kind,
    int? parentId,
  ) async {
    if (parentId == null) return 1;
    final parent = await Category.db.findById(
      session,
      parentId,
      transaction: tx,
    );
    return (parent?.sortOrder ?? 0) + 1;
  }

  String _cleanName(String name) {
    final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.length < 2 || clean.length > _maxNameLength) {
      throw RuleFailure.invalid(
        'name',
        'A category name is 2 to $_maxNameLength characters.',
      );
    }
    if (_slugOf(clean).isEmpty) {
      throw RuleFailure.invalid(
        'name',
        'A category name needs a letter or a digit.',
      );
    }
    return clean;
  }

  void _checkNameFree(Iterable<Category> siblings, String name) {
    final lower = name.toLowerCase();
    if (siblings.any((s) => s.name.toLowerCase() == lower)) {
      throw RuleFailure.invalid(
        'name',
        'A category at this level already has that name.',
      );
    }
  }

  void _checkFreeOnly(CategoryKind kind, bool freeOnly) {
    if (freeOnly && kind != CategoryKind.item) {
      throw RuleFailure.invalid(
        'freeOnly',
        'Only a category of items can be for free items only.',
      );
    }
  }

  /// A name as a slug: lower case, every run of other characters one hyphen, at most 50 characters.
  /// "Textbooks & course materials" becomes "textbooks-course-materials", the way the seed's slugs read.
  static String _slugOf(String name) {
    var slug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (slug.length > 50) {
      slug = slug.substring(0, 50).replaceAll(RegExp(r'-+$'), '');
    }
    return slug;
  }
}
