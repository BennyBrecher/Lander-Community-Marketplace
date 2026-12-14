// THE one catalog of categories. Home's chips, the filters sheet, the post form, the cards, a listing's page, Home's
// rows, the drawings and the search all read the item categories from here.
//
// The categories are DATA, not code: LCM's server keeps them in its `category` table, and a developer can rename,
// reorder, add or retire one on the dashboard's Categories page at any time. So the app holds a [CategoryCatalog]
// (a copy of that table) and asks it:
// - the server build fetches the table when a student signs in, and again when the app comes back to the front and
//   whenever Home refreshes (category_providers.dart). Until the first answer, or when the call fails, the built-in
//   copy (built_in_categories.dart, the server's own starting list) stands in, so no chip row is ever empty.
// - the demo build keeps the built-in copy in a small store that the demo dashboard can change while the app runs
//   (demo_category_store.dart).
//
// A category is named by its SLUG ("textbooks-course-materials"): made from its name when it was added, and never
// changed afterwards. A listing stores the slug it is filed under, so a rename never breaks anything; the name is
// looked up here each time it is shown.
//
// Two levels at most: a top-level category ("Electronics") and its children ("Phones"). What the student sees is
// always the TOP-LEVEL category: the chips and filters offer the top-level ones, and a listing filed under "Phones"
// shows as "Electronics" and counts there.
//
// RETIRED: a category retired on the dashboard (or whose parent was) is never offered again, in a chip or a picker.
// Listings already filed under it stay where they are and still show: under its top-level parent, or under "Other"
// when the top-level one itself was retired.
//
// Three boards share the table: items, services and Looking For requests. Only the ITEM board drives the app's own
// screens; the other two are held so the demo dashboard can show all three (services keep their own categories in
// lib/features/businesses, untouched).
import 'package:flutter/foundation.dart';

import 'built_in_categories.dart';

/// Which board a category belongs to: the server's `CategoryKind`.
enum CategoryBoard { item, service, request }

/// The item board's catch-all. A listing whose category the app does not know, or whose top-level category was
/// retired, shows here. The server never lets it be retired.
const String otherCategorySlug = 'other';

/// The service board's catch-all, which the server never lets be retired either.
const String otherServiceCategorySlug = 'other-service';

/// The catch-alls of the boards: the server refuses to retire these (lcm_server categories_service.dart).
const Set<String> protectedCategorySlugs = <String>{otherCategorySlug, otherServiceCategorySlug};

/// Textbooks: Home gives them their own shelf row, the post form asks for a course, and a textbook is drawn as a
/// book cover.
const String textbooksCategorySlug = 'textbooks-course-materials';

/// Housing: its price is per month (a room, not an object).
const String housingCategorySlug = 'housing';

/// The name shown when not even the catch-all is in the catalog (it always is; this only guards a broken answer).
const String _fallbackName = 'Other';

/// One category, as the server's `category` table holds it.
@immutable
class CatalogCategory {
  const CatalogCategory({
    required this.slug,
    required this.parentSlug,
    required this.board,
    required this.name,
    required this.sortOrder,
    this.freeOnly = false,
    this.retired = false,
  });

  /// The fixed name the code uses. It never changes.
  final String slug;

  /// The top-level category this one sits under, or null for a top-level one.
  final String? parentSlug;
  final CategoryBoard board;

  /// What people see. It can change at any time.
  final String name;

  /// Where it goes among the others: smaller first.
  final int sortOrder;

  /// True for a category of items that may only be given away free (the server checks it).
  final bool freeOnly;

  /// True when this category was retired. (From the server, also true when its parent was.)
  final bool retired;

  bool get isTopLevel => parentSlug == null;

  CatalogCategory copyWith({String? name, int? sortOrder, bool? freeOnly, bool? retired}) => CatalogCategory(
        slug: slug,
        parentSlug: parentSlug,
        board: board,
        name: name ?? this.name,
        sortOrder: sortOrder ?? this.sortOrder,
        freeOnly: freeOnly ?? this.freeOnly,
        retired: retired ?? this.retired,
      );

  @override
  bool operator ==(Object other) =>
      other is CatalogCategory &&
      other.slug == slug &&
      other.parentSlug == parentSlug &&
      other.board == board &&
      other.name == name &&
      other.sortOrder == sortOrder &&
      other.freeOnly == freeOnly &&
      other.retired == retired;

  @override
  int get hashCode => Object.hash(slug, parentSlug, board, name, sortOrder, freeOnly, retired);

  @override
  String toString() => 'CatalogCategory($slug${retired ? ', retired' : ''})';
}

/// Every category of every board, and the questions the screens ask of them. Value-equal: two catalogs with the
/// same rows are equal, so Riverpod only redraws when something really changed.
@immutable
class CategoryCatalog {
  const CategoryCatalog(this.rows);

  /// The built-in copy of the server's starting list (built_in_categories.dart).
  static const CategoryCatalog builtIn = CategoryCatalog(builtInCategories);

  /// Every row, of all three boards, in no particular order.
  final List<CatalogCategory> rows;

