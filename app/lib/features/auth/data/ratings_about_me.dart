// The list of the ratings ABOUT the signed-in student, opened from their rating on the Account page: each rating's
// stars, text, date and what it was for, newest first, with Report (rules approved 2026-12-14: "A rated person sees
// the ratings about themselves, with Report"). It never says who wrote one: only staff see that.
//
// One interface, two answers, like every other data source:
//   - the DEMO build reads the ratings kept on this phone (ratings.dart, [RatingsStore]);
//   - the SERVER build asks Serverpod (serverpod_ratings_about_me.dart: `client.ratings.getRatingsAboutMe` and
//     `reportRating`).
// This file imports no feature (AGENTS.md rule 7).
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/api_client.dart';
import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_network.dart';
import '../../../core/demo/outcome.dart';
import 'ratings.dart';
import 'serverpod_ratings_about_me.dart';
import 'session.dart';

export 'ratings.dart' show RatingBasis;

/// How many ratings one page holds. "Show more" asks for the next page.
const int ratingsPageSize = 20;

/// 'For the Looking For post “Ride to the airport”': what a rating was given for, in words. The title sits in the
/// same curly quotes as everywhere else a request's title is quoted (the settle page).
String basisWords(RatingBasis basis, String? title) => switch (basis) {
      RatingBasis.lookingFor => title == null ? 'For a Looking For post' : 'For the Looking For post “$title”',
      RatingBasis.auction => title == null ? 'For an auction' : 'For the auction “$title”',
      RatingBasis.serviceChat => 'For a chat about a service',
      RatingBasis.sale => title == null ? 'For a sale' : 'For the sale of “$title”',
    };

/// What a rating was given for, where a heading already says it is that (the laptop table's For column): the kind of
/// thing and its title in quotes (Sale of “Mini fridge”, Looking For post “Ride to the airport”), or, with no title
/// known, the kind alone.
String basisTitleWords(RatingBasis basis, String? title) => switch (basis) {
      RatingBasis.lookingFor => title == null ? 'A Looking For request' : 'Looking For post “$title”',
      RatingBasis.auction => title == null ? 'An auction' : 'Auction “$title”',
      RatingBasis.serviceChat => title == null ? 'A chat about a service' : '“$title”',
      RatingBasis.sale => title == null ? 'A sale' : 'Sale of “$title”',
    };

/// One rating about the signed-in student, as they may see it: never who wrote it.
@immutable
class RatingAboutMe {
  const RatingAboutMe({
    required this.id,
    required this.stars,
    required this.createdAt,
    required this.updatedAt,
    required this.basis,
    required this.reported,
    this.body,
    this.basisTitle,
  });

  final String id;
  final int stars;
  final String? body;
  final DateTime createdAt;
  final DateTime updatedAt;
  final RatingBasis basis;
  final String? basisTitle;

  /// True once the student reported it to staff.
  final bool reported;

  RatingAboutMe reportedNow() => RatingAboutMe(
        id: id,
        stars: stars,
        body: body,
        createdAt: createdAt,
        updatedAt: updatedAt,
        basis: basis,
        basisTitle: basisTitle,
        reported: true,
      );
}

/// One page of the ratings about the signed-in student, and their rating in all.
@immutable
class RatingsAboutMePage {
  const RatingsAboutMePage({required this.summary, required this.items, this.nextCursor});

  final RatingSummary? summary;

  /// Newest first.
  final List<RatingAboutMe> items;

  /// Where the next page starts, or null when this was the last.
  final String? nextCursor;
}

/// The answer to "read the ratings about me": a page, or why not.
sealed class RatingsAboutMeAnswer {
  const RatingsAboutMeAnswer();
}

final class RatingsAboutMeLoaded extends RatingsAboutMeAnswer {
  const RatingsAboutMeLoaded(this.page);

  final RatingsAboutMePage page;
}

final class RatingsAboutMeNotLoaded extends RatingsAboutMeAnswer {
  const RatingsAboutMeNotLoaded(this.problem);

  final RatingsProblem problem;
}

/// The two calls the list makes.
abstract interface class RatingsAboutMeApi {
  /// One page of the ratings about the signed-in student, newest first. [cursor] is the page before's nextCursor.
  Future<RatingsAboutMeAnswer> load({String? cursor});

  /// Reports the rating [ratingId] about the signed-in student to staff. Reporting it again changes nothing.
  Future<Outcome> report(String ratingId);
}

/// What the demo says to someone who is not signed in.
const RatingsProblem ratingsSignedOut = RatingsProblem('Sign in to see the ratings about you.');

/// The sentence for a rating that is not one the student may report (another student's, or one that is gone).
const String noSuchRatingAboutYouWords = 'No such rating about you.';

/// The DEMO build's list: the ratings kept on this phone about the signed-in student. The pretend connection
/// (Settings → Demo controls) can stop it, as it stops every call.
class DemoRatingsAboutMeApi implements RatingsAboutMeApi {
  DemoRatingsAboutMeApi(this._ref);

  final Ref _ref;

  @override
  Future<RatingsAboutMeAnswer> load({String? cursor}) async {
    final Failed? down = demoNetworkFailure(_ref.read(demoConnectionProvider));
    if (down != null) return RatingsAboutMeNotLoaded(RatingsProblem(down.plainSentence, canRetry: true));
    final String? me = _ref.read(signedInStudentIdProvider);
    if (me == null) return const RatingsAboutMeNotLoaded(ratingsSignedOut);
    final List<Rating> all = _ref.read(ratingsStoreProvider);
    // Newest first, by the day each was first given (the server orders by when it was made, too).
    final List<Rating> mine = <Rating>[
      for (final Rating r in all)
        if (r.ratedId == me && !r.removed) r,
    ]..sort((Rating a, Rating b) => b.at.compareTo(a.at));
    final int start = int.tryParse(cursor ?? '') ?? 0;
    final List<Rating> page = mine.skip(start).take(ratingsPageSize).toList();
    final int next = start + page.length;
    return RatingsAboutMeLoaded(
      RatingsAboutMePage(
        summary: RatingSummary.of(starsFor(me, all)),
        items: <RatingAboutMe>[
          for (final Rating r in page)
            RatingAboutMe(
              id: r.id,
              stars: r.stars,
              body: r.body,
              createdAt: r.at,
              updatedAt: r.updatedAt ?? r.at,
              basis: r.basis,
              basisTitle: r.basedOnTitle,
              reported: r.reportedAt != null,
            ),
        ],
        nextCursor: next < mine.length ? '$next' : null,
      ),
    );
  }

  @override
  Future<Outcome> report(String ratingId) async {
    final Failed? down = demoNetworkFailure(_ref.read(demoConnectionProvider));
    if (down != null) return down;
    final String? me = _ref.read(signedInStudentIdProvider);
    if (me == null) return NotAllowed(ratingsSignedOut.sentence);
    final bool done = _ref
        .read(ratingsStoreProvider.notifier)
        .report(ratingId, reporterId: me, at: _ref.read(demoClockProvider)());
    return done ? const Succeeded() : const NotAllowed(noSuchRatingAboutYouWords);
  }
}

/// The app's one [RatingsAboutMeApi]: the demo's, or in the server build the real one.
final Provider<RatingsAboutMeApi> ratingsAboutMeApiProvider = Provider<RatingsAboutMeApi>(
  (Ref ref) =>
      usesServer ? ServerpodRatingsAboutMeApi(ref.watch(apiClientProvider).ratings) : DemoRatingsAboutMeApi(ref),
);
