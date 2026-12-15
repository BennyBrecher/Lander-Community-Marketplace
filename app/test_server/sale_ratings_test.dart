// The SERVER build's sale ratings, against stand-ins for the generated client's Listings and Ratings endpoints: the
// seller's side (features/listings/data/serverpod_listing_sales.dart: who may be named, the sale, saying or correcting
// it) and the buyer's side (features/auth/data/serverpod_seller_ratings.dart: may I rate this listing's seller, and
// rating them), each answer's translation, and the server's refusals in plain words. Neither keeps a sale or a rating
// of its own: no practice sale is read. Run with the command in README.md.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/features/auth/data/demo_sales.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/auth/data/ratings_about_me.dart';
import 'package:lcm/features/auth/data/sales.dart';
import 'package:lcm/features/auth/data/seller_ratings.dart';
import 'package:lcm/features/auth/data/serverpod_ratings_about_me.dart';
import 'package:lcm/features/auth/data/serverpod_seller_ratings.dart';
import 'package:lcm/features/listings/data/listing_sales.dart';
import 'package:lcm/features/listings/data/serverpod_listing_sales.dart';
import 'package:lcm_client/lcm_client.dart' as api;

/// Stands where the network would be: the fakes never reach it, and say so if they ever did.
class _NoNetwork implements api.EndpointCaller {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('a fake endpoint tried to reach the network: ${invocation.memberName}');
}

api.Outcome _ok() => api.Outcome(code: api.OutcomeCode.success);

api.Outcome _no(api.OutcomeCode code, String reason, {String? field}) =>
    api.Outcome(code: code, reason: reason, field: field);

final DateTime _utcNoon = DateTime.utc(2026, 12, 14, 17);

/// Serverpod's Listings endpoint, for the three sale calls only, answering what a test tells it to.
class _FakeListings extends api.EndpointListings {
  _FakeListings() : super(_NoNetwork());

  FutureOr<api.SaleCandidatesResult> Function(int listingId) onCandidates =
      (int _) => api.SaleCandidatesResult(outcome: _ok(), candidates: <api.SaleCandidate>[]);
  FutureOr<api.ListingSaleResult> Function(int listingId) onSale =
      (int id) => api.ListingSaleResult(outcome: _ok(), sale: api.ListingSale(listingId: id, locked: false));
  FutureOr<api.ListingSaleResult> Function(int listingId, api.ListingSaleOutcome outcome, int? buyerId) onSet =
      (int id, api.ListingSaleOutcome outcome, int? buyerId) => api.ListingSaleResult(
            outcome: _ok(),
            sale: api.ListingSale(listingId: id, outcome: outcome, buyerId: buyerId, locked: false),
          );
  final List<String> asked = <String>[];

  @override
  Future<api.SaleCandidatesResult> getMySaleCandidates(int listingId) async {
    asked.add('candidates $listingId');
    return onCandidates(listingId);
  }

  @override
  Future<api.ListingSaleResult> getMyListingSale(int listingId) async {
    asked.add('sale $listingId');
    return onSale(listingId);
  }

  @override
  Future<api.ListingSaleResult> setMyListingSale(int listingId, api.ListingSaleOutcome outcome, {int? buyerId}) async {
    asked.add('set $listingId ${outcome.name} ${buyerId ?? '-'}');
    return onSet(listingId, outcome, buyerId);
  }
}

/// Serverpod's Ratings endpoint, for the two seller calls only.
class _FakeRatings extends api.EndpointRatings {
  _FakeRatings() : super(_NoNetwork());

  FutureOr<api.SellerRatingStatusResult> Function(int listingId) onStatus =
      (int _) => api.SellerRatingStatusResult(outcome: _ok());
  FutureOr<api.RateResult> Function(int listingId, int stars, String? body) onRate =
      (int _, int _, String? _) => api.RateResult(outcome: _ok());
  final List<String> asked = <String>[];

  @override
  Future<api.SellerRatingStatusResult> getListingSellerRating(int listingId) async {
    asked.add('status $listingId');
    return onStatus(listingId);
  }

