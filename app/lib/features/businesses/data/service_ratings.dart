// A SERVICE's own ratings: what students wrote about it, its average, whether the student looking may rate it, and
// the calls that read, give and report them. (A person's rating is theirs and lives with the accounts,
// features/auth/data/ratings.dart; the two never mix.)
//
// The rules (approved by Benny on 2026-12-14):
//   - A student may rate a service only after a chat with its owner about that service in which both wrote, and
//     never their own service.
//   - One voice: one rating per student per service; rating again replaces the earlier stars and text.
//   - 1 to 5 stars, always shown with their word and the count; the text is optional, at most 300 characters.
//   - A rating is shown without its writer's name; college staff can see who wrote it. Everyone sees a service's
//     average, count, and each rating's stars, text and month; its owner sees the same plus Report.
//   - A student whose rating staff removed cannot rate that service again.
//
// One interface, two answers, like every other data source: the DEMO build answers from the ratings it keeps in
// memory (demo_service_ratings.dart), the SERVER build asks Serverpod (serverpod_service_ratings.dart).
import 'package:flutter/foundation.dart';

import '../../../core/demo/outcome.dart';
import '../../auth/data/ratings.dart';

// The entry names and the two sentences about a rating's entries are shared with a seller's rating, so they live with
// the people's ratings; every file that reads them here still finds them here.
export '../../auth/data/ratings.dart' show chooseStarsWords, ratingBodyField, ratingStarsField, ratingTextTooLongWords;

/// How many ratings one page holds. "Show more" asks for the next page.
const int serviceRatingsPageSize = 20;

/// Why the student looking may not rate a service.
enum RateRefusal {
  /// They have not finished setting up their account.
  notOnboarded,

  /// The service is not on LCM (or not theirs to see).
  notFound,

  /// It is their own service.
  ownService,

  /// Staff removed their earlier rating of it.
  removed,

  /// They and its owner have not both written in a chat about it yet.
  chatFirst,
}

/// What the app says for each refusal, in both builds.
String rateRefusalWords(RateRefusal refusal) => switch (refusal) {
      RateRefusal.notOnboarded => 'Finish setting up your account to rate services.',
      RateRefusal.notFound => 'This service is not on LCM.',
      RateRefusal.ownService => "You can't rate your own service.",
      RateRefusal.removed => 'Staff removed your rating of this service, so you cannot rate it again.',
      RateRefusal.chatFirst => 'You can rate a service once you and its owner have both written in a chat about it.',
    };

/// What the service page says to a student whose rating of it staff removed: staff's reason, and that it is final.
String removedRatingWords(String? reason) {
  final String why = (reason ?? '').trim();
  if (why.isEmpty) return rateRefusalWords(RateRefusal.removed);
  final String said = RegExp(r'[.!?]$').hasMatch(why) ? why : '$why.';
  return 'Staff removed your rating of this service: $said You cannot rate it again.';
}

/// The sentence for a rating that is not one the owner may report (another service's, or one that is gone).
const String noSuchServiceRatingWords = 'No such rating of your service.';

/// One rating of a service, as anyone may see it: never who wrote it.
@immutable
class ServiceRating {
  const ServiceRating({
    required this.id,
    required this.stars,
    required this.createdAt,
    required this.updatedAt,
    required this.reported,
    this.body,
  });

  final String id;
  final int stars;
  final String? body;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// True once its owner reported it to staff (only the owner is told).
  final bool reported;

  ServiceRating reportedNow() =>
      ServiceRating(id: id, stars: stars, body: body, createdAt: createdAt, updatedAt: updatedAt, reported: true);

  @override
  bool operator ==(Object other) =>
      other is ServiceRating &&
      other.id == id &&
      other.stars == stars &&
      other.body == body &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.reported == reported;

  @override
  int get hashCode => Object.hash(id, stars, body, createdAt, updatedAt, reported);
}

/// One page of a service's ratings, and what the student looking may do.
@immutable
class ServiceRatingsPage {
  const ServiceRatingsPage({
    required this.serviceId,
    required this.summary,
    required this.ratings,
    required this.mayRate,
    required this.mayReport,
    this.nextCursor,
    this.mine,
    this.refusal,
    this.removedReason,
  });

  final String serviceId;

  /// Its average and count, or null while nobody rated it.
  final RatingSummary? summary;

  /// Newest first.
  final List<ServiceRating> ratings;

  /// Where the next page starts, or null when this was the last.
  final String? nextCursor;

  /// The student's own rating of it, while it is shown.
  final ServiceRating? mine;

  /// True when the student may rate it (or change their rating) now.
  final bool mayRate;

  /// Why not, when they may not. Null for a person who simply has nothing to rate with (staff).
  final RateRefusal? refusal;

  /// True for its owner: each rating has Report.
  final bool mayReport;

  /// Staff's reason, when they removed the student's own rating of it ([refusal] is then [RateRefusal.removed]).
  final String? removedReason;
}

/// The answer to "read a service's ratings": a page, or why not.
sealed class ServiceRatingsAnswer {
  const ServiceRatingsAnswer();

  ServiceRatingsPage? get pageOrNull => switch (this) {
        ServiceRatingsLoaded(:final ServiceRatingsPage page) => page,
        ServiceRatingsNotLoaded() => null,
      };
}

final class ServiceRatingsLoaded extends ServiceRatingsAnswer {
  const ServiceRatingsLoaded(this.page);

  final ServiceRatingsPage page;
}

final class ServiceRatingsNotLoaded extends ServiceRatingsAnswer {
  const ServiceRatingsNotLoaded(this.problem);

  final RatingsProblem problem;
}

/// The three calls about a service's ratings.
abstract interface class ServiceRatingsApi {
  /// One page of the service [serviceId]'s ratings, newest first, and what the student looking may do.
  Future<ServiceRatingsAnswer> load(String serviceId, {String? cursor});

  /// Rates the service [serviceId] with [stars] (1 to 5) and an optional [body]. Rating it again replaces the
  /// earlier stars and text. A refusal is a [NotAllowed] with the words of its [RateRefusal]; a bad entry an
  /// [Invalid] filed under [ratingStarsField] or [ratingBodyField].
  Future<Outcome> rate(String serviceId, {required int stars, String? body});

  /// Reports the rating [ratingId] of the student's own service to staff. Reporting it again changes nothing.
  Future<Outcome> report(String ratingId);
}
