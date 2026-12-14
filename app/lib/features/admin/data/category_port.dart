// The practice dashboard's way to the DEMO build's category list, as an interface the dashboard owns.
//
// Why it is needed: the demo build keeps its categories in a small store inside the listings world
// (features/listings/data/demo_category_store.dart), because Home's chips, the filters and the post form read them
// there. The dashboard is a FRAME and may not import that world (AGENTS.md rule 7). So the dashboard says here what
// it needs, and the router (core/router/app_router.dart), the one file allowed to reach both, hands the demo
// stand-in something that does it with the real store. Renaming an item category on the practice dashboard
// therefore renames it on the practice Home at once.
//
// A category is named by its slug here, which is also its id in the demo build (the server's ids are numbers).
import 'admin_models.dart';

/// What one change to the demo category list came to: done, or refused with the server's own sentence and, for a
/// refused entry, the name of the entry at fault ("name", "parentId", "freeOnly", "orderedIds").
class CategoryPortAnswer {
  const CategoryPortAnswer.done([this.slug]) : sentence = null, field = null;

  const CategoryPortAnswer.refused(String this.sentence, {this.field}) : slug = null;

  /// The category the change touched; for an added one, its new slug.
  final String? slug;
  final String? sentence;
  final String? field;

  bool get done => sentence == null;
}

abstract interface class DemoCategoryPort {
  /// Every category of [board], retired ones included, in order. [CategoryRow.id] is the category's slug.
  List<CategoryRow> rows(CategoryBoardKind board);

  /// The category [slug] of any board, or null when there is none.
  CategoryRow? bySlug(String slug);

  CategoryPortAnswer add({
    required CategoryBoardKind board,
    required String name,
    required bool freeOnly,
    String? parentSlug,
  });

  CategoryPortAnswer update(String slug, {required String name, required bool freeOnly});

  CategoryPortAnswer reorder({
    required CategoryBoardKind board,
    required List<String> orderedSlugs,
    String? parentSlug,
  });

  CategoryPortAnswer setRetired(String slug, {required bool retired});
}
