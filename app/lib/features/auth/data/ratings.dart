// How students rate each other (SRS 3.7, Settle A Bounty: the student whose Looking For post was answered "will ...
// rate the user", and "the user's ratings will display their new rating"). A rating is 1 to 5 stars, with an optional
// text of at most 300 characters, given to the student who helped when a Looking For post is settled.
//
// Ratings of PEOPLE live here with the accounts. A service's ratings are its own and live with the services
// (features/businesses/data/service_ratings.dart); the two never mix (rules approved 2026-12-14). Every part of the
// app that shows a person (a listing's seller, a service's owner, a chat, the Account page) reads their rating here.
// This file imports no feature (AGENTS.md rule 7; data_boundary_test.dart checks).
//
// The rules (approved 2026-12-14):
//   - ONE VOICE: a student holds one rating per person. Rating them again replaces the earlier stars and text.
//   - A person is rated by the one student whose request they answered (or whose auction they sold to), so they
//     know who it came from; the list of ratings about them shows no names. A rated student sees the ratings about
//     themselves, and may report one to staff.
//   - Staff may remove a rating (with a reason its writer is told), restore it, or keep a reported one. A student
//     whose rating was removed cannot rate that person again.
//   - Always shown in words too ("4.6 from 5 students"), never as stars alone.
//
// THE DEMO BUILD keeps every rating in this phone's memory ([RatingsStore]). The demo people start with their
// made-up ratings (demo_person_ratings.dart; Settings → About says the ratings are demo data), and a rating given
// on this phone joins them until LCM closes, like posted listings.
// THE SERVER BUILD keeps none: the made-up ones are never read (the compiler leaves them out of the live site's
// files), and a person's number is the one a server answer carries for them ([OwnServerRating] for the signed-in
// student; a listing's seller carries their own on the listing).
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_clock.dart';
import 'demo_person_ratings.dart';

/// The fewest and most stars a rating can give.
const int lowestStars = 1;
const int highestStars = 5;

/// The longest text a rating may carry, in characters (the server counts the same way).
const int ratingTextMax = 300;

/// The word for each number of stars, so the choice is said in words as well as shown (SRS 4.1.1; spec 7).
const Map<int, String> starWords = <int, String>{
  1: 'Poor',
  2: 'Fair',
  3: 'Good',
  4: 'Very good',
  5: 'Excellent',
};

/// "4 stars, Very good": a rating's stars said with their word.
String starsInWords(int stars) => '$stars ${stars == 1 ? 'star' : 'stars'}, ${starWords[stars] ?? ''}';

/// The question asked before a rating is reported to staff, wherever Report is (a service's page, the business
/// dashboard, the ratings about you), and what its buttons and the toast after it say.
const String reportRatingQuestion = 'Report this rating to college staff?';
const String reportRatingExplained = 'Staff will read it and decide whether it stays. A report cannot be undone.';
const String reportRatingConfirm = 'Report';
const String reportRatingKeep = 'Cancel';
const String reportRatingNotDone = 'Not reported';
const String ratingReportedWords = 'Reported. College staff will look at it.';

/// A rating's text as it is kept: its ends cut, or null when nothing is left.
String? tidyRatingText(String? typed) {
  final String text = (typed ?? '').trim();
  return text.isEmpty ? null : text;
}

/// How long [text] is, counted in characters the way the server counts them (not in UTF-16 units).
int ratingTextLength(String text) => text.trim().runes.length;

/// The entry names a refused rating files its sentence under (the server's own names), for a service's rating and a
/// seller's alike.
const String ratingStarsField = 'stars';
const String ratingBodyField = 'body';

/// The sentence under the stars when none is chosen, and under a text that is too long.
const String chooseStarsWords = 'Choose 1 to 5 stars.';
const String ratingTextTooLongWords = 'Keep the text to $ratingTextMax characters.';

/// What a rating of a person was given for.
enum RatingBasis {
  /// A Looking For post its rater settled with them.
  lookingFor,

  /// An auction they sold and the rater won (the server keeps these; the practice copy counts a win as a sale).
  auction,

  /// A chat about a service (the server names it for a service's ratings; never for a person's).
  serviceChat,

  /// A listing they sold, whose seller named the rater as its buyer.
  sale,
}

/// One rating of a person: [raterId] gave [ratedId] [stars] (and maybe [body]) when settling the Looking For post
/// [bountyId], or, when [basis] is [RatingBasis.sale], as the buyer of the listing [bountyId]. One voice: there is at
/// most one per rater and rated person, so the pair is its id.
@immutable
class Rating {
  const Rating({
    required this.raterId,
    required this.ratedId,
    required this.stars,
    required this.bountyId,
    required this.at,
    this.basis = RatingBasis.lookingFor,
    this.body,
    this.basedOnTitle,
    this.updatedAt,
    this.reportedAt,
    this.removedAt,
    this.removedReason,
    this.removedBy,
  });

