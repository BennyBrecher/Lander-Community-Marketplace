// The DEMO build's category list: the built-in copy of the server's list, kept in memory and changeable while the
// app runs, so the demo dashboard's Categories page can rename, reorder, add, retire and reopen categories and the
// app (Home's chips, the filters sheet, the post form, the cards) follows at once. Closing the app puts it back.
//
// It follows the server's own rules (lcm_server/lib/src/listings/categories_service.dart) closely enough to teach
// them, and refuses in the server's own sentences:
// - there is no delete: retiring is the removal, and a retired category keeps its name for the listings in it;
// - two levels at most: a child is added under a top-level category of the same board that is not retired;
// - a name is 2 to 60 characters with a letter or a digit, and no two categories at one level share a name;
// - the slug is made from the name when the category is added, and never changes;
// - only an item category can be "free items only";
// - a board's catch-all ("Other", "Other service") and a board's last open top-level category are never retired;
// - a reorder names every category of that level exactly once, retired ones included.
//
// HOW TO USE IT (the demo dashboard's Categories page):
//   ref.watch(demoCategoryRowsProvider(CategoryBoard.item))   every row of a board, with how many listings use it
//   ref.read(demoCategoryStoreProvider.notifier).add(...)     and update, rename, setFreeOnly, reorder, setRetired
// Each change answers with a [CategoryChange]: done (with the slug it touched) or refused (with the sentence to show
// and, for a refused entry, the name of the field at fault, in the server's words).
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'category_catalog.dart';
import 'listing.dart';
import 'listings_providers.dart';

/// The longest a category name may be (the server's limit).
const int categoryNameMaxLength = 60;

/// What one change to the store came to.
@immutable
class CategoryChange {
  /// The change was made (or there was nothing to change). [slug] is the category it touched (for
  /// [DemoCategoryStore.add], the new category's slug); a reorder names none.
  const CategoryChange.done([this.slug])
      : sentence = null,
        field = null;

  /// The change was refused and nothing changed. [sentence] says why, in the server's words. [field] names the entry
  /// at fault the way the server does ("name", "parentId", "freeOnly", "orderedIds"); null when the action itself is
  /// not allowed (the server's "forbidden").
  const CategoryChange.refused(String this.sentence, {this.field}) : slug = null;

  final String? slug;
  final String? sentence;
  final String? field;

  bool get done => sentence == null;

  @override
  bool operator ==(Object other) =>
      other is CategoryChange && other.slug == slug && other.sentence == sentence && other.field == field;

  @override
  int get hashCode => Object.hash(slug, sentence, field);

  @override
  String toString() => done ? 'CategoryChange.done($slug)' : 'CategoryChange.refused($sentence, field: $field)';
}

/// One row of the dashboard's Categories page: the category, how many listings are filed under it, and whether it is
/// a board's catch-all (which can never be retired).
@immutable
class DemoCategoryRow {
  const DemoCategoryRow({required this.category, required this.uses, required this.protected});

  final CatalogCategory category;

  /// How many demo listings are filed directly under this category (deleted ones too, as on the server). Always 0 on
  /// the service and request boards: the demo's services and Looking For posts keep their own categories.
  final int uses;

  final bool protected;

  @override
  bool operator ==(Object other) =>
      other is DemoCategoryRow && other.category == category && other.uses == uses && other.protected == protected;

  @override
  int get hashCode => Object.hash(category, uses, protected);
}

class DemoCategoryStore extends Notifier<CategoryCatalog> {
  @override
  CategoryCatalog build() => CategoryCatalog.builtIn;

