// The Items tab of Bookmarks: the listings whose ids the student bookmarked, how they are sorted, and the words that
// sum them up. Listings only; the Services tab is the businesses world's own (AGENTS.md rule 7;
// data_boundary_test.dart checks). Moved here from features/saved/data/saved_listings.dart in slice 3, when Bookmarks
// became a frame with two tabs (docs/srs-conformance-plan.md, section 2.3); the names inside still say "saved".
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import 'listing.dart';
import 'listings_providers.dart';
import 'server_saved_listings.dart';

/// The saved listings, in the order they were saved (oldest first). A listing its seller deleted stays here for its
/// 30-day window, marked as no longer available (SRS 3.2); after that, or when the id belongs to no listing of the
/// student's college, it is skipped without a trace.
///
/// The server build: the server's list of the student's bookmarked listings (listMyBookmarks; server_saved_listings
/// .dart), a taken-down one inside its days included, cut to the bookmarks the student has now, so a removal shows at
/// once. Watching this is what fetches that list.
final Provider<List<Listing>> savedListingsProvider = Provider<List<Listing>>((Ref ref) {
  if (usesServer) ref.watch(serverSavedListingsProvider);
  final Set<String> ids = ref.watch(savedListingIdsProvider);
  final List<Listing> all = ref.watch(openableListingsProvider);
  final Map<String, Listing> byId = <String, Listing>{for (final Listing l in all) l.id: l};
  // `?byId[id]` adds the listing only when the lookup found one (it is null for an id that no longer exists).
  return <Listing>[for (final String id in ids) ?byId[id]];
});

/// The three orders the Saved page offers (spec 4.10).
enum SavedSort {
  /// Newest saved first.
  recent('Recent'),

  /// Live auctions first, the one closing soonest at the top; then everything else, newest saved first.
  endingSoon('Ending soon'),

  /// Cheapest first. An auction counts at its current bid.
  price('Price');

  const SavedSort(this.label);

  final String label;
}

/// The order the student picked. Recent until they pick another; not remembered between launches (a sort is a
/// way of looking, not a setting).
class SavedSortChoice extends Notifier<SavedSort> {
  @override
  SavedSort build() => SavedSort.recent;

  void choose(SavedSort sort) => state = sort;
}

final NotifierProvider<SavedSortChoice, SavedSort> savedSortProvider =
    NotifierProvider<SavedSortChoice, SavedSort>(SavedSortChoice.new);

/// [saved] (in saving order, oldest first) put in [sort] order. A plain function so a test needs no screen.
List<Listing> sortSaved(List<Listing> saved, SavedSort sort, {required DateTime now}) {
  // Newest saved first is the starting point of every order, and the tie-break of the other two.
  final List<Listing> recent = saved.reversed.toList();
  final Map<String, int> rank = <String, int>{for (int i = 0; i < recent.length; i++) recent[i].id: i};
  int byRecent(Listing a, Listing b) => rank[a.id]!.compareTo(rank[b.id]!);

  switch (sort) {
    case SavedSort.recent:
      break;
    case SavedSort.endingSoon:
      // Dart's sort is not stable, so the tie-break is written out as the last comparison.
      recent.sort((Listing a, Listing b) {
        final DateTime? endA = liveAuctionEnd(a, now);
        final DateTime? endB = liveAuctionEnd(b, now);
        if (endA != null && endB != null) return endA.compareTo(endB);
        if (endA != null) return -1;
        if (endB != null) return 1;
        return byRecent(a, b);
      });
    case SavedSort.price:
      recent.sort((Listing a, Listing b) {
        final int byPrice = a.currentPrice.compareTo(b.currentPrice);
        return byPrice != 0 ? byPrice : byRecent(a, b);
      });
  }
  return List<Listing>.unmodifiable(recent);
}

/// When [listing]'s auction closes, or null when it is not an auction, has already ended at [now], or was deleted
/// by its seller (a deleted auction takes no bids, so it is not one "you are watching").
DateTime? liveAuctionEnd(Listing listing, DateTime now) {
  final Auction? auction = listing.auction;
  if (auction == null || !auction.isLiveAt(now) || !listing.isAvailable) return null;
  return auction.endsAt;
}

/// The line at the top of the page: "6 bookmarked · 2 are auctions". Counts only live auctions, because an ended
/// one is no longer something you are watching. With none: "6 bookmarked".
String savedSummary(int saved, int liveAuctions) {
  final String head = '$saved bookmarked';
  if (liveAuctions == 0) return head;
  if (liveAuctions == 1) return '$head · 1 is an auction';
  return '$head · $liveAuctions are auctions';
}

/// What the Saved page shows: the two sections, cut from the saved listings in the chosen order, and the summary
/// line. Rebuilt when a listing is saved or removed, when the sort changes, and when the shared minute clock
/// ticks (an auction can end and move from the first section to the second).
final Provider<SavedPage> savedPageProvider = Provider<SavedPage>((Ref ref) {
  final DateTime now = ref.watch(listingsNowProvider);
  final List<Listing> sorted = sortSaved(ref.watch(savedListingsProvider), ref.watch(savedSortProvider), now: now);
  final List<Listing> auctions = <Listing>[for (final Listing l in sorted) if (liveAuctionEnd(l, now) != null) l];
  final List<Listing> others = <Listing>[for (final Listing l in sorted) if (liveAuctionEnd(l, now) == null) l];
  return SavedPage(
    auctions: List<Listing>.unmodifiable(auctions),
    others: List<Listing>.unmodifiable(others),
    summary: savedSummary(sorted.length, auctions.length),
  );
});

/// Value-equal (it has its own `==` and `hashCode`), like every model a provider hands out: the shared clock ticks
/// once a minute, this page is rebuilt on every tick, and Riverpod only tells the Saved screen to redraw when the
/// new page is NOT `==` the old one. Without these two, a rebuilt page with the same listings would count as
/// "changed" (Dart would compare by identity) and the Saved tab would redraw every minute for nothing.
@immutable
class SavedPage {
  const SavedPage({required this.auctions, required this.others, required this.summary});

  /// "Auctions you are watching": saved auctions still taking bids.
  final List<Listing> auctions;

  /// "Everything else": fixed-price items, free things, auctions that have ended, and listings no longer available.
  final List<Listing> others;

  final String summary;

  bool get isEmpty => auctions.isEmpty && others.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is SavedPage &&
      listEquals(other.auctions, auctions) &&
      listEquals(other.others, others) &&
      other.summary == summary;

  @override
  int get hashCode => Object.hash(Object.hashAll(auctions), Object.hashAll(others), summary);
}