  final String raterId;
  final String ratedId;
  final int stars;

  /// What it was given for: the Looking For post's id, or for a sale the listing's id.
  final String bountyId;

  /// What kind of thing [bountyId] names: a Looking For post, or a listing the rater bought.
  final RatingBasis basis;

  /// When it was first given.
  final DateTime at;

  /// What the rater wrote, or null.
  final String? body;

  /// The Looking For post's (or the listing's) title, when it is known.
  final String? basedOnTitle;

  /// When the stars or text last changed; null while they never did.
  final DateTime? updatedAt;

  /// When the rated student reported it to staff, while the report is open.
  final DateTime? reportedAt;

  /// When staff removed it, why, and who did. A removed rating is not shown or counted.
  final DateTime? removedAt;
  final String? removedReason;
  final String? removedBy;

  /// The rating's id: the pair it belongs to (one voice).
  String get id => personRatingId(raterId, ratedId);

  bool get removed => removedAt != null;

  Rating copyWith({
    int? stars,
    String? Function()? body,
    String? bountyId,
    RatingBasis? basis,
    String? Function()? basedOnTitle,
    DateTime? Function()? updatedAt,
    DateTime? Function()? reportedAt,
    DateTime? Function()? removedAt,
    String? Function()? removedReason,
    String? Function()? removedBy,
  }) =>
      Rating(
        raterId: raterId,
        ratedId: ratedId,
        stars: stars ?? this.stars,
        bountyId: bountyId ?? this.bountyId,
        basis: basis ?? this.basis,
        at: at,
        body: body == null ? this.body : body(),
        basedOnTitle: basedOnTitle == null ? this.basedOnTitle : basedOnTitle(),
        updatedAt: updatedAt == null ? this.updatedAt : updatedAt(),
        reportedAt: reportedAt == null ? this.reportedAt : reportedAt(),
        removedAt: removedAt == null ? this.removedAt : removedAt(),
        removedReason: removedReason == null ? this.removedReason : removedReason(),
        removedBy: removedBy == null ? this.removedBy : removedBy(),
      );

  @override
  bool operator ==(Object other) =>
      other is Rating &&
      other.raterId == raterId &&
      other.ratedId == ratedId &&
      other.stars == stars &&
      other.bountyId == bountyId &&
      other.basis == basis &&
      other.at == at &&
      other.body == body &&
      other.basedOnTitle == basedOnTitle &&
      other.updatedAt == updatedAt &&
      other.reportedAt == reportedAt &&
      other.removedAt == removedAt &&
      other.removedReason == removedReason &&
      other.removedBy == removedBy;

  @override
  int get hashCode => Object.hash(
        raterId,
        ratedId,
        stars,
        bountyId,
        basis,
        at,
        body,
        basedOnTitle,
        updatedAt,
        reportedAt,
        removedAt,
        removedReason,
        removedBy,
      );
}

/// The id of [raterId]'s rating of the person [ratedId].
String personRatingId(String raterId, String ratedId) => 'person-$raterId-$ratedId';

/// What a person's (or a service's) ratings add up to: the average and how many there are.
@immutable
class RatingSummary {
  const RatingSummary({required this.average, required this.count});

  /// Worked out from a list of stars. Null when there are none.
  static RatingSummary? of(List<int> stars) {
    if (stars.isEmpty) return null;
    final int total = stars.fold(0, (int sum, int s) => sum + s);
    return RatingSummary(average: total / stars.length, count: stars.length);
  }

  /// From a server's totals: the sum of the stars and how many ratings. Null when there are none.
  static RatingSummary? fromTotals(int sum, int count) =>
      count <= 0 ? null : RatingSummary(average: sum / count, count: count);

  /// From a server's average and count. Null when there are none.
  static RatingSummary? fromAverage(double? average, int count) =>
      average == null || count <= 0 ? null : RatingSummary(average: average, count: count);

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

/// What a page that reads ratings says when it could not: one sentence, and whether trying again could work.
/// Shared by the people's and the services' ratings, so both say the same thing for the same trouble.
@immutable
class RatingsProblem {
  const RatingsProblem(this.sentence, {this.canRetry = false});

  final String sentence;
  final bool canRetry;

  @override
  bool operator ==(Object other) =>
      other is RatingsProblem && other.sentence == sentence && other.canRetry == canRetry;

  @override
  int get hashCode => Object.hash(sentence, canRetry);

  @override
  String toString() => 'RatingsProblem("$sentence")';
}

/// The sentence for a person (or a service) whose rating by this student staff removed: it cannot be given again.
const String ratingRemovedByStaffWords =
    'Staff removed your rating here, so it cannot be changed or given again.';

/// The ratings of people kept on this phone: in the demo build the made-up ones the demo people start with, then
/// the ones given here (settling a Looking For post, rating a seller). Empty in the server build.
class RatingsStore extends Notifier<List<Rating>> {
  @override
  List<Rating> build() =>
      usesServer ? const <Rating>[] : List<Rating>.unmodifiable(demoPersonRatings(ref.read(wallClockProvider)()));

