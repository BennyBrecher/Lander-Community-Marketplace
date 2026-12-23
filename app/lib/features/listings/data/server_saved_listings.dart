// Bookmarked listings in the SERVER build: the ids come from the server (getMyBookmarkIds), a tap is sent to it
// (setBookmark; SavedListingIds in listings_providers.dart), and the Items tab of Bookmarks is the server's list
// (listMyBookmarks). The demo build keeps its bookmarks on the phone and never comes here.
//
// A tap shows at once. If the server refuses it, or cannot be reached, the mark goes back the way it was and
// [savedListingTroubleProvider] says why, for the page to show. The server tells the seller of a newly bookmarked
// listing itself, so the demo build's made-up notice is not raised here. The businesses keep their own bookmarks the
// same way, in their own world (AGENTS.md rule 7).
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_bookmarks.dart';
import '../../../core/demo/outcome.dart';
import '../../auth/data/session.dart';
import 'listing.dart';
import 'listings_providers.dart';
import 'server_listings.dart';
import 'serverpod_listings_api.dart';

/// The last bookmark change the server refused or never got, or null. A page that shows bookmarks listens and says
/// the sentence (the mark has already gone back).
class SavedListingTrouble extends Notifier<BookmarkTrouble?> {
  int _count = 0;

  @override
  BookmarkTrouble? build() {
    ref.watch(signedInStudentIdProvider);
    return null;
  }

  void report(String sentence) => state = BookmarkTrouble(sentence, ++_count);
}

final NotifierProvider<SavedListingTrouble, BookmarkTrouble?> savedListingTroubleProvider =
    NotifierProvider<SavedListingTrouble, BookmarkTrouble?>(SavedListingTrouble.new);

/// One bookmark as the app keeps it: the listing's short row, taken down (with its days) when it was taken down but
/// is still kept. The app counts [bookmarkWindow] days from Listing.removedAt; the server says when it deletes the
/// listing (deleteAfter, set by the Rules page), so removedAt is worked back from that and the days left are the
/// server's own.
Listing? listingFromBookmark(api.BookmarkEntry entry, String tenantId) {
  final api.ListingCard? card = entry.listing;
  if (card == null) return null;
  final Listing row = listingFromCard(card, tenantId);
  if (entry.available && row.isAvailable) return row;
  final DateTime? deleteAfter = entry.deleteAfter;
  return row.copyWith(
    status: ListingStatus.unbrowsable,
    removedAt: deleteAfter == null ? DateTime.now() : deleteAfter.toLocal().subtract(bookmarkWindow),
  );
}

/// Where the Items tab's list stands.
@immutable
class SavedListingsState {
  const SavedListingsState({this.loading = false, this.failure});

  /// True until the first answer.
  final bool loading;

  /// Why the last fetch did not get through, or null.
  final Failed? failure;

  @override
  bool operator ==(Object other) => other is SavedListingsState && other.loading == loading && other.failure == failure;

  @override
  int get hashCode => Object.hash(loading, failure);
}

/// The server's list of the student's bookmarked listings, fetched when the Items tab (or anything reading it) first
/// asks, again when the app comes back to the front, and on [refresh]. Each one is kept with the listings the app
/// holds (ServerListings.hold), so its page opens at once and a bookmarked listing older than Home's newest still
/// shows.
class ServerSavedListings extends Notifier<SavedListingsState> {
  int _round = 0;

  @override
  SavedListingsState build() {
    final int round = ++_round;
    final String? student = ref.watch(signedInStudentIdProvider);
    ref.watch(browsingCollegeNameProvider);
    if (student == null) return const SavedListingsState();
    final AppLifecycleListener lifecycle = AppLifecycleListener(onResume: () => unawaited(refresh()));
    ref.onDispose(lifecycle.dispose);
    unawaited(Future<void>.microtask(() => _fetch(round)));
    return const SavedListingsState(loading: true);
  }

  /// Fetches the list again.
  Future<void> refresh() => _fetch(_round);

  Future<void> _fetch(int round) async {
    if (!ref.mounted) return;
    final List<api.BookmarkEntry>? entries = await allBookmarks(ref.read(bookmarksApiProvider), BookmarkKind.listing);
    if (!ref.mounted || round != _round) return;
    if (entries == null) {
      state = const SavedListingsState(failure: Failed(FailureReason.serviceDown));
      return;
    }
    final String tenant = ref.read(currentTenantIdProvider);
    ref.read(serverListingsProvider.notifier).hold(<Listing>[
      for (final api.BookmarkEntry e in entries) ?listingFromBookmark(e, tenant),
    ]);
    state = const SavedListingsState();
  }
}

final NotifierProvider<ServerSavedListings, SavedListingsState> serverSavedListingsProvider =
    NotifierProvider<ServerSavedListings, SavedListingsState>(ServerSavedListings.new);
