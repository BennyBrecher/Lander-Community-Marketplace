// The practice copy's "Switch to <the other made-up student>" keeps every bookmark, those on a listing or a service the
// other student made on this phone included (until 2026-12-27 those were dropped as if left over from an earlier run).
// Leftovers of an earlier run are still dropped, whenever their student first signs in.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/listings/data/bookmarked_listings.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/test_container.dart';

/// Changes places, as the button does.
void switchTo(ProviderContainer c, String accountId) =>
    expect(c.read(sessionProvider.notifier).signInAs(accountId), isTrue);

/// The student signed in posts a listing. Returns its id.
String post(ProviderContainer c) {
  final Listing seeded = c.read(listingsRepositoryProvider).byId('e1')!;
  final PostedListings posted = c.read(postedListingsProvider.notifier);
  final Listing mine = Listing(
    id: posted.nextId(),
    title: 'Oak desk',
    price: 20,
    categorySlug: seeded.categorySlug,
    condition: seeded.condition,
    seller: c.read(currentStudentProvider),
    postedAt: testNow,
    photoCount: 0,
    pickupSpot: seeded.pickupSpot,
    description: 'Solid oak.',
    tenantId: seeded.tenantId,
  );
  posted.add(mine);
  return mine.id;
}

void main() {
  test('a bookmark on a listing the other student posted is there after switching away and back', () async {
    final ProviderContainer c = await makeContainer(signedIn: true);
    c.read(savedListingIdsProvider);
    switchTo(c, demoOwnerId);
    expect(c.read(savedListingIdsProvider), isEmpty);
    final String desk = post(c);

    switchTo(c, demoStudentId);
    c.read(savedListingIdsProvider.notifier)
      ..toggle('e1')
      ..toggle(desk);
    switchTo(c, demoOwnerId);
    expect(c.read(savedListingIdsProvider), isEmpty);
    switchTo(c, demoStudentId);
    expect(c.read(savedListingIdsProvider), <String>{'e1', desk});
    expect(c.read(savedListingsProvider).map((Listing l) => l.id), <String>['e1', desk]);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(savedListingIdsKeyFor(demoStudentId)), <String>['e1', desk]);
  });

  test('and so is one on a service the other student created', () async {
    final ProviderContainer c = await makeContainer(signedIn: true);
    c.read(bookmarkedBusinessIdsProvider);
    c.read(serviceStoreProvider.notifier).add(
          Business(
            id: 'svc-1',
            ownerId: demoOwnerId,
            tenantId: demoStudent.tenantId,
            name: 'Hems by Noam',
            category: BusinessCategory.tailoring,
            ownerName: 'Noam Sternberg',
            classYear: 2027,
            description: 'A service made up for a test.',
            priceNote: r'$10',
            hours: 'Sundays',
            area: 'Dorm lobby',
            vouchCount: 0,
          ),
        );
    c.read(bookmarkedBusinessIdsProvider.notifier)
      ..toggle('b01')
      ..toggle('svc-1');
    switchTo(c, demoOwnerId);
    expect(c.read(bookmarkedBusinessIdsProvider), isEmpty);
    switchTo(c, demoStudentId);
    expect(c.read(bookmarkedBusinessIdsProvider), <String>{'b01', 'svc-1'});
  });

  test('a bookmark left over from an earlier run is not taken for one on a new listing with the same id', () async {
    final ProviderContainer c = await makeContainer(signedIn: true, stored: <String, Object>{
      savedListingIdsKeyFor(demoOwnerId): <String>['t3', 'new-1'],
    });
    c.read(savedListingIdsProvider);
    expect(post(c), 'new-1');
    // The other student signs in for the first time since the app opened.
    switchTo(c, demoOwnerId);
    expect(c.read(savedListingIdsProvider), <String>{'t3'});
  });
}
