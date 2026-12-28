// Who a listing was sold to, as its seller said (rules approved by Benny): the seller says, when taking a listing
// down or afterwards, which of the students who chatted with them about it bought it, or that someone else did, or
// that it did not sell. The student named may then rate the seller, once. Nobody rates a buyer.
//
// What a sale is, in plain values (a listing's id and title, the seller's and buyer's ids and names), so the people
// data can hold it without knowing what a listing is: the seller's side of a sale is in the listings world
// (features/listings/data/listing_sales.dart), and the buyer's side, "may I rate this listing's seller", lives with
// the people's ratings (seller_ratings.dart), because the chat page asks it and may not reach listings.
//
// THE DEMO BUILD keeps every sale in this phone's memory ([DemoSalesStore]), starting with the practice ones
// (demo_sales.dart). THE SERVER BUILD keeps none: Serverpod keeps each sale on the listing, and both sides ask it.
// This file imports no feature (AGENTS.md rule 7).
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_clock.dart';
import 'demo_sales.dart';
import 'ratings.dart';

/// What became of a listing, as its seller said.
enum SaleOutcome {
  /// Sold to a student who chatted with the seller about it (for an auction: handed over to its winner).
  soldToStudent,

  /// Sold, but not to anyone on that list.
  soldToSomeoneElse,

  /// It did not sell.
  didNotSell,
}

/// One listing's sale as this phone keeps it in the demo build.
@immutable
class SaleRecord {
  const SaleRecord({
    required this.listingId,
    required this.title,
    required this.sellerId,
    required this.sellerName,
    required this.outcome,
    required this.markedAt,
    this.buyerId,
    this.viaChatId,
    this.byAuction = false,
  });

  final String listingId;

  /// The listing's title, for the words that name it ('For the sale of “Mini fridge”').
  final String title;
  final String sellerId;

  /// The seller as other students see them: the name the buyer's banner and sheet say.
  final String sellerName;
  final SaleOutcome outcome;

  /// The student it was sold to; null unless [outcome] is [SaleOutcome.soldToStudent].
  final String? buyerId;

  /// When the seller last said so.
  final DateTime markedAt;

  /// When the buyer was named through a chat on their Looking For request (the second way a buyer and a seller
  /// meet), that chat's id: the buyer's copy of it then offers "rate the seller" (the server's sale_via_post_id).
  /// Null when the two chatted about the listing itself.
  final String? viaChatId;

  /// True when the listing was an auction, so its buyer is the student who won it.
  final bool byAuction;

  @override
  bool operator ==(Object other) =>
      other is SaleRecord &&
      other.listingId == listingId &&
      other.title == title &&
      other.sellerId == sellerId &&
      other.sellerName == sellerName &&
      other.outcome == outcome &&
      other.buyerId == buyerId &&
      other.markedAt == markedAt &&
      other.viaChatId == viaChatId &&
      other.byAuction == byAuction;

  @override
  int get hashCode =>
      Object.hash(listingId, title, sellerId, sellerName, outcome, buyerId, markedAt, viaChatId, byAuction);
}

/// The listing sold to [buyerId] through the Looking For chat [chatId] (its seller named them there), or null: the
/// listing whose seller that chat lets the buyer rate. The newest such sale when there are several. Practice copy
/// only; the server build's chat names it itself (ChatSubject.saleListingId).
String? saleThroughChat(List<SaleRecord> sales, {required String chatId, required String buyerId}) {
  SaleRecord? found;
  for (final SaleRecord s in sales) {
    if (s.viaChatId == chatId && s.buyerId == buyerId && s.outcome == SaleOutcome.soldToStudent) {
      if (found == null || s.markedAt.isAfter(found.markedAt)) found = s;
    }
  }
  return found?.listingId;
}

/// The rating that locks the sale of the listing [listingId]: its seller [sellerId]'s rating by the buyer for that
/// sale, removed or not, or null while there is none. Once there is one, the seller can no longer change who bought
/// it (the server's rule), so a rating cannot be erased by un-naming its writer.
Rating? saleRatingIn(List<Rating> ratings, {required String sellerId, required String listingId}) {
  for (final Rating r in ratings) {
    if (r.ratedId == sellerId && r.basis == RatingBasis.sale && r.bountyId == listingId) return r;
  }
  return null;
}

/// The sales kept on this phone: in the demo build the practice ones, then the ones said here. Empty in the server
/// build, which never reads the practice ones.
class DemoSalesStore extends Notifier<List<SaleRecord>> {
  @override
  List<SaleRecord> build() =>
      usesServer ? const <SaleRecord>[] : List<SaleRecord>.unmodifiable(demoSales(ref.read(wallClockProvider)()));

  /// The sale of the listing [listingId], or null while its seller has said nothing.
  SaleRecord? of(String listingId) {
    for (final SaleRecord s in state) {
      if (s.listingId == listingId) return s;
    }
    return null;
  }

  /// Puts [record] in place of the listing's earlier sale, or adds it.
  void put(SaleRecord record) => state = List<SaleRecord>.unmodifiable(<SaleRecord>[
        for (final SaleRecord s in state)
          if (s.listingId != record.listingId) s,
        record,
      ]);
}

final NotifierProvider<DemoSalesStore, List<SaleRecord>> demoSalesProvider =
    NotifierProvider<DemoSalesStore, List<SaleRecord>>(DemoSalesStore.new);
