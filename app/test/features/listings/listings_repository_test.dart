// Unit tests for the listings repository: its 45 demo Lander listings, and (since SRS slice 2) the three at the
// made-up Sample College.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/listings/data/demo_listings.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_repository.dart';

void main() {
  final DateTime launch = DateTime(2026, 9, 29, 12);
  final DemoListingsRepository repo = DemoListingsRepository(launchedAt: launch);
  final List<Listing> all = repo.all();

  test('holds 45 Lander listings up, the 2 taken-down ones of the practice sales, and 3 at Sample College, each with a '
      'unique id', () {
    expect(all.where((Listing l) => l.tenantId == landerCollegeId && l.isAvailable).length, 45);
    expect(all.where((Listing l) => l.tenantId == landerCollegeId && !l.isAvailable).length, 2);
    expect(all.where((Listing l) => l.tenantId == sampleCollege.id).length, 3);
    expect(all.length, 50);
    expect(all.map((Listing l) => l.id).toSet().length, all.length);
  });

  test('every listing is filed under an open item category of the built-in list', () {
    const CategoryCatalog catalog = CategoryCatalog.builtIn;
    for (final Listing l in all) {
      final CatalogCategory? filed = catalog.bySlug(l.categorySlug);
      expect(filed?.board, CategoryBoard.item, reason: l.id);
      expect(catalog.isClosed(l.categorySlug), isFalse, reason: l.id);
    }
    // The six places the demo listings were filed in before the server's list came in, each still used.
    expect(
      <String>{for (final Listing l in all) l.categorySlug},
      <String>{'textbooks', 'housing', 'clothing-shoes-accessories', 'appliances', 'electronics', 'other'},
    );
  });

  test('six or seven auctions, all ending within a few hours after launch', () {
    final List<Listing> auctions = all.where((Listing l) => l.auction != null).toList();
    expect(auctions.length, inInclusiveRange(6, 7));
    for (final Listing l in auctions) {
      final Duration left = l.auction!.endsAt.difference(launch);
      expect(left, greaterThan(Duration.zero), reason: '${l.id} ended before launch');
      expect(left, lessThanOrEqualTo(const Duration(hours: 8)), reason: '${l.id} ends too late');
    }
  });

  test('everything was posted before launch, and nothing has a negative price', () {
    for (final Listing l in all) {
      expect(l.postedAt.isBefore(launch), isTrue, reason: l.id);
      expect(l.price, greaterThanOrEqualTo(0), reason: l.id);
    }
  });

  test('no listing is a business or a request for a service (those belong to the corkboard)', () {
    const List<String> serviceWords = <String>['barber', 'haircut', 'tutor', 'alteration', 'repair service'];
    for (final Listing l in all) {
      final String text = '${l.title} ${l.description}'.toLowerCase();
      for (final String word in serviceWords) {
        expect(text.contains(word), isFalse, reason: '${l.id} mentions "$word"');
      }
    }
  });

  test('byId finds a listing, and returns null for an unknown id', () {
    expect(repo.byId('t1')?.title, contains('Data Structures'));
    expect(repo.byId('nope'), isNull);
  });

  test('the list cannot be changed from outside the repository', () {
    expect(() => all.removeLast(), throwsUnsupportedError);
  });

  test('two repositories built from the same launch time hold equal listings (value equality works)', () {
    final List<Listing> again = DemoListingsRepository(launchedAt: launch).all();
    expect(again, orderedEquals(all));
    expect(again.first.hashCode, all.first.hashCode);
    expect(identical(again.first, all.first), isFalse);
  });

  test('some listings belong to the signed-in demo student', () {
    expect(all.where((Listing l) => l.seller.id == currentStudentSellerId), isNotEmpty);
  });
}