  /// Adds a category last among its siblings: a top-level one of [board] when [parentSlug] is null, otherwise a child
  /// of that top-level category. The slug is made from [name]. Answers with the new category's slug.
  CategoryChange add({
    required CategoryBoard board,
    String? parentSlug,
    required String name,
    bool freeOnly = false,
  }) {
    final String? clean = _cleanName(name);
    if (clean == null) return _badName(name);
    if (freeOnly && board != CategoryBoard.item) return _freeOnlyItemsOnly;
    if (parentSlug != null) {
      final CatalogCategory? parent = state.bySlug(parentSlug);
      if (parent == null || parent.board != board) {
        return const CategoryChange.refused('Pick a category of this board.', field: 'parentId');
      }
      if (!parent.isTopLevel) {
        return const CategoryChange.refused(
          'A category inside another one cannot hold categories of its own.',
          field: 'parentId',
        );
      }
      if (parent.retired) return const CategoryChange.refused(_notOffered, field: 'parentId');
    }
    final List<CatalogCategory> siblings = state.siblings(board, parentSlug);
    if (_nameTaken(siblings, clean)) return _sameName;

    final String base = slugOf(clean);
    String slug = base;
    for (int n = 2; state.bySlug(slug) != null; n++) {
      slug = '$base-$n';
    }
    final int place = siblings.isEmpty
        ? (parentSlug == null ? 1 : state.bySlug(parentSlug)!.sortOrder + 1)
        : siblings.map((CatalogCategory s) => s.sortOrder).reduce((int a, int b) => a > b ? a : b) + 1;
    _set(<CatalogCategory>[
      ...state.rows,
      CatalogCategory(
        slug: slug,
        parentSlug: parentSlug,
        board: board,
        name: clean,
        sortOrder: place,
        freeOnly: freeOnly,
      ),
    ]);
    return CategoryChange.done(slug);
  }

  /// Renames the category [slug]. Its slug stays.
  CategoryChange rename(String slug, String name) {
    final CatalogCategory? row = state.bySlug(slug);
    if (row == null) return _noSuch;
    return _update(row, name: name, freeOnly: row.freeOnly);
  }

  /// Renames the category [slug] and sets "free items only" in one change, the way the server's own call does: when
  /// either half is refused, neither is made.
  CategoryChange update(String slug, {required String name, required bool freeOnly}) {
    final CatalogCategory? row = state.bySlug(slug);
    if (row == null) return _noSuch;
    return _update(row, name: name, freeOnly: freeOnly);
  }

  /// Makes the category [slug] for free items only, or allows priced items again. Item categories only.
  CategoryChange setFreeOnly(String slug, bool freeOnly) {
    final CatalogCategory? row = state.bySlug(slug);
    if (row == null) return _noSuch;
    return _update(row, name: row.name, freeOnly: freeOnly);
  }

  /// Puts the categories of one level of [board] (the top level when [parentSlug] is null, otherwise the children of
  /// [parentSlug]) in the order of [orderedSlugs], which must name every one of them exactly once, retired ones
  /// included. They swap the places they already held, so the level keeps its place among the others.
  CategoryChange reorder({required CategoryBoard board, String? parentSlug, required List<String> orderedSlugs}) {
    final List<CatalogCategory> siblings = state.siblings(board, parentSlug);
    final Set<String> current = <String>{for (final CatalogCategory s in siblings) s.slug};
    if (orderedSlugs.length != current.length ||
        !current.containsAll(orderedSlugs) ||
        orderedSlugs.toSet().length != orderedSlugs.length) {
      return const CategoryChange.refused(
        'The list must name every category at this level exactly once. Reload the page and try again.',
        field: 'orderedIds',
      );
    }
    final List<int> slots = <int>[for (final CatalogCategory s in siblings) s.sortOrder]..sort();
    // A tie is pulled apart by one, as on the server.
    for (int i = 1; i < slots.length; i++) {
      if (slots[i] <= slots[i - 1]) slots[i] = slots[i - 1] + 1;
    }
    final Map<String, int> place = <String, int>{
      for (int i = 0; i < orderedSlugs.length; i++) orderedSlugs[i]: slots[i],
    };
    _set(<CatalogCategory>[
      for (final CatalogCategory c in state.rows)
        if (place.containsKey(c.slug)) c.copyWith(sortOrder: place[c.slug]) else c,
    ]);
    return const CategoryChange.done();
  }

  /// Retires the category [slug] (nothing new is filed under it or its children; listings already in it stay and
  /// show under its top-level parent, or under Other), or offers it again when [retired] is false.
  CategoryChange setRetired(String slug, bool retired) {
    final CatalogCategory? row = state.bySlug(slug);
    if (row == null) return _noSuch;
    if (row.retired == retired) return CategoryChange.done(slug);
    if (retired) {
      if (protectedCategorySlugs.contains(slug)) {
        return CategoryChange.refused('"${row.name}" is where posts go when nothing else fits, so it cannot be retired.');
      }
      if (row.isTopLevel) {
        final bool anotherOpen = state
            .siblings(row.board, null)
            .any((CatalogCategory c) => c.slug != slug && !c.retired);
        if (!anotherOpen) {
          return const CategoryChange.refused(
            'This is the last open category of its board. Add or reopen another before retiring it.',
          );
        }
      }
    }
    _replace(row.copyWith(retired: retired));
    return CategoryChange.done(slug);
  }