  // The lookups below are worked out once per catalog and hung on it (an Expando is a side table keyed by the
  // object; a catalog never changes, so what is remembered stays right).
  static final Expando<_Index> _indexes = Expando<_Index>('category catalog index');

  _Index get _index => _indexes[this] ??= _Index(rows);

  /// The category [slug], or null when the catalog has no such category.
  CatalogCategory? bySlug(String slug) => _index.bySlug[slug];

  /// Every category of [board] in the order the server lists them: by place, top-level and children mixed.
  List<CatalogCategory> boardRows(CategoryBoard board) => _index.ordered[board]!;

  /// The categories directly under [parentSlug] (the top level of [board] when null), retired ones included, in
  /// order.
  List<CatalogCategory> siblings(CategoryBoard board, String? parentSlug) => <CatalogCategory>[
        for (final CatalogCategory c in boardRows(board))
          if (c.parentSlug == parentSlug) c,
      ];

  /// True when nothing new may be filed under [slug]: it was retired, or its parent was. An unknown slug is closed.
  bool isClosed(String slug) {
    final CatalogCategory? c = bySlug(slug);
    if (c == null) return true;
    if (c.retired) return true;
    final String? parent = c.parentSlug;
    return parent != null && (bySlug(parent)?.retired ?? false);
  }

  /// The item categories the chips, the filters sheet and the post form offer: the top-level ones not retired, in
  /// order.
  List<CatalogCategory> get offeredTopLevel => <CatalogCategory>[
        for (final CatalogCategory c in boardRows(CategoryBoard.item))
          if (c.isTopLevel && !c.retired) c,
      ];

  /// The children of [topSlug] the post form's "Type" picker offers: the ones not retired, in order. Empty when
  /// [topSlug] itself is retired.
  List<CatalogCategory> offeredChildrenOf(String topSlug) {
    if (isClosed(topSlug)) return const <CatalogCategory>[];
    return <CatalogCategory>[
      for (final CatalogCategory c in boardRows(CategoryBoard.item))
        if (c.parentSlug == topSlug && !c.retired) c,
    ];
  }

  /// The top-level item category [slug] belongs to by its family, retired or not: itself when it is top-level, its
  /// parent when it is a child. An unknown slug belongs to Other. This decides what a listing IS (a textbook, a
  /// room, the picture it gets); [shownUnder] decides where it is SHOWN.
  String familyOf(String slug) {
    final CatalogCategory? c = bySlug(slug);
    if (c == null || c.board != CategoryBoard.item) return otherCategorySlug;
    final String top = c.parentSlug ?? c.slug;
    return bySlug(top) == null ? otherCategorySlug : top;
  }

  /// The top-level item category a listing filed under [slug] shows and counts under: its family's, or Other when
  /// that top-level category was retired.
  String shownUnder(String slug) {
    final String top = familyOf(slug);
    return (bySlug(top)?.retired ?? true) ? otherCategorySlug : top;
  }

  /// The name of the category [slug] (Other's for an unknown one).
  String nameOf(String slug) => bySlug(slug)?.name ?? bySlug(otherCategorySlug)?.name ?? _fallbackName;

  /// The name a listing filed under [slug] shows: its top-level category's ([shownUnder]).
  String shownNameOf(String slug) => nameOf(shownUnder(slug));

  /// Every item category whose listings show under the top-level [topSlug] ([shownUnder]), A to Z: what the
  /// server's search is asked for when that chip is chosen. For Other that includes the categories of a retired
  /// top-level one.
  List<String> slugsShownUnder(String topSlug) {
    final List<String> slugs = <String>[
      for (final CatalogCategory c in boardRows(CategoryBoard.item))
        if (shownUnder(c.slug) == topSlug) c.slug,
    ]..sort();
    return slugs;
  }

  @override
  bool operator ==(Object other) => other is CategoryCatalog && listEquals(other.rows, rows);

  @override
  int get hashCode => Object.hashAll(rows);
}

/// The lookups of one catalog, worked out once.
class _Index {
  _Index(List<CatalogCategory> rows)
      : bySlug = <String, CatalogCategory>{for (final CatalogCategory c in rows) c.slug: c},
        ordered = <CategoryBoard, List<CatalogCategory>>{
          for (final CategoryBoard board in CategoryBoard.values) board: _inOrder(rows, board),
        };

  final Map<String, CatalogCategory> bySlug;
  final Map<CategoryBoard, List<CatalogCategory>> ordered;

  /// The rows of [board] by place; two with the same place keep the order they came in (as the server's id order).
  static List<CatalogCategory> _inOrder(List<CatalogCategory> rows, CategoryBoard board) {
    final List<(int, CatalogCategory)> numbered = <(int, CatalogCategory)>[
      for (int i = 0; i < rows.length; i++)
        if (rows[i].board == board) (i, rows[i]),
    ];
    numbered.sort(((int, CatalogCategory) a, (int, CatalogCategory) b) {
      final int byPlace = a.$2.sortOrder.compareTo(b.$2.sortOrder);
      return byPlace != 0 ? byPlace : a.$1.compareTo(b.$1);
    });
    return List<CatalogCategory>.unmodifiable(<CatalogCategory>[for (final (int, CatalogCategory) n in numbered) n.$2]);
  }
}
