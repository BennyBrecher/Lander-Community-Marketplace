// Stand-ins for Serverpod's auction calls, for the tests of bidding in the server build. Not tests.
import 'dart:async';

import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/features/listings/data/auction_api.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_draft.dart';
import 'package:lcm/features/listings/data/server_listings.dart';

import 'fakes.dart';

/// Serverpod's side of one auction: a test sets what a bid and a read answer, and sends events by hand.
class FakeAuctionApi implements AuctionApi {
  /// Every bid that arrived, in order, with the request ID it carried.
  final List<({String auctionId, int dollars, String requestId})> bids =
      <({String auctionId, int dollars, String requestId})>[];

  /// The answers to the next bids, in order. With none left, a bid does not get through.
  final List<BidAnswer> answers = <BidAnswer>[];

  /// The auction ids getAuction was asked for, in order.
  final List<String> reads = <String>[];

  /// What a read answers. Left alone it answers null, as a read that did not get through or was refused does.
  FutureOr<Auction?> Function() onRead = () => null;

  /// Every stream the app opened, in order. A new one is made each time it connects.
  final List<StreamController<Auction>> streams = <StreamController<Auction>>[];

  /// The auction ids the streams were opened for.
  final List<String> watched = <String>[];

  /// True to refuse the next streams as they open (the listing was taken down).
  bool refuses = false;

  /// True while the app is listening to its latest stream.
  bool get isWatched => streams.isNotEmpty && streams.last.hasListener;

  /// Sends one event on the latest stream.
  void send(Auction event) => streams.last.add(event);

  /// The latest stream's connection drops.
  void drop() => streams.last.addError(StateError('the connection dropped'));

  @override
  Future<BidAnswer> placeBid(String auctionId, int dollars, {required String requestId}) async {
    bids.add((auctionId: auctionId, dollars: dollars, requestId: requestId));
    return answers.isEmpty ? const BidAnswer(Failed(FailureReason.noConnection)) : answers.removeAt(0);
  }

  @override
  Future<Auction?> auction(String auctionId) async {
    reads.add(auctionId);
    return onRead();
  }

  @override
  Stream<Auction> watch(String auctionId) {
    watched.add(auctionId);
    final StreamController<Auction> stream = StreamController<Auction>();
    streams.add(stream);
    if (refuses) stream.addError(const AuctionWatchRefused());
    return stream.stream;
  }
}

/// The "server's" listings, with a say in what opening one answers.
class VeiledListings extends FakeListings {
  VeiledListings([super.up]);

  /// What the next reads of one listing answer: found, `ListingAnswer.unavailable()`, a failure, or a Future a test
  /// completes when it likes. Null: as [FakeListings] answers, from what is up.
  FutureOr<ListingAnswer> Function(String id)? onDetail;

  /// The listing ids read in full, in order.
  final List<String> details = <String>[];

  /// Every draft createListing and updateMyListing were sent, in order.
  final List<ListingDraft> sentDrafts = <ListingDraft>[];

  @override
  Future<Outcome> create(ListingDraft draft, {required String requestId}) {
    sentDrafts.add(draft);
    return super.create(draft, requestId: requestId);
  }

  @override
  Future<Outcome> update(String id, ListingDraft draft) {
    sentDrafts.add(draft);
    return super.update(id, draft);
  }

  @override
  Future<ListingAnswer> detail(String id, {required String tenantId}) async {
    details.add(id);
    return onDetail == null ? super.detail(id, tenantId: tenantId) : onDetail!(id);
  }
}