  /// [raterId]'s rating of [ratedId], removed or not, or null.
  Rating? between(String raterId, String ratedId) => byId(personRatingId(raterId, ratedId));

  /// True when staff removed [raterId]'s rating of [ratedId]: it may be neither changed nor given again.
  bool isRemoved(String raterId, String ratedId) => between(raterId, ratedId)?.removed ?? false;

  /// Adds [rating], or (one voice) puts its stars, text and what it was for in place of the rater's earlier rating of
  /// the same person, which keeps the day it was first given. A rating staff removed is left as it is: the writes check
  /// [isRemoved] first and refuse.
  void add(Rating rating) {
    final Rating? earlier = between(rating.raterId, rating.ratedId);
    if (earlier == null) {
      state = List<Rating>.unmodifiable(<Rating>[...state, rating]);
      return;
    }
    if (earlier.removed) return;
    _put(
      earlier.copyWith(
        stars: rating.stars,
        body: () => rating.body,
        bountyId: rating.bountyId,
        basis: rating.basis,
        basedOnTitle: () => rating.basedOnTitle,
        updatedAt: () => rating.at,
      ),
    );
  }

  /// The rated student reports the rating [id] to staff. Reporting it again changes nothing. Answers false when
  /// there is no shown rating [id] about [reporterId].
  bool report(String id, {required String reporterId, required DateTime at}) {
    final Rating? r = byId(id);
    if (r == null || r.removed || r.ratedId != reporterId) return false;
    if (r.reportedAt == null) _put(r.copyWith(reportedAt: () => at));
    return true;
  }

  /// Staff remove the rating [id] with [reason]: no longer shown or counted.
  void remove(String id, {required String reason, required String by, required DateTime at}) {
    final Rating? r = byId(id);
    if (r == null || r.removed) return;
    _put(r.copyWith(removedAt: () => at, removedReason: () => reason, removedBy: () => by));
  }

  /// Staff put a removed rating back as it was. Its report is decided with that, so it is cleared.
  void restore(String id) {
    final Rating? r = byId(id);
    if (r == null || !r.removed) return;
    _put(
      r.copyWith(removedAt: () => null, removedReason: () => null, removedBy: () => null, reportedAt: () => null),
    );
  }

  /// Staff keep a reported rating as it is: the report is cleared.
  void keep(String id) {
    final Rating? r = byId(id);
    if (r == null || r.reportedAt == null) return;
    _put(r.copyWith(reportedAt: () => null));
  }

  /// The rating [id], removed or not, or null.
  Rating? byId(String id) {
    for (final Rating r in state) {
      if (r.id == id) return r;
    }
    return null;
  }

  void _put(Rating rating) => state = List<Rating>.unmodifiable(<Rating>[
        for (final Rating r in state) r.id == rating.id ? rating : r,
      ]);
}

final NotifierProvider<RatingsStore, List<Rating>> ratingsStoreProvider =
    NotifierProvider<RatingsStore, List<Rating>>(RatingsStore.new);

/// Every shown star [personId] holds among [given], oldest first. A removed rating is left out.
List<int> starsFor(String personId, List<Rating> given) => <int>[
      for (final Rating r in given)
        if (r.ratedId == personId && !r.removed) r.stars,
    ];

/// The signed-in student's own rating as the server last sent it (with their profile, or with the list of the
/// ratings about them). Server build only; null until an answer carried it.
class OwnServerRating extends Notifier<({String personId, RatingSummary? rating})?> {
  @override
  ({String personId, RatingSummary? rating})? build() => null;

  void heard(String personId, RatingSummary? rating) => state = (personId: personId, rating: rating);
}

final NotifierProvider<OwnServerRating, ({String personId, RatingSummary? rating})?> ownServerRatingProvider =
    NotifierProvider<OwnServerRating, ({String personId, RatingSummary? rating})?>(OwnServerRating.new);

/// [personId]'s rating so far, or null when nobody has rated them. Every screen that shows a person watches this,
/// so a new rating shows everywhere at once. In the server build it is the number the server sent for that person
/// (the signed-in student's own, from their profile), and null for anyone no answer carries one for.
final ratingSummaryProvider = Provider.family<RatingSummary?, String>((Ref ref, String personId) {
  if (usesServer) {
    final ({String personId, RatingSummary? rating})? own = ref.watch(ownServerRatingProvider);
    return own != null && own.personId == personId ? own.rating : null;
  }
  return RatingSummary.of(starsFor(personId, ref.watch(ratingsStoreProvider)));
});
