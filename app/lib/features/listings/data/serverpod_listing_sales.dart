// The real [ListingSalesApi]: the seller's side of a sale through the generated Serverpod client
// (`client.listings.getMySaleCandidates`, `getMyListingSale` and `setMyListingSale`), and the translation between
// Serverpod's shapes and the app's own (listing_sales.dart). Server build only. A refusal is the server's own
// sentence, shown as it is ("Pick a student who wrote with you about this listing.").
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_outcome.dart';
import '../../../core/demo/outcome.dart';
import 'listing_sales.dart';

SaleOutcome saleOutcomeFromApi(api.ListingSaleOutcome outcome) => switch (outcome) {
      api.ListingSaleOutcome.sold_to_student => SaleOutcome.soldToStudent,
      api.ListingSaleOutcome.sold_to_someone_else => SaleOutcome.soldToSomeoneElse,
      api.ListingSaleOutcome.did_not_sell => SaleOutcome.didNotSell,
    };

api.ListingSaleOutcome saleOutcomeToApi(SaleOutcome outcome) => switch (outcome) {
      SaleOutcome.soldToStudent => api.ListingSaleOutcome.sold_to_student,
      SaleOutcome.soldToSomeoneElse => api.ListingSaleOutcome.sold_to_someone_else,
      SaleOutcome.didNotSell => api.ListingSaleOutcome.did_not_sell,
    };

ListingSale listingSaleFromApi(api.ListingSale s) {
  final api.ListingSaleOutcome? outcome = s.outcome;
  return ListingSale(
    listingId: '${s.listingId}',
    outcome: outcome == null ? null : saleOutcomeFromApi(outcome),
    buyerId: s.buyerId == null ? null : '${s.buyerId}',
    buyerUsername: s.buyerUsername,
    markedAt: s.markedAt?.toLocal(),
    locked: s.locked,
  );
}

/// What the app says for a listing id that is not a number: it is not one of the student's listings.
const NotAllowed _notYours = NotAllowed("You can't do that here.");

class ServerpodListingSalesApi implements ListingSalesApi {
  /// [_listings] is the generated client's Listings endpoint (`client.listings`): the only part of the client this
  /// needs, which also lets a test stand in for it.
  const ServerpodListingSalesApi(this._listings);

  final api.EndpointListings _listings;

  @override
  Future<SaleCandidatesAnswer> candidates(String listingId) async {
    final int? id = int.tryParse(listingId);
    if (id == null) return const SaleCandidatesAnswer.refused(_notYours);
    try {
      final api.SaleCandidatesResult result = await _listings.getMySaleCandidates(id);
      final Outcome outcome = outcomeFrom(result.outcome);
      if (outcome is! Succeeded) return SaleCandidatesAnswer.refused(outcome);
      return SaleCandidatesAnswer(
        <SaleCandidate>[
          for (final api.SaleCandidate c in result.candidates)
            SaleCandidate(studentId: '${c.studentId}', username: c.username),
        ],
        // A won auction only (a server one release older sends neither: then "It did not sell" is not offered).
        unsoldAllowed: result.unsoldAllowed ?? false,
        unsoldFrom: result.unsoldFrom?.toLocal(),
      );
    } on Object catch (error) {
      return SaleCandidatesAnswer.refused(outcomeFromError(error));
    }
  }

  @override
  Future<ListingSaleAnswer> sale(String listingId) async {
    final int? id = int.tryParse(listingId);
    if (id == null) return const ListingSaleAnswer.refused(_notYours);
    try {
      return _answer(await _listings.getMyListingSale(id));
    } on Object catch (error) {
      return ListingSaleAnswer.refused(outcomeFromError(error));
    }
  }

  @override
  Future<Outcome> setSale(String listingId, SaleOutcome outcome, {String? buyerId}) async {
    final int? id = int.tryParse(listingId);
    if (id == null) return _notYours;
    final int? buyer = buyerId == null ? null : int.tryParse(buyerId);
    if (buyerId != null && buyer == null) {
      return const Invalid(<String, String>{saleBuyerField: 'Pick a student who wrote with you about this listing.'});
    }
    try {
      final api.ListingSaleResult result =
          await _listings.setMyListingSale(id, saleOutcomeToApi(outcome), buyerId: buyer);
      return outcomeFrom(result.outcome);
    } on Object catch (error) {
      return outcomeFromError(error);
    }
  }

  static ListingSaleAnswer _answer(api.ListingSaleResult result) {
    final Outcome outcome = outcomeFrom(result.outcome);
    final api.ListingSale? sale = result.sale;
    if (outcome is! Succeeded) return ListingSaleAnswer.refused(outcome);
    if (sale == null) return const ListingSaleAnswer.refused(Failed(FailureReason.serviceDown));
    return ListingSaleAnswer(listingSaleFromApi(sale));
  }
}
