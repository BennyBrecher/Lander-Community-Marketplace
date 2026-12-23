// The server build's bookmark calls (SDD table T-api, "Bookmarks"), shared by both worlds: turning a bookmark on or
// off, the ids of everything the student bookmarked, and one page of their bookmarks of one kind.
//
// It lives in core because both worlds bookmark, and neither may import the other (AGENTS.md rule 7). It knows
// nothing about a listing or a service: it hands each world the server's own cards (api.ListingCard, api.ServiceCard)
// and that world turns them into its own shapes. The bookmarked ids stay each world's own: the listings keep theirs
// (SavedListingIds, features/listings/data/listings_providers.dart), the businesses theirs (BookmarkedBusinessIds,
// features/businesses/data/businesses_providers.dart); each holds a [BookmarkSync] of its own kind for the server's
// half, and keeps its own list of bookmarked cards (server_saved_listings.dart, server_service_bookmarks.dart).
//
// [bookmarksApiProvider] picks the real one through the app's one Serverpod client; a test hands in a fake by
// overriding it. The demo build never reads it: its bookmarks are kept on the phone.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../demo/outcome.dart';
import 'api_client.dart';
import 'server_outcome.dart';

/// How many bookmarks one page asks for: the most the server gives.
const int bookmarksPageSize = 50;

/// How many pages a Bookmarks tab loads at most: 200 bookmarks of one kind. A student with more sees the newest 200.
const int bookmarksMostPages = 4;

/// What a bookmark points at, in the app's words.
enum BookmarkKind { listing, service }

/// The ids of everything the student bookmarked, newest bookmark first, as the app writes ids (text).
@immutable
class BookmarkIds {
  const BookmarkIds({required this.listingIds, required this.serviceIds});

  final List<String> listingIds;
  final List<String> serviceIds;
}

/// One page of bookmarks of one kind, newest first, or why it did not load.
@immutable
class BookmarkPage {
  const BookmarkPage.page(List<api.BookmarkEntry> this.entries, {this.nextCursor}) : failure = null;
  const BookmarkPage.failed(Failed this.failure)
      : entries = null,
        nextCursor = null;

  final List<api.BookmarkEntry>? entries;

  /// Where the next page starts; null on the last page.
  final String? nextCursor;
  final Failed? failure;
}

abstract interface class BookmarksApi {
  /// getMyBookmarkIds. Null: the request did not get through, or was refused.
  Future<BookmarkIds?> ids();

  /// setBookmark: [on] true bookmarks the [kind] [id], false takes the bookmark away. Safe to send again.
  Future<Outcome> set(BookmarkKind kind, String id, {required bool on});

  /// listMyBookmarks: one page of [kind], [cursor] from the page before (null for the first).
  Future<BookmarkPage> page(BookmarkKind kind, {String? cursor});
}

/// The app's one [BookmarksApi]: in the server build the real one; reading it in the demo build is a mistake.
final Provider<BookmarksApi> bookmarksApiProvider =
    Provider<BookmarksApi>((Ref ref) => ServerpodBookmarksApi(ref.watch(apiClientProvider).bookmarks));

/// The sentence for a bookmark the server would not change, when it gave none.
const String bookmarkNotChangedWords = 'The bookmark did not change. Try again.';

class ServerpodBookmarksApi implements BookmarksApi {
  /// [_bookmarks] is the generated client's Bookmarks endpoint (`client.bookmarks`): the only part of the client
  /// this needs, which also lets a test stand in for it.
  const ServerpodBookmarksApi(this._bookmarks);

  final api.EndpointBookmarks _bookmarks;

  static api.BookmarkTargetKind _kind(BookmarkKind kind) => switch (kind) {
        BookmarkKind.listing => api.BookmarkTargetKind.listing,
        BookmarkKind.service => api.BookmarkTargetKind.service,
      };

  @override
  Future<BookmarkIds?> ids() async {
    try {
      final api.BookmarkIdsResult result = await _bookmarks.getMyBookmarkIds();
      if (outcomeFrom(result.outcome) is! Succeeded) return null;
      return BookmarkIds(
        listingIds: <String>[for (final int id in result.listingIds) '$id'],
        serviceIds: <String>[for (final int id in result.serviceIds) '$id'],
      );
    } on Object catch (error) {
      failureFromError(error); // reported to the maintenance notice
      return null;
    }
  }

