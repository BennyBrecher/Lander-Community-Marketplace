// The BUYER's side of a sale (rules approved by Benny): may the signed-in student rate the seller of a listing, what
// they gave that seller, and the call that rates. A buyer may rate a seller when the seller named them as the buyer
// (or they won its auction) and the two have each written in a chat about the listing. It is a rating of the seller
// as a person: one rating per rater per person (a new one replaces the old), 1 to 5 stars with their word and an
// optional text of up to 300 characters; the seller sees it and knows who gave it, may report it, and staff may
// remove it. Nobody rates a buyer.
//
// It is keyed by the listing's id but knows nothing else about a listing, so the chat page (which may not import
// listings, AGENTS.md rule 7) can ask it, and so can the listing's own page. This file imports no feature.
//
// One interface, two answers, like every other data source:
//   - the DEMO build answers from the sales and ratings kept on this phone (sales.dart, ratings.dart);
//   - the SERVER build asks Serverpod (serverpod_seller_ratings.dart: `client.ratings.getListingSellerRating` and
//     `rateListingSeller`).
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/api_client.dart';
import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_network.dart';
import '../../../core/demo/outcome.dart';
import 'ratings.dart';
import 'sales.dart';
import 'serverpod_seller_ratings.dart';
import 'session.dart';

/// Why the signed-in student may not rate a listing's seller now.
enum SellerRateRefusal {
  /// They have not finished setting up their account.
  notOnboarded,

  /// It is their own listing.
  self,

  /// They are not its named buyer (nor its auction's winner), or there is no such listing. The two read the same.
  notBuyer,

  /// Its auction has not closed yet.
  notClosed,

  /// Its auction was canceled: nobody rates its seller.
  canceled,

  /// Staff removed their earlier rating of this seller.
  removed,

  /// They and the seller have not both written in a chat about the listing yet.
  chatFirst,
}

/// What the app says for each refusal, in both builds. [seller] is the seller's name when it is known.
String sellerRateRefusalWords(SellerRateRefusal refusal, {String? seller}) {
  final String who = seller == null || seller.isEmpty ? 'the seller' : seller;
  return switch (refusal) {
    SellerRateRefusal.notOnboarded => 'Finish setting up your account to rate sellers.',
    SellerRateRefusal.self => "You can't rate yourself.",
    SellerRateRefusal.notBuyer => 'Only the student the seller named as the buyer can rate them for this listing.',
    SellerRateRefusal.notClosed => 'You can rate $who once the auction has closed.',
    SellerRateRefusal.canceled => 'This auction was canceled, so nobody rates its seller.',
    SellerRateRefusal.removed => 'Staff removed your rating of $who, so you cannot rate them again.',
    SellerRateRefusal.chatFirst => 'You can rate $who once you have both written in a chat about this listing.',
  };
}

/// What the banner says to a buyer whose rating of the seller staff removed: staff's reason, and that it is final.
String sellerRatingRemovedWords(String seller, String? reason) {
  final String why = (reason ?? '').trim();
  if (why.isEmpty) return sellerRateRefusalWords(SellerRateRefusal.removed, seller: seller);
  final String said = RegExp(r'[.!?]$').hasMatch(why) ? why : '$why.';
  return 'Staff removed your rating of $seller: $said You cannot rate them again.';
}

/// The buyer's own rating of a seller, as they may see it.
@immutable
class MyRatingOfSeller {
  const MyRatingOfSeller({required this.stars, this.body});

  final int stars;
  final String? body;

  @override
  bool operator ==(Object other) => other is MyRatingOfSeller && other.stars == stars && other.body == body;

  @override
  int get hashCode => Object.hash(stars, body);
}

/// Whether the signed-in student may rate the seller of one listing, and why not, with their own rating of that
/// seller (whatever it was given for: one voice).
@immutable
class SellerRatingStatus {
  const SellerRatingStatus({
    required this.listingId,
    required this.sellerId,
    required this.sellerName,
    required this.mayRate,
    this.refusal,
    this.mine,
    this.removedReason,
    this.byAuction = false,
  });

  final String listingId;
  final String sellerId;

  /// The seller as the sheet and the banner name them (their name in the demo, their username on the server).
  final String sellerName;

  /// True when a rating would be accepted now (rating again replaces [mine]).
  final bool mayRate;

  /// Why not, when [mayRate] is false.
  final SellerRateRefusal? refusal;

  /// The student's rating of this seller while it is shown; null when they have none or staff removed it.
  final MyRatingOfSeller? mine;

  /// Staff's reason, when staff removed the student's rating of this seller.
  final String? removedReason;

  /// True when the listing is an auction, so the right to rate comes from winning it: the banner then says "You won
  /// this auction." where it says "You bought this."
  final bool byAuction;

  /// True when the student is this listing's buyer: they may rate its seller, or could but for a rule that concerns
  /// only a buyer (staff removed their rating; they have not both written yet). Only then is a banner shown.
  bool get isBuyer =>
      mayRate || refusal == SellerRateRefusal.removed || refusal == SellerRateRefusal.chatFirst;

  @override
  bool operator ==(Object other) =>
      other is SellerRatingStatus &&
      other.listingId == listingId &&
      other.sellerId == sellerId &&
      other.sellerName == sellerName &&
      other.mayRate == mayRate &&
      other.refusal == refusal &&
      other.mine == mine &&
      other.removedReason == removedReason &&
      other.byAuction == byAuction;

  @override
  int get hashCode => Object.hash(listingId, sellerId, sellerName, mayRate, refusal, mine, removedReason, byAuction);
}

/// The answer to "may I rate this listing's seller": the status, or why it could not be read.
sealed class SellerRatingAnswer {
  const SellerRatingAnswer();
}

