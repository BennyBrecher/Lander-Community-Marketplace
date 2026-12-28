// The SELLER's side of a sale (rules approved by Benny): who the seller may name as the buyer of their listing, what
// they said became of it, and the call that says (or corrects) it. A plain listing: the seller names one of the
// students who chatted with them about it where both wrote, or says "someone else", or "it did not sell", when
// taking it down or afterwards while it still exists; saying nothing stays possible. An auction: its result names
// the buyer, and the seller can only confirm the hand-over to the winner. The named buyer is asked once to rate the
// seller; the seller may correct the choice until the buyer rates, and then it is locked. (The buyer's side lives
// with the people's ratings: features/auth/data/seller_ratings.dart.)
//
// One interface, two answers, like every other data source:
//   - the DEMO build answers from this phone's chats, sales and ratings ([DemoListingSalesApi]);
//   - the SERVER build asks Serverpod (serverpod_listing_sales.dart: `client.listings.getMySaleCandidates`,
//     `getMyListingSale` and `setMyListingSale`).
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/api_client.dart';
import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_network.dart';
import '../../../core/demo/outcome.dart';
import '../../auth/data/people.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/sales.dart';
import '../../messages/data/conversation.dart';
import '../../messages/data/messages_repository.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../notifications/data/rating_notifications.dart';
import 'auction_words.dart';
import 'listing.dart';
import 'listing_words.dart';
import 'listings_providers.dart';
import 'practice_auctions.dart';
import 'serverpod_listing_sales.dart';

export '../../auth/data/sales.dart' show SaleOutcome;

/// The field a refused buyer is filed under (the server's own name).
const String saleBuyerField = 'buyerId';

/// One student the seller may name as the buyer.
@immutable
class SaleCandidate {
  const SaleCandidate({required this.studentId, required this.username});

  final String studentId;
  final String username;

  @override
  bool operator ==(Object other) =>
      other is SaleCandidate && other.studentId == studentId && other.username == username;

  @override
  int get hashCode => Object.hash(studentId, username);
}

/// A listing's sale as its seller sees it.
@immutable
class ListingSale {
  const ListingSale({
    required this.listingId,
    required this.locked,
    this.outcome,
    this.buyerId,
    this.buyerUsername,
    this.markedAt,
  });

  final String listingId;

  /// Null until the seller says.
  final SaleOutcome? outcome;

  /// The student it was sold to; null unless [outcome] is [SaleOutcome.soldToStudent], and once that student is gone.
  final String? buyerId;
  final String? buyerUsername;
  final DateTime? markedAt;

  /// True once the buyer rated the seller for this sale: it can no longer change.
  final bool locked;

  @override
  bool operator ==(Object other) =>
      other is ListingSale &&
      other.listingId == listingId &&
      other.outcome == outcome &&
      other.buyerId == buyerId &&
      other.buyerUsername == buyerUsername &&
      other.markedAt == markedAt &&
      other.locked == locked;

  @override
  int get hashCode => Object.hash(listingId, outcome, buyerId, buyerUsername, markedAt, locked);
}

/// The answer to "who may I name": the students, or why not ([problem] is a NotAllowed or a Failed).
@immutable
class SaleCandidatesAnswer {
  const SaleCandidatesAnswer(this.candidates, {this.unsoldAllowed = false, this.unsoldFrom}) : problem = null;
  const SaleCandidatesAnswer.refused(Outcome this.problem)
      : candidates = const <SaleCandidate>[],
        unsoldAllowed = false,
        unsoldFrom = null;

  final List<SaleCandidate> candidates;
  final Outcome? problem;

  /// A won auction only. True when "It did not sell" would be accepted now: three days have passed since the auction
  /// closed and its winner has not written since.
  final bool unsoldAllowed;

  /// A won auction only: when those three days are over. Null once the winner has answered.
  final DateTime? unsoldFrom;
}

/// The answer to "what did I say became of it": the sale, or why not.
@immutable
class ListingSaleAnswer {
  const ListingSaleAnswer(ListingSale this.sale) : problem = null;
  const ListingSaleAnswer.refused(Outcome this.problem) : sale = null;

  final ListingSale? sale;
  final Outcome? problem;
}

/// The three calls a seller makes about a sale.
abstract interface class ListingSalesApi {
  /// Who the seller may name as the buyer of their listing [listingId]: for a plain listing, each student who chatted
  /// with them about it where both wrote, the most recent chat first; for an auction, its winner once it closed with
  /// one, and nobody before.
  Future<SaleCandidatesAnswer> candidates(String listingId);

