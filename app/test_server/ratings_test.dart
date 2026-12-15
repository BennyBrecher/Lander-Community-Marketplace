// The SERVER build's ratings of people: the demo people's made-up ratings are not part of it. Nobody starts with a
// rating, and a person's number is the one a server answer carries for them: the signed-in student's own from their
// profile, and nobody else's. Run with the command in README.md.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/features/auth/data/demo_person_ratings.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/ratings.dart';

void main() {
  test('this file is running as the server build', () {
    expect(usesServer, isTrue);
  });

  test('no made-up rating is read: the store starts empty and every demo person has none', () {
    final ProviderContainer c = ProviderContainer();
    addTearDown(c.dispose);
    expect(seededRatings, isNotEmpty);
    expect(c.read(ratingsStoreProvider), isEmpty);
    for (final String id in seededRatings.keys) {
      expect(c.read(ratingSummaryProvider(id)), isNull, reason: id);
    }
    expect(c.read(ratingSummaryProvider(demoStudentId)), isNull);
  });

  test("a person's rating is the one the server sent: the signed-in student's own, and nobody else's", () {
    final ProviderContainer c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(ownServerRatingProvider.notifier).heard('12', RatingSummary.fromTotals(23, 5));
    expect(c.read(ratingSummaryProvider('12'))!.words, '4.6 from 5 students');
    expect(c.read(ratingSummaryProvider('31')), isNull, reason: 'no answer carried a number for them');
  });

  test('starsFor still counts what it is given, removed ones left out', () {
    final Rating given = Rating(raterId: '7', ratedId: '12', stars: 4, bountyId: '3', at: DateTime.utc(2026, 12, 13));
    expect(starsFor('12', <Rating>[given]), <int>[4]);
    expect(starsFor('7', <Rating>[given]), isEmpty);
    expect(starsFor('12', <Rating>[given.copyWith(removedAt: () => DateTime.utc(2026, 12, 14))]), isEmpty);
  });
}
