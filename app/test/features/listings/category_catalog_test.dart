// Unit tests for the category catalog (category_catalog.dart), its built-in copy of the server's list, and the demo
// build's category store (demo_category_store.dart): what the screens are offered, where a listing shows, and every
// change the demo dashboard can make, with the server's refusals.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/category_providers.dart';
import 'package:lcm/features/listings/data/demo_category_store.dart';
import 'package:lcm/features/listings/data/home_feed.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';

import '../../support/test_container.dart';

/// The built-in catalog with the categories [slugs] retired.
CategoryCatalog _retiring(Set<String> slugs) => CategoryCatalog(<CatalogCategory>[
      for (final CatalogCategory c in CategoryCatalog.builtIn.rows)
        if (slugs.contains(c.slug)) c.copyWith(retired: true) else c,
    ]);

void main() {
  group('the built-in copy and the server\'s seed', () {
    // The server's starting list, read from its source: every field of every row.
    final File seed = File('../lcm_server/lib/src/listings/category_seed.dart');
    final RegExp row = RegExp(
      r"CategorySeed\(\s*kind: CategoryKind\.(\w+),\s*parentSlug: (null|'[^']*'),\s*slug: '([^']*)',\s*"
      r"name: '([^']*)',\s*sortOrder: (\d+),\s*freeOnly: (true|false),\s*\)",
    );

    test('the app\'s built-in list is the server\'s seed, row for row', () {
      if (!seed.existsSync()) {
        markTestSkipped('lcm_server is not beside app/, so its category list cannot be read');
        return;
      }
      final List<CatalogCategory> fromSeed = <CatalogCategory>[
        for (final RegExpMatch m in row.allMatches(seed.readAsStringSync()))
          CatalogCategory(
            board: CategoryBoard.values.byName(m.group(1)!),
            parentSlug: m.group(2) == 'null' ? null : m.group(2)!.replaceAll("'", ''),
            slug: m.group(3)!,
            name: m.group(4)!,
            sortOrder: int.parse(m.group(5)!),
            freeOnly: m.group(6) == 'true',
          ),
      ];
      expect(fromSeed, isNotEmpty);
      expect(
        CategoryCatalog.builtIn.rows,
        fromSeed,
        reason: 'a category was added to, changed in or removed from the server\'s seed and not here '
            '(lib/features/listings/data/built_in_categories.dart)',
      );
    });

    test('the slugs the app\'s code names are in the list', () {
      for (final String slug in <String>[
        otherCategorySlug,
        otherServiceCategorySlug,
        textbooksCategorySlug,
        housingCategorySlug,
        'clothing-shoes-accessories',
        'home-furniture-kitchen',
        'electronics',
      ]) {
        expect(CategoryCatalog.builtIn.bySlug(slug), isNotNull, reason: slug);
      }
    });
  });

  group('what the screens are offered', () {
    test('the open top-level item categories, by the catalog\'s names and order', () {
      expect(<String>[for (final CatalogCategory c in CategoryCatalog.builtIn.offeredTopLevel) c.name], <String>[
        'Textbooks & course materials',
        'Electronics',
        'Clothing, shoes & accessories',
        'Home, furniture & kitchen',
        'Seforim & Judaica',
        'Housing',
        'Sports, hobbies & personal care',
        'Tickets & gift cards',
        'Food',
        'Vehicles',
        'Other',
      ]);
    });

    test('the "Type" choices are the open children of the category picked', () {
      expect(
        <String>[for (final CatalogCategory c in CategoryCatalog.builtIn.offeredChildrenOf(housingCategorySlug)) c.slug],
        <String>['apartments-rooms', 'roommates'],
      );
      expect(CategoryCatalog.builtIn.offeredChildrenOf(otherCategorySlug), isEmpty);
      final CategoryCatalog retired = _retiring(<String>{'roommates'});
      expect(<String>[for (final CatalogCategory c in retired.offeredChildrenOf(housingCategorySlug)) c.slug], <String>[
        'apartments-rooms',
      ]);
    });

    test('a retired category is never offered, nor are the children of a retired one', () {
      final CategoryCatalog retired = _retiring(<String>{housingCategorySlug});
      expect(retired.offeredTopLevel.map((CatalogCategory c) => c.slug), isNot(contains(housingCategorySlug)));
      expect(retired.offeredChildrenOf(housingCategorySlug), isEmpty);
      expect(retired.isClosed('apartments-rooms'), isTrue, reason: 'its parent was retired');
      expect(retired.isClosed('electronics'), isFalse);
      expect(retired.isClosed('no-such-category'), isTrue);
    });

    test('a later order, a new name and a new category show as soon as the catalog has them', () {
      final CategoryCatalog changed = CategoryCatalog(<CatalogCategory>[
        for (final CatalogCategory c in CategoryCatalog.builtIn.rows)
          if (c.slug == 'vehicles')
            c.copyWith(name: 'Cars & bikes', sortOrder: 1)
          else
            c,
        const CatalogCategory(
          slug: 'music',
          parentSlug: null,
          board: CategoryBoard.item,
          name: 'Music',
          sortOrder: 1050,
        ),
      ]);
      final List<String> names = <String>[for (final CatalogCategory c in changed.offeredTopLevel) c.name];
      expect(names.first, 'Cars & bikes');
      expect(names.sublist(names.length - 2), <String>['Music', 'Other']);
    });
  });

  group('where a listing shows', () {
    const CategoryCatalog catalog = CategoryCatalog.builtIn;

    test('under its top-level category, by that category\'s name', () {
      expect(catalog.shownUnder('apartments-rooms'), housingCategorySlug);
      expect(catalog.shownNameOf('apartments-rooms'), 'Housing');
      expect(catalog.shownUnder(housingCategorySlug), housingCategorySlug);
      expect(catalog.shownNameOf('appliances'), 'Home, furniture & kitchen');
    });

    test('a category the app does not know shows under Other', () {
      expect(catalog.shownUnder('added-after-this-build'), otherCategorySlug);
      expect(catalog.shownNameOf('added-after-this-build'), 'Other');
    });

    test('under a retired child: still under its parent. Under a retired top-level one: under Other', () {
      final CategoryCatalog childGone = _retiring(<String>{'roommates'});
      expect(childGone.shownUnder('roommates'), housingCategorySlug);
      expect(childGone.slugsShownUnder(housingCategorySlug), <String>['apartments-rooms', 'housing', 'roommates']);

      final CategoryCatalog topGone = _retiring(<String>{housingCategorySlug});
      expect(topGone.shownUnder('roommates'), otherCategorySlug);
      expect(topGone.shownNameOf(housingCategorySlug), 'Other');
      expect(topGone.slugsShownUnder(otherCategorySlug), <String>['apartments-rooms', 'housing', 'other', 'roommates']);
      // What it IS does not change: a room is still priced per month and still drawn as one.
      expect(topGone.familyOf('roommates'), housingCategorySlug);
    });
  });

  group('the demo category store', () {
    Future<(ProviderContainer, DemoCategoryStore)> store() async {
      final ProviderContainer c = await makeContainer(signedIn: true);
      return (c, c.read(demoCategoryStoreProvider.notifier));
    }

    test('starts as the built-in list, and the app\'s catalog is the store', () async {
      final (ProviderContainer c, _) = await store();
      expect(c.read(demoCategoryStoreProvider), CategoryCatalog.builtIn);
      expect(c.read(categoryCatalogProvider), CategoryCatalog.builtIn);
    });

    test('lists every row of a board in order, retired ones included, with how many listings use it', () async {
      final (ProviderContainer c, DemoCategoryStore s) = await store();
      s.setRetired('vehicles', true);
      final List<DemoCategoryRow> items = c.read(demoCategoryRowsProvider(CategoryBoard.item));
      expect(items.length, CategoryCatalog.builtIn.boardRows(CategoryBoard.item).length);
      expect(items.first.category.slug, textbooksCategorySlug);
      DemoCategoryRow rowOf(String slug) => items.firstWhere((DemoCategoryRow r) => r.category.slug == slug);
      expect(rowOf('vehicles').category.retired, isTrue);
      expect(rowOf('textbooks').uses, 12);
      expect(rowOf('housing').uses, 4);
      expect(rowOf('seforim').uses, 0);
      expect(rowOf(otherCategorySlug).protected, isTrue);
      expect(rowOf('electronics').protected, isFalse);
      // A listing posted from the phone counts too.
      final int before = rowOf('appliances').uses;
      final Listing posted = c.read(allListingsProvider).firstWhere((Listing l) => l.categorySlug == 'appliances');
      c.read(postedListingsProvider.notifier).add(
            Listing(
              id: 'new-1',
              title: posted.title,
              price: posted.price,
              categorySlug: 'appliances',
              condition: posted.condition,
              description: '',
              seller: posted.seller,
              pickupSpot: posted.pickupSpot,
              postedAt: testNow,
              photoCount: 0,
            ),
          );
      expect(
        c.read(demoCategoryRowsProvider(CategoryBoard.item)).firstWhere((DemoCategoryRow r) => r.category.slug == 'appliances').uses,
        before + 1,
      );
      // The other two boards are there for the dashboard; their uses are not counted in the demo.
      final List<DemoCategoryRow> services = c.read(demoCategoryRowsProvider(CategoryBoard.service));
      expect(services.map((DemoCategoryRow r) => r.category.slug), contains(otherServiceCategorySlug));
      expect(services.every((DemoCategoryRow r) => r.uses == 0), isTrue);
      expect(c.read(demoCategoryRowsProvider(CategoryBoard.request)).map((DemoCategoryRow r) => r.category.name), <String>[
        'Gigs & jobs',
        'Rides',
      ]);
    });

    test('add: a top-level category goes last, a child last among its siblings, each with a slug from its name', () async {
      final (ProviderContainer c, DemoCategoryStore s) = await store();
      expect(s.add(board: CategoryBoard.item, name: '  Music   gear '), const CategoryChange.done('music-gear'));
      final CatalogCategory music = c.read(categoryCatalogProvider).bySlug('music-gear')!;
      expect(music.name, 'Music gear');
      expect(music.sortOrder, 1102, reason: 'after Other, the last at its level');
      expect(c.read(categoryCatalogProvider).offeredTopLevel.last.slug, 'music-gear');

      expect(s.add(board: CategoryBoard.item, parentSlug: 'electronics', name: 'Drones'), const CategoryChange.done('drones'));
      expect(c.read(categoryCatalogProvider).bySlug('drones')!.sortOrder, 210);
      expect(c.read(categoryCatalogProvider).offeredChildrenOf('electronics').last.slug, 'drones');

      // A first child goes just after its parent.
      expect(s.add(board: CategoryBoard.item, parentSlug: 'music-gear', name: 'Guitars').done, isTrue);
      expect(c.read(categoryCatalogProvider).bySlug('guitars')!.sortOrder, 1103);

      // The same slug on another board gets a number.
      expect(s.add(board: CategoryBoard.service, name: 'Drones!'), const CategoryChange.done('drones-2'));
      expect(s.add(board: CategoryBoard.item, name: 'Free stuff', freeOnly: true).done, isTrue);
      expect(c.read(categoryCatalogProvider).bySlug('free-stuff')!.freeOnly, isTrue);
    });

    test('add refuses what the server refuses, in its words, and changes nothing', () async {
      final (ProviderContainer c, DemoCategoryStore s) = await store();
      expect(
        s.add(board: CategoryBoard.item, name: 'x'),
        const CategoryChange.refused('A category name is 2 to 60 characters.', field: 'name'),
      );
      expect(
        s.add(board: CategoryBoard.item, name: '!!'),
        const CategoryChange.refused('A category name needs a letter or a digit.', field: 'name'),
      );
      expect(
        s.add(board: CategoryBoard.item, name: 'electronics'),
        const CategoryChange.refused('A category at this level already has that name.', field: 'name'),
      );
      expect(
        s.add(board: CategoryBoard.item, parentSlug: 'phones', name: 'Cases'),
        const CategoryChange.refused('A category inside another one cannot hold categories of its own.', field: 'parentId'),
      );
      expect(
        s.add(board: CategoryBoard.service, parentSlug: 'electronics', name: 'Cases'),
        const CategoryChange.refused('Pick a category of this board.', field: 'parentId'),
      );
      expect(
        s.add(board: CategoryBoard.service, name: 'Cleaning', freeOnly: true),
        const CategoryChange.refused('Only a category of items can be for free items only.', field: 'freeOnly'),
      );
      s.setRetired('vehicles', true);
      expect(
        s.add(board: CategoryBoard.item, parentSlug: 'vehicles', name: 'Scooters'),
        const CategoryChange.refused('This category is no longer offered.', field: 'parentId'),
      );
      expect(c.read(categoryCatalogProvider).rows.length, CategoryCatalog.builtIn.rows.length);
    });

    test('rename and free-only change the category, never its slug; Home and the filters follow at once', () async {
      final (ProviderContainer c, DemoCategoryStore s) = await store();
      expect(s.rename(housingCategorySlug, 'Rooms & rentals'), const CategoryChange.done(housingCategorySlug));
      expect(c.read(categoryCatalogProvider).nameOf(housingCategorySlug), 'Rooms & rentals');
      expect(
        c.read(homeRowsProvider).firstWhere((HomeRow r) => r.id == housingCategorySlug).title,
        'Rooms & rentals',
      );
      // Search finds a listing by its category's new name.
      c.read(listingSearchQueryProvider.notifier).set('rentals');
      expect(c.read(visibleListingsProvider).map((Listing l) => l.id), containsAll(<String>['h1', 'h2', 'h3', 'h4']));

      expect(s.setFreeOnly('meals', false), const CategoryChange.done('meals'));
      expect(c.read(categoryCatalogProvider).bySlug('meals')!.freeOnly, isFalse);
      expect(
        s.setFreeOnly('tutoring-lessons', true),
        const CategoryChange.refused('Only a category of items can be for free items only.', field: 'freeOnly'),
      );
      expect(
        s.rename('phones', 'Tablets'),
        const CategoryChange.refused('A category at this level already has that name.', field: 'name'),
      );
      expect(s.rename('no-such-category', 'Anything'), const CategoryChange.refused('No such category.'));
    });

    test('reorder puts one level in a new order, swapping the places it held', () async {
      final (ProviderContainer c, DemoCategoryStore s) = await store();
      final List<String> housing = <String>['roommates', 'apartments-rooms'];
      expect(s.reorder(board: CategoryBoard.item, parentSlug: housingCategorySlug, orderedSlugs: housing).done, isTrue);
      expect(
        <String>[for (final CatalogCategory k in c.read(categoryCatalogProvider).offeredChildrenOf(housingCategorySlug)) k.slug],
        housing,
      );
      expect(c.read(categoryCatalogProvider).bySlug('roommates')!.sortOrder, 601);

      final List<String> tops = <String>[
        for (final CatalogCategory k in CategoryCatalog.builtIn.siblings(CategoryBoard.item, null)) k.slug,
      ];
      final List<String> reversed = tops.reversed.toList();
      expect(s.reorder(board: CategoryBoard.item, orderedSlugs: reversed).done, isTrue);
      expect(<String>[for (final CatalogCategory k in c.read(categoryCatalogProvider).offeredTopLevel) k.slug], reversed);
      // Home's category rows follow the new order (Other first now, Textbooks last but still its own row).
      final List<String> rowIds = <String>[
        for (final HomeRow r in c.read(homeRowsProvider))
          if (r.kind == HomeRowKind.category) r.id,
      ];
      expect(rowIds.first, otherCategorySlug);

      const CategoryChange wrongList = CategoryChange.refused(
        'The list must name every category at this level exactly once. Reload the page and try again.',
        field: 'orderedIds',
      );
      expect(s.reorder(board: CategoryBoard.item, orderedSlugs: tops.sublist(1)), wrongList);
      expect(s.reorder(board: CategoryBoard.item, orderedSlugs: <String>[...tops.sublist(1), tops[1]]), wrongList);
    });

    test('retire takes a category off the chips and pickers; reopening brings it back', () async {
      final (ProviderContainer c, DemoCategoryStore s) = await store();
      expect(s.setRetired(housingCategorySlug, true), const CategoryChange.done(housingCategorySlug));
      expect(c.read(categoryCatalogProvider).offeredTopLevel.map((CatalogCategory k) => k.slug), isNot(contains(housingCategorySlug)));
      // Its listings still show, under Other, and the Housing row is gone.
      final List<HomeRow> rows = c.read(homeRowsProvider);
      expect(rows.any((HomeRow r) => r.id == housingCategorySlug), isFalse);
      expect(rows.firstWhere((HomeRow r) => r.id == otherCategorySlug).listings.map((Listing l) => l.id), contains('h1'));
      c.read(listingFiltersProvider.notifier).toggleCategory(otherCategorySlug);
      expect(c.read(visibleListingsProvider).map((Listing l) => l.id), contains('h1'));

      expect(s.setRetired(housingCategorySlug, false), const CategoryChange.done(housingCategorySlug));
      expect(c.read(categoryCatalogProvider), CategoryCatalog.builtIn);
    });

    test('a retired child keeps its listings under its parent', () async {
      final (ProviderContainer c, DemoCategoryStore s) = await store();
      s.setRetired('appliances', true);
      final HomeRow home = c.read(homeRowsProvider).firstWhere((HomeRow r) => r.id == 'home-furniture-kitchen');
      expect(home.listings.map((Listing l) => l.id), containsAll(<String>['p1', 'p2', 'p3', 'p4', 'p5']));
      expect(c.read(categoryCatalogProvider).offeredChildrenOf('home-furniture-kitchen').map((CatalogCategory k) => k.slug),
          isNot(contains('appliances')));
    });

    test('retire refuses the catch-alls and a board\'s last open top-level category', () async {
      final (ProviderContainer c, DemoCategoryStore s) = await store();
      expect(
        s.setRetired(otherCategorySlug, true),
        const CategoryChange.refused('"Other" is where posts go when nothing else fits, so it cannot be retired.'),
      );
      expect(s.setRetired(otherServiceCategorySlug, true).done, isFalse);
      expect(s.setRetired('gigs-jobs', true).done, isTrue);
      expect(
        s.setRetired('rides', true),
        const CategoryChange.refused(
          'This is the last open category of its board. Add or reopen another before retiring it.',
        ),
      );
      expect(c.read(categoryCatalogProvider).bySlug('rides')!.retired, isFalse);
      // Retiring what is already retired changes nothing.
      expect(s.setRetired('gigs-jobs', true), const CategoryChange.done('gigs-jobs'));
    });

    test('reset puts the built-in list back', () async {
      final (ProviderContainer c, DemoCategoryStore s) = await store();
      s.rename('food', 'Snacks');
      s.reset();
      expect(c.read(categoryCatalogProvider), CategoryCatalog.builtIn);
    });
  });
}
