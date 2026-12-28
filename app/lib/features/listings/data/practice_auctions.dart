// The practice copy's auctions: the part LCM's server plays about bids, in the build that has none.
//
// The server knows who each bidder is, closes an auction when its end comes, names the winner, writes the "won" line
// in the chat between the two, and tells everyone concerned. The practice copy has one phone and no server, so this
// file does those things in the phone's memory:
//   a bid           who leads now, and the outbid notice to the student who led before
//   the end         the result on the listing, the "won" line, the notices (an outbid notice from before then says it
//                   has ended), and the winner's right to rate the seller
//   a made-up bid   a few seconds after a student posts an auction, a simulated student bids its starting price
//                   (Settings → Demo controls → Simulated students), so the seller's side can be shown on one phone
//
// WHO SEES WHAT. A server answers each student with their own view of an auction ("you lead", "you won", the winner's
// name for the seller only). Here every account of this phone reads the same listing, so the auction on it is written
// for the student signed in, and written again when someone else signs in.
//
// It must be kept running: LcmApp listens to [practiceAuctionsProvider] in the practice build (app.dart), so an end is
// noticed whatever page shows. The server build never starts it.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/app_info.dart';
import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_simulation.dart';
import '../../../core/storage/preferences.dart';
import '../../../core/util/seed.dart';
import '../../auth/data/account.dart';
import '../../auth/data/accounts_repository.dart';
import '../../auth/data/people.dart';
import '../../auth/data/sales.dart';
import '../../messages/data/messages_repository.dart';
import '../../notifications/data/auction_notifications.dart';
import '../../notifications/data/notifications_repository.dart';
import 'auction_words.dart';
import 'listing.dart';
import 'listing_chat.dart';
import 'listing_words.dart';
import 'listings_providers.dart';

/// Who is behind one auction's numbers: what its listing does not say, because it is written for one student.
@immutable
class PracticeBids {
  const PracticeBids({this.leaderId, this.bidderIds = const <String>{}, this.winnerId, this.chatId});

  /// The student with the top bid, or null while that is the made-up bid a practice listing starts with.
  final String? leaderId;

  /// Everyone known to have bid.
  final Set<String> bidderIds;

  /// Who won, once it has ended with a bid.
  final String? winnerId;

  /// The chat between the seller and the winner, where the "won" line is.
  final String? chatId;
}

/// What the practice copy knows about each auction somebody bid on or that has ended, by listing id.
class PracticeAuctions extends Notifier<Map<String, PracticeBids>> {
  final List<Timer> _timers = <Timer>[];

  @override
  Map<String, PracticeBids> build() {
    ref.onDispose(() {
      for (final Timer timer in _timers) {
        timer.cancel();
      }
    });
    if (!usesServer) {
      // Both a moment later and not at once: the news can arrive while a page is being drawn, when nothing may change.
      ref.listen(listingsNowProvider, (DateTime? _, DateTime _) => _soon(closeDue));
      ref.listen(currentStudentProvider.select((Seller s) => s.id), (String? _, String _) => _soon(_writeForMe));
    }
    return const <String, PracticeBids>{};
  }

  void _soon(void Function() action) => scheduleMicrotask(() {
        if (ref.mounted) action();
      });

  String get _me => ref.read(currentStudentProvider).id;

  /// Who won the ended auction of the listing [listingId]; null while it runs, and when nobody bid.
  String? winnerIdOf(String listingId) => state[listingId]?.winnerId;

  /// The username of the student [id], or null for nobody this phone knows.
  String? usernameOf(String id) => _person(id)?.username;

  /// The account [id], signed in here or made up. Null for nobody this phone knows.
  Account? _person(String id) {
    for (final StoredAccount stored in ref.read(accountsProvider)) {
      if (stored.account.id == id) return stored.account;
    }
    return appIsDemo ? demoPersonById(id) : null;
  }

  Listing? _listing(String id) {
    for (final Listing listing in ref.read(allListingsProvider)) {
      if (listing.id == id) return listing;
    }
    return null;
  }

  /// The simulated student who bids on [listing]: one of its college who is not its seller, the same one each time, so
  /// a demo plays the same way twice. Null when the college has none. (appIsDemo is a compile-time constant, so the
  /// server build carries no made-up name.)
  Account? madeUpBidderOf(Listing listing) {
    if (!appIsDemo) return null;
    final List<Account> fans = <Account>[
      for (final Account a in simulatedPeople)
        if (a.tenantId == listing.tenantId && a.id != listing.seller.id) a,
    ];
    return fans.isEmpty ? null : fans[fnv1a32(listing.id) % fans.length];
  }

  /// What is known about [listing]'s bids. An auction that says the student signed in leads, or has bid, is taken at
  /// its word.
  PracticeBids _bidsOn(Listing listing) {
    final PracticeBids known = state[listing.id] ?? const PracticeBids();
    final Auction? auction = listing.auction;
    if (auction == null) return known;
    return PracticeBids(
      leaderId: known.leaderId ?? (auction.leading ? _me : null),
      bidderIds: <String>{...known.bidderIds, if (auction.bidByMe || auction.leading) _me},
      winnerId: known.winnerId,
      chatId: known.chatId,
    );
  }

