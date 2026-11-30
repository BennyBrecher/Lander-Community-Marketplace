// Unit tests for the listings repository: its 45 demo Lander listings, and (since SRS slice 2) the three at the
// made-up Sample College.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/listings/data/demo_listings.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_categories.dart';
import 'package:lcm/features/listings/data/listings_repository.dart';

void main() {
  final DateTime launch = DateTime(2026, 9, 29, 12);
  final DemoListingsRepository repo = DemoListingsRepository(launchedAt: launch);
  final List<Listing> all = repo.all();

  test('holds 45 Lander listings and 3 at Sample College, each with a unique id', () {
    expect(all.where((Listing l) => l.tenantId == landerCollegeId).length, 45);
    expect(all.where((Listing l) => l.tenantId == sampleCollege.id).length, 3);
    expect(all.length, 48);
    expect(all.map((Listing l) => l.id).toSet().length, all.length);
  });

  test('every category in the one category list has at least one listing', () {
    for (final ListingCategory c in ListingCategory.values) {
      expect(all.where((Listing l) => l.category == c), isNotEmpty, reason: '${c.label} is empty');
    }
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
