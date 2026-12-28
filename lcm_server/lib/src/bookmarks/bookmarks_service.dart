// The Bookmarks module's rules (SDD table T-server, Bookmarks; SRS 3.3 and 3.6): turning a student's bookmark on
// a listing or a service on and off, the ids of everything they bookmarked, and the Bookmarks page's cards. It owns
// the bookmark table; the retention sweep (admin/purge.dart) deletes a bookmark with the listing or service it
// points at.
//
// The practice copy's rules (app/lib/features/listings/data/listings_providers.dart, SavedListingIds.toggle;
// businesses_providers.dart, BookmarkedBusinessIds.toggle; notifications_repository.dart, bookmarked):
//   - only a student bookmarks: a developer counts as one, college staff have no bookmarks;
//   - a student may bookmark their own listing or service, and nobody is told;
//   - bookmarking another student's post tells its owner, naming the student who bookmarked it, and only once:
//     taking the bookmark off and putting it back later tells nobody again.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../businesses/service_rows.dart';
import '../generated/protocol.dart';
import '../listings/auction_rules.dart';
import '../listings/listing_rows.dart';
import '../notifications/notifications_service.dart';
import '../recommendations/recommendations_service.dart';
import '../shared/cursor.dart';
import '../shared/rule_failure.dart';
import '../shared/schema_extras.dart';

class BookmarksService {
  const BookmarksService();

  static const _notifications = NotificationsService();
  static const _recommendations = RecommendationsService();

  /// The refusal for bookmarking something that does not exist, is in another college or cannot be browsed.
  /// The three read the same on purpose, so nobody can learn which ids exist.
  static const notBookmarkable = 'There is nothing here to bookmark.';

  /// The refusal for college staff, who have no bookmarks. A developer counts as a student
  /// (StudentMarket.usesMarketAsStudent).
  static const studentsOnly = 'Bookmarks are for students.';

  /// Turns [student]'s bookmark on [kind] [targetId] on or off. Idempotent by itself: on when already on, or off
  /// when already off, succeeds and changes nothing, so the call needs no request ID.
  ///
  /// On: the target must exist, be in the student's college and be available. The first time this student
  /// bookmarks this post (a row is really inserted and no earlier bookmark notification from them about it
  /// exists), they earn interest points in its category (recordBookmark: SDD T-scoring, "+3, once per listing")
  /// and its owner is told, both in the same transaction. Taking the bookmark off and putting it back later
  /// earns nothing and tells nobody again. A student's own post earns nothing and tells nobody. Off: always
  /// allowed; it removes the student's own row only.
  Future<void> set(
    Session session,
    Student student, {
    required BookmarkTargetKind kind,
    required int targetId,
    required bool on,
  }) async {
    if (!on) {
      await Bookmark.db.deleteWhere(
        session,
        where: (t) =>
            t.studentId.equals(student.id!) &
            t.targetKind.equals(kind) &
            t.targetId.equals(targetId),
      );
      return;
    }
    if (!student.usesMarketAsStudent) {
      throw RuleFailure.forbidden(studentsOnly);
    }
    // Read before the transaction: no setting is read while one is open.
    final rules = await _recommendations.bookmarkRulesNow(session);
    final told = await session.db.transaction((tx) async {
      final existing = await Bookmark.db.findFirstRow(
        session,
        where: (t) =>
            t.studentId.equals(student.id!) &
            t.targetKind.equals(kind) &
            t.targetId.equals(targetId),
        transaction: tx,
      );
      if (existing != null) return null;

      final target = await _target(session, tx, kind, targetId);
      if (target == null ||
          target.collegeId != student.collegeId ||
          !target.available) {
        throw RuleFailure.forbidden(notBookmarkable);
      }
      final inserted = await Bookmark.db.insert(
        session,
        [
          Bookmark(
            studentId: student.id!,
            targetKind: kind,
            targetId: targetId,
          ),
        ],
        transaction: tx,
        ignoreConflicts: true,
      );
      // Another copy of this call inserted the row a moment ago; that one scores and tells.
      if (inserted.isEmpty) return null;
      if (target.ownerId == student.id) return null;

      final subjectKind = switch (kind) {
        BookmarkTargetKind.listing => NotificationSubjectKind.listing,
        BookmarkTargetKind.service => NotificationSubjectKind.service,
      };
      // The points and the owner's notification come once per student and post: an earlier bookmark
      // notification from this student about this post, read or not, means both happened already.
      final earlier = await Notification.db.findFirstRow(
        session,
        where: (t) =>
            t.recipientId.equals(target.ownerId) &
            t.actorId.equals(student.id!) &
            t.kind.equals(NotificationKind.bookmark) &
            t.subjectKind.equals(subjectKind) &
            t.subjectId.equals(targetId),
        transaction: tx,
      );
      if (earlier != null) return null;
      await _recommendations.recordBookmark(
        session,
        tx,
        studentId: student.id!,
        categoryId: target.categoryId,
        rules: rules,
      );
      return _notifications.addInTransaction(
        session,
        tx,
        recipientId: target.ownerId,
        actorId: student.id,
        kind: NotificationKind.bookmark,
        subjectKind: subjectKind,
        subjectId: targetId,
      );
    });
    if (told != null) await _notifications.queuePushIfWanted(session, told);
  }