  /// Puts every category back as the built-in list has it.
  void reset() => state = CategoryCatalog.builtIn;

  // ─── The rules ──────────────────────────────────────────────────────────────────────────────────────────────────

  static const String _notOffered = 'This category is no longer offered.';
  static const CategoryChange _noSuch = CategoryChange.refused('No such category.');
  static const CategoryChange _sameName =
      CategoryChange.refused('A category at this level already has that name.', field: 'name');
  static const CategoryChange _freeOnlyItemsOnly =
      CategoryChange.refused('Only a category of items can be for free items only.', field: 'freeOnly');

  CategoryChange _update(CatalogCategory row, {required String name, required bool freeOnly}) {
    final String? clean = _cleanName(name);
    if (clean == null) return _badName(name);
    if (freeOnly && row.board != CategoryBoard.item) return _freeOnlyItemsOnly;
    if (row.name == clean && row.freeOnly == freeOnly) return CategoryChange.done(row.slug);
    final List<CatalogCategory> others = <CatalogCategory>[
      for (final CatalogCategory s in state.siblings(row.board, row.parentSlug))
        if (s.slug != row.slug) s,
    ];
    if (_nameTaken(others, clean)) return _sameName;
    _replace(row.copyWith(name: clean, freeOnly: freeOnly));
    return CategoryChange.done(row.slug);
  }

  /// [name] with its outer spaces cut and every run of spaces made one, or null when that is not a usable name.
  static String? _cleanName(String name) {
    final String clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.length < 2 || clean.length > categoryNameMaxLength || slugOf(clean).isEmpty) return null;
    return clean;
  }

  static CategoryChange _badName(String name) {
    final String clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.length >= 2 && clean.length <= categoryNameMaxLength) {
      return const CategoryChange.refused('A category name needs a letter or a digit.', field: 'name');
    }
    return const CategoryChange.refused('A category name is 2 to $categoryNameMaxLength characters.', field: 'name');
  }

  static bool _nameTaken(List<CatalogCategory> siblings, String name) =>
      siblings.any((CatalogCategory s) => s.name.toLowerCase() == name.toLowerCase());

  /// A name as a slug, the server's way: lower case, every run of other characters one hyphen, at most 50
  /// characters. "Textbooks & course materials" becomes "textbooks-course-materials".
  static String slugOf(String name) {
    String slug = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    if (slug.length > 50) slug = slug.substring(0, 50).replaceAll(RegExp(r'-+$'), '');
    return slug;
  }

  void _replace(CatalogCategory changed) => _set(<CatalogCategory>[
        for (final CatalogCategory c in state.rows)
          if (c.slug == changed.slug) changed else c,
      ]);

  void _set(List<CatalogCategory> rows) => state = CategoryCatalog(List<CatalogCategory>.unmodifiable(rows));
}

final NotifierProvider<DemoCategoryStore, CategoryCatalog> demoCategoryStoreProvider =
    NotifierProvider<DemoCategoryStore, CategoryCatalog>(DemoCategoryStore.new);

/// Every category of a board as the demo dashboard's Categories page lists it: in order, retired ones included,
/// each with how many listings use it. Use it as `ref.watch(demoCategoryRowsProvider(CategoryBoard.item))`.
final demoCategoryRowsProvider = Provider.family<List<DemoCategoryRow>, CategoryBoard>((Ref ref, CategoryBoard board) {
  final CategoryCatalog catalog = ref.watch(demoCategoryStoreProvider);
  final Map<String, int> uses = <String, int>{};
  if (board == CategoryBoard.item) {
    for (final Listing l in ref.watch(allListingsProvider)) {
      uses[l.categorySlug] = (uses[l.categorySlug] ?? 0) + 1;
    }
  }
  return List<DemoCategoryRow>.unmodifiable(<DemoCategoryRow>[
    for (final CatalogCategory c in catalog.boardRows(board))
      DemoCategoryRow(category: c, uses: uses[c.slug] ?? 0, protected: protectedCategorySlugs.contains(c.slug)),
  ]);
});
