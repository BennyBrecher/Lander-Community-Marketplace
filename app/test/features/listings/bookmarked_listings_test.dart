// Unit tests for the Saved tab's data: it turns saved ids into listings, and only listings.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/bookmarked_listings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/test_container.dart';

void main() {
  test('saved listings follow the saved ids, in saving order, skipping ids that no longer exist', () async {
    final ProviderContainer c = await makeContainer(signedIn: true, stored: <String, Object>{
      savedListingIdsKeyFor(demoStudentId): <String>['e1', 'gone', 't3'],
    });
    expect(c.read(savedListingsProvider).map((Listing l) => l.id), <String>['e1', 't3']);

    c.read(savedListingIdsProvider.notifier).toggle('e1');
    expect(c.read(savedListingsProvider).map((Listing l) => l.id), <String>['t3']);
  });

  test('an empty Saved tab is an empty list', () async {
    final ProviderContainer c = await makeContainer();
    expect(c.read(savedListingsProvider), isEmpty);
  });

  test('two builds of the Saved page from the same data are equal, and a different page is not', () async {
    final ProviderContainer c = await makeContainer(signedIn: true, stored: <String, Object>{
      savedListingIdsKeyFor(demoStudentId): <String>['e1', 't3'],
    });
    final SavedPage first = c.read(savedPageProvider);
    c.invalidate(savedPageProvider); // throw the page away so the next read builds a brand-new one
    final SavedPage second = c.read(savedPageProvider);

    expect(identical(first, second), isFalse, reason: 'the test must compare two separate builds');
    expect(second, first);
    expect(second.hashCode, first.hashCode);

    c.read(savedListingIdsProvider.notifier).toggle('t3');
    expect(c.read(savedPageProvider), isNot(first));
  });

  test('a clock tick that changes nothing on the page does not tell the Saved screen to redraw', () async {
    // A clock the test can move forward, instead of the frozen one makeContainer uses.
    DateTime now = testNow;
    SharedPreferences.setMockInitialValues(<String, Object>{
      sessionKey: demoStudentId,
      savedListingIdsKeyFor(demoStudentId): <String>['e1', 't3'], // e1 is an auction ending hours from now, t3 a plain listing
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final ProviderContainer c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        listingsLaunchTimeProvider.overrideWithValue(testNow),
        listingsClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(c.dispose);

    int redraws = 0;
    c.listen<SavedPage>(savedPageProvider, (SavedPage? _, SavedPage _) => redraws++);

    now = testNow.add(const Duration(minutes: 1));
    c.invalidate(listingsNowProvider); // what the once-a-minute timer does: read the clock again
    expect(c.read(listingsNowProvider), now, reason: 'the clock really moved');
    c.read(savedPageProvider); // the page is rebuilt for the new minute
    expect(redraws, 0);
  });
}