final class SellerRatingLoaded extends SellerRatingAnswer {
  const SellerRatingLoaded(this.status);

  final SellerRatingStatus status;
}

final class SellerRatingNotLoaded extends SellerRatingAnswer {
  const SellerRatingNotLoaded(this.problem);

  final RatingsProblem problem;
}

/// The two calls a buyer makes.
abstract interface class SellerRatingsApi {
  /// Whether the signed-in student may rate the seller of the listing [listingId] now, and their rating of them.
  Future<SellerRatingAnswer> status(String listingId);

  /// Rates the seller of the listing [listingId] with [stars] (1 to 5) and an optional [body]. Rating them again
  /// replaces the earlier stars and text. A refusal is a [NotAllowed] in the words of its [SellerRateRefusal]; a bad
  /// entry an [Invalid] filed under [ratingStarsField] or [ratingBodyField].
  Future<Outcome> rate(String listingId, {required int stars, String? body});
}

/// The DEMO build's answers: the sales and ratings kept on this phone. The pretend connection (Settings → Demo
/// controls) can stop them, as it stops every call.
class DemoSellerRatingsApi implements SellerRatingsApi {
  DemoSellerRatingsApi(this._ref);

  final Ref _ref;

  @override
  Future<SellerRatingAnswer> status(String listingId) async {
    final Failed? down = demoNetworkFailure(_ref.read(demoConnectionProvider));
    if (down != null) return SellerRatingNotLoaded(RatingsProblem(down.plainSentence, canRetry: true));
    final String? me = _ref.read(signedInStudentIdProvider);
    if (me == null) return const SellerRatingNotLoaded(RatingsProblem('Sign in to rate sellers.'));
    return SellerRatingLoaded(_statusFor(me, listingId));
  }

  /// The status the demo works out: the sale this phone keeps for [listingId] decides who its buyer is. (The chat
  /// rule is not checked here. A plain listing's seller can name only a student who wrote with them about it. The
  /// winner of an auction may rate as soon as it has ended, where the server first asks that both have written.)
  SellerRatingStatus _statusFor(String me, String listingId) {
    final SaleRecord? sale = _ref.read(demoSalesProvider.notifier).of(listingId);
    if (sale == null) {
      return SellerRatingStatus(
        listingId: listingId,
        sellerId: '',
        sellerName: '',
        mayRate: false,
        refusal: SellerRateRefusal.notBuyer,
      );
    }
    final RatingsStore ratings = _ref.read(ratingsStoreProvider.notifier);
    final Rating? mine = sale.sellerId == me ? null : ratings.between(me, sale.sellerId);
    final SellerRateRefusal? refusal = sale.sellerId == me
        ? SellerRateRefusal.self
        : sale.outcome != SaleOutcome.soldToStudent || sale.buyerId != me
            ? SellerRateRefusal.notBuyer
            : (mine?.removed ?? false)
                ? SellerRateRefusal.removed
                : null;
    return SellerRatingStatus(
      listingId: listingId,
      sellerId: sale.sellerId,
      sellerName: sale.sellerName,
      mayRate: refusal == null,
      refusal: refusal,
      mine: mine == null || mine.removed ? null : MyRatingOfSeller(stars: mine.stars, body: mine.body),
      removedReason: mine != null && mine.removed ? mine.removedReason : null,
      byAuction: sale.byAuction,
    );
  }

  @override
  Future<Outcome> rate(String listingId, {required int stars, String? body}) async {
    final Failed? down = demoNetworkFailure(_ref.read(demoConnectionProvider));
    if (down != null) return down;
    final String? me = _ref.read(signedInStudentIdProvider);
    if (me == null) return const NotAllowed('Sign in to rate sellers.');
    final Map<String, String> problems = <String, String>{
      if (stars < lowestStars || stars > highestStars) ratingStarsField: chooseStarsWords,
      if (ratingTextLength(body ?? '') > ratingTextMax) ratingBodyField: ratingTextTooLongWords,
    };
    if (problems.isNotEmpty) return Invalid(problems);
    final SellerRatingStatus status = _statusFor(me, listingId);
    final SellerRateRefusal? refusal = status.refusal;
    if (refusal != null) return NotAllowed(sellerRateRefusalWords(refusal, seller: status.sellerName));
    final SaleRecord sale = _ref.read(demoSalesProvider.notifier).of(listingId)!;
    // One voice: this replaces the student's earlier rating of the seller, whatever it was for. The seller's
    // notification and the end of the ask follow from the new rating (notifications/data/rating_notifications.dart).
    _ref.read(ratingsStoreProvider.notifier).add(
          Rating(
            raterId: me,
            ratedId: sale.sellerId,
            stars: stars,
            bountyId: listingId,
            basis: RatingBasis.sale,
            at: _ref.read(demoClockProvider)(),
            body: tidyRatingText(body),
            basedOnTitle: sale.title,
          ),
        );
    return const Succeeded();
  }
}

/// The app's one [SellerRatingsApi]: the demo's, or in the server build the real one.
final Provider<SellerRatingsApi> sellerRatingsApiProvider = Provider<SellerRatingsApi>(
  (Ref ref) => usesServer ? ServerpodSellerRatingsApi(ref.watch(apiClientProvider).ratings) : DemoSellerRatingsApi(ref),
);

/// Changes whenever a seller's rating may have changed on this phone (a sale said, a rating given or decided by
/// staff), so a banner reads again. In the server build it never changes: a banner reads again after its own write,
/// and each time its page opens.
final Provider<Object?> sellerRatingsChangedProvider = Provider<Object?>(
  (Ref ref) => usesServer ? null : (ref.watch(demoSalesProvider), ref.watch(ratingsStoreProvider)),
);