  /// What the seller said became of their listing [listingId], and whether it is locked.
  Future<ListingSaleAnswer> sale(String listingId);

  /// Says, or corrects, what became of the listing [listingId] after it was taken down: [buyerId] (one of
  /// [candidates]) with [SaleOutcome.soldToStudent], or one of the other two outcomes without one.
  Future<Outcome> setSale(String listingId, SaleOutcome outcome, {String? buyerId});
}

/// "Sold to dov.brenner", "Sold. No buyer named.", "Did not sell", or "Did it sell?" while nothing was said: the one
/// line under a taken-down listing in My listings. "Sold. No buyer named." is true both when the seller picked
/// "Someone else" and when there was nobody to name and they picked "It sold".
String saleLineWords(ListingSale sale) => switch (sale.outcome) {
      null => 'Did it sell?',
      SaleOutcome.soldToStudent => 'Sold to ${sale.buyerUsername ?? 'a student who is no longer on LCM'}',
      SaleOutcome.soldToSomeoneElse => soldNoBuyerWords,
      SaleOutcome.didNotSell => 'Did not sell',
    };

/// The recorded line for a sale with no buyer named.
const String soldNoBuyerWords = 'Sold. No buyer named.';

/// The line under a locked sale: the buyer rated the seller for it, so it can no longer change. Says why nothing can
/// be changed (there is no Change on its row).
String saleLockedWords(ListingSale sale) =>
    '${sale.buyerUsername ?? 'Your buyer'} rated you for this sale, so it can no longer be\u00A0changed.';

/// The words of a refusal or a failure about a sale, for a sheet or a toast.
String saleProblemWords(Outcome outcome, {String notDone = 'Not saved'}) => switch (outcome) {
      NotAllowed(:final String reason) => reason,
      Invalid(:final Map<String, String> problems) => problems.values.first,
      final Failed failed => failed.sentence(notDone),
      Succeeded() => '',
    };

/// How long after a won auction's end its seller may say it did not sell, if the winner has not answered (the server's
/// three days). The practice copy's; the server build is told the day.
const Duration unsoldAfter = Duration(days: 3);

/// The demo's sentences, the server's own words for the same rules.
const String _notYours = "You can't do that here.";
const String _stillUp = 'Take the listing down first; then say who bought it.';
const String _auctionOnlyWinner =
    'An auction is sold to its winner: the only thing to say is that you handed it over to them.';
const String _pickWhoBought = 'Pick who bought it.';
const String _pickSomeoneWhoWrote = 'Pick a student who wrote with you about this listing.';
const String _onlyWithStudent = 'Name a buyer only when it sold to a student here.';
const String _lockedWords = 'Your buyer has rated you for this sale, so it can no longer be changed.';

/// The DEMO build's answers, in the order the server checks: the demo connection, the listing being the seller's own,
/// then the sale's rules. The chats, the sales and the ratings are this phone's own.
class DemoListingSalesApi implements ListingSalesApi {
  DemoListingSalesApi(this._ref);

  final Ref _ref;

  String get _me => _ref.read(currentStudentProvider).id;

  PracticeAuctions get _auctions => _ref.read(practiceAuctionsProvider.notifier);

  /// The listing [id] if it is the signed-in student's own, in their college.
  Listing? _own(String id) {
    final String tenant = _ref.read(currentTenantIdProvider);
    for (final Listing l in _ref.read(allListingsProvider)) {
      if (l.id == id && l.tenantId == tenant && l.seller.id == _me) return l;
    }
    return null;
  }

  /// How well a listing's title answers a Looking For request's title (0: not at all). The rule is the Bounty
  /// Board's (its strict word rule), which this world may not import: the router hands it in when the app opens
  /// (core/router/app_router.dart), as it hands the dashboard its ways in. Until then nothing answers a request.
  int Function(String requestTitle, String listingTitle) requestRule = _answersNothing;

  static int _answersNothing(String requestTitle, String listingTitle) => 0;

  /// True when [c] is the seller's copy of a chat about [listing] itself, where both wrote.
  bool _aboutListing(Conversation c, Listing listing) =>
      c.ownerId == listing.seller.id &&
      c.subject.kind == ChatSubjectKind.item &&
      c.subject.id == listing.id &&
      _bothWrote(c);

  /// True when [c] is the seller's copy of a chat through the Looking For request of the student they wrote with
  /// (the second way a buyer and a seller meet: the student asked, the seller's listing answers it, and the seller
  /// messaged them from the request), where both wrote. The request is matched by its title when the chat began.
  bool _throughRequest(Conversation c, Listing listing) =>
      c.ownerId == listing.seller.id &&
      c.subject.kind == ChatSubjectKind.lookingFor &&
      c.subject.ownerId == c.peerId &&
      _bothWrote(c) &&
      requestRule(c.subject.title, listing.title) > 0;

