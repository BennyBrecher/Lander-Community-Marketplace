// The dashboards' record tools (SDD table T-server, Staff and Operations): colleges, students, listings, the
// service review queue and the college figures. Who may call what is decided before any of these run, in
// admin_gate.dart; every write here saves its audit line in the same transaction as the change.
//
// These are purpose-built actions, not a generic "edit any row" tool. Deleting one student touches twenty
// tables in a fixed order (purge.dart); a raw table editor would let a developer get that order wrong.
import 'package:serverpod/serverpod.dart' hide Message;

import '../accounts/school_email.dart';
import '../businesses/business_service.dart';
import '../generated/protocol.dart';
import '../listings/auction_rules.dart';
import '../listings/auction_service.dart';
import '../listings/auction_words.dart';
import '../listings/listings_service.dart';
import '../matching/embedding_store.dart';
import '../notifications/notifications_service.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_service.dart';
import '../shared/rule_failure.dart';
import '../shared/schema_extras.dart';
import 'admin_audit_log.dart';
import 'developer_alerts.dart';
import 'keycloak_admin.dart';
import 'purge.dart';

/// The ending of every made-up seller's email in the demo college. ".invalid" is a name the internet's own
/// rules promise will never exist, so no such address can receive mail or belong to anyone.
const seedEmailDomain = 'seed.lcm.invalid';

bool isSeedStudent(Student student) =>
    student.email.endsWith('@$seedEmailDomain');

/// Thrown at the end of a preview's transaction, on purpose, to make the database roll everything back.
class _PreviewDone implements Exception {
  const _PreviewDone();
}

class AdminService {
  const AdminService();

  static const _audit = AdminAuditLog();
  static const _purge = Purge();
  static const _listings = ListingsService();
  static const _auctions = AuctionService();
  static const _notifications = NotificationsService();
  static const _settings = SettingsService();
  static const _business = BusinessService();

  /// The most rows a search answers with.
  static const pageSize = 50;

  // -------------------------------------------------------------------------------------------------------
  // Colleges
  // -------------------------------------------------------------------------------------------------------

  Future<List<AdminCollegeRow>> colleges(Session session) async {
    await SchemaExtras.ensure(session);
    final colleges = await College.db.find(session, orderBy: (t) => t.id);
    return [
      for (final college in colleges)
        AdminCollegeRow(
          id: college.id!,
          name: college.name,
          shortName: college.shortName,
          emailDomains: college.emailDomains,
          isDemo: college.isDemo,
          students: await Student.db.count(
            session,
            where: (t) => t.collegeId.equals(college.id!),
          ),
          listings: await Listing.db.count(
            session,
            where: (t) => t.collegeId.equals(college.id!),
          ),
          createdAt: college.createdAt,
        ),
    ];
  }