  @override
  Future<Outcome> set(BookmarkKind kind, String id, {required bool on}) async {
    final int? number = int.tryParse(id);
    if (number == null) return const NotAllowed(bookmarkNotChangedWords);
    try {
      return outcomeFrom((await _bookmarks.setBookmark(_kind(kind), number, on)).outcome);
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  @override
  Future<BookmarkPage> page(BookmarkKind kind, {String? cursor}) async {
    try {
      final api.MyBookmarksResult result =
          await _bookmarks.listMyBookmarks(_kind(kind), cursor: cursor, pageSize: bookmarksPageSize);
      return switch (outcomeFrom(result.outcome)) {
        Succeeded() => BookmarkPage.page(result.items, nextCursor: result.nextCursor),
        final Failed failed => BookmarkPage.failed(failed),
        // Refused (signed out, onboarding not finished): to the tab it is a list that did not load.
        Invalid() || NotAllowed() => const BookmarkPage.failed(Failed(FailureReason.serviceDown)),
      };
    } on Object catch (error) {
      return BookmarkPage.failed(failureFromError(error));
    }
  }
}

/// Every page of [kind], newest bookmark first, up to [bookmarksMostPages] pages. Null when the first page did not
/// load; a later page that fails keeps what came before it.
Future<List<api.BookmarkEntry>?> allBookmarks(BookmarksApi bookmarks, BookmarkKind kind) async {
  final List<api.BookmarkEntry> found = <api.BookmarkEntry>[];
  String? cursor;
  for (int page = 0; page < bookmarksMostPages; page += 1) {
    final BookmarkPage answer = await bookmarks.page(kind, cursor: cursor);
    final List<api.BookmarkEntry>? entries = answer.entries;
    if (entries == null) return page == 0 ? null : found;
    found.addAll(entries);
    cursor = answer.nextCursor;
    if (cursor == null) break;
  }
  return found;
}

/// A bookmark change the server refused or never got, for the page to say: the sentence, and a number that grows
/// with every such change, so two refusals in a row with the same words still count as two.
@immutable
class BookmarkTrouble {
  const BookmarkTrouble(this.sentence, this.count);

  final String sentence;
  final int count;

  @override
  bool operator ==(Object other) => other is BookmarkTrouble && other.sentence == sentence && other.count == count;

  @override
  int get hashCode => Object.hash(sentence, count);
}

/// The sentence a refused or failed bookmark change is said with.
String bookmarkTroubleWords(Outcome outcome, {required bool on}) => switch (outcome) {
      NotAllowed(:final String reason) => reason,
      Invalid(:final Map<String, String> problems) => problems.values.first,
      // Nothing was typed, so the sentence speaks of no entries kept.
      final Failed failed => failed.confirmSentence(on ? 'Not bookmarked' : 'Bookmark not removed'),
      Succeeded() => '',
    };

/// The server half of a world's bookmarked ids (the listings' SavedListingIds, the businesses'
/// BookmarkedBusinessIds): the fetch of the ids of [kind], and each tap sent to the server.
///
/// A tap shows at once: the world's list has already changed when [send] is called. If the server refuses the tap or
/// cannot be reached, and no newer tap on the same thing has been made since, the mark goes back and [send]'s
/// `onTrouble` gets the sentence to say.
class BookmarkSync {
  BookmarkSync(this.kind);

  final BookmarkKind kind;

  /// Counts the starts (a student signing in or out), so an answer for an earlier student is dropped.
  int _round = 0;

  /// The last tap on each id, numbered, so only the answer to the newest tap can put a mark back.
  final Map<String, int> _taps = <String, int>{};

  /// Taps made before the ids arrived, by id: true bookmarked, false removed. They are laid over the ids.
  final Map<String, bool> _early = <String, bool>{};
  bool _loaded = false;

  /// Starts again for [student] (nobody: null), and fetches their ids; [onIds] receives them, oldest bookmark first
  /// (the order the practice copy keeps). Returns the ids to show until then: none.
  Set<String> start(Ref ref, String? student, {required void Function(Set<String> ids) onIds}) {
    final int round = ++_round;
    _taps.clear();
    _early.clear();
    _loaded = false;
    if (student == null) return const <String>{};
    unawaited(Future<void>.microtask(() async {
      final BookmarkIds? ids = await ref.read(bookmarksApiProvider).ids();
      if (!ref.mounted || round != _round || ids == null) return;
      _loaded = true;
      final List<String> fetched = switch (kind) {
        BookmarkKind.listing => ids.listingIds,
        BookmarkKind.service => ids.serviceIds,
      };
      final Set<String> next = <String>{...fetched.reversed};
      for (final MapEntry<String, bool> tap in _early.entries) {
        if (tap.value) {
          next.add(tap.key);
        } else {
          next.remove(tap.key);
        }
      }
      _early.clear();
      onIds(Set<String>.unmodifiable(next));
    }));
    return const <String>{};
  }

  /// Sends the tap that just changed the mark of [id] to [on]. If the server refuses it or cannot be reached, and no
  /// newer tap on the same id has been made since, the mark goes back and the trouble is reported.
  void send(
    Ref ref,
    String id, {
    required bool on,
    required Set<String> Function() read,
    required void Function(Set<String> ids) write,
    required void Function(String sentence) onTrouble,
  }) {
    if (!_loaded) _early[id] = on;
    final int tap = (_taps[id] ?? 0) + 1;
    _taps[id] = tap;
    final int round = _round;
    unawaited(() async {
      final Outcome outcome = await ref.read(bookmarksApiProvider).set(kind, id, on: on);
      if (!ref.mounted || round != _round || outcome.succeeded || _taps[id] != tap) return;
      _early.remove(id);
      final Set<String> now = read();
      write(Set<String>.unmodifiable(on ? (Set<String>.of(now)..remove(id)) : <String>{...now, id}));
      onTrouble(bookmarkTroubleWords(outcome, on: on));
    }());
  }
}