  static bool _bothWrote(Conversation c) =>
      c.messages.any((m) => m.senderId == c.ownerId) && c.messages.any((m) => m.senderId == c.peerId);

  /// The students the seller may name as the buyer of [listing]: everyone who chatted with them about it, and
  /// everyone whose Looking For request it answers and who chatted with them through that request, both writing in
  /// either case; each student once, the most recent chat first (the server's rule, ratings_service.dart). An auction
  /// names its winner only (practice_auctions.dart), and nobody before it has ended or when nobody bid.
  List<SaleCandidate> _candidatesOf(Listing listing) {
    if (listing.auction != null) {
      final String? winner = _winnerOf(listing);
      return <SaleCandidate>[
        if (winner != null) SaleCandidate(studentId: winner, username: _auctions.usernameOf(winner) ?? winner),
      ];
    }
    final List<Conversation> chats = <Conversation>[
      for (final Conversation c in _ref.read(messagesStoreProvider))
        if (_aboutListing(c, listing) || _throughRequest(c, listing)) c,
    ]..sort((Conversation a, Conversation b) => b.lastActivity.compareTo(a.lastActivity));
    final Set<String> seen = <String>{};
    return <SaleCandidate>[
      for (final Conversation c in chats)
        if (seen.add(c.peerId)) SaleCandidate(studentId: c.peerId, username: _usernameOf(c.peerId, c.peerName)),
    ];
  }

  static String _usernameOf(String id, String fallback) => demoPersonById(id)?.username ?? fallback;

  /// Who won [listing]'s auction; null while it runs, when nobody bid, and for a listing that takes no bids.
  String? _winnerOf(Listing listing) =>
      listing.auction == null ? null : _auctions.winnerIdOf(listing.id);

  /// When [auction]'s seller may say it did not sell: three days after its end.
  static DateTime _unsoldFrom(Auction auction) => auction.endsAt.add(unsoldAfter);

  bool _unsoldAllowed(Auction auction) => !_ref.read(listingsClockProvider)().isBefore(_unsoldFrom(auction));

  ListingSale _saleOf(Listing listing) {
    final SaleRecord? record = _ref.read(demoSalesProvider.notifier).of(listing.id);
    final String? buyer = record?.buyerId;
    return ListingSale(
      listingId: listing.id,
      outcome: record?.outcome,
      buyerId: buyer,
      buyerUsername: buyer == null ? null : _usernameOf(buyer, buyer),
      markedAt: record?.markedAt,
      locked: _locked(listing),
    );
  }

  bool _locked(Listing listing) =>
      saleRatingIn(_ref.read(ratingsStoreProvider), sellerId: listing.seller.id, listingId: listing.id) != null;

  @override
  Future<SaleCandidatesAnswer> candidates(String listingId) async {
    final Failed? down = demoNetworkFailure(_ref.read(demoConnectionProvider));
    if (down != null) return SaleCandidatesAnswer.refused(down);
    final Listing? listing = _own(listingId);
    if (listing == null) return const SaleCandidatesAnswer.refused(NotAllowed(_notYours));
    final Auction? auction = listing.auction;
    if (auction == null || _winnerOf(listing) == null) return SaleCandidatesAnswer(_candidatesOf(listing));
    // A won auction. Its winner is made up and never writes back, so only the three days decide.
    return SaleCandidatesAnswer(
      _candidatesOf(listing),
      unsoldAllowed: _unsoldAllowed(auction) && !_locked(listing),
      unsoldFrom: _unsoldFrom(auction),
    );
  }

  @override
  Future<ListingSaleAnswer> sale(String listingId) async {
    final Failed? down = demoNetworkFailure(_ref.read(demoConnectionProvider));
    if (down != null) return ListingSaleAnswer.refused(down);
    final Listing? listing = _own(listingId);
    if (listing == null) return const ListingSaleAnswer.refused(NotAllowed(_notYours));
    return ListingSaleAnswer(_saleOf(listing));
  }

