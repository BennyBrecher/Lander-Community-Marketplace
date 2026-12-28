// Home's first row in the SERVER build: LCM's server chooses it for the signed-in student (recommendedListings), from
// what they looked at, saved, asked about and bid on, or, for a student it does not know yet, from what is new and
// popular. The practice copy never comes here: it keeps its own rule (home_feed.dart).
//
// WHEN IT IS ASKED ([recommendedOnHomeProvider]): each time Home comes to the front. That is at sign-in, when the page
// is loaded again, and when the student comes back to Home from another tab or from a page over it. Not on the
// 30-second beat of Home's other listings: opening a listing changes the scores, so the row would move under a student
// who is reading it.
//
// WHEN IT DOES NOT COME, for any reason at all, nothing is said and Home works the row out itself, as it did before
// this call existed ([ListingsApi.recommended]). While a new answer is on its way, the row before it stays.
//
// "SEE ALL" ([recommendedInFullProvider]) asks for a longer row, [recommendationsInFull] cards, and no more. That
// longer row is dropped when its page closes.
//
// The answers are kept with the listings the app has fetched ([ServerListings.askRecommended]), so another student
// signing in, or a developer browsing another college, starts from none. The row shown is always read back through the
// same door as every other row of Home ([shownRow], browsableListingsProvider): an auction that ends, or a listing
// taken down, while Home is open leaves this row as it leaves the others.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../auth/data/session.dart';
import 'home_feed.dart';
import 'listing.dart';
import 'server_listings.dart';

/// Home watches this while it is in front (its own tab chosen and no page over it), so it starts each time Home comes
/// to the front, and asks once as it starts (the top of this file). Home stays in front when another student signs in
/// or a developer browses another college: it starts again then too. It does nothing in the practice copy.
final Provider<void> recommendedOnHomeProvider = Provider.autoDispose<void>((Ref ref) {
  if (!usesServer) return;
  ref.watch(signedInStudentIdProvider);
  ref.watch(browsingCollegeNameProvider);
  // After this provider is built: a provider may not change another while it is being built.
  unawaited(Future<void>.microtask(() {
    if (ref.mounted) unawaited(ref.read(serverListingsProvider.notifier).askRecommended());
  }));
});

/// The page behind "See all" on the first row watches this while it is open: it asks for the longer row as it starts,
/// and lets go of it when the page closes. It does nothing in the practice copy.
final Provider<void> recommendedInFullProvider = Provider.autoDispose<void>((Ref ref) {
  if (!usesServer) return;
  ref.watch(signedInStudentIdProvider);
  ref.watch(browsingCollegeNameProvider);
  final ServerListings store = ref.read(serverListingsProvider.notifier);
  // Neither is done while a provider is being built or let go: a provider may not change another then.
  unawaited(Future<void>.microtask(() {
    if (ref.mounted) unawaited(store.askRecommended(inFull: true));
  }));
  ref.onDispose(() => unawaited(Future<void>.microtask(store.dropRecommendedInFull)));
});

/// [row] as it can be shown now: its cards that are in [browsable] (browsableListingsProvider), in the server's order,
/// each as the app holds it (a listing opened since is known in full). Null when there is none to show, and the app's
/// own row stands instead.
RecommendedRow? shownRow(RecommendedRow? row, List<Listing> browsable) {
  if (row == null) return null;
  final Map<String, Listing> up = <String, Listing>{for (final Listing l in browsable) l.id: l};
  final List<Listing> shown = <Listing>[for (final Listing l in row.listings) ?up[l.id]];
  return shown.isEmpty ? null : RecommendedRow(listings: shown, personal: row.personal);
}
