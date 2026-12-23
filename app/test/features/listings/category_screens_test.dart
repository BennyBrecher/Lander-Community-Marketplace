// Widget tests for the screens that read the category catalog (demo build): the post form's category picker and its
// optional "Type" picker, editing a listing filed under a child category, and Home and a listing's page following a
// change made to the demo category store at once.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/inset_chip.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/demo_category_store.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/home_screen.dart';
import 'package:lcm/features/listings/presentation/listing_card.dart';

import '../../support/pump_app.dart';
import 'post_listing_test.dart' show openForm, scrollFormTo;

/// True when the chip [key] is shown as picked.
bool _picked(WidgetTester tester, String key) => tester.widget<InsetChip>(find.byKey(Key(key))).selected;

Future<void> _tapChip(WidgetTester tester, String key) async {
  await scrollFormTo(tester, find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// Opens the post form over Home for the demo student's listing [id].
Future<void> _openEdit(WidgetTester tester, String id) async {
  GoRouter.of(tester.element(find.byType(HomeScreen))).push(RoutePaths.editListing(id));
  await tester.pumpAndSettle();
}

void main() {
  group('the post form', () {
    testOnPhone('offers the open top-level categories, and a Type picker only for one that has kinds', (
      WidgetTester tester,
    ) async {
      await openForm(tester);
      for (final CatalogCategory c in CategoryCatalog.builtIn.offeredTopLevel) {
        await scrollFormTo(tester, find.byKey(Key('post-category-${c.slug}')));
        expect(find.descendant(of: find.byKey(Key('post-category-${c.slug}')), matching: find.text(c.name)), findsOneWidget);
      }
      expect(find.byKey(const Key('post-type-label')), findsNothing, reason: 'no category picked yet');

      await _tapChip(tester, 'post-category-$housingCategorySlug');
      expect(find.byKey(const Key('post-type-label')), findsOneWidget);
      expect(find.text('Type'), findsOneWidget);
      expect(find.byKey(const Key('post-type-apartments-rooms')), findsOneWidget);
      expect(find.byKey(const Key('post-type-roommates')), findsOneWidget);
      expect(find.byKey(const Key('post-type-phones')), findsNothing);

      // Other has no kinds of its own: no second picker.
      await _tapChip(tester, 'post-category-$otherCategorySlug');
      expect(find.byKey(const Key('post-type-label')), findsNothing);
    });

    testOnPhone('the listing is filed under the Type picked, or under the category when none is', (
      WidgetTester tester,
    ) async {
      await openForm(tester);
      await tester.enterText(find.byKey(const Key('post-title')), 'Room near campus');
      await _tapChip(tester, 'post-category-$housingCategorySlug');
      await _tapChip(tester, 'post-type-roommates');
      expect(_picked(tester, 'post-type-roommates'), isTrue);
      expect(_picked(tester, 'post-category-$housingCategorySlug'), isTrue, reason: 'the category stays picked');
      // Tapping the Type again takes it off; the category stays.
      await _tapChip(tester, 'post-type-roommates');
      expect(_picked(tester, 'post-type-roommates'), isFalse);
      expect(_picked(tester, 'post-category-$housingCategorySlug'), isTrue);
      await _tapChip(tester, 'post-type-apartments-rooms');

      await scrollFormTo(tester, find.byKey(const Key('post-price')));
      await tester.enterText(find.byKey(const Key('post-price')), '700');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('post-submit')));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(postedListingsProvider).single.categorySlug, 'apartments-rooms');
      // Its page names the top-level category, and a room is priced per month.
      expect(find.text('Housing'), findsOneWidget);
      expect(find.textContaining('/mo'), findsWidgets);
    });

    testOnPhone('editing a listing shows how it is filed in both pickers', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      // e8, the demo student's mouse, is filed under Electronics itself.
      await _openEdit(tester, 'e8');
      await scrollFormTo(tester, find.byKey(const Key('post-category-electronics')));
      expect(_picked(tester, 'post-category-electronics'), isTrue);
      expect(find.byKey(const Key('post-type-label')), findsOneWidget);
      expect(_picked(tester, 'post-type-computer-parts-keyboards-mice'), isFalse);

      await _tapChip(tester, 'post-type-computer-parts-keyboards-mice');
      await tester.tap(find.byKey(const Key('post-submit')));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(listingByIdProvider('e8'))!.categorySlug, 'computer-parts-keyboards-mice');

      await tester.tap(find.byKey(const Key('page-back')));
      await tester.pumpAndSettle();
      await _openEdit(tester, 'e8');
      await scrollFormTo(tester, find.byKey(const Key('post-type-computer-parts-keyboards-mice')));
      expect(_picked(tester, 'post-category-electronics'), isTrue);
      expect(_picked(tester, 'post-type-computer-parts-keyboards-mice'), isTrue);
    });

    testOnPhone('a category retired on the dashboard is no longer offered', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      final DemoCategoryStore store = containerOf(tester).read(demoCategoryStoreProvider.notifier);
      expect(store.setRetired('vehicles', true).done, isTrue);
      expect(store.setRetired('roommates', true).done, isTrue);
      await tester.tap(find.byKey(const Key('shell-account')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('account-post')));
      await tester.pumpAndSettle();
      await scrollFormTo(tester, find.byKey(const Key('post-category-other')));
      expect(find.byKey(const Key('post-category-vehicles')), findsNothing);
      await _tapChip(tester, 'post-category-$housingCategorySlug');
      expect(find.byKey(const Key('post-type-apartments-rooms')), findsOneWidget);
      expect(find.byKey(const Key('post-type-roommates')), findsNothing);
    });
  });

  testOnPhone('Home\'s browse list and a listing\'s page follow a rename at once', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await tester.tap(find.byKey(const Key('home-search-field')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('browse-electronics')), matching: find.text('Electronics')), findsOneWidget);

    containerOf(tester).read(demoCategoryStoreProvider.notifier).rename('electronics', 'Gadgets');
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('browse-electronics')), matching: find.text('Gadgets')), findsOneWidget);

    // Browsing it ticks the filter, whose chip carries the new name.
    await tester.tap(find.byKey(const Key('browse-electronics')));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(listingFiltersProvider).categories, <String>{'electronics'});
    expect(find.bySemanticsLabel('Remove Gadgets'), findsWidgets);

    GoRouter.of(tester.element(find.byType(HomeScreen))).push(RoutePaths.listing('e1'));
    await tester.pumpAndSettle();
    expect(find.text('Gadgets'), findsOneWidget);
  });
  testOnPhone("a card's small line is never cut in the middle of a letter: a category name too long for the card "
      'ends in "…", and a line that fits is left whole', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    // The small line of capitals on every card of Home: one line, in the kicker's style.
    final List<Text> lines = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byType(ListingCard, skipOffstage: false),
            matching: find.byWidgetPredicate(
              (Widget w) => w is Text && w.style == AppType.kicker && w.maxLines == 1,
              skipOffstage: false,
            ),
            skipOffstage: false,
          ),
        )
        .toList();
    expect(lines, isNotEmpty);
    // In a row of mixed categories a textbook's card names its category, the longest of them: too long for the card,
    // it ends after a whole word with "…" ("TEXTBOOKS & COURSE…"), never inside one ("TEXTBOOKS & COURSE MAT…").
    const String name = 'TEXTBOOKS & COURSE MATERIALS';
    final List<Text> long = <Text>[
      for (final Text line in lines)
        if (line.data!.startsWith('TEXTBOOKS') && line.data!.endsWith('…')) line,
    ];
    expect(long, isNotEmpty, reason: 'a textbook is among the recommended listings');
    for (final Text line in long) {
      final String kept = line.data!.substring(0, line.data!.length - 1);
      expect(name, startsWith(kept));
      expect(name.substring(kept.length), matches(RegExp('^[ ,]')), reason: '"${line.data}" ends after a whole word');
      expect(line.overflow, TextOverflow.ellipsis);
    }
    // A short one ("LIKE NEW" in a category's own row) fits whole and gets no ellipsis.
    expect(lines.where((Text line) => line.overflow == TextOverflow.clip), isNotEmpty);
  });
}
