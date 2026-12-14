// The SERVER build's ratings: the demo people's made-up ratings are not part of it. Nobody starts with a rating, and
// the only ratings are the ones given while LCM is open. Run with the command in README.md.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/ratings.dart';

void main() {
  test('this file is running as the server build', () {
    expect(usesServer, isTrue);
  });

  test('no made-up rating is read: every demo person starts with none', () {
    expect(seededRatings, isNotEmpty);
    for (final String id in seededRatings.keys) {
      expect(starsFor(id, const <Rating>[]), isEmpty, reason: id);
    }
    expect(starsFor(demoStudentId, const <Rating>[]), isEmpty);
  });

  test('a rating given while LCM is open still counts', () {
    final Rating given = Rating(
      raterId: '7',
      ratedId: '12',
      stars: 4,
      bountyId: '3',
      at: DateTime.utc(2026, 12, 13),
    );
    expect(starsFor('12', <Rating>[given]), <int>[4]);
    expect(starsFor('7', <Rating>[given]), isEmpty);
  });
}
