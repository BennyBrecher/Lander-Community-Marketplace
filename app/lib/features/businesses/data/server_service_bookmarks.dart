// Bookmarked services in the SERVER build: the ids come from the server (getMyBookmarkIds), a tap is sent to it
// (setBookmark), and the Services tab of Bookmarks is the server's list (listMyBookmarks). The practice copy keeps its
// bookmarks on the phone (businesses_providers.dart, BookmarkedBusinessIds) and never comes here.
//
// A tap shows at once (the mark fills or empties before the server answers). If the server refuses it, or cannot be
// reached, the mark goes back the way it was and [serviceBookmarkTroubleProvider] says why, for the page to show.
// The server tells the owner of a newly bookmarked service itself, so the practice copy's made-up notice is not raised
// here. The listings keep their own bookmarks the same way, in their own world (AGENTS.md rule 7).
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_bookmarks.dart';
import '../../../core/demo/outcome.dart';
import '../../auth/data/session.dart';
import 'business.dart';
import 'businesses_providers.dart';
import 'server_services.dart';
import 'serverpod_services.dart';

/// The last bookmark change the server refused or never got, or null. A page that shows bookmarks listens and says
/// the sentence (the mark has already gone back).
class ServiceBookmarkTrouble extends Notifier<BookmarkTrouble?> {
  int _count = 0;

  @override
  BookmarkTrouble? build() {
    ref.watch(signedInStudentIdProvider);
    return null;
  }

  void report(String sentence) => state = BookmarkTrouble(sentence, ++_count);
}

final NotifierProvider<ServiceBookmarkTrouble, BookmarkTrouble?> serviceBookmarkTroubleProvider =
    NotifierProvider<ServiceBookmarkTrouble, BookmarkTrouble?>(ServiceBookmarkTrouble.new);

/// Where the Services tab's list stands.
@immutable
class ServiceBookmarksState {
  const ServiceBookmarksState({this.loading = false, this.failure});

  /// True until the first answer.
  final bool loading;

  /// Why the last fetch did not get through, or null.
  final Failed? failure;

  @override
  bool operator ==(Object other) =>
      other is ServiceBookmarksState && other.loading == loading && other.failure == failure;

  @override
  int get hashCode => Object.hash(loading, failure);
}

/// One bookmark as the app keeps it: the service's card, marked Unlisted (with its days) when it was taken down but
/// is still kept.
ServiceRecord? serviceFromBookmark(api.BookmarkEntry entry) {
  final api.ServiceCard? card = entry.service;
  if (card == null) return null;
  final ServiceRecord record = serviceFromCard(card, deleteAfter: entry.deleteAfter);
  if (entry.available || record.status == BusinessStatus.unlisted) return record;
  // Taken down but still kept, whatever the card says: it shows covered, with the days the server keeps it.
  return ServiceRecord(
    id: record.id,
    name: record.name,
    categoryId: record.categoryId,
    description: record.description,
    priceNote: record.priceNote,
    hours: record.hours,
    area: record.area,
    ownerId: record.ownerId,
    ownerName: record.ownerName,
    status: BusinessStatus.unlisted,
    createdAt: record.createdAt,
    rating: record.rating,
    unlistedAt: bookmarkWindowStart(deleteAfter: entry.deleteAfter) ?? DateTime.now(),
  );
}

/// The server's list of the student's bookmarked services, fetched when the Services tab (or anything reading it)
/// first asks, again when the app comes back to the front, and on [refresh]. Each one is kept with the other services
/// the app holds (server_services.dart), so its page opens at once.
class ServerServiceBookmarks extends Notifier<ServiceBookmarksState> {
  int _round = 0;

  @override
  ServiceBookmarksState build() {
    final int round = ++_round;
    final String? student = ref.watch(signedInStudentIdProvider);
    ref.watch(browsingCollegeNameProvider);
    if (student == null) return const ServiceBookmarksState();
    final AppLifecycleListener lifecycle = AppLifecycleListener(onResume: () => unawaited(refresh()));
    ref.onDispose(lifecycle.dispose);
    unawaited(Future<void>.microtask(() => _fetch(round)));
    return const ServiceBookmarksState(loading: true);
  }

  /// Fetches the list again.
  Future<void> refresh() => _fetch(_round);

  Future<void> _fetch(int round) async {
    if (!ref.mounted) return;
    final List<api.BookmarkEntry>? entries = await allBookmarks(ref.read(bookmarksApiProvider), BookmarkKind.service);
    if (!ref.mounted || round != _round) return;
    if (entries == null) {
      state = const ServiceBookmarksState(failure: Failed(FailureReason.serviceDown));
      return;
    }
    ref.read(serverServicesProvider.notifier).hold(<ServiceRecord>[
      for (final api.BookmarkEntry e in entries) ?serviceFromBookmark(e),
    ]);
    state = const ServiceBookmarksState();
  }
}

final NotifierProvider<ServerServiceBookmarks, ServiceBookmarksState> serverServiceBookmarksProvider =
    NotifierProvider<ServerServiceBookmarks, ServiceBookmarksState>(ServerServiceBookmarks.new);

/// The bookmarked services the student can still open, oldest bookmark first, as the practice copy orders them: the
/// ones bookmarked now, as the app holds them. A taken-down one stays for its days, covered; after that it is gone.
final Provider<List<Business>> serverBookmarkedBusinessesProvider = Provider<List<Business>>((Ref ref) {
  ref.watch(serverServiceBookmarksProvider);
  final Set<String> ids = ref.watch(bookmarkedBusinessIdsProvider);
  final Map<String, Business> byId = ref.watch(serverBusinessesByIdProvider);
  final DateTime now = ref.watch(servicesNowProvider);
  return List<Business>.unmodifiable(<Business>[
    for (final String id in ids)
      if (byId[id] case final Business b?)
        if ((b.isAvailable || b.status == BusinessStatus.unlisted) && !b.isPurgedAt(now)) b,
  ]);
});
