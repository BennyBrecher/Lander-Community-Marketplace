// The fifth condition, Worn (export F, spec 4.5): last on the listing form and in both filter layouts, whole on a small
// iPhone (375 wide) and in the laptop's columns, posted as Worn and said on the listing's page.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/filters_sheet.dart';

import '../../support/dashboard_driver.dart' show openAddress, testOnDesktop, useWindow;
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Every condition's chip with [prefix], in order.
List<Rect> _chips(WidgetTester tester, String prefix) => <Rect>[
      for (final ListingCondition c in ListingCondition.values) tester.getRect(_keyed('$prefix-${c.name}')),
    ];

/// The chips stand one after another inside [room], none over another, each as wide as its words need.
void _expectWhole(List<Rect> chips, Rect room) {
  for (int i = 0; i < chips.length; i++) {
    expect(chips[i].left, greaterThanOrEqualTo(room.left));
    expect(chips[i].right, lessThanOrEqualTo(room.right));
    if (i == 0) continue;
    expect(chips[i].overlaps(chips[i - 1]), isFalse);
    expect(chips[i].top >= chips[i - 1].bottom || chips[i].left >= chips[i - 1].right, isTrue, reason: 'in order');
  }
}

void main() {
  setUpAll(loadRealFontOnPhone);

  test('FA 4.5: Worn is the fifth condition and the last', () {
    expect(<String>[for (final ListingCondition c in ListingCondition.values) c.label],
        <String>['New', 'Like new', 'Good', 'Fair', 'Worn']);
  });

  for (final (String where, bool laptop, Size window) in const <(String, bool, Size)>[
    ('on a 375-wide phone', false, Size(375, 667)),
    ('in a laptop window', true, Size(1280, 800)),
  ]) {
    (laptop ? testOnDesktop : testOnPhone)('FA 4.5: the form offers Worn, posts it and the page says it, $where', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await useWindow(tester, window);
      await openAddress(tester, RoutePaths.postListing);
      Future<void> tap(String key) async {
        await Scrollable.ensureVisible(tester.element(_keyed(key)), alignment: 0.5);
        await tester.pumpAndSettle();
        await tester.tap(_keyed(key));
        await tester.pumpAndSettle();
      }

      await tester.enterText(
        find.descendant(of: _keyed('post-title'), matching: find.byType(EditableText)),
        'Old chair',
      );
      await tap('post-category-other');
      await tap('post-condition-worn');
      _expectWhole(_chips(tester, 'post-condition'), Offset.zero & window);
      await Scrollable.ensureVisible(tester.element(_keyed('post-price')), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(of: _keyed('post-price'), matching: find.byType(EditableText, skipOffstage: false)),
        '5',
      );
      await tester.pumpAndSettle();
      await tester.tap(_keyed('post-submit'));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(postedListingsProvider).single.condition, ListingCondition.worn);
      expect(find.text('Worn', skipOffstage: false), findsOneWidget, reason: 'in the facts');
      expect(tester.takeException(), isNull);
    });

    (laptop ? testOnDesktop : testOnPhone)('FA 4.5: the filters offer Worn, last and whole, $where', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await useWindow(tester, window);
      await tester.tap(_keyed('home-filters'));
      await tester.pumpAndSettle();
      if (!laptop) {
        await tester.scrollUntilVisible(
          find.byKey(const Key('filter-condition-worn')),
          150,
          scrollable: find.descendant(of: find.byType(FiltersSheet), matching: find.byType(Scrollable)).first,
        );
        await tester.pumpAndSettle();
      }
      final Finder column = _keyed('filters-column-what');
      _expectWhole(
        _chips(tester, 'filter-condition'),
        tester.getRect(laptop ? column : find.byType(FiltersSheet)),
      );
      await tester.tap(find.byKey(const Key('filter-condition-worn')));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(listingFiltersProvider).conditions, <ListingCondition>{ListingCondition.worn});
      expect(tester.takeException(), isNull);
    });
  }
}