  /// What a bookmark needs to know about the listing or service it points at, or null when there is none.
  Future<_Target?> _target(
    Session session,
    Transaction tx,
    BookmarkTargetKind kind,
    int id,
  ) async {
    switch (kind) {
      case BookmarkTargetKind.listing:
        final listing = await Listing.db.findById(
          session,
          id,
          transaction: tx,
        );
        return listing == null
            ? null
            : _Target(
                collegeId: listing.collegeId,
                ownerId: listing.sellerId,
                categoryId: listing.categoryId,
                available: listing.status == ListingStatus.available,
              );
      case BookmarkTargetKind.service:
        final service = await Service.db.findById(
          session,
          id,
          transaction: tx,
        );
        return service == null
            ? null
            : _Target(
                collegeId: service.collegeId,
                ownerId: service.ownerId,
                categoryId: service.categoryId,
                available: service.status == ServiceStatus.available,
              );
    }
  }

  /// The ids of everything [student] bookmarked, newest bookmark first, as (listing ids, service ids).
  Future<(List<int>, List<int>)> ids(Session session, Student student) async {
    final rows = await Bookmark.db.find(
      session,
      where: (t) => t.studentId.equals(student.id!),
      orderBy: (t) => t.id.desc(),
    );
    return (
      [
        for (final row in rows)
          if (row.targetKind == BookmarkTargetKind.listing) row.targetId,
      ],
      [
        for (final row in rows)
          if (row.targetKind == BookmarkTargetKind.service) row.targetId,
      ],
    );
  }

  /// One page of [student]'s bookmarks of [kind], newest bookmark first, each with its card. A target that was
  /// taken down but is still kept (its delete_after is ahead) comes with available = false; one that no longer
  /// exists, is past its delete_after, or is in another state (a service waiting for review) is left out. The
  /// cursor is the id of the last bookmark of the page before: ids only grow, so a new bookmark never shifts a
  /// page.
  Future<MyBookmarksResult> page(
    Session session,
    Student student, {
    required BookmarkTargetKind kind,
    String? cursor,
    required int pageSize,
  }) async {
    final size = clampPageSize(pageSize);
    final beforeId = cursor == null
        ? null
        : cursorInt(decodeCursor(cursor, parts: 1).single);
    final parameters = <String, Object?>{
      'student': student.id,
      'college': student.collegeId,
      'now': DateTime.now().toUtc(),
      if (beforeId != null) 'before': beforeId,
    };
    final before = beforeId == null ? '' : 'AND b.id < @before ';
    // The target's table, its alias, and the states a bookmark still shows in.
    final (table, kept) = switch (kind) {
      BookmarkTargetKind.listing => (
        'listing',
        "(t.status = 'available' OR (t.status = 'unbrowsable' "
            'AND (t.delete_after IS NULL OR t.delete_after > @now)))',
      ),
      BookmarkTargetKind.service => (
        'service',
        "(t.status = 'available' OR (t.status = 'unlisted' "
            'AND (t.delete_after IS NULL OR t.delete_after > @now)))',
      ),
    };
    final rows = await session.db.unsafeQuery(
      'SELECT b.id, b.target_id, b.created_at, t.status, t.delete_after '
      'FROM bookmark b JOIN $table t ON t.id = b.target_id '
      "WHERE b.student_id = @student AND b.target_kind = '${kind.name}' "
      'AND t.college_id = @college AND $kept $before'
      'ORDER BY b.id DESC LIMIT ${size + 1}',
      parameters: QueryParameters.named(parameters),
    );
    final hasMore = rows.length > size;
    final shown = hasMore ? rows.sublist(0, size) : rows.toList();
    final targetIds = [for (final row in shown) row[1] as int];

    final Map<int, ListingCard> listings;
    final Map<int, ServiceCard> services;
    switch (kind) {
      case BookmarkTargetKind.listing:
        listings = await _listingCards(session, targetIds);
        services = const {};
      case BookmarkTargetKind.service:
        listings = const {};
        services = await serviceCardsById(session, targetIds);
    }

    final items = <BookmarkEntry>[];
    for (final row in shown) {
      final targetId = row[1] as int;
      final available = row[3] as String == 'available';
      items.add(
        BookmarkEntry(
          kind: kind,
          targetId: targetId,
          bookmarkedAt: (row[2] as DateTime).toUtc(),
          available: available,
          deleteAfter: available ? null : (row[4] as DateTime?)?.toUtc(),
          listing: listings[targetId],
          service: services[targetId],
        ),
      );
    }
    return MyBookmarksResult(
      outcome: successOutcome(),
      items: items,
      nextCursor: hasMore ? encodeCursor([shown.last[0] as int]) : null,
    );
  }

  Future<Map<int, ListingCard>> _listingCards(
    Session session,
    List<int> ids,
  ) async {
    if (ids.isEmpty) return const {};
    await SchemaExtras.ensure(session);
    final rows = await session.db.unsafeQuery(
      '$listingCardSelect WHERE l.id = ANY(@ids)',
      parameters: QueryParameters.named({'ids': ids}),
    );
    final now = AuctionClock.now();
    return {
      for (final row in rows) row[0] as int: listingCardFromRow(row, now),
    };
  }
}

/// What a bookmark needs to know about the listing or service it points at.
class _Target {
  const _Target({
    required this.collegeId,
    required this.ownerId,
    required this.categoryId,
    required this.available,
  });

  final int collegeId;
  final int ownerId;
  final int categoryId;
  final bool available;
}
