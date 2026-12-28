// The filters' two price boxes take whole dollars, and a dot is answered at once (export F, spec 4.9): the box shows
// it, that side of the range counts as not set, and "Whole dollars only, no cents." stands under the boxes in red. It
// used to be dropped as it was typed, so "12.50" filtered from $1,250. On the phone's sheet and in the laptop's dialog.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/core/widgets/whole_dollars.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_filters.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/filters_sheet.dart';

import '../../support/dashboard_driver.dart' show laptopWindow, testOnDesktop, useWindow;
import '../../support/pump_app.dart';

/// On the screen or not: on a phone the sheet shows the boxes and the chips under them in turns.
Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

Finder _box(String which) => find.descendant(
      of: _keyed('filter-price-$which'),
      matching: find.byType(EditableText, skipOffstage: false),
      skipOffstage: false,
    );

String _in(WidgetTester tester, String which) => tester.widget<EditableText>(_box(which)).controller.text;

/// The red sentence under the two boxes, or null.
String? _red(WidgetTester tester) =>
    _keyed('filter-price-error').evaluate().isEmpty
        ? null
        : tester.widget<ErrorLine>(_keyed('filter-price-error')).message;

ListingFilters _filters(WidgetTester tester) => containerOf(tester).read(listingFiltersProvider);

void _onBoth(String description, Future<void> Function(WidgetTester tester) body) {
  for (final bool laptop in <bool>[false, true]) {
    (laptop ? testOnDesktop : testOnPhone)('$description, ${laptop ? 'in a laptop window' : 'on the phone'}', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      if (laptop) await useWindow(tester, laptopWindow);
      await tester.tap(_keyed('home-filters'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('filter-price-any')),
        150,
        scrollable: find.descendant(of: find.byType(FiltersSheet), matching: find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      await body(tester);
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> _type(WidgetTester tester, String which, String words) async {
  await tester.enterText(_box(which), words);
  await tester.pumpAndSettle();
}

/// True when the header's Reset can be pressed: the sheet's word, or the dialog's button.
bool _resetIsLive(WidgetTester tester) => tester
    .widget<Semantics>(find.descendant(of: _keyed('filters-reset'), matching: find.byType(Semantics)).first)
    .properties
    .enabled!;

/// Brings the chip or button with [key] into view and presses it.
Future<void> _press(WidgetTester tester, String key) async {
  await tester.ensureVisible(_keyed(key));
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key));
  await tester.pumpAndSettle();
}

void main() {
  _onBoth('FA 4.9: a dot in a price box is shown and said at once, and its side of the range is not set', (
    WidgetTester tester,
  ) async {
    await _type(tester, 'min', '12.50');
    expect(_in(tester, 'min'), '12.50', reason: 'the dot is not dropped unseen');
    expect(_red(tester), wholeDollarsWords);
    expect(_filters(tester), ListingFilters.none, reason: r'neither $12 nor $1,250 is taken for it');

    // The other box still counts, and the sentence stays while the dot does.
    await _type(tester, 'max', '40');
    expect((_filters(tester).minPrice, _filters(tester).maxPrice), (null, 40));
    expect(_red(tester), wholeDollarsWords);
    expect(_in(tester, 'min'), '12.50', reason: 'what was typed is not written over by the other box');

    // Whole dollars: the sentence goes, and both sides count.
    await _type(tester, 'min', '12');
    expect(_red(tester), isNull);
    expect((_filters(tester).minPrice, _filters(tester).maxPrice), (12, 40));

    // A dot in the second box, in the middle of a whole amount: that side goes, and it is said.
    await _type(tester, 'max', '40.');
    expect(_red(tester), wholeDollarsWords);
    expect((_filters(tester).minPrice, _filters(tester).maxPrice), (12, null));
    expect(_in(tester, 'max'), '40.');

    // A comma is left out as it is typed, as it always was.
    await _type(tester, 'max', '1,400');
    expect(_in(tester, 'max'), '1400');
    expect(_filters(tester).maxPrice, 1400);
    expect(_red(tester), isNull);
  });

  _onBoth('FA 4.9: a price chip and Reset write over an amount with a dot in it', (WidgetTester tester) async {
    await _type(tester, 'min', '12.50');
    await _press(tester, 'filter-price-50');
    expect((_in(tester, 'min'), _in(tester, 'max')), ('', '49'));
    expect(_red(tester), isNull);

    // Another filter ticked leaves what is typed alone; Reset takes it away with every filter.
    await _type(tester, 'min', '5.5');
    await _type(tester, 'max', '');
    containerOf(tester).read(listingFiltersProvider.notifier).toggleFormat(SaleFormat.free);
    await tester.pumpAndSettle();
    expect(_in(tester, 'min'), '5.5');
    await _press(tester, 'filters-reset');
    expect(_filters(tester), ListingFilters.none);
    expect(_in(tester, 'min'), '');
    expect(_red(tester), isNull);
  });

  _onBoth('Reset is live while a price box holds any text, refused or not, and empties both', (
    WidgetTester tester,
  ) async {
    expect(_resetIsLive(tester), isFalse, reason: 'nothing to reset');
    for (final (String min, String max) in <(String, String)>[('12.50', ''), ('', '7.5'), ('.', '9.'), ('12', '')]) {
      await _type(tester, 'min', min);
      await _type(tester, 'max', max);
      expect(_red(tester), min == '12' ? isNull : wholeDollarsWords);
      expect(_resetIsLive(tester), isTrue, reason: '"$min" to "$max"');
      await _press(tester, 'filters-reset');
      expect((_in(tester, 'min'), _in(tester, 'max')), ('', ''), reason: '"$min" to "$max"');
      expect(_red(tester), isNull);
      expect(_filters(tester), ListingFilters.none);
      expect(_resetIsLive(tester), isFalse);
    }

    // Emptied by hand it goes grey again too.
    await _type(tester, 'min', '12.50');
    await _type(tester, 'min', '');
    expect(_resetIsLive(tester), isFalse);
  });

  testOnPhone('Reset clears a refused amount from the far end of the sheet, where the boxes are out of sight', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await tester.tap(_keyed('home-filters'));
    await tester.pumpAndSettle();
    final Finder list = find.descendant(of: find.byType(FiltersSheet), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.byKey(const Key('filter-price-any')), 150, scrollable: list);
    await _type(tester, 'min', '12.50');
    await tester.drag(list, const Offset(0, -2000));
    await tester.pumpAndSettle();
    await tester.tap(_keyed('filters-reset'));
    await tester.pumpAndSettle();
    expect(_resetIsLive(tester), isFalse);
    expect(_in(tester, 'min'), '');
    expect(_red(tester), isNull);
    expect(tester.takeException(), isNull);
  });
}