  /// Adds a college (a tenant): from then on, students with one of its school email endings can sign up
  /// into it. This is the whole of "add a college"; nothing is deployed.
  Future<void> addCollege(
    Session session, {
    required Student actor,
    required String name,
    required String shortName,
    required List<String> emailDomains,
  }) async {
    final cleanName = name.trim();
    if (cleanName.length < 3 || cleanName.length > 80) {
      throw RuleFailure.invalid(
        'name',
        'A college name is 3 to 80 characters.',
      );
    }
    final cleanShort = shortName.trim().toLowerCase();
    if (!RegExp(r'^[a-z][a-z0-9-]{1,23}$').hasMatch(cleanShort)) {
      throw RuleFailure.invalid(
        'shortName',
        'A short name is 2 to 24 lower-case letters, digits or hyphens, '
            'starting with a letter.',
      );
    }
    final domains = <String>{};
    for (final entry in emailDomains) {
      final domain = entry.trim().toLowerCase();
      if (domain.isEmpty) continue;
      if (schoolDomainOf(domain) == null) {
        throw RuleFailure.invalid(
          'emailDomains',
          '"$domain" is not a school email ending. It must end in .edu.',
        );
      }
      domains.add(domain);
    }
    if (domains.isEmpty) {
      throw RuleFailure.invalid(
        'emailDomains',
        'Give at least one school email ending, such as yu.edu.',
      );
    }

    await session.db.transaction((tx) async {
      final existing = await College.db.find(session, transaction: tx);
      if (existing.any((c) => c.shortName == cleanShort)) {
        throw RuleFailure.invalid('shortName', 'That short name is taken.');
      }
      final schools = domains.map(schoolDomainOf).toSet();
      for (final college in existing) {
        final clash = college.emailDomains
            .map(schoolDomainOf)
            .where(schools.contains)
            .firstOrNull;
        if (clash != null) {
          throw RuleFailure.invalid(
            'emailDomains',
            '$clash already belongs to ${college.name}.',
          );
        }
      }
      final college = await College.db.insertRow(
        session,
        College(
          name: cleanName,
          shortName: cleanShort,
          emailDomains: domains.toList()..sort(),
        ),
        transaction: tx,
      );
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'college.add',
        targetKind: 'college',
        targetId: college.id,
        collegeId: college.id,
        detail:
            'Added $cleanName for ${(domains.toList()..sort()).join(', ')}.',
      );
    });
  }

  /// One college's figures. Staff get their own college whatever they ask for; a developer may name any.
  Future<CollegeSummary> summary(
    Session session, {
    required Student viewer,
    required bool developer,
    int? collegeId,
  }) async {
    final id = developer ? (collegeId ?? viewer.collegeId) : viewer.collegeId;
    final college = await College.db.findById(session, id);
    if (college == null) throw RuleFailure.forbidden();

    final conversations = await Conversation.db.find(
      session,
      where: (t) => t.collegeId.equals(id),
    );
    final conversationIds = {for (final c in conversations) c.id!};
    final since = DateTime.now().toUtc().subtract(const Duration(days: 14));
    final firstDay = DateTime.utc(since.year, since.month, since.day + 1);

    final newStudents = await Student.db.find(
      session,
      where: (t) => t.collegeId.equals(id) & (t.createdAt >= firstDay),
    );
    final newListings = await Listing.db.find(
      session,
      where: (t) => t.collegeId.equals(id) & (t.createdAt >= firstDay),
    );
    // Only the time of each recent message is read here, never its text. Messages students wrote: a status
    // line LCM wrote (kind status) is not one.
    final messageTimes = conversationIds.isEmpty
        ? const <DateTime>[]
        : (await session.db.unsafeQuery(
            'SELECT m.created_at FROM message m '
            'JOIN conversation c ON c.id = m.conversation_id '
            'WHERE c.college_id = @college AND m.created_at >= @since '
            "AND m.kind = 'text'",
            parameters: QueryParameters.named({
              'college': id,
              'since': firstDay,
            }),
          )).map((row) => row[0] as DateTime).toList();

    final daily = <DailyCount>[
      for (var i = 0; i < 14; i++)
        () {
          final day = firstDay.add(Duration(days: i));
          final next = day.add(const Duration(days: 1));
          bool within(DateTime t) => !t.isBefore(day) && t.isBefore(next);
          return DailyCount(
            day: day,
            signUps: newStudents.where((s) => within(s.createdAt)).length,
            listings: newListings.where((l) => within(l.createdAt)).length,
            messages: messageTimes.where(within).length,
          );
        }(),
    ];

    final listingIds = {
      for (final listing in await Listing.db.find(
        session,
        where: (t) =>
            t.collegeId.equals(id) & t.saleFormat.equals(SaleFormat.auction),
      ))
        listing.id!,
    };
    return CollegeSummary(
      collegeId: id,
      collegeName: college.name,
      students: await Student.db.count(
        session,
        where: (t) => t.collegeId.equals(id),
      ),
      onboarded: await Student.db.count(
        session,
        where: (t) =>
            t.collegeId.equals(id) & t.onboardingCompletedAt.notEquals(null),
      ),
      closedAccounts: await Student.db.count(
        session,
        where: (t) => t.collegeId.equals(id) & t.deletedAt.notEquals(null),
      ),
      listingsAvailable: await Listing.db.count(
        session,
        where: (t) =>
            t.collegeId.equals(id) & t.status.equals(ListingStatus.available),
      ),
      listingsUnlisted: await Listing.db.count(
        session,
        where: (t) =>
            t.collegeId.equals(id) & t.status.equals(ListingStatus.unbrowsable),
      ),
      auctionsOpen: listingIds.isEmpty
          ? 0
          : await Auction.db.count(
              session,
              where: (t) =>
                  t.listingId.inSet(listingIds) &
                  t.status.equals(AuctionStatus.open) &
                  // Past its deadline an auction is over, though nothing may have closed it yet.
                  (t.endsAt > AuctionClock.now()),
            ),
      conversations: conversationIds.length,
      messages: conversationIds.isEmpty
          ? 0
          : await Message.db.count(
              session,
              where: (t) =>
                  t.conversationId.inSet(conversationIds) &
                  t.kind.equals(MessageKind.text),
            ),
      servicesPending: await Service.db.count(
        session,
        where: (t) =>
            t.collegeId.equals(id) &
            t.status.equals(ServiceStatus.pending_review),
      ),
      servicesAvailable: await Service.db.count(
        session,
        where: (t) =>
            t.collegeId.equals(id) & t.status.equals(ServiceStatus.available),
      ),
      requestsOpen: await LookingForPost.db.count(
        session,
        where: (t) =>
            t.collegeId.equals(id) & t.status.equals(LookingForStatus.open),
      ),
      daily: daily,
    );
  }

  // -------------------------------------------------------------------------------------------------------
  // Students
  // -------------------------------------------------------------------------------------------------------

  /// Students whose username or email holds [query], newest first; all of a college when it is empty. At most
  /// [pageSize], with how many match in all.
  Future<({List<AdminStudentRow> rows, int total})> findStudents(
    Session session, {
    String? query,
    int? collegeId,
  }) async {
    final words = _pattern(query);
    Expression filter(StudentTable t) {
      Expression filter = Constant.bool(true);
      if (collegeId != null) filter = filter & t.collegeId.equals(collegeId);
      if (words != null) {
        filter = filter & (t.username.ilike(words) | t.email.ilike(words));
      }
      return filter;
    }

    final students = await Student.db.find(
      session,
      where: filter,
      orderBy: (t) => t.id.desc(),
      limit: pageSize,
    );
    final total = students.length < pageSize
        ? students.length
        : await Student.db.count(session, where: filter);
    if (students.isEmpty) return (rows: const <AdminStudentRow>[], total: 0);
    final ids = {for (final s in students) s.id!};
    final listings = await Listing.db.find(
      session,
      where: (t) => t.sellerId.inSet(ids),
    );
    final perSeller = <int, int>{};
    for (final listing in listings) {
      perSeller[listing.sellerId] = (perSeller[listing.sellerId] ?? 0) + 1;
    }
    final names = await _collegeNames(session);
    final rows = [
      for (final s in students)
        AdminStudentRow(
          id: s.id!,
          username: s.username,
          email: s.email,
          collegeId: s.collegeId,
          collegeName: names[s.collegeId] ?? '',
          role: s.role,
          onboarded: s.onboardingCompletedAt != null,
          closed: s.deletedAt != null,
          seed: isSeedStudent(s),
          listings: perSeller[s.id] ?? 0,
          createdAt: s.createdAt,
        ),
    ];
    return (rows: rows, total: total);
  }

  /// Changes key one of a student. Nobody changes their own role, the last developer cannot be demoted, and
  /// a made-up demo seller cannot be given any power. Key two is never touched from here. Nobody is made college
  /// staff here, and a staff account is not changed here: staff join only by invitation.
  Future<void> setRole(
    Session session, {
    required Student actor,
    required int studentId,
    required StudentRole role,
  }) async {
    if (studentId == actor.id) {
      throw RuleFailure.forbidden('Nobody changes their own role.');
    }
    // College staff join only by invitation (staff_invite_service.dart), so this door is shut both ways.
    if (role == StudentRole.college_staff) {
      throw RuleFailure.forbidden('College staff join by invitation.');
    }
    final changed = await session.db.transaction<Student?>((tx) async {
      // Lock every developer's row and the target's, lowest ID first, before deciding anything. Two
      // developers demoting each other at the same instant would otherwise both pass the checks below and
      // leave LCM with no developer; with the locks, the second one waits and then finds it is no longer one.
      final locked = await Student.db.find(
        session,
        where: (t) =>
            t.role.equals(StudentRole.developer) | t.id.equals(studentId),
        orderBy: (t) => t.id,
        transaction: tx,
        lockMode: LockMode.forUpdate,
      );
      final developers = locked
          .where((s) => s.role == StudentRole.developer)
          .toList();
      if (!developers.any((s) => s.id == actor.id)) {
        throw RuleFailure.forbidden();
      }
      final student = locked.where((s) => s.id == studentId).firstOrNull;
      if (student == null) throw RuleFailure.forbidden('No such student.');
      if (isSeedStudent(student)) {
        throw RuleFailure.forbidden(
          'That is a made-up demo seller, not a person.',
        );
      }
      if (student.role == StudentRole.college_staff) {
        throw RuleFailure.forbidden('A staff account is closed, not changed.');
      }
      if (student.role == role) return null;
      if (student.role == StudentRole.developer && developers.length <= 1) {
        throw RuleFailure.forbidden('LCM must keep at least one developer.');
      }
      await Student.db.updateRow(
        session,
        student.copyWith(
          role: role,
          // Browsing another college is a developer's ability; it ends with the role.
          viewingCollegeId: role == StudentRole.developer
              ? student.viewingCollegeId
              : null,
        ),
        columns: (t) => [t.role, t.viewingCollegeId],
        transaction: tx,
      );
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'student.role',
        targetKind: 'student',
        targetId: student.id,
        collegeId: student.collegeId,
        detail:
            'Changed ${student.username} from ${student.role.name} to '
            '${role.name}.',
      );
      return student;
    });
    if (changed != null) {
      await DeveloperAlerts.tell(
        session,
        actor: actor,
        subject: 'made ${changed.username} ${role.name}',
        what:
            'Changed the role of ${changed.username} from '
            '${changed.role.name} to ${role.name}.',
      );
    }
  }

  /// Closes an account: the student can no longer use LCM, and their open auctions are canceled, which tells the
  /// bidders. Nothing else of theirs changes, and the bids they made on other auctions stand. A canceled auction
  /// does not come back when the account is reopened. This is the first thing to reach for; deleting is for test
  /// accounts and for a student who asks to be removed.
  Future<void> setClosed(
    Session session, {
    required Student actor,
    required int studentId,
    required bool closed,
  }) async {
    if (studentId == actor.id) {
      throw RuleFailure.forbidden('Nobody closes their own account here.');
    }
    var changed = false;
    final student = await session.db.transaction((tx) async {
      final student = await _lockStudent(session, tx, studentId);
      if ((student.deletedAt != null) == closed) return student;
      changed = true;
      await Student.db.updateRow(
        session,
        student.copyWith(deletedAt: closed ? DateTime.now().toUtc() : null),
        columns: (t) => [t.deletedAt],
        transaction: tx,
      );
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: closed ? 'student.close' : 'student.reopen',
        targetKind: 'student',
        targetId: student.id,
        collegeId: student.collegeId,
        detail:
            '${closed ? 'Closed' : 'Reopened'} the account of '
            '${student.username}.',
      );
      return student;
    });
    if (changed) {
      await DeveloperAlerts.tell(
        session,
        actor: actor,
        subject:
            '${closed ? 'closed' : 'reopened'} the account of '
            '${student.username}',
        what:
            '${closed ? 'Closed' : 'Reopened'} the account of '
            '${student.username}.',
      );
    }
    if (closed && !isSeedStudent(student)) {
      // Best effort: LCM already refuses a closed account on every call; this also ends their sessions.
      try {
        await KeycloakAdmin.instance?.signOutEverywhere(
          student.keycloakUserId.uuid,
        );
      } on Exception {
        // Keycloak did not answer; the account is closed all the same.
      }
    }
    if (closed) await _cancelOpenAuctionsOf(session, actor, studentId);
  }

  /// Cancels the open auctions of a seller whose account was just closed, each in a transaction of its own, so one
  /// that fails never stops the next. Says how many could not be canceled.
  Future<void> _cancelOpenAuctionsOf(
    Session session,
    Student actor,
    int sellerId,
  ) async {
    final rows = await session.db.unsafeQuery(
      'SELECT l.id FROM listing l JOIN auction a ON a.listing_id = l.id '
      "WHERE l.seller_id = @seller AND a.status = 'open' ORDER BY l.id",
      parameters: QueryParameters.named({'seller': sellerId}),
    );
    var failed = 0;
    for (final row in rows) {
      final listingId = row[0] as int;
      try {
        await cancelAuction(
          session,
          actor: actor,
          listingId: listingId,
          reason: sellerAccountClosedReason,
          alert: false,
        );
      } catch (error) {
        // Its deadline had come: the cancel closed it first and found it ended, which is what it should be.
        if (error is RuleFailure &&
            error.outcome.reason == auctionAlreadyEnded) {
          continue;
        }
        failed++;
        session.log(
          'The auction of listing $listingId was not canceled: '
          '${error.runtimeType}.',
          level: LogLevel.warning,
        );
      }
    }
    if (failed > 0) {
      throw RuleFailure.temporary(
        'The account is closed, but $failed of its auctions could not be '
        'canceled. Cancel them on the Listings page.',
      );
    }
  }

  /// What deleting this student would remove. Runs the real delete, counts, and rolls it back.
  Future<PurgeReport> previewDeleteStudent(
    Session session, {
    required Student actor,
    required int studentId,
  }) async {
    _notSelf(actor, studentId);
    await _auctions.settleFor(session, studentId);
    return _preview(session, (tx) async {
      await _lockStudent(session, tx, studentId);
      final blocked = await _purge.studentsBlockedBy(session, tx, {studentId});
      if (blocked != null) throw RuleFailure.forbidden(blocked);
      return _purge.students(session, tx, {studentId});
    });
  }

  /// Runs [delete] inside a transaction, keeps its counts, and rolls the transaction back: the same thing
  /// as typing BEGIN, the deletes, and ROLLBACK by hand.
  Future<PurgeReport> _preview(
    Session session,
    Future<List<PurgeCount>> Function(Transaction tx) delete,
  ) async {
    var counts = const <PurgeCount>[];
    try {
      await session.db.transaction<void>((tx) async {
        counts = await delete(tx);
        throw const _PreviewDone();
      });
    } on _PreviewDone {
      // Rolled back, as intended.
    }
    return PurgeReport(
      outcome: successOutcome(),
      counts: counts,
      preview: true,
    );
  }

  /// Deletes a student with everything of theirs, then their Keycloak sign-in. [typedUsername] must be the
  /// student's username, typed by the developer.
  Future<PurgeReport> deleteStudent(
    Session session, {
    required Student actor,
    required int studentId,
    required String typedUsername,
  }) async {
    _notSelf(actor, studentId);
    // An auction whose deadline has come is closed first: only one still open with bids is in the way.
    await _auctions.settleFor(session, studentId);
    late Student removed;
    final counts = await session.db.transaction((tx) async {
      final student = await _lockStudent(session, tx, studentId);
      if (typedUsername.trim() != student.username) {
        throw RuleFailure.invalid(
          'confirm',
          'Type the student\'s username exactly to delete them.',
        );
      }
      final blocked = await _purge.studentsBlockedBy(session, tx, {studentId});
      if (blocked != null) throw RuleFailure.forbidden(blocked);
      removed = student;
      final counts = await _purge.students(session, tx, {studentId});
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'student.delete',
        targetKind: 'student',
        targetId: studentId,
        collegeId: student.collegeId,
        detail:
            'Deleted ${student.username} and '
            '${counts.fold<int>(0, (sum, c) => sum + c.rows)} rows of theirs.',
      );
      return counts;
    });

    await DeveloperAlerts.tell(
      session,
      actor: actor,
      subject: 'deleted the student ${removed.username}',
      what:
          'Deleted the student ${removed.username} and '
          '${counts.fold<int>(0, (sum, c) => sum + c.rows)} rows of theirs.',
    );

    // The database is committed first, the sign-in second. If the second step fails, what is left is a
    // sign-in with no profile, which is harmless: it is exactly a new sign-up. The other order could leave
    // a profile nobody can sign in to, holding an email that could then never sign up again.
    if (isSeedStudent(removed)) {
      return PurgeReport(
        outcome: successOutcome(),
        counts: counts,
        preview: false,
      );
    }
    final keycloak = KeycloakAdmin.instance;
    if (keycloak == null) {
      return PurgeReport(
        outcome: successOutcome(),
        counts: counts,
        preview: false,
        loginRemoved: false,
        note:
            'Their LCM records are gone. This server has no Keycloak admin '
            'login, so their sign-in still exists; remove it with the '
            'kcadm command in the guide.',
      );
    }
    try {
      await keycloak.deleteUser(removed.keycloakUserId.uuid);
      return PurgeReport(
        outcome: successOutcome(),
        counts: counts,
        preview: false,
        loginRemoved: true,
      );
    } on KeycloakAdminFailure catch (failure) {
      return PurgeReport(
        outcome: successOutcome(),
        counts: counts,
        preview: false,
        loginRemoved: false,
        note:
            'Their LCM records are gone, but the sign-in was not removed: '
            '${failure.message} Remove it from the Sign-ins list.',
      );
    }
  }

  // -------------------------------------------------------------------------------------------------------
  // Listings
  // -------------------------------------------------------------------------------------------------------

  /// Listings whose title holds [query], newest first, at most [pageSize], with how many match in all.
  Future<({List<AdminListingRow> rows, int total})> findListings(
    Session session, {
    String? query,
    int? collegeId,
    ListingStatus? status,
  }) async {
    final words = _pattern(query);
    Expression filter(ListingTable t) {
      Expression filter = Constant.bool(true);
      if (collegeId != null) filter = filter & t.collegeId.equals(collegeId);
      if (status != null) filter = filter & t.status.equals(status);
      if (words != null) filter = filter & t.title.ilike(words);
      return filter;
    }

    final listings = await Listing.db.find(
      session,
      where: filter,
      orderBy: (t) => t.id.desc(),
      limit: pageSize,
    );
    final total = listings.length < pageSize
        ? listings.length
        : await Listing.db.count(session, where: filter);
    if (listings.isEmpty) return (rows: const <AdminListingRow>[], total: 0);
    // The sets below are written <int>{...} on purpose. An ID column is nullable to Dart, so a bare {...}
    // handed straight to id.inSet is inferred as a set of int? and Serverpod refuses it when the call runs.
    final sellers = {
      for (final s in await Student.db.find(
        session,
        where: (t) => t.id.inSet(<int>{for (final l in listings) l.sellerId}),
      ))
        s.id!: s.username,
    };
    final chats = <int, int>{};
    for (final c in await Conversation.db.find(
      session,
      where: (t) =>
          t.contextKind.equals(ConversationContextKind.listing) &
          t.contextId.inSet(<int>{for (final l in listings) l.id!}),
    )) {
      chats[c.contextId] = (chats[c.contextId] ?? 0) + 1;
    }
    final auctions = {
      for (final a in await Auction.db.find(
        session,
        where: (t) => t.listingId.inSet(<int>{for (final l in listings) l.id!}),
      ))
        a.listingId: a,
    };
    final now = AuctionClock.now();
    final names = await _collegeNames(session);
    final rows = [
      for (final l in listings)
        AdminListingRow(
          id: l.id!,
          title: l.title,
          collegeId: l.collegeId,
          collegeName: names[l.collegeId] ?? '',
          sellerId: l.sellerId,
          sellerUsername: sellers[l.sellerId] ?? '',
          status: l.status,
          saleFormat: l.saleFormat,
          priceCents: l.priceCents,
          conversations: chats[l.id] ?? 0,
          unlistedAt: l.unlistedAt,
          createdAt: l.createdAt,
          auctionStatus: switch (auctions[l.id]) {
            final auction? => auctionStatusAt(auction, now),
            null => null,
          },
          bidCount: auctions[l.id]?.lastBidSeq,
          auctionEndsAt: auctions[l.id]?.endsAt,
        ),
    ];
    return (rows: rows, total: total);
  }

  /// Takes a listing off the board (it can be restored for the Rules page's retention, 30 days by default), or puts it back.
  Future<void> setListed(
    Session session, {
    required Student actor,
    required int listingId,
    required bool listed,
  }) async {
    Future<void> log(Transaction tx, Listing listing) => _audit.record(
      session,
      tx: tx,
      actor: actor,
      action: listed ? 'listing.restore' : 'listing.unlist',
      targetKind: 'listing',
      targetId: listing.id,
      collegeId: listing.collegeId,
      detail: '${listed ? 'Restored' : 'Unlisted'} "${listing.title}".',
    );
    if (listed) {
      await _listings.restoreAsStaff(
        session,
        listingId,
        inSameTransaction: log,
      );
    } else {
      await _listings.delistAsStaff(
        session,
        listingId,
        inSameTransaction: log,
      );
    }
  }

  /// Cancels an open auction, with or without bids. [reason] goes to the audit log and is never shown to a
  /// student. [alert] false keeps the developers' email quiet (the account-close loop already sent one).
  Future<void> cancelAuction(
    Session session, {
    required Student actor,
    required int listingId,
    required String reason,
    bool alert = true,
  }) async {
    final note = _reviewReason(reason, rule: cancelReasonRule);
    final listing = await _listings.cancelAuctionAsStaff(
      session,
      listingId,
      // College staff cancel in their own college only.
      onlyCollegeId: actor.role == StudentRole.developer
          ? null
          : actor.collegeId,
      inSameTransaction: (tx, listing, auction) async {
        final actorHasBid =
            await Bid.db.findFirstRow(
              session,
              where: (t) =>
                  t.auctionId.equals(auction.id!) &
                  t.bidderId.equals(actor.id!),
              transaction: tx,
            ) !=
            null;
        final bids = auction.lastBidSeq;
        // The one place the reason is written. No notice, event or view carries it.
        await _audit.record(
          session,
          tx: tx,
          actor: actor,
          action: 'auction.cancel',
          targetKind: 'listing',
          targetId: listing.id,
          collegeId: listing.collegeId,
          detail:
              'Canceled the auction "${listing.title}" with '
              '$bids ${bids == 1 ? 'bid' : 'bids'}. Reason: $note'
              '${listing.sellerId == actor.id ? ' The canceller is its seller.' : ''}'
              '${actorHasBid ? ' The canceller had bid on it.' : ''}',
        );
      },
    );
    if (alert) {
      await DeveloperAlerts.tell(
        session,
        actor: actor,
        subject: 'canceled the auction ${listing.title}',
        what: 'Canceled the auction "${listing.title}".',
      );
    }
  }

  Future<PurgeReport> previewDeleteListing(
    Session session, {
    required int listingId,
  }) async {
    await _auctions.settledAuctionOf(session, listingId);
    return _preview(session, (tx) async {
      await _lockListing(session, tx, listingId);
      final blocked = await _purge.listingsBlockedBy(session, tx, {listingId});
      if (blocked != null) throw RuleFailure.forbidden(blocked);
      return _purge.listings(session, tx, {listingId});
    });
  }

  /// Deletes a listing for good, with its auction, its chats and everything else that points at it.
  /// [typedTitle] must be the listing's title, typed by the developer.
  Future<PurgeReport> deleteListing(
    Session session, {
    required Student actor,
    required int listingId,
    required String typedTitle,
  }) async {
    await _auctions.settledAuctionOf(session, listingId);
    final deleted = await session.db.transaction((tx) async {
      final listing = await _lockListing(session, tx, listingId);
      final blocked = await _purge.listingsBlockedBy(session, tx, {listingId});
      if (blocked != null) throw RuleFailure.forbidden(blocked);
      if (typedTitle.trim() != listing.title) {
        throw RuleFailure.invalid(
          'confirm',
          'Type the listing\'s title exactly to delete it.',
        );
      }
      final counts = await _purge.listings(session, tx, {listingId});
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'listing.delete',
        targetKind: 'listing',
        targetId: listingId,
        collegeId: listing.collegeId,
        detail: 'Deleted "${listing.title}" for good.',
      );
      return (counts: counts, title: listing.title);
    });
    await DeveloperAlerts.tell(
      session,
      actor: actor,
      subject: 'deleted the listing ${deleted.title}',
      what: 'Deleted the listing "${deleted.title}" for good.',
    );
    final counts = deleted.counts;
    return PurgeReport(
      outcome: successOutcome(),
      counts: counts,
      preview: false,
    );
  }

  // -------------------------------------------------------------------------------------------------------
  // The service review queue
  // -------------------------------------------------------------------------------------------------------

  /// Services waiting for review, oldest first, at most [pageSize], with how many wait in all. Staff see their
  /// own college; a developer sees every college, or one.
  Future<({List<ReviewServiceRow> rows, int total})> reviewQueue(
    Session session, {
    required Student viewer,
    required bool developer,
    int? collegeId,
  }) async {
    final only = developer ? collegeId : viewer.collegeId;
    Expression filter(ServiceTable t) {
      final waiting = t.status.equals(ServiceStatus.pending_review);
      return only == null ? waiting : waiting & t.collegeId.equals(only);
    }

    final services = await Service.db.find(
      session,
      where: filter,
      orderBy: (t) => t.id,
      limit: pageSize,
    );
    final total = services.length < pageSize
        ? services.length
        : await Service.db.count(session, where: filter);
    if (services.isEmpty) return (rows: const <ReviewServiceRow>[], total: 0);
    final owners = {
      for (final s in await Student.db.find(
        session,
        where: (t) => t.id.inSet(<int>{for (final s in services) s.ownerId}),
      ))
        s.id!: s.username,
    };
    final categories = {
      for (final c in await Category.db.find(
        session,
        where: (t) => t.id.inSet(<int>{for (final s in services) s.categoryId}),
      ))
        c.id!: c.name,
    };
    final names = await _collegeNames(session);
    final rows = [
      for (final s in services)
        ReviewServiceRow(
          id: s.id!,
          name: s.name,
          description: s.description,
          ownerUsername: owners[s.ownerId] ?? '',
          collegeId: s.collegeId,
          collegeName: names[s.collegeId] ?? '',
          categoryName: categories[s.categoryId] ?? '',
          createdAt: s.createdAt,
          priceNote: s.priceNote,
          hours: s.hours,
          area: s.area,
          contactNote: s.contactNote,
        ),
    ];
    return (rows: rows, total: total);
  }

  /// Approves or rejects one waiting service. Staff may decide only their own college's. Turning a service
  /// down needs a [reason] of 3 to 300 characters, which its owner is shown; approving clears any old one.
  /// The owner is notified in the same transaction, and their push alert is queued after the commit.
  Future<void> decideService(
    Session session, {
    required Student reviewer,
    required bool developer,
    required int serviceId,
    required bool approve,
    String? reason,
  }) async {
    final notification = await session.db.transaction((tx) async {
      final service = await Service.db.findById(
        session,
        serviceId,
        transaction: tx,
        lockMode: LockMode.forUpdate,
      );
      if (service == null ||
          (!developer && service.collegeId != reviewer.collegeId)) {
        throw RuleFailure.forbidden();
      }
      if (service.status != ServiceStatus.pending_review) {
        // Someone else decided it first; the row was locked, so this is the settled state.
        throw RuleFailure.forbidden('This service was already reviewed.');
      }
      final note = approve ? null : _reviewReason(reason);
      await Service.db.updateRow(
        session,
        service.copyWith(
          status: approve ? ServiceStatus.available : ServiceStatus.rejected,
          reviewedBy: reviewer.id,
          reviewedAt: DateTime.now().toUtc(),
          reviewNote: note,
        ),
        columns: (t) => [t.status, t.reviewedBy, t.reviewedAt, t.reviewNote],
        transaction: tx,
      );
      await _audit.record(
        session,
        tx: tx,
        actor: reviewer,
        action: approve ? 'service.approve' : 'service.reject',
        targetKind: 'service',
        targetId: service.id,
        collegeId: service.collegeId,
        detail: approve
            ? 'Approved "${service.name}".'
            : 'Turned down "${service.name}": $note',
      );
      return _notifications.addInTransaction(
        session,
        tx,
        recipientId: service.ownerId,
        actorId: reviewer.id,
        kind: NotificationKind.service_reviewed,
        subjectKind: NotificationSubjectKind.service,
        subjectId: service.id!,
      );
    });
    await _notifications.queuePushIfWanted(session, notification);
    // Committed: an approved service is on the board now. Its vector was made when it was sent in; the match
    // alert for the students looking for such a service runs in the background, and a failure there never
    // reaches the reviewer.
    if (approve) {
      EmbeddingKeeper.afterWrite(session, EmbeddingKind.service, serviceId);
    }
  }

  /// The reason for turning a service down, or for canceling an auction, trimmed; or a refusal naming the field
  /// that says [rule].
  String _reviewReason(
    String? reason, {
    String rule =
        'Say in 3 to 300 characters why the service is turned down. Its '
        'owner will read it.',
  }) {
    final clean = (reason ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.length < 3 || clean.length > 300) {
      throw RuleFailure.invalid('reason', rule);
    }
    return clean;
  }

  // -------------------------------------------------------------------------------------------------------
  // Services
  // -------------------------------------------------------------------------------------------------------

  /// Services whose name holds [query], newest first, at most [pageSize], and how many match in all.
  Future<({List<AdminServiceRow> rows, int total})> findServices(
    Session session, {
    String? query,
    int? collegeId,
    ServiceStatus? status,
  }) async {
    final words = _pattern(query);
    Expression filter(ServiceTable t) {
      Expression filter = Constant.bool(true);
      if (collegeId != null) filter = filter & t.collegeId.equals(collegeId);
      if (status != null) filter = filter & t.status.equals(status);
      if (words != null) filter = filter & t.name.ilike(words);
      return filter;
    }

    final services = await Service.db.find(
      session,
      where: filter,
      orderBy: (t) => t.id.desc(),
      limit: pageSize,
    );
    final total = services.length < pageSize
        ? services.length
        : await Service.db.count(session, where: filter);
    if (services.isEmpty) return (rows: const <AdminServiceRow>[], total: 0);
    final owners = await _usernames(session, {
      for (final s in services) s.ownerId,
    });
    final categories = await _categoryNames(session, {
      for (final s in services) s.categoryId,
    });
    final chats = await _chatCounts(
      session,
      ConversationContextKind.service,
      {for (final s in services) s.id!},
    );
    final names = await _collegeNames(session);
    return (
      rows: [
        for (final s in services)
          AdminServiceRow(
            id: s.id!,
            name: s.name,
            collegeId: s.collegeId,
            collegeName: names[s.collegeId] ?? '',
            ownerId: s.ownerId,
            ownerUsername: owners[s.ownerId] ?? '',
            categoryName: categories[s.categoryId] ?? '',
            status: s.status,
            conversations: chats[s.id] ?? 0,
            reviewNote: s.reviewNote,
            unlistedAt: s.unlistedAt,
            createdAt: s.createdAt,
          ),
      ],
      total: total,
    );
  }

  /// Takes an approved service off the Service Hub (kept for the Rules page's retention, 30 days by default,
  /// so it can be put back), or puts it back. A service waiting for review or turned down is neither.
  Future<void> setServiceListed(
    Session session, {
    required Student actor,
    required int serviceId,
    required bool listed,
  }) async {
    final retention = await _settings.days(
      session,
      SettingKeys.unlistedRetentionDays,
    );
    await session.db.transaction((tx) async {
      final service = await _lockService(session, tx, serviceId);
      final from = listed ? ServiceStatus.unlisted : ServiceStatus.available;
      final to = listed ? ServiceStatus.available : ServiceStatus.unlisted;
      if (service.status == to) return;
      if (service.status != from) {
        throw RuleFailure.forbidden(
          'Only an approved service can be taken down or put back; this one '
          'is ${service.status == ServiceStatus.rejected ? 'turned down' : 'waiting for review'}.',
        );
      }
      if (listed) {
        await Service.db.updateRow(
          session,
          service.copyWith(status: to, unlistedAt: null, deleteAfter: null),
          columns: (t) => [t.status, t.unlistedAt, t.deleteAfter],
          transaction: tx,
        );
      } else {
        // The owner's own take-down uses the same rule (businesses/business_service.dart).
        await _business.unlist(session, tx, service, retention: retention);
      }
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: listed ? 'service.restore' : 'service.unlist',
        targetKind: 'service',
        targetId: service.id,
        collegeId: service.collegeId,
        detail: '${listed ? 'Restored' : 'Unlisted'} "${service.name}".',
      );
    });
  }

  Future<PurgeReport> previewDeleteService(
    Session session, {
    required int serviceId,
  }) => _preview(session, (tx) async {
    await _lockService(session, tx, serviceId);
    return _purge.services(session, tx, {serviceId});
  });

  /// Deletes a service for good, with its chats, bookmarks, notifications and poster photo. [typedName] must
  /// be the service's name, typed by the developer.
  Future<PurgeReport> deleteService(
    Session session, {
    required Student actor,
    required int serviceId,
    required String typedName,
  }) async {
    final deleted = await session.db.transaction((tx) async {
      final service = await _lockService(session, tx, serviceId);
      if (typedName.trim() != service.name) {
        throw RuleFailure.invalid(
          'confirm',
          'Type the service\'s name exactly to delete it.',
        );
      }
      final counts = await _purge.services(session, tx, {serviceId});
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'service.delete',
        targetKind: 'service',
        targetId: serviceId,
        collegeId: service.collegeId,
        detail: 'Deleted "${service.name}" for good.',
      );
      return (counts: counts, name: service.name);
    });
    await DeveloperAlerts.tell(
      session,
      actor: actor,
      subject: 'deleted the service ${deleted.name}',
      what: 'Deleted the service "${deleted.name}" for good.',
    );
    final counts = deleted.counts;
    return PurgeReport(
      outcome: successOutcome(),
      counts: counts,
      preview: false,
    );
  }

  // -------------------------------------------------------------------------------------------------------
  // Looking For posts
  // -------------------------------------------------------------------------------------------------------

  /// Looking For posts whose title holds [query], newest first, at most [pageSize], and how many match.
  Future<({List<AdminRequestRow> rows, int total})> findRequests(
    Session session, {
    String? query,
    int? collegeId,
    LookingForStatus? status,
  }) async {
    final words = _pattern(query);
    Expression filter(LookingForPostTable t) {
      Expression filter = Constant.bool(true);
      if (collegeId != null) filter = filter & t.collegeId.equals(collegeId);
      if (status != null) filter = filter & t.status.equals(status);
      if (words != null) filter = filter & t.title.ilike(words);
      return filter;
    }

    final posts = await LookingForPost.db.find(
      session,
      where: filter,
      orderBy: (t) => t.id.desc(),
      limit: pageSize,
    );
    final total = posts.length < pageSize
        ? posts.length
        : await LookingForPost.db.count(session, where: filter);
    if (posts.isEmpty) return (rows: const <AdminRequestRow>[], total: 0);
    final ids = <int>{for (final p in posts) p.id!};
    final requesters = await _usernames(session, {
      for (final p in posts) p.requesterId,
    });
    final categories = await _categoryNames(session, {
      for (final p in posts) p.categoryId,
    });
    final claims = <int, int>{};
    for (final claim in await BountyClaim.db.find(
      session,
      where: (t) => t.postId.inSet(ids),
    )) {
      claims[claim.postId] = (claims[claim.postId] ?? 0) + 1;
    }
    final chats = await _chatCounts(
      session,
      ConversationContextKind.looking_for,
      ids,
    );
    final names = await _collegeNames(session);
    return (
      rows: [
        for (final p in posts)
          AdminRequestRow(
            id: p.id!,
            title: p.title,
            collegeId: p.collegeId,
            collegeName: names[p.collegeId] ?? '',
            requesterId: p.requesterId,
            requesterUsername: requesters[p.requesterId] ?? '',
            categoryName: categories[p.categoryId] ?? '',
            status: p.status,
            budgetCents: p.budgetCents,
            claims: claims[p.id] ?? 0,
            conversations: chats[p.id] ?? 0,
            expiresAt: p.expiresAt,
            createdAt: p.createdAt,
          ),
      ],
      total: total,
    );
  }

  /// Takes an open post off the board: it becomes expired now. A settled or expired post is left alone.
  Future<void> closeRequest(
    Session session, {
    required Student actor,
    required int requestId,
  }) => session.db.transaction((tx) async {
    final post = await _lockRequest(session, tx, requestId);
    if (post.status != LookingForStatus.open) {
      throw RuleFailure.forbidden('Only an open request can be closed.');
    }
    await LookingForPost.db.updateRow(
      session,
      post.copyWith(
        status: LookingForStatus.expired,
        expiresAt: DateTime.now().toUtc(),
      ),
      columns: (t) => [t.status, t.expiresAt],
      transaction: tx,
    );
    await _audit.record(
      session,
      tx: tx,
      actor: actor,
      action: 'request.close',
      targetKind: 'looking_for',
      targetId: post.id,
      collegeId: post.collegeId,
      detail: 'Closed the request "${post.title}".',
    );
  });

  Future<PurgeReport> previewDeleteRequest(
    Session session, {
    required int requestId,
  }) => _preview(session, (tx) async {
    await _lockRequest(session, tx, requestId);
    return _purge.lookingForPosts(session, tx, {requestId});
  });

  /// Deletes a Looking For post for good, with its claims, chats and notifications. [typedTitle] must be its
  /// title, typed by the developer.
  Future<PurgeReport> deleteRequest(
    Session session, {
    required Student actor,
    required int requestId,
    required String typedTitle,
  }) async {
    final deleted = await session.db.transaction((tx) async {
      final post = await _lockRequest(session, tx, requestId);
      if (typedTitle.trim() != post.title) {
        throw RuleFailure.invalid(
          'confirm',
          'Type the request\'s title exactly to delete it.',
        );
      }
      final counts = await _purge.lookingForPosts(session, tx, {requestId});
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'request.delete',
        targetKind: 'looking_for',
        targetId: requestId,
        collegeId: post.collegeId,
        detail: 'Deleted the request "${post.title}" for good.',
      );
      return (counts: counts, title: post.title);
    });
    await DeveloperAlerts.tell(
      session,
      actor: actor,
      subject: 'deleted the request ${deleted.title}',
      what: 'Deleted the Looking For request "${deleted.title}" for good.',
    );
    final counts = deleted.counts;
    return PurgeReport(
      outcome: successOutcome(),
      counts: counts,
      preview: false,
    );
  }

  // -------------------------------------------------------------------------------------------------------
  // Sign-ins (Keycloak)
  // -------------------------------------------------------------------------------------------------------

  /// Keycloak's sign-ins, each marked with whether LCM has a profile for it. A sign-in without a profile is
  /// someone who signed up and never verified their email, or never came back.
  /// [total] is Keycloak's own count of the matching sign-ins, or null when that count could not be read; the
  /// list itself stops at 100.
  Future<({bool configured, List<LoginRow> logins, int? total})> logins(
    Session session, {
    String? query,
  }) async {
    final keycloak = KeycloakAdmin.instance;
    if (keycloak == null) {
      return (configured: false, logins: const <LoginRow>[], total: null);
    }
    final users = await _asking(() => keycloak.users(search: query));
    int? total;
    try {
      total = await keycloak.userCount(search: query);
    } on KeycloakAdminFailure {
      // The list is still worth showing without its count.
      total = null;
    }
    final ids = <UuidValue>{};
    for (final user in users) {
      try {
        ids.add(UuidValue.withValidation(user.id));
      } on FormatException {
        // Not a UUID: not a sign-in LCM could have a profile for.
      }
    }
    final known = ids.isEmpty
        ? const <String>{}
        : {
            for (final s in await Student.db.find(
              session,
              where: (t) => t.keycloakUserId.inSet(ids),
            ))
              s.keycloakUserId.uuid,
          };
    return (
      configured: true,
      total: total,
      logins: [
        for (final user in users)
          // The server's own service account is not a person; leave it out.
          if (!user.username.startsWith('service-account-'))
            LoginRow(
              keycloakUserId: user.id,
              username: user.username,
              email: user.email,
              emailVerified: user.emailVerified,
              createdAt: user.createdAt,
              hasProfile: known.contains(user.id),
            ),
      ],
    );
  }

  /// Removes a sign-in that has no LCM profile. One with a profile is deleted through the student instead,
  /// so the profile can never be left behind without its sign-in.
  Future<void> deleteLogin(
    Session session, {
    required Student actor,
    required String keycloakUserId,
  }) async {
    final keycloak = _keycloak();
    final id = _uuid(keycloakUserId);
    final profile = await Student.db.findFirstRow(
      session,
      where: (t) => t.keycloakUserId.equals(id),
    );
    if (profile != null) {
      throw RuleFailure.forbidden(
        'This sign-in has an LCM profile (${profile.username}). Delete the '
        'student instead; that removes both.',
      );
    }
    await _asking(() => keycloak.deleteUser(id.uuid));
    await _audit.record(
      session,
      actor: actor,
      action: 'login.delete',
      detail: 'Removed a sign-in that had no LCM profile.',
    );
    await DeveloperAlerts.tell(
      session,
      actor: actor,
      subject: 'deleted a sign-in',
      what: 'Removed a Keycloak sign-in that had no LCM profile.',
    );
  }

  Future<void> resendVerification(
    Session session, {
    required Student actor,
    required String keycloakUserId,
  }) async {
    final keycloak = _keycloak();
    final id = _uuid(keycloakUserId).uuid;
    await _asking(() => keycloak.resendVerification(id));
    await _audit.record(
      session,
      actor: actor,
      action: 'login.resend_verification',
      detail: 'Sent one verification email again.',
    );
  }

  // -------------------------------------------------------------------------------------------------------

  /// Runs one Keycloak admin call; a refusal reaches the developer as its own sentence.
  Future<T> _asking<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on KeycloakAdminFailure catch (failure) {
      throw RuleFailure.temporary(failure.message);
    }
  }

  KeycloakAdmin _keycloak() {
    final keycloak = KeycloakAdmin.instance;
    if (keycloak == null) {
      throw RuleFailure.forbidden(
        'This server has no Keycloak admin login configured.',
      );
    }
    return keycloak;
  }

  UuidValue _uuid(String text) {
    try {
      return UuidValue.withValidation(text);
    } on FormatException {
      throw RuleFailure.invalid('keycloakUserId', 'That is not a sign-in ID.');
    }
  }

  void _notSelf(Student actor, int studentId) {
    if (studentId == actor.id) {
      throw RuleFailure.forbidden('Nobody deletes their own account here.');
    }
  }

  Future<Student> _lockStudent(
    Session session,
    Transaction tx,
    int studentId,
  ) async {
    final student = await Student.db.findById(
      session,
      studentId,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    if (student == null) throw RuleFailure.forbidden('No such student.');
    return student;
  }

  Future<Listing> _lockListing(
    Session session,
    Transaction tx,
    int listingId,
  ) async {
    final listing = await Listing.db.findById(
      session,
      listingId,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    if (listing == null) throw RuleFailure.forbidden('No such listing.');
    return listing;
  }

  Future<Service> _lockService(
    Session session,
    Transaction tx,
    int serviceId,
  ) async {
    final service = await Service.db.findById(
      session,
      serviceId,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    if (service == null) throw RuleFailure.forbidden('No such service.');
    return service;
  }

  Future<LookingForPost> _lockRequest(
    Session session,
    Transaction tx,
    int requestId,
  ) async {
    final post = await LookingForPost.db.findById(
      session,
      requestId,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    if (post == null) throw RuleFailure.forbidden('No such request.');
    return post;
  }

  Future<Map<int, String>> _usernames(Session session, Set<int> ids) async => {
    for (final s in await Student.db.find(
      session,
      where: (t) => t.id.inSet(ids),
    ))
      s.id!: s.username,
  };

  Future<Map<int, String>> _categoryNames(
    Session session,
    Set<int> ids,
  ) async => {
    for (final c in await Category.db.find(
      session,
      where: (t) => t.id.inSet(ids),
    ))
      c.id!: c.name,
  };

  /// How many chats were started about each of [ids], all of one [kind].
  Future<Map<int, int>> _chatCounts(
    Session session,
    ConversationContextKind kind,
    Set<int> ids,
  ) async {
    final chats = <int, int>{};
    for (final c in await Conversation.db.find(
      session,
      where: (t) => t.contextKind.equals(kind) & t.contextId.inSet(ids),
    )) {
      chats[c.contextId] = (chats[c.contextId] ?? 0) + 1;
    }
    return chats;
  }

  Future<Map<int, String>> _collegeNames(Session session) async => {
    for (final college in await College.db.find(session))
      college.id!: college.name,
  };

  /// A typed search as an ILIKE pattern, with the three characters that mean something to ILIKE escaped,
  /// so "100%" searches for the text and not for "anything".
  String? _pattern(String? query) {
    final clean = query?.trim() ?? '';
    if (clean.isEmpty) return null;
    final bounded = clean.length > 60 ? clean.substring(0, 60) : clean;
    final escaped = bounded.replaceAllMapped(
      RegExp(r'[\\%_]'),
      (match) => '\\${match[0]}',
    );
    return '%$escaped%';
  }
}