  @override
  Future<Outcome> setSale(String listingId, SaleOutcome outcome, {String? buyerId}) async {
    final Failed? down = demoNetworkFailure(_ref.read(demoConnectionProvider));
    if (down != null) return down;
    final Listing? listing = _own(listingId);
    if (listing == null) return const NotAllowed(_notYours);
    if (listing.isAvailable) return const NotAllowed(_stillUp);
    final bool toStudent = outcome == SaleOutcome.soldToStudent;
    if (toStudent && buyerId == null) return const Invalid(<String, String>{saleBuyerField: _pickWhoBought});
    if (!toStudent && buyerId != null) return const Invalid(<String, String>{saleBuyerField: _onlyWithStudent});
    final Auction? auction = listing.auction;
    // A won auction may also be marked as not sold, once the three days have passed.
    final bool unsold = outcome == SaleOutcome.didNotSell && _winnerOf(listing) != null;
    if (auction != null && !toStudent && !unsold) return const NotAllowed(_auctionOnlyWinner);
    if (toStudent && !_candidatesOf(listing).any((SaleCandidate c) => c.studentId == buyerId)) {
      return const Invalid(<String, String>{saleBuyerField: _pickSomeoneWhoWrote});
    }
    final DemoSalesStore sales = _ref.read(demoSalesProvider.notifier);
    final SaleRecord? before = sales.of(listingId);
    if (before != null && before.outcome == outcome && before.buyerId == buyerId) return const Succeeded();
    if (_locked(listing)) return const NotAllowed(_lockedWords);
    if (auction != null && unsold && !_unsoldAllowed(auction)) return const NotAllowed(unsoldTooEarlyWords);
    final NotificationsStore notes = _ref.read(notificationsStoreProvider.notifier);
    final String? earlier = before?.buyerId;
    // A student who is no longer the buyer loses their ask.
    if (earlier != null && earlier != buyerId) notes.dropSaleAsk(studentId: earlier, listingId: listingId);
    sales.put(
      SaleRecord(
        listingId: listingId,
        title: displayTitle(listing),
        sellerId: listing.seller.id,
        sellerName: listing.seller.name,
        outcome: outcome,
        buyerId: buyerId,
        markedAt: _ref.read(listingsClockProvider)(),
        viaChatId: buyerId == null ? null : _chatsWith(listing, buyerId).viaRequest,
        byAuction: auction != null,
      ),
    );
    if (buyerId != null && buyerId != earlier) _ask(listing, buyerId);
    return const Succeeded();
  }

  /// The seller's chats with [buyerId] that make them a buyer of [listing]: about the listing itself, and through
  /// [buyerId]'s Looking For request. A sale is recorded as made through the request ([SaleRecord.viaChatId]) only
  /// when there is no chat about the listing, as the server keeps sale_via_post_id.
  ({String? aboutListing, String? viaRequest}) _chatsWith(Listing listing, String buyerId) {
    String? aboutListing;
    String? viaRequest;
    for (final Conversation c in _ref.read(messagesStoreProvider)) {
      if (c.peerId != buyerId) continue;
      if (c.ownerId == listing.seller.id && c.subject.kind == ChatSubjectKind.item && c.subject.id == listing.id) {
        aboutListing = c.id;
      } else if (_throughRequest(c, listing)) {
        viaRequest = c.id;
      }
    }
    return (aboutListing: aboutListing, viaRequest: aboutListing == null ? viaRequest : null);
  }

  /// Asks [buyerId] once to rate the seller of [listing], in their chat about it. Not when staff removed their rating
  /// of this seller, and not twice.
  void _ask(Listing listing, String buyerId) {
    if (_ref.read(ratingsStoreProvider.notifier).isRemoved(buyerId, listing.seller.id)) return;
    // The chat about the listing; else the chat through the buyer's request, where they met.
    final ({String? aboutListing, String? viaRequest}) chats = _chatsWith(listing, buyerId);
    final String? chat = chats.aboutListing ?? chats.viaRequest;
    if (chat == null) return;
    _ref.read(notificationsStoreProvider.notifier).saleRatingAsk(
          studentId: buyerId,
          sellerName: listing.seller.name,
          title: displayTitle(listing),
          conversationId: chat,
          listingId: listing.id,
        );
  }
}

/// The app's one [ListingSalesApi]: the demo's, or in the server build the real one.
final Provider<ListingSalesApi> listingSalesApiProvider = Provider<ListingSalesApi>(
  (Ref ref) => usesServer ? ServerpodListingSalesApi(ref.watch(apiClientProvider).listings) : DemoListingSalesApi(ref),
);

/// Changes whenever a sale may have changed on this phone (a sale said, a rating given), so My listings reads its
/// lines again. In the server build it never changes: a line reads again after its own write.
final Provider<Object?> listingSalesChangedProvider = Provider<Object?>(
  (Ref ref) => usesServer ? null : (ref.watch(demoSalesProvider), ref.watch(ratingsStoreProvider)),
);
