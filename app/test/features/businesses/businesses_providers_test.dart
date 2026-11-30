// Unit tests for the corkboard providers: the category filter and bookmarked businesses (kept inside this feature;
// "pinned" until slice 3 made the flyer's pin the SRS bookmark).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/test_container.dart';

void main() {
  test('with no category chosen, the corkboard shows every business, most-vouched first', () async {
    final ProviderContainer c = await makeContainer();
    final List<Business> shown = c.read(visibleBusinessesProvider);
    expect(shown.length, c.read(browsableBusinessesProvider).length);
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
    expect(c.read(visibleBusinessesProvider).length, c.read(browsableBusinessesProvider).length);
  });

  test('bookmarked businesses toggle, persist under their own key, and survive a restart', () async {
    final ProviderContainer c = await makeContainer(signedIn: true);
    final BookmarkedBusinessIds bookmarks = c.read(bookmarkedBusinessIdsProvider.notifier);
    bookmarks.toggle('b09');
    bookmarks.toggle('b13');
    bookmarks.toggle('b09');
    expect(c.read(bookmarkedBusinessIdsProvider), <String>{'b13'});
    expect(bookmarks.isBookmarked('b13'), isTrue);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(bookmarkedBusinessIdsKeyFor(demoStudentId)), <String>['b13']);

    final ProviderContainer restarted = await makeContainer(signedIn: true, stored: <String, Object>{
      bookmarkedBusinessIdsKeyFor(demoStudentId): <String>['b13'],
    });
    expect(restarted.read(bookmarkedBusinessIdsProvider), <String>{'b13'});
  });

  test('pins kept by an earlier build move to the signed-in student\'s bookmarks, so nothing kept is lost', () async {
    final ProviderContainer c = await makeContainer(signedIn: true, stored: <String, Object>{
      retiredPinnedBusinessIdsKey: <String>['b02', 'b17'],
    });
    expect(c.read(bookmarkedBusinessIdsProvider), <String>{'b02', 'b17'});
    await Future<void>.delayed(Duration.zero);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(bookmarkedBusinessIdsKeyFor(demoStudentId)), <String>['b02', 'b17']);
    expect(prefs.containsKey(retiredPinnedBusinessIdsKey), isFalse);
  });

  test('bookmarked businesses use a different storage key from the listings\' bookmarks', () {
    expect(bookmarkedBusinessIdsKeyFor(demoStudentId), startsWith('lcm.businesses.'));
  });
}
