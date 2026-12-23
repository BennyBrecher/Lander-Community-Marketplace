// The Bookmarks endpoints (SDD table T-api): turning a bookmark on or off, the ids of everything the caller has
// bookmarked, and the Bookmarks page's Items and Services tabs. Authority: the caller's own bookmarks only.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../shared/guard.dart';
import '../shared/rule_failure.dart';
import 'bookmarks_service.dart';

class BookmarksEndpoint extends Endpoint {
  static const _accounts = AccountsService();
  static const _bookmarks = BookmarksService();

  @override
  bool get requireLogin => true;

  /// Turns the caller's bookmark on [kind] [targetId] on or off. On when already on, or off when already off,
  /// succeeds and changes nothing, so a retry is safe without a request ID. Turning on needs onboarding and an
  /// available listing or service of the caller's college; it tells the owner the first time this student
  /// bookmarks it. Turning off is always allowed.
  Future<ActionResult> setBookmark(
    Session session,
    BookmarkTargetKind kind,
    int targetId,
    bool on,
  ) => guard(
    session,
    'setBookmark',
    onFailure: (outcome) => ActionResult(outcome: outcome),
    body: () async {
      final student = on
          ? await _accounts.onboardedStudent(session)
          : await _accounts.currentStudent(session);
      await _bookmarks.set(
        session,
        student,
        kind: kind,
        targetId: targetId,
        on: on,
      );
      return ActionResult(outcome: successOutcome());
    },
  );

  /// The ids of everything the caller has bookmarked, as two lists, newest bookmark first: enough for the app to
  /// draw each card's bookmark mark filled or empty.
  Future<BookmarkIdsResult> getMyBookmarkIds(Session session) => guard(
    session,
    'getMyBookmarkIds',
    onFailure: (outcome) =>
        BookmarkIdsResult(outcome: outcome, listingIds: [], serviceIds: []),
    body: () async {
      final student = await _accounts.currentStudent(session);
      final (listingIds, serviceIds) = await _bookmarks.ids(session, student);
      return BookmarkIdsResult(
        outcome: successOutcome(),
        listingIds: listingIds,
        serviceIds: serviceIds,
      );
    },
  );

  /// One page of the caller's bookmarks of [kind], newest bookmark first, as full cards: a listing as the
  /// listings' search shows it, a service as searchServices shows it. One taken down but still kept comes with
  /// available = false; one that no longer exists is left out. At most 50 a page.
  Future<MyBookmarksResult> listMyBookmarks(
    Session session,
    BookmarkTargetKind kind, {
    String? cursor,
    int pageSize = 20,
  }) => guard(
    session,
    'listMyBookmarks',
    onFailure: (outcome) => MyBookmarksResult(outcome: outcome, items: []),
    body: () async {
      final student = await _accounts.currentStudent(session);
      return _bookmarks.page(
        session,
        student,
        kind: kind,
        cursor: cursor,
        pageSize: pageSize,
      );
    },
  );
}
