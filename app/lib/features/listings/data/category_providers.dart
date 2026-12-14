// Where the app's category catalog comes from: [categoryCatalogProvider], the one every screen watches.
//
// - SERVER build: [ServerCategories] fetches the server's list (listings.listCategories) when a student signs in,
//   again whenever the app comes back to the front, and whenever Home's listings are fetched again
//   (server_listings.dart: every half minute while LCM is open, after each post, edit or delete, and on Home's "Try
//   again"). A rename, a new order, a new category or a retired one made on the dashboard therefore shows after the
//   next of those, with no new app build. Until the first answer arrives, and whenever a fetch fails, the last good
//   list stays (at first the built-in copy), so no chip row or picker is ever empty.
// - DEMO build: the demo category store (demo_category_store.dart), which the demo dashboard can change while the
//   app runs. Every screen follows a change at once.
import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../auth/data/session.dart';
import 'category_catalog.dart';
import 'demo_category_store.dart';
import 'server_listings.dart';

/// THE catalog every screen reads: the server's list in the server build, the demo store in the demo build.
final Provider<CategoryCatalog> categoryCatalogProvider = Provider<CategoryCatalog>(
  (Ref ref) => usesServer ? ref.watch(serverCategoriesProvider) : ref.watch(demoCategoryStoreProvider),
);

/// The server build's copy of the server's category list.
class ServerCategories extends Notifier<CategoryCatalog> {
  /// The fetch on its way, so two reasons to fetch at the same moment (sign-in and Home's first fetch) make one call.
  Future<void>? _fetching;

  @override
  CategoryCatalog build() {
    // A different student (or nobody) starts again from the built-in copy.
    final String? student = ref.watch(signedInStudentIdProvider);
    _fetching = null;
    if (student == null) return CategoryCatalog.builtIn;
    // Back in front after being in the background: a developer may have changed the categories meanwhile.
    final AppLifecycleListener lifecycle = AppLifecycleListener(onResume: () => unawaited(refresh()));
    ref.onDispose(lifecycle.dispose);
    // Asking talks to the server, which a provider may not wait for while it is being built: so just after.
    unawaited(Future<void>.microtask(refresh));
    return CategoryCatalog.builtIn;
  }

  /// Fetches the list again. A failed fetch keeps the list the app has.
  Future<void> refresh() => _fetching ??= _fetch().whenComplete(() => _fetching = null);

  Future<void> _fetch() async {
    if (!ref.mounted || ref.read(signedInStudentIdProvider) == null) return;
    final List<CatalogCategory>? rows = await ref.read(listingsApiProvider).categories();
    if (!ref.mounted || rows == null) return;
    // An answer with no item category at all would empty every chip row: the list the app has is kept instead.
    if (!rows.any((CatalogCategory c) => c.board == CategoryBoard.item && c.isTopLevel && !c.retired)) return;
    state = CategoryCatalog(List<CatalogCategory>.unmodifiable(rows));
  }
}

final NotifierProvider<ServerCategories, CategoryCatalog> serverCategoriesProvider =
    NotifierProvider<ServerCategories, CategoryCatalog>(ServerCategories.new);