  @override
  Future<api.RateResult> rateListingSeller(int listingId, int stars, {String? body}) async {
    asked.add('rate $listingId $stars ${body ?? '-'}');
    return onRate(listingId, stars, body);
  }
}

api.SellerRatingStatus _status({
  bool mayRate = true,
  api.RatingRefusal? refusal,
  api.RatingView? mine,
  String? removedReason,
}) =>
    api.SellerRatingStatus(
      listingId: 40,
      sellerId: 31,
      sellerUsername: 'covy',
      mayRate: mayRate,
      refusal: refusal,
      mine: mine,
      mineRemovedReason: removedReason,
    );

void main() {
  test('this file is running as the server build, and no practice sale is read', () {
    expect(usesServer, isTrue);
    final ProviderContainer c = ProviderContainer();
    addTearDown(c.dispose);
    expect(demoBoughtListingId, isNotEmpty);
    expect(c.read(demoSalesProvider), isEmpty);
    expect(c.read(ratingsStoreProvider), isEmpty);
    expect(c.read(sellerRatingsChangedProvider), isNull);
    expect(c.read(listingSalesChangedProvider), isNull);
  });

  test('a sale reads as a sale (no longer as an auction)', () {
    expect(basisFromApi(api.RatingBasisKind.sale), RatingBasis.sale);
    expect(basisFromApi(api.RatingBasisKind.auction), RatingBasis.auction);
    final RatingAboutMe r = ratingAboutMeFromApi(
      api.RatingAboutMe(
        id: 9,
        stars: 4,
        createdAt: _utcNoon,
        updatedAt: _utcNoon,
        basedOnKind: api.RatingBasisKind.sale,
        basedOnId: 40,
        basedOnTitle: 'Desk lamp',
        reported: false,
      ),
    );
    expect(basisWords(r.basis, r.basisTitle), 'For the sale of “Desk lamp”');
  });

  group('the seller\'s side', () {
    test('who may be named: each student by id and username, in the server\'s order', () async {
      final _FakeListings listings = _FakeListings()
        ..onCandidates = (int _) => api.SaleCandidatesResult(
              outcome: _ok(),
              candidates: <api.SaleCandidate>[
                api.SaleCandidate(studentId: 7, username: 'dov'),
                api.SaleCandidate(studentId: 8, username: 'sara_k'),
              ],
            );
      final SaleCandidatesAnswer answer = await ServerpodListingSalesApi(listings).candidates('40');
      expect(answer.problem, isNull);
      expect(answer.candidates, const <SaleCandidate>[
        SaleCandidate(studentId: '7', username: 'dov'),
        SaleCandidate(studentId: '8', username: 'sara_k'),
      ]);
      expect(listings.asked, <String>['candidates 40']);
    });

    test('another student\'s listing is refused in the server\'s words; a lost answer says so', () async {
      final _FakeListings listings = _FakeListings()
        ..onCandidates = (int _) => api.SaleCandidatesResult(
              outcome: _no(api.OutcomeCode.forbidden, "You can't do that here."),
              candidates: <api.SaleCandidate>[],
            );
      final ServerpodListingSalesApi sales = ServerpodListingSalesApi(listings);
      expect((await sales.candidates('40')).problem, isNotAllowed("You can't do that here."));
      expect((await sales.candidates('not-a-number')).problem, isA<NotAllowed>());
      expect(listings.asked, <String>['candidates 40'], reason: 'an id that is no number is never sent');
      listings.onCandidates = (int _) => throw const api.ServerpodClientNetworkException('down');
      expect((await sales.candidates('40')).problem, isA<Failed>());
    });

    test('the sale: outcome, buyer, when and locked', () async {
      final _FakeListings listings = _FakeListings()
        ..onSale = (int id) => api.ListingSaleResult(
              outcome: _ok(),
              sale: api.ListingSale(
                listingId: id,
                outcome: api.ListingSaleOutcome.sold_to_student,
                buyerId: 7,
                buyerUsername: 'dov',
                markedAt: _utcNoon,
                locked: true,
              ),
            );
      final ListingSale sale = (await ServerpodListingSalesApi(listings).sale('40')).sale!;
      expect(sale.outcome, SaleOutcome.soldToStudent);
      expect(sale.buyerId, '7');
      expect(sale.markedAt, _utcNoon.toLocal());
      expect(sale.locked, isTrue);
      expect(saleLineWords(sale), 'Sold to dov');
      expect(saleLockedWords(sale), 'dov rated you for this sale, so it can no longer be\u00A0changed.');
    });

    test('saying it sends the outcome and the buyer; each refusal comes back in the server\'s words', () async {
      final _FakeListings listings = _FakeListings();
      final ServerpodListingSalesApi sales = ServerpodListingSalesApi(listings);
      expect(await sales.setSale('40', SaleOutcome.soldToStudent, buyerId: '7'), isA<Succeeded>());
      expect(await sales.setSale('40', SaleOutcome.soldToSomeoneElse), isA<Succeeded>());
      expect(await sales.setSale('40', SaleOutcome.didNotSell), isA<Succeeded>());
      expect(listings.asked, <String>[
        'set 40 sold_to_student 7',
        'set 40 sold_to_someone_else -',
        'set 40 did_not_sell -',
      ]);

      listings.onSet = (int _, api.ListingSaleOutcome _, int? _) => api.ListingSaleResult(
            outcome: _no(
              api.OutcomeCode.invalid_input,
              'Pick a student who wrote with you about this listing.',
              field: 'buyerId',
            ),
          );
      final Outcome invalid = await sales.setSale('40', SaleOutcome.soldToStudent, buyerId: '9');
      expect(invalid, isA<Invalid>());
      expect(saleProblemWords(invalid), 'Pick a student who wrote with you about this listing.');

      listings.onSet = (int _, api.ListingSaleOutcome _, int? _) => api.ListingSaleResult(
            outcome: _no(
              api.OutcomeCode.forbidden,
              'Your buyer has rated you for this sale, so it can no longer be changed.',
            ),
          );
      expect(
        await sales.setSale('40', SaleOutcome.didNotSell),
        isNotAllowed('Your buyer has rated you for this sale, so it can no longer be changed.'),
      );

      listings.onSet =
          (int _, api.ListingSaleOutcome _, int? _) => throw const api.ServerpodClientNetworkException('down');
      final Outcome failed = await sales.setSale('40', SaleOutcome.didNotSell);
      expect(failed, isA<Failed>());
      expect(saleProblemWords(failed), startsWith('Not saved'));
    });

    test('the app\'s outcomes and the server\'s go both ways', () {
      for (final SaleOutcome o in SaleOutcome.values) {
        expect(saleOutcomeFromApi(saleOutcomeToApi(o)), o);
      }
    });
  });

  group('the buyer\'s side', () {
    test('the named buyer may rate: the seller by username, nothing given yet', () async {
      final _FakeRatings ratings = _FakeRatings()
        ..onStatus = (int _) => api.SellerRatingStatusResult(outcome: _ok(), status: _status());
      final SellerRatingStatus s =
          ((await ServerpodSellerRatingsApi(ratings).status('40')) as SellerRatingLoaded).status;
      expect(s.mayRate, isTrue);
      expect(s.isBuyer, isTrue);
      expect(s.sellerName, 'covy');
      expect(s.sellerId, '31');
      expect(s.mine, isNull);
      expect(ratings.asked, <String>['status 40']);
    });

    test('their rating of the seller, a removal with its reason, and each refusal', () {
      final SellerRatingStatus rated = sellerRatingStatusFromApi(
        _status(
          mine: api.RatingView(
            id: 3,
            stars: 4,
            body: 'Fine.',
            createdAt: _utcNoon,
            updatedAt: _utcNoon,
            reported: false,
          ),
        ),
      );
      expect(rated.mine, const MyRatingOfSeller(stars: 4, body: 'Fine.'));
      final SellerRatingStatus removed = sellerRatingStatusFromApi(
        _status(mayRate: false, refusal: api.RatingRefusal.removed, removedReason: 'Rude words'),
      );
      expect(removed.refusal, SellerRateRefusal.removed);
      expect(removed.isBuyer, isTrue);
      expect(removed.removedReason, 'Rude words');
      expect(sellerRefusalFromApi(api.RatingRefusal.not_found), SellerRateRefusal.notBuyer);
      expect(sellerRefusalFromApi(api.RatingRefusal.self), SellerRateRefusal.self);
      expect(sellerRefusalFromApi(api.RatingRefusal.canceled), SellerRateRefusal.canceled);
      expect(sellerRefusalFromApi(api.RatingRefusal.not_closed), SellerRateRefusal.notClosed);
      expect(sellerRefusalFromApi(api.RatingRefusal.chat_first), SellerRateRefusal.chatFirst);
      expect(sellerRefusalFromApi(api.RatingRefusal.not_onboarded), SellerRateRefusal.notOnboarded);
      expect(sellerRefusalFromApi(api.RatingRefusal.own_service), isNull);
      // Not the buyer: no banner.
      expect(sellerRatingStatusFromApi(_status(mayRate: false, refusal: api.RatingRefusal.not_found)).isBuyer, isFalse);
      expect(sellerRatingStatusFromApi(_status(mayRate: false, refusal: api.RatingRefusal.self)).isBuyer, isFalse);
    });

    test('rating sends the stars and the tidied words; a refusal reads in the app\'s words, naming the seller',
        () async {
      final _FakeRatings ratings = _FakeRatings()
        ..onStatus = (int _) => api.SellerRatingStatusResult(outcome: _ok(), status: _status());
      final ServerpodSellerRatingsApi sellers = ServerpodSellerRatingsApi(ratings);
      await sellers.status('40');
      expect(await sellers.rate('40', stars: 5, body: '  Great.  '), isA<Succeeded>());
      expect(ratings.asked.last, 'rate 40 5 Great.');

      ratings.onRate = (int _, int _, String? _) => api.RateResult(
            outcome: _no(api.OutcomeCode.forbidden, 'Rated already removed.'),
            refusal: api.RatingRefusal.removed,
          );
      expect(
        await sellers.rate('40', stars: 5),
        isNotAllowed('Staff removed your rating of covy, so you cannot rate them again.'),
      );
      ratings.onRate = (int _, int _, String? _) => api.RateResult(
            outcome: _no(api.OutcomeCode.invalid_input, 'Keep the text to 300 characters.', field: 'body'),
          );
      expect(
        await sellers.rate('40', stars: 5, body: 'x'),
        isA<Invalid>().having(
          (Invalid i) => i.problems,
          'problems',
          <String, String>{'body': 'Keep the text to 300 characters.'},
        ),
      );
      ratings.onRate = (int _, int _, String? _) => throw api.ServerpodClientUnauthorized();
      expect(await sellers.rate('40', stars: 5), isA<NotAllowed>());
    });

    test('a status that could not be read says why, and an empty answer asks to try again', () async {
      final _FakeRatings ratings = _FakeRatings()
        ..onStatus =
            (int _) => api.SellerRatingStatusResult(outcome: _no(api.OutcomeCode.forbidden, 'No such listing.'));
      final ServerpodSellerRatingsApi sellers = ServerpodSellerRatingsApi(ratings);
      expect(await sellers.status('40'), isA<SellerRatingNotLoaded>());
      ratings.onStatus = (int _) => api.SellerRatingStatusResult(outcome: _ok());
      final SellerRatingAnswer empty = await sellers.status('40');
      expect((empty as SellerRatingNotLoaded).problem.canRetry, isTrue);
      expect(await sellers.status('x'), isA<SellerRatingNotLoaded>());
    });
  });
}

/// Matches a refusal with exactly [reason].
Matcher isNotAllowed(String reason) => isA<NotAllowed>().having((NotAllowed n) => n.reason, 'reason', reason);