  void _keep(String listingId, PracticeBids bids) =>
      state = Map<String, PracticeBids>.unmodifiable(<String, PracticeBids>{...state, listingId: bids});

  /// [auction] of a listing sold by [sellerId] as the student [viewerId] may see it.
  Auction _seenBy(String viewerId, Auction auction, {required String sellerId, required PracticeBids bids}) {
    final String? winner = bids.winnerId;
    return Auction(
      currentBid: auction.currentBid,
      bidCount: auction.bidCount,
      endsAt: auction.endsAt,
      minIncrease: auction.minIncrease,
      id: auction.id,
      state: auction.state,
      recorded: auction.recorded,
      leading: !auction.recorded && bids.leaderId == viewerId,
      bidByMe: bids.bidderIds.contains(viewerId),
      wonByMe: auction.recorded && winner == viewerId,
      winnerName: winner == null || viewerId != sellerId ? null : usernameOf(winner),
      chatId: viewerId == sellerId || viewerId == winner ? bids.chatId : null,
      floor: auction.floor,
    );
  }

  /// Puts [auction] on [listing], written for the student signed in.
  void _write(Listing listing, Auction auction, PracticeBids bids) {
    final Auction seen = _seenBy(_me, auction, sellerId: listing.seller.id, bids: bids);
    if (seen == listing.auction) return;
    ref.read(postedListingsProvider.notifier).add(listing.copyWith(auction: seen));
  }

  /// Someone else signed in: every auction that knows its bidders is written for them.
  void _writeForMe() {
    for (final MapEntry<String, PracticeBids> known in state.entries) {
      final Listing? listing = _listing(known.key);
      final Auction? auction = listing?.auction;
      if (listing != null && auction != null) _write(listing, auction, known.value);
    }
  }

  /// Takes an accepted bid of [amount] by [bidderId] on [listing] (whoever calls has checked it). The student who led
  /// until now is told.
  void takeBid(Listing listing, {required String? bidderId, required int amount}) {
    final PracticeBids before = _bidsOn(listing);
    final Auction auction = listing.auction!.withBid(amount);
    final PracticeBids after = PracticeBids(
      leaderId: bidderId,
      bidderIds: <String>{...before.bidderIds, ?bidderId},
    );
    _keep(listing.id, after);
    _write(listing, auction, after);
    final String? outbid = before.leaderId;
    if (outbid != null && outbid != bidderId) _tell(outbid, AuctionNotice.outbid, listing, auction, after);
  }

  /// A simulated student bids the starting price on the auction [listingId] in [simulatedBidDelay]. Nothing while the
  /// simulated students are switched off, and nothing when it is no longer open by then or someone bid first.
  void bidSoon(String listingId) {
    if (!appIsDemo || !ref.read(simulatedStudentsProvider)) return;
    _timers.add(
      Timer(simulatedBidDelay, () {
        final Listing? listing = _listing(listingId);
        final Auction? auction = listing?.auction;
        if (listing == null || auction == null || !listing.isAvailable) return;
        if (!auction.isLiveAt(ref.read(listingsClockProvider)()) || auction.bidCount > 0) return;
        final Account? bidder = madeUpBidderOf(listing);
        if (bidder != null) takeBid(listing, bidderId: bidder.id, amount: nextBidFloor(listing));
      }),
    );
  }

  /// Closes every auction whose end has passed and whose result is not on it yet.
  void closeDue() {
    final DateTime now = ref.read(listingsClockProvider)();
    for (final Listing listing in ref.read(allListingsProvider)) {
      final Auction? auction = listing.auction;
      if (auction == null || !listing.isAvailable) continue;
      if (auction.recorded || auction.state == AuctionState.canceled || auction.isLiveAt(now)) continue;
      _close(listing, auction);
    }
  }

