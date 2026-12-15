// The demo build's ratings of PEOPLE: the demo people start with their made-up ratings (as rows, so the rated
// student can read and report them), one voice per rater, an optional text, and staff's remove, restore and keep.
// (The server build leaves the made-up ones out: test_server/ratings_test.dart.)
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/features/auth/data/demo_person_ratings.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/ratings.dart';

import '../../support/test_container.dart';

void main() {
  test('this file is running as the demo build', () {
    expect(usesServer, isFalse);
  });

  test('a demo person starts with their made-up ratings, as rows a rater wrote once each', () async {
    final ProviderContainer c = await makeContainer();
    final List<Rating> all = c.read(ratingsStoreProvider);
    expect(starsFor(demoStudentId, all), seededRatings[demoStudentId]);
    expect(c.read(ratingSummaryProvider(demoStudentId))!.words, '4.7 from 3 students');
    for (final MapEntry<String, List<int>> person in seededRatings.entries) {
      expect(starsFor(person.key, all), person.value, reason: person.key);
      final List<Rating> about = all.where((Rating r) => r.ratedId == person.key).toList();
      // One voice: no rater twice, and nobody rates themselves.
      expect(about.map((Rating r) => r.raterId).toSet(), hasLength(about.length), reason: person.key);
      expect(about.any((Rating r) => r.raterId == person.key), isFalse, reason: person.key);
    }
    // The demo student's carry made-up words and the posts they were for.
    final List<Rating> mine = all.where((Rating r) => r.ratedId == demoStudentId).toList();
    expect(mine.where((Rating r) => r.body != null), hasLength(2));
    expect(mine.every((Rating r) => r.basedOnTitle != null), isTrue);
  });

  test('one voice: rating the same person again replaces the stars and the text, and keeps the first day', () async {
    final ProviderContainer c = await makeContainer();
    final RatingsStore store = c.read(ratingsStoreProvider.notifier);
    final DateTime first = DateTime(2026, 12, 1);
    store.add(Rating(raterId: 'x9', ratedId: 'p', stars: 2, bountyId: 'b1', at: first, body: 'Late.'));
    store.add(Rating(raterId: 'x9', ratedId: 'p', stars: 5, bountyId: 'b2', at: DateTime(2026, 12, 9)));
    final Rating only = c.read(ratingsStoreProvider).singleWhere((Rating r) => r.ratedId == 'p');
    expect(only.stars, 5);
    expect(only.body, isNull);
    expect(only.at, first);
    expect(only.updatedAt, DateTime(2026, 12, 9));
    expect(c.read(ratingSummaryProvider('p'))!.words, '5.0 from 1 student');
  });

  test('staff remove a rating: not counted, not given again; restore puts it back; keep clears a report', () async {
    final ProviderContainer c = await makeContainer();
    final RatingsStore store = c.read(ratingsStoreProvider.notifier);
    final Rating r = c.read(ratingsStoreProvider).firstWhere((Rating r) => r.ratedId == demoStudentId);
    expect(store.report(r.id, reporterId: 's7', at: testNow), isFalse, reason: 'only the rated student reports');
    expect(store.report(r.id, reporterId: demoStudentId, at: testNow), isTrue);
    expect(store.byId(r.id)!.reportedAt, testNow);
    store.keep(r.id);
    expect(store.byId(r.id)!.reportedAt, isNull);

    store.remove(r.id, reason: 'Not about the post.', by: 'lander.staff', at: testNow);
    expect(c.read(ratingSummaryProvider(demoStudentId))!.count, 2);
    expect(store.isRemoved(r.raterId, demoStudentId), isTrue);
    // Rating again is ignored while it stays removed.
    store.add(Rating(raterId: r.raterId, ratedId: demoStudentId, stars: 1, bountyId: 'b9', at: testNow));
    expect(c.read(ratingSummaryProvider(demoStudentId))!.count, 2);
    store.restore(r.id);
    expect(c.read(ratingSummaryProvider(demoStudentId))!.words, '4.7 from 3 students');
  });

  test('the words: stars with their word, the text tidied and counted in characters', () {
    expect(starsInWords(1), '1 star, Poor');
    expect(starsInWords(4), '4 stars, Very good');
    expect(tidyRatingText('  '), isNull);
    expect(tidyRatingText(' Good cut. '), 'Good cut.');
    expect(ratingTextLength('é' * 300), 300);
    expect(RatingSummary.fromTotals(23, 5)!.words, '4.6 from 5 students');
    expect(RatingSummary.fromTotals(0, 0), isNull);
    expect(RatingSummary.fromAverage(null, 3), isNull);
  });

  test('someone with no made-up rating starts with none', () {
    expect(starsFor('nobody-has-this-id', const <Rating>[]), isEmpty);
  });
}
