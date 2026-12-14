// How students rate each other (SRS 3.7, Settle A Bounty: the student whose Looking For post was answered "will ...
// rate the user", and "the user's ratings will display their new rating"). A rating is 1 to 5 stars, given once per
// settled post, to the student who helped. Ratings come ONLY from settled posts: nothing else in LCM makes one.
//
// Ratings belong to people, not to listings or services, so they live here with the accounts, and every part of the
// app that shows a person (a listing's seller, a service's owner, a chat, the Account page) reads them from here.
// This file imports no feature (AGENTS.md rule 7; data_boundary_test.dart checks).
//
// THERE IS NO BACKEND YET. The demo people start with a few made-up ratings ([seededRatings]; Settings → About says
// the ratings are demo data), and a rating given on this phone is kept in its memory until LCM closes, like posted
// listings. A rating is always shown in words too ("4.6 from 5 students"), never as stars alone.
//
// The made-up ratings belong to the demo build only. The server build never reads them ([starsFor]), so the
// compiler leaves the whole table out of the live site's files.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';

/// The fewest and most stars a rating can give.
const int lowestStars = 1;
const int highestStars = 5;

/// The word for each number of stars, so the choice is said in words as well as shown (SRS 4.1.1; spec 7).
const Map<int, String> starWords = <int, String>{
  1: 'Poor',
  2: 'Fair',
  3: 'Good',
  4: 'Very good',
  5: 'Excellent',
};

/// The made-up ratings the demo people start with, by account id, oldest first. Invented, like the people.
const Map<String, List<int>> seededRatings = <String, List<int>>{
  // Yoni Adler, the demo student.
  'me': <int>[5, 4, 5],
  // Noam Sternberg, the demo business owner (below the Service Hub's spotlight, which stays where it was).
  'demo-owner': <int>[5, 4, 5, 4, 5],
  // Some of the demo sellers.
  's1': <int>[5, 5, 4],
  's2': <int>[4, 5],
  's3': <int>[5],
  's5': <int>[3, 4],
  's9': <int>[5, 4, 4, 5],
  // Some of the demo service owners. The highest average is the Service Hub's spotlight (SRS 1.2).
  'owner-b01': <int>[5, 5, 4, 5, 5],
  'owner-b02': <int>[4, 5, 4],
  'owner-b05': <int>[5, 5, 5, 4],
  'owner-b09': <int>[5, 4, 4, 5, 4, 5],
  'owner-b10': <int>[5, 5, 5, 5, 4, 5],
  'owner-b13': <int>[4, 4, 5],
  'owner-b14': <int>[5, 4],
  'owner-b17': <int>[5, 5, 4],
  'owner-b20': <int>[5, 5, 5, 4, 5, 5, 5],
  'owner-s01': <int>[5, 4],
};

/// One rating: [raterId] gave [ratedId] [stars] when settling the Looking For post [bountyId].
@immutable
class Rating {
  const Rating({
    required this.raterId,
    required this.ratedId,
    required this.stars,
    required this.bountyId,
    required this.at,
  });

  final String raterId;
  final String ratedId;
  final int stars;
  final String bountyId;
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is Rating &&
      other.raterId == raterId &&
      other.ratedId == ratedId &&
      other.stars == stars &&
      other.bountyId == bountyId &&
      other.at == at;

  @override
  int get hashCode => Object.hash(raterId, ratedId, stars, bountyId, at);
}

/// What a person's ratings add up to: the average and how many there are.
@immutable
class RatingSummary {
  const RatingSummary({required this.average, required this.count});

  /// Worked out from a list of stars. Null when there are none.
  static RatingSummary? of(List<int> stars) {
    if (stars.isEmpty) return null;
    final int total = stars.fold(0, (int sum, int s) => sum + s);
    return RatingSummary(average: total / stars.length, count: stars.length);
  }

  final double average;
  final int count;

  /// The average to one decimal place: "4.6", "5.0".
  String get averageWords => average.toStringAsFixed(1);

  /// What the screen says: "4.6 from 5 students", "5.0 from 1 student".
  String get words => '$averageWords from $count ${count == 1 ? 'student' : 'students'}';

  /// What VoiceOver says: "Rated 4.6 out of 5 by 5 students".
  String get spoken => 'Rated $averageWords out of 5 by $count ${count == 1 ? 'student' : 'students'}';

  @override
  bool operator ==(Object other) => other is RatingSummary && other.average == average && other.count == count;

  @override
  int get hashCode => Object.hash(average, count);

  @override
  String toString() => 'RatingSummary($words)';
}

/// The ratings given on this phone since LCM opened. Only the Looking For writes add to it (settling a post).
class RatingsStore extends Notifier<List<Rating>> {
  @override
  List<Rating> build() => const <Rating>[];

  void add(Rating rating) => state = List<Rating>.unmodifiable(<Rating>[...state, rating]);
}

final NotifierProvider<RatingsStore, List<Rating>> ratingsStoreProvider =
    NotifierProvider<RatingsStore, List<Rating>>(RatingsStore.new);

/// Every rating [personId] has: in the demo build the made-up ones it starts with, then the ones given on this
/// phone. The server build has no made-up ones.
List<int> starsFor(String personId, List<Rating> given) => <int>[
      if (!usesServer) ...?seededRatings[personId],
      for (final Rating r in given)
        if (r.ratedId == personId) r.stars,
    ];

/// [personId]'s rating so far, or null when nobody has rated them. Every screen that shows a person watches this,
/// so a new rating shows everywhere at once.
final ratingSummaryProvider = Provider.family<RatingSummary?, String>(
  (Ref ref, String personId) => RatingSummary.of(starsFor(personId, ref.watch(ratingsStoreProvider))),
);
