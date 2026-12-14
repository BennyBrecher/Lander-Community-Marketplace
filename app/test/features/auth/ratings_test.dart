// The demo build's ratings: the demo people start with their made-up ratings, and a rating given on this phone is
// added after them. (The server build leaves the made-up ones out: test_server/ratings_test.dart.)
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/ratings.dart';

void main() {
  test('this file is running as the demo build', () {
    expect(usesServer, isFalse);
  });

  test('a demo person starts with their made-up ratings', () {
    expect(starsFor(demoStudentId, const <Rating>[]), seededRatings[demoStudentId]);
    expect(RatingSummary.of(starsFor(demoStudentId, const <Rating>[]))!.words, '4.7 from 3 students');
  });

  test('a rating given on this phone comes after the made-up ones', () {
    final Rating given = Rating(
      raterId: 's1',
      ratedId: demoStudentId,
      stars: 2,
      bountyId: 'b1',
      at: DateTime.utc(2026, 12, 13),
    );
    expect(starsFor(demoStudentId, <Rating>[given]), <int>[...seededRatings[demoStudentId]!, 2]);
  });

  test('someone with no made-up rating starts with none', () {
    expect(starsFor('nobody-has-this-id', const <Rating>[]), isEmpty);
  });
}