  void _close(Listing listing, Auction auction) {
    final PracticeBids before = _bidsOn(listing);
    final Seller seller = listing.seller;
    // Nobody known leads an auction whose top bid is a made-up one: a simulated student won it.
    final String? winnerId = auction.bidCount == 0 ? null : before.leaderId ?? madeUpBidderOf(listing)?.id;
    final Account? winner = winnerId == null ? null : _person(winnerId);
    final bool sellerHere = !isSimulatedPerson(seller.id);
    final bool winnerHere = winnerId != null && !isSimulatedPerson(winnerId);
    // The line in their chat about it, unless both are made up: nobody could ever read it.
    final String? chatId = winner == null || (!sellerHere && !winnerHere)
        ? null
        : ref.read(messagesWritesProvider).statusLine(
              firstId: seller.id,
              firstName: seller.name,
              secondId: winner.id,
              secondName: winner.displayName,
              subject: listingChatSubject(listing),
              text: wonLineWords(winner.username, auction.currentBid),
            );
    final PracticeBids after =
        PracticeBids(leaderId: winnerId, bidderIds: before.bidderIds, winnerId: winnerId, chatId: chatId);
    final Auction ended = auction.copyWith(state: AuctionState.ended, recorded: true);
    _keep(listing.id, after);
    _write(listing, ended, after);
    // The winner may rate the seller. A made-up seller never says "Handed over", so the win counts as the sale at once;
    // a seller who can sign in here says it themselves ("Did it sell?"), and until then nothing is recorded.
    if (winnerHere && !sellerHere) {
      ref.read(demoSalesProvider.notifier).put(
            SaleRecord(
              listingId: listing.id,
              title: displayTitle(listing),
              sellerId: seller.id,
              sellerName: seller.name,
              outcome: SaleOutcome.soldToStudent,
              buyerId: winnerId,
              markedAt: ref.read(listingsClockProvider)(),
              byAuction: true,
            ),
          );
    }
    // What was said about it while it ran is brought up to date first ("top bid $50" becomes "it has ended").
    ref
        .read(notificationsStoreProvider.notifier)
        .outbidNoticesEnded(listingId: listing.id, itemTitle: displayTitle(listing));
    if (winnerHere) _tell(winnerId, AuctionNotice.won, listing, ended, after);
    for (final String bidder in after.bidderIds) {
      if (bidder != winnerId) _tell(bidder, AuctionNotice.closed, listing, ended, after);
    }
    _tell(seller.id, AuctionNotice.closed, listing, ended, after);
  }

  /// LCM staff end the open auction of the listing [listingId] on the practice dashboard, by canceling it or by taking
  /// down one nobody bid on: nobody wins, the listing leaves the board for good, and everyone who bid on it or
  /// bookmarked it is told. [tellSeller]: its seller too (a take-down has a notice of its own). [byOther] false when
  /// the developer who pressed it is the seller: the page then says nothing about staff. [sellerReason] is why, for the
  /// seller's notice alone: nobody else is told that staff gave one.
  void cancelByStaff(String listingId, {required bool tellSeller, bool byOther = true, String? sellerReason}) {
    final Listing? listing = _listing(listingId);
    final Auction? auction = listing?.auction;
    if (listing == null || auction == null || !listing.isAvailable) return;
    final PracticeBids before = _bidsOn(listing);
    final PracticeBids after = PracticeBids(bidderIds: before.bidderIds);
    final Auction canceled = _seenBy(
      _me,
      auction.copyWith(state: AuctionState.canceled),
      sellerId: listing.seller.id,
      bids: after,
    );
    _keep(listing.id, after);
    ref.read(postedListingsProvider.notifier).add(
          listing.copyWith(
            auction: canceled,
            status: ListingStatus.unbrowsable,
            removedAt: ref.read(listingsClockProvider)(),
            takenDownByStaff: byOther,
          ),
        );
    for (final String student in <String>{...after.bidderIds, ..._followersOf(listing)}) {
      _tell(student, AuctionNotice.canceled, listing, canceled, after);
    }
    if (tellSeller) {
      _tell(listing.seller.id, AuctionNotice.canceled, listing, canceled, after, sellerReason: sellerReason);
    }
  }

  /// The students of this phone who bookmarked [listing], its seller aside.
  Set<String> _followersOf(Listing listing) {
    final SharedPreferences prefs = ref.read(sharedPreferencesProvider);
    final Set<String> here = <String>{
      for (final StoredAccount stored in ref.read(accountsProvider)) stored.account.id,
      if (appIsDemo)
        for (final Account a in demoPeople)
          if (!isSimulatedPerson(a.id)) a.id,
    };
    return <String>{
      for (final String id in here)
        if (id != listing.seller.id &&
            (prefs.getStringList(savedListingIdsKeyFor(id)) ?? const <String>[]).contains(listing.id))
          id,
    };
  }

  /// Tells [recipientId] about [listing]'s auction, in the words that fit what they may know of it. [sellerReason] is
  /// given for its seller only. A simulated student
  /// has no bell.
  void _tell(
    String recipientId,
    AuctionNotice kind,
    Listing listing,
    Auction auction,
    PracticeBids bids, {
    String? sellerReason,
  }) {
    if (isSimulatedPerson(recipientId)) return;
    final Auction seen = _seenBy(recipientId, auction, sellerId: listing.seller.id, bids: bids);
    ref.read(notificationsStoreProvider.notifier).auctionNotice(
          recipientId: recipientId,
          kind: kind,
          facts: (
            open: !seen.recorded && seen.state == AuctionState.open,
            mine: recipientId == listing.seller.id,
            bidByMe: seen.bidByMe,
            wonByMe: seen.wonByMe,
            bidCount: seen.bidCount,
            topBidDollars: seen.bidCount == 0 ? null : seen.currentBid,
            winnerName: seen.winnerName,
            listingId: listing.id,
            chatId: seen.chatId,
          ),
          itemTitle: displayTitle(listing),
          sellerReason: sellerReason,
        );
  }
}

final NotifierProvider<PracticeAuctions, Map<String, PracticeBids>> practiceAuctionsProvider =
    NotifierProvider<PracticeAuctions, Map<String, PracticeBids>>(PracticeAuctions.new);
