// The developer dashboard's Categories page, in both layouts, against the demo build's own category list: the three
// boards, the tree, each action with what it says first, refusals against the right entry, and that a change
// reaches the app's own screens at once.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/core/widgets/inset_chip.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_parts.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/category_providers.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

/// The categories showing, top to bottom, by their fixed code names.
List<String> shown(WidgetTester tester) => rowIds(tester, 'dash-category:');

CategoryCatalog catalog(WidgetTester tester) => appContainer(tester).read(categoryCatalogProvider);

void main() {
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  group('on a phone', () {
    testOnPhone('the Items board lists its top-level categories; what is inside one shows when asked', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.categories);
      expect(find.byKey(const Key('dash-categories')), findsOneWidget);
      expect(tester.widget<InsetChip>(find.byKey(const Key('dash-categories-board-item'))).selected, isTrue);
      expect(find.byKey(const Key('dash-categories-not-live')), findsNothing, reason: 'the Items board is live');
      expect(shown(tester).first, 'textbooks-course-materials');
      expect(shown(tester), hasLength(11), reason: 'the top level only, until one is opened');
      expect(find.text('3 posts · 3 inside it'), findsOneWidget);

      await scrollAndTap(tester, 'dash-category-inside:textbooks-course-materials');
      expect(shown(tester).sublist(0, 4), <String>[
        'textbooks-course-materials',
        'textbooks',
        'calculators-study-supplies',
        'other-books',
      ]);
      // A category inside another cannot hold categories of its own, so it is not offered "Add under".
      expect(find.byKey(const Key('dash-category-add-under:textbooks')), findsNothing);
      expect(find.byKey(const Key('dash-category-add-under:textbooks-course-materials')), findsOneWidget);
    });

    testOnPhone('the Services and Looking For boards say honestly that students do not see them yet', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.categories);
      await scrollAndTap(tester, 'dash-categories-board-service');
      expect(
        textOf(tester, 'dash-categories-not-live'),
        'Students see this list once the Service Hub is connected to the server. The Items board is live now.',
      );
      expect(shown(tester).last, 'other-service');
      // The catch-all is marked, and is offered no way to retire it.
      await scrollTo(tester, find.byKey(const Key('dash-category:other-service')));
      expect(chipWords(tester, 'dash-category-protected:other-service'), 'Cannot be retired');
      expect(find.byKey(const Key('dash-category-retire:other-service')), findsNothing);

      await scrollAndTap(tester, 'dash-categories-board-request');
      expect(
        textOf(tester, 'dash-categories-not-live'),
        'Students see this list once the Looking For board is connected to the server. The Items board is live now.',
      );
      expect(shown(tester), <String>['gigs-jobs', 'rides']);
    });

    testOnPhone('renaming a category: the sheet says its code name stays, and the app reads the new name at once', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.categories);
      await scrollAndTap(tester, 'dash-category-edit:electronics');
      expect(textOf(tester, 'dash-category-form-title'), 'Edit "Electronics"');
      expect(
        textOf(tester, 'dash-category-form-words'),
        'Posts already in it show the new name at once. Its fixed code name (electronics) stays as it is.',
      );
      expect(typedIn(tester, 'dash-category-name'), 'Electronics');

      // A name another category at this level has is refused, under the name's box, and what was typed is kept.
      await typeIn(tester, 'dash-category-name', 'housing');
      await tapInSheet(tester, 'dash-category-submit');
      expect(find.widgetWithText(ErrorLine, 'A category at this level already has that name.'), findsOneWidget);
      expect(typedIn(tester, 'dash-category-name'), 'housing');
      expect(catalog(tester).nameOf('electronics'), 'Electronics', reason: 'a refusal changes nothing');

      await typeIn(tester, 'dash-category-name', 'Tech and gadgets');
      await tapInSheet(tester, 'dash-category-submit');
      expect(find.byKey(const Key('dash-category-form-title')), findsNothing, reason: 'the sheet closed');
      expect(find.text('Tech and gadgets'), findsOneWidget);
      expect(catalog(tester).nameOf('electronics'), 'Tech and gadgets');
      expect(catalog(tester).offeredTopLevel.map((CatalogCategory c) => c.name), contains('Tech and gadgets'));
    });

    testOnPhone('adding: a name too short is said before anything is sent; a free-only item category gets its mark', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.categories);
      await scrollAndTap(tester, 'dash-categories-add');
      expect(textOf(tester, 'dash-category-form-title'), 'Add a category to Items');
      expect(textOf(tester, 'dash-category-form-words'), contains('stays for good'));
      await typeIn(tester, 'dash-category-name', 'x');
      await tapInSheet(tester, 'dash-category-submit');
      expect(find.widgetWithText(ErrorLine, 'Use 2 to 60 characters for the name.'), findsOneWidget);

      await typeIn(tester, 'dash-category-name', 'Giveaways');
      await tapInSheet(tester, 'dash-category-free-yes');
      await tapInSheet(tester, 'dash-category-submit');
      expect(shown(tester).last, 'giveaways', reason: 'last in its list');
      await scrollTo(tester, find.byKey(const Key('dash-category:giveaways')));
      expect(chipWords(tester, 'dash-category-free:giveaways'), 'Free items only');
      expect(catalog(tester).bySlug('giveaways')!.freeOnly, isTrue);

      // On the Services board the choice is not offered at all: only items can be free only.
      await toastGone(tester);
      await openSection(tester, DashSection.categories);
      await scrollAndTap(tester, 'dash-categories-board-service');
      await scrollAndTap(tester, 'dash-categories-add');
      expect(textOf(tester, 'dash-category-form-title'), 'Add a category to Services');
      expect(find.byKey(const Key('dash-category-free-yes')), findsNothing);
    });

    testOnPhone('moving, retiring and bringing back: each shows at once, and retiring asks first', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.categories);
      expect(shown(tester).sublist(0, 2), <String>['textbooks-course-materials', 'electronics']);
      // The first of its level cannot go further up.
      await scrollTo(tester, find.byKey(const Key('dash-category-up:textbooks-course-materials')));
      expect(
        tester.widget<DashAction>(find.byKey(const Key('dash-category-up:textbooks-course-materials'))).onTap,
        isNull,
      );
      await scrollAndTap(tester, 'dash-category-down:textbooks-course-materials');
      expect(shown(tester).sublist(0, 2), <String>['electronics', 'textbooks-course-materials']);
      expect(catalog(tester).offeredTopLevel.first.slug, 'electronics');

      await scrollAndTap(tester, 'dash-category-retire:vehicles');
      expect(find.text('Retire "Vehicles"?'), findsOneWidget);
      expect(
        find.text('People posting are no longer offered it or the categories inside it. Posts already there keep it.'),
        findsOneWidget,
      );
      expect(
        find.text('There is no delete: a retired category stays in this list and can be brought back at any time.'),
        findsOneWidget,
      );
      await tapInSheet(tester, 'dash-retire-category-confirm');
      expect(chipWords(tester, 'dash-category-retired:vehicles'), 'Retired');
      expect(catalog(tester).isClosed('vehicles'), isTrue);
      expect(find.byKey(const Key('dash-category-add-under:vehicles')), findsNothing, reason: 'nothing new goes in');

      await toastGone(tester);
      await scrollAndTap(tester, 'dash-category-reopen:vehicles');
      expect(find.byKey(const Key('dash-category-retired:vehicles')), findsNothing);
      expect(catalog(tester).isClosed('vehicles'), isFalse);
    });

    testOnPhone('the last open top-level category of a board is not retired: the sheet says why and stays open', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.categories);
      await scrollAndTap(tester, 'dash-categories-board-request');
      await scrollAndTap(tester, 'dash-category-retire:rides');
      await tapInSheet(tester, 'dash-retire-category-confirm');
      await toastGone(tester);
      await scrollAndTap(tester, 'dash-category-retire:gigs-jobs');
      await tapInSheet(tester, 'dash-retire-category-confirm');
      expect(
        find.text('This is the last open category of its board. Add or reopen another before retiring\u00A0it.'),
        findsOneWidget,
      );
      expect(find.text('Retire "Gigs & jobs"?'), findsOneWidget);
    });
  });

  group('in a laptop window', () {
    testOnDesktop('Categories is its own page in the rail, under Marketplace: a tree table with a board switch', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.categories);
      expect(pageTitle(tester), 'Categories');
      expect(find.byType(DeskTable<CategoryRow>), findsOneWidget, reason: 'a table, not the phone\'s card');
      expect(find.byKey(const Key('dash-category-inside:electronics')), findsNothing, reason: 'nothing is folded away');
      // The whole tree: each top-level category followed by the ones inside it.
      expect(shown(tester), hasLength(44));
      expect(shown(tester).sublist(0, 5), <String>[
        'textbooks-course-materials',
        'textbooks',
        'calculators-study-supplies',
        'other-books',
        'electronics',
      ]);
      expect(find.text('11 categories, 33 inside them'), findsOneWidget);
      expect(find.text('textbooks-course-materials · 3 inside'), findsOneWidget);
      // One inside another sits further in than its parent.
      final double parent = tester.getTopLeft(find.text('Textbooks & course materials')).dx;
      expect(tester.getTopLeft(find.text('Calculators & study supplies')).dx, greaterThan(parent + 20));

      await click(tester, 'dash-categories-board-service');
      expect(find.text('10 categories'), findsOneWidget);
      expect(
        textOf(tester, 'dash-categories-not-live'),
        'Students see this list once the Service Hub is connected to the server. The Items board is live now.',
      );
      expect(find.byKey(const Key('dash-category-retire:other-service')), findsNothing);
      expect(chipWords(tester, 'dash-category-protected:other-service'), 'Cannot be retired');
    });

    testOnDesktop('the same actions as the phone, as buttons: edit in a dialog, add under, move, retire, bring back', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.categories);

      // Edit: a dialog, with the keyboard in its box and Enter sending it.
      await click(tester, 'dash-category-edit:food');
      expect(textOf(tester, 'dash-category-form-title'), 'Edit "Food"');
      await typeIn(tester, 'dash-category-name', 'Food and drink');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dash-category-form-title')), findsNothing);
      expect(find.text('Food and drink'), findsOneWidget);
      expect(catalog(tester).nameOf('food'), 'Food and drink');
      await toastGone(tester);

      // Add under a top-level category: the new one goes last inside it.
      await click(tester, 'dash-category-add-under:housing');
      expect(textOf(tester, 'dash-category-form-title'), 'Add a category under Housing');
      await typeIn(tester, 'dash-category-name', 'Sublets');
      await click(tester, 'dash-category-submit');
      final List<String> rows = shown(tester);
      expect(rows.sublist(rows.indexOf('housing'), rows.indexOf('housing') + 4), <String>[
        'housing',
        'apartments-rooms',
        'roommates',
        'sublets',
      ]);
      await toastGone(tester);

      // Move: the arrows are greyed out at the ends of a level.
      expect(tester.widget<DeskIconButton>(find.byKey(const Key('dash-category-up:apartments-rooms'))).onTap, isNull);
      expect(tester.widget<DeskIconButton>(find.byKey(const Key('dash-category-down:sublets'))).onTap, isNull);
      await click(tester, 'dash-category-up:sublets');
      expect(shown(tester).sublist(rows.indexOf('housing') + 1, rows.indexOf('housing') + 4), <String>[
        'apartments-rooms',
        'sublets',
        'roommates',
      ]);

      // Retire asks first, in a dialog; Bring back does not.
      await click(tester, 'dash-category-retire:sublets');
      expect(find.text('Retire "Sublets"?'), findsOneWidget);
      expect(find.text('People posting are no longer offered it. Posts already in it keep it.'), findsOneWidget);
      await click(tester, 'dash-retire-category-confirm');
      expect(chipWords(tester, 'dash-category-retired:sublets'), 'Retired');
      await toastGone(tester);
      await click(tester, 'dash-category-reopen:sublets');
      expect(find.byKey(const Key('dash-category-retired:sublets')), findsNothing);

      // Every change left its line in the activity log.
      await toastGone(tester);
      await go(tester, DeskSection.log);
      for (final String words in <String>[
        'Changed a category',
        'Added a category',
        'Reordered categories',
        'Retired a category',
        'Brought a category back',
      ]) {
        expect(find.text(words), findsOneWidget, reason: words);
      }
    });

    testOnDesktop('a refusal shows against the entry it is about, and the dialog keeps what was typed', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.categories);
      await click(tester, 'dash-categories-add');
      await typeIn(tester, 'dash-category-name', '!!!');
      await click(tester, 'dash-category-submit');
      expect(find.widgetWithText(ErrorLine, 'A category name needs a letter or a digit.'), findsOneWidget);
      expect(
        find.byKey(const Key('dash-category-problem')),
        findsNothing,
        reason: 'it is under the name, not above the button',
      );
      expect(typedIn(tester, 'dash-category-name'), '!!!');
    });

    testOnDesktop('the tree table fits a small laptop window too', (WidgetTester tester) async {
      await openDeveloperDesktop(tester, size: const Size(1024, 768));
      await go(tester, DeskSection.categories);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('dash-category-edit:electronics')), findsOneWidget);
    });
  });
}
