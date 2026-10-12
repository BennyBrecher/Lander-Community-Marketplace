// Unit tests for the corkboard providers: the category filter and pinned businesses (kept inside this feature).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/test_container.dart';

void main() {
  test('with no category chosen, the corkboard shows every business, most-vouched first', () async {
    final ProviderContainer c = await makeContainer();
    final List<Business> shown = c.read(visibleBusinessesProvider);
    expect(shown.length, c.read(allBusinessesProvider).length);
    for (int i = 1; i < shown.length; i++) {
      expect(shown[i - 1].vouchCount, greaterThanOrEqualTo(shown[i].vouchCount));
    }
  });

  test('choosing a category shows only it; choosing it again shows all', () async {
    final ProviderContainer c = await makeContainer();
    final BusinessCategoryFilter filter = c.read(businessCategoryFilterProvider.notifier);
    filter.select(BusinessCategory.bookBinding);
    expect(c.read(visibleBusinessesProvider).map((Business b) => b.category).toSet(), <BusinessCategory>{
      BusinessCategory.bookBinding,
    });
    filter.select(BusinessCategory.bookBinding);
    expect(c.read(businessCategoryFilterProvider), isNull);
    filter.select(BusinessCategory.food);
    filter.showAll();
    expect(c.read(visibleBusinessesProvider).length, c.read(allBusinessesProvider).length);
  });

  test('pinned businesses toggle, persist under their own key, and survive a restart', () async {
    final ProviderContainer c = await makeContainer();
    final PinnedBusinessIds pins = c.read(pinnedBusinessIdsProvider.notifier);
    pins.toggle('b09');
    pins.toggle('b13');
    pins.toggle('b09');
    expect(c.read(pinnedBusinessIdsProvider), <String>{'b13'});
    expect(pins.isPinned('b13'), isTrue);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(pinnedBusinessIdsKey), <String>['b13']);

    final ProviderContainer restarted = await makeContainer(stored: <String, Object>{
      pinnedBusinessIdsKey: <String>['b13'],
    });
    expect(restarted.read(pinnedBusinessIdsProvider), <String>{'b13'});
  });

  test('pinned businesses use a different storage key from saved listings', () {
    expect(pinnedBusinessIdsKey, startsWith('lcm.businesses.'));
  });
}
